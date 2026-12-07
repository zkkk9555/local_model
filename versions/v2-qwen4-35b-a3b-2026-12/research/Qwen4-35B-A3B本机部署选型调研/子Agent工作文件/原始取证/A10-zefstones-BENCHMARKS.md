# Benchmarks

Every row is a saved measurement, not a rerun or an estimate. Rows come from different sessions
and different configurations; **do not add rows together**. Each table states the configuration it
belongs to.

## Test bench

| | |
|---|---|
| GPU | NVIDIA RTX 4060 Ti 16 GB (Ada `sm_89`), no second card |
| CPU / RAM | Ryzen 7 7800X3D / 32 GB DDR5 |
| OS | Windows 11 |
| Engine | Basalt 0.5.7, built from `f6b27767fd4d04d6336fcb8596477fc5be25007d`, CUDA 13.0, `sm_89` |
| Pack | `Qwen4-35B-A3B UD-Q4_K_XL v3`, 38 071 502 743 bytes, sha256 `9853A63C…FA0733`; MTP drafter and the Qwen4 vision tower |
| Placement | all 10 240 expert blocks across VRAM + page-locked RAM; `file_blobs = 0` during decode (no SSD reads on the decode path) |

## 1. Decode and prefill by context — no drafting

Greedy, one request at a time, 8 pool workers, `--spec 0` (no drafter), `--max-new` short.
Prompt tokens are the actual counted values from the engine's `DONE` line.

| Context | KV | Prompt tokens | Prefill tok/s | Prefill time | Decode tok/s | Expert-cache hit |
|---:|---|---:|---:|---:|---:|---:|
| 8 192 | `int8` | 7 800 | 3 214 | 2.4 s | 65.7 | 89.1 % |
| 8 192 | `k8v4` | 7 800 | 2 637 | 3.0 s | 63.0 | 92.5 % |
| 32 768 | `int8` | 32 680 | 3 154 | 10.4 s | 49.4 | 78.2 % |
| 32 768 | `k8v4` | 32 680 | 2 791 | 11.7 s | 58.6 | 87.8 % |
| 65 536 | `int8` | 65 448 | 3 374 | 19.4 s | 45.2 | 73.7 % |
| 131 072 | `int8` | 130 984 | 3 352 | 39.1 s | 42.2 | 71.1 % |
| 131 072 | `k8v4` | 130 984 | 2 870 | 45.6 s | 52.5 | 83.0 % |
| 262 144 | `int8` | 262 056 | 3 146 | 83.3 s | 41.9 | 73.9 % |
| 262 144 | `k8v4` | 262 056 | 2 683 | 97.7 s | 46.9 | 81.6 % |

`k8v4` (INT8 keys, 4-bit rotated values, 816 B/cell) decodes faster than `int8` (1 056 B/cell)
because the value half moves 23 % fewer bytes; its prefill is 12–17 % slower. Both were stable
across the context range. The expert-cache hit rate falls with prompt length; decode does not fall
with it, because the working set of a single conversation stays resident.

## 2. Decode with the Hybrid MTP drafter — 8K, per class

One request per class, greedy, thinking off, 256 generated tokens, `kv=int8`, `--max-context 8192`.
Every draft is verified by the target, so a faster arm never produces a different answer. Acceptance
is the share of drafts the target kept; it explains most of the speed.

| `--spec` | code | ru | json | agentic |
|---:|---:|---:|---:|---:|
| 2 | **99.6** (88.7 %) | 91.5 (74.8 %) | 99.5 (92.7 %) | 99.3 (96.9 %) |
| 3 | 91.1 | 94.1 | **114.3** | **102.3** |
| 4 | 86.0 (73.2 %) | **94.6** (88.7 %) | 113.2 (84.2 %) | 98.1 (80.8 %) |
| 8 | 85.0 | 89.9 | 105.7 | 95.8 |

The crossover is the finding, not the maxima: structured output (JSON) drafts best and gains most
from depth, prose and code suffer from it. The shipped profiles follow that split.

## 3. 32K engineering task with drafting

Three arms of a short engineering task at a 32 768 profile, `--spec 8`, full-vocabulary proxy sidecar,
`k8v4`, the same placement profile, ~9.9 K tokens of prompt in the second request:

| Arm | TTFT (2nd call) | Prefill tok/s |
|---|---:|---:|
| control | 4.22 s | 2 288.7 |
| candidate | 4.17 s | 2 294.9 |
| candidate | 4.20 s | 2 283.5 |

