# v2.1 — Qwen4-35B-A3B 在 8GB 显存 / 32GB 内存上的 500K 上下文优化

日期：2026-12-08
硬件：RTX 4060 Ti 8GB（PCIe 4.0 x8）/ Ryzen 7 7800X3D / 32GB DDR5-6000 / Windows
引擎：Strata 0.1.76 CUDA13（`strata.exe`，GGUF + native pack）
模型：Unsloth Qwen4-35B-A3B UD-IQ4_XS（PLE shard2 11.5GB，MTP Q8_0 2.0GB）

## 结论（TL;DR）

1. **v2 的 50–58 tok/s / 55K 上限不是引擎极限，是少了 MTP 和参数没对齐。**
   按 wiseaser 的真实配置补齐后，32K 短问答 **65–71 tok/s**，24K 长文
   prefill **1924 tok/s**、decode **72.6 tok/s**。
2. **MTP 必须压缩到 8GB 能承受的尺寸才划算。** 官方 Q8_0 runtime 占 1961MiB 显存，
   专家缓存只剩 604 槽，速度 44 tok/s；压缩到 IQ4_NL 专家 + Q4_0 词嵌入/输出头后
   只占 1073MiB，缓存回到 1138 槽，速度 65–71 tok/s。
3. **500K 上下文已经跑通，而且不是“能开但不可用”。**
   512K 档 + `STRATA_ROUTE_TAIL_SKIP=7`：
   - **482,145 token** 冷启动：prefill **1476.8 tok/s**，TTFT **326s**，
     decode **53.7 tok/s**，正中间针 `QX-7319-ALPHA` 正确；
   - 301,183 token：prefill **1636 tok/s**，decode **54.1 tok/s**，针正确；
   - 100K：prefill **1822 tok/s**，decode **59.8–62.6 tok/s**。
4. **256K 是日常甜点档。** 14GB 专家常驻 + `--kv int8 --kv-resident 20480`：
   100K prefill 1866 / decode 54–56；200K prefill 1759 / decode 43–56。
5. **k8v4 + `--kv-resident` 是陷阱。** 512K k8v4 档 300K decode 只有 39.8；
   文档明确记录“流式 KV 时 k8v4 25.8 tok/s，而 int8/q4_0 58–64”。GGUF 路线应选
   int8（≤128K）或 q4_0（500K）。
6. **UD-IQ3_XXS 在本引擎上是负结果。** 专家更小、显存缓存升到 956 槽，但 100K
   prefill 只有 **924 tok/s**（IQ4 是 1826），decode 50.3 与 IQ4 持平。
   0.1.76 的 IQ3 专家 down 投影没有 K-quant 那样快的 kernel，所以 500K 档继续用
   IQ4_XS。
7. **视觉可用，但 500K 档建议关掉。** 32K/256K 档保留视觉；512K 档关掉视觉编码器
   可省约 0.6GB 内存，换专家常驻/稳定性。
8. **1M 上下文在这台机器没有实际意义。** 512K 已需要 2.8GB KV（q4_0）+ 10.7GB PLE
   + 12–14GB 专家；1M 的 KV 约 5.4GB（k8v4 也 4GB），会直接挤爆 32GB。
   公开报告也只在 900K/1M 得到 14–18 tok/s。
9. **100K 级长文用 128K 档 + `--pcie-frac 0`**：100K decode **63.3–65.6**，
   检索 74.4；把专家 miss 交给 CPU 计算，绕开 PCIe x8 上传瓶颈。
   但 500K 档不能这么设（CPU 扛不住，只有 36–38），仍用默认 `pcie-frac`。

## 配置矩阵

