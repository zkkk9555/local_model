# v2 部署手册：Qwen4-35B-A3B on RTX 4060 Ti 8GB

> 版本：v2 · 2026-12-08
> 本机：Ryzen 7 7800X3D / 32 GB DDR5-6000 / RTX 4060 Ti 8 GB / Windows 11 26300 / 驱动 560.94
> 所有路径以 `C:\Project\local_model` 为根。

## 0. 一句话

**能跑，主线是 Windows 原生 llama.cpp b13045 CUDA 12.4 + `UD-Q3_K_XL` + 16K/32K 单并发 + CPU MoE + PLE/Engram 走 NVMe**；先跑稳，再逐项 A/B MTP、Q8 KV、Strata。

## 1. 选型结论（来自调研 + 本机实测修正）

| 项 | 选择 | 理由 |
|---|---|---|
| 模型 | `unsloth/Qwen4-35B-A3B-GGUF` 的 `UD-Q3_K_XL` 两分片 | 主体约 19.36 GB，32 GB Windows 仍有操作余量；第二片 11.52 GB 是共享 Engram，可 mmap 懒加载 |
| 下载源 | **ModelScope 整套** | 本机实测 14–28 MB/s；HF 走代理仅约 5 MB/s。两端第一分片 SHA256 不同，禁止混拼 |
| 引擎 | llama.cpp `b13045` Windows CUDA 12.4 | 预编译、参数齐全、Qwen4 主线支持；本机 `--version` 验证通过 |
| 上下文 | 首跑 16K，日常 32K，64K 仅边界测试 | 8 GB 显存 + 32 GB 内存的现实上限；128K/1M 不作为稳定能力 |
| MoE | `--cpu-moe`（首跑）/ `--n-cpu-moe 40`（MTP 版） | routed experts 放 CPU；MTP 版给第 41 层留 GPU |
| Engram/PLE | `-ot per_layer_token_embd=CPU` + `--load-mode mmap --lazy-mode on` | 第二片按行懒读，避免整块进显存 |
| KV | `-fa off` + F16 KV（首跑）；Q8 KV 必须 `-fa on` | 源码强约束：量化 V cache 必须 Flash Attention |
| 缓存 | `--cache-ram 0`、`--fit off` | 防止 host prompt cache 驱逐 mmap experts；防止自动 fit 覆盖 PLE 指定 |
| 投机 | 首跑 `--spec-type none`；稳定后单独测 `draft-mtp` depth 1 | 8 GB + CPU experts 下 MTP 可快可慢，必须同机 A/B |
| 第二引擎 | RustingStrata v1.7.0（A/B） | 专为“模型大于显存”设计，支持 Qwen4 GGUF + MTP；本机需 NVRTC，已备 12.6 DLL |
| 退路 | 同版本 Vulkan | 若复现 `cublasLt64_12.dll / 0xC000001D` |

## 2. 下载（可直接重放）

### 2.1 模型

```powershell
cd C:\Project\local_model
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\download-models.ps1
```

脚本做三件事：断点续传下载、核对字节数、核对 SHA256。目标目录：

```text
C:\Project\local_model\models\Qwen4-35B-A3B\UD-Q3_K_XL\
  Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf   19,360,743,520 B   3ecae346...0967
  Qwen4-35B-A3B-UD-Q3_K_XL-00002-of-00002.gguf   11,520,258,240 B   419b9385...c4b4
```

> 这两个 SHA256 是 **ModelScope 的实测值**。HuggingFace 第一分片的 SHA256 是 `8f74f0d5...1810`，同名同大小但字节不同。**同一套必须来自同一端**，否则第二片能对上、第一片对不上。

### 2.2 引擎

| 文件 | 大小 | 来源 |
|---|---:|---|
| `llama-b13045-bin-win-cuda-12.4-x64.zip` | 358.9 MB | `https://github.com/ggml-org/llama.cpp/releases/download/b13045/llama-b13045-bin-win-cuda-12.4-x64.zip` |
| `cudart-llama-bin-win-cuda-12.4-x64.zip` | 385 MB | 同一 Release 的 `cudart-llama-bin-win-cuda-12.4-x64.zip` |

