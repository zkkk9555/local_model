# v2 结论与踩坑记录

> 这一页回答：8 GB 的 4060 Ti 跑 Qwen4-35B-A3B，实际能达到什么状态、哪条路最好、哪些说法在本机不成立。

## 1. 三句话结论

1. **能跑，而且日常可用**：16K 短问答 **50–58 tok/s**，32K、24K 深度长文 **54 tok/s**，55K token 长文检索正确。
2. **两条路各有胜负**：
   - **llama.cpp**：最稳，CUDA 直接跑，16K 短问答 50 tok/s；长文 prefill 350–504 tok/s。
   - **Strata Vulkan**：长文强得多，prefill **656–744 tok/s**，32K 长文 decode **54 tok/s**；但 CUDA 后端会把整机冻死，只能用 Vulkan。
3. **显存不是唯一瓶颈，专家缓存和页缓存才是**：同一套 llama.cpp，加 3 GB 专家缓存，短问答从 **31.7 → 50.3 tok/s**；首问冷、后续热，差距可达 3 倍。

## 2. 本机最终推荐

| 你想要的 | 用哪套 | 启动 |
|---|---|---|
| **稳定优先 / 不想折腾** | llama.cpp 16K + 3 GB 专家缓存 | `start-llamacpp.ps1 -Profile q3-16k-cache3g` |
| **llama.cpp 跑长文** | llama.cpp 32K + 2 GB 专家缓存 | `start-llamacpp.ps1 -Profile q3-32k-cache2g` |
| **日常最快（短问答）** | Strata Vulkan 16K + MTP2 | `start-strata.ps1 -Profile strata-16k-vulkan-mtp2` |
| **长文最快（32K）** | Strata Vulkan 32K + MTP2 | `start-strata.ps1 -Profile strata-32k-vulkan-mtp2` |
| **64K 边界** | Strata Vulkan 64K + MTP2 | `start-strata.ps1 -Profile strata-64k-vulkan-mtp2` |
| **只想验收模型能不能跑** | llama.cpp 16K 无缓存 | `start-llamacpp.ps1 -Profile q3-16k` |

> 一张 8 GB 卡同一时刻只能跑一个引擎；换档必须停旧的再起新的。

## 3. 关键发现

### 3.1 专家缓存是最大杠杆

| llama.cpp 16K | 短问答 decode | 显存 |
|---|---:|---:|
| 无 `--moe-cache-mib` | 31.7–34.2 tok/s | 3.8 GB |
| `--moe-cache-mib 2048` | 42.1–45.3 tok/s | 6.0 GB |
| `--moe-cache-mib 3072` | **49.6–50.3 tok/s** | 7.0 GB |

- 8 GB 卡跑 35B MoE，routed experts 在 CPU；GPU 空着 4 GB 不用是浪费。
- 3 GB 是 16K 的甜点；32K 用 3 GB 会把显存顶到约 7.9 GB，只剩不到 300 MB，所以 32K 回到 2 GB。
- 专家缓存不是“越多越好”的线性关系：2 GB → 3 GB 只多约 10%，但显存多 1 GB。

### 3.2 长上下文：Strata 的 Vulkan 后端明显更强

同为 32K、24K token prompt、同模型：

| 引擎 | prefill | TTFT | 长生成 decode | 显存 |
|---|---:|---:|---:|---:|
| llama.cpp（2 GB cache） | 504 tok/s | 48.3s | 30.2 tok/s | 7.13 GB |
| **Strata Vulkan MTP2** | **656 tok/s** | **37.1s** | **54.1 tok/s** | 7.06 GB |

- Strata 的 prefill 快约 **1.3 倍**，TTFT 少约 **11 秒**，长文 decode 快约 **1.8 倍**。
- 16K/5K prompt 更明显：prefill 708 vs 350 tok/s，TTFT 7.0s vs 14.2s，decode 57.2 vs 36.1。
- 这不是模型差异，而是引擎对“CPU 专家 + GPU 混合”的调度差异；llama.cpp 的长 prompt prefill 在 CPU experts 上更吃力。

### 3.3 MTP：llama.cpp 收益小，Strata 收益大

| 配置 | decode | 显存 | 结论 |
|---|---:|---:|---|
| llama 16K + 3GB，无 MTP（短问答） | 50.3 | 7.01 GB | 基线 |
| llama 16K + 3GB，无 MTP（5K 长生成） | 36.1 | 6.94 GB | 长文基线 |
| llama 16K + 3GB，MTP1（短问答） | 54.2（+8%） | **7.93 GB** | 余量只剩 257 MB，不推荐长用 |
| Strata 16K，无 MTP，4.9K 长生成 | 46.1 | 7.06 GB | 基线 |
| Strata 16K，MTP2，4.9K 长生成 | **57.2（+24%）** | 7.07 GB | 推荐 |
| llama 32K + 2GB，无 MTP，24K 长生成 | 30.2 | 7.13 GB | llama 长文基线 |
| Strata 32K，无 MTP，24K 长生成 | 47.1 | 7.05 GB | Strata 基线 |
| Strata 32K，MTP2，24K 长生成 | **54.1（+15%）** | 7.06 GB | 推荐 |

