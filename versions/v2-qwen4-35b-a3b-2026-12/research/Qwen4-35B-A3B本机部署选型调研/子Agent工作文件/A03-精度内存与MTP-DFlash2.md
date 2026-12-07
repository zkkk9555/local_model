# A03：Qwen4-35B-A3B 精度／内存与 MTP／DFlash2

> 调查截止：2026-12-07。对象是 `Qwen/Qwen4-35B-A3B`，不是旧版 Qwen3-30B-A3B。
> 本稿中的“内存”按 GiB 计，模型文件另有 GB 十进制值时会在括号注明；所有 8GB/32GB 估算均未在本机实际跑模型，属于“官方文件 + 同卡社区实测 + 公式”的交叉估算。

## 0. 先给结论

1. **“35B 总参数 / 3B 激活”只说计算量，不足以说明内存。** 官方模型卡把主体写成 35B，另有 **20B n-gram/PLE 表 + 2B MTP**；官方 BF16 仓库元数据实际登记 **56.82B 个参数**。Hugging Face 发布文的口径又是主体约 35B、每 token 激活约 3.8B、PLE 约 20.5B。因此本机要按“约 57B 的存储规模”算 RAM/VRAM，按“约 3～3.8B/token”算算力。

2. **32GB RAM + 8GB VRAM 并不是所有量化都能跑。** Windows 下系统本来就要占内存；本机硬件报告采样时 31.86GB 中只剩 **20,703MB 可用 RAM**，RTX 4060 Ti 8GB 的专用显存也已用 **2,617MB / 8,188MB**。真正可调度预算应从现在按“约 19～21GB RAM + 约 5.5～7.5GB VRAM”算，而不是机械相加成 40GB。

3. **本机现实可用的主档是 GGUF Q3／Q4，加 CPU MoE offload、SSD mmap Engram、Q8 KV。** Q3 很适合稳定运行；Q4 质量更好但更紧；Q5 只在短上下文、关闭后台程序并成功调好 offload 时值得试；Q6/Q8、BF16/FP8/INT8、AWQ/GPTQ 的原生 GPU 路线在这块 8GB 卡上不现实。

4. **MTP 是 Qwen4 原生、随主模型交付的自推测头，应当作为本机默认的“低风险加速”；DFlash2 是另一个约 0.4B 的独立草稿模型，理论收益更高，但在 Qwen4-35B-A3B + mainline llama.cpp + Windows + 8GB 这一组合上仍是实验线。**

5. **两者都不改变长 prompt 的 prefill，因此不能把长上下文 TTFT 当成它们的功劳。** 它们主要改善 decode/ITL；长 prompt 第一字仍受 prefill、专家换入和磁盘读取限制。

6. **在 RTX 4060 Ti 8GB + 32GB RAM 上，标准 llama.cpp 的 Q3/Q4 + MTP 档可落在约 20～40 tok/s，经专门 MoE cache/分时调优可上到约 40～60 tok/s；但这不是 stock 参数按下即得。** 精确同卡社区数据包括：4060 Ti/32GB 的 RustingStrata `UD-IQ4_XS` 在 64K 约 53.7 tok/s（32K 62.7），同卡 llama.cpp + LoRA 的保守 offload 约 23～25 tok/s；另有一个 4060 Ti/64GB 的 Tona 测试在 16K、Q4+MTP Q8 下约 44～50 tok/s。机器 CPU 和框架差异会显著改变结果。

## 1. 模型身份与“总参数／激活参数”

官方模型卡与配置：

- 主体：**35B，约 3B 激活/token**
- 另加：**20B n-gram embedding（PLE）**
- 另加：**2B MTP**
- 实测仓库：**56,823,261,843 个参数**，BF16 权重文件合计 **105.84GiB（113.65GB）**
- 层数：40；MoE：256 个 routed experts，每 token 8 routed + 1 shared；原生上下文 1,048,576
- 每隔 4 层为 full/sparse attention，其余为 Gated DeltaNet 线性注意力

为什么不能拿 3B 乘量化 bit：

- 3B 是“这一 token 经过哪些计算”，不是“文件里只存 3B”。
- 20B PLE 是整张可查找表；每 token 只读其中有限行，但部署时仍要准备它的存储/页映射。
- 2B MTP 是主模型的额外预测头；真正量化后的 MTP 增量通常小于 2B BF16 的朴素大小，因为它复用 token embedding / output head。

## 2. 各种权重的真实大小

以下“下载尺寸”是 HF API 的 safetensors/GGUF 实际字节合计，不含 tokenizer 等小文件。GGUF 默认按文本模型统计；视觉投影器另加约 0.84GiB。

