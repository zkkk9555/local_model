# 00 · 总报告：Qwen4-35B-A3B 本机部署选型

> **调研日期**：2026-12-08（Asia/Shanghai）
> **口径**：模型版本、文件大小和 issue 状态截至 2026 年 12 月；不写“永久最新”。
> **本轮派发**：W1 3 路 + W2 7 路 + W3 10 路 = **20 路**。
> **闭环状态**：可补派缺口 0 条；剩余全部为必须真机、上游发布或登录授权才能闭合的客观缺口。
> **本报告体量**：目标档（≤600 行）。
> **未做的事**：没有下载模型权重、没有运行 llama.cpp、没有修改系统或驱动。

## 📌 目录

| 章节 | 内容 | 你该在什么时候看 |
|---|---|---|
| L1 | 30 秒结论与照抄清单 | 只想知道选哪个、大概多快 |
| L2.1 | 部署档位决策表 | 准备实际下载和启动 |
| L2.2 | 关键数字速查 | 核对精度、内存、上下文和速度 |
| L2.3 | 常见误解纠正 | 看到“8GB 随便跑”“MTP 必快”等说法 |
| L3 | 20 路证据索引 | 要追每条结论的原始过程稿 |
| L4 | 缺口、未验证项与口径 | 判断哪些数字不能当承诺 |

---

## L1 · 30 秒结论（独立成立）

**一句话结论**：这台机器可以运行 Qwen4-35B-A3B，但应采用 **Windows 原生 llama.cpp + `UD-Q3_K_XL` + 16K 单并发 + Engram 放 NVMe + CPU MoE**；先不用 MTP/DFlash2，跑稳后再逐项 A/B。

1. **精度**：首发 `unsloth/Qwen4-35B-A3B-GGUF` 的 `UD-Q3_K_XL`，两片共 30.881 GB；第二片是 11.52 GB Engram，留 SSD 时主体常驻约 19.36 GB。质量档可在干净启动、可用 RAM 稳定约 ≥23 GB 后升级到 `UD-IQ4_XS`。
2. **框架**：主路线是 `llama.cpp b13045` Windows CUDA 12.4；CUDA 出现 `cublasLt64_12.dll / 0xC000001D` 时切同版本 Vulkan。Ollama/LM Studio/Unsloth Desktop 可作 GUI 备选，但三条都没有目标硬件的一键成功证据。
3. **速度**：同一近似机、IQ4_XS、llama.cpp、F16 KV 的公开锚点是 **43.8 tok/s decode、526–529 tok/s prefill**；近似 8GB llama.cpp 样本约 **35–44 tok/s**。RustingStrata 的 **62.7/53.7 tok/s** 是同卡单机用户结果，不是 llama.cpp 或 Q3 的承诺。
4. **MTP**：原生、参数有效，但在 8GB + CPU 专家卸载下可快、可持平、也可回退；必须同机 A/B。
5. **DFlash2**：通用 llama.cpp 已有 DFlash2，但 Qwen4 正确 `attn_mix` tap 仍在 open PR #33695；本机不作为默认方案。

**照抄清单**

```text
1. 下载 Q3_K_XL 两片到 D:\AI\Models\Qwen4-35B-A3B\hf-400b9113，固定 revision 400b9113...
2. 下载后核对两片 SHA256，不混拼 HF 与 ModelScope。
3. 用 llama.cpp b13045 CUDA 12.4 跑 16K、单并发、文本模式、MTP/DFlash2 全关。
4. 参数：--cpu-moe、--fit off、--cache-ram 0、mmap/lazy、PLE CPU override、-fa off、F16 KV。
5. 16K 稳定后再升 32K；64K 只作边界测试。
6. 之后单独测 MTP depth 1；最后才考虑 IQ4_XS、RustingStrata 或 DFlash2。
```

---

## L2 · 决策层

### L2.1 部署档位决策表