- llama.cpp 的 MTP1 接受率约 74%，但验证开销 + 显存占用把收益压得很小。
- Strata 的 MTP2 在 CPU 专家场景仍然净赚，且显存几乎不变（自动减少 GPU 专家数来换 draft head）。
- **不要照搬“MTP 一定快”或“8GB 上 MTP 一定慢”**：同机 A/B 才是答案。

### 3.4 Strata CUDA 后端 = 整机冻死（严重）

- 2026-12-08 01:40，Strata 1.7.0 CUDA + NVRTC 12.6 在 `compiling CUDA kernels for sm_89` 阶段整机硬冻死，Kernel-Power 41，无 minidump。
- 同一模型、同一引擎的 Vulkan 后端完全正常，加载、4K/16K/32K/64K 都跑通。
- 结论：**本机 v2 只使用 Strata Vulkan**；CUDA 等驱动升级或官方修复后再试。详见 `reports/incident-20261208-strata-cuda-freeze.md`。

### 3.5 Vulkan 的 device 0 必须是 4060 Ti

- 本机 Vulkan 枚举：`device 0 = NVIDIA RTX 4060 Ti`，`device 1 = AMD Radeon 核显`。
- 用 `--device 1` 会跑到核显上，速度掉到个位数；`--device 0` 才是独显。
- 启动脚本默认 `--device 0`，不要改。

### 3.6 首次请求/换话题会明显变慢

- llama.cpp 16K 无缓存：首问 decode 10.5 tok/s，warm 后 31.7–34.2。
- 原因：模型 mmap 页缓存 + 专家路由页 + checkpoint 缓存都要先填充；32 GB 内存装不下 30.9 GB 模型的所有页。
- 所以：**测速前先 warm-up；日常使用第一次提问慢是正常的**。不要用首问数字判断配置好坏。

### 3.7 Strata 内存会随“不同会话”增长

- 20 个不同 prompt 后，Strata 进程 WorkingSet 从 9.0 GB 涨到 16.1 GB，显存稳定。
- 单用户单会话不会这样；拿它当 API/Agent 后端时要监控内存，或把 `--cache-ram` 降到 0（代价是切换历史时重新 prefill）。
- 这不是泄漏证据，但足以在 32 GB 机器上形成压力。

## 4. 调研里哪些结论在本机成立 / 不成立

| 调研说法 | 本机结果 | 判定 |
|---|---|---|
| Q3_K_XL 适合 32 GB Windows 首发 | 两片 30.88 GB，加载/运行稳定 | ✅ 成立 |
| 16K 首跑、32K 候选、64K 边界 | 16K/32K 都过；64K 用 Strata 过 | ✅ 基本成立 |
| `-fa off` + F16 KV 才能稳 | 本机按此跑，无 CUDA 崩溃 | ✅ 成立 |
| `--cache-ram 0`、`--fit off` 必给 | 按此跑稳定；未做反例 A/B | ✅ 采用 |
| llama.cpp 近似 35–44 tok/s | 无缓存 31.7–34.2；3 GB 缓存 50.3 | ✅ 范围内，缓存后可更高 |
| RustingStrata 62.7/53.7 tok/s | 本机 32K MTP2 长生成 54.1；短问答 58.4 | ✅ 同量级，未复现 62.7 |
| “MTP 可能快也可能慢” | llama +8% 但吃显存；Strata +15~24% | ✅ 成立 |
| “8GB 显存 + 32GB 内存能跑 128K” | 64K 已过；128K 未测 | ⚠️ 未验证 |
| CUDA `cublasLt64_12.dll` 崩溃 | 本机 llama.cpp CUDA 没复现；Strata CUDA 是另一种冻死 | ⚠️ 不同故障 |
| Ollama/LM Studio 一键 | 未测，本机直接用 llama.cpp | ⚠️ 未验证 |

## 5. 本机不推荐的做法

1. **Strata CUDA 后端**：会冻死整机。
2. **llama.cpp 16K 无专家缓存当日常**：只有 32 tok/s，浪费 4 GB 显存。
3. **llama.cpp 64K + F16 KV**：32K 已用 7.15 GB，64K 预计 OOM；要测先换 Q8 KV。
4. **MTP1 + 3 GB 缓存长时间跑**：显存 7.93 GB，只剩 257 MB，长 prompt 容易失败。
5. **拿冷启动首问数字做对比**：会低估 2–3 倍。
6. **同时开视觉、长上下文、MTP、DFlash2**：一次只改一个变量。