| 方案 | 实际权重文件 | 8GB+32GB 下的驻留重点 | 32K、Q8_0 目标 KV + 约 1.1GiB GPU 运行时后的粗估 | 判断 |
| --- | ---: | --- | ---: | --- |
| BF16 官方 | **105.84GiB** | 全部权重 | 约 107GiB | 不可用 |
| FP8 官方 | **56.03GiB** | 53.5B FP8 + 3.33B BF16 参数 | 约 57.5GiB | 不可用 |
| INT8 W8A16 GPTQ 社区版 | **75.03GiB** | 社区版仍保留很重的 BF16/PLE 部分，INT8 不等于 35B/8bit | 约 76.5GiB | 不可用 |
| GGUF Q8_0 | **55.87GiB** | 核心约 35.6GiB；Engram 约 20.3GiB 可放 SSD | 即便 Engram 全放 SSD，仍约 37GiB | 8GB 卡不实用 |
| GGUF Q6_K | **47.45GiB** | 核心约 27.2GiB；Engram 约 20.3GiB | Engram 放 SSD 约 28.6GiB | 极限、短上下文才可能；Windows 32GB 不推荐 |
| GGUF Q5_K_M | **39.47GiB** | 核心约 25.2GiB；Engram 约 14.3GiB | 约 26.6GiB | 临界；需 16K 左右上下文、关后台、成功 offload |
| GGUF Q4_K_M | **32.77GiB** | 核心约 22.0GiB；Engram 约 10.7GiB 放 SSD | 约 23.4GiB | 可行，但需严格预算；视觉再 +0.84GiB |
| GGUF UD-Q3_K_XL | **28.76GiB** | 核心约 18.0GiB；Engram 约 10.7GiB 放 SSD | 约 19.5GiB | **最稳的本机起点** |
| AWQ INT4 社区发布版 | **35.31GiB** | 文件 38GB；作者称 GPU 核心约 22GB、NVFP4 PLE 约 11.5GB 在主机 | 作者框定的 GPU 权重已 22GB | 8GB 卡不可行；vLLM 路径不能用 CPU 专家 offload 救到可用 |
| GPTQ INT4 社区发布版 | **62.32GiB** | 约 25.9GB 模型 tensor + 41GB n-gram；原配方是 4×RTX 3060 12GB | 约 26GiB GPU 核心 | 不可行 |

质量参考：Unsloth 对 Qwen4 的公开量化表显示 `UD-Q3_K_XL` 总准确率 94.0%、Top-1 与 BF16 一致率 91.39%、mean KLD 0.0569；`UD-Q4_K_XL` 为 95.0%、93.20%、0.0375；`UD-Q6_K_XL` 为 94.9%、94.52%、0.0247；`UD-Q8_K_XL` 为 94.8%、95.49%、0.0171。故在本机内存约束下，Q4 比 Q3 的提升有意义，但 Q3 更适合先确保“真的能稳定跑”。

Unsloth 旁证的总内存档位是：3-bit 17～19GB、4-bit 21～25GB、5-bit 26～28GB、6-bit 29～31GB、8-bit 41GB；这些数字默认把大 PLE 放到 SSD。它们与本机“约 19～21GB 可自由用 RAM + 5.5～7.5GB VRAM”预算大体相互印证，但 Windows 要留更多余量。

## 3. KV cache：Qwen4 的缓存比普通 35B 小，但不是零

Qwen4 只有 10 个 QSA full-attention 层；另外 30 个线性注意力层的 recurrent state 是固定大小，不随 token 线性增加。

- 目标模型 F16 KV：`10 × 2 KV-头 × (K+V) × 256 × 2B = 20,480 B/token`，约 **20KiB/token**
- Q8_0 目标 KV：实测估算 **10,880 B/token**，约减半
- Q4_0 目标 KV：约 5KiB/token，但 Qwen4 只有 2 个 KV heads，GQA 较激进；Ollama 文档提示高 GQA 模型对 KV 量化更敏感
- MTP 自带一层 QSA：Q8 下约 **2.2KiB/token**；64K 约 0.14GiB
- DFlash2 草稿 KV：模型卡明确 **5,120 B/token（BF16）**，但注意力滑动窗只有 2,048 token，历史部分上限约 **10MiB**
- 固定 recurrent state / CUDA context / compute buffers：5070 8GB 实测配方预算约 **1.1GiB VRAM/序列**

