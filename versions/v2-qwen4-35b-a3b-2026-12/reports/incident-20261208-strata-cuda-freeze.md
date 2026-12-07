# 事故记录：Strata CUDA 内核编译导致整机冻死（2026-12-08 01:40）

## 结论

**RustingStrata v1.7.0 的 CUDA 后端在本机（RTX 4060 Ti 8 GB / 驱动 560.94 / NVRTC 12.6.85）
首次加载 Qwen4-35B-A3B 时，卡在“编译 CUDA 内核”阶段，整机硬冻死，只能断电/重启。**

- 不是模型文件损坏：重启后两分片字节数仍为 19,360,743,520 / 11,520,258,240。
- 不是显存 OOM：崩溃前 `nvidia-smi` 仅约 205 MiB，模型还没开始占显存。
- 不是普通进程崩溃：系统事件只有 **Kernel-Power 41**（系统未正常关机），没有 BugCheck 1001、没有 minidump、没有 WER CrashDump。
- 与 v1.7.0 Release Note 自述一致：Windows + CUDA 12.x 的 NVRTC 查找“built for Windows but not yet run on a Windows machine; reports are welcome in #35”。

## 时间线

| 时间 | 事件 |
|---|---|
| 01:40:09 | 启动 `rustingstrata ... serve --gpu --model ...00001-of-00002.gguf --ctx 16384 --kv q8 ...` |
| 01:40:09 | 日志：`listening on http://127.0.0.1:8081/` |
| 01:40:09 | 日志：`loading ...Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf` |
| 01:40:10 | 日志：`cuda device 0: NVIDIA GeForce RTX 4060 Ti, sm_89` |
| 01:40:10 | 日志：`compiling CUDA kernels for sm_89 with NVRTC 12.6 (first run only, ~15 s)` |
| 01:40:10–01:45:10 | 无任何新日志；桌面冻结；用户强制重启 |
| 01:45:12 | 系统事件：Kernel-Power 41 |

## 复现配置

```powershell
C:\Project\local_model\engines\strata\rustingstrata-windows-x86_64.exe serve `
  --gpu `
  --model C:\Project\local_model\models\Qwen4-35B-A3B\UD-Q3_K_XL\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf `
  --alias qwen4-35b-a3b-strata `
  --addr 127.0.0.1:8081 `
  --parallel 1 --kv q8 --vram-margin 384 --chunk 1024 --cache-ram 1024 `
  --ctx 16384
```

运行环境：

| 项 | 值 |
|---|---|
| 引擎 | RustingStrata 1.7.0 `rustingstrata-windows-x86_64.exe` |
| NVRTC | PyPI `nvidia-cuda-nvrtc-cu12 12.6.85` 的 `nvrtc64_120_0.dll` + `nvrtc-builtins64_126.dll` |
| 驱动 | NVIDIA 560.94（CUDA 12.6） |
| 显卡 | RTX 4060 Ti 8 GB，sm_89 |
| 系统 | Windows 11 26300 |

## 证据文件

- `reports/strata-cuda-freeze-20261208.err.log`（原始运行路径 `logs/strata-strata-16k-20261208-014009.err.log`）
  ```
  [01:40:09] listening on http://127.0.0.1:8081/
  [01:40:09] loading ...00001-of-00002.gguf
  [01:40:10] cuda device 0: NVIDIA GeForce RTX 4060 Ti, sm_89
  [01:40:10] compiling CUDA kernels for sm_89 with NVRTC 12.6 (first run only, ~15 s)
  ```
- 系统事件：`Kernel-Power 41`，2026-12-08 01:45:12。
- 无 minidump / 无 BugCheck / 无 CrashDump：属于硬冻死，不是蓝屏。

## 后续处理

1. **v2 默认不启用 Strata CUDA**。8 GB 机器的稳定主线仍是 llama.cpp。
2. 只尝试 **Strata Vulkan 后端**（绕开 NVRTC/CUDA 编译）；若 Vulkan 也在加载阶段冻死，则 v2 直接放弃 Strata。
3. 若以后驱动升级到 570+ 或 Strata 发布 Windows CUDA 修复，再按 `docs/SUPPORTED_GPUS.md` / issue #35 复测；复测前先保存工作、不要在无人值守时跑。
4. 这次事故不改变 Qwen4 模型本身的可用性；llama.cpp 路径在重启后单独复测。
