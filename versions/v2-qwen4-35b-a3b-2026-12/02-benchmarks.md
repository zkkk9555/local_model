# v2 本机实测基准

> 机器：RTX 4060 Ti 8 GB / Ryzen 7 7800X3D / 32 GB DDR5-6000 / Win11 26300 / 驱动 560.94
> 模型：Qwen4-35B-A3B `UD-Q3_K_XL`（ModelScope，两分片，SHA256 见 `01-deploy.md`）
> 日期：2026-12-08
> 原始数据：`reports/bench-*.json`、`reports/stability-*.json`

## 0. 结论速查

| 场景 | 推荐配置 | decode | prefill | TTFT | 显存峰值 |
|---|---|---:|---:|---:|---:|
| 短问答 / 日常（16K） | **Strata Vulkan · MTP2 · 16K** | 52–58 tok/s | — | 0.7s | 7.05 GB |
| 短问答（只用 llama.cpp） | **llama.cpp · 3GB 专家缓存 · 16K** | 50.3 tok/s | — | 0.2s | 7.01 GB |
| 中等长文（16K, 8.7K prompt） | **Strata Vulkan · MTP2 · 16K** | 39.2 tok/s* | 693 tok/s | 12.6s | 7.06 GB |
| 中等长文（16K, 5K prompt, 长生成） | **Strata Vulkan · MTP2 · 16K** | 57.2 tok/s | 708 tok/s | 7.0s | 7.07 GB |
| 中等长文（16K, 5K prompt, 长生成） | llama.cpp · 3GB 专家缓存 · 16K | 36.1 tok/s | 350 tok/s | 14.2s | 6.94 GB |
| 长文（32K, 24K prompt） | **Strata Vulkan · MTP2 · 32K** | 54.1 tok/s | 656 tok/s | 37.1s | 7.06 GB |
| 长文（32K, 24K prompt） | llama.cpp · 2GB 专家缓存 · 32K | 30.2 tok/s | 504 tok/s | 48.3s | 7.13 GB |
| 64K 边界（55K prompt） | Strata Vulkan · MTP2 · 64K | 38.9 tok/s* | 530 tok/s | 103.6s | 7.05 GB |

\* 只生成了 10 个 token（检索题），decode 样本短，仅作方向参考；长生成行才是稳定值。

## 1. 测试方法

- 每次请求用 `bench.ps1` 发非流式 `/v1/chat/completions`，`temperature=0`、`reasoning_effort=none`。
- 速度取服务返回的 `timings.prompt_per_second` / `timings.predicted_per_second`。
- TTFT 近似 = `prompt_ms + 1 / decode_tok_s`，不是流式首包时间。
- 显存：请求期间每 400ms `nvidia-smi` 采样取峰值。
- 内存：请求期间取目标进程 WorkingSet 峰值（llama-server 或 Strata）。
- 长文测试：生成重复中文填充段落，在第 37 段插入 `QX-7319-ALPHA`，要求模型只回答编号；答对才算通过。
- 每组配置先跑一次 warm-up，再取 2–3 次稳定值；冷启动首问单独标注。
- **重要**：llama.cpp 和 Strata 的“首问”都明显慢于后续请求（页缓存 + 专家缓存填充），不要把首问当稳定速度。

## 2. llama.cpp b13045（CUDA 12.4）

固定参数：`--cpu-moe`、`-ot per_layer_token_embd=CPU`、`--load-mode mmap --lazy-mode on`、`--fit off`、`--cache-ram 0`、`-fa off`、F16 KV、`--parallel 1`。

### 2.1 无专家缓存（最小安全首跑）

| 项 | 16K 短问答（warm） | 16K 冷首问 | 16K 长文 8,739 token |
|---|---:|---:|---:|
| prompt tokens | 4（前缀命中） | 23 | 8,739 |
| prefill tok/s | 32.6–33.8 | 8.5 | **196.7** |
| decode tok/s | **31.7–34.2** | 10.5 | 16.8* |
| TTFT | 0.15–0.40s | 2.8s | 44.5s |
| 显存峰值 | 3,775 MiB | 3,775 MiB | 3,919 MiB |
| 进程内存峰值 | 11,860 MiB | 11,860 MiB | 16,337 MiB |

> 结论：能跑，但显存只用 3.8 GB，**大量显存空着没用**；短问答只有 31–34 tok/s。

### 2.2 2 GB 专家缓存（`--moe-cache-mib 2048`）

| 项 | 16K 短问答（warm） | 16K 长文 8,739 | 32K 短问答（warm） | 32K 长生成 24,324 |
|---|---:|---:|---:|---:|
| prefill tok/s | — | 201.1 | — | **504.1** |
| decode tok/s | 42.1–45.3 | 16.4* | 43.7 | **30.2** |
| TTFT | 0.2s | 43.5s | 0.2s | 48.3s |
| 显存峰值 | 5,985 MiB | 5,985 MiB | 6,759 MiB | 7,134 MiB |
| 内存峰值 | 11,564 MiB | 16,193 MiB | 11,564 MiB | 16,090 MiB |