| 档位 | context | KV | kv-resident | 专家常驻 | 其他 | 适用 |
|---|---:|---|---:|---:|---|---|
| 日常 32K | 32768 | int8 | 0（全在显存） | 14GB | 视觉开，MTP | 最快，65–71 tok/s |
| 100K 长文 | 131072 | q4_0 | 16384 | 14GB | 视觉关，MTP，tail skip，`--pcie-frac 0` | 100K 63–66 tok/s |
| 长文 256K | 262144 | int8 | 20480 | 14GB | 视觉开，MTP | 100K/200K 检索与生成 |
| 500K 快速档 | 524288 | q4_0 | 16384 | 14GB（实际 12.8） | 视觉关，MTP，`ROUTE_TAIL_SKIP=7` | 482K 实测可用，53–54 tok/s |
| 500K 质量档 | 524288 | q4_0 | 16384 | 14GB | 视觉关，MTP，不跳尾 | 300K 40.8 tok/s，质量更保守 |
| 实验 IQ3 | 524288 | q4_0 | 16384 | 14GB | IQ3_XXS | 负结果，prefill 太慢 |

## 实测数据

### 32K 日常档（IQ4_XS + MTP IQ4_NL/Q4_0，`--prefill auto`，`--ple-io direct`）

| 场景 | prefill | decode | 峰值显存 | 峰值内存 |
|---|---:|---:|---:|---:|
| 短问答 128 tok ×3 | – | 65.5 / 71.1 / 69.8 | 6817MiB | 14.4GB |
| 24K 生成 155 tok | 1924 tok/s | 72.6 | 6817MiB | 15.7GB |

### 256K 档（int8 KV，14GB 专家）

| 场景 | prefill | decode | 峰值内存 |
|---|---:|---:|---:|
| 100K 检索 | 1866 tok/s | 54.2 | 16.6GB |
| 100K 生成 | 1839 tok/s | 56.3 | 16.6GB |
| 200K 检索 | 1759 tok/s | 42.7 | 16.6GB |
| 200K 生成 | 1739 tok/s | 55.7 | 16.6GB |

### 512K 档（q4_0 KV，16K 驻显存，14GB 专家，MTP）

| 配置 | 上下文 | prefill | decode | TTFT | 备注 |
|---|---|---:|---:|---:|---|
| 无跳尾 | 300K | 1415 tok/s | 39.8 | 213s | 针答对 |
| 无跳尾 | 300K 生成 | 1413 tok/s | 40.8 | 213s | 62 tok |
| `TAIL_SKIP=7` | 100K | 1822 tok/s | 59.8 | 55s | 针答对 |
| `TAIL_SKIP=7` | 100K 生成 | 1828 tok/s | 62.6 | 55s | 77 tok |
| `TAIL_SKIP=7` | 301K | 1636 tok/s | 54.1 | 184s | 针答对 |
| **`TAIL_SKIP=7`** | **482K** | **1477 tok/s** | **53.7** | **326s** | **针答对** |

### IQ3_XXS 负结果

| 配置 | 上下文 | prefill | decode | 峰值内存 |
|---|---|---:|---:|---:|
| IQ3_XXS + q4_0 + 14GB | 100K | **924 tok/s** | 50.3 | 8.9GB* |

\* 峰值内存字段只统计了 server 进程，未包含 engine 子进程；实际驻留 10.94GiB。

### 补充实测：冷启动 vs 稳态，以及 RAM 才是第一杠杆（2026-12-08 傍晚）

同一份 512k-iq4-fast 配置、同一个引擎，两种状态下 decode 差 **1.8 倍**：

| 状态 | resident RAM | decode 显存命中率 | decode | prefill |
|---|---|---:|---:|---:|
| 冷启动首个请求（299,321 tok） | 11.57 GiB | 9.9% | **30.5 tok/s** | 1566.8 |
| 同上 + expert-cache-per-layer | 13.34 GiB | 9.8% | 35.5 tok/s | 1617.3 |
| **热缓存稳态**（同引擎先跑过 100K/301K，再跑 482,145 tok） | 14.00 GiB | 55.9% | **53.7 tok/s** | 1476.8 |
| 预算被钳到 5.88 GiB（起跑时只有 ~16 GB 空闲） | 5.88 GiB | 10.6% | **8.8 tok/s** | 1628.3 |

结论（三条都很硬）：

