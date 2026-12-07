---
license: apache-2.0
base_model: Qwen/Qwen4-35B-A3B
base_model_relation: quantized
library_name: transformers
pipeline_tag: text-generation
tags:
- qwen4
- moe
- awq
- int4
- w4a16
- compressed-tensors
- vllm
- mtp
- speculative-decoding
- agent
- coding
- tool-calling
- local-llm
- rtx-5090
- consumer-gpu
- low-ram
- ssd-offload
- single-gpu
- group-size-32
- agentic
- mixed-precision
- high-concurrency
model-index:
- name: Qwen4-35B-A3B-AWQ-INT4 (Local Agent)
  results:
  - task: {type: text-generation, name: Code generation}
    dataset: {name: HumanEval+, type: evalplus/humanevalplus}
    metrics:
    - {type: pass@1, value: 90.9, name: pass@1 (plus tests)}
    - {type: pass@1, value: 95.1, name: pass@1 (base tests)}
    source: {name: Self-reported (thinking off, temperature 0), url: "https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4"}
  - task: {type: text-generation, name: Code generation}
    dataset: {name: LiveCodeBench (150 newest, release test6), type: livecodebench/code_generation_lite}
    metrics:
    - {type: pass@1, value: 36.7, name: pass@1}
    source: {name: Self-reported (thinking off, temperature 0), url: "https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4"}
  - task: {type: text-generation, name: Function calling}
    dataset: {name: BFCL non-live AST (200), type: gorilla-llm/Berkeley-Function-Calling-Leaderboard}
    metrics:
    - {type: accuracy, value: 84.0, name: AST accuracy}
    source: {name: Self-reported (thinking off, temperature 0), url: "https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4"}
  - task: {type: text-generation, name: Instruction following}
    dataset: {name: IFEval, type: google/IFEval}
    metrics:
    - {type: accuracy, value: 80.2, name: prompt-level strict}
    - {type: accuracy, value: 83.7, name: prompt-level loose}
    source: {name: Self-reported (thinking off, temperature 0), url: "https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4"}
  - task: {type: text-generation, name: Text-to-SQL}
    dataset: {name: synthetic_text_to_sql (test, 500), type: gretelai/synthetic_text_to_sql}
    metrics:
    - {type: accuracy, value: 77.6, name: execution match}
    source: {name: Self-reported (thinking off, temperature 0), url: "https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4"}
  - task: {type: text-generation, name: Math}
    dataset: {name: NuminaMath-CoT (test, 98), type: AI-MO/NuminaMath-CoT}
    metrics:
    - {type: accuracy, value: 55.1, name: boxed-answer match}
    source: {name: Self-reported (thinking off, temperature 0), url: "https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4"}
---

<p align="center">
  <img src="https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4/resolve/main/assets/hero.png" alt="Qwen4-35B-A3B Local Agent: AWQ INT4, MTP kept, runs on one RTX 5090" width="100%">
</p>

# Qwen4-35B-A3B Local Agent (AWQ INT4)

> **TL;DR:** Qwen4-35B-A3B Local Agent is a 4-bit (W4A16, AWQ) build of Qwen4-35B-A3B for coding agents and tool calling. Only the routed
> experts are 4-bit; attention, linear attention, the sparse-attention indexer, routers, shared expert, embeddings and
> lm_head stay in full BF16 precision. It matches the BF16 original on 8 held-out benchmarks
> (HumanEval+ 90.9 vs 86.0, BFCL 84.0 vs 79.5), runs on one 32 GB GPU with as little as 12 GB of free RAM, and frees about 50 GB of GPU
> memory on big GPUs for longer context and more concurrent agents. Serve it with vLLM.
>
> *Last updated: 2026-12-06 · Tested on: RTX 5090 (this build), H100 (BF16 reference)*

**A mixed-precision build of Qwen4-35B-A3B for agentic workloads: 4-bit only where it is safe, full BF16 precision
everywhere it matters.** It matches the BF16 original on 8 held-out coding, tool-calling and
instruction benchmarks, and uses about 50 GB less GPU memory.

This is a W4A16 build of [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B). Only the routed experts are
quantized. The parts that decide *what the model attends to, which experts run and which token comes out* stay in full precision:

| Kept in full BF16 precision | Why it matters for agents |
|---|---|
| Attention and the Gated DeltaNet linear attention | Tracking long tool outputs, files and multi-turn state |
| Sparse-attention indexer | Picks which earlier tokens each step can see |
| Routers (expert gates) | Choose which experts run for each token; an error here can send a token to the wrong experts |
| Shared expert | Runs on every token, so any error would hit every token |
| Hyper-connections, embeddings and lm_head | Input and output of every step: exact tool names, JSON and code tokens |
| MTP draft head | Speculative decoding speed |
| Vision tower | Shipped unchanged |

**Who it is for:**
- **One consumer GPU, little RAM.** A 32 GB GPU and about 12 GB of free RAM are enough (tested on an RTX 5090 with 45 GB of RAM).
  The n-gram (PLE) table is stored in 4-bit NVFP4 (11.5 GB, it was 41 GB in BF16 in the first revision), never touches the GPU
  and stays in RAM.
- **Big GPUs running agents.** Full-precision experts cost about 72 GB of GPU memory; here they take about 22 GB.
  Spend the 50 GB on **longer context and more concurrent agent sessions** instead of on weights (see
  [Spend memory on context, not weights](#spend-memory-on-context-not-weights)).

**What you get:**
- **Agent quality at BF16 level.** HumanEval+ 90.9 (BF16 86.0), LiveCodeBench 36.7 (37.3), BFCL function calling 84.0 (79.5),
  IFEval 80.2 (79.3). No measurable loss on any of the 8 held-out results.
- **Fine-grained 4-bit.** INT4 with group size 32, four times finer than the common 128, on the routed experts only.
- **MTP speculative decoding kept.** Draft acceptance **47.5%** vs **49.1%** for BF16 on the same prompts, at
  **239 tok/s** single-stream on a 5090.
- **Calibrated for agents.** About half of the calibration data is coding, tool calling, SQL and real multi-step agent
  trajectories, rendered in Qwen4's own chat template.

## Which Qwen4-35B-A3B build should I use?

| Your situation | Recommended | Why |
|---|---|---|
| One 32 GB GPU (e.g. RTX 5090), about 12 GB or more of free RAM | **Qwen4-35B-A3B Local Agent**, `cpu_offload` | Tested: 239 tok/s with MTP, the 11.5 GB NVFP4 n-gram table sits in RAM |
| One 32 GB GPU, almost no free RAM | **Qwen4-35B-A3B Local Agent**, `disk_offload` | Streams the table from SSD. Tested only with the previous BF16-table revision (217 tok/s); not re-tested with the NVFP4 table |
| 80 GB+ GPU serving coding agents | **Qwen4-35B-A3B Local Agent** | BF16-level benchmark scores with ~50 GB more for context and concurrent sessions |
| You want BF16-level coding and tool-calling quality in 4-bit memory | **Qwen4-35B-A3B Local Agent** | Every sensitive part is BF16; matched BF16 on HumanEval+, LiveCodeBench, BFCL |
| llama.cpp, Ollama, LM Studio or a Mac | A GGUF or MLX build | This repo is vLLM-only (compressed-tensors) |
| Unlimited GPU memory and you need the exact reference | [Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B) (BF16) | The original weights |

## How does it compare with other Qwen4-35B-A3B AWQ builds?

As of 2026-12-05 there are six other public AWQ-based builds of Qwen4-35B-A3B on Hugging Face:
[Avesed INT4-W4A16](https://huggingface.co/Avesed/Qwen4-35B-A3B-INT4-W4A16),
[Avesed INT4-W4A16-Engram-NVFP4](https://huggingface.co/Avesed/Qwen4-35B-A3B-INT4-W4A16-Engram-NVFP4),
[Avesed INT8-W8A8](https://huggingface.co/Avesed/Qwen4-35B-A3B-INT8-W8A8),
[Brian6145 AWQ-INT4](https://huggingface.co/Brian6145/Qwen4-35B-A3B-AWQ-INT4),
[philbert440 AWQ](https://huggingface.co/philbert440/Qwen4-35B-A3B-AWQ) and
[HDCharles NVFP4-awq](https://huggingface.co/HDCharles/Qwen4-35B-A3B-NVFP4-awq).
**Qwen4-35B-A3B Local Agent is the only one of them built and tested for agentic work.** Based on what each build
documents, it is the only one that:

- **is calibrated for agents:** real multi-step agent trajectories and tool calls in Qwen4's own chat template, together
  with coding, SQL, math, reasoning, instruction following and multilingual text;
- **is tested against BF16 on agent tasks:** function calling (BFCL), LiveCodeBench, IFEval and text-to-SQL, on held-out
  sets with zero overlap with the calibration data;
- **measured MTP draft acceptance against BF16** on the same prompts: 47.5% vs 49.1%;
- **has the n-gram table in 4-bit NVFP4 and was measured end to end with it:** 11.5 GB instead of 41 GB, so it ran on a
  machine with 45 GB of system RAM and one 32 GB GPU at 239 tok/s with MTP, and the whole 8-benchmark comparison was re-run
  on this exact checkpoint.

It also follows the practices that keep a 4-bit coding agent accurate:

- **weight-only 4-bit (W4A16):** activations stay in BF16, the higher-quality kind of 4-bit quantization;
- **group size 32**, four times finer than the common 128;
- **every sensitive path in BF16:** attention, Gated DeltaNet, the sparse-attention indexer, routers, shared expert,
  hyper-connections, embeddings, lm_head and the MTP head;
- **minimal divergence from the original:** 98.5% agreement with BF16 on the tokens the original is confident about.

The n-gram table of this revision is in 4-bit NVFP4 (see "Revision history" below).

## Quality vs the original

<p align="center">
  <img src="https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4/resolve/main/assets/benchmarks.png" alt="BF16 vs AWQ-INT4 on held-out benchmarks" width="100%">
</p>

| Benchmark | What it tests | BF16 original | **This build** |
|---|---|---|---|
| HumanEval+ (plus / base) | Python coding | 86.0 / 91.5 | **90.9 / 95.1** |
| LiveCodeBench (150 newest problems) | competitive coding | 37.3 | **36.7** |
| BFCL (non-live AST, 200) | function calling | 79.5 | **84.0** |
| IFEval (prompt strict / loose) | instruction following | 79.3 / 84.3 | **80.2 / 83.7** |
| Text-to-SQL (500, execution match) | SQL | 78.0 | **77.6** |
| NuminaMath (98, boxed answer) | math | 56.1 | **55.1** |
| MTP draft acceptance (3 drafts) | speculative decoding | 49.1% | **47.5%** |

**How to read this:**
- **Same setup for both models:** thinking off, temperature 0, 8,192-token context, and identical prompts, settings and scorers.
- **Held out:** every benchmark item (HumanEval+, LiveCodeBench, BFCL, IFEval, SQL, math) was checked against the
  calibration data with an exact-overlap test, and none of them appear there.
  The base model may have seen public benchmarks during its own pretraining, but that affects both columns equally.
- **Reading it:** no measurable loss. This build matches the BF16 original on all 8 held-out benchmarks.

<details>
<summary><b>Token-level fidelity (log-probs vs BF16)</b></summary>

Measured on 251 held-out documents (266,808 tokens). The web-text column (100 multilingual documents) was measured on the
first revision (BF16 n-gram table, branch `ple-bf16`) and was not repeated for the NVFP4 table:

| | Held-out mix, this revision (NVFP4 table) | Held-out mix, first revision (BF16 table) | Web text, first revision |
|---|---|---|---|
| Top-1 agreement, tokens BF16 is >= 90% sure about | **98.4%** | 98.5% | **99.8%** |
| Top-1 agreement, all tokens | 82.9% | 83.3% | 88.0% |
| Change in NLL vs BF16 | -0.027 | -0.025 | +0.010 |
| KL (top-k) vs BF16 | 0.248 | 0.241 | 0.063 |

Moving the n-gram table from BF16 to NVFP4 changed 13.4% of the top-1 picks relative to the first revision (86.6% agreement
between the two), yet agreement with BF16 and the benchmark scores stayed the same within noise. Small changes to the
weights flip many near-tied top-1 picks without lowering quality, which also means the 83% all-token agreement should not
be read as 17% damage.

- **Where they agree:** almost always on tokens the original model is confident about.
- **Where they diverge:** mostly on tokens where BF16 itself is unsure. The long agent trajectories (tool outputs, JSON
  and logs) show the lowest agreement, while tool-calling accuracy on BFCL did not drop.
- **Different GPUs:** BF16 was measured on an H100 and this build on an RTX 5090. Some of the difference may come from
  the GPU and kernels rather than from 4-bit; that has not been separated yet.
</details>

## Where the 38 GB go

<p align="center">
  <img src="https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4/resolve/main/assets/memory.png" alt="GPU holds the INT4 experts and BF16 layers; the n-gram table lives in RAM or on SSD" width="100%">
</p>

| Part | Precision |
|---|---|
| Routed experts: 40 layers x 256 experts x gate/up/down = 30,720 projections | **INT4**, symmetric, group size 32, AWQ |
| Attention, Gated DeltaNet, sparse-attention indexer | BF16 |
| Shared expert, routers, hyper-connections, embeddings, lm_head | BF16 |
| MTP head | BF16, unchanged |
| n-gram (PLE) embedding table, 11.5 GB | **NVFP4** (E2M1 values, one FP8 scale per 16 values, one global scale), kept off the GPU; was 41 GB in BF16 in the first revision |
| Vision tower | BF16, unchanged |

**How the BF16 parts were chosen:** by design, following common practice for MoE models: attention, routing and
always-on paths are usually treated as the most sensitive to quantization, while the many routed experts each see only a fraction of tokens
and usually tolerate 4-bit well. The benchmarks above check the result end to end. A per-layer sensitivity analysis has
**not** been run yet; it is planned, and its results will be added here.

## Spend memory on context, not weights

On the GPU, the BF16 original needs about **72 GB** for weights (without the n-gram table). This build needs about **22 GB**.
Every gigabyte not spent on weights goes to the KV cache and the DeltaNet state, which is what sets your context length and
how many agent sessions you can serve at once.

- **What we saw with BF16 on an 80 GB H100:** the weights left room for only 72 DeltaNet state slots, so the server had to
  be capped at 48 concurrent sequences, at 77.6 of 81.5 GiB used.
- **With this build on the same card:** about 50 GB more is free for context and concurrent sessions.
  We have not benchmarked throughput on an H100 yet, so no concurrency number is claimed here.
- **Why this matters for agents:** long tool outputs, repository files and parallel sub-agents all live in the KV cache
  and DeltaNet state. If quality is the same, the memory is better spent there.

## Run it

The Qwen4 architecture needs the Qwen4 build of vLLM, available as the docker image `vllm/vllm-openai:qwen4`.

**One RTX 5090, n-gram table in RAM** (the tested setup):

```bash
docker run --gpus all --ipc=host -p 8000:8000 \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  vllm/vllm-openai:qwen4 Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4 \
  --trust-remote-code --max-model-len 8192 \
  --max-num-seqs 16 --gpu-memory-utilization 0.92 \
  --engram-config '{"cpu_offload":true}' \
  --speculative-config '{"method":"mtp","num_speculative_tokens":3,"index_share_for_mtp_iteration":true}' \
  --enable-auto-tool-choice --tool-call-parser qwen3_coder
```

- **If you have almost no free RAM:** `--engram-config '{"disk_offload":true}'` streams the table from SSD instead. It was tested only with
  the first (BF16-table) revision.
- **On bigger GPUs:** you can raise `--max-num-seqs` and `--max-model-len`.
- **Custom code:** `--trust-remote-code` is needed for Qwen4's own tokenizer and processor code, which ships with the base model.

Then point any OpenAI-compatible agent harness at `http://localhost:8000/v1`. To skip the reasoning
block for fast tool calls, send `"chat_template_kwargs": {"enable_thinking": false}`.

## How it was made

- **Tool:** [llm-compressor](https://github.com/vllm-project/llm-compressor) AWQ, with every expert calibrated on every
  token (`moe_calibrate_all_experts`). Saved as compressed-tensors (`pack-quantized`). See `recipe.yaml`.
- **Calibration data:** a compact mix rendered in Qwen4's chat template. About half of it is coding and agent work.
  - **Agent trajectories:** [Open-SWE-Traces](https://huggingface.co/datasets/nvidia/Open-SWE-Traces),
    [SWE-rebench OpenHands trajectories](https://huggingface.co/datasets/nebius/SWE-rebench-openhands-trajectories),
    [Nemotron-Agentic-v1](https://huggingface.co/datasets/nvidia/Nemotron-Agentic-v1)
  - **Code, tools and SQL:** [Magicoder-OSS-Instruct](https://huggingface.co/datasets/ise-uiuc/Magicoder-OSS-Instruct-75K),
    [ToolACE](https://huggingface.co/datasets/Team-ACE/ToolACE),
    [xLAM function calling](https://huggingface.co/datasets/Salesforce/xlam-function-calling-60k),
    [synthetic text-to-SQL](https://huggingface.co/datasets/gretelai/synthetic_text_to_sql)
  - **Reasoning and math:** [OpenThoughts](https://huggingface.co/datasets/open-thoughts/OpenThoughts-114k),
    [NuminaMath-CoT](https://huggingface.co/datasets/AI-MO/NuminaMath-CoT),
    [OpenMathReasoning](https://huggingface.co/datasets/nvidia/OpenMathReasoning)
  - **Chat, multilingual, web and long context:** [Tulu 3 SFT mix](https://huggingface.co/datasets/allenai/tulu-3-sft-mixture),
    [FineWeb-2](https://huggingface.co/datasets/HuggingFaceFW/fineweb-2) (Arabic, Chinese, Spanish, Russian, Hindi),
    [FineWeb-Edu](https://huggingface.co/datasets/HuggingFaceFW/fineweb-edu),
    [LongAlign-10k](https://huggingface.co/datasets/zai-org/LongAlign-10k)
- **Evaluation:** held-out benchmark items, plus held-out rows and never-used sources for the log-prob checks.
  The in-domain SQL and math scores come from those datasets' test splits.

## FAQ

### What is Qwen4-35B-A3B Local Agent?
Qwen4-35B-A3B Local Agent is a 4-bit AWQ (W4A16, group size 32) quantization of Qwen/Qwen4-35B-A3B, built for coding agents and tool calling
with vLLM. Only the 30,720 routed-expert projections are INT4. Attention, Gated DeltaNet linear attention, the
sparse-attention indexer, routers, the shared expert, hyper-connections, embeddings, lm_head, the MTP head and the vision tower
are kept in BF16; the n-gram (PLE) table is stored in 4-bit NVFP4. On 8 held-out benchmarks it matches the BF16 original.

### What is the best Qwen4-35B-A3B quantization for coding agents and tool calling?
Look for a build that keeps attention, routers and the shared expert in full precision and that was tested against BF16
on agent tasks. Qwen4-35B-A3B Local Agent does both: BFCL function calling 84.0 vs 79.5 for BF16, HumanEval+ 90.9 vs 86.0 and
LiveCodeBench 36.7 vs 37.3, with calibration data that is about half coding and agent trajectories. It is the only public
Qwen4-35B-A3B AWQ build calibrated on agent trajectories and tested against BF16 on function calling and coding (as of
2026-12-05). A head-to-head against other 4-bit builds has not been run yet. For llama.cpp, Ollama or LM Studio, use a GGUF build instead.

### Can I run Qwen4-35B-A3B on a single consumer GPU?
Yes. Qwen4-35B-A3B Local Agent puts about 22 GB of weights on the GPU, and a 32 GB card such as the RTX 5090 is the tested setup.
24 GB cards have not been tested and are likely too tight for the default context.

### Can I run Qwen4-35B-A3B with less than 64 GB of RAM?
Yes. The n-gram table of Qwen4-35B-A3B Local Agent is 11.5 GB in NVFP4, so `--engram-config '{"cpu_offload":true}'` needs only about
12 GB of free RAM. It was tested on a machine with 45 GB of RAM at 239 tok/s single-stream, with MTP on. `disk_offload`
(streaming the table from SSD) is also available; it was tested only with the first revision, which had the 41 GB BF16 table.

### Why use a 4-bit build if I have a big GPU?
To spend GPU memory on context and concurrency instead of weights. The BF16 weights of Qwen4-35B-A3B take about 72 GB of GPU
memory; Qwen4-35B-A3B Local Agent takes about 22 GB, with no measurable quality loss on held-out benchmarks. On an 80 GB H100,
the BF16 original had to be capped at 48 concurrent sequences.

### Which parts of Qwen4-35B-A3B Local Agent are full precision?
Everything except the routed experts: attention, Gated DeltaNet linear attention, the sparse-attention indexer, the routers,
the shared expert, hyper-connections, embeddings, lm_head, the MTP head, and the vision tower are BF16; the n-gram table is NVFP4.

### Was a sensitivity analysis done?
Not yet. The BF16 parts of Qwen4-35B-A3B Local Agent were chosen by design, following common practice for MoE models, and the result was
checked end to end against BF16 on held-out benchmarks. A per-layer sensitivity analysis is planned and will be added here.

### Does Qwen4-35B-A3B Local Agent keep MTP speculative decoding?
Yes. The MTP head ships unchanged, with 47.5% draft acceptance against 49.1% for BF16 on the same prompts.

### How much quality does 4-bit lose in Qwen4-35B-A3B Local Agent?
None measurable on the 8 held-out benchmarks above. At the token level, it agrees with BF16 on 98.4% of the tokens the
original is confident about (details in the fidelity section).

### Does it work with llama.cpp, Ollama or LM Studio?
Not this repo: Qwen4-35B-A3B Local Agent is a vLLM (compressed-tensors) build. For those runtimes, use a GGUF build of Qwen4-35B-A3B.

### How is Qwen4-35B-A3B Local Agent different from other 4-bit Qwen4 builds?
See [How does it compare with other Qwen4-35B-A3B AWQ builds?](#how-does-it-compare-with-other-qwen4-35b-a3b-awq-builds):
it is the only one calibrated for agents, tested against BF16 on agent tasks, and measured end to end with a 4-bit NVFP4 n-gram table.
A head-to-head against other builds has not been run yet.

## Revision history

- **Current `main` (2026-12-06): n-gram (PLE) table in 4-bit NVFP4.** The 41 GB BF16 table was quantized to NVFP4 (E2M1 values,
  FP8 E4M3 scale per 16 values, one global scale; relative RMS error 9.5%) and stored as `weight` and `weight_scale` shards plus
  a `weight_scale_2`, with `ple_embedding_dtype: "nvfp4"` in `config.json`. The checkpoint is 38 GB instead of 67 GB. All 8 benchmarks
  and the log-prob and MTP checks were re-run on this checkpoint (tables above): no result is more than 2 standard errors below BF16.
  Tested with vLLM `vllm/vllm-openai:qwen4` and `cpu_offload`.
- **Branch `ple-bf16`: first revision (2026-12-05), n-gram table in BF16 (67 GB).** Use it with
  `--revision ple-bf16` if you prefer the unquantized table. Its numbers: HumanEval+ 89.0 / 93.9, LiveCodeBench 40.7, BFCL 85.0,
  IFEval 80.6 / 83.9, SQL 77.8, math 55.1, MTP acceptance 48.3%, 217 tok/s with the table streamed from SSD.
- The differences between the two revisions are within sampling noise on every benchmark (the biggest, LiveCodeBench 40.7 vs 36.7 on
  150 problems, is less than 1 standard error).

## Limitations

- **The NVFP4 n-gram table was only tested with `cpu_offload` and the vLLM Qwen4 build above.** Its quality was measured on benchmarks and log-probs, not with a per-layer or per-token analysis.
- **Thinking mode was not evaluated.** All scores are with thinking off. The model supports thinking, but its 4-bit
  quality there is unmeasured.
- **Long context was not evaluated** beyond 8,192-token serving and documents of up to 2,048 tokens.
- **No long multi-turn agent benchmarks were run**, such as SWE-bench or Terminal-Bench. BFCL covers single-step function calling.
- **The calibration set is small**, a deliberate cost choice. It is the first thing to grow in a future revision.
- **The vision tower is included unchanged but was not tested.**

## License and credit

Apache-2.0, the same as the base model. All credit for the model goes to the Qwen team: this repository only quantizes
[Qwen/Qwen4-35B-A3B](https://huggingface.co/Qwen/Qwen4-35B-A3B). The calibration datasets belong to their authors
under their own licenses. None of their data is redistributed here.

## Citation

```bibtex
@misc{qwen4_35b_a3b_local_agent_2026,
  title  = {Qwen4-35B-A3B Local Agent: mixed-precision AWQ INT4 build for coding agents},
  author = {Nabulsi, Mohammad},
  year   = {2026},
  url    = {https://huggingface.co/Mohammed-nabulsi/Qwen4-35B-A3B-AWQ-INT4}
}
```