> 结论：**2 GB 缓存是 32K 的安全档**；短问答提升约 +30%，长文 prefill 略升。
> `16.4*` 是 11-token 检索短样本，偏保守；同配置的长生成稳定值见 2.4。

### 2.3 3 GB 专家缓存（`--moe-cache-mib 3072`）

| 项 | 16K 短问答（warm） | 16K 长文 8,739 | 16K + MTP1 | 重启后 16K 复测 |
|---|---:|---:|---:|---:|
| prefill tok/s | 32.6–33.8（短） | **259.6** | — | — |
| decode tok/s | **49.6–50.3** | 18.0* | **54.2** | 41.0 |
| TTFT | 0.15s | 33.7s | — | — |
| 显存峰值 | 6,869–7,011 MiB | 7,011 MiB | **7,931 MiB** | 6,888 MiB |
| 内存峰值 | 11,860 MiB | 16,427 MiB | 10,529 MiB | 11,555 MiB |

> 结论：**3 GB 是 16K 的甜点**，短问答 50 tok/s；32K 不建议用 3 GB（KV 再加约 0.73 GB，余量太薄）。
> MTP1（`--n-cpu-moe 40 --spec-type draft-mtp --spec-draft-n-max 1`）在 3 GB 档只快约 +8%，显存却到 **7.93 GB**，只剩 257 MiB；接受率约 74%。只适合短上下文、且接受这个余量。
> `18.0*` 是 11-token 检索短样本；同配置的长生成稳定值是 **36.1 tok/s**（见 2.4）。

### 2.4 长生成（与 Strata 同口径）

为了让 decode 不受“只生成 10 个 token”的短样本影响，补跑了两组长生成（`max_tokens=192`）：

| 配置 | prompt tokens | prefill | decode | TTFT | 显存峰值 | 内存峰值 |
|---|---:|---:|---:|---:|---:|---:|
| llama 16K + 3GB 缓存 | 4,980 | 350.2 tok/s | **36.1 tok/s** | 14.2s | 6,944 MiB | 15,356 MiB |
| llama 32K + 2GB 缓存 | 24,324 | 504.1 tok/s | **30.2 tok/s** | 48.3s | 7,134 MiB | 16,090 MiB |

> 对比 Strata 同口径：16K/5K prompt 是 707.7 prefill、57.2 decode、7.0s TTFT；32K/24K prompt 是 655.9 prefill、54.1 decode、37.1s TTFT。
> **Strata 的 prefill 约 1.3–2.0×，decode 约 1.6–1.8×，TTFT 少一半以上。**

### 2.5 llama.cpp 分档结论

| 档位 | 用途 | decode（短/长） | 显存 | 建议 |
|---|---|---:|---:|---|
| 16K + 无缓存 | 最小安全首跑 | 32 / 17 | 3.8–3.9 GB | 只用于验收 |
| 16K + 2 GB | 保守日常 | 42–45 / 16 | 6.0 GB | 想留显存余量 |
| **16K + 3 GB** | **日常主力** | **50 / 36** | 7.0 GB | 推荐 |
| 32K + 2 GB | 长文 | 44 / 30 | 7.13 GB | 推荐 |
| 16K + 3 GB + MTP1 | 短问答加速 | 54 / — | 7.93 GB | 可选，余量小 |
| 64K + F16 KV | 边界 | 未测 | 预计 >8 GB | 不建议，需换 Q8 KV |

## 3. RustingStrata 1.7.0（Vulkan）

固定参数：`--gpu --backend vulkan --device 0`（device 0 = NVIDIA 4060 Ti，device 1 = AMD 核显）、`--kv q8`、`--vram-margin 384`、`--chunk 1024`、`--cache-ram 1024`、`--parallel 1`。
**CUDA 后端在本机首次加载时冻死整机，已弃用；见 `reports/incident-20261208-strata-cuda-freeze.md`。**

### 3.1 4K（最小可用）

| 项 | 短问答（warm） | 长文 3,484 token |
|---|---:|---:|
| prefill tok/s | —（短 prompt 不具代表性） | **368.5** |
| decode tok/s | 45.5–53.9 | 20.2* |
| TTFT | 0.2s | 9.5s |
| 显存峰值 | 6,923 MiB | 6,927 MiB |

### 3.2 16K（无 MTP）

| 项 | 短问答（warm） | 长文 8,739（检索） | 长文 4,967（长生成） |
|---|---:|---:|---:|
| prefill tok/s | —（短 prompt 不具代表性） | **693.3** | **743.6** |
| decode tok/s | 47.7–55.3 | 39.2* | **46.1** |
| TTFT | 0.2s | 12.6s | 6.7s |
| 显存峰值 | 7,050 MiB | 7,061 MiB | 7,061 MiB |