| 上下文 | 目标 F16 KV | 目标 Q8_0 KV | 目标 Q4_0 KV | 再加 MTP Q8 | DFlash2 BF16 草稿 KV |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 8K | 156MiB | 83MiB | 42MiB | +18MiB | 上限约 10MiB |
| 16K | 312MiB | 166MiB | 83MiB | +36MiB | 上限约 10MiB |
| 32K | 625MiB | 332MiB | 166MiB | +72MiB | 上限约 10MiB |
| 64K | 1.25GiB | 664MiB | 332MiB | +140MiB | 上限约 10MiB |
| 128K | 2.5GiB | 1.33GiB | 664MiB | +280MiB | 上限约 10MiB |
| 256K | 5GiB | 2.66GiB | 1.33GiB | +560MiB | 上限约 10MiB |

单序列建议：**Q8_0 K/V**。F16 在 32K 内还能承受，但会让 8GB 卡少约 0.3GiB 的专家 cache；Q4 对长上下文质量风险更高。多并发会按槽数放大 KV 和固定 recurrent state。

## 4. MoE expert CPU offload 的真实含义

Qwen4 每个 MoE 层 256 个 experts、top-8 routed。8GB 卡不可能同时装下所有 experts，因此必须让冷 experts 留 CPU，GPU 只保留 dense/attention/MTP 和一部分热 experts。

5070 Laptop 8GB 的完整账本可直接用于结构判断（`UD-Q3_K_XL`、64K、Q8 KV、视觉）：

- dense attention / GDN / shared experts / routers / norms：**2.020GB**
- token embedding + LM head：**0.417GB**
- MTP 草稿层：**0.487GB**
- 全部 routed experts：**16.140GB**，放主机 DDR5
- 20.5B Engram 的 `IQ4_NL` 分片：**11.520GB**，放 SSD 并 mmap
- 64K 的 Q8 KV + MTP KV：约 **0.85GB**
- compute buffers + GDN state + CUDA context：约 **1.1GiB**
- 若 `--moe-cache-mib 2048`，VRAM 约 6.6～6.9GiB，仍留至少约 0.5GiB 安全边界

关键机制：

- `--cpu-moe` / `--n-cpu-moe N`：把全部或前 N 层 routed experts 放 CPU
- `--override-tensor/-ot per_layer_token_embd=CPU`：把大 PLE 表放主机
- `--load-mode mmap --lazy-mode on`：按需从量化文件读 PLE；要和 `--cache-ram` 一起看
- `--moe-cache-mib N`：在 GPU 另留一块热 expert cache
- `--moe-cache-cpu-share F`：一次 cache miss 有多大比例由 CPU 本地算，其余经 PCIe 上传到 GPU
- `-ctk/-ctv q8_0`：目标模型 K/V cache 量化
- `--spec-type draft-mtp --spec-draft-n-max 1`：Qwen4 原生 MTP
- 当前 RAM 紧张机器要显式加 **`--cache-ram 0`**。llama.cpp issue #33970 实测：默认 8192MiB cache 会驱逐 mmap 的 CPU experts；30GB RAM 机器约 20 个不同 prompt 后，请求从约 3 秒恶化到数分钟。`--cache-ram 0` 后 60 个请求 3.3 分钟完成。

对本机 32GB 的意义：Q3 的 16.14GB experts 再叠加 1～2GB server/工作内存，放进约 20GB 可用 RAM 是可行的；但前提是 Linux/WSL 或调干净的 Windows、Engram 真走 SSD、PSU/页面文件不抢内存。Q4 的 routed experts 更高，建议 16K～32K 起步；64K 不是不能，但风险明显高。

## 5. MTP：原生、便宜、当前最稳

### 5.1 原生证据

- 官方 `config.json` 明确有 `mtp: { hybrid: true, layer_types: ["full_attention"], num_hidden_layers: 1 }` 与 `nextn` 结构。
- 官方模型卡写 **MTP 1 layer、multi-steps 训练**；还注明近期更新了 MTP module 以提升生成速度，主权重质量不受影响。
- llama.cpp 主文档把 `draft-mtp` 单列，并定义为“use Multi Token Prediction (MTP) heads from the main model”。
- SGLang 配方使用 `NEXTN`；vLLM 配方使用 `{"method": "mtp", "num_speculative_tokens": 2, ...}`。

### 5.2 权重与内存

