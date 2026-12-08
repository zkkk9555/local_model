# local_model · 本地模型部署岁月史书

> GitHub: <https://github.com/zkkk9555/local_model>
>
> 一台 **RTX 4060 Ti 8 GB** 的 Windows 机器，从 2026 年开始，每次模型换代就在这里加一个版本：
> 当时电脑是什么样、跑了什么模型、用什么引擎、能开多大上下文、实际多快、踩了哪些坑。
>
> 不是"最新版教程"，而是**带日期的存档**。旧版本保留原样，新版本另起目录；每个数字都能追到某次实测。

## 现在（v2.1.1）

| 项 | 内容 |
|---|---|
| 版本 | **v2.1.1 · 2026-12-08** |
| 模型 | **Qwen4-35B-A3B**（35B 总参 / 3B 激活 MoE），Unsloth `UD-IQ4_XS` + Strata native pack |
| 引擎 | **Strata 0.1.76 CUDA13**（shape `q4_lite`）+ Control 0.1.75.2；A/B 见 llama.cpp b13045 |
| MTP | 官方 Q8_0 runner **离线压缩**成 `rt-iq4nl-q4emb`（1961 → 1073 MiB） |
| 上下文 | **32K 日常 / 256K 长文 / 512K 上限（实测 482,145 token 可用）** |
| 权重 | 20.5 GB 主体（`E:` NVMe）+ 10.7 GB PLE 表（`--ple-io direct` 直读）+ 14 GB 专家常驻 |
| 硬件 | Ryzen 7 7800X3D / 32 GB DDR5-6000 / RTX 4060 Ti 8 GB（PCIe 4.0 **x8**）/ Win11 26300 / 驱动 **591.86** |
| 实测 | 32K **65–71 tok/s**；100K 生成 59.8–62.6；300K 54.1；**482K 53.7（prefill 1477、TTFT 326 s）** |
| 结论 | 8 GB 上 500K 真的可用，但要 `q4_0` KV + 流式 KV 驻显存 + 压缩 MTP + 尾段跳层；1M 不可能 |

**从零重建（C 盘全毁也照做）**：见 **[REBUILD.md](REBUILD.md)** ——
引擎 / 权重 / MTP / pack / 配置 / 验收，含全部公开来源与 SHA256。

- 一键取权重：`versions/v2.1-qwen4-500k-2026-12/scripts/download-models.ps1`（ModelScope 直连 + 逐文件 SHA256 校验）
- 引擎身份物证：[engine-manifest/](versions/v2.1-qwen4-500k-2026-12/engine-manifest/README.md)（BUILD.json / 组件 sha256 / feed sequence / 当时的活动配置）
- 恢复点：git tag **`v2.1.2-20261208`**

## 版本时间线

| 版本 | 时间 | 模型 / 引擎 | 真实上下文 | 一句话 |
|---|---|---|---|---|
| **v1** | 2026-10 | Bonsai-2-27B ternary PTQ1 + NInfer KVMem | 40,000 日常 / 88,618 单遍上限 | 8 GB 上把三元 27B 的上下文和速度啃到极限；107.6 tok/s（计数）；超池静默失真 |
| **v2** | 2026-12 | Qwen4-35B-A3B `UD-Q3_K_XL` + llama.cpp b13045 / Strata v1.7.0 Vulkan | 16K / 32K / 64K（Strata） | 换到 35B/3B MoE，走公开 GGUF + 官方引擎；短问答 50–58 tok/s |
| **v2.1** | 2026-12-08 | Qwen4-35B-A3B `UD-IQ4_XS` + Strata 0.1.76 CUDA13 + 压缩 MTP | 32K 日常 / 256K 长文 / 512K 上限 | 补齐 MTP + `--ple-io` + `--prefill auto`；8 GB 上第一次把 480K 上下文跑通 |
| **v2.1.1** | 2026-12-08 | 同 v2.1 | 128K 档实测 100K；512K 实测 482K | 128K 档 `--pcie-frac 0` 把 100K decode 从 56 提到 63–66；量化 PCIe x8 的影响 |

