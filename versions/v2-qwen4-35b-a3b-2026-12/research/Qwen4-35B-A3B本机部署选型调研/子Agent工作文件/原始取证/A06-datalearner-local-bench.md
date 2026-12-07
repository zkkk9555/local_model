Title: Qwen4-35B-A3B 本地部署教程与硬件实测（74 tok/s）：新架构解析、量化选型及全平台速度参考

URL Source: https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark

Published Time: 2026-12-05T21:09:50+08:00

Markdown Content:
![Image 1: Qwen4-35B-A3B 本地部署教程与实测封面](https://www.datalearner.com/resources/ai_resources/images/315b27b4-6c54-4463-82b0-455bb43b0637.jpg)

Qwen4-35B-A3B 本地部署教程与实测封面

点击图片放大

2026 年 12 月 4 日，阿里开源了最新一代 **Qwen4** 系列的首个权重模型——**Qwen4-35B-A3B**（Apache 2.0 协议）。作为 Qwen 架构的最新演进，它不再沿用传统本地模型“硬堆密集参数”的老路，而是直接把 **100 万（1M）原生上下文、原生视觉多模态、工具调用与六档深度思考能力**，塞进了一个每 token 仅激活约 3B 参数的稀疏 MoE 模型里。在公开评测中，它在代码工程（DeepSWE v1.1 达到 61.8）、终端 Agent（Terminal-Bench 4.1 达到 21.2%）和自动化任务上跨上了全新台阶，把消费级硬件能跑动的本地模型能力上限又往前推了一大截。

大模型对比

更令人意外的是它在主流消费级硬件上的落地表现。我们在 **RTX 5070 Ti 16GB [台式机](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)（搭配 32GB DDR5 内存）** 上完成了一手部署实测：即便官方 `Q4_K_M` 权重体积高达 34.4 GB、显存只能装下 35% 的网络层，热态解码速度依然跑到了 **74.3 tok/s**（8K 上下文）。

如果你正在寻找**如何部署 Qwen4** 的完整教程，或者纠结于以下几个现实问题——为什么叫“35B”实际总参数却高达 56.4B？不同显存的[桌面](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)显卡和 Mac 统一内存该选哪一档量化？为什么首次运行会掉到 2 tok/s 的“假卡顿”？——本文结合我们的**本机一手实测[数据](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)**与**开源社区全平台硬件基准**，从架构拆解、量化选型、速度参考到三种主流框架的手把手部署教程与避坑指南，一次性讲透。

* * *

## 一、新架构解析：叫“35B”，为什么实际总参数高达 56.4B？

![Image 2: Qwen4 架构拆解：总参 56.4B 示意图](https://www.datalearner.com/resources/ai_resources/images/3bece6aa-405f-489b-b537-44dca7998454.jpg)

Qwen4 架构拆解：总参 56.4B 示意图

点击图片放大

拿到模型文件时，几乎所有人都会遇到第一个反常识的现象：Ollama 列表显示 34.4 GB（Q4_K_M），Hugging Face 统计总参数约 **56.4B–56.8B**，而不是传统 35B 模型 Q4 常见的 20GB 左右。

大模型对比

这不是标注错误，而是 Qwen4 的底层架构拆成了三块：

*   **35B 核心 MoE 主干**：共 40 层解码器，每层包含 256 个专家，每 token 仅激活 **8 个路由专家 + 1 个共享专家**（实际激活参数约 3B–3.8B）。
*   **约 20B 逐层 N-gram 嵌入表（Engram / PLE）**：包含约 1000 万条二元/三元词组查表权重，用来低成本增强事实知识与代码记忆，且**不增加额外计算量，也不必常驻显存**。
*   **约 2B 内置多词元预测头（MTP）**：位于第 41 层，专门用于原生投机解码（Speculative Decoding），无需外挂草稿模型即可加速生成。

同时，它在注意力机制上采用 **3:1 混合架构**——每 4 层由 3 层 **Gated DeltaNet（线性注意力）** + 1 层 **Qwen Sparse Attention（稀疏注意力，仅 2 个 KV Head）** 组成，重复 10 组。

这套设计彻底改变了本地部署的显存账本：

1.   **Engram 权重可剥离到内存或 SSD**：借助 `llama.cpp` 或 Unsloth 的内存映射（`mmap`）机制，11.5–20GB 的 n-gram 查表可以直接留在系统内存甚至按需从 NVMe SSD 读取，显存只需扛核心 MoE 主干，直接省掉 **30% 以上的显存与内存占用**。
2.   **长上下文 KV Cache 极小**：得益于线性注意力与稀疏注意力混合设计，本机实测把上下文从 8K 翻四倍到 32K，显存占用几乎纹丝不动；社区在单张 24GB RTX 4090 上甚至实测跑通了 252K+ 带图像输入的上下文。
3.   **推理速度不再受限于总参数**：因为每 token 只需读取约 0.7–0.9 GB 的激活权重，即使发生部分层卸载到内存，解码速度也远不像传统 27B/32B 密集模型那样断崖式雪崩。

* * *

## 二、量化版本怎么选：文件体积、真实内存门槛与精度损失

Qwen4-35B-A3B 的原始 BF16 权重高达 **113–114 GB**，个人设备几乎不可能原生运行。但以 Unsloth Dynamic v3.1 GGUF 和 Ollama 官方包为代表的量化生态已经完整覆盖各个显存档位。

报名数学课程

由于 Engram 查表可以放在 SSD 上按需加载，阅读下表时务必区分**“磁盘总大小”**和**“实际占用的 RAM + VRAM 之和”**：

| 量化版本 | 磁盘总大小（含 Engram） | 运行所需 RAM + VRAM（Engram 放 SSD） | 大致定位与适用场景 |
| --- | --- | --- | --- |
| **BF16** | ~113–114 GB | ~75 GB+ | 原始参考精度，仅限多卡服务器或 128GB+ 统一内存 |
| **Q8_0 / UD-Q8_K_XL** | 60.0–62.3 GB | ~41 GB | 几乎无损，适合 64GB+ Mac 或双 24GB/单 48GB 专业卡 |
| **UD-Q6_K** | 50.9 GB | 29–31 GB | 高质量甜点上限，适合 32GB–64GB 统一内存或高端工作站 |
| **UD-Q5_K_M** | 42.4 GB | 26–28 GB | 精度与体积折中档 |
| **UD-Q4_K_XL** | 36.2 GB（主干 24.7G + Engram 11.5G） | 21–25 GB | **32GB 显存（RTX 5090）与 32GB+ Mac 首选 4-bit 方案** |
| **Ollama `Q4_K_M`** | 34.4 GB（含 0.9G 视觉投影） | ~21–25 GB（Ollama 整包映射约 36G） | **Ollama 官方唯一实用档位**，16GB 显存 + 32GB 内存可直接开箱即用 |
| **UD-IQ4_XS** | 32.0 GB（主干 20.5G + Engram 11.5G） | 21–25 GB | **24GB 显存（RTX 4090 / 3090）甜点**，主干可全塞进显存并留出长上下文空间 |
| **UD-Q3_K_XL** | 30.9 GB（约 28.8 GiB） | 17–19 GB | **16GB 显存显卡（RTX 5080 / 5070 Ti）使用 llama.cpp 时的紧凑之选** |
| **UD-IQ3_XXS** | 28.7 GB | 17–19 GB | 18GB 级总内存/显存设备短上下文入门档 |
| **UD-IQ2_XXS** | 23.4 GB | 12–16 GB | 极低显存/内存极限尝鲜，不建议用于严肃代码任务 |
| **UD-IQ1_S** | 21.3 GB | 10–11 GB | 仅验证“能跑通”，质量退化明显 |

### 不同量化版本，效果到底差多少？

从社区与量化机构的评测来看，Qwen4-35B-A3B 对 **4-bit 动态量化的抗损能力极强**，但跌破 3-bit 后性能下滑会迅速放大：

报名数学课程

*   **4-bit 几乎无感**：Unsloth Dynamic v3.1 的 `UD-Q4_K_XL` 在 GSM8K、MATH-500、CRUXEval-O 和 MMLU-Pro 综合测试中保持了 **95.0%** 的准确率（原始 BF16 为 **95.3%**），且在 128K 长度的 RULER 检索测试中拿到 **1.000** 满分。
*   **2-bit / 1-bit 断崖下跌**：根据 Atomic Chat 的 KL 散度与精度保留实测，`UD-Q4_K_XL` 的 KL 散度仅 **0.04194**（保留率 92.53%）；降到 `UD-IQ2_XXS` 时 KL 散度飙升至 **0.24898**（保留率 81.45%）；降到 `UD-IQ1_S` 更是恶化到 **0.40088**（保留率仅 76.48%）。

**选型红线非常清晰**：只要设备总内存 + 显存允许，优先锁定 **4-bit（`Q4_K_M` / `UD-IQ4_XS` / `UD-Q4_K_XL`）**；16GB 显存若想把更多层塞进 GPU，底线是 **3-bit（`UD-Q3_K_XL`）**；1-bit 和 2-bit 只适合尝鲜，不适合拿来做 Coding Agent。

* * *

## 三、本机一手实测：RTX 5070 Ti 16GB 台式机跑得动吗？

很多个人开发者最关心的问题是：**没有 24GB/32GB 旗舰卡，在主流的 16GB 显存 + 32GB 内存[台式机](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)上，跑 34.4GB 的 Qwen4 官方 Q4 会不会卡顿？**

下面是我们在真实台式机环境下的完整实测记录。

### 1. 测试环境与运行时关键对照

测试平台为一台搭载 RTX 5070 Ti 16GB 显卡的 Windows 11 台式机：

选购独立显卡

*   **硬件基线**：Windows 11 专业版 Build 26300 / Intel Core i9-14900HX（24 核 32 线程） / 32GB DDR5 内存（实际可用 31.6GB） / NVIDIA RTX 5070 Ti（16303 MiB 显存，Blackwell `sm_120`，CUDA 13.3，驱动 610.60） / 1TB NVMe SSD
*   **运行时版本**：**Ollama 0.40.21**（升级前的旧版 0.24.0 直接报错 `412` 无法拉取 Qwen4，且对 Blackwell 架构支持不佳——同机跑 17GB 的 `qwen3.5:27b` 密集模型仅 7.9 tok/s；升级到 0.40.21 后正确识别 `compute=12.0`，对照的 `qwen3.5:9b` 直接飙到 123.0 tok/s）

### 2. 吞吐速度与显存占用实测

![Image 3: Qwen4-35B-A3B 台式机解码速度对比图](https://www.datalearner.com/resources/ai_resources/images/15b82ebb-be62-46a6-aa8a-a9a1f4d00411.jpg)

Qwen4-35B-A3B 台式机解码速度对比图

点击图片放大

在相同提示词、`temperature=0`、256 token 输出条件下，测试结果如下（对应官方 `qwen4:35b-a3b` Q4_K_M）：

| 测试配置 | 解码速度 tok/s（均值 / 区间） | 预填充速度 tok/s | 首字延迟 TTFT | 显存峰值 | 卸载分布 |
| --- | --- | --- | --- | --- | --- |
| **Qwen4-35B-A3B · 8K 上下文** | **74.3**（62.7–80.2） | 404 | 0.16 s | 15,442 MiB | **35% GPU / 65% CPU** |
| **Qwen4-35B-A3B · 32K 上下文** | **66.4**（59.0–73.8） | 377 | 0.21 s | 15,294 MiB | **35% GPU / 65% CPU** |
| **Qwen4-35B-A3B · 纯 CPU（`num_gpu=0`）** | 16.0 | 38 | 1.22 s | 692 MiB | 100% CPU |
| 对照：`qwen3.5:9b`（6.1GB，100% GPU） | 123.0 | 1,090 | 0.86 s | — | 100% GPU |
| 对照：`qwen3.5:27b` dense（旧运行时 0.24.0） | 7.9 | 67 | 23.4 s | 15,924 MiB | — |

这组实测[数据](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)透露出三个极有价值的结论：

1.   **35% GPU 卸载就能撬动 4.6 倍加速**：虽然 36GB 的运行体积既大于 16GB 显存也大于 32GB 物理内存，Ollama 只能将 35% 的层放进显存、其余走内存与系统页缓存，但仅加速注意力层与共享专家就把速度从纯 CPU 的 16.0 tok/s 拉到了 **74.3 tok/s**，流畅度远超人类阅读速度。
2.   **混合线性注意力的长上下文红利兑现了**：上下文从 8K 扩大到 32K，显存几乎没有增长（15.44 GB → 15.29 GB），解码速度仅下降 11%。在 12K 长文大海捞针检索实测中，首字延迟 5.75 s、输出 13.5 tok/s，并准确命中隐藏暗号 `XRAY-7741-QUARTZ`。
3.   **跨代体验差距悬殊**：同样在 16GB 显存平台上，跑 56B 总参的 Qwen4-35B-A3B（74.3 tok/s）体感远好于强塞 27B 密集模型。

### 3. 最容易踩的体感陷阱：冷启动 vs 热态

如果你第一次把 Qwen4-35B-A3B 跑起来只看到个位数的 tok/s，**千万别急着卸载**：

| 加载状态 | 模型加载耗时 | 首字延迟 | 实测解码速度 |
| --- | --- | --- | --- |
| **首次磁盘冷加载**（刚装完/刚开机） | 40.2 s | ≈16 s | **2.0 tok/s**（⚠️ 假象） |
| 卸载后重新加载（系统页缓存已热） | 17.4 s | 0.5 s | 43.9 tok/s |
| **连续第二次请求（完全热态）** | **0 s** | **0.08 s** | **63.1–74.3 tok/s** |

由于 34.4 GB 权重超过了 32GB 物理内存的剩余空间，首次运行时操作系统正在把权重从 NVMe SSD 灌入页缓存，前 1–2 次请求本质上是在等磁盘 I/O；**预热 2–3 次请求后，速度就会稳定回升至 60–80 tok/s**。

### 4. 质量抽测与“思考过于啰嗦”的实测警示

本机完成了 6 项涵盖中文常识、算法编程、数学推理、JSON 结构化抽取、12K 长文检索和自定义图片视觉识别的抽测：

*   **常识、数学、指令遵循、长文、视觉全部一次过关**：准确解释高铁安全线的伯努利原理（51.9 tok/s）；水箱铁块数学题算出精确解 `2.8125 cm` 并主动校验浸没与溢出边界（61.3 tok/s）；JSON 抽取严格无多余字符（62.6 tok/s）；在下面这张自定义视觉测试图中，验证码 `KD-7301-ZULU`、左侧红色右侧蓝色以及 `3 + 4 = 7` 三项全部一次识别准确（59.5 tok/s）。

![Image 4: Qwen4-35B-A3B 本机视觉多模态抽测图](https://www.datalearner.com/resources/ai_resources/images/047d4918-5ddb-45d2-a117-e57d037324f9.png)

Qwen4-35B-A3B 本机视觉多模态抽测图

点击图片放大

*   **唯一翻车点：代码题在默认预算下被“思考”吃光输出**：在编写 $O \left(\right. n log ⁡ k \left.\right)$ 的 `top_k_frequent` 时，默认 `high` 思考档位下思考链波动极大（两次运行分别输出 **6,786** 和 **13,954 字符**），直接耗尽了 1500 token 的 `num_predict` 预算，导致最终正文为空；直到把预算拉高到 **4096**（或关闭思考 `think=off`），才完整输出带类型注解、边界处理与复杂度推导的高质量代码。

这一本机发现与第三方权威测试完全吻合——Artificial Analysis 的报告明确指出，Qwen4-35B-A3B 在跑完 Intelligence Index 时一共生成了 **1.75 亿 token**，远超同级模型 **9,590 万 token** 的中位数，属于典型的“高智商话痨”。

* * *

## 四、全平台硬件速度参考（实测 + 推测）

除了本机 RTX 5070 Ti 16GB [台式机](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)实测外，结合开源社区（Reddit LocalLLaMA、Unsloth、OpenRouter 等）的公开跑分，以及基于显存带宽和 3B 激活特性的推算，我们整理了一份主流硬件速度参考表（明确区分**实测**与**推测**）：

| 硬件平台 | 推理引擎与量化方案 | 上下文 / MTP 设置 | 生成速度（tok/s） | [数据](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)来源 |
| --- | --- | --- | --- | --- |
| **RTX 5090 32GB** | `llama.cpp` · `UD-IQ4_XS`（Engram 放内存） | 常规~长上下文（实测可开至 250K） | 最高约 **258** | 【业界实测】 |
| **RTX 4090 24GB + 32GB 内存** | `llama.cpp` / LM Studio · `UD-IQ4_XS`（Engram 放 SSD） | 32K，关思考（无 MTP / 开 MTP） | **123** / **158**（252K 带图可跑通） | 【业界实测】 |
| **RTX 3090 24GB + 32GB 内存** | `llama.cpp` · `UD-IQ4_XS`（Engram 放内存/SSD） | 8K–32K（视是否开 MTP） | 约 **100–145** | 【推测】 |
| **RTX 5080 / 5070 Ti 16GB** | `llama.cpp` · `UD-Q3_K_XL` / `UD-IQ4_XS` + MTP | 8K–32K，Engram 放内存/SSD | 约 **90–130** | 【推测】 |
| **RTX 5070 Ti 16GB 台式机 + 32GB 内存** | **Ollama 0.40.21 · `Q4_K_M`（35% GPU）** | **8K / 32K（热态，未开 MTP）** | **74.3 / 66.4** | **【本机实测】** |
| **RTX 3060 12GB** | `llama.cpp` · `UD-IQ4_XS` | 常规上下文 | 最高约 **58** | 【业界实测】 |
| **8GB 显存笔记本** | `llama.cpp``UD-IQ4_XS`（`--moe-cache-mib 2560`） / Ollama `UD-Q4_K_XL` | 32K / 112K | **~40** / **21–25** | 【业界实测】 |
| **AMD Radeon PRO V620 32GB** | ROCm 7.2.3 · `UD-Q4_K_XL`（Engram 放内存） | 9K（无 MTP / Draft 2 MTP） | **49.1 / 62.0**（预填充 1,200–1,660） | 【业界实测】 |
| **Apple M5 Max 128GB** | oMLX · `oQ6e-mtp` | 最高 1M 窗口 | **100+**（预填充 2,451） | 【业界实测】 |
| **Apple M3 Max 128GB** | MLX / 4-bit 级量化 | 常规上下文 | **73.4**（预填充 840） | 【业界实测】 |
| **Apple M4 Pro / M3 Pro 24–36GB** | MLX 4-bit / `UD-IQ4_XS`（Engram 放 SSD） | 8K–32K | 约 **45–75** | 【推测】 |
| **纯 CPU（i9-14900HX + 32GB DDR5）** | **Ollama 0.40.21 · `Q4_K_M`** | **8K** | **16.0** | **【本机实测】** |

> **云端 API 成本参考**：如果不具备本地部署条件，Qwen Cloud 与 OpenRouter 上的 `qwen4-35b-a3b` 托管 API 价格约 **$0.04 –$0.06 / 百万输入 token、$0.30 –$0.36 / 百万输出 token**，吞吐普遍在 **146–252 tok/s**。

值得注意的是：**在 RTX 4090、Apple M5 与 AMD V620 上开启原生 MTP（Draft 2–3）后，均可稳定获得 22%–28% 的额外解码提速**。因此如果将本机 RTX 5070 Ti 16GB 从 Ollama 切换为支持 Engram 卸载和 MTP 的 `llama.cpp`，吞吐还有望从 74.3 tok/s 进一步推高至 90–120 tok/s 区间。

* * *

## 五、手把手部署教程：如何部署 Qwen4-35B-A3B？

根据你的使用习惯与折腾意愿，本地部署 Qwen4 共有三种主流方案：**新手图省事选 Ollama，追求极限速度与低显存优化选 `llama.cpp`，不想敲命令行选 LM Studio**。

### 方案 A：Ollama 一键部署（最简单，4 步搞定）

适合 Windows / macOS / Linux 新手，开箱即带视觉与工具调用支持，并提供兼容 OpenAI 的本地 API（默认 `http://localhost:11434`）。

**第 1 步：安装或升级 Ollama 至 0.40.21+** 旧版本无法识别 `qwen4exp` 架构（会直接报错 `412`），请务必先升级至最新版。Windows 用户可从官方 GitHub Releases 下载安装包；若直连较慢，可通过镜像下载并校验 SHA256。

**第 2 步：配置模型存储路径与常驻内存（强烈建议）** Qwen4 官方包约 34.4 GB，建议存放在空间充裕的 **NVMe SSD**[数据](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)盘，并开启常驻防止反复冷启动。以 Windows PowerShell 为例：

```
# 1. 指定模型目录到 NVMe 数据盘（避免塞满 C 盘）
[Environment]::SetEnvironmentVariable("OLLAMA_MODELS", "D:\data\ollama", "User")

# 2. 设置常驻内存（避免默认 5 分钟自动卸载后重新冷加载）
[Environment]::SetEnvironmentVariable("OLLAMA_KEEP_ALIVE", "-1", "User")
```

> 配置完环境变量后，**重启 Ollama 服务（或退出托盘图标再重新打开）**使其生效。

**第 3 步：拉取官方 Q4_K_M 模型**

```
ollama pull qwen4:35b-a3b
```

下载总大小约 34.4 GB。拉取完成后可执行 `ollama list` 和 `ollama show qwen4:35b-a3b` 确认模型能力列表包含 `completion, vision, tools, thinking`。

**第 4 步：启动对话与常用管理命令**

```
# 终端直接交互运行
ollama run qwen4:35b-a3b

# 查看显存/内存卸载比例与当前上下文长度
ollama ps

# 用完后手动卸载释放显存和内存
ollama stop qwen4:35b-a3b
```

> 首次启动后建议随便发 2–3 句简单对话完成页缓存预热，即可达到 60–80 tok/s 的热态速度。

* * *

### 方案 B：`llama.cpp` 进阶部署（速度最快，榨干显存与 MTP 加速）

只有 `llama.cpp`（`llama-server`）能完整释放 Qwen4 的三大新特性：**把 20B Engram 强制卸载到内存/SSD、按需延迟加载、以及开启原生 MTP 投机解码（额外提速 ~25%）**。

**第 1 步：获取最新版 `llama.cpp`** 从 `ggml-org/llama.cpp` GitHub Releases 下载对应平台（CUDA / ROCm / Metal）的最新预编译版本，确保版本发布日期晚于 2026 年 12 月 4 日以支持 `qwen4exp` 架构。

**第 2 步：下载 Unsloth Dynamic v3.1 GGUF 与视觉投影文件** 前往 Hugging Face 或国内魔搭 ModelScope（见文末地址）下载对应档位的 GGUF 文件：

*   **24GB / 32GB 显存**：推荐下载 `UD-IQ4_XS` 或 `UD-Q4_K_XL`（含 2 个分片文件，放在同一目录即可）
*   **16GB 显存**：推荐 `UD-Q3_K_XL` 或 `UD-IQ4_XS`
*   如需图像理解能力，一并下载同仓库下的 `Qwen4-35B-A3B-mmproj-BF16.gguf`

**第 3 步：启动 `llama-server`（自带 Web UI 与 OpenAI 兼容 API）**

```
llama-server   -m Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf   --mmproj Qwen4-35B-A3B-mmproj-BF16.gguf   -ngl 99 -fa on --jinja -c 32768   --load-mode mmap --lazy-mode on   -ot per_layer_token_embd=CPU   --spec-type draft-mtp --spec-draft-n-max 2   --cache-type-k q8_0 --cache-type-v q8_0   --port 8080
```

核心参数说明：

*   `-ot per_layer_token_embd=CPU`：将 20B Engram 嵌入表留在内存/SSD，不占宝贵显存；
*   `--load-mode mmap --lazy-mode on`：开启内存映射与按需加载，显著降低实际内存峰值；
*   `--spec-type draft-mtp --spec-draft-n-max 2`：开启内置 MTP 投机解码，白嫖 20%+ 提速；
*   若是 **8GB–12GB 小显存**装不下核心 MoE 层，可补充 `-ncmoe` 和 `--moe-cache-mib 2560` 参数动态缓存热门专家。

启动后在浏览器打开 `http://127.0.0.1:8080` 即可直接聊天，也可直接接入 Cursor、Cline、Roo Code、Open WebUI 等客户端。

* * *

### 方案 C：LM Studio / Unsloth [Desktop](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#) 图形化部署（零命令行）

适合不习惯终端操作的用户：

1.   安装并更新至最新版 **LM Studio**（或 **Unsloth Desktop**）；
2.   在内置模型搜索栏输入 `Qwen4-35B-A3B`，按显存大小选择 `UD-IQ4_XS` 或 `UD-Q4_K_XL` 一键下载；
3.   在右侧加载设置中开启 **Flash Attention**、将 **Context Length** 设为 `32768`（显存宽裕可拉高至 128K+），并将 **KV Cache Quantization** 设为 `Q8_0` 即可开箱使用。

* * *

## 六、五大实战避坑指南

在实际部署与压测过程中，下面五个坑最容易卡住进度：

1.   **Windows 静默安装 Ollama 假死**：Ollama 的 Inno 安装器静默安装完成后会拉起托盘进程并持续等待退出，自动化脚本里**切忌加 `Start-Process -Wait`**，安装通常 20 秒内即可完成，查注册表或 `ollama --version` 即可确认。
2.   **代理 Fake-IP 导致 Cloudflare R2 下载被拒**：如果本机开了带 Fake-IP（`198.18.x.x`）的代理，直接 `ollama pull` 会报错 `redirect target not allowed:... resolves to non-public 198.18.x.x`。**解法**：显式为 Ollama 进程配置环境变量 `HTTPS_PROXY=http://127.0.0.1:7890`（改为你的实际代理端口），交由代理侧解析域名即可满速拉取。
3.   **Ollama 无法直接导入 Unsloth 分片 GGUF**：试图用 `ollama create` 导入两分片的 `UD-Q3_K_XL` 会直接报错 `invalid split GGUF:... has 1 shards, expected 2`。如果坚持在 Ollama 里跑自定义分片量化，需先用 `llama-gguf-split --merge` 合并成单文件；但更推荐直接切到上面的 **方案 B（`llama.cpp`）**。
4.   **NVMe SSD 与内存余量是流畅度的硬前提**：只要物理内存小于 48GB，模型必须放在 **NVMe SSD**（机械盘冷启动会跌到分钟级），且推理时避免同时开过多吃内存的软件，防止页缓存被挤出导致热态退化成 2 tok/s 的冷态。
5.   **输出预算必须留足，按任务切换思考档位**：Qwen4 支持 `off / low / medium / high / xhigh / max` 六档思考强度（默认 `high`，官方推荐采样 `temp=1.0, top_p=0.95, top_k=20`）。**编程与复杂推理请把 `num_predict` / `max_tokens` 至少设到 4096（建议 8192+）**；简单问答或格式化抽取直接设 `think=low` 或 `off` 更稳更快。

* * *

## 七、不同硬件的最终选型建议

![Image 5: Qwen4-35B-A3B 硬件量化选型速查卡](https://www.datalearner.com/resources/ai_resources/images/b202235d-eea6-4d52-ba56-e833da868ab2.jpg)

Qwen4-35B-A3B 硬件量化选型速查卡

点击图片放大

把显存、内存与工具链揉在一起，不同配置的最优落地策略可以浓缩为这张表：

| 硬件配置 | 推荐量化版本 | 推荐推理框架 | 建议上下文上限 | 预期体验 |
| --- | --- | --- | --- | --- |
| **8GB–12GB 显存 + 32GB 内存** | `UD-IQ4_XS`（Engram 放内存/SSD）或 `UD-IQ2_XXS` | `llama.cpp` / Unsloth [Desktop](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#) | 16K–32K | 25–58 tok/s，日常对话与轻度代码可用 |
| **16GB 显存 + 32GB 内存**（如 RTX 5070 Ti / 5080 / 4060 Ti 16G） | 省心选 Ollama **`Q4_K_M`**；极客选 `llama.cpp`**`UD-Q3_K_XL` / `UD-IQ4_XS`** | Ollama 0.40.21+ 或 `llama.cpp` | **8K–32K** | **66–74 tok/s（Ollama 实测）**；开 MTP 预计可冲 90+ tok/s，主力 Coding 完全胜任 |
| **24GB 显存 + 32–64GB 内存**（如 RTX 4090 / 3090 / 7900 XTX） | **`UD-IQ4_XS`**（主干全进显存，Engram 放内存/SSD） | `llama.cpp` / LM Studio | **128K–256K** | **120–160 tok/s**，本地长上下文 + 多模态 Agent 的黄金性价比组合 |
| **32GB 显存 + 64GB 内存**（如 RTX 5090） | **`UD-Q4_K_XL`** 或 `UD-Q5_K_M` | `llama.cpp` / vLLM / SGLang | **256K–512K** | **200–258 tok/s**，媲美云端高速 API 的无妥协体验 |
| **Apple Silicon 24GB / 32GB** | **`UD-IQ4_XS`**（24GB）或 **`UD-Q4_K_XL`**（32GB） | MLX / Unsloth Desktop | 32K–64K | 45–75 tok/s（推测），静音高效 |
| **Apple Silicon 64GB–128GB** | **`UD-Q6_K` / `UD-Q8_K_XL`** 或 oMLX `oQ6e-mtp` | oMLX / MLX | **256K–1M** | **73–100+ tok/s**，直接解锁完整 1M 上下文与极高保真精度 |

综合架构特性与实测结果，Qwen4-35B-A3B 是非常值得在消费级硬件上常驻的开源全能模型。它用“35B MoE + 20B 可卸载 Engram + 混合线性注意力 + 内置 MTP”的工程组合拳，让主流 16GB 显存[台式机](https://www.datalearner.com/blog/qwen4-35b-a3b-local-deployment-tutorial-benchmark#)也能以 **74 tok/s** 的速度跑起接近旗舰水准的代码与多模态能力——只要牢记**升级运行时、放 NVMe 常驻、给足思考预算**这三条原则，它就能稳稳接管本地开发工作流。

* * *

## 附：Qwen4-35B-A3B 模型与工具下载地址汇总

### 1. 官方原始权重（BF16 / Transformers / vLLM / SGLang）

### 2. 本地量化权重（GGUF，适合 llama.cpp / Unsloth / LM Studio）

*   **Unsloth Dynamic v3.1 GGUF（Hugging Face，含 1-bit～8-bit 全档位与内置 MTP）**：[https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)
*   **Unsloth Dynamic v3.1 GGUF（ModelScope 国内直连）**：[https://www.modelscope.cn/models/unsloth/Qwen4-35B-A3B-GGUF](https://www.modelscope.cn/models/unsloth/Qwen4-35B-A3B-GGUF)
*   **ggml-org GGUF（llama.cpp 官方维护，提供 Q4_K_M / Q6_K / Q8_0）**：可通过命令 `llama-server -hf ggml-org/Qwen4-35B-A3B-GGUF:Q6_K` 直接拉取运行

### 3. 一键部署客户端与官方文档

*   **Ollama 模型库（需升级至 0.40.21+）**：[https://ollama.com/library/qwen4](https://ollama.com/library/qwen4) （终端执行 `ollama pull qwen4:35b-a3b`）
*   **LM Studio 模型页**：[https://lmstudio.ai/models/qwen4](https://lmstudio.ai/models/qwen4)
*   **Unsloth 本地部署与 Engram 卸载指南**：[https://unsloth.ai/docs/models/qwen4](https://unsloth.ai/docs/models/qwen4)
*   **Hugging Face 官方技术博客（含架构与多框架配方）**：[https://huggingface.co/blog/qwen4](https://huggingface.co/blog/qwen4)