- 不需要独立的完整“小模型”；MTP 头和主模型一起交付。
- Unsloth 文档说明每个 GGUF 内置 MTP，正常使用 `--spec-type draft-mtp`，没有外部 `-md` 草稿模型。
- Unsloth 的 MTP 头增量：Q4_K 档约 **0.49GB**、Q5_K 约 **0.59GB**、Q6_K 约 **0.71GB**、Q8_0 约 **0.92GB**、BF16 约 **1.72GB**。
- 5070 的独立分项测得 `UD-Q3_K_XL` 的 MTP 层为 **0.487GB VRAM**。
- 额外 KV 随上下文线性增长，64K 约 **0.14GiB**；远小于另起一个完整模型的代价。

### 5.3 实测收益

- Unsloth 官方页：MTP 总体约 **1.3× decode**；RTX 5090 `UD-Q4_K_XL`、`n-max 1` 代码 174.9→224.0 tok/s（1.28×），散文 168.6→205.3 tok/s（1.22×）。
- 同一页给出接受率约：depth 1 **0.89**、depth 2 **0.68**、depth 3 **0.48～0.51**。
- HF 博客：M5 + Q4、3 个 draft token 时整体约 **+22%**。
- 5070 Laptop 8GB、4060 Ti 同代结构：`n-max 1` 比无草稿约 **+10%**；`n-max 2` 反而降到 36.37 tok/s，原因是验证 3 个 token 会同时触碰更多 cold routed experts。
- 4060 Ti 8GB 的 Tona 测试（Q4_K_M + `mtp-Q8_0`、16K）实测约 **44.0～50.2 tok/s**，平均每次接受 **2.01～2.58 token/pass**；同机无草稿的 raw decode 约 41.93 tok/s。

### 5.4 局限／失败模式

- 只加速 decode，不加速 prefill；长 prompt 的 TTFT 基本不变。
- 深 draft 在 256-expert/top-8 MoE + CPU offload 下会让每个验证步读取更多 distinct experts：1 个 target token 期望约 3.1% routed experts，2 个 token 约 6.15%，3 个约 9.1%。所以“多草稿”经常不划算。
- llama.cpp issue #33673：Qwen4 + `draft-mtp` depth≥2、`--parallel 2`、CUDA graphs 开启时出现 illegal memory access；depth 1 和单槽正常。当前 8GB 单用户配置应优先 **depth 1**。
- 量化 target + speculative decode 的 greedy 输出可能与纯 target greedy 不完全一致；llama.cpp 另有 #25618 记录，所以对“bit-exact / 可复现输出”有硬要求的任务应关闭 MTP。
- Qwen4 在 Windows 仍不稳：issue #33789 在 RTX 4070 SUPER 12GB、32GB DDR5、`UD-Q3_K_XL`、`--n-cpu-moe 36`、16K 下，较长中文 prompt 会静默 exit 1；英文正常。该问题截止调查时仍 open。本机中文使用场景必须把这条列为高风险。

## 6. DFlash2：独立草稿，收益更高但生态更嫩

### 6.1 它是什么

Inco 的 DFlash2 是“并行起草一个 token block，再由 target 一次验证”的独立草稿体系：DFlash backbone + 动态短卷积 + candidate selector。它预测每个位置，然后从 top-k 候选里选一条连贯路径；不是 MTP 的 one-layer 原生头。

Qwen4 专用草稿 `RadixArk/Qwen4-35B-A3B-Dflash2`：

- 架构 `DFlash2DraftModel`，5 个 causal GQA 层
- **395,158,784 参数**
- BF16 safetensors **0.736GiB（753.7MiB）**
- 适配目标层 `[19, 23, 27, 31, 35]`
- 验证宽度 8（1 anchor + 7 proposals）
- 草稿 KV：**5,120 B/token（BF16）**，滑窗 2,048
- 目标模型仍负责 embedding、output head、tokenizer、chat template

GGUF 转换版：

- BF16 草稿 0.75GiB
- Q8_0 草稿 **0.40GiB（411.2MiB）**

粗算本机增量：Q8 草稿约 0.41GiB + 最多约 10MiB 滑动 KV + selector/临时/计算 buffer；合理预算 **0.5～0.8GiB VRAM**。它不是免费，但在 8GB 上不是最大的障碍；最大障碍是 target graph 支持、expert-cache 被挤占以及 prompt 相关的接受率。

### 6.2 框架支持现状