| 优先级 | 方案 | 量化/权重 | 框架与后端 | 上下文/KV | MTP/DFlash2 | 采用条件 |
|---:|---|---|---|---|---|---|
| **P0 首跑** | 稳定性验收 | `UD-Q3_K_XL` | llama.cpp b13045，Windows CUDA 12.4 | 16K，F16 KV，单槽 | 全关 | Engram 放 NVMe；CPU MoE；`--fit off`；`--cache-ram 0`；短中文 prompt 通过 |
| **P1 日常** | 扩上下文 | `UD-Q3_K_XL` | 同上 | 32K；VRAM 紧再做 Q8 KV A/B | 先关，后测 MTP1 | 16K 连续多轮稳定；VRAM 峰值控制约 <7.2 GiB |
| **P2 质量** | 质量优先 | `UD-IQ4_XS` | 同 llama.cpp | 16K 起 | 同上 | 干净启动后 available RAM 稳定约 ≥23 GB；与 Q3 同参数 A/B |
| **P3 性能 A/B** | 专用引擎 | `UD-IQ4_XS` | RustingStrata v1.7.0 | 32K→64K，Q8 KV | MTP off | 只跑 base、不用 LoRA；确认当前版本能复现单机用户数据 |
| **P4 故障退路** | CUDA 同签名崩溃 | `UD-Q3_K_XL` | llama.cpp b13045，Windows Vulkan | 16K，F16 KV | 全关 | 确认 `cublasLt64_12.dll / 0xC000001D`；Vulkan 单并发稳定 |
| **P5 第二平台** | Vulkan 也不可用 | Q3/IQ4_XS | WSL2 Ubuntu + llama.cpp Linux CUDA | ext4，VM 内存约 24 GB | 先关 | 已确认 WSL 收益大于配置成本；禁止把模型放 `/mnt/c` |
| **P6 GUI** | 必须图形界面 | Unsloth Desktop：IQ3/IQ2 | Unsloth Desktop Beta | 8K→16K | 先关 | 接受 Beta；手工固定 GPU layers/context；逐项监控 |
| **P7 实验** | 代码/JSON 加速 | Q3/IQ4_XS + Q8 DFlash2 draft | 自建 llama.cpp，含 PR #33695 或等价 tap | 32K，单槽 | `n-max=2/3` | 与 MTP1 同 cache、同 prompt、同 seed；只有净收益才保留 |
| **P8 降级** | Qwen4 无法稳定 | `Qwen3.6-35B-A3B-MTP` `UD-IQ3_S` | llama.cpp | 16K | MTP2 可试 | 接受 256K 上下文与上一代架构 |

### 为什么首发不是 IQ4_XS 或 Q4_K_XL

| 量化 | 下载总量 | Engram 外置后的主体工作集 | Unsloth 质量摘要 | 本机判断 |
|---|---:|---:|---|---|
| `UD-Q3_K_XL` | 30.881 GB | 约 19.36 GB | 准确率 94.0%，Top-1 91.39%，KLD 0.0569 | **首发**：当前 32 GB Windows 仍有操作余量 |
| `UD-IQ4_XS` | 32.037 GB | 约 20.52 GB | 准确率 95.2%，Top-1 91.83%，KLD 0.0532 | **质量升级项**：当前采样约 20.7 GB available，临界 |
| `UD-Q4_K_XL` | 36.239 GB | 约 24.72 GB | 准确率 95.0%，Top-1 93.20%，KLD 0.0375 | **不作为默认**：容易触发 pagefile 和 mmap 驱逐 |

> `Q3_K_XL` 的有效文件 BPW 约 4.35，主体约 4.26，不是字面 3-bit。动态量化会提高敏感张量精度，并包含量化元数据。

### L2.2 关键数字速查