### 3.3 16K + MTP2（推荐日常）

| 项 | 短问答（warm） | 长文 4,967（长生成） |
|---|---:|---:|
| prefill tok/s | —（短 prompt 不具代表性） | **707.7** |
| decode tok/s | 52.4–58.4 | **57.2** |
| TTFT | 0.2s | 7.0s |
| 显存峰值 | 7,049 MiB | 7,066 MiB |
| 内存峰值 | 10,786 MiB | 13,874 MiB |

> MTP2 比无 MTP 的长生成 decode 46.1 → **57.2 tok/s（+24%）**，显存几乎不变（专家数自动从 2520 降到 2409）。

### 3.4 32K + MTP2（推荐长文）

| 项 | 24,339 检索 | 24,311 长生成 |
|---|---:|---:|
| prefill tok/s | 639.7 | **655.9** |
| decode tok/s | 37.3* | **54.1** |
| TTFT | 38.1s | 37.1s |
| 显存峰值 | 7,052 MiB | 7,056 MiB |
| 内存峰值 | 11,300 MiB | 12,503 MiB |

> 同口径无 MTP 32K：prefill 689.6、decode 47.1（81 token）、TTFT 35.3s。MTP2 在 24K 深度仍有 +15% decode。

### 3.5 64K + MTP2（边界）

| 项 | 54,928 token 检索 |
|---|---:|
| prefill tok/s | **530.2** |
| decode tok/s | 38.9* |
| TTFT | **103.6s** |
| 显存峰值 | 7,051 MiB |
| 内存峰值 | 11,850 MiB |
| 检索 | **正确（QX-7319-ALPHA）** |

> 55K token 单遍可信；64K KV 占 680 MB，专家数降到 1999，速度仍可用。128K 未测。

## 4. 连续请求稳定性

16K + MTP2，20 个不同中文 prompt，每个最多 64 token：

| 指标 | 结果 |
|---|---|
| decode 平均 | **50.3 tok/s** |
| decode 范围 | 33.0–56.4 tok/s |
| 单请求墙钟 | 0.67–2.40 s（平均 1.62 s） |
| 显存 | 7,043 → 7,079 MiB（稳定） |
| 进程 WorkingSet | **9.0 → 16.1 GB**（随不同会话增长） |
| 失败/超时 | **0** |

> 没有出现“从秒级恶化到分钟级”。但**内存会随不同会话累积**：20 个不同 prompt 后进程到 16.1 GB。
> 单用户单会话不会这样；如果拿它当 API/Agent 后端，要监控内存，或把 `--cache-ram` 降到 0。

## 5. 原始报告索引

| 配置 | 文件 |
|---|---|
| llama 16K 无缓存 | `bench-short-zh-*.json`、`bench-long-16k-needle-*.json` |
| llama 16K 2GB | `bench-cache2g-*.json` |
| llama 16K 3GB | `bench-cache3g-*.json` |
| llama 16K 3GB 长生成 | `bench-llama-16k-cache3g-long-gen-*.json` |
| llama 32K 2GB | `bench-32k-*.json` |
| llama 32K 2GB 长生成 | `bench-llama-32k-cache2g-long-gen-*.json` |
| llama 16K MTP1 3GB | `bench-mtp1-*.json` |
| Strata 4K | `bench-strata-vk4k-*.json` |
| Strata 16K 无 MTP | `bench-strata-vk16k-*.json` |
| Strata 16K MTP2 | `bench-strata-vk16k-mtp2-*.json` |
| Strata 32K 无 MTP | `bench-strata-vk32k-*.json` |
| Strata 32K MTP2 | `bench-strata-vk32k-mtp2-*.json` |
| Strata 64K MTP2 | `bench-strata-vk64k-*.json` |
| 20 请求稳定性 | `stability-qwen4-35b-a3b-strata-*.json` |

## 6. 未验证 / 边界

- **llama.cpp 64K**：未测。32K + 2GB 已用 7.15 GB，64K F16 KV 预计超过 8 GB；要测需换 Q8 KV 或降缓存。
- **Strata 128K**：未测。64K 已用 7.05 GB；128K KV 约 1.36 GB，需要更多压缩或更少专家。
- **IQ4_XS**：未下载。质量更高，但主体更大；第二分片与 Q3 相同（同一 SHA256），只需再下 19.1 GB 第一片。
- **Strata calibrate**：未跑。默认参数下已有上述成绩；官方校准可能再找更好的 chunk/MTP 组合。
- **驱动升级**：本机 560.94 较旧；升级到 570+ 后，Strata CUDA 是否恢复未知，本次不冒第二次冻死风险。
- **不同 prompt 的冷热差异**：首问/换话题时可能掉到 10–30 tok/s，稳定值是 warm 后的；报告里已分开标注。