- Qwen4 DFlash2 的原始发布模型卡明确写用于 **SGLang**，并要求能捕获 Qwen4 DFlash taps 的专用 SGLang 分支。
- vLLM/Inco 通用博客说 DFlash2 已进入 SGLang、vLLM、TensorRT-LLM、llama.cpp 等；但这是**通用 DFlash2 支持**，不等于 Qwen4 target 已在所有 mainline 可用。
- llama.cpp 主文档已有通用 `draft-dflash2`；Qwen4 专用“add DFlash2 support and conversion path”仍是 **PR #33695，open，未合并**。
- Ollama 当前 Qwen4 库页正常提供 Q4、BF16 等 tag，但文档与库页没有 MTP 或 DFlash2 开关。
- LM Studio 文档只有“另选一个相同词表的 draft model”的通用 speculative decoding，没有 Qwen4 MTP／DFlash2 专门支持。
- KTransformers 对 Qwen4 没有落地支持；官方仓库 issue #2179 仍 open，请求的正是 `qwen4_exp` CPU/GPU hybrid expert offload。

### 6.3 Qwen4 实测收益

- llama.cpp PR #33695 用 `UD-Q6_K + Q8 embedding`、RadixArk Q8 DFlash2、depth 5、F16 KV 测了两条 192-token probe：
  - 两条合计 decode **1.35×**
  - 代码题接受率 87%，199→428 tok/s（约 **2.15×**）
  - 散文接受率 17%，200→196 tok/s（约 **0.98×，稍慢**）
- RadixArk 模型卡：40,960 context、GB300、64 并发，pooled acceptance length（含 verifier 的 next token）greedy **4.664**、T=1.0 **4.354**；coding 80 题约 **3.91**。这是接受长度，不是统一的 tok/s。
- Intel Arc Pro B70 32GB、Q4_K_M 主模型、F16 KV 的同机对照：
  - MTP Q4、n=3：约 77.5 / 79.0 tok/s
  - DFlash2 Q8、n=2：约 105.5 / 117.8 tok/s
  - DFlash2 Q8、n=3：约 109.7 / 130.5 tok/s
  - DFlash2 `n=7` 已开始回落，说明“块越大越好”不成立。
- Inco 通用博客称 Qwen3.8-27B 上 DFlash2 为自回归的 **2.7～3.4×**；这是另一模型/更大显存环境的证据，不能直接搬成 4060 Ti 8GB 的承诺。

### 6.4 TTFT 与失败模式

- DFlash2 不是 prefill 加速器。它只在 target 已经进入 decode 后起草；长 prompt TTFT 仍由 prefill 和专家换入决定。
- 为 DFlash2 捕获目标中间层会多保存/搬运 hidden states；框架兼容或短 prompt 时开销不明显，长 prompt/Windows 下可能小增 TTFT，而不是下降。其 Qwen4 PR 只报 decode，没有报 TTFT，不能补写不存在的收益。
- 在 8GB 上，草稿权重和临时 buffer 会挤小 `--moe-cache-mib`，导致更多 expert 从慢层级读取；如果本机本来已经被 expert cache 卡住，DFlash2 的高接受率可能被 cache miss 抵消。
- DFlash2 强烈依赖 target graph tap 和转换版本。当前 Qwen4 llama.cpp 路线需要 PR/社区 fork；SGLang 的 GB300/NVFP4 配方不可照搬到 8GB CUDA 消费卡。
- 散文、开放式创作接受率显著低于代码/数学；PR 中已出现 prose 略慢的反例。
- 当前 llama.cpp Qwen4 的 Windows 中文长 prompt 崩溃、mmap experts 被 page cache 驱逐等问题对 MTP 和 DFlash2 都成立，因为它们首先得让 target 本身稳定跑。

## 7. MTP 与 DFlash2 并列对比

| 维度 | MTP | DFlash2 |
| --- | --- | --- |
| 归属 | Qwen4 **原生**：1 层、训练时内置、随主模型交付 | **独立草稿模型**：Qwen4 专用约 0.395B，强依赖 target tap |
| 额外权重 | Q3/Q4 档约 0.49GB；Q8 约 0.92GB；已包含在正常 GGUF 配方中 | BF16 0.74GiB；Q8 0.40GiB，另加 selector/临时 buffer |
| 额外 KV | 随上下文增长，Q8 约 2.2KiB/token；64K 约 0.14GiB | 5,120B/token，但 2,048 滑窗封顶约 10MiB |
| Framework 成熟度 | llama.cpp、vLLM、SGLang 均有 Qwen4 证据；最稳 | SGLang 有专用 Qwen4 草稿；llama.cpp Qwen4 PR 仍 open；Ollama/LM Studio 无专门支持 |
| 典型收益 | 1.2～1.3×；8GB 上 depth1 约 +10% | 代码场景可 1.3～2.15×；散文可能 0.98×；Qwen4 PR 合计 1.35× |
| TTFT | 基本不变；长 prompt 仍受 prefill 限制 | 基本不变；中间层捕获可能略增 |
| 8GB 上的主要风险 | depth≥2 多读 experts，CUDA 并发崩溃；Windows 中文 prompt 崩溃 | 草稿/临时 buffer 挤掉 expert cache；Qwen4 主分支未合入；接受率高度 prompt 依赖 |
| 4060 Ti 8GB + 32GB 可行性 | **可行，首选 depth 1；Q3 最稳，Q4 需预算** | **有条件可行**：Q8 草稿 + depth 2、Q4/Q3 主模型、16～32K、专用 fork；必须与 MTP1 同机 A/B，否则不默认启用 |
| 适用任务 | 日常对话、Agent、需要稳定性的通用任务 | 代码、结构化输出、可预测代码补全；开放散文不宜默认开 |