1. **53.7 tok/s 是热缓存稳态数字**，不是冷启动数字。冷引擎的第一个 300K 请求只有 ~30 tok/s；命中率从 9.9% 涨到 55.9% 是引擎的专家缓存 / 自适应层学出来的，不是配置差异。引用本页数字时务必说明是第几个请求。
2. **RAM 里的专家副本是第一杠杆**：预算被钳到 5.88 GiB 时 decode 直接掉到 8.8 tok/s，而 prefill 仍是 1628 —— 只有 decode 崩，因为 decode 的每个 token 都要约 3,800 次专家路由。启动前空闲内存 >= 20 GB 不是建议，是硬要求（见 REBUILD.md 第 0 节）。
3. expert-cache-per-layer 在本机没有证明收益：5.88 GiB 预算下它让 prefill 直接失败（报 the token id upload failed，空闲显存只剩 379 MiB）；13.34 GiB 下能跑，但那一臂的 resident RAM 同时多了 1.77 GiB，变量不干净，不能归因。

=> 优化 500K 的正确优先级是「让专家进 RAM + 让缓存热起来」，而不是调 VRAM 侧的槽位策略。后续方向见 research/2026-12-08-strata-500k-survey.md：expert-profile-save（把学到的热点持久化，冷启动也热）、spec 4、prefill-head-alias、prefill auto:32768。
## 关键参数与坑

- `--ple-io direct`：0.1.76 的 direct 探针 113k rows/s，实测可用并释放 page cache，
  比 `mmap` 多出约 0.4GiB 给专家常驻。0.1.74 上 wiseaser 必须用 `mmap`。
- `--prefill auto`：200K 时 1759 tok/s，而 `--prefill 1024` 只有 565 tok/s。
- `--vram-reserve-mib 384`：低于 1024MiB 空闲会触发 WDDM 分页；保持 ≥384。
- `--resident-budget-gib 14`：本机常被钳制到 10.7–12.8GiB；启动前空闲物理内存
  低于 ~18GB 时会钳到 10.9GiB，并且可能 `pinned-memory-exhausted` 启动失败。
  启动 512K 档前关掉浏览器/多余客户端，或至少留 20GB 空闲。
- `--kv-resident 16384`：512K q4_0 下与 20480 差不多；16384 省约 1.4GB 主机内存。
- `STRATA_ROUTE_TAIL_SKIP=7`：decode +19…36%，代价是路由 KL 约 0.013；本机 100K/301K/
  482K 针全部答对。定位为“快速档”，不是默认质量档。
- `STRATA_MTP_ROOM_MIN=32768`：长 prompt 时把 MTP 的 432MiB 专家借给 prompt ring，
  300K prefill 从 1415 提到 1636。
- `--mtp-q4 all`：只压 head，仍保留完整 dense 头，实际不省多少；正确做法是离线
  压缩 runtime（脚本见下）。
- `--kv-grow`：本机拒绝（要求“所有专家在 RAM”），8GB/32GB 不可用。
- `--ram-reserve-mib`：GGUF 路线不支持，0.1.75 直接 `unknown argument`。
- `--batch/--parallel`：Control 对 GGUF 路径会剥掉；8GB 也不该开。
- `--prefill-head-alias`：需要 `--short-read 0`；本机 100K prefill 反而略慢，
  短问答还要重载 head，不推荐。

## 附带工具

- `scripts/mtp_experts_iq4nl.py`：MTP 路由专家 Q8_0 → IQ4_NL（816→432MB）。
- `scripts/mtp_dense_q4_0.py`：MTP 的 `token_embd`/`output` Q8_0 → Q4_0（各 540→286MB）。
- `scripts/parallel_fetch.py`：大文件多连接续传（ModelScope 单连接会限速）。
- `scripts/start-profile.ps1 -Profile 32k|256k|512k-iq4`：启动并等待就绪。
- `scripts/prepare-iq3.ps1`：IQ3_XXS 的准备与 512K 配置生成（负结果，保留复现）。
- `scripts/bench.ps1`：基准脚本；`BENCH_NONCE` 避免会话缓存污染冷启动。

## 复现步骤

> **从零重装（C 盘全毁）请走仓库根的 REBUILD.md** —— 引擎来源、权重 SHA256、MTP 压缩链、验收标准都在那里；
> 本节是「已经有权重与引擎」时的日常流程。

1. 模型放到 E:（PCIe 4.0 NVMe）：
   `E:\AI\123\Qwen4-35B-A3B\UD-IQ4_XS`、`StrataData`、`mtp\rt-iq4nl-q4emb`。
