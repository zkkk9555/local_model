---
license: apache-2.0
base_model: Qwen/Qwen4-35B-A3B
base_model_relation: quantized
pipeline_tag: image-text-to-text
library_name: transformers
language:
- en
- th
- zh
- multilingual
tags:
- qwen4
- qwen4-35b-a3b
- gptq
- int4
- w4a16
- moe
- mtp
- speculative-decoding
- vision
- vllm
- long-context
---

# Qwen4-35B-A3B-GPTQ-Int4

GPTQ INT4 builds of [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B) (image + text, 35B parameters,
3B active), served on **4x RTX 3060 12 GB**: 500K-token context, 8 concurrent requests, vision on, MTP speculative
decoding, Qwen4's NVFP4 KV cache, 6.5 GiB of weights per card.

- Only the **routed experts** are INT4 (GPTQ, 4 bit, symmetric). Everything else is the released BF16, apart from the
  MTP layer's experts (INT4) and, on the `g32-th` branch, `lm_head`.
- The **n-gram (PLE) table, 20B parameters, is not quantized**. vLLM reads it from the checkpoint files on disk
  (`--engram-config '{"disk_offload":true}'`), so it costs no GPU memory and no pinned host RAM. Keep the files
  on an NVMe.
- **Serving scripts (the recipe), patches and full test results:**
  [github.com/palmfuture/Qwen4-35B-A3B-GPTQ-Int4](https://github.com/palmfuture/Qwen4-35B-A3B-GPTQ-Int4).

Unofficial community build, not affiliated with Qwen / Alibaba or vLLM.

## Branches

| Branch | What it is | Use it when | Size |
|---|---|---|---|
| **`main`** | Routed experts GPTQ INT4, **group 32**; the MTP layer's experts INT4 at group 32. Closest to BF16: KL 0.084, top-1 93.2% | You want the best general model | 66.9 GB |
| **`g32-th`** | `main` with a **Thai-tuned `lm_head`** that keeps Chinese, Vietnamese and other-script words out of Thai answers. Every other tensor is bit-identical to `main` | Your users write Thai | 66.9 GB |
| [`g128`](https://huggingface.co/palmfuture/Qwen4-35B-A3B-GPTQ-Int4/tree/g128) | The first release (2026-12-04): group 128, MTP layer BF16. KL 0.109, top-1 92.0% | You already run it, want 9% more KV pool (888,659 against 814,432 tokens with the recipe's defaults), or the plain vLLM 0.34.0 setup on its card | 66.2 GB |

This card is the same on `main` and `g32-th`; `g128` keeps its own.

```bash
hf download palmfuture/Qwen4-35B-A3B-GPTQ-Int4 --revision main   --local-dir ~/models/Qwen4-35B-A3B-GPTQ-Int4-main
hf download palmfuture/Qwen4-35B-A3B-GPTQ-Int4 --revision g32-th --local-dir ~/models/Qwen4-35B-A3B-GPTQ-Int4-g32-th
```

All three branches share the 41 GB n-gram table files (`ple-*.safetensors`), and `g32-th` differs from `main` in one
4 GB file (`model-00004-of-00009.safetensors`). `hf download` keeps a file already in the folder when its content
matches, so hard-link or copy the shared files from a download you already have before fetching another branch.

## What is quantized

| Part | Params | `main` / `g32-th` | `g128` |
|---|---|---|---|
| Routed experts, 40 layers x 256 experts (gate/up/down) | 32.2B | **INT4**, GPTQ, group 32, symmetric | INT4, GPTQ, group 128, symmetric |
| N-gram embedding table (PLE, layer 1, 128 shards) | 20.5B | BF16, unchanged (read from disk at run time) | the same |
| MTP layer: its 256 routed experts | ~1.5 GB in BF16 | **INT4**, group 32 | BF16 |
| MTP layer: the rest | | BF16 | BF16 |
| Attention (Qwen Sparse Attention + indexer), Gated DeltaNet, shared experts, routers, hyper-connections, PLE projections, embeddings | ~2.8B | BF16, unchanged | the same |
| `lm_head` | | BF16; `g32-th`: tuned for Thai | BF16, unchanged |
| Vision encoder | ~0.4B | BF16, unchanged | the same |

Files on `main` / `g32-th`: 25.9 GB of model tensors (`model-0000*-of-00009.safetensors` and
`model-mtpq.safetensors`, the MTP experts) plus 41 GB of n-gram table shards (`ple-*.safetensors`).

**There is no `model-00002-of-0000N.safetensors` on any branch.** That's intentional: `model.safetensors.index.json`
is the source of truth and lists every tensor (layers 0-39, the MTP layer, the vision encoder and the 128 n-gram
shards); none of them is in a file 00002. GPTQModel wrote that shard with a single tensor, the whole n-gram table
merged into one 41 GB BF16 tensor (`ngram_embedding.weight`). vLLM reads the table as 128 shards, so we dropped that
file and linked the 128 shards from Qwen's original files instead (`ple-*.safetensors`).

The MTP layer only drafts tokens that the main model then verifies, so its INT4 experts do not change the answers;
they give 0.28 GiB a card back to the KV cache, and the share of accepted drafts stayed the same.

## Quality

**KL against BF16.** The BF16 model (vLLM on a DGX Spark) answered a fixed prompt set: English, Thai, code, math,
tool calls and other languages, thinking on and off. Each build then scored the same 80,189 answer tokens on 4x
RTX 3060 with the NVFP4 KV cache (so the KV format is part of the difference), comparing the top 64 log-probs.

| | `g128` | **`main`** |
|---|---|---|
| Mean KL(BF16 ‖ build) | 0.1086 | **0.0843** |
| Top-1 token agreement | 92.04% | **93.18%** |
| KL, English / Thai technical / other languages | 0.162 / 0.084 / 0.145 | 0.131 / 0.062 / 0.103 |
| KL, code / math / tool calls | 0.032 / 0.020 / 0.025 | 0.024 / 0.015 / 0.018 |

The mean comes mostly from tokens where BF16 itself is unsure: where BF16 gives its first choice 95% or more (68% of
the tokens), `main` picks a different token 0.3% of the time. KL was not measured for `g32-th`, whose head changes
Thai output on purpose.

**Thai stories.** 768 prompts "เล่าเรื่องสั้นๆ 4 ประโยคเกี่ยวกับ{topic}", thinking off, at temperature 1.0 and 0.7.
Stories containing at least one such character:

| | `g128` | **`g32-th`** |
|---|---|---|
| Chinese / Japanese / Korean / Cyrillic | 30 / 6 | **5 / 3** |
| Vietnamese letters | 95 / 54 | **2 / 0** |
| Other scripts (Greek, Arabic, Indic, Lao, …) | 29 / 13 | **0 / 0** |

`main` was not run through this test. `g32-th` still writes about one English word (often a function word such as
"the" or "and") per story at 0.7. Per-category numbers:
[results](https://github.com/palmfuture/Qwen4-35B-A3B-GPTQ-Int4/blob/main/results/README.md).

## Serving on 4x RTX 3060 12 GB

Use the recipe in the GitHub repo. `start.sh` runs exactly the configuration we serve in production: vLLM's Qwen4
image (`vllm/vllm-openai:qwen4-x86_64-cu132`) with a patch for Qwen4's NVFP4 KV cache on sm_80/86, TP4 + expert
parallel, MTP with one draft token, prefill CUDA graphs and the token embedding in pinned host memory.

```bash
git clone https://github.com/palmfuture/Qwen4-35B-A3B-GPTQ-Int4 && cd Qwen4-35B-A3B-GPTQ-Int4
DOWNLOAD=1 ./start.sh                  # main
CKPT=g32-th DOWNLOAD=1 ./start.sh      # the Thai-tuned build
CKPT=g128 DOWNLOAD=1 ./start.sh        # the first release
DRY_RUN=1 ./start.sh                   # print the docker run command only
```

Measured with `g32-th` as we serve it (`main` has the same tensors except `lm_head`): the recipe's defaults plus its
PCIe all-reduce and a 524K context (`AR=pcie MAX_LEN=524288`). A check of the recipe with every branch is in the
[results](https://github.com/palmfuture/Qwen4-35B-A3B-GPTQ-Int4/blob/main/results/README.md#8-group-32-builds-main-g32-th).

| | |
|---|---|
| KV pool | **816,937 tokens** (NVFP4 KV, MTP=1) |
| Decode, 1 / 4 / 8 requests | **133 / 322 / 503 tok/s** |
| Prefill, 36K-token prompt | ~3,490 tok/s |
| Needle in a 490K-token prompt | 3 of 3 found; 565 s to the first token while 8 other streams kept decoding |
| Checks | tool calls 30/30, JSON mode 18/18, image checks 24/24 |

Why each flag, and the options (KV format, context length, sampling, P2P): the GitHub
[README](https://github.com/palmfuture/Qwen4-35B-A3B-GPTQ-Int4#why-these-flags).

- `--enable-expert-parallel` is **required at TP4**: sliced four ways, vLLM's 4-bit Marlin MoE gives wrong results
  (Thai output fell apart). With expert parallel every card holds 64 whole experts.
- GeForce cards need peer-to-peer enabled for the best multi-request speed (we use a patched `libcuda` and
  `NCCL_P2P_LEVEL=SYS`); without P2P the recipe runs with `P2P=0`.
- With `KV=fp8` the recipe runs the stock `vllm/vllm-openai:v0.34.0` image: fully tested with `g128` (its card has
  the plain `docker run` command); `main` loads and answers there too, MTP on, with a 527,484-token pool.

### Config naming

`config.json` declares `Qwen4ExpForConditionalGeneration` / `qwen4_exp` (Qwen's release says
`Qwen4MoeForConditionalGeneration` / `qwen4_moe`). The two configs differ only in sizes and these names, and vLLM
serves the Qwen4-Exp network (as for Qwen3.8-Flash-Next) but did not know the `qwen4_moe` name in 0.34.0. The
tokenizer at the top level is Qwen's Hugging Face-compatible one (`tokenizer-compat/` in the original repo).

The processor is transformers' `Qwen3VLProcessor`, the class vLLM uses for this model, with that tokenizer and
`chat_template.jinja`. Qwen's reference `Qwen4VLProcessor` / `Qwen4Tokenizer` (remote code, tiktoken) are not
included, and `trust_remote_code` is not needed.

## Known limits

- `/v1/systemone`, `/v1/decisions`, `/generative_scoring`: not supported for this architecture in vLLM (501 / 404).
- `reasoning_effort` takes `xhigh`, `high`, `low`, `off`; `none` is refused. Thinking is on by default (`high`).
  `"chat_template_kwargs": {"enable_thinking": false}` also turns it off.
- A request with `prompt_logprobs` on a long prompt can run a 12 GB card out of memory (full-vocab logits for the
  whole prefill chunk); use a smaller `--max-num-batched-tokens` (the recipe: `CHUNK=256 PREFILL_GRAPHS=none`).
- While a very long prompt prefills, other requests slow down a lot.
- Tested only on RTX 3060 (sm_86).

### SGLang

Not tested by us.

- Leave `--moe-runner-backend` on `auto`. SGLang's GPTQ MoE runner asserts `auto` and picks `gptq_marlin` itself;
  `marlin` is only valid for NVFP4 checkpoints.
- MTP (NEXTN): SGLang's GPTQ-Marlin config builds every fused-MoE layer for INT4 regardless of the `dynamic`
  exclusions (SGLang main, 2026-12-06). On `g128` the MTP experts are BF16, so the draft does not load there; run it
  without speculative decoding. On `main` / `g32-th` the MTP experts are INT4, which may remove that obstacle; untested.

## Qwen4-35B-A3B (official model card)

> Below is Qwen's model card for [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B), text unchanged; headings are one level lower and two relative links point to Qwen's repository. Its serving commands load the original BF16 weights; for this INT4 build use the commands above.

> [!Note]
> This repository contains model weights and configuration files for the post-trained model in the Hugging Face Transformers format. 
>
> These artifacts are compatible with Hugging Face Transformers, vLLM, SGLang, TokenSpeed, etc.

> [!Tip]
> For users seeking managed, scalable inference without infrastructure maintenance, the official Qwen API service is provided by [Qwen Cloud](https://www.qwencloud.com).
>
> In particular, **Qwen4-35B-A3B** is served under the model name `qwen4-35b-a3b`, with more production features, e.g., official built-in tools. The APIs will be avaible at [Qwen Cloud](https://www.qwencloud.com) soon.


Since the release of Qwen3.8-Flash-Next, the community has embraced the Qwen4 architecture with remarkable creativity. Built for efficient inference, the Qwen4 architecture has already found its way into a wide range of new use cases through community-driven work, especially in local, self-hosted deployment.

Meanwhile, we've been pushing hard to unlock the full potential of this next-generation architecture, culminating in [Qwen4-Max](https://qwen.ai/blog?id=qwen4-max), the flagship of the Qwen4 series: an ultra-sparse model designed for long-horizon agentic applications, with cost-effectiveness optimized across the board.

Building on the same architecture and training techniques, the Qwen4 open model series is now on its way, making the latest advances in Qwen's frontier AI available to an ever-wider community.
 
### Qwen4 Highlights


Qwen4 features the following enhancement:

- **Efficient model architecture design**: Built on a hybrid of linear attention and sparse attention, the Qwen4 architecture delivers outstanding efficiency in long-sequence scenarios — with faster inference and a drastically reduced cache footprint, enabling a native 1,000,000-token context window. Combined with n-gram embeddings, the architecture improves model quality without extra compute or accelerator memory overhead.

- **Significantly enhanced long-horizon agentic capabilities**: Real-world productivity spans virtually every industry and profession. Throughout Qwen4's development, we went deep into the workflows of knowledge work, continually expanding the model's knowledge and capability boundaries, and achieved substantial progress in scenarios that demand sustained, long-term task delivery, with the goal of becoming a truly capable work assistant. Qwen4 also delivers stronger performance in coding for visual and creative deliverables, such as frontend development, 3D modeling, and game development with professional software & tools.

- **Improved token efficiency**: Qwen4 substantially lowers the overall cost of task completion. Tasks require fewer interaction rounds, and within each round, thinking is markedly more concise across all effort levels, with the levels now clearly better separated. Paired with the architectural gains in inference efficiency, tasks complete faster and at lower cost.

### Model Overview

- Type: Causal Language Model with Vision Encoder
- Training Stage: Pre-training & Post-training
- Language Model
    - Number of Parameters: 35B with 3B activated, plus 20B n-gram embedding and 2B MTP
    - Hidden Dimension: 2048
    - Token Embedding: 248320 (Padded)
    - N-gram Embedding: 10,000,000 (bigrams/trigrams at layer 2)
    - Number of Layers: 40
    - Hidden Layout: 10 × (3 × (Gated DeltaNet → MoE) → 1 × (Qwen Sparse Attention → MoE))
    - Gated DeltaNet:
        - Number of Linear Attention Heads: 32 for V and 16 for QK
        - Head Dimension: 128
    - Qwen Sparse Attention:
        - Number of Attention Heads: 16 for Q and 2 for KV
        - Head Dimension: 256
        - Rotary Position Embedding Dimension: 64
        - Indexer Structure: MQA with 4 Query Heads and 1 Shared Key Head
        - Indexer Head Dimension: 128
        - Budget: 512 blocks or 2048 tokens
    - Mixture Of Experts
        - Number of Experts: 256
        - Number of Activated Experts: 8 Routed + 1 Shared
        - Expert Intermediate Dimension: 512
    - Gated Residual:
        - Number of Branches: 4
        - Bottleneck Rank: 256
    - LM Output: 248320 (Padded)
    - MTP: 1 layer, trained with multi-steps
- Context Length: 1,048,576 natively.


### Benchmark Results

![Qwen4-35B-A3B Benchmark Results](https://qianwen-res.oss-cn-beijing.aliyuncs.com/qwen4-35ba3b/score.png)

<p style="margin-top:12px;font-size:10px;line-height:1.4;opacity:0.7">
1. Terminal Bench 4.1, FrontierCode-AA 2.0, AA-Briefcase v1.1 and AutomationBench-AA: Scores are cited from <a href="https://artificialanalysis.ai/" target="_blank">Artificial Analysis</a>.<br>
2. APEX-Agents v1.1: Scores are cited from the <a href="https://www.mercor.com/apex/apex-agents-leaderboard/" target="_blank">Mercor leaderboard</a>.<br>
3. Work360: Our built-in benchmark for evaluating models' capabilities across industrial and professional workflows.<br>
4. ChartoGraphy: The scores of our models were obtained with min_pixels set to 4096×32×32.
</p>


### Quickstart

For streamlined integration, we recommend using Qwen4-35B-A3B via APIs.

#### Serving Qwen4-35B-A3B

> [!Important]
> Inference efficiency and throughput vary significantly across frameworks. 
> We recommend using the latest framework versions to ensure optimal performance and compatibility.
> For production workloads or high-throughput scenarios, dedicated serving engines such as SGLang, vLLM, and TokenSpeed are strongly recommended.

Qwen4-35B-A3B can be deployed with popular inference frameworks for production-level serving, e.g.:

- [SGLang](https://www.sglang.io/): [Qwen4-35B-A3B Cookbook](https://docs.sglang.io/cookbook/autoregressive/Qwen/Qwen4-35B-A3B)
- [vLLM](https://vllm.ai/): [Qwen4-35B-A3B Recipe](https://recipes.vllm.ai/Qwen/Qwen4-35B-A3B)
- [TokenSpeed](https://lightseek.org/tokenspeed/): [Qwen4-35B-A3B Recipe](https://lightseek.org/tokenspeed/recipes/models#qwen4-35b-a3b)

For local deployment, model repositories in compatible formats can be found in the model tree on the right.
The Qwen4 architecture is supported by general-purpose inference engines such as [llama.cpp](https://huggingface.co/blog/qwen4#llama.cpp), [ollama](https://ollama.com/library/qwen4), [unsloth](https://unsloth.ai/docs/models/qwen4), [mlx-vlm](https://huggingface.co/blog/qwen4#mlx), and [LiteRT-LM](https://huggingface.co/blog/litert-community/qwen4-in-litertlm) as well as by specialized inference engines for Qwen4.

##### Qwen4 Tokenizer

Along with the model weights, we release a reference implementation of the Qwen4 Tokenizer/Processor. It ships with the original BPE vocabulary and provides methods for formatting messages into token sequences and parsing messages from generated token sequences. The implementation additionally depends on `tiktoken`, and `trust_remote_code=True` is required when creating the tokenizer instance. We recommend using this implementation.

For ecosystems that rely on Jinja chat templates, we include one in [`tokenizer-compat/`](https://huggingface.co/Qwen/Qwen4-35B-A3B/tree/main/tokenizer-compat) for backward compatibility only. Please note that although it produces the same formatted text, the resulting token IDs can be different, since the reference implementation distinguishes control tokens from regular tokens at the ID level.

See [`README-tokenizer.md`](https://huggingface.co/Qwen/Qwen4-35B-A3B/blob/main/README-tokenizer.md) for details.


#### API Usage

> [!Tip]
> We recommend using the following sets of sampling parameters for generation:
> - Thinking Mode: `temperature=1.0`, `top_p=0.95`, `top_k=20`, `min_p=0.0`, `presence_penalty=0.0`, `repetition_penalty=1.0`
> - Non-thinking Mode: `temperature=0.7`, `top_p=0.80`, `top_k=20`, `min_p=0.0`, `presence_penalty=1.5`, `repetition_penalty=1.0`
>
> Please note that the support for sampling parameters varies according to inference frameworks.

##### Thinking Control

Qwen4 supports controlling thinking behavior via `reasoning_effort` and `preserve_thinking`. By default, Qwen4 operates in thinking mode `reasoning_effort="high"` and `preserve_thinking` enabled.

The supported reasoning effort levels are:
- `xhigh`: for complex tasks where quality matters most
- `high`: for common tasks (default)
- `low`: for fast responses with minimal thinking
- `off`: disables thinking entirely

The `enable_thinking` switch can still be used and `enable_thinking=False` is equivalent to `reasoning_effort="off"`. Please also note that the model may judge a task simple enough to answer directly without thinking, even at non-`off` reasoning effort levels.

> [!Tip]
> In multi-turn agentic tasks, lower reasoning effort does not always reduce overall task completion time. Although it may produce faster per-turn responses, it can also lead to insufficient analysis, more failures, and repeated retries, which may increase total latency and token consumption.


##### Chat Completions API

The Chat Completions API is available in most inference frameworks, as well as on [Qwen Cloud](https://www.qwencloud.com/). You can call the API directly from your application, or connect it to agentic tools such as Qoder CLI and Qwen Code.

Below we show an example of calling the API directly. For connecting agentic applications, please refer to the respective guides for each tool.

---

Before starting, make sure it is installed and the API key and the API base URL is configured, e.g.:
```shell
pip install -U openai

# Set the following accordingly
export OPENAI_BASE_URL="http://localhost:8000/v1"
export OPENAI_API_KEY="EMPTY"
```

```python
from openai import OpenAI
# Configured by environment variables
client = OpenAI()

# Text-only Input
messages = [
    {"role": "user", "content": "Write a Python function to merge two sorted linked lists."},
]
# Image Input
# messages = [
#     {
#         "role": "user",
#         "content": [
#             {
#                 "type": "image_url",
#                 "image_url": {
#                     "url": "https://qianwen-res.oss-accelerate.aliyuncs.com/Qwen3.5/demo/CI_Demo/mathv-1327.jpg"
#                 }
#             },
#             {
#                 "type": "text",
#                 "text": "The centres of the four illustrated circles are in the corners of the square. The two big circles touch each other and also the two little circles. With which factor do you have to multiply the radii of the little circles to obtain the radius of the big circles?\nChoices:\n(A) $\\frac{2}{9}$\n(B) $\\sqrt{5}$\n(C) $0.8 \\cdot \\pi$\n(D) 2.5\n(E) $1+\\sqrt{2}$"
#             }
#         ]
#     }
# ]

# Video Input
# messages = [
#     {
#         "role": "user",
#         "content": [
#             {
#                 "type": "video_url",
#                 "video_url": {
#                     "url": "https://qianwen-res.oss-accelerate.aliyuncs.com/Qwen3.5/demo/video/N1cdUjctpG8.mp4"
#                 }
#             },
#             {
#                 "type": "text",
#                 "text": "How many porcelain jars were discovered in the niches located in the primary chamber of the tomb?"
#             }
#         ]
#     }
# ]

completion = client.chat.completions.create(
    model="Qwen/Qwen4-35B-A3B",
    messages=messages,
    extra_body={
        "chat_template_kwargs": {
            "preserve_thinking": True,  # on by default
            "reasoning_effort": "high",  # optional; supported levels: "xhigh", "high", "low", "off" (default: high)
        },
    },
    stream=True,
    stream_options={"include_usage": True},
)

reasoning_content = ""
answer_content = ""
is_answering = False
print("\n" + "=" * 20 + "Reasoning" + "=" * 20 + "\n")

for chunk in completion:
    if not chunk.choices:
        print("\nUsage:")
        print(chunk.usage)
        continue

    delta = chunk.choices[0].delta

    if hasattr(delta, "reasoning_content") and delta.reasoning_content is not None:
        if not is_answering:
            print(delta.reasoning_content, end="", flush=True)
        reasoning_content += delta.reasoning_content
    elif hasattr(delta, "reasoning") and delta.reasoning is not None:
        if not is_answering:
            print(delta.reasoning, end="", flush=True)
        reasoning_content += delta.reasoning

    if hasattr(delta, "content") and delta.content:
        if not is_answering:
            print("\n" + "=" * 20 + "Answer" + "=" * 20 + "\n")
            is_answering = True
        print(delta.content, end="", flush=True)
        answer_content += delta.content

messages.append({
    "role": "assistant",
    "content": answer_content,
    "reasoning_content": reasoning_content,
})
```


### Best Practices

To achieve optimal performance, we recommend the following settings:

1. **Sampling Parameters**: We suggest using the following sets of sampling parameters:  
    
    - Thinking Mode: `temperature=1.0`, `top_p=0.95`, `top_k=20`, `min_p=0.0`, `presence_penalty=0.0`, `repetition_penalty=1.0`
    - Non-thinking Mode: `temperature=0.7`, `top_p=0.80`, `top_k=20`, `min_p=0.0`, `presence_penalty=1.5`, `repetition_penalty=1.0`
    
    For supported frameworks, you can adjust the `presence_penalty` parameter between 0 and 2 to reduce endless repetition. However, using a higher value may occasionally result in language mixing and a slight decrease in model performance.

2. **Adequate Output Length**: To optimize performance on agentic tasks, we recommend allocating sufficient output length to allow the model to generate detailed and comprehensive responses. For frameworks that support separate token limits for internal reasoning and final outputs, we suggest the following configuration within the 1M context length:
    
    - Reasoning Content: Set the maximum output length to 262,144 tokens.
    - Final Response: Set the maximum output length to 131,072 tokens.

    These settings provide the necessary capacity for complex reasoning while ensuring ample space for high-quality final deliverables.

3. **Long Video Understanding**: To optimize inference efficiency for plain text and images, the `size` parameter in the released `video_preprocessor_config.json` is conservatively configured. It is recommended to set the `longest_edge` parameter in the video_preprocessor_config file to 469,762,048 (corresponding to 224k video tokens) to enable higher frame-rate sampling for hour-scale videos and thereby achieve superior performance. For example,
    ```json
    {"longest_edge": 469762048, "shortest_edge": 4096}
    ```

    Alternatively, override the default values via engine startup parameters. For implementation details, refer to: [vLLM](https://github.com/vllm-project/vllm/pull/34330) / [SGLang](https://github.com/sgl-project/sglang/pull/18467).

4. **Video Frame Sampling**: When vLLM is launched with `--media-io-kwargs '{"video": {"num_frames": -1}}'`, video frame sampling can be configured via `extra_body` (e.g., by setting `fps`). This feature is currently supported only in vLLM. By default, `fps=2` and `do_sample_frames=True`.
    ```python
    # With `do_sample_frames=True`, you can customize the `fps` value to set your desired video sampling rate.
    chat_response = client.chat.completions.create(
        model="Qwen/Qwen4-35B-A3B",
        messages=messages,
        extra_body={
            "mm_processor_kwargs": {"fps": 2, "do_sample_frames": True},
        }, 
    )
    ```

## Citation

If you find our work helpful, feel free to give us a cite.

```bibtex
@techreport{qwen2026design,
    title       = {On the Design of {Qwen3.8-Next} Architecture: Evaluation, Efficiency, and Training Stability},
    author      = {{Qwen Team}},
    institution = {Alibaba Group},
    month       = {August},
    year        = {2026}
}

@misc{qwen4-35ba3b,
    title  = {{Qwen4-35B-A3B}},
    author = {{Qwen Team}},
    month  = {December},
    year   = {2026},
    url    = {https://huggingface.co/Qwen/Qwen4-35B-A3B}
}
```