一句话裁决：**MTP 是本机可依赖的默认提速；DFlash2 是“为了代码吞吐可以折腾”的增强档，不是 8GB Windows 上的稳妥默认项。**

## 8. 对“游戏机”这台 RTX 4060 Ti 8GB + 32GB 的具体建议

### 8.1 最稳起点

- 主权重：`unsloth/Qwen4-35B-A3B-GGUF` 的 **UD-Q3_K_XL**
- 文本模型；需要视觉时才加载 `mmproj-F16.gguf`（约 +0.84GiB）
- Q8_0 KV，单序列
- Engram/PLE mmap 到 NVMe；不要留在系统盘 C:
- 全部 routed experts 走 CPU，再用约 1.5～2.0GiB GPU expert cache 找平衡
- `--cache-ram 0`，避免 mmap experts 被默认 8GiB cache 驱逐
- MTP `--spec-type draft-mtp --spec-draft-n-max 1`
- 初次上下文 16K→32K→64K逐级试；64K 是否能稳要另测

可直接照抄的**首跑模板**（使用当前已支持 `qwen4exp` 的新版 llama.cpp；Windows 先确认中文长 prompt 不崩）：

```powershell
llama-server.exe `
  -m .\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf `
  --alias qwen4-35b-a3b `
  --ctx-size 32768 `
  --gpu-layers 999 `
  --cpu-moe `
  --moe-cache-mib 1792 `
  --moe-cache-cpu-share 0.75 `
  -ot per_layer_token_embd=CPU `
  --load-mode mmap --lazy-mode on `
  --cache-ram 0 `
  -fa on -ctk q8_0 -ctv q8_0 `
  -b 2048 -ub 512 -t 8 -tb 10 `
  --spec-type draft-mtp --spec-draft-n-max 1 `
  --parallel 1 --host 127.0.0.1 --port 8080
```

说明：`-cmoe` 把 routed experts 全部留 CPU，`--moe-cache-mib` 再把一部分热 experts 拉进 GPU；`-ot per_layer_token_embd=CPU` + `mmap/lazy` 让 20B PLE 按需从 SSD 读；`--cache-ram 0` 是为了不驱逐这些 mmap 权重。若只跑文本，加 `--no-mmproj`。Q4 档把 `-m` 换成 Q4 文件、`--ctx-size` 先降为 16384、`--moe-cache-mib` 先降为 1280、`--moe-cache-cpu-share` 用 0.85；不要直接把 5070 的 2048MiB cache 和 0.5 分时比例照搬。

### 8.2 质量优先但可接受的档

- `UD-Q4_K_M` 或 `UD-IQ4_XS`
- 先设 16K，成功后再试 32K
- `--moe-cache-mib` 从 1024～1536MiB 起步，不要照搬 5070 的 2048MiB
- `--moe-cache-cpu-share` 在 0.5→0.85 之间做三档实测；4060 Ti 是 PCIe 4.0 x8，不能照搬 5070 笔记本的 PCIe 5.0 最优值

### 8.3 不建议

- BF16、FP8、INT8：文件本身就超过整机内存
- Q8/Q6：文件/Engram/运行时叠加后超过 Windows 32GB 的舒适工作集
- AWQ/GPTQ 的 8GB 单卡：官方/社区配方把 22～26GB 核心权重放进 GPU，用 CPU 只卸 PLE，不等同于 llama.cpp 的细粒度 expert offload
- vLLM/SGLang 的 FP8/NVFP4 高性能配方：其参照硬件是 H200/GB300/多卡 3060，不是 8GB 4060 Ti
- KTransformers：Qwen4 支持尚未落地，不能按 Qwen3-Next 教程类推
- DFlash2 直接拿 `n=7/8`：Qwen4 + 8GB 应先从 `n=2` 起，且与 MTP1 对照

### 8.4 预计速度与 TTFT（仅量级）