2. 准备 MTP：
   - 下载 `MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf`（2,006,805,984 B，
     ModelScope SHA256 `397b01d2…`）。
   - `python tools\mtp_qwen4_rt.py --gguf … --out …\mtp\rt`
   - `python scripts\mtp_experts_iq4nl.py --rt-in …\rt --rt-out …\rt-iq4nl`
   - `python scripts\mtp_dense_q4_0.py --rt-in …\rt-iq4nl --rt-out …\rt-iq4nl-q4emb`
   - `draft_vocab.bin` 用 `tools\draft_vocab.py --gguf <shard1> --base data\draft_vocab.bin --add cjk`
3. 启动：
   `powershell -File scripts\start-profile.ps1 -Profile 512k-iq4 -Restart`
4. 基准（冷启动必须带 nonce）：
   ```powershell
   $env:BENCH_NONCE=[guid]::NewGuid().ToString('N')
   powershell -File scripts\bench.ps1 -Label test -PromptChars 768000 -MaxTokens 64 -Needle
   ```

## 为什么 wiseaser 能到 80 tok/s？PCIe 4.0 x8 的影响

先把口径对齐：他们的 **70–87 tok/s 是 15K/32K 短中上下文**；100K 的 80.5 是 128K 档、
KV 全在显存/pinned，且是较理想的填充文本。我们的 32K 是 **65–71**，与他们的
68.9–72.9 基本持平；差距主要在 100K 以上。

| 配置（100K 上下文） | prefill | decode | 说明 |
|---|---:|---:|---|
| 128K 档，默认 `pcie-frac`（auto≈0.20） | 1743 | 56.2 | 0.1.76 |
| 128K 档，`--pcie-frac 0` | 1875 | **63.3–65.6** | miss 全交 CPU 计算，不走 PCIe 上传 |
| 128K 档，`--pcie-frac 0` 检索 | 1857 | **74.4** | 针正确 |
| 256K 档，`--pcie-frac 0`（200K） | 1806 | 26.8 | CPU 在 200K miss 量下扛不住 |
| 512K 档，默认 `pcie-frac` | 1828 | **62.6** | 482K 档的 100K 参考 |
| 512K 档，`--pcie-frac 0` | 1754 | 36.4 | CPU 在 500K miss 量下扛不住 |
| 512K 档，`--pcie-frac 0.1` | 1759 | 38.0 | 同上 |
| 512K 档，`--pcie-frac 0.3` | 1706 | 37.7 | 显式指定反而丢失 auto 的平衡 |

结论：

- **x8 是重要因素**：本机 PCIe 探针 **13.4 GB/s**，3060 8GB 是 x16（约 26 GB/s）。
  长上下文每个 token 要取更多专家，上传带宽减半会直接压低 decode。
- **但不是全部**：32K 我们不吃亏；100K 把 miss 改成 CPU 计算（`--pcie-frac 0`）后
  从 56 提到 63–66，已经接近他们的 70 稳态。`pcie-frac 0` 只在 128K 档
  （cache 1207）有效；256K/512K 时 CPU 扛不住，分别掉到 26.8 / 36–38，
  只能用默认 PCIe/CPU 分摊，所以 200K/500K 仍有 1.2–1.4x 差距。
- **引擎版本不是主因**：0.1.75.1 在 100K 生成 56.2，与 0.1.76 相同。
- **他们的 80.5 是较理想测量**：自然文本稳态 70，结构化填充峰值 87；我们的
  32K 稳态 65–71 与之一致。

## 结论与限制

- 这是 **32GB 内存 + 8GB 显存 + PCIe x8** 的现实上限：500K 能跑，但冷启动 5–6 分钟，
  decode 50–54 tok/s；不要期待 1M 或 70+ tok/s。
- 想要 500K 更快，优先换 **16GB 显存的 4060 Ti / 5060 Ti**（公开报告 512K 42 tok/s+
  且专家缓存更大），或者用 **RustingStrata/llama.cpp** 做对照（同卡 64–128K 约 43–55，
  500K 预计更低）。
- 想要更稳，日常用 256K 档；500K 只用于单文档批处理，并要求启动前有 ≥20GB 空闲内存。