解压后把 `cudart` 里的 `cublas64_12.dll`、`cublasLt64_12.dll`、`cudart64_12.dll` 复制到 `llama-server.exe` 同目录：

```text
C:\Project\local_model\engines\llama.cpp\b13045\llama-b13045-bin-win-cuda-12.4-x64\
  llama-server.exe
  ggml-cuda.dll
  cublas64_12.dll
  cublasLt64_12.dll
  cudart64_12.dll
  ...
```

验证：

```powershell
.\llama-server.exe --version
# version: 1.1.1-dev (build 13045, commit 330e9e899)
```

### 2.3 （可选）RustingStrata

| 文件 | 字节 | SHA256 |
|---|---:|---|
| `rustingstrata-windows-x86_64.exe` | 29,438,976 | `e01017513e1aaf0d28ba7989f477eb9327be36093b1f09374977c0a6d5a41da0` |
| `nvrtc64_120_0.dll` | 45,865,984 | `01700cdf0f7f566439260201a8b7ee57f914b56f639770f83feb0d1f2a078567` |
| `nvrtc-builtins64_126.dll` | 5,345,792 | `49b2d9298a97425f32bd74767ed784d702c2831a132459e254b49144ecf23c02` |

```text
C:\Project\local_model\engines\strata\
  rustingstrata-windows-x86_64.exe      28.07 MB   v1.7.0
  nvrtc64_120_0.dll                     43.7 MB    PyPI nvidia-cuda-nvrtc-cu12 12.6.85
  nvrtc-builtins64_126.dll              5.1 MB     同上
```

> **本机只使用 Vulkan 后端。** CUDA 后端要求 NVRTC，驱动 560.94 不自带；补了 12.6 DLL 后，
> 2026-12-08 在 CUDA 内核编译阶段整机冻死（Kernel-Power 41）。详见 `reports/incident-20261208-strata-cuda-freeze.md`。
> Vulkan 不需要 NVRTC，直接可用；`--device 0` 选 4060 Ti。

## 3. 启动（llama.cpp）

```powershell
cd C:\Project\local_model
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\start-llamacpp.ps1 -Profile q3-16k
```

档位：

| Profile | ctx | MoE / 缓存 | KV | 投机 | 用途 | 实测 |
|---|---:|---|---|---|---|---|
| `q3-16k` | 16384 | `--cpu-moe`，无缓存 | F16, `-fa off` | 无 | 最小安全首跑 | 32–34 tok/s |
| **`q3-16k-cache3g`** | 16384 | `--cpu-moe --moe-cache-mib 3072` | F16, `-fa off` | 无 | **llama.cpp 日常主力** | **50.3 tok/s** |
| `q3-16k-cache2g` | 16384 | `--cpu-moe --moe-cache-mib 2048` | F16, `-fa off` | 无 | 保守日常 | 42–45 tok/s |
| **`q3-32k-cache2g`** | 32768 | `--cpu-moe --moe-cache-mib 2048` | F16, `-fa off` | 无 | **llama.cpp 长文** | 短 43.7 / 长生成 30.2 |
| `q3-32k-cache3g` | 32768 | `--cpu-moe --moe-cache-mib 3072` | F16, `-fa off` | 无 | 32K 显存边界 | 未测，预计 ~7.9 GB |
| `q3-16k-mtp1-cache3g` | 16384 | `--n-cpu-moe 40 --moe-cache-mib 3072` | F16, `-fa off` | MTP depth 1 | 短问答加速 | 54.2 tok/s / 7.93 GB |
| `q3-32k-mtp1` | 32768 | `--n-cpu-moe 40` | F16, `-fa off` | MTP depth 1 | 长文投机 A/B | 未测 |
| `q3-32k-q8kv` | 32768 | `--cpu-moe` | Q8, `-fa on` | 无 | 显存紧张对照 | 未测 |
| `q3-64k` | 65536 | `--cpu-moe` | F16, `-fa off` | 无 | 边界测试 | 未测，预计 OOM |
| `q3-16k-cpu` | 16384 | `--cpu-moe`，去掉 PLE=CPU | F16, `-fa off` | 无 | 对照 | 未测 |

