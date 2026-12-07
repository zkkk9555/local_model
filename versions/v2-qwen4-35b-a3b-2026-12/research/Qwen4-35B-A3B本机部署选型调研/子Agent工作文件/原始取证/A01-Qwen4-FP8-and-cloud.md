# A01 · Qwen4 官方 FP8 权重与 QwenCloud 托管页（文本取证）

## 官方 FP8 权重镜像

- URL: https://huggingface.co/Qwen/Qwen4-35B-A3B-FP8
- HTTP 状态: 200（经 `http://127.0.0.1:7897` 文本 GET）
- 组织: `Qwen`
- 页面许可证标签: `License: apache-2.0`

原文：

> This repository contains FP8-quantized model weights and configuration files for the post-trained model in the Hugging Face Transformers format.
>
> These artifacts are compatible with Hugging Face Transformers, vLLM, SGLang, TokenSpeed, etc.

> Model size: 57B params
>
> Tensor type: BF16 · I64 · F8_E4M3

权重文件页显示仓库总量：

- Main BF16 仓库页面总量: **114 GB**
- 官方 FP8 仓库页面总量: **60.2 GB**

说明：FP8 主仓仍包含少量 BF16/I64 张量；F8_E4M3 是官方 FP8 镜像的主要量化精度，不是把“原生精度”改写的依据。

## QwenCloud 官方托管型号页

- URL: https://www.qwencloud.com/models/qwen4-35b-a3b
- HTTP 状态: 200（经 `http://127.0.0.1:7897` 文本 GET；页面自动落在新加坡区域）
- 页面标题: `Qwen4-35B-A3B - QwenCloud`

原文：

> Qwen4-35B-A3B is the open-source version from the latest flagship series of the Qwen (Tongyi Qianwen) family, released in December 2026. It utilizes a sparse Mixture-of-Experts (MoE) architecture with a total of 35 billion parameters—of which approximately 3 billion are activated per step—and supports a context window of 1 million tokens.

> Model ID: `qwen4-35b-a3b`
>
> Context Window: 1M
>
> Updated: Dec 4, 2026
>
> Model Author: Alibaba
>
> Inference Provider: alibaba-cloud-modelstudio

托管页还列出：

> Max Input: 991K
>
> Max Output: 128K
>
> Max Input (Thinking): 983K
>
> Max Output (Thinking): 256K
>
> Max Reasoning: 256K

