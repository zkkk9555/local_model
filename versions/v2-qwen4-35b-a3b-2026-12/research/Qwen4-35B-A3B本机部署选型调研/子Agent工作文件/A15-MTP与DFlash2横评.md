# A15｜Qwen4-35B-A3B：MTP 与 DFlash2 可比性能横评

> 独立复核快照：2026-12-07 23:59（Asia/Shanghai）。目标机口径：RTX 4060 Ti 8 GB、Ryzen 7 7800X3D、32 GB DDR5-6000、Windows 11。
>
> 本文只比较能说明“同一任务、同一显存档、同一主模型”的数据。运行时不同、KV 不同、量化不同、并发不同或上下文未披露的数字不放进硬比较；仍列出时必须保留全部混杂项。

## 1. 一句话结论

**MTP 仍应是 4060 Ti 8 GB + Windows 的默认档；DFlash2 可以推荐为“代码/JSON 的受控实验档”，但不能仅凭现有公开证据推荐为本机默认或唯一方案。**

关键理由：

1. **12 GB 同机证据支持 MTP**：PolyStrata 在 RTX 4070 SUPER 12 GB 上、同一 `strata-poly` 引擎和同一主模型内，MTP 的 chat/agent decode 分别比 DFlash2 快 15.1%/18.7%，且少占 542 MiB 草稿显存。
2. **8 GB Windows 已出现 DFlash2 正面证据**：RTX 5060 Ti 8 GB、`UD-IQ4_XS`、32K、q4 KV、单槽时，DFlash2 n=4 在 code/prose/JSON 上分别比 MTP n=2 快 12.9%/7.2%/8.2%。但这是 `sm_120`、GDDR7、PCIe 5.0 的 5060 Ti，不是 4060 Ti。
3. **实现仍未闭环**：llama.cpp Qwen4 DFlash2 专用 PR #33695 在本次复核时仍为 Open。8 GB 社区结果使用 `b12977`，其是否包含正确 `attn_mix` target tap 尚未由其日志证明。
4. **4060 Ti 没有同配 A/B**：没有公开的 4060 Ti 8 GB + Windows + 同一主模型/量化/KV/上下文/并发下的 MTP vs DFlash2 日志。

## 2. 可比性门槛

一条数字进入“硬比较表”，至少要有：

- 硬件：GPU 型号与显存；尽量有 CPU、RAM、OS、驱动/后端。
- 主模型：仓库、量化档、是否微调/abliterated。
- drafter：MTP 深度，或 DFlash2 权重量化/深度/block。
- KV：类型与上下文上限；实际任务上下文另列。
- 并发：单槽/多槽；batch 设置。
- 任务：code、edit、thinking、chat、agent、prose、JSON、NIAH 等。
- baseline：无草稿、MTP 或 DFlash2，必须明确哪一臂是基准。

缺一项仍可给方向，但不能据此写“某方案全面更快”。

## 3. 最接近可部署的同机比较

### 3.1 RTX 5060 Ti 8 GB / Windows：32K 单槽，同一引擎

来源：`Travellerr0x/qwen4-35b-8gb-vram` 的 `ULT_mtp2_*` 与 `ULT_df2n4_*` JSON。

共同项：

- GPU：RTX 5060 Ti 8 GB，`sm_120`；Windows 11；i7-12700F；32 GB DDR5-4800。
- 主模型：`unsloth/Qwen4-35B-A3B-GGUF` `UD-IQ4_XS`。
- KV：`q4_0/q4_0`。
- 上下文：32,768；`-np 1`；`-b 2048 -ub 128`；`temp=0`。
- CPU/缓存：7 线程、排除 Core 0、`--moe-cache-cpu-share 0.94`、`-lm none --lazy-mode auto`。
- baseline：MTP n=2。

| 任务 | 输出上限 | MTP n=2 | DFlash2 n=4 | DFlash2 相对 MTP | 说明 |
|---|---:|---:|---:|---:|---|
| code_gen | 600 | 72.88 tok/s | 82.27 tok/s | +12.9% | DFlash2 Q8_0 drafter；MoE cache 3450 MiB |
| prose_explain | 512 | 61.93 tok/s | 66.36 tok/s | +7.2% | 同上 |
| json_structured | 600 | 74.76 tok/s | 80.90 tok/s | +8.2% | 两臂都被 600-token 上限截断；JSON 有效性未通过 |

