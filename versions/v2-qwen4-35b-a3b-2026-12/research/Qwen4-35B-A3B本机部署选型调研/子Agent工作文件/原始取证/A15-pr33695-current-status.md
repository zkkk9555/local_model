# A15 取证：llama.cpp PR #33695 当前状态

- URL：<https://github.com/ggml-org/llama.cpp/pull/33695>
- 独立抓取时间：2026-12-07 23:59 +08:00。
- HTTP：200。
- 页面状态：`data-status="pullOpened"`。
- 最新可见 commit 链接：`b50ae14ff36d3ffaafd098a4782bda202a6d96a0`。

## 说明

该 PR 增加 Qwen4 DFlash2 所需的 mixed-attention target tap、converter 路径与测试。通用 `draft-dflash2` 在主线存在，不等于 Qwen4 RadixArk drafter 已取得正确 `attn_mix` 输入。

## 性能评论摘录

RTX 3090 24 GB，`UD-IQ4_XS`，q4_0 KV 196K，MTP2+ngram vs DFlash2 Q4_K n7+ngram：

| Task | MTP2 | DFlash2 |
|---|---:|---:|
| Code Decode | 162.7 | 132.3 |
| Code Edit | 250.5 | 279.7 |
| Think Decode | 174.8 | 196.4 |
| 15K prefill/decode | 4227/150.1 | 4398/131.5 |
| 61K prefill/decode | 3877/129.9 | 4095/108.2 |
| c=4 aggregate | 126.6 | 98.2 |

## 结论

截至本次复核，Qwen4 DFlash2 专用支持仍是 Open；公开 8 GB 结果必须同时注明其构建是否含该 tap。
