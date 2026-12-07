# local_model · 本地模型部署岁月史书

> GitHub: <https://github.com/zkkk9555/local_model>
>
> 一台 **RTX 4060 Ti 8 GB** 的 Windows 机器，从 2026 年开始，每次模型换代就在这里加一个版本：
> 当时电脑是什么样、跑了什么模型、用什么引擎、能开多大上下文、实际多快、踩了哪些坑。
>
> 不是“最新版教程”，而是**带日期的存档**。旧版本保留原样，新版本另起目录；每个数字都能追到某次实测。

## 现在（v2）

| 项 | 内容 |
|---|---|
| 版本 | **v2 · 2026-12** |
| 模型 | **Qwen4-35B-A3B**（35B 总参 / 3B 激活 MoE），`unsloth` `UD-Q3_K_XL` |
| 引擎 | **llama.cpp b13045** Windows CUDA 12.4；RustingStrata v1.7.0 作为 A/B |
| 上下文 | 16K 首跑 → 32K 日常候选 → 64K 边界 |
| 权重 | 19.36 GB 主体 + 11.52 GB Engram（mmap 懒加载） |
| 硬件 | Ryzen 7 7800X3D / 32 GB DDR5-6000 / RTX 4060 Ti 8 GB / Win11 26300 / 驱动 560.94 |
| 实测 | llama.cpp：16K **50.3 tok/s**、32K 长文 **30.2 tok/s**；Strata Vulkan：16K **58.4**、32K 长文 **54.1 tok/s**、55K token 检索正确 |
| 结论 | 8 GB 卡可以跑，但必须 CPU MoE + PLE/Engram 外置；日常用 llama.cpp，长文用 Strata Vulkan；Strata CUDA 会冻死整机，禁用 |

**从零重放 v2**：

```powershell
cd C:\Project\local_model

# 1) 下模型（ModelScope，约 30.9 GB，两片，带 SHA256 校验）
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\download-models.ps1

# 2) 下 llama.cpp b13045 CUDA 12.4（见 v2 部署手册 §2.2）

# 3) 起 16K 首跑
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\start-llamacpp.ps1 -Profile q3-16k

# 4) 测
powershell -ExecutionPolicy Bypass -File .\versions\v2-qwen4-35b-a3b-2026-12\scripts\bench.ps1 -Label short-zh -MaxTokens 256
```

## 版本时间线

| 版本 | 时间 | 模型 / 引擎 | 真实上下文 | 一句话 |
|---|---|---|---|---|
| **v1** | 2026-10 | Bonsai-2-27B ternary PTQ1 + NInfer KVMem | 40,000 | 8 GB 上把三元 27B 的上下文和速度啃到极限；107.6 tok/s（计数） |
| **v2** | 2026-12 | Qwen4-35B-A3B `UD-Q3_K_XL` + llama.cpp b13045 / Strata v1.7.0 Vulkan | 16K / 32K / 64K（Strata） | 换到 35B/3B MoE，走公开 GGUF + 官方引擎；短问答 50–58 tok/s，32K 长文 54 tok/s，55K token 检索正确 |

完整对照、每版硬件与目录约定：[VERSIONS.md](VERSIONS.md)。

## 仓库结构

```text
local_model/
├── README.md                 ← 本文件：总索引
├── VERSIONS.md               ← 版本时间线 + 跨版本对比
├── hardware/                 ← 每台机器/每个时期的硬件档案（只增不改）
│   ├── README.md
│   └── 2026-12-08-rtx4060ti-8g.md
├── versions/
│   ├── v1-bonsai-27b-ninfer-2026-10/   ← v1 原始仓库内容（文档/脚本/报告/DLL）
│   └── v2-qwen4-35b-a3b-2026-12/
│       ├── README.md          ← v2 总览
│       ├── 01-deploy.md       ← 下载、引擎、启动参数、排错
│       ├── 02-benchmarks.md   ← 本机实测
│       ├── 03-findings.md     ← 结论、A/B、边界
│       ├── scripts/           ← 下载/启动/基准/监控
│       ├── reports/           ← 原始 JSON / CSV / 日志
│       └── research/          ← Qwen4 选型调研全文（20 路检索）
├── models/                   ← 权重（.gitignore，不入库）
├── engines/                  ← llama.cpp / Strata（.gitignore，不入库）
└── logs/                     ← 运行日志（.gitignore）
```

## 这台机器的边界

- **8 GB 显存不是“全部装下”**：35B 的权重必须在 CPU / NVMe 和 GPU 之间分层。
- **32 GB 内存是第二道墙**：Q3 主体 19.36 GB，加上 Windows、KV、页缓存，余量不大。
- **16K 是安全起点，32K 是候选，64K 是边界**；128K/1M 不作为本机稳定能力。
- **MTP 不是稳赚**：8 GB + CPU experts 下必须同机 A/B，不能把大显存的倍数搬过来。
- **所有未实测的格子都标“未验证”**，不把公开近似机数据当成本机承诺。

## 数据口径

- “已验证”指本机实际运行并留下日志/JSON，不是“理论上支持”。
- 速度单位 tok/s；prefill 与 decode 分开记；TTFT 为近似值（prefill 时间 + 首 token）。
- 峰值显存由 `nvidia-smi` 在请求期间采样，峰值内存为 `llama-server` 工作集。
- 每个版本的硬件档案、引擎版本、模型哈希都写在对应目录里。

## 许可

- 本仓库自己的文档、脚本、报告：MIT（[LICENSE](LICENSE)）。
- 模型权重：Apache-2.0（Qwen4 官方 / Unsloth GGUF）；仓库不分发权重。
- llama.cpp：MIT；RustingStrata：RustingStrata License 1.0（非 OSI，见 [v1 NOTICE](versions/v1-bonsai-27b-ninfer-2026-10/NOTICE.md) 的同类说明）。
- v1 的第三方归属与许可见 [versions/v1-bonsai-27b-ninfer-2026-10/NOTICE.md](versions/v1-bonsai-27b-ninfer-2026-10/NOTICE.md)。