## 6. 与外部 8 GB 方案对照

| 来源 | 硬件 | 引擎 / 量化 | 公开结果 | 与本机对比 |
|---|---|---|---|---|
| **wiseaser/qwen4-35b-on-8gb-vram-80toks** | RTX 3060 8 GB · i5-12490F · 32 GB DDR4-3200 · Windows | Strata 0.1.74 · `UD-IQ4_XS` · 128K · int8 KV · MTP2 | 自然文本 68.9–72.9 tok/s；结构化 87.1；prefill 1483 @15K、1304 @100K；峰值 6943–7003 MiB | 本机 Q3 + Strata 1.7 Vulkan + 32K MTP2：短 58.4、24K 长生成 54.1；**同量级，低 15–25%** |
| 调研 A04：4060 Ti 8GB + 32GB + Win11 | 同卡、i5-14600KF | Strata 1.5.2 · `UD-IQ4_XS` · 32K/64K · q8 KV · MTP off | 32K 62.7、64K 53.7 tok/s；prefill 1486 | 本机 32K MTP2 长生成 54.1；**接近 64K 那条**，低于 32K 62.7 |
| 调研 A04：4060 8GB + 59GB RAM + Ubuntu | 非 Ti，OCuLink x4 | Strata q4_lite · `UD-Q4_K_XL` · 64K · int8 KV | 51.3–55.1 tok/s；prefill 1396–1551 | 本机 54.1；**基本持平** |
| 调研 A04：4060 Laptop 8GB + 32GB | 笔记本 | Basalt Ada · `UD-IQ3_XXS` + Q8 MTP · 128K | 4K 65.0、130K 50.5 tok/s | 本机 32K 54.1；**同一档位** |
| 调研 A04：4070 Laptop 8GB + 16GB | 笔记本，内存更小 | llama.cpp · `UD-IQ2_S` + Q8 Engram · 32K Q8 KV | 36.2–42.1 tok/s | 本机 Q3 + llama 16K 50.3；**本机更高** |

### 为什么本机没有到 70 tok/s

1. **量化不同**：wiseaser 用 `IQ4_XS`（质量更高、但文件更大），本机用 `Q3_K_XL`；两者不是同一速度口径。
2. **上下文不同**：他们主打 128K，本机 32K；KV 越小、留给专家的显存越多，decode 越高。
3. **校准**：他们跑过 Strata 校准/专门配方；本机是未校准默认参数。
4. **CPU 不同**：7800X3D 的 3D 缓存对 MoE 专家读取通常有利，但本机是 Vulkan 后端，不是 CUDA；两者调度不同。
5. **样本不同**：他们的 87.1 是高度重复的结构化输出（草稿接受率 99%），自然文本是 68.9–72.9；本机 57.2 是普通中文长生成。

> 结论：本机的 54–58 tok/s **不是配置失败**，而是“Q3 + 32K + 未校准 Vulkan”的合理区间。
> 想往 65–70 冲，下一步是 **IQ4_XS + Strata calibrate + 更大上下文**，但 IQ4 主体更大，可能需要牺牲上下文或缓存。

### 可借鉴的他人配置

- **`--ple-io mmap`**（wiseaser）：Windows 上必须；本机 Strata 默认 mmap，llama.cpp 用 `--load-mode mmap --lazy-mode on`。
- **`--expert-cache auto`**：让引擎按空闲显存自动分专家缓存；本机 Vulkan 默认就是这么做的（日志里的 “experts on the GPU”）。
- **`--vram-reserve-mib 384`**：本机用 `--vram-margin 384`，同一思路。
- **`--spec 2`**：本机 MTP2，实测有效。
- **`--prefill auto`**：本机让 Strata 默认/校准决定 chunk，llama.cpp 用固定值。

## 7. 下一步（按性价比）

1. **Strata calibrate**：官方校准 chunk/MTP/短 prompt 阈值，可能再提 5–15%；本机还没跑。
2. **IQ4_XS 质量升级**：第二分片与 Q3 相同，只需再下 19.1 GB 第一片；值得做 Q3 vs IQ4 同机 A/B。
3. **128K 边界**：Strata 64K 已过，128K 需要更多显存压缩；可试 `--kv q4` 或更少专家。
4. **驱动升级**：560.94 → 570+，观察 Strata CUDA 是否恢复；升级前先备份，且不要在无人值守时跑。
5. **长会话内存**：若要做 API/Agent 后端，测 `--cache-ram 0` 与 `--max-ram`，避免 20+ 会话后内存压力。
6. **llama.cpp 64K + Q8 KV**：给“只用 llama.cpp”的长文档补一个 64K 数据点。
