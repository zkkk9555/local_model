# v2 · Qwen4-35B-A3B on RTX 4060 Ti 8 GB（2026-12）

> 第二版。距离 v1（Bonsai-2-27B / NInfer）约两个月：千问换代到 Qwen4-35B-A3B，
> 这台机器仍是同一张 8 GB 4060 Ti、同一颗 7800X3D、32 GB DDR5-6000，系统重装为 Win11 26300。

## 一句话

**能跑，而且比 v1 更适合长期记录**：模型、引擎、下载地址全部公开可复现，不再依赖专有引擎和网盘。
代价是 35B 的权重放不进 8 GB 显存，必须 **CPU MoE + PLE/Engram 走 NVMe + 16K 起步**。

## 实测速查

| 配置 | decode | prefill | TTFT | 显存 |
|---|---:|---:|---:|---:|
| llama.cpp 16K + 3GB（短问答） | **50.3 tok/s** | — | 0.2s | 7.01 GB |
| llama.cpp 16K + 3GB（5K 长生成） | 36.1 tok/s | 350 tok/s | 14.2s | 6.94 GB |
| llama.cpp 32K + 2GB（24K 长生成） | 30.2 tok/s | 504 tok/s | 48.3s | 7.13 GB |
| Strata Vulkan 16K + MTP2（短问答） | **58.4 tok/s** | — | 0.2s | 7.07 GB |
| Strata Vulkan 16K + MTP2（5K 长生成） | **57.2 tok/s** | 708 tok/s | 7.0s | 7.07 GB |
| Strata Vulkan 32K + MTP2（24K 长生成） | **54.1 tok/s** | 656 tok/s | 37.1s | 7.06 GB |
| Strata Vulkan 64K + MTP2（55K 检索） | 38.9 tok/s | 530 tok/s | 103.6s | 7.05 GB |

- **Strata CUDA 后端在本机加载时冻死整机**，v2 只用 Vulkan；详见 `reports/incident-20261208-strata-cuda-freeze.md`。
- 完整表格、测试方法、原始报告见 [02-benchmarks.md](02-benchmarks.md)；结论与踩坑见 [03-findings.md](03-findings.md)。

## 这一版做了什么

1. 读完了 `research/` 里 20 路选型调研，并按本机实测修正了与机器不符的部分。
2. 从 ModelScope 下载 `UD-Q3_K_XL` 两分片（30.88 GB），逐片核对字节数与 SHA256。
3. 部署 llama.cpp b13045 CUDA 12.4（官方预编译 + cudart），在本机确认可加载 Qwen4。
4. 以 16K / 32K、无投机为基线，测 prefill、decode、TTFT、峰值显存与内存。
5. 单独 A/B：MTP depth 1、Q8 KV、RustingStrata v1.7.0。
6. 把老仓库整体归档到 `versions/v1-.../`，v2 独立目录 + 硬件档案 + 原始报告。

## 文件

| 文件 | 内容 |
|---|---|
| [01-deploy.md](01-deploy.md) | 下载、哈希、引擎、启动档位、排错 |
| [02-benchmarks.md](02-benchmarks.md) | 本机实测表（prefill / decode / TTFT / 显存 / 内存） |
| [03-findings.md](03-findings.md) | 结论、A/B、哪些调研结论在本机不成立 |
| [NOTICE.md](NOTICE.md) | 第三方归属与许可（模型 / llama.cpp / Strata） |
| `scripts/` | 下载、启动、基准、监控、稳定性测试、停止 |
| `reports/` | 原始 JSON / CSV / 引擎日志 / 事故记录 |
| `research/` | Qwen4-35B-A3B 本机部署选型调研（20 路，2026-12-08） |

## 快速开始

```powershell
cd C:\Project\local_model
.\versions\v2-qwen4-35b-a3b-2026-12\scripts\download-models.ps1
.\versions\v2-qwen4-35b-a3b-2026-12\scripts\start-llamacpp.ps1 -Profile q3-16k
curl.exe -s http://127.0.0.1:8080/v1/models
```

## 与 v1 的关系

- v1 是 **稠密 27B 三元模型 + 专用 NInfer 引擎**，靠 KVMem 把 40K 上下文压进 8 GB；速度快，但复现依赖作者网盘与自备 DLL。
- v2 是 **35B/3B MoE + 通用 llama.cpp**，权重与引擎都能从公开 Release/模型库重下；上下文退到 16K/32K，换可复现性与模型能力。
- 两个版本都保留在同一仓库，硬件档案与实测报告各自独立。跨版本对比见 [VERSIONS.md](../../VERSIONS.md)。

## 边界

- 本目录的实测数字只对 `hardware/2026-12-08-rtx4060ti-8g.md` 这台机器、这套驱动和这两个文件哈希成立。
- 换卡、换驱动、换量化、换上下文，数字都会变；未测的组合不要引用本目录的单个数字。
- 调研报告里的 43.8 / 53.7 / 62.7 tok/s 等是公开近似机数据，不是本机承诺；本机读数见 [02-benchmarks.md](02-benchmarks.md)。
