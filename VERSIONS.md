# 版本史（岁月史书）

> 这个仓库按「部署版本」记录同一台电脑在不同时期能跑什么模型、跑多快、怎么跑。
> 每个版本都有自己的目录、实测数据和当时的硬件档案；旧版本不覆盖、不删除。

## 时间线

| 版本 | 时间 | 硬件 | 模型 / 引擎 | 真实上下文 | 生成速度 | 一句话结论 | 入口 |
|---|---|---|---|---|---|---|---|
| **v1** | 2026-10 | RTX 4060 Ti 8 GB · Ryzen 7 7800X3D · 32 GB DDR5-6000 · Win11 26100 · 驱动 616.92 | Bonsai-2-27B ternary PTQ1 + NInfer KVMem；另有 llama.cpp 262K | 40,000（日常档） | 107.6 tok/s（计数）/ 45.7（散文） | 第一版：8 GB 卡上用三元 27B + KVMem 把上下文和速度都啃出来。 | [versions/v1-bonsai-27b-ninfer-2026-10](versions/v1-bonsai-27b-ninfer-2026-10/README.md) |
| **v2** | 2026-12 | RTX 4060 Ti 8 GB · Ryzen 7 7800X3D · 32 GB DDR5-6000 · Win11 26300 · 驱动 560.94 | Qwen4-35B-A3B `UD-Q3_K_XL` + llama.cpp b13045；Strata v1.7.0 Vulkan | 16K 日常 / 32K 长文 / 64K 边界（Strata） | llama.cpp 50.3（16K）/ 30.2（32K 长文）；Strata 58.4（16K）/ 54.1（32K）/ 38.9（55K） | 第二版：千问更新到 Qwen4-35B-A3B，换成 35B/3B MoE；公开 GGUF + 官方引擎，长文用 Strata Vulkan。 | [versions/v2-qwen4-35b-a3b-2026-12](versions/v2-qwen4-35b-a3b-2026-12/README.md) |
| **v2.1** | 2026-12-08 | RTX 4060 Ti 8 GB · Ryzen 7 7800X3D · 32 GB DDR5-6000 · Win11 26300 · 驱动 591.86 | Qwen4-35B-A3B `UD-IQ4_XS` + Strata 0.1.76 CUDA13 native pack + 压缩 MTP | 32K 日常 / 256K 长文 / 512K 上限（实测 482K） | 65–71（32K）；54–56（100K）；43–56（200K）；53.7（482K / 512K 档，TAIL_SKIP=7） | 第三版：补齐 MTP + `--ple-io` + `--prefill auto`，把 MTP 从 1.96GB 压到 1.07GB；8 GB 上第一次把 300K 上下文跑通。 | [versions/v2.1-qwen4-500k-2026-12](versions/v2.1-qwen4-500k-2026-12/README.md) |
| **v2.1.1** | 2026-12-08 | 同 v2.1（驱动 591.86） | 同 v2.1 | 128K 档实测 100K；512K 实测 482K | 128K 档 100K **63.3–65.6**（`--pcie-frac 0`）；32K 65–71；512K 53.7（482K） | 增补：128K 档把专家 miss 改成 CPU 计算，100K decode 从 56 提到 63–66；量化 PCIe x8 对 100K/500K 的影响。 | [versions/v2.1-qwen4-500k-2026-12](versions/v2.1-qwen4-500k-2026-12/README.md) |

| **v2.1.2** | 2026-12-08 | 同 v2.1 | 同 v2.1（无新性能数据） | — | 存档加固版：新增 [REBUILD.md](REBUILD.md) 从零重建手册、`download-models.ps1` 一键取权重、`engine-manifest/` 引擎身份物证；修复 hardware 档案双重编码与 .gitignore 混合编码；补 500K 档冷/热实测；新增 `PROMPT-备份至GitHub.md`（可复用备份提示词）与 `NEXT.md`（续做队列）。**重装系统后从这里恢复。** | 本文件 + [REBUILD.md](REBUILD.md) |

## 硬件档案

| 日期 | 档案 | 关键变化 |
|---|---|---|
| 2026-12-08 | [hardware/2026-12-08-rtx4060ti-8g.md](hardware/2026-12-08-rtx4060ti-8g.md) | v2 起点：与 v1 同一张 4060 Ti 8 GB；系统重装为 Win11 26300；驱动 560.94 → v2.1 当天升级到 **591.86**（CUDA13 引擎要求 ≥576.02）；补测 PCIe **4.0 x8 / 13.4 GB/s** |

> 以后换 CPU、内存、显卡或系统，都新增一份 `hardware/<日期>-<摘要>.md`，并在上表加一行。
> 旧档案保留，方便回答“这个数字是在什么机器上跑出来的”。

## 版本命名约定

- 目录名：`versions/v<序号>-<模型简称>-<年份>-<月份>/`
- 每个版本目录至少包含：
  - `README.md`：这一版是什么、怎么起、结果如何
  - 部署手册：下载、引擎、启动参数、排错
  - 基准表：prefill / decode / TTFT / 峰值显存 / 峰值内存
  - `scripts/`：可重放的下载、启动、基准脚本
  - `reports/`：原始 JSON / CSV / 日志片段
- 大件不入库：`models/`、`engines/`、`logs/` 被 `.gitignore` 排除；下载地址 + SHA256 写在部署手册里。
- 每个版本打一个 git tag：`v1.0-20261031`、`v2.0-20261208`、`v2.1-20261208` 这种格式。

## 跨版本对比（同一台机器）

| 指标 | v1（Bonsai-2-27B / NInfer） | v2（Qwen4 / llama.cpp） | v2.1（Qwen4 / Strata + 压缩 MTP） |
|---|---|---|---|
| 模型结构 | 27B 稠密三元 | 35B 总参 / 3B 激活 MoE | 35B 总参 / 3B 激活 MoE |
| 权重 | 5.94 GiB，全在显存 | 19.36 GB 主体 + 11.52 GB PLE；experts 在 CPU | 20.5 GB 主体 + 11.52 GB PLE；experts 在 CPU/显存分层 |
| 日常上下文 | 40,000 | 16K 首跑，32K 候选 | 32K 日常，256K 长文，512K 上限 |
| 生成 | 107.6 tok/s（计数）/ 45.7（散文） | 50.3（16K）/ 30.2（32K 长文） | 66–70（32K）/ 54–56（100K） |
| 首字 | 0.2–0.5 s（短文）/ 23–34 s（长文） | 以 v2 报告为准 | 24K 13 s / 100K 54 s / 300K 213 s |
| 峰值显存 | 7,291–7,635 MiB | 以 v2 报告为准 | 6.9–7.2 GiB |
| 部署难度 | 专有引擎 + 自备 DLL + 网盘 | 公开 GGUF + 官方 llama.cpp Release | 公开 GGUF + Strata 官方引擎 + 自制 MTP 压缩脚本 |
| 可复现性 | 依赖作者引擎与网盘 | 全部公开地址 + SHA256 | 全部公开地址 + SHA256 + 本仓库脚本 |

> 这张表只做方向性对比。每个版本的数字以该版本目录里的实测文件为准；不要跨版本引用单个数字。
