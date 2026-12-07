# Qwen4-35B-A3B on one RTX 4060 Ti 16GB (Ada) with Basalt

> Contributed by [@zefstones](https://github.com/zefstones) via [issue #2](https://github.com/lifeidle/qwen4-35b-a3b-benchmarks/issues/2). Thank you for documenting a full single-card Ada run — prefill/decode across context lengths, Hybrid MTP by task class, SSD session restore, an experimental 1M context run and BF16 fidelity checks.

Measured 2026-12-06. Every row is a saved measurement from **one machine**; rows come from different sessions and configurations and **must not be added together**.

## Setup

- GPU: one RTX 4060 Ti 16GB (Ada `sm_89`), no second card.
- CPU / RAM: Ryzen 7 7800X3D / 32GB DDR5. OS: Windows 11.
- Engine: Basalt 0.5.7, commit `f6b27767fd4d04d6336fcb8596477fc5be25007d`, CUDA 13.0, **`sm_89` Ada-adapted community build** (not the upstream Blackwell-only PR [#1263](https://github.com/jesdga95/basalt/pull/1263)).
- Model: [Qwen4-35B-A3B UD-Q4_K_XL v3](https://huggingface.co/looch/Qwen4-35B-A3B-UD-Q4_K_XL-Ada-v3), 38,071,502,743 bytes, sha256 `9853A63C…FA0733`; includes MTP drafter + vision tower.
- Placement: all 10,240 expert blocks across VRAM + page-locked host RAM; `file_blobs = 0` during decode (no SSD reads on the decode path).
- Greedy, one request at a time, 8 pool workers, `--spec 0` unless noted. Prompt tokens are actual counted values from the engine's `DONE` line.

## Decode / prefill by context

| Context | KV | Prompt tokens | Prefill tok/s | Prefill time | Decode tok/s | Expert-cache hit |
|---:|---|---:|---:|---:|---:|---:|
| 8,192 | `int8` | 7,800 | 3,214 | 2.4 s | 65.7 | 89.1% |
| 8,192 | `k8v4` | 7,800 | 2,637 | 3.0 s | 63.0 | 92.5% |
| 32,768 | `int8` | 32,680 | 3,154 | 10.4 s | 49.4 | 78.2% |
| 32,768 | `k8v4` | 32,680 | 2,791 | 11.7 s | 58.6 | 87.8% |
| 65,536 | `int8` | 65,448 | 3,374 | 19.4 s | 45.2 | 73.7% |
| 131,072 | `int8` | 130,984 | 3,352 | 39.1 s | 42.2 | 71.1% |
| 131,072 | `k8v4` | 130,984 | 2,870 | 45.6 s | 52.5 | 83.0% |
| 262,144 | `int8` | 262,056 | 3,146 | 83.3 s | 41.9 | 73.9% |
| 262,144 | `k8v4` | 262,056 | 2,683 | 97.7 s | 46.9 | 81.6% |
| 524,288 | `k8v4` | 523,710 | 2,381.5 | ~220 s | 42.9 | — |

`k8v4` (INT8 keys, 4-bit rotated values, 816 B/cell) decodes faster than `int8` (1,056 B/cell) because the value half moves 23% fewer bytes; prefill is 12–17% slower. Decode does not fall as expert-cache hit drops, because one conversation's working set stays resident.

## Hybrid MTP at 8K, by task class

One request per class, greedy, thinking off, 256 generated tokens, `kv=int8`, `--max-context 8192`. All drafts are verified by the target, so a faster arm never changes the answer. Values are decode tok/s with draft acceptance in parentheses.

| `--spec` | code | ru | json | agentic |
|---:|---:|---:|---:|---:|
| 2 | **99.6** (88.7%) | 91.5 (74.8%) | 99.5 (92.7%) | 99.3 (96.9%) |
| 3 | 91.1 | 94.1 | **114.3** | **102.3** |
| 4 | 86.0 (73.2%) | **94.6** (88.7%) | 113.2 (84.2%) | 98.1 (80.8%) |
| 8 | 85.0 | 89.9 | 105.7 | 95.8 |

The useful finding is the crossover: structured JSON drafts best and gains most from depth; prose/code suffer at higher depth. A single "best MTP depth" is misleading.

## SSD-backed 512K session restore

One end-to-end run of the same task on the same 523,710-token document. Cold: read prompt and answer. Then fully unload the model, write conversation state to disk, reload and repeat.

| Phase | What happened | Time |
|---|---|---:|
| Cold run | 523,710 tokens, prefill 2,381.5 tok/s, decode 42.9 tok/s | 233.89 s |
| Snapshot write | 5,012,209,664 B written (2.43 s) | — |
| Snapshot read | 5,010,059,264 B read, 523,705 tokens restored (1.47 s) | — |
| Repeat run | Task Success, TTFT 12.20 s, decode 40.8 tok/s | **17.54 s** |

Peak VRAM 13,893 MiB; minimum available RAM 7,128 MiB; CPU/GPU 66.2/69 °C. Answer text differed between runs but the tool call and arguments matched. **One PASS on one synthetic document** — demonstrated capability, not a reliability claim.

## 1M context (experimental)

`q4_0` KV, `--spec 0`, one long document, short verification hint appended. Earlier attempt without the hint refused (wrong key / no tool call).

| Attempt | Tokens | Result | Prefill | Decode | Wall |
|---|---:|---|---:|---:|---:|
| with hint | 1,048,045 | PASS (correct tool call) | 2,043.3 tok/s | 30.8 tok/s | 525.25 s |
| repeat, cached | 1,048,040 | 2.58 s cache restore | — | — | 2.58 s |
| second document | 1,048,030 | PASS | 2,080 tok/s | 29.3 tok/s | — |

768K–1M also produced tool-call delivery errors in other runs; the cause was not isolated. `q4_0` is the loosest KV format measured here. Treat this as a capability demonstration, not 1M reliability.

## BF16 fidelity (teacher-forced, same decode path)

Reference: published BF16 model (`jesdga/basalt-quality-v2`). Short slice = 648 assistant rows / 27 conversations; long slice = 96 rows / 4 conversations at 13–21K tokens. KLD = mean over rows; top-1 = exact argmax agreement; PPL ratio = engine perplexity / reference perplexity.

| Slice | KV | KLD | top-1 | PPL ratio |
|---|---|---:|---:|---:|
| short (≤800 tok) | `fp16` | 0.0680 ± 0.0190 | 94.75% | 1.065 |
| short | `k8v4` | 0.0729 ± 0.0160 | 95.06% | 1.075 |
| short | `q4_0` | 0.0815 ± 0.0181 | 94.75% | 1.091 |
| 13–21K | `fp16` | 0.1447 ± 0.0338 | 94.79% | — |
| 13–21K | `int8` | 0.1142 ± 0.0487 | 88.54% | 1.144 |
| 13–21K | `k8v4` | 0.1539 ± 0.0315 | 88.54% | — |
| 13–21K | `q4_0` | 0.1670 ± 0.0499 | 89.58% | — |

All three quantized KV formats lose 6 of 96 rows against `fp16` at long context, but different rows (union 11, intersection 1) and all lost rows have reference confidence below 0.95 — near-ties, not systematic errors. KLD / top-1 are **not** "percentage of retained intelligence".

## Scope and caveats

- One machine, one OS, one pack; no cross-GPU claim. The Ada build is a community port — upstream Basalt PR #1263 remains Blackwell-only (`sm_120`). 3090/4090 are not validated here.
- Configuration assumes 32GB host RAM; ~10GB of experts sit in page-locked host memory. With less RAM the planner refuses placements or thrashes.
- Host VMM mapping of the expert arena fails at load on this machine; experts are exchanged over PCIe, not zero-copy. Non-fatal, present in every measurement.
- SSD-state writes are ~5GB for a 512K session; only one write/restore cycle was verified.
- All published numbers are one request at a time. Idle unload is 600 s; the first request after idle pays ~13 s model load.

## Original sources

- [Full BENCHMARKS.md](https://github.com/zefstones/gpu-inference-lab/blob/main/BENCHMARKS.md) · [LIMITATIONS.md](https://github.com/zefstones/gpu-inference-lab/blob/main/LIMITATIONS.md)
- [Portable engine repo](https://github.com/zefstones/gpu-inference-lab) · [Ada model pack](https://huggingface.co/looch/Qwen4-35B-A3B-UD-Q4_K_XL-Ada-v3)
- Machine-readable extract: [runs.csv](runs.csv)

## Provenance

Collected by [@zefstones](https://github.com/zefstones) on 2026-12-06 on a single RTX 4060 Ti 16GB (Ada `sm_89`) machine, and contributed via [issue #2](https://github.com/lifeidle/qwen4-35b-a3b-benchmarks/issues/2) on 2026-12-07. The maintainer added cross-links and the hardware-lookup / chart rows; every measurement number above is unchanged from the contributor's original report.