就绪判据：日志出现 `listening on http://127.0.0.1:8080`，且

```powershell
curl.exe -s http://127.0.0.1:8080/v1/models
```

返回 200 和 `qwen4-35b-a3b`。

### 3.1 第二引擎：RustingStrata（只开 Vulkan）

```powershell
# 先停 llama-server（一张卡只能一个引擎）
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\stop-all.ps1

# 推荐：16K / 32K / 64K，Vulkan，MTP2
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\start-strata.ps1 -Profile strata-16k-vulkan-mtp2
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\start-strata.ps1 -Profile strata-32k-vulkan-mtp2
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\start-strata.ps1 -Profile strata-64k-vulkan-mtp2
```

- **禁止用 CUDA 后端**：2026-12-08 本机在 `compiling CUDA kernels for sm_89 with NVRTC 12.6` 阶段整机冻死。
- Vulkan 的 `--device 0` 是 RTX 4060 Ti；`--device 1` 是 AMD 核显（会慢到个位数）。
- 启动后看日志：`vulkan device 0: NVIDIA GeForce RTX 4060 Ti`，以及 `GPU memory: ... experts on the GPU`。
- 推荐配置实测见 [02-benchmarks.md](02-benchmarks.md)。

## 4. 验收顺序

1. 两片字节数 + SHA256 通过。
2. 16K 短中文 prompt 完成，显存峰值 < 7.6 GiB，系统不卡死。
3. 16K 长中文 prompt（约 10–15K token）完成，答案正确。
4. 同一进程连续 20 个不同 prompt，不出现“从秒级恶化到分钟级”。
5. 32K 通过，记录峰值显存/内存。
6. 单独测 MTP depth 1，与无投机同 prompt 对比。
7. 再测 Q8 KV；每次只改一个变量。
8. 最后才试 Strata / IQ4_XS / 64K。

## 5. 已知坑（本机相关）

1. **`-fa off` 与量化 V cache 冲突**：`-ctv q8_0` 必须配 `-fa on/auto`，否则启动即失败。
2. **`--cpu-moe` 与 `--n-cpu-moe 40` 不能同写**。
3. **只传第一分片**，第二分片按文件名自动发现；改名/移走才需要显式 `--shard`。
4. **`--cache-ram 0` 必须显式给**：默认 8 GiB host prompt cache 会把 mmap experts 挤出去，表现为请求越来越慢。
5. **`--fit off` 必须显式给**：自动 fit 可能把 `per_layer_token_embd=CPU` 覆盖掉，Engram 会挤进显存。
6. **路径必须纯 ASCII**：本机路径 `C:\Project\local_model` 已满足。
7. **桌面程序占显存**：QQ / GameViewer / OBS 会占 100–300 MiB，长任务前关掉。
8. **不要同时开视觉、长上下文、MTP、DFlash2**：一次只改一个变量，否则失败无法归因。

## 6. 排错

| 现象 | 先查 |
|---|---|
| 启动即 `quantized V cache requires flash_attn` | 是否 `-fa off` 配了 Q8 V |
| 启动报 `failed to load model` / 只加载一半 | 是否只传了第一片、两片是否在同一目录、文件名是否完整 |
| 加载后显存爆 | 是否漏了 `-ot per_layer_token_embd=CPU` / `--cpu-moe` / `--fit off` |
| 请求先快后极慢 | 是否漏了 `--cache-ram 0`；后台是否在抢内存 |
| `cublasLt64_12.dll` / `0xC000001D` | 换 b13045 Vulkan 包，参数不变 |
| 32K OOM | 先退 16K；再试 `q3-32k-q8kv`；最后才降量化 |
| 中文长 prompt 崩溃 | 记录日志与事件查看器；按调研先确认 FA off、MTP off、单并发，再切 Vulkan |

## 7. 本机实测

实测读数、日志与 A/B 结论见：

- [02-benchmarks.md](02-benchmarks.md)
- [03-findings.md](03-findings.md)
- `reports/`（原始 JSON / CSV / 日志）