- 4K 短聊/代码：质量优先的 Q4 + MTP1 有机会到 **30～60 tok/s**，取决于 expert cache 命中率和 PCIe/CPU 分配；Tona 在 4060 Ti 8GB/64GB、旧 i7-6700 上测得 Q4+MTP 约 44～50 tok/s，可作上限附近参考。
- 32K：RustingStrata 的精确 4060 Ti 8GB/32GB 数据为 Q4 约 **62.7 tok/s（无 MTP）**；标准 llama.cpp 的保守 `-cmoe` 实测更低，约 **23～25 tok/s**（该条带 LoRA，不能视作纯 base 上限）。
- 64K：精确 4060 Ti/32GB 的 RustingStrata 约 **53.7 tok/s（无 MTP）**；2070 SUPER 8GB 在 32K 约 29.5 tok/s，且 64K 仅加载成功、生成时崩溃，说明 8GB 第一瓶颈不是算力而是 KV/运行时余量。
- 长 prompt TTFT：官方/社区 5070 8GB 在 52.6K cold prompt 实测 prefill 574 tok/s，TTFT 量级约 92s；4060 Ti 的 Tona 4K warm prefill 约 785 tok/s；2070 32K 预填约 312 tok/s。4096/32768 预填不是“瞬时”的，MTP/DFlash2 不会把这一秒数量级消掉。
- 以上是不同 OS、框架、RAM 和调参的交叉参考，不是对本机“游戏机”的实测承诺。当前唯一的精确同配置数据点（RustingStrata/4060 Ti/32GB）来自单路社区日志，需本机复现。

## 9. 本机验证顺序（后续可直接照做）

1. 先跑 **Q3_K_XL + no speculative + 8K/16K**，确认中文 prompt 不触发 Windows CUDA 崩溃。
2. 再开 **MTP depth 1**，记录 no-draft vs MTP1 的 prefill、decode、峰值 RAM/VRAM 和接受率。
3. Q3 稳定后换 **Q4_K_M/IQ4_XS**，保持其他参数不变，比较质量、tok/s 和 16K/32K 是否能稳。
4. 最后才试 DFlash2 Q8 + Qwen4 专用补丁，固定 `n-max=2`；与 MTP1 在代码、散文、中文三组 prompt 上同机 A/B。若 DFlash2 的 `--moe-cache-mib` 必须从 1536 降到 1024 才能装下，默认不启用。
5. 每次记录：`peak VRAM`、`host MemAvailable 最低值`、`pagefile/swap`、prefill tok/s、decode tok/s、acceptance、是否 OOM/exit 1。不要只看短 chat 的 tok/s。

## 10. 来源与原始取证索引

官方／一手：

- 官方模型卡：`https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/README.md`
- 官方配置：`https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/config.json`
- 官方 HF API（参数/文件大小）：`https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B?blobs=true`
- 官方 FP8 模型卡：`https://huggingface.co/Qwen/Qwen4-35B-A3B-FP8/raw/main/README.md`
- HF Qwen4 发布文：`https://huggingface.co/blog/qwen4`
- 官方 Ollama Qwen4 页：`https://ollama.com/library/qwen4`

量化发布者：

- Unsloth Qwen4 文档：`https://unsloth.ai/docs/models/qwen4`
- Unsloth GGUF 模型卡：`https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/raw/main/README.md`
- AWQ INT4 模型卡：`https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4/raw/main/README.md`
- GPTQ INT4 模型卡：`https://huggingface.co/palmfuture/Qwen4-35B-A3B-GPTQ-Int4/raw/main/README.md`
- GPTQ INT8 模型卡：`https://huggingface.co/halofx/Qwen4-35B-A3B-INT8-W8A16-GPTQ/raw/main/README.md`

运行框架与草稿：

- llama.cpp speculative 文档：`https://github.com/ggml-org/llama.cpp/blob/master/docs/speculative.md`
- llama.cpp `common/arg.cpp`：`https://github.com/ggml-org/llama.cpp/blob/master/common/arg.cpp`
- llama.cpp fit-params：`https://github.com/ggml-org/llama.cpp/blob/master/tools/fit-params/README.md`
- Qwen4 llama.cpp 源码：`https://github.com/ggml-org/llama.cpp/blob/master/src/models/qwen4exp.cpp`
- Qwen4 DFlash2 llama.cpp PR：`https://github.com/ggml-org/llama.cpp/pull/33695`
- RadixArk Qwen4 DFlash2 模型卡：`https://huggingface.co/RadixArk/Qwen4-35B-A3B-Dflash2/raw/main/README.md`
- Inco DFlash2 说明：`https://inco.ai/blog/dflash2/`
- Ollama FAQ／KV cache：`https://docs.ollama.com/faq.md`
- LM Studio speculative 文档：`https://lmstudio.ai/docs/app/advanced/speculative-decoding`
- LM Studio per-model 文档：`https://lmstudio.ai/docs/app/advanced/per-model`
- KTransformers README：`https://github.com/kvcache-ai/KTransformers`
- KTransformers Qwen4 支持请求（open）：`https://github.com/kvcache-ai/ktransformers/issues/2179`