TTFT of the first call includes model load and is not comparable.

## 4. 512K context with SSD state — the headline

One end-to-end run of the same task on the same 523 710-token document. Cold: prompt read and
answer. Then the model is fully unloaded, its conversation state written to disk, reloaded and the
task repeated.

| Phase | What happened | Time |
|---|---|---:|
| Cold run | 523 710 tokens, prefill 2 381.5 tok/s, decode 42.9 tok/s | 233.89 s |
| Snapshot write | 5 012 209 664 B written (2.43 s); disk delta 5 013 090 304 B | — |
| Snapshot read | 5 010 059 264 B read, 523 705 tokens restored (1.47 s) | — |
| Repeat run | Task Success, TTFT 12.20 s, decode 40.8 tok/s | **17.54 s** |

Peak VRAM 13 893 MiB, minimum available RAM 7 128 MiB, commit 78.16 %, CPU/GPU 66.2/69 °C.
The answer text differed between runs; the tool call and its arguments matched. This is one PASS on
one synthetic document — see `LIMITATIONS.md` before generalising.

## 5. 1M context — experimental

Same machine, `q4_0` KV, `--spec 0`, one long document, with a short verification hint at the end
of the request:

| Attempt | Tokens | Result | Prefill | Decode | Wall |
|---|---:|---|---:|---:|---:|
| earlier | ~1.048 M | refused: wrong key / no tool call | — | — | — |
| with hint | 1 048 045 | PASS (correct tool call) | 2 043.3 tok/s | 30.8 tok/s | 525.25 s |
| repeat, same session | 1 048 040 cached | 2.58 s | — | — | 2.58 s |
| second document | 1 048 030 | PASS | 2 080 tok/s | 29.3 tok/s | — |

This is a capability demonstration with a narrow evidence base, not a reliability claim.

## 6. Quality: BF16 fidelity (teacher-forced)

The reference is the published BF16 model (`jesdga/basalt-quality-v2`), scored through the decode
path on the same rows — 648 assistant rows over 27 conversations for the short slice, 96 rows over
4 conversations at 13–21 K tokens for the long one. KLD is mean over rows; top-1 is exact agreement
with the reference's argmax; PPL ratio is the engine's perplexity over the reference's.

| Slice | KV | KLD | top-1 | PPL ratio |
|---|---|---:|---:|---:|
| short (≤800 tok) | `fp16` | 0.0680 ± 0.0190 | 94.75 % | 1.065 |
| short | `k8v4` | 0.0729 ± 0.0160 | 95.06 % | 1.075 |
| short | `q4_0` | 0.0815 ± 0.0181 | 94.75 % | 1.091 |
| 13–21 K | `fp16` | 0.1447 ± 0.0338 | 94.79 % | — |
| 13–21 K | `int8` | 0.1142 ± 0.0487 | 88.54 % | 1.144 |
| 13–21 K | `k8v4` | 0.1539 ± 0.0315 | 88.54 % | — |
| 13–21 K | `q4_0` | 0.1670 ± 0.0499 | 89.58 % | — |

All three quantised formats lose 6 of 96 rows against `fp16` at long context, but different rows
(the union is 11, the intersection 1), and every lost row has reference confidence below 0.95.
These are near-ties, not systematic errors — see `RESEARCH-RESULTS.md` §3.

## 7. MICRO-EVAL

Short, automatically checked task set against the same router. `QUICK` level, stock sampling:

| Date | Cases | Passed | Format OK | Wall | TTFT | Prompt tok/s | Decode tok/s |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2026-12-06 14:25 | 10 | 6 | 10/10 | 27 s | 0.356 s | 317 | 102.1 |
| 2026-12-06 17:21 | 10 | 6 | 10/10 | 26.6 s | 0.382 s | 284.7 | 93.8 |
| 2026-12-06 17:22 | 10 | 6 | 10/10 | 22.6 s | 0.366 s | 292.8 | 97.0 |

The last two ran on the build with the grammar patches. The spread between them (93.8–97.0 tok/s
with draft acceptance 70.8–76.8 %) is the run-to-run noise of a ten-case run; the differences
against the earlier row are inside it. `STANDARD`, on another day with different candidates,
passed 15/25. The `HOLDOUT` set is deliberately not published.
