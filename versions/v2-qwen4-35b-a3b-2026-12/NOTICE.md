# v2 第三方归属与许可

本目录只放文档、脚本、实测报告与校验值；**不包含模型权重、引擎二进制、GGUF、DLL 或 ZIP**。

## 模型：Qwen4-35B-A3B

- 模型族：Qwen4-35B-A3B（35B 总参 / 3B 激活 MoE），官方许可 **Apache-2.0**。
- 本机使用：`unsloth/Qwen4-35B-A3B-GGUF` 的 `UD-Q3_K_XL` 两分片，从 ModelScope 镜像下载。
- Unsloth 的动态量化 GGUF 按其仓库许可分发；本仓库**不分发权重**，只记录下载地址、字节数与 SHA256。
- 使用前请自行确认模型卡与镜像页面的最新许可条款。

## llama.cpp

- 上游：<https://github.com/ggml-org/llama.cpp>，**MIT**。
- 本机使用官方 Release `b13045` Windows CUDA 12.4 预编译包（`llama-server` 1.1.1-dev，commit 330e9e899）。
- 本仓库不分发二进制；下载地址与 SHA256 见 `01-deploy.md`。

## RustingStrata

- 上游：<https://github.com/RustingStudio/RustingStrata>，**RustingStrata License 1.0**（源码可见，但不是 OSI 开源许可证）。
- 许可要点：允许使用、修改、分发，包括商业服务，但需保留许可证并署名原作者 Vasyl Trefilov；**不得单独售卖 RustingStrata 本身**。
- 本机只使用 v1.7.0 的 Windows 预编译 exe 做本地 A/B；本仓库不分发该 exe。
- 本机只使用 **Vulkan 后端**；CUDA 后端会冻死整机，事故见 `reports/incident-20261208-strata-cuda-freeze.md`。

## 研究材料

- `research/` 下的选型调研由本机部署前收集整理，引用了公开的模型卡、GitHub issue/PR、HF/ModelScope 页面、B站/知乎等公开内容。
- 原文版权归各原作者；`research/` 仅作离线取证与决策记录，作者要求可随时删除。

## 我们自己的内容

- `versions/v2-qwen4-35b-a3b-2026-12/` 下的文档、脚本、实测报告：**MIT**（见仓库根 `LICENSE`）。
- 所有实测数字只对 `hardware/2026-12-08-rtx4060ti-8g.md` 这台机器、这套驱动、这套文件哈希成立。

## 免责

- 本地推理会持续占用大量显存/内存，可能导致系统卡顿；Strata CUDA 已在本机造成硬冻死，**不要在无人值守时复现**。
- 换卡、换驱动、换量化、换上下文，数字都会变；未测的组合不要引用本目录的单个数字。