同卡／8GB 实测：

- RTX 4060 Ti 8GB / 64GB，Tona CUDA sweep：`https://github.com/tobias-nawa/tona/pull/525`
- RTX 4060 Ti 8GB / 32GB，Windows 11，RustingStrata LoRA 速度日志：`https://github.com/RustingStudio/RustingStrata/issues/248`
- RTX 5070 Laptop 8GB / 30GB，Q3+MTP+Vision 64K：`https://github.com/sybil-solutions/local-ai-registry/pull/652`
- RTX 2070 SUPER 8GB，Q3 32K，64K 崩溃边界：`https://github.com/sybil-solutions/local-ai-registry/pull/629`
- RTX 4060 Ti 8GB / 32GB 的 4070 Laptop 同构 Q4 结果：`https://github.com/Sisyphbaous-DT-Project/qwen4-35b-a3b-strata-4070laptop`
- 8GB/32GB 方案总说明：`https://github.com/sergqwer/strata-nvfp4`

原始取证文件全部位于本目录 `原始取证/A03-*`；本次只抓取文本 HTML/JSON/Markdown/XML，未下载模型权重或二进制。

## 11. 未取到、冲突与未验证

- **参数口径冲突**：官方模型卡写主体 3B activated；HF 发布文写约 3.8B active。两者不是“谁报错”，而是可能对激活参数是否包含共享专家/rollout 的口径不同；本稿用“约 3～3.8B”。
- **“35B 总参数”与仓库 56.82B**：35B 是主体，仓库还把 PLE 与 MTP 计入文件大小。任何“35B × bit”公式都会低估内存，这是本任务最关键的冲突。
- **REAL 4060 Ti + 32GB + DFlash2 的独立实测未取到。** 当前 4060 Ti/Qwen4 的 DFlash2 证据主要来自 Q6 大显存 PR probe 与 Tona 的 64GB 机器；没有本机同款 8GB/32GB/Windows 的 DFlash2 吞吐与 PPT。
- **没有 4060 Ti 8GB 的 MTP vs DFlash2 同机 A/B。** 代码/散文结论只能从 PR probe、Arc B70 对照和 Strata/Qwen4 草稿接受长度组合推断。
- **DFlash2 在 8GB 下的 hidden-state tap 常驻量未被官方量化。** 0.5～0.8GiB 是预算估算；若目标框架为每个长上下文缓存 tap 整段 hidden states，实际会更大，必须实测。
- **Qwen4 Windows 中文长 prompt 崩溃仍未关闭**（llama.cpp #33789）。该问题是 target 本身，不是 MTP/DFlash2 特有；但会让本机 4060 Ti + 32GB Windows 方案的默认风险高于 Linux/WSL。
- **llama.cpp Qwen4 DFlash2 主分支状态**：通用 `draft-dflash2` 文档已有，但 Qwen4 专用支持 PR #33695 截至调查时 open，不能把“其他模型 DFlash2 能用”当成 Qwen4 GGUF 直接可跑。
- **Ollama/LM Studio 没有找到 Qwen4 原生 MTP 或 DFlash2 的专门配置入口**：只能确认它们能运行 Qwen4 GGUF/标准 draft speculative；不能推定隐藏支持。
- **KTransformers 的 Qwen4 支持未落地**：官方只确认 Qwen3-Next 等系列，issue #2179 仍是 open；不要把近似架构 Qwen3-Next 的 320GB+6GB 配方直接套过来。
- **8GB 的 64K 结论有硬件差异**：5070 Laptop 8GB + 30GB RAM 的 recipe 成功到 64K 并 6/6，但 2070 SUPER 8GB 的 64K 只加载成功、生成时崩溃；4060 Ti 的具体上限必须逐级自测，不能仅按“同为 8GB”外推。
- **没有在本机实际执行任何模型**，因此本稿不把 tok/s、峰值 VRAM、TTFT 当作已复现实测；不含“4060 Ti 确定能达到 60 tok/s”之类的硬承诺。