| 数字 | 值 | 口径 | 证据 |
|---|---:|---|---|
| 模型主体 | 35B 总参数 / 3B 激活 | 官方模型卡 | Qwen 官方模型卡、config、llama.cpp Qwen4 源码 |
| 完整检查点 | 约 56.8B 参数 | 35B 主体 + 20B n-gram + 2B MTP | HF API 56,823,261,843；模型卡参数拆分 |
| BF16 原版 | 约 114 GB | 官方仓库文件树 | HF/ModelScope |
| 官方 FP8 | 约 60 GB | 官方镜像 | HF Qwen4 FP8 |
| Q3 文件 | 30.881 GB / 28.76 GiB | 两片，精确字节 30,881,001,760 | HF + ModelScope + SHA256 |
| Q3 主体 | 19.361 GB / 18.03 GiB | 第一片 | HF 文件树 |
| Engram | 11.520 GB / 10.73 GiB | 第二片，可 SSD lazy-read | HF 文件树 |
| 预计进程 RSS | 18–20 GiB | Q3，Engram 留 SSD，保守外推 | 同卡 IQ4_XS 资源日志 + Q3 文件差 |
| 预计整机 RAM | 27–30 GiB | Windows + llama.cpp + 后台 | 同上 |
| 预计显存 | 6.0–7.4 GiB | 16K–64K，文本，单槽 | 同卡 IQ4_XS 32/64K 日志 |
| llama.cpp 近似速度 | 43.8 tok/s | IQ4_XS、F16 KV、32/64K、4060 Ti 8GB/32GB Windows | RustingStrata issue #248 内同机 llama.cpp 对照，单源 |
| llama.cpp 近似范围 | 35–44 tok/s | 多个 8GB 样本，方向一致 | A04/A18/A20 |
| RustingStrata | 62.7 / 53.7 tok/s | IQ4_XS、Q8 KV、32K/64K、MTP off | 同一单机用户来源，待第二台复现 |
| RustingStrata prefill | 约 1.3–1.5K tok/s | 4060 Ti 8GB/32GB Windows | 同一单机来源 |
| 推荐上下文 | 16K 首跑，32K 日常候选 | 8GB/32GB | A08/A20 |
| 边界上下文 | 64K | 需关后台并监控 | A08/A20 |
| 不建议 | 128K/1M 常驻 | 1M KV 本身远超本机余量 | 官方规格 + A06/A20 |

### L2.3 常见误解纠正

| 流传说法 | 实际 | 依据 |
|---|---|---|
| “35B-A3B 下载只有约 3B 大小” | 3B 是每 token 激活量；完整发布物约 57B，Q3 仍需约 19.4 GB 主体常驻 | 官方模型卡 + HF API |
| “8GB 显存 + 32GB 内存 = 40GB，所以 Q4 能塞下” | VRAM/RAM 不是同一地址空间；Windows、KV、CUDA buffer、Engram 和专家缓存都有开销 | A08/A09/A20 |
| “模型原生 1M，所以本机能跑 1M” | 1M 是能力上限；本机现实起点是 16K，32K 是候选上限，64K 是边界 | A04/A06/A08 |
| “MTP 一定更快” | 大显存全 GPU 常为正收益；8GB CPU offload 可回退，depth 1 也不是绝对安全 | A04/A06/A07/A15/A20 |
| “DFlash2 有 GGUF 就能用” | 通用 DFlash2 能加载不等于 Qwen4 正确 target tap；PR #33695 仍 open | A07/A20 |
| “Q3 名字意味着全部 3-bit” | 动态量化，主体有效 BPW 约 4.26 | A05/A09 |
| “Ollama/LM Studio 是真正一键” | 官方最低多为 Q4；LM Studio 有 32GB API hang issue；Unsloth Desktop 仍 Beta | A16 |
| “CUDA 长中文崩溃只是内存不足” | 已定位到特定 Windows/CUDA `cublasLt64_12.dll` 异常；Vulkan 有单例对照 | A08/A17/A19 |

---

## L3 · 证据层

### 20 路索引

