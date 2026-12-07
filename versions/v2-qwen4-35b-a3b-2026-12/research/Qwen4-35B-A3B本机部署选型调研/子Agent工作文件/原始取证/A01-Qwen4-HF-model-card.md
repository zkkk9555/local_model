# A01 · Qwen4-35B-A3B Hugging Face 官方模型卡（文本取证）

- URL: https://huggingface.co/Qwen/Qwen4-35B-A3B
- HTTP 状态: 200（经 `http://127.0.0.1:7897` 文本 GET；抓取时间 2026-12-07）
- 页面标题: `Qwen/Qwen4-35B-A3B · Hugging Face`
- 组织: `Qwen`
- 页面标签: `Image-Text-to-Text`、`Transformers`、`Safetensors`、`qwen4_moe`
- 页面许可证标签: `License: apache-2.0`

## 原文关键段（Markdown 渲染文本）

> This repository contains model weights and configuration files for the post-trained model in the Hugging Face Transformers format.
>
> These artifacts are compatible with Hugging Face Transformers, vLLM, SGLang, TokenSpeed, etc.
>
> The Multi-Token Prediction (MTP) module has been updated to improve generation speed; the main model weights remain unchanged, so output quality should be unaffected.

> In particular, **Qwen4-35B-A3B** is served under the model name `qwen4-35b-a3b`, with more production features, e.g., official built-in tools.

### Qwen4 Highlights

> * **Efficient model architecture design**: Built on a hybrid of linear attention and sparse attention, the Qwen4 architecture delivers outstanding efficiency in long-sequence scenarios — with faster inference and a drastically reduced cache footprint, enabling a native 1,000,000-token context window. Combined with n-gram embeddings, the architecture improves model quality without extra compute or accelerator memory overhead.

### Model Overview

> * Type: Causal Language Model with Vision Encoder
> * Training Stage: Pre-training & Post-training
> * Language Model
>   + Number of Parameters: 35B with 3B activated, plus 20B n-gram embedding and 2B MTP
>   + Hidden Dimension: 2048
>   + Token Embedding: 248320 (Padded)
>   + N-gram Embedding: 10,000,000 (bigrams/trigrams at layer 2)
>   + Number of Layers: 40
>   + Hidden Layout: 10 × (3 × (Gated DeltaNet → MoE) → 1 × (Qwen Sparse Attention → MoE))
>   + Gated DeltaNet:
>     - Number of Linear Attention Heads: 32 for V and 16 for QK
>     - Head Dimension: 128
>   + Qwen Sparse Attention:
>     - Number of Attention Heads: 16 for Q and 2 for KV
>     - Head Dimension: 256
>     - Rotary Position Embedding Dimension: 64
>     - Indexer Structure: MQA with 4 Query Heads and 1 Shared Key Head
>     - Indexer Head Dimension: 128
>     - Budget: 512 blocks or 2048 tokens
>   + Mixture Of Experts
>     - Number of Experts: 256
>     - Number of Activated Experts: 8 Routed + 1 Shared
>     - Expert Intermediate Dimension: 512
>   + Gated Residual:
>     - Number of Branches: 4
>     - Bottleneck Rank: 256
>   + LM Output: 248320 (Padded)
>   + MTP: 1 layer, trained with multi-steps
> * Context Length: 1,048,576 natively.

### Serving Qwen4-35B-A3B

> Inference efficiency and throughput vary significantly across frameworks. We recommend using the latest framework versions to ensure optimal performance and compatibility.
>
> For production workloads or high-throughput scenarios, dedicated serving engines such as SGLang, vLLM, and TokenSpeed are strongly recommended.

> For local deployment, model repositories in compatible formats can be found in the model tree on the right.
>
> The Qwen4 architecture is supported by general-purpose inference engines such as llama.cpp, ollama, unsloth, mlx-vlm, and LiteRT-LM as well as by specialized inference engines for Qwen4.

### Hugging Face 元数据

> Safetensors
>
> Model size
>
> 57B params
>
> Tensor type
>
> BF16 · I64

### Citation

```bibtex
@misc{qwen4-35ba3b,
    title  = {{Qwen4-35B-A3B}},
    author = {{Qwen Team}},
    month  = {December},
    year   = {2026},
    url    = {https://huggingface.co/Qwen/Qwen4-35B-A3B}
}
```

## 官方下载入口

- Hugging Face: https://huggingface.co/Qwen/Qwen4-35B-A3B
- Hugging Face 合集: https://huggingface.co/collections/Qwen/qwen4
- ModelScope: https://modelscope.cn/models/Qwen/Qwen4-35B-A3B
- ModelScope 合集: https://www.modelscope.cn/collections/Qwen/Qwen4