接受率：

| 任务 | MTP | DFlash2 |
|---|---:|---:|
| code_gen | 355/488 = 72.7% | 397/804 = 49.4% |
| prose_explain | 262/496 = 52.8% | 289/885 = 32.7% |
| json_structured | 363/470 = 77.2% | 393/823 = 47.8% |

**怎么读：** 这是一条“实际部署级”比较，不是“纯算法隔离”比较。DFlash2 多占了独立 drafter，因此 MoE cache 必须从 MTP 臂的 3950 MiB 降到 3450 MiB；验证宽度也不同（n=2 vs n=4）。但它同时满足同一 GPU/系统、同一主模型/量化、同一 KV/上下文、同一任务和单槽，足以说明：**在 8 GB Windows 上，DFlash2 不是必然装不下或必然更慢，代码/JSON 有真实的正面部署证据。**

不能外推到 4060 Ti 的原因：

- 5060 Ti 8 GB 的 GDDR7 标称带宽 448 GB/s，实测 D2D 367.4 GB/s；4060 Ti 8 GB 是 GDDR6 288 GB/s。
- 5060 Ti 为 PCIe 5.0 x8，实测 H2D 18.19 GB/s；4060 Ti 为 PCIe 4.0 x8。
- 5060 Ti 使用 `sm_120` CUDA 13.3；4060 Ti 是 `sm_89`。
- 没有中文长 prompt、Windows Qwen4 CUDA 既有崩溃 issue、32 GB RAM 余量下的 DFlash2 数据。

### 3.2 RTX 4070 SUPER 12 GB：MTP 直接胜出

来源：`simplexai-labs/PolyStrata` Issue #526。

共同项：

- GPU：RTX 4070 SUPER 12 GiB，Thunderbolt 4 eGPU，PCIe 4.0 x4。
- Host：Ryzen 7 8745HS、60.6 GiB RAM、Ubuntu 26.04.1。
- 引擎：`strata-poly` CUDA `sm_89`，commit `df2c3ff3002c`。
- 主模型：`SC117/Qwen4-35B-A3B-abliterated-UD-GGUF`，`UD-Q2_K_XL`；注意它是 Unsloth 量化的 abliterated 派生，不是 stock Unsloth 文件。
- MTP：内嵌 `blk.40`，Q4_K。
- DFlash2：RadixArk Q8_0、5 层、block=8，占 542.1 MiB VRAM。
- KV：`q8_0`；最大上下文 196,608；`--lock-experts`；预留 1024 MiB VRAM；8 线程；thinking off；T=0。
- baseline：MTP。
- 并发：**未明确写出**；不能把 `tok/s` 当作高并发吞吐。

| 任务 | 上下文 | MTP | DFlash2 | MTP 相对 DFlash2 | 结论 |
|---|---:|---:|---:|---:|---|
| chat decode | 上限 196K，实际任务上下文未披露 | 92.8 tok/s | 80.6 tok/s | +15.1% | MTP 胜 |
| agent decode | 上限 196K，实际任务上下文未披露 | 120.2 tok/s | 101.3 tok/s | +18.7% | MTP 胜 |
| agent 首 token | 同上 | 4.47 s | 4.74 s | −5.7% | MTP 胜 |
| 48K prompt decode | 48,102 token prompt | 92.0 tok/s | 73.5 tok/s | +25.2% | 单次长点，MTP 胜 |
| 98K prompt decode | 97,602 token prompt | 97.0 tok/s | 91.9 tok/s | +5.5% | 单次长点，MTP 胜 |
| 接受率 | 全部请求汇总 | 71.2%（1031/1449） | 45.8%（981/2140） | +25.3 pp | MTP 胜 |

**怎么读：** 12 GB 的核心问题不是草稿权重 542 MiB 本身，而是它挤掉主模型 expert cache。Issue 同文披露：DFlash2 臂 VRAM 中 5396/10240 个 routed experts，MTP 臂 5952/10496 个；去掉 DFlash2 后能多驻留 556 个专家。因此在该 12 GB 机器上，MTP 同时有更高接受率和更大主模型热工作集。