| 路 | 一句话结论 | 过程稿 |
|---|---|---|
| A01 | Qwen4-35B-A3B 确有其模型；35B/3B、1M、Apache-2.0，另有 20B n-gram 与 2B MTP | [A01](子Agent工作文件/A01-模型身份与官方规格.md) |
| A02 | Windows/8GB 可用主线只有 llama.cpp/Ollama；生产框架多被 OS 或硬件门槛挡住 | [A02](子Agent工作文件/A02-8GB显存框架可行性.md) |
| A03 | 精度、内存、MTP/DFlash2 必须分开算；Q3 适合容量受限机 | [A03](子Agent工作文件/A03-精度内存与MTP-DFlash2.md) |
| A04 | 最接近目标是 4060 Ti 8GB/32GB Windows 的 IQ4_XS 实测；Q3 无同配数据 | [A04](子Agent工作文件/A04-近似硬件实测速度.md) |
| A05 | Q3 两片文件、BPW、lazy PLE、CPU MoE、cache-ram 参数全部核实 | [A05](子Agent工作文件/A05-量化与llama.cpp交叉复核.md) |
| A06 | B站/知乎/博客园有可用实践，但 70–90 tok/s 声称未复核 | [A06](子Agent工作文件/A06-中文社区与B站实践.md) |
| A07 | Qwen4 DFlash2 正确 tap 仍在 open PR；MTP 是默认工程路线 | [A07](子Agent工作文件/A07-DFlash2实现审计.md) |
| A08 | 32GB Windows 的 16K/32K/64K 资源边界、CUDA 崩溃与 cache 驱逐风险 | [A08](子Agent工作文件/A08-Windows内存与稳定性.md) |
| A09 | Q3 是稳定性首选；IQ4_XS 是质量升级；Q4_K_XL 不作为默认 | [A09](子Agent工作文件/A09-质量与量化选型.md) |
| A10 | RustingStrata 是第一专用 A/B；Basalt/Tona/Niko 目标档未闭环 | [A10](子Agent工作文件/A10-专用引擎与可部署性.md) |
| A11 | 原生 Windows 先试；WSL2 最后，且需约 24GB VM 与 ext4 | [A11](子Agent工作文件/A11-原生Windows与WSL2比较.md) |
| A12 | HF 固定提交、哈希、下载命令与 D 盘目录方案已给出；禁止混拼镜像 | [A12](子Agent工作文件/A12-下载完整性与磁盘方案.md) |
| A13 | 主要瓶颈是 RAM/PCIe/CPU expert 读取，不是“3B 计算量” | [A13](子Agent工作文件/A13-硬件瓶颈与调参模型.md) |
| A14 | 第一降级模型是 Qwen3.6-35B-A3B-MTP，不是 Qwen3-14B | [A14](子Agent工作文件/A14-备用模型与降级方案.md) |
| A15 | MTP/DFlash2 收益高度依赖显存、cache、任务与 tap | [A15](子Agent工作文件/A15-MTP与DFlash2横评.md) |
| A16 | Ollama/LM Studio/Unsloth Desktop 均无目标机端到端证据 | [A16](子Agent工作文件/A16-GUI与一键路线复核.md) |
| A17 | 同签名 CUDA 崩溃优先切 Windows Vulkan，但 Vulkan 仍需真机验收 | [A17](子Agent工作文件/A17-CUDA与Vulkan绕行.md) |
| A18 | 43.8 与 62.7/53.7 不是同一引擎/量化/KV，不能合并成一条速度 | [A18](子Agent工作文件/A18-速度主结论审计.md) |
| A19 | b13045 参数源码级验证通过；最小首跑用 FA off + F16 KV | [A19](子Agent工作文件/A19-首跑命令验证.md) |
| A20 | 独立收口裁决：CLI、Q3、CUDA 首跑，MTP/DFlash2 不进默认 | [A20](子Agent工作文件/A20-独立收口审计.md) |

### 主题分路报告

| 主题 | 结论 | 报告 |
|---|---|---|
| 模型与许可证 | 真实型号、完整参数与下载边界 | `01_模型身份与许可证.md` |
| 量化与内存 | Q3/IQ4/Q4 的质量、文件与 RAM/VRAM | `02_量化与内存.md` |
| 框架选型 | llama.cpp 主路线，专用引擎/GUI/生产框架边界 | `03_框架选型.md` |
| 速度与 TTFT | 43.8、53.7/62.7、35–44 的口径拆分 | `04_速度与TTFT.md` |
| MTP | 原生、条件加速、必须 A/B | `05_MTP专项.md` |
| DFlash2 | open PR、正确 tap、代码任务实验档 | `06_DFlash2专项.md` |
| Windows 稳定性 | CUDA 故障签名、Vulkan/WSL 退路、监控 | `07_Windows稳定性与故障绕行.md` |
| 中文社区与专用引擎 | B站、知乎、RustingStrata 等证据分级 | `08_中文社区与专用引擎.md` |
| 下载与备用模型 | 哈希、目录、镜像禁忌、降级模型 | `09_下载与备用模型.md` |
| 首跑命令与验收 | 最小命令、MTP 命令、Vulkan 命令 | `10_首跑命令与验收.md` |