完整对照、每版硬件与目录约定：[VERSIONS.md](VERSIONS.md)。

## 仓库结构

```text
local_model/
├── README.md                 ← 本文件：总索引
├── REBUILD.md                ← 从零重建手册（引擎/权重/哈希/步骤/验收）
├── VERSIONS.md               ← 版本时间线 + 跨版本对比
├── hardware/                 ← 每台机器/每个时期的硬件档案（只增不改）
│   ├── README.md
│   └── 2026-12-08-rtx4060ti-8g.md
├── versions/
│   ├── v1-bonsai-27b-ninfer-2026-10/   ← v1 原始仓库内容（文档/脚本/报告/DLL）
│   ├── v2-qwen4-35b-a3b-2026-12/
│   │   ├── README.md 01-deploy.md 02-benchmarks.md 03-findings.md
│   │   ├── scripts/  reports/  research/
│   └── v2.1-qwen4-500k-2026-12/
│       ├── README.md          ← 500K 总览（结论、配置矩阵、实测表）
│       ├── RESEARCH.md        ← 外部资料与已排除路线
│       ├── configs/           ← 可启动的运行配置（与 engines/install 同源快照）
│       ├── scripts/           ← 启动/基准/MTP 压缩/并发下载
│       └── reports/           ← 原始 JSON + summary.csv
├── models/                   ← 权重（.gitignore，不入库）
├── engines/                  ← Strata 终端与引擎组件（.gitignore，不入库）
└── logs/                     ← 运行日志（.gitignore）
```

> 注意：`models/`、`engines/`、`logs/` 被 .gitignore 排除，**仓库不含任何权重或二进制**。
> 重建时按 [REBUILD.md](REBUILD.md) 重新下载；哈希与来源都在里面。

## 这台机器的边界

- **8 GB 显存不是"全部装下"**：35B 的权重必须在 CPU / NVMe 和 GPU 之间分层。
- **32 GB 内存是第二道墙**：IQ4 主体 20.5 GB + PLE 10.7 GB（走盘）+ KV（500K 时 2.8 GB）+ 专家 14 GB。
- **PCIe 4.0 x8（13.4 GB/s）**：32K 不吃亏，200K/500K 的 decode 因专家上传带宽减半而落后同卡 x16 约 1.2–1.4×。
- **32K 是日常甜点，256K 是长文甜点，512K 是上限（实测 482K）**；1M 不作为本机能力。
- **MTP 不是稳赚**：官方 Q8_0 runner 会把专家缓存挤没（44 tok/s），压到 1.07 GB 才转正收益。
- **所有未实测的格子都标"未验证"**，不把公开近似机数据当成本机承诺。

## 数据口径

- "已验证"指本机实际运行并留下日志/JSON，不是"理论上支持"。
- 速度单位 tok/s；prefill 与 decode 分开记；TTFT 为近似值（prefill 时间 + 首 token）。
- 峰值显存由 `nvidia-smi` 在请求期间采样，峰值内存为服务进程工作集（508/512K 档注意：engine 子进程不在其中）。
- 每个版本的硬件档案、引擎版本、模型哈希都写在对应目录里。

## 许可

- 本仓库自己的文档、脚本、报告：MIT（[LICENSE](LICENSE)）。
- 模型权重：Apache-2.0（Qwen4 官方 / Unsloth GGUF）；仓库不分发权重。
- llama.cpp：MIT；Strata：Strata License（非 OSI，见 [v1 NOTICE](versions/v1-bonsai-27b-ninfer-2026-10/NOTICE.md) 的同类说明）。
- v1 的第三方归属与许可见 [versions/v1-bonsai-27b-ninfer-2026-10/NOTICE.md](versions/v1-bonsai-27b-ninfer-2026-10/NOTICE.md)。