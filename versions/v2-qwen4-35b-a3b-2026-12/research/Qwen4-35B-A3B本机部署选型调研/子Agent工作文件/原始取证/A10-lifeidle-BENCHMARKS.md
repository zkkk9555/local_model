# Qwen4-35B-A3B 实测矩阵：量化 × 硬件 × 引擎

[English](BENCHMARKS.en.md) · 简体中文 · 返回 [README](../README.md)

> 口径：所有数字均来自公开的 GitHub / Hugging Face 仓库、官方模型卡或社区实测，按来源原样记录，**不跨来源混算**。tok/s 越大越好；质量列保留原报告的准确率 / KLD / Top-1 / 一致性口径。
> 不同来源的提示词长度、KV 精度、思考档位、批处理大小都可能不同，比较时请看「条件」列。

## 0. 作者自测：RTX 5090 Laptop 24GB

> **本仓库作者实测**，数据来自 [lifeidle/Qwen4-35B-A3B-5090-Laptop-24GB](https://github.com/lifeidle/Qwen4-35B-A3B-5090-Laptop-24GB)。llama.cpp b12973，Windows x64 CUDA 13.5，UD-IQ4_XS，MTP depth 1，Q8 KV，32K 上下文，engram/PLE 表留在主机内存。每个场景一次运行，按原仓库说明误差约 ±5–10%。

| 场景 | Prompt tok | Completion tok | Prefill tok/s | Decode tok/s | 备注 |
| --- | ---: | ---: | ---: | ---: | --- |
| 短问答（冷） | 38 | 99 | 126.6 | 89.8 | draft 40/59 接受 |
| 短问答（热） | 30 | 31 | 50.6 | 84.2 | 输出太短，启动开销占比高 |
| Prompt 2K | 2,127 | 127 | 3,390.8 | 112.9 | 唯一前缀缓存未复用 |
| Prompt 8K | 8,275 | 14 | 4,032.7 | 79.5 | 输出仅 14 token，解码值偏低 |
| Prompt 16K | 16,438 | 128 | 4,008.7 | 90.9 | 3.4–4.0k 预填充稳定 |
| Prompt 29K | 30,059 | 128 | 3,765.7 | 96.3 | 长文档仍可用 |
| 代码 / reasoning off | 46 | 345 | 230.3 | 133.4 | — |
| 代码 / reasoning low | 45 | 398 | 193.0 | 148.6 | MTP 193/204 接受 |
| 代码 / reasoning high | 45 | 611 | 302.1 | **157.3** | 最佳，611 token / 4.05 s |
| 并发 1 / 2 / 4 | — | 158 / 283 / 444 | — | 聚合 122.7 / 146.5 / **156.3** | 单请求分别 139.6 / 95.0 / 55.3 tok/s |
| MTP 关 → 开（代码 low） | 45 | 307 → 398 | 82.5 → 193.0 | 121.3 → **148.6** | **+22.5%**，draft 接受率约 94.6% |
| 显存 | — | — | — | — | **20,960 / 24,463 MiB（85.7%）** |

关键结论：24GB 笔记本 5090 上**不需要把 30GB 全塞进显存**，把 20B 的 engram/PLE 查表留在主机 RAM 即可；UD-IQ4_XS 约 20.5GB 权重 + Q8 KV 占用 20.96GiB，还剩 3.5GiB 余量。预填充 2K–30K 稳定在 3.4–4.0k tok/s；代码/推理解码 133–157 tok/s；MTP 是同任务 +22.5%。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/prefill-by-length.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/prefill-by-length.svg">
  <img src="author/prefill-by-length.svg" alt="Prefill by prompt length">
</picture>
*预填充：2K→30K 稳定 3.4–4.0k tok/s。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/decode-by-scenario.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/decode-by-scenario.svg">
  <img src="author/decode-by-scenario.svg" alt="Decode by scenario">
</picture>
*解码：代码/推理 133–157 tok/s，短问答因输出太短而偏低。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/mtp-on-off.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/mtp-on-off.svg">
  <img src="author/mtp-on-off.svg" alt="MTP on vs off">
</picture>
*MTP 开/关：同任务 121.3 → 148.6 tok/s（+22.5%）。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/concurrency.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/concurrency.svg">
  <img src="author/concurrency.svg" alt="Concurrency scaling">
</picture>
*并发：聚合吞吐 123→156 tok/s，但单请求变慢。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/vram-budget.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/vram-budget.svg">
  <img src="author/vram-budget.svg" alt="VRAM budget">
</picture>
*显存：20,960 / 24,463 MiB，engram 表留在主机内存。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/quant-accuracy-vram.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/quant-accuracy-vram.svg">
  <img src="author/quant-accuracy-vram.svg" alt="Quant accuracy vs VRAM">
</picture>
*量化选择依据：UD-IQ4_XS 95.2% 精度、20.5GB 权重。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/engine-decision.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/engine-decision.svg">
  <img src="author/engine-decision.svg" alt="Engine selection">
</picture>
*引擎选型：Strata 包专家几何不对齐、Basalt Windows 包缺转换工具，最终用官方 llama.cpp nightly。*

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="author/dark/public-benchmark-comparison.svg">
  <source media="(prefers-color-scheme: light)" srcset="author/public-benchmark-comparison.svg">
  <img src="author/public-benchmark-comparison.svg" alt="Public benchmark comparison">
</picture>
*与公开数字对比（硬件和方法不同，仅供参考）。*

**未测**：`--moe-cache-mib` 专家部分卸载、MTP depth 2/3、视觉 `mmproj`、64K+ 上下文、Q4 KV、多卡、正式质量基准（PPL / GSM8K / BFCL）。原始 JSON 与复现脚本见[来源仓库](https://github.com/lifeidle/Qwen4-35B-A3B-5090-Laptop-24GB/tree/main/benchmarks)。

## 1. 矩阵总览

| # | 硬件 | 引擎 | 量化 / 精度 | 上下文 | 解码 tok/s | 预填充 tok/s | 质量指标 | 显存 / 内存 | 来源 |
| ---: | --- | --- | --- | ---: | --- | ---: | --- | --- | --- |
| **★** | **RTX 5090 Laptop 24GB** | **llama.cpp b12973** | **UD-IQ4_XS + MTP depth 1，Q8 KV** | **32K** | **84–157（代码/推理 133–157）** | **3,391–4,033 @2K–16K；30K 3,766** | **MTP +22.5%，draft 接受约 94.6%** | **20,960 / 24,463 MiB（85.7%）** | **[作者自测](https://github.com/lifeidle/Qwen4-35B-A3B-5090-Laptop-24GB)** |
| 1 | B200 | llama.cpp | Unsloth UD-IQ4_XS | — | 172.3 (tg128) | 6,148 (pp4096) | 准确率 95.2%，KLD 0.0532，Top-1 91.83% | 驻留 20.5 GB | [Unsloth 指南](https://unsloth.ai/docs/models/qwen4) |
| 2 | B200 | llama.cpp | Unsloth UD-Q4_K_XL | — | 167.3 | 7,533 | 95.0%，KLD 0.0375，Top-1 93.20% | 驻留 24.7 GB | [Unsloth 指南](https://unsloth.ai/docs/models/qwen4) |
| 3 | RTX 5090 32GB | llama.cpp | UD-Q4_K_XL + MTP | — | 224.0 code / 205.3 prose（无 draft 174.9 / 168.6） | — | depth 2 接受率 0.68 | 32 GB | [Unsloth 指南](https://unsloth.ai/docs/models/qwen4) |
| 4 | RTX 5090 32GB | Basalt | NVFP4 pack + MTP | 262K | 351 对话 / 439 结构化 / 298 散文（MTP 关 242） | 16,390 @16.7K | KLD 0.0196–0.0230，Top-1 95.2–95.7% | 全专家驻留 | [Basalt PR #1263](https://github.com/jesdga95/basalt/pull/1263) |
| 5 | RTX 5090 32GB | Basalt / llama.cpp | UD-Q4_K_M GGUF | 512 | 206.4 / 204.6；llama.cpp b12973 187.5 / 190.2，加 MTP 219.9 / 207.3 | — | 生成连贯，未跑质量套件 | 加载 21.4 GiB | [Basalt PR #1258](https://github.com/jesdga95/basalt/pull/1258) |
| 6 | RTX 5060 Ti 16GB | Basalt | NVFP4 pack + MTP | — | 104 对话 / 139 结构化 / 100 散文 | — | 专家命中率 99.5% | 13.7 GiB 卡上 + 6.0 GiB RAM | [Basalt PR #1263](https://github.com/jesdga95/basalt/pull/1263) |
| 7 | RTX 3090 24GB | llama.cpp | UD-Q4_K_XL，F16 KV，draft-MTP，`-cmoe` 卸载 | 35K | 60.0 | — | xhigh 思考，opencode 中生成 | 24 GB | [llamaperf 用户报告](https://llamaperf.com/report/61a14a43-e42d-4358-9f70-664768f3463a) |
| 8 | RTX 3090 24GB | llama.cpp b12973 | UD-IQ4_XS | 57,344 | 109.6 基线 / 147.6 原生 MTP | 2,371 / 2,179 | 96/96 greedy MTP 一致 | 24 GiB + 32 GiB DDR3 RAM | [UnsignedChad/qwen4-freetoken-mtp](https://github.com/UnsignedChad/qwen4-freetoken-mtp) |
| 9 | RTX 3090 24GB | FreeToken 0.2.3 | UD-IQ4_XS + 外部 Q8_0 MTP 头 | 8K / 57K | 177.0 offload / **198.0 fused** | 148 / **3,678** | 96/96 greedy 一致，短提示接受 103/168 proposed | 同上 | [同上](https://github.com/UnsignedChad/qwen4-freetoken-mtp) |
| 10 | RTX 5080 16GB | llama.cpp | UD-IQ2_XXS + IQ4_NL Engram | 131K | ~120 | — | 2-bit，质量下降 | 11.9 GB 权重 + 11.5 GB 表在盘/RAM | [Jfish123 Smart-16GB](https://huggingface.co/Jfish123/Qwen4-35B-A3B-Smart-16GB-GGUF) |
| 11 | RTX 5080 16GB | llama.cpp | UD-IQ1_M + IQ4_NL Engram | 262K | ~89 | ~3,900 | 1-bit 类，只为超长上下文 | 10.8 GB + 11.5 GB | [Jfish123 256K-16GB](https://huggingface.co/Jfish123/Qwen4-35B-A3B-256K-16GB-GGUF) |
| 12 | 3× V100 16GB | Strata q4_lite | UD-Q4_K_M | 32K–1M | 100.6–104.3；1M 时 110–120 | 4K 2,550–2,626 / 16K 4,490–4,756 / 长提示 2,883 | needle 检索正确 | 48 GiB 总显存 | [Strata PR #7774](https://github.com/Niko1221/Strata/pull/7774) |
| 13 | 1× V100 16GB | Strata q4_lite | UD-Q4_K_M | 256K | 77.8 | 2,498–2,606 | — | 16 GiB | [Strata PR #7774](https://github.com/Niko1221/Strata/pull/7774) |
| 14 | Mac M5 Ultra 96GB | Strata Metal | UD-IQ4_XS | 200K | ~150 无 draft；MTP 147 / 167 / 215 / 230 | 4,700 @200K | 200K 口令召回正确 | 23–26 GiB wired | [Strata PR #7774 评论](https://github.com/Niko1221/Strata/pull/7774#issuecomment-7400735313) |
| 15 | Mac M5 Max 128GB | MLX | Unsloth MLX 4-bit | 512 / 4,096 | 75 / 69 | 2,711 / 3,977 | KLD 0.0432，Top-1 92.80%，PPL +3.94% | 峰值 35.0 / 36.2 GB | [Unsloth 指南](https://unsloth.ai/docs/models/qwen4) |
| 16 | MI355X (gfx950) | TokenSpeed | AMD Quark MXFP4 + monokernel | 8K/1K | 673 / user（c1），TTFT 0.115 s | — | GSM8K 94.5%，batch16 TPOT 5.0→3.2 ms | 服务器级 | [TokenSpeed PR #4173](https://github.com/lightseekorg/tokenspeed/pull/4173) |
| 17 | MI355X | SGLang | BF16 + EAGLE monokernel | ISL 8192 / OSL 1024 | c1 494.3（+41.6%），c4 1,007.8（+11.1%） | — | P90 交互性 +22–28% | 服务器级 | [sgl-amd PR #254](https://github.com/sgl-project/sgl-amd-mono/pull/254) |
| 18 | 2× B200 | vLLM Dynamo | FP8 recipe | 1M | 未公开吞吐 | — | 文本/图像/视频/工具调用均通过 | 2×B200 | [Dynamo PR #20058](https://github.com/ai-dynamo/dynamo/pull/20058) |
| 19 | RTX 4090D 24GB | Strata 0.2.27 q4_lite | Balanced 22.64GB + PLE-Q4 + MTP | 32K / int8 KV | 132–143 对话，**167.7 持续解码** | 1,572 / 1,581 / 1,490 @512/4K/16K | 专家驻留 ~97%；MTP +27.6–62.3%；3/3 needle | 25.45 / 25.76 GB | [中文社区实测](https://mp.weixin.qq.com/s?__biz=MzAxNDMyODIzNA==&mid=2453330553&idx=1&sn=0d2a00ebe72030090615618856dbce3b) |
| 20 | RTX 5090 32GB | Strata 0.2.26 Ultra vs llama.cpp b12977 | `.strata` Ultra vs UD-Q4_K_XL | 256K | **157/133（Strata）** vs 62.8/57.7（llama） | 3,520/3,488（llama） vs 3,120/1,920（Strata） | 同机同 prompt，引擎体验对比；量化方案不同 | 128 GB RAM | [Mykola Aleksandrov](https://www.mykolaaleksandrov.dev/posts/2026/12/strata-vs-llamacpp-qwen4) |
| 21 | 2× RTX 3090 48GB | vLLM FP8 TP=2 + MTP3 | FP8 + FP8 KV | 262K | **202.8**（48K），192.7 @262K | **6,903**（48K），6,621 @262K | 无 MTP 掉到 ~113；4 slot | 46 GiB VRAM + 42 GiB RAM | [llamaperf](https://llamaperf.com/report/ff85ada4-b70f-41a4-8570-09ee351b8923) |
| 22 | 2× RTX 3090 48GB | exllamav3/TabbyAPI | EXL3 5.13 bpw | 262K | 150.0（48K），138.5 全深度 | **7,333 / 6,975** | 同机对照第 21 行 | — | [同上](https://llamaperf.com/report/ff85ada4-b70f-41a4-8570-09ee351b8923) |
| 23 | 2× RTX 3090 48GB | vLLM qwen4 + DFlash2 | Tech2wild W4A16 + FP8 PLE | 262K / 491K | 329.4 代码 / 152.2 散文 | — | NLL 0.979 vs FP8 参考 0.987；Top-1 92.7% | 12 GiB/卡 | [tonyd2wild](https://github.com/tonyd2wild/Qwen4-35B-A3B-RTX3090) |
| 24 | RTX 3090 24GB | inference.rs | UD-IQ4_XS | 128K | **141** → MTP2 189 → DFlash2 **265** | — | KLD 0.0652（R1 recipe 0.0610） | 128 GB DDR4 | [llamaperf](https://llamaperf.com/report/94929935-5e8d-4b59-9d07-98228a99f368) |
| 25 | RTX 4090 24GB | llama.cpp b12973 | UD-Q4_K_XL + MTP1 | 32K | 149.6（无 MTP 127.6） | 5,233 | agent 12/12；MTP 在 12GB 5070 上无收益 | 24 GB + 11.5GB engram RAM | [llamaperf](https://llamaperf.com/report/5e26a1ef-0321-4e6a-b057-3aef937a5cdf) |
| 26 | RTX 4090 / 3090 24GiB | seppia v0.5.0 | UD-IQ4_XS + DFlash2 + seal2 KV | 32K / 512K / **1M** | 峰值 **854.3**（4090 HumanEval）/ 598.3（3090）；470.0 实时对话 | 18,891 @4K（4090 fp8）；12,733 @512K（seal2） | 1M 上下文 23.0/22.4 GiB 装下；needle 2/2；854 是短提示峰值，不可与长上下文比 | 23.0 GiB | [sfumato-ai/seppia](https://github.com/sfumato-ai/seppia) |
| 27 | RTX 4070 12GB / 4070+3060 | Strata 0.2.26 vs llama.cpp b12974 | ggml-org Q4_K_M | 64K / 256K | **104**（Strata 单卡）vs 46.5（llama）；双卡 75 vs 21 | 248K prompt：Strata 93 s vs llama 4:49 | 2014 Xeon X99 + 128GB DDR3；Strata 2.9 J/token vs llama 4.5 | 40–52 GB RAM | [Gian Luca Bailo](https://wpnews.pro/news/qwen4-on-a-2014-xeon-reaches-104-tokens-per-second-strata-against-llama-cpp) |
| 28 | M5 Max 36GB | oMLX v0.8.5 | oQ4e + MTP | 1K / 16K | 127.0 @1K，峰值 149.5 @16K | 3,138 @4K | MTP 关 64.6；oQ3e 58.5 | 21.9–27.3 GB | [RigBase/oMLX](https://getrigbase.com/builds/omlx-m5-max-32c-36gb-qwen4-35b-a3b-oq4e-mtp) |
| 29 | 2× RTX 3060 12GB | llama.cpp master | UD-IQ4_XS + q4_0 KV | 8K / 128K | 89.9 / 58.5 | 1,190 | 张量切分 85.9；4/40 层 offload 从 77 崩到 12 | 24 GB + 64 GB | [llamaperf](https://llamaperf.com/report/6b8ef608-7fde-4a10-8a79-381994724334) |
| 30 | RTX 4090 24GB + 32GB RAM | LM Studio | UD-IQ4_XS，q8_0 KV，`--n-cpu-moe 6` | 165,888 | 67–84（中位 76） | — | 252K 输入（含图）TTFT 76.8 s；MTP 代码 74→93 | 24 GB | [llamaperf](https://llamaperf.com/report/c556d1bd-8f4a-486a-b8d0-8a9dac0b9224) |
| 31 | RX 7600 8GB + 60GB RAM | llama.cpp HIP | Q4_K_XL，q8_0 KV，`--n-cpu-moe 99` | 64K | 24–31 | 394（batch 2048） | 16K/33K/61K/130K 召回 4/4；TurboQuant KV 反慢 20% | 8 GB | [llamaperf](https://llamaperf.com/report/443fac61-2aa9-4480-8975-6ae88be0daa5) |
| 32 | RTX 3090 24 GiB | llama.cpp b13023 CUDA 12.8 | ggml-org Q4_K_M，Q8_0 KV，`--n-cpu-moe 4`，MTP 关闭 | 131,072 | 43.627 | 2081.853 | 256 输出；TTFT 62994.079 ms | 21533 MiB（采样）/ 62 GiB RAM | [社区实测](community/rtx3090-llamacpp-b13023/README.md) |
| 33 | RTX 3090 24 GiB | llama.cpp b13023 CUDA 12.8 | ggml-org Q4_K_M，Q8_0 KV，`--n-cpu-moe 4`，MTP 1 | 131,072 | 66.846 | 1992.121 | 256 输出；TTFT 65830.922 ms；草稿接受率 83.21% | 23767 MiB（采样）/ 62 GiB RAM | [社区实测](community/rtx3090-llamacpp-b13023/README.md) |
| 34 | RTX 3090 24 GiB | llama.cpp b13023 CUDA 12.8 | ggml-org Q4_K_M，Q8_0 KV，`--n-cpu-moe 4`，MTP 2 | 131,072 | 70.068 | 1986.161 | 256 输出；TTFT 66027.581 ms；草稿接受率 65.16% | 23769 MiB（采样）/ 62 GiB RAM | [社区实测](community/rtx3090-llamacpp-b13023/README.md) |
| 35 | RTX 3090 24 GiB | llama.cpp b13023 CUDA 12.8 | ggml-org Q4_K_M，Q8_0 KV，`--n-cpu-moe 4`，MTP 3 | 131,072 | 60.058 | 1975.219 | 256 输出；TTFT 66395.007 ms；草稿接受率 47.77% | 23769 MiB（采样）/ 62 GiB RAM | [社区实测](community/rtx3090-llamacpp-b13023/README.md) |
| 36 | RTX 4060 Ti 16GB（Ada sm_89） | Basalt 0.5.7 社区 Ada 构建 | UD-Q4_K_XL v3（含 MTP drafter） | 8K/32K/128K/256K/512K | 65.7 @8K int8；58.6 @32K k8v4；52.5 @128K；46.9 @256K；42.9 @512K | 3,214 @8K；2,791 @32K；2,870 @128K；2,683 @256K；2,381.5 @512K | Hybrid MTP 8K：code 99.6（depth2）/ json 114.3（depth3）；512K SSD 会话恢复 233.89→17.54 s（单次） | 峰值 13,893 MiB + 32GB DDR5 RAM | [社区 issue #2](community/rtx4060ti-16gb-basalt/README.md) |
| 37 | RTX 4060 Ti 16GB（Ada sm_89） | Basalt 0.5.7 社区 Ada 构建 | UD-Q4_K_XL v3，`q4_0` KV | 1,048K（实验） | 29.3–30.8 | 2,043–2,080 | 需短校验提示才 PASS；无提示曾失败；非 1M 可靠性结论 | 同上 | [社区 issue #2](community/rtx4060ti-16gb-basalt/README.md) |
| 38 | RTX 4060 Ti 16GB（Ada sm_89） | Basalt 0.5.7 社区 Ada 构建 | UD-Q4_K_XL v3，teacher-forced BF16 | — | — | — | KLD 0.068–0.082 / top-1 94.75–95.06%（短）；13–21K KLD 0.114–0.167 / top-1 88.54–89.58%；非"保留智能百分比" | — | [社区 issue #2](community/rtx4060ti-16gb-basalt/README.md) |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="dark/qwen4-rtx3090-freetoken.png">
  <source media="(prefers-color-scheme: light)" srcset="qwen4-rtx3090-freetoken.png">
  <img src="qwen4-rtx3090-freetoken.png" alt="RTX 3090 多引擎实测对比">
</picture>
*图：UnsignedChad 仓库的 RTX 3090 短提示解码 / 长提示耗时对比，来源见上表第 8–9 行。*

## 2. 量化质量基线（Unsloth 全 21 档）

B200 上的 llama-bench 同一口径，完整表格见 [README 第 2 节](../README.md#2-unsloth-dynamic-v31-gguf-全量对照)。关键拐点：

| 量化 | 准确率 | KLD | Top-1 | pp4096 | tg128 | 驻留权重 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| UD-IQ3_XXS | 94.8% | 0.0760 | 89.96% | 6,881 | 163.1 | 17.2 GB |
| UD-IQ4_XS | 95.2% | 0.0532 | 91.83% | 6,148 | 172.3 | 20.5 GB |
| UD-Q4_K_XL | 95.0% | 0.0375 | 93.20% | 7,533 | 167.3 | 24.7 GB |
| UD-Q6_K_XL | 94.9% | 0.0247 | 94.52% | 7,119 | 167.9 | 30.5 GB |
| UD-Q8_K_XL | 94.8% | 0.0171 | 95.49% | 7,727 | 152.5 | 40.5 GB |

BF16 参考准确率 95.3%。4-bit 已在 1 个百分点噪声内。

> **跨模型质量对比**：相关内容已移出本仓，独立为 llm-kill-zone 项目。⚠️ 跨发布方协议不同，只比曲线形状不比绝对高度。
>
> **同测试绝对分数矩阵**：相关内容已移出本仓，独立为 llm-kill-zone 项目。⚠️ 面板内可严格横比，面板间只比形状。

## 3. 按引擎细分

**llama.cpp**
- 24GB 消费卡开 `--moe-cache-mib`：131–138 tok/s；不开 69–72；16GB 127，8GB 95。
- MTP 深度 2 最快（`--spec-draft-n-max 2`），深度 3/4 变慢；专家溢出到 CPU 时改回 1。
- 3090 上 UD-IQ4_XS：基线 109.6 → 原生 MTP 147.6 → FreeToken fused 198.0 tok/s。
- 3090 上 UD-Q4_K_XL + `-cmoe` + draft-MTP：60 tok/s @35K 上下文（社区单例）。
- **`--load-mode none` 几乎翻倍 prefill**（对比默认 mmap 加载）；源码编译需 PR #33626 之后，首个构建 B12969。
- KV 精度不是越高越好：2080 Ti 上 q4_0 KV 72.6 tok/s，q8_0 只有 54.5（后者挤掉专家权重）。
- 14GB expert cache + 不用 mmap：3090 256K + Q8 KV 从 32.7 → **109.7 tok/s**；22.1 GB 显存 / 38 GB RAM / 零 swap。
- Windows 8–12GB 卡避免溢出到 Shared GPU Memory，留 ~1.5 GB 余量，否则掉到 7–15 tok/s。

**Basalt**
- NVFP4 pack：5090 32GB 对话 351 tok/s；16GB 5060 Ti 104 tok/s，专家命中率 99.5%。
- 能直接跑 Unsloth GGUF（UD-Q4_K_M），但 PR #1258 未合并；缺 profile 会误报显存不足，见 FAQ。
- 上游正式分支仍仅支持 Blackwell（sm_120，PR #1263 未合并）；**社区已有 Ada `sm_89` 适配的 CUDA 13 构建**：RTX 4060 Ti 16GB + UD-Q4_K_XL v3 实测 8K 65.7 / 512K 42.9 tok/s，MTP 后 JSON 114.3（[issue #2](community/rtx4060ti-16gb-basalt/README.md)）。这不等于 3090/4090 已验证，仍属单实例。
- Windows + CUDA 13.1 编译需 VS2022 工具集（VS2026 会崩），默认设置会吃满 32GB 内存。

**Strata（已正式发布，0.2.26 起内置 Qwen4 family；CLI 0.1.74+）**
- q4_lite 几何 + UD-Q4_K_M：1–3× V100 16GB 实测 77.8–104.3 tok/s；Mac Metal UD-IQ4_XS ~150 tok/s，MTP 後 147–230。
- 1M 上下文 needle 召回正确，KV 固定 3.09 GiB；MTP 作为 0.38 GB sidecar 随包提供。
- 三种包：`Compact 11.49GB/89.3%`、`Balanced 22.64GB/96.788%`、`Ultra 28.08GB/97.6%`（next-token 一致率，官方 36 提示口径）；PLE 查表独立 GGUF（Q4 11.52GB / Q8_0 21.76GB）。
- **引擎特性：decode 2.3–2.5× llama.cpp，但长 prefill 慢 1.8×**，交叉点约 50K token；优势来自显存专家缓存（95–99%）+ 8-bit KV 流式驻留，suffix drafting 只值 3–6%。
- 坑：Qwen4 family 仅 0.2.26+；旧独立 CLI 看不到模型；`.strata` 包走 `strata-q4-lite.exe`，GGUF 走 `strata.exe`；128GB RAM 机器自动选 Q8_0 PLE（下载从 ~40GB 涨到 ~50GB）；`drafts_offered` 指标不可靠，看引擎日志。

**seppia / tqllm（C++ 裸引擎）**
- seppia v0.5.0：UD-IQ4_XS + seal2 KV + DFlash2，单张 24GiB 卡 1M 上下文，needle 2/2；3090 同 UD-IQ4_XS 下 code 598.3 tok/s 对比 tqllm 278.0、llama.cpp 冷 prefill 4,085。
- 12/16 GiB 低显存 via per-expert GPU LRU：16 GiB plain 149 → DFlash2 470.9；12 GiB plain 125.3 → DFlash2 280.9 tok/s，top-1 18/18 一致、KL=0。
- ⚠️ 854/598 tok/s 是 HumanEval 短提示 + 块扩散草稿峰值，不与常规 decode 直接比较。

**服务端引擎（非消费卡）**
- TokenSpeed MI355X MXFP4：673 tok/s/user，GSM8K 94.5%。
- SGLang MI355X BF16 EAGLE monokernel：c1 吞吐 +41.6%，c4 +11.1%；5090 NVFP4 官方 248.7 tok/s。
- 2×3090 vLLM FP8：202.8 tok/s、6,903 prefill；DFlash2 比 MTP 快 76%（代码）。
- vLLM Dynamo 2×B200 FP8：功能验证通过，未公开吞吐。

## 4. 如何贡献一行数据

请按 [`benchmarks/README.md`](benchmarks-README.md) 的模板填写：GPU / 显存 / 内存 / 驱动 / 引擎版本 / 量化 / 上下文 / KV 精度 / MTP 深度 / 峰值显存 / pp / tg / 命令 / 来源链接。要求：
- 一行一个配置，不要混算不同提示词或不同批次；
- 保留原始数值，不四舍五入成“约”；
- 有公开仓库或 issue 链接的，优先引用链接而不是转述。

## 5. 来源清单

- **[作者自测仓库：RTX 5090 Laptop 24GB](https://github.com/lifeidle/Qwen4-35B-A3B-5090-Laptop-24GB)**（原始 `results.json`、复现脚本、8 张图表）
- [Unsloth 官方 Qwen4 指南](https://unsloth.ai/docs/models/qwen4) 与 [模型仓库](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)
- [ggml-org 官方 GGUF](https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF)
- [Strata PR #7774](https://github.com/Niko1221/Strata/pull/7774)
- [Basalt PR #1263](https://github.com/jesdga95/basalt/pull/1263) · [PR #1258](https://github.com/jesdga95/basalt/pull/1258) · [issue #1256](https://github.com/jesdga95/basalt/issues/1256)
- [UnsignedChad/qwen4-freetoken-mtp](https://github.com/UnsignedChad/qwen4-freetoken-mtp)
- [Jfish123 16GB](https://huggingface.co/Jfish123/Qwen4-35B-A3B-Smart-16GB-GGUF) · [256K](https://huggingface.co/Jfish123/Qwen4-35B-A3B-256K-16GB-GGUF)
- [llamaperf RTX 3090 报告](https://llamaperf.com/report/61a14a43-e42d-4358-9f70-664768f3463a) · [llamaperf Qwen4 模型页](https://llamaperf.com/model/qwen4)（110+ 社区报告）
- [TokenSpeed PR #4173](https://github.com/lightseekorg/tokenspeed/pull/4173) · [sgl-amd PR #254](https://github.com/sgl-project/sgl-amd-mono/pull/254) · [Dynamo PR #20058](https://github.com/ai-dynamo/dynamo/pull/20058)

**2026-12-06 新增来源（个人仓库 / 社区实测）**
- [sfumato-ai/seppia](https://github.com/sfumato-ai/seppia)（C++20/CUDA，24GiB 单卡 1M 上下文）
- [tonyd2wild/Qwen4-35B-A3B-RTX3090](https://github.com/tonyd2wild/Qwen4-35B-A3B-RTX3090) · [Tech2wild W4A16-FP8PLE](https://huggingface.co/Tech2wild/Qwen4-35B-A3B-W4A16-FP8PLE)
- [Mykola Aleksandrov：5090 Strata vs llama.cpp](https://www.mykolaaleksandrov.dev/posts/2026/12/strata-vs-llamacpp-qwen4)
- [Gian Luca Bailo：2014 Xeon + Strata vs llama.cpp](https://wpnews.pro/news/qwen4-on-a-2014-xeon-reaches-104-tokens-per-second-strata-against-llama-cpp)
- [Strata 4090D 24G 中文实测](https://mp.weixin.qq.com/s?__biz=MzAxNDMyODIzNA==&mid=2453330553&idx=1&sn=0d2a00ebe72030090615618856dbce3b)
- [oMLX 社区 M5 Max / M3 Ultra / M4 Pro](https://getrigbase.com/models/qwen4-35b-a3b/) · [QDNA 部署综述](https://qdna.fr/en/blog/qwen4-27b-qwen4-max)
- [AtomicChat Uncensored GGUF 质量数据](https://huggingface.co/datasets/AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF-public-metrics)（编辑版，KLD 不与 Unsloth 原版混算）

> 采集日期：2026-12-04，2026-12-06 增补。引擎和量化更新很快，引用数字请以链接原文为准。⚠️ 跨来源数字不可混算；峰值（短提示+块扩散草稿）与常规长上下文 decode 不是同一口径。