---

## L4 · 边界层

### L4.1 缺口声明

| 编号 | 缺什么 | 类别 | 为什么补不上 |
|---|---|---|---|
| G-L4-01 | 本机同机 Q3/IQ4、noMTP/MTP1、16K/32K/64K 的 decode、prefill、TTFT、峰值 RAM/VRAM/pagefile | 需真机/端到端环境 | 四项硬件完全一致的数据只能由本机产生 |
| G-L4-02 | 本机是否复现 `cublasLt64_12.dll / 0xC000001D`，以及上游最终修复版本 | 需真机 + 官方未关闭 | #33789 仍 open/bug-unconfirmed；不同卡有成功也有失败 |
| G-L4-03 | 本机 Vulkan + CPU MoE + PLE + MTP 的完整稳定性与速度 | 需真机/端到端环境 | 只有 4070 SUPER 12GB 单例成功，无目标组合数据 |
| G-L4-04 | MTP depth 1 在 Windows 长生成下的故障率 | 需真机/端到端环境 | #33673 未关闭，且存在 depth 1 长生成反例 |
| G-L4-05 | Qwen4 RadixArk DFlash2 正确 `attn_mix` tap 的主线落地与本机 A/B | 实现未发布 + 需真机 | PR #33695 仍 open；主线只有 residual mean capture |
| G-L4-06 | Ollama/LM Studio/Unsloth Desktop 的目标机一键加载与连续请求稳定性 | 需真机/端到端环境 | 官方 issue 库没有 `Qwen4 + 4060 Ti + 8GB` 目标日志 |
| G-L4-07 | RustingStrata v1.7.0 的第二个独立 4060 Ti 8GB/32GB 复现 | 需公开第二机日志或真机 | 现有 62.7/53.7 来自 v1.5.2 同一作者同源发布 |
| G-L4-08 | HF 与 ModelScope 第一分片的逐字节差异 | 权重二进制，本轮禁止下载 | 同名同大小但 SHA256 不同；只能整套选一端 |
| G-L4-09 | 官方技术报告 PDF 与 B站视频口述细节 | 二进制/真人观看边界 | 本轮只允许文本页；未读 PDF、未看视频 |
| G-L4-10 | 小红书、公众号等登录/反爬原帖 | 需账号/授权或页面不可达 | 没有一手正文，不用二次转述补洞 |

**收工口径**：可补派缺口 0 条，本话题已闭环；上表全部为客观缺口。

### L4.2 未验证清单

- 所有 tok/s、TTFT、峰值 RAM/VRAM 都是公开近似机数据或规划值，不是这台 Ryzen 7 7800X3D 的实测。
- Q3_K_XL 没有同量化、同引擎、同上下文的公开速度数据；主报告只把它写成容量优先首发，不承诺 43.8 或 53–63。
- MTP 和 DFlash2 都没有本机同任务 A/B；不能把其他显卡的倍数移植过来。
- RustingStrata、Niko Strata、Basalt Ada 构建、Tona 和三条 GUI 路线均没有目标机完整闭环。

### L4.3 口径声明

- “已验证”指本次 HTTP 200、页面正文/源码实测或官方 issue 状态；不指模型已经运行。
- “未找到”指多轮检索、镜像和站内搜索仍未取得可复核一手材料，不等于绝对不存在。
- 模型许可证为 Apache-2.0；RustingStrata 为源码可见的 RustingStrata License 1.0，不是 OSI 开源许可证。
- 本轮只抓 HTML/JSON/Markdown/源码等文本，没有下载权重、视频、PDF 或二进制。

---

## 最终建议

先按 [90_附录_首跑命令与下载验收.md](90_附录_首跑命令与下载验收.md) 完成下载与哈希校验，再用最小安全命令跑 16K 文本。验收通过后，按“32K → MTP1 → IQ4_XS A/B → RustingStrata A/B → DFlash2 实验”的顺序推进。不要在第一次启动就同时开视觉、长上下文、MTP 和 DFlash2；那会把容量问题、软件 bug 和调参变量混在一起，无法判断是哪一层失败。
