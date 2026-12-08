# 引擎身份物证（2026-12-08 快照）

这个目录**不参与运行**，只是把"当时到底是哪个引擎、哪个 feed、哪份配置在跑"钉成文本存进仓库。
重建时用它核对下载到的组件对不对；出问题时用它排除"版本不一致"这一类原因。

| 文件 | 来源 | 说明 |
|---|---|---|
| `BUILD-0.1.76-cuda13.json` | `engines/strata-niko/components/shapes/q4_lite/engine/0.1.76-windows-x86_64-cuda-cuda13/BUILD.json` | **实际在跑的引擎**：version 0.1.76、commit `f0ba0f79a39f`、CUDA 13.0、archs 75;86;89;120 |
| `engine-component-0.1.76-cuda13.json` | 同目录 `engine-component.json` | 组件清单（每个 exe/dll 的大小与 sha256），重建后逐条核对 |
| `BUILD-legacy-0.1.75.1-cuda12.json` | `engines/strata-niko/engine/BUILD.json` | 旧的顶层引擎包（CUDA 12.9）；**文档说"0.1.76"只对 components 成立** |
| `control-BUNDLE-0.1.75.2.json` | `engines/strata-niko/control/BUNDLE.json` | 控制面 0.1.75.2 的自述：自带 Python 3.12.15 及其 sha256、锁文件、已装包版本 |
| `control-VERSION.txt` / `control-COMMIT.txt` | control 目录 | 控制面版本与提交 `e1fa6a33bd11fb906cc256f83fb0851dfa2f3f57` |
| `feed-state.json` | `components/.updates/state.json` | 签名 feed 状态：channel `stable`、sequence 150、key_id `5d1bc23abbeffd0d` |
| `qwen4-sources.json` | `control/data/qwen4-sources.json` | 官方 Qwen4 产物来源（HF `strata-engine/Qwen4-35B-A3B-Strata`） |
| `install-configs/*.json` | `engines/strata-niko/install/` | **当时的活动运行配置**（会被 setup / strata update 改写、且不入库的那一份）。包含 `256k-pcie0` 这类只在 install 里出现的最新变体 |

## 与 `../configs/` 的区别

- `../configs/` 是**给人读、可直接启动**的配置（start-profile.ps1 的第二回落路径）。
- 本目录的 `install-configs/` 是**当时磁盘上的原样快照**（含实验变体），用于考古与比对。
- 两者已分叉的部分以这里为准：`install-configs/strata-qwen4-256k-pcie0.json` 带 `--pcie-frac 0`，
  而 `../configs/256k.json` 是文档版（int8、`--kv-resident 20480`、无 pcie-frac）。