**限制：** Linux + eGPU，不是 Windows；主模型是 abliterated 派生；chat/agent 的实际任务上下文和并发未明示；无正确性/质量门。

### 3.3 RTX 3090 24 GB：任务分化

来源：llama.cpp PR #33695 评论中的 RTX 3090 CUDA 对照。

共同项：

- GPU：RTX 3090 24 GB，`sm_86`，CUDA。
- 主模型：Qwen4-35B-A3B `UD-IQ4_XS` + `engram-Q8_0` CPU PLE。
- KV：`q4_0`，最大上下文 196K；`-b 4096 -ub 1024`。
- MTP：`draft-mtp,ngram-mod`，n=2。
- DFlash2：Q4_K，n=7 + `ngram-mod`。
- baseline：MTP n=2 + ngram-mod。
- 正确性门：4/4 行通过。

| 任务 | 上下文/并发 | MTP n=2 | DFlash2 Q4_K n=7 | 胜者 |
|---|---|---:|---:|---|
| Code Decode | 上下文未披露；并发未披露 | 162.7 tok/s | 132.3 tok/s | MTP |
| Code Edit | 上下文未披露；并发未披露 | 250.5 tok/s | 279.7 tok/s | DFlash2 |
| Think Decode | 上下文未披露；并发未披露 | 174.8 tok/s | 196.4 tok/s | DFlash2 |
| 15K prefill/decode | 15K；并发未披露 | 4,227 / 150.1 | 4,398 / 131.5 | prefill DFlash2，decode MTP |
| 61K prefill/decode | 61K；并发未披露 | 3,877 / 129.9 | 4,095 / 108.2 | prefill DFlash2，decode MTP |
| c=4 aggregate | 上下文未披露；并发 4 | 126.6 tok/s | 98.2 tok/s | MTP |

**裁决：** 24 GB 上也不是“DFlash2 全胜”。短代码和并发聚合偏 MTP；代码编辑、thinking 偏 DFlash2。缺少短任务上下文与采样参数，不能把差值写成本机预测。

### 3.4 Intel Arc Pro B70 32 GB / Windows Vulkan：同配置直接对照

来源：`foobarbif/Qwen4-35B-A3B-DFlash2-GGUF` 模型卡。

共同项：

- GPU：单张 Intel Arc Pro B70 32 GB，Windows 10，Vulkan。
- 主模型：`Qwen4-35B-A3B-Q4_K_M`。
- KV：F16；batch 4096，ubatch 2048；`-np 1`。
- 配置上下文：131K；NIAH 另测 10.6K/42.1K。
- T=0；每任务 512 decode tokens；3 次。
- baseline：plain（无草稿）。
- MTP：n=3、p=0.5。
- DFlash2：Q8_0 drafter；n=2/3/4/7。

| 任务 | plain | MTP n=3 | DFlash n=2 | DFlash n=3 | DFlash n=4 | DFlash n=7 |
|---|---:|---:|---:|---:|---:|---:|
| Code | 78.6 | 77.5 | 105.5 | 109.7 | 112.5 | 99.5 |
| Math | 78.5 | 79.0 | 117.8 | 130.5 | 139.4 | 138.2 |
| Explain | 76.7 | 65.6 | 77.7 | 74.2 | 68.7 | 57.9 |
| Agentic | 77.5 | 73.4 | 87.3 | 84.7 | 82.3 | 70.1 |
| 10.6K NIAH decode | 72.9 | 79.3 | 80.1 | 85.4 | 89.8 | 72.5 |
| 42.1K NIAH decode | 69.2 | 76.8 | 84.7 | 77.9 | 78.3 | 68.3 |

**裁决：** 代码、数学、agentic 和长文检索 decode 偏 DFlash2；说明文/解释任务在 n≥3 后明显退步。该表是本文最干净的 32 GB 同引擎对照，但仍不能外推到 8 GB，因为 32 GB 不需要为 drafter 挤压 expert cache。

## 4. 只能做方向性参考的近比较

