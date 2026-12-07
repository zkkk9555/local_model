# A15 一手来源复核记录

> 复核时间：2026-12-07 23:59 +08:00。外网经 `http://127.0.0.1:7897`；仅读取文本/JSON。

## 1. llama.cpp PR #33695

- URL：<https://github.com/ggml-org/llama.cpp/pull/33695>
- HTTP：200。
- 页面状态：`data-status="pullOpened"`。
- 可见最新 head：`b50ae14ff36d3ffaafd098a4782bda202a6d96a0`。
- 结论：Qwen4 DFlash2 专用 tap/conversion 仍未合并；通用 `draft-dflash2` 不等于 Qwen4 正确 tap 已进主线。

关键性能评论：

- RTX 3090 24 GB，`UD-IQ4_XS` + engram Q8 CPU PLE，q4_0 KV 196K，MTP2+ngram vs DFlash Q4_K n7+ngram。
- Code decode：MTP 162.7，DFlash 132.3。
- Code edit：MTP 250.5，DFlash 279.7。
- Think decode：MTP 174.8，DFlash 196.4。
- 15K prefill/decode：MTP 4227/150.1，DFlash 4398/131.5。
- 61K prefill/decode：MTP 3877/129.9，DFlash 4095/108.2。
- c=4 aggregate：MTP 126.6，DFlash 98.2。

## 2. RadixArk DFlash2 模型卡

- URL：<https://huggingface.co/RadixArk/Qwen4-35B-A3B-Dflash2/raw/main/README.md>
- HTTP：200。
- target：`RadixArk/Qwen4-35B-A3B-NVFP4`，revision `7d83fac3`。
- draft：395,158,784 params，5 causal GQA layers，BF16，verification width 8，sliding window 2048，draft KV 5120 B/token。
- evaluation：GB300 TP1，40,960 ctx，concurrency 64，BF16 draft/KV，thinking on。
- 只报 acceptance length：pooled greedy 4.664，T=1 4.354；coding 3.91。
- 结论：官方没有与 MTP 的同表吞吐，也没有 8/12 GB 数据。

## 3. Inco DFlash2 博客

- URL：<https://inco.ai/blog/dflash2/>
- HTTP：200。
- 发布日期：2026-08-18。
- 方法：parallel block drafting + path selector + dynamic short convolution。
- Qwen3.8-27B：DFlash2 对 autoregressive 为 2.7–3.4×；对 native MTP 的平均 acceptance length 4.80 vs 4.28。
- 结论：只能证明 DFlash2 方法；不能把 Qwen3.8-27B 的倍数移植到 Qwen4-35B-A3B 或 4060 Ti。

## 4. SGLang Qwen4 Cookbook

- URL：<https://docs.sglang.io/cookbook/autoregressive/Qwen/Qwen4-35B-A3B.md>
- HTTP：200。
- MTP：`NEXTN`，3 steps / top-k 1 / 4 draft tokens。
- DFlash2：RadixArk draft，block_size=8，BF16 draft KV，block verification。
- 本地设备支持列表：DGX Spark、RTX PRO 6000、RTX 5090；没有 4060 Ti/SM89 8 GB。
- 结论：官方 recipe 存在不等于 4060 Ti Windows 可用。

## 5. Intel Arc Pro B70 模型卡

- URL：<https://huggingface.co/foobarbif/Qwen4-35B-A3B-DFlash2-GGUF>
- 主模型：`Q4_K_M`，F16 KV，131K ctx，`-np 1`，`-b 4096 -ub 2048`，T=0，512 decode tokens，3 reps。
- baseline：plain；MTP Q4_K_M n=3 p=0.5；DFlash Q8_0 n=2/3/4/7。
- 这是同硬件、同主模型、同 KV、同上下文的强对照，但只代表 32 GB B70 Vulkan。

## 6. 不可直接合并的来源

- Mac M5 Ultra PR 评论：缺 KV/并发。
- DGX Spark：vLLM MTP vs SGLang DFlash，引擎和 KV 不同。
- Inco：模型不同。
- RadixArk：只报 AL，不报吞吐。
