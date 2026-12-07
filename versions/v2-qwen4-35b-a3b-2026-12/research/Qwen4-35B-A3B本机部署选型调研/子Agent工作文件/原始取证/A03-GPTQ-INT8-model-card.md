---
base_model: Qwen/Qwen4-35B-A3B
license: apache-2.0
library_name: transformers
pipeline_tag: image-text-to-text
tags:
  - qwen4
  - qwen4_moe
  - compressed-tensors
  - int8
  - w8a16
  - gptq
  - llm-compressor
  - vllm
---

# Qwen4-35B-A3B-INT8-W8A16-GPTQ

Calibrated **W8A16 (INT8 weights, BF16 activations)** quantization of [`Qwen/Qwen4-35B-A3B`](https://huggingface.co/Qwen/Qwen4-35B-A3B) using [`llm-compressor`](https://github.com/vllm-project/llm-compressor) (`compressed-tensors` format), optimized for **NVIDIA Ampere (A100)** and newer GPUs via vLLM Marlin kernels.

## Quantization Details

* **Method:** `GPTQModifier` (`scheme="W8A16"`, `dampening_frac=0.01`)
* **Calibration Dataset:** `HuggingFaceH4/ultrachat_200k` (`256` samples, `max_seq_length=2048`)
* **Preserved in BF16 (`ignore`):**
  * `lm_head`
  * MoE routers/gates (`mlp.gate`, `mlp.shared_expert_gate`)
  * Vision encoder (`visual.*`)
  * Multi-Token Prediction (`mtp.*`)
  * Hyper-connections (`hyper_connection.*`)
  * QSA sparse attention indexer (`indexer.index_qk_proj`)
  * Per-Layer N-gram Embeddings (`ple.*`)

## Serving with vLLM

Tested with `vllm/vllm-openai:qwen4`:

```bash
vllm serve halofx/Qwen4-35B-A3B-INT8-W8A16-GPTQ \
  --dtype bfloat16 \
  --tensor-parallel-size 2 \
  --max-model-len 262144 \
  --enable-chunked-prefill \
  --trust-remote-code \
  --enable-auto-tool-choice \
  --tool-call-parser qwen3_coder \
  --reasoning-parser qwen3
```

