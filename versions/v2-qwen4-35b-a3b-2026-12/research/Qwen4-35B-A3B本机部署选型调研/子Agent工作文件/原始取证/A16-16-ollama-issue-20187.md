Title: qwen4:35b-a3b on a 16 GB CUDA card with experts spilled to RAM: `draft_num_predict 2` decodes 27% (code) / 13% (chat) faster than MTP off; the packaged 4 ties off on code, is 17% slower on chat and up to 32% slower on first-seen prompts

URL Source: https://github.com/ollama/ollama/issues/20187

Published Time: 2026-12-05T00:30:27Z

Markdown Content:
**Setup.** Ollama 0.40.21 (Windows zip install, running as a service), RTX 4070 Ti SUPER 16 GB (sm_89), driver 610.88, i9-14900KF, 32 GB DDR5, Windows 11 Pro 26300. Model `qwen4:35b-a3b` (Q4_K_M, ~36 GB on disk), so most routed-expert tensors sit in system RAM. Variants built with `FROM qwen4:35b-a3b` plus `PARAMETER draft_num_predict 0` or `2`. llama-server argv for the packaged arm, from the server log: `-c 32768 -np 1 --spec-type draft-mtp --spec-draft-n-max 4 --spec-draft-backend-sampling --load-mode none --flash-attn auto -b 512 -ub 512`, with `per_layer_token_embd.weight (13428 MiB) lazy read enabled`.

**Method.** Native `/api/chat`, `think: false`, temperature 0, `num_predict` 400, Ollama's default 32768 context, one request at a time. Five contiguous blocks in the order depth 4, 2, off, 2, 4. Each block is one model load, then 7 requests on a code prompt (the first also loads the model), then 7 on a chat prompt. The first request on each prompt is reported separately (table 2); the figure in table 1 is the median of the remaining 6, `eval_count / eval_duration`. Those 6 repeat an identical temperature-0 request, and their prompt rate (about 620 to 800 tok/s, against 64 to 160 on the first request) is consistent with prompt-cache hits. No other model or GPU application ran in the window; each block's server log shows one runner start and only this model's blobs (a monitoring client made metadata-only `/api/ps` and `/api/tags` calls during blocks 1 and 4).

**Observed, repeated prompt (2026-12-04, 22:37 to 22:46Z):**

| `draft_num_predict` | code tok/s | chat tok/s | draft acceptance, code / chat | rep spread, worst of code and chat |
| --- | --- | --- | --- | --- |
| 4 (packaged), block 1 | 67.38 | 55.37 | 0.436 / 0.300 | 2.2% |
| 2, block 2 | 84.15 | 75.32 | 0.771 / 0.599 | 2.8% |
| 0 (off), block 3 | 66.50 | 66.84 | n/a | 1.2% |
| 2, block 4 | 85.19 | 76.07 | 0.771 / 0.599 | 1.7% |
| 4 (packaged), block 5 | 67.20 | 55.63 | 0.436 / 0.300 | 2.1% |

Rep spread is (max - min) / median over the 6 reps. Depth 2 against off, mean of blocks 2 and 4: +27% code (26.5 to 28.1%), +13% chat (12.7 to 13.8%). Depth 4 against off: +1% code (within the controls' spread), -17% chat. The repeated arms agree within 1.5%. Acceptance is the llama-server `draft acceptance` line per request, 7 requests per prompt type per block; at temperature 0 it is identical across reps.

**Observed, first request on each prompt (same blocks; the chat one runs on a resident model, `load_duration` 5 ms):**

| `draft_num_predict` | code tok/s (vs its reps) | chat tok/s (vs its reps) |
| --- | --- | --- |
| 4, blocks 1 / 5 | 46.85 / 49.15 (-30% / -27%) | 37.79 / 37.80 (-32% / -32%) |
| 2, blocks 2 / 4 | 65.43 / 65.67 (-22% / -23%) | 55.37 / 55.98 (-26% / -26%) |
| 0 (off), block 3 | 57.75 (-13%) | 55.52 (-17%) |

Each cell is n = 1 (one first request per prompt per block), and the off arm has one block, so the off comparison rests on a single request per prompt type. On a first-seen prompt, depth 2 is +13% over off on code and level with off on chat; depth 4 is 15 to 19% behind off on code and 32% behind on chat. The first-request penalty is larger with MTP on than off. Real traffic is mostly first-seen prompts, so table 1 likely understates the cost of the packaged depth.

**Placement.**`/api/ps``size_vram` is 13,417,976,952 bytes with drafting off and 13,018,700,183 (depth 2) / 13,022,223,399 (depth 4) with MTP on, so the off arm keeps about 0.4 GB more weights on the GPU. That difference favours off, and depth 2 still leads on repeated prompts.

**Not observed:** no thermal or power limiting in a 100 ms `nvidia-smi` log (at most 49 °C and 136 W of 285 W; clock-event reasons idle only). GPU utilisation medians are 34 to 42% in every arm, which fits decode being bound by host-side expert reads rather than by the GPU (inference, not profiled).

**Ask:** could the packaged default for qwen4 be 2? Alternatively, could the depth follow placement, shallower or off when expert tensors are spilled to the host? At 0.30 to 0.44 acceptance, a depth-4 verify pass on a partially offloaded MoE appears to cost more than its accepted tokens return, and on first-seen prompts the gap widens. Related: [#17776](https://github.com/ollama/ollama/issues/17776) (MTP slower on Apple Silicon), [#18517](https://github.com/ollama/ollama/issues/18517) (`--nodraft`).

**Side observation:** on `/v1/chat/completions`, `"think": false` is ignored and reasoning is still produced; `"reasoning_effort": "none"` disables it. Is that intended?

Receipts available on request: per-block JSON (argv, `size_vram`, per-request timings including the first requests), the server-log acceptance lines and the telemetry CSVs.

Measured and drafted with AI agent assistance (bench runner on the Windows box; two independent reviewers re-derived every figure from the receipts); a human reviewed and posted.
