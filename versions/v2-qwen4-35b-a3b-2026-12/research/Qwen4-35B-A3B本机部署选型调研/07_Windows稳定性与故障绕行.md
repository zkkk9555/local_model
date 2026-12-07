# 07 Windows 稳定性与故障绕行

## 一句话结论

原生 Windows 先试，但必须显式关闭自动 fit、host prompt cache 和首轮投机；若 CUDA 复现 `cublasLt64_12.dll / 0xC000001D`，同版本 Vulkan 是首选退路，WSL2 最后。

## 关键数据

- `--fit off`：避免自动 fit 覆盖 `per_layer_token_embd=CPU`。
- `--cache-ram 0`：避免默认 8 GiB host prompt cache 驱逐 mmap experts，导致请求从秒级恶化到分钟级。
- `-fa off` 必须配 F16 KV；Q8 V cache 必须 `-fa on/auto`。
- #33789：4070 SUPER 12GB + 32GB、Q3、16K、中文长 prompt，CUDA 11/12/13 出现异常；同机 Vulkan 32K 约 35 tok/s。
- 16K 首跑；32K 候选日常上限；64K 边界；128K/1M 不作为本机稳定能力。

## 来源

- <https://github.com/ggml-org/llama.cpp/issues/33789>
- <https://github.com/ggml-org/llama.cpp/issues/33970>
- <https://github.com/ggml-org/llama.cpp/issues/33908>
- <https://github.com/ggml-org/llama.cpp/issues/33673>
- 过程稿：`A08`、`A11`、`A17`、`A19`、`A20`

## 本路缺口

- 目标机 CUDA/Vulkan 是否复现及峰值资源未知。
- WSL2 没有 Qwen4 同机迁移数据。