| 来源 | 硬件 | 主模型 / drafter | KV / 上下文 / 并发 | 任务 | baseline | 结果 | 为什么不能硬比 |
|---|---|---|---|---|---|---|
| PR #33695 评论，Mac Studio M5 Ultra | Apple M5 Ultra，Metal | `UD-Q6_K_XL`；MTP n=2 vs RadixArk Q8 DFlash n=6 | KV 未披露；58.5K 长 prompt；并发未披露；T=1 | 6 个短代码 + 4 个 58.5K 长 prompt | MTP n=2 | MTP：短 121–134、长 122–123；DFlash attn-mix：短 179–196、长 158–167 | KV 和并发缺失；Metal |
| PR #33695 评论，R9700 | Radeon AI PRO R9700 32 GB eGPU，Ubuntu | `UD-Q4_K_XL`；MTP2 vs DFlash Q8 n=3/7 | q8 KV；512-token prompt；单槽；serving context 未披露；T=0 | code/refactor/prose | no speculation | MTP2：103.5/108.9；DFlash n3：135.0/142.6；n7：153.6/184.0；prose n7 59.8 | 主模型和显存不贴近 8/12 GB |
| DGX Spark | GB10，121.6 GiB unified；256K；1/4 并发；thinking off；512 out | NVFP4 46.9 GB；vLLM MTP1 vs SGLang DFlash2 | vLLM FP8 KV vs SGLang BF16 KV | prose essay | MTP1（另一引擎） | 1 流：48.06 vs 49.10；4 流：140.9 vs 115.6 | **引擎和 KV 不同**；只能算部署级近比较，不能把差异归因于 MTP/DFlash2 |
| RadixArk 模型卡 | GB300 TP1；40,960 ctx；并发 64 | RadixArk NVFP4；BF16 DFlash2、BF16 KV | 40,960 / 64 / block=8 | GSM8K、MATH-500、AIME、HumanEval、MBPP、MT-Bench | 无 MTP 同表 | 仅接受长度：pooled greedy 4.664，T=1 4.354；coding 3.91 | 不报 tok/s，也无 MTP 同表；不能当吞吐 |
| Inco 博客 | Qwen3.8-27B / Muse Glimmer 等 | 其他模型 | 各自不同 | 通用 benchmark | autoregressive | Qwen3.8-27B 2.7–3.4× | **模型不同**，只能证明 DFlash2 方法存在，不能外推 Qwen4 |
| PR #33695 作者 probe | 作者未披露 GPU；Q8 embedding；F16 KV；并发未披露 | `UD-Q6_K`；DFlash Q8、depth 5 | 192-token probe；上下文未披露 | code/prose | no speculation | code 199→428；prose 200→196；合计 1.35× | 无 MTP baseline；GPU/并发/上下文缺失 |
| PolyStrata #526 RTX 4000 SFF Ada | 20 GB，Windows 11 | `UD-IQ4_XS`；MTP Q5_K vs DFlash Q8 | q8 KV；196K 上限；并发未披露 | chat/agent/长 prompt | MTP | chat 87.6 vs 78.8；agent 95.4 vs 77.5 | 20 GB，不是 12 GB；仍支持 MTP 胜出方向 |

## 5. 同任务/同显存/同主模型时怎么选

### 8 GB 显存

- **默认：MTP，n=1 或 n=2，单槽。**
- **DFlash2 可试：代码补全、代码编辑、JSON/工具调用；且必须保留足够 expert cache。**
- 8 GB 的证据只到“DFlash2 可运行且有正收益”，不是“任何 8 GB NVIDIA 都更快”：
  - RTX 5060 Ti 8 GB 的同引擎、同主模型、同 q4 KV、同 32K、单槽结果支持 DFlash2 n=4；
  - DFlash2 臂需要 3450 MiB MoE cache，而 MTP 臂能拿 3950 MiB；
  - 若 DFlash2 迫使 cache 再降一档，接受率收益可能被 expert miss 吃掉。
- **不建议：** `n=7/8`、F16 KV、BF16 drafter、长中文 prompt 一次上满。

### 12 GB 显存

- **默认仍选 MTP。**
- 现有唯一直接同引擎 12 GB A/B（RTX 4070 SUPER）在 chat/agent/长 prompt 上全部是 MTP 更快；DFlash2 的 542 MiB 草稿显存直接减少主模型热专家驻留。
- 只有当你锁定代码编辑/thinking 工作负载，并愿意以独立 A/B 证明接受率提升超过 expert cache 损失时，才选 DFlash2。

### 16–24 GB

- 24 GB RTX 3090 已出现任务分化：短代码/并发 MTP，代码编辑/thinking DFlash2。
- 16 GB 的 DFlash2 正面证据比 8/12 GB 多，但仍不能代替目标机测试。

### ≥32 GB / 全模型驻留

- 32 GB B70 上，DFlash2 在 code/math/agentic 上明显领先；prose/explain 在大深度下反而退化。
- 96 GB 级设备可把 DFlash2 当高吞吐候选，但仍应按任务和并发选，不是“越大越好”。

## 6. 对 4060 Ti 8 GB + Windows 的裁决

### 6.1 公开证据是否足以推荐 DFlash2

**不足以推荐为默认方案。**

可写成有条件的实验建议：

1. 先用 MTP1/MTP2、单槽、Q3/Q4 主模型、Q8 或 Q4 KV，确认 Windows 中文长 prompt 与 RAM/expert cache 稳定。
2. 仅在代码/JSON 任务上试 DFlash2：
   - 主模型 `UD-IQ3_K_XL` 或 `UD-IQ4_XS`；
   - Q8_0 草稿先测，若 VRAM 紧张再试 Q4_0；
   - `n-max=3` 或 `4` 起步，`n=7` 不进入本机默认；
   - 单槽；
   - 固定同 seed、同上下文、同 KV、同 `moe-cache-cpu-share`；
   - 记录 acceptance、decode、TTFT、峰值 VRAM、最低可用 RAM。
3. 必须与 MTP2 同机 A/B，并把“DFlash2 挤掉多少 MoE cache”写进结果。
4. 如果 DFlash2 需要把 `moe-cache-mib` 从可用 MTP 档降低超过 256–512 MiB，默认回退 MTP。

### 6.2 不能仅凭公开证据下的承诺

- 不能说“4060 Ti 8 GB 一定能达到 5060 Ti 的 82 tok/s”。
- 不能说“DFlash2 在 4060 Ti Windows 上已被端到端验证”。
- 不能说“PR #33695 已进入主线”。
- 不能说“DFlash2 在所有 8 GB 卡上都比 MTP 快”。

## 7. 证据索引

- llama.cpp PR #33695：<https://github.com/ggml-org/llama.cpp/pull/33695>
- PR 当前状态独立复核：`state=pullOpened`，最新可见 head `b50ae14ff36d3ffaafd098a4782bda202a6d96a0`。
- RadixArk 模型卡：<https://huggingface.co/RadixArk/Qwen4-35B-A3B-Dflash2>
- Inco DFlash2 博客：<https://inco.ai/blog/dflash2/>
- SGLang Qwen4 Cookbook：<https://docs.sglang.io/cookbook/autoregressive/Qwen/Qwen4-35B-A3B.md>
- PolyStrata 12 GB CUDA 对照：<https://github.com/simplexai-labs/PolyStrata/issues/526>
- 8 GB Windows 5060 Ti 工程：<https://github.com/Travellerr0x/qwen4-35b-8gb-vram>
- 8 GB 匹配 MTP JSON：<https://github.com/Travellerr0x/qwen4-35b-8gb-vram/blob/main/benchmarks/results/ULT_mtp2_lmNone_t7p_c3950_s094_q4kv.bench.json>
- 8 GB 匹配 DFlash2 JSON：<https://github.com/Travellerr0x/qwen4-35b-8gb-vram/blob/main/benchmarks/results/ULT_df2n4_lmNone_t7p_c3450_s094_q4kv.bench.json>
- Intel B70 模型卡：<https://huggingface.co/foobarbif/Qwen4-35B-A3B-DFlash2-GGUF>
- DGX Spark 近比较：<https://github.com/tonyd2wild/Qwen4-35B-A3B-DGX-Spark>

原始摘录与复核记录见：

- `原始取证/A15-primary-source-ledger.md`
- `原始取证/A15-polystrata-526-12gb.md`
- `原始取证/A15-8gb-windows-matched-bench.md`
- `原始取证/A15-pr33695-current-status.md`

## 8. 缺口回执

| 编号 | 缺口 | 类别 | 能否补派 | 处置建议 |
|---|---|---|---|---|
| A15-G01 | 无 `RTX 4060 Ti 8 GB + 32 GB + Windows 11 + 同主模型/同 KV/同上下文/同并发` 的 MTP vs DFlash2 A/B | 客观缺口：需真机/端到端环境 | 否 | 只能本机实跑；公开网页不能替代 |
| A15-G02 | 8 GB Windows 证据来自 RTX 5060 Ti `sm_120`/GDDR7/PCIe 5.0，不是 4060 Ti `sm_89`/GDDR6/PCIe 4.0 | 客观缺口：硬件不同 | 否 | 标记为邻近代数，禁止外推绝对 tok/s |
| A15-G03 | 5060 Ti 的 MTP 与 DFlash2 两臂 MoE cache 不同（3950 vs 3450 MiB），不是纯算法隔离 | 可补派缺口：需要同 cache 的受控复测 | 是 | 让后续真机实验固定 cache 再 A/B |
| A15-G04 | 5060 Ti 的 8 GB DFlash2 使用 `b12977`，其是否包含 PR #33695 的 Qwen4 `attn_mix` tap 未在结果中证明 | 可补派缺口：核对二进制/源码/日志 | 是 | 抓取该仓库构建说明或运行日志；不能把 mean tap 结果冒充正确 tap |
| A15-G05 | PR #33695 仍未合并；最新 head 的完整 CI 结果未在本次独立复核中确认 | 可补派缺口：版本状态复核 | 是 | 主线落地前不能写 stable |
| A15-G06 | 12 GB PolyStrata 对照为 Linux Thunderbolt eGPU、abliterated 派生主模型，实际任务上下文/并发未明示 | 客观缺口：需目标环境 | 否 | 作为方向性证据，不冒充 Windows 12 GB 结果 |
| A15-G07 | 8 GB 数据主要是英文 code/prose/JSON；没有中文长 prompt、中文 agent、Windows Qwen4 既有崩溃路径 | 可补派缺口：中文任务补测 | 是 | 本机首测必须加中文长 prompt |
| A15-G08 | RTX 3090 的短任务上下文、采样参数、并发未完整披露 | 可补派缺口：补齐原始 results/命令 | 是 | 只能保留任务分化方向 |
| A15-G09 | Mac M5 对照缺 KV、并发；不能进入硬表 | 客观缺口：来源未披露 | 否 | 保留在近比较 |
| A15-G10 | DGX Spark 的 MTP/DFlash2 使用不同引擎和 KV，不能归因于 drafter | 客观缺口：实验设计混杂 | 否 | 只能算部署级近比较 |
| A15-G11 | RadixArk 模型卡只报 acceptance length，不报吞吐；不能与 tok/s 表混用 | 客观缺口：官方未公开吞吐 | 否 | 只引用 AL |
| A15-G12 | Inco 的 2.7–3.4× 是 Qwen3.8-27B，不是 Qwen4-35B-A3B | 客观缺口：模型不同 | 否 | 禁止外推 |
| A15-G13 | 没有公开的 4060 Ti 8 GB DFlash2 峰值 VRAM、RSS、页文件、TTFT、acceptance 全套 | 客观缺口：需真机 profile | 否 | 作为总报告边界 |
| A15-G14 | 8 GB 5060 Ti 的 32K DFlash2 结果与 MTP 结果是否为同一次构建、同驱动、同热状态，README 未逐项给出 | 可补派缺口：构建/日志核对 | 是 | 检查 repo commit 和 bench metadata |

## 9. 回执

- 已完成 A07 PR #33695、RadixArk 模型卡、Inco 博客的独立复核。
- 新增并核对了 **12 GB RTX 4070 SUPER 同机 MTP vs DFlash2**：MTP chat +15.1%、agent +18.7%、接受率 71.2% vs 45.8%。
- 新增并核对了 **8 GB Windows RTX 5060 Ti 同任务近隔离对照**：DFlash2 在 code/prose/JSON 上分别 +12.9%/+7.2%/+8.2%，但 MoE cache 和验证宽度不同。
- 新增并核对了 **32 GB Intel B70 同配置表**：DFlash2 在 code/math/agentic 领先，prose/explain 在大深度下退化。
- 最终裁决：**4060 Ti 8 GB Windows 默认 MTP；DFlash2 只做代码/JSON 的实验档，不能仅凭公开证据推荐为默认。**
