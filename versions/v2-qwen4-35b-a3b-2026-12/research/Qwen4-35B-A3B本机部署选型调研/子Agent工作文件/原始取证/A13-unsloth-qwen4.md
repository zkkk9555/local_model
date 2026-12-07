> For the complete documentation index, see [llms.txt](https://unsloth.ai/docs/llms.txt). Markdown versions of documentation pages are available by appending `.md` to page URLs; this page is available as [Markdown](https://unsloth.ai/docs/models/qwen4.md). Agents can also search and read this documentation through its [MCP server](https://unsloth.ai/docs/~gitbook/mcp).

# Qwen4 35B-A3B: How to Run Locally

Run Qwen4-35B-A3B (Qwen 4) locally. GGUFs, RAM/VRAM requirements, llama.cpp, MLX and Unsloth benchmarks.

Last updated: December 4, 2026

**Qwen4-35B-A3B** is Qwen’s new 35B (3B active) MoE model built for agentic coding and vision. With a **1M context** window, it’s the **strongest** model under 50B parameters, scoring **61.8** on **DeepSWE v1.1** and **21.2** on **Terminal-Bench 4.1**.

Run Qwen4 locally with Unsloth [Dynamic v3.1 GGUFs](https://unsloth.ai/docs/basics/dynamic-3.0-ggufs.md) delivering top performance on long context agentic benchmarks with **fewer tokens**. 3-bit GGUFs run on **18GB RAM**, with 20GB engram on SSD. Run and train Qwen4 via the open-source [Unsloth Desktop](https://github.com/unslothai/unsloth) GUI.

{% columns %}
{% column width="50%" %} <a href="https://unsloth.ai/docs/models/qwen4.md#run-qwen4-guide" class="button primary">Run Qwen4 Guide</a><a href="https://unsloth.ai/download" class="button secondary">Download Unsloth</a>

* [MTP enabled](https://unsloth.ai/docs/models/mtp.md) for fast inference
* Unsloth supports **MLX**, GGUF and **NVFP4**. Unsloth auto moves the engram to SSD, reducing 30% of VRAM usage
* Start with `UD-IQ4_XS` on **24GB** devices

Qwen4 Unsloth quants: [**GGUF**](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF) • [**MLX**](https://huggingface.co/unsloth/Qwen4-35B-A3B-MLX-4bit)

Thank you Qwen for day zero access.
{% endcolumn %}

{% column width="50%" %}

<figure><img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FLMvt9omb7163dDoHqkQP%2FSnowbound_10s.gif?alt=media&amp;token=67a6de43-a24c-4539-9264-3eac9d07dfd4" alt="" width="540"><figcaption><p>Qwen4 35B GGUF in Unsloth Desktop</p></figcaption></figure>
{% endcolumn %}
{% endcolumns %}

### ⚙️ Qwen4 Usage Guide

Qwen4 stores the n-gram embedding table (engram) on SSD, like [Qwen3.8-Flash-Next](https://unsloth.ai/docs/models/qwen3.8-next.md). Unsloth automatically moves it in SSD to save over 30% of RAM and VRAM usage, so larger contexts and faster speeds can be possible!

#### Qwen4 hardware requirements: RAM, VRAM and SSD <a href="#qwen4-35b-a3b-requirements" id="qwen4-35b-a3b-requirements"></a>

Start with **4-bit** `UD-IQ4_XS` on a Mac with **24 GB** of unified memory or a **24 GB GPU** such as the NVIDIA GeForce RTX 4090 or AMD Radeon RX 7900 XTX.

For **18 GB** total memory, try **3-bit** `UD-IQ3_XXS` with a short context. On a **16 GB GPU** like RTX 5080 or Radeon RX 9070 XT2, use the 2-bit or 3-bit quants.

**Hardware requirements** for Qwen4 (RAM + VRAM, or unified memory):

| 1-bit    | 2-bit    | 3-bit    | 4-bit    | 5-bit    | 6-bit    | 8-bit |
| -------- | -------- | -------- | -------- | -------- | -------- | ----- |
| 10-11 GB | 12-16 GB | 17-19 GB | 21-25 GB | 26-28 GB | 29-31 GB | 41 GB |

For 12GB RAM+VRAM devices, use UD-IQ2\_XXS. For 16GB, RTX 5080 - UD-Q3\_K\_XL. For 24GB GPUs and RAM setups, UD-IQ4\_XS and 32GB and Macs: UD-Q4\_K\_XL.

{% hint style="success" %}
We embed the MTP (optional) in all quants. Also see [the vision results](#vision) for which quants were tested.
{% endhint %}

#### **Recommended Qwen4 Settings**

Qwen4-35B-A3B is a **hybrid thinking** model with different sampling settings for each mode. Use thinking for coding and agentic tasks, and non-thinking for quick replies. Unsloth sets all these parameters automatically but you can change it yourself.

**Native context length:** up to `1,048,576` tokens

| Parameter            | Thinking Mode | Non-thinking Mode |
| -------------------- | ------------: | ----------------: |
| `temperature`        |           1.0 |               0.7 |
| `top_p`              |          0.95 |              0.80 |
| `top_k`              |            20 |                20 |
| `min_p`              |           0.0 |               0.0 |
| `presence_penalty`   |     0.0 (Off) |               1.5 |
| `repetition_penalty` |     1.0 (Off) |         1.0 (Off) |

* Output length: Qwen suggests up to `262,144` tokens for reasoning and `131,072` for the final response on agentic tasks.

{% hint style="info" %}
When using smaller quants like UD-IQ1\_S, UD-IQ1\_M and UD-IQ2\_XXS, set `min_p=0.01` and use a `presence_penalty=1.5` - Unsloth auto does this. We found smaller quants to sometimes loop.
{% endhint %}

##### Thinking and reasoning effort <a href="#thinking" id="thinking"></a>

Qwen supports four reasoning efforts: `xhigh`, `high` (default), `low`, and `off`. When thinking is off, use the non-thinking sampling settings above.

{% columns %}
{% column width="50%" %}
**Preserve Thinking** retains previous reasoning across turns, allowing Qwen4 to resume multi-turn tasks.

**Unsloth has toggles for all these settings**, making it easy to switch them on or off without manually configuring requests,
{% endcolumn %}

{% column width="50%" %}

<figure><img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2F0QGmlq5yqEqgtR394pzi%2Fimage.png?alt=media&amp;token=d71d7415-36f8-4728-bbc5-d3cfb7d7d25b" alt=""><figcaption></figcaption></figure>
{% endcolumn %}
{% endcolumns %}

### Run Qwen4 Guide <a href="#run-qwen4-guide" id="run-qwen4-guide"></a>

You can run Qwen4-35B-A3B in [Unsloth Desktop](#run-qwen4-in-unsloth-desktop) and llama.cpp. Unsloth will automatically load all parameters, optimal hardware settings etc. but you can still change it later. GGUF: [Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)

<a href="https://unsloth.ai/docs/models/qwen4.md#run-qwen4-in-unsloth-desktop" class="button primary">Run in Unsloth Desktop</a><a href="https://unsloth.ai/docs/models/qwen4.md#run-qwen4-in-llama-cpp" class="button secondary">Run in llama.cpp</a>

#### 🦥 Run Qwen4 in Unsloth Desktop <a href="#run-qwen4-in-unsloth-desktop" id="run-qwen4-in-unsloth-desktop"></a>

Run Qwen4 in Unsloth Desktop on **macOS, Windows and Linux**. Unsloth auto-configures Engram, RAM offload and multi-GPU setups.

{% columns %}
{% column %}

* Search, download, [run GGUFs](https://unsloth.ai/docs/new/studio.md#run-models-locally), MLX, NVFP4 and safetensor models
* [**Self-healing** tool calling](https://unsloth.ai/docs/new/studio/chat.md#auto-healing-tool-calling) + **web search**
* [**Code execution**](https://unsloth.ai/docs/desktop.md#code-execution) (Python, Bash)
* [Automatic inference](https://unsloth.ai/docs/desktop#feature-deep-dive) parameter tuning (temp, top-p, etc.)
* [Train LLMs](https://unsloth.ai/docs/new/studio.md#no-code-training) 2x faster with 70% less VRAM
  {% endcolumn %}

{% column %}

<figure><img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2F1VHa8LHpRz3B3rPYFyS6%2Fqwen4%20unsloth%20another.gif?alt=media&amp;token=3e6993f8-8159-4cc8-9287-082cf7ac6609" alt="Unsloth Desktop interface"><figcaption></figcaption></figure>
{% endcolumn %}
{% endcolumns %}

{% stepper %}
{% step %}
**Install Unsloth**

The easiest way to get started is by downloading the [Unsloth Desktop app](https://unsloth.ai/docs/desktop.md). The app works on [macOS](https://unsloth.ai/docs/get-started/install/mac.md), [Windows](https://unsloth.ai/docs/get-started/install/windows-installation.md), and [Linux](https://unsloth.ai/docs/get-started/install/linux.md).

<a href="https://unsloth.ai/download" class="button primary" data-icon="down-to-bracket">Download Unsloth</a>

* <i class="fa-apple">:apple:</i> [Download for macOS](https://unsloth.ai/download/mac)
* <i class="fa-windows">:windows:</i> [Download for Windows](https://unsloth.ai/download/windows)
* <i class="fa-linux">:linux:</i> [Download for Linux](https://unsloth.ai/download/linux)

You can also install Unsloth manually.

{% tabs %}
{% tab title="Native install" %}
**macOS, Linux, WSL**

{% code collapsedlinecount="10" %}

```bash
curl -fsSL https://unsloth.ai/install.sh | sh
```

{% endcode %}

**Windows**

{% code collapsedlinecount="10" %}

```powershell
irm https://unsloth.ai/install.ps1 | iex
```

{% endcode %}
{% endtab %}

{% tab title="Docker" %}
The [Unsloth Docker image](https://hub.docker.com/r/unsloth/unsloth) `unsloth/unsloth` is available on Docker. [Read the Docker guide.](https://unsloth.ai/docs/get-started/install/docker)
{% endtab %}

{% tab title="Homebrew" %}
Install Unsloth Desktop.

{% code collapsedlinecount="10" %}

```bash
brew install --cask unsloth
```

{% endcode %}

Update Unsloth Desktop.

{% code collapsedlinecount="10" %}

```bash
brew upgrade --cask unsloth
```

{% endcode %}
{% endtab %}

{% tab title="WinGet" %}
Install Unsloth Desktop.

{% code collapsedlinecount="10" %}

```powershell
winget install --id UnslothAI.Unsloth -e
```

{% endcode %}

Update Unsloth Desktop.

{% code collapsedlinecount="10" %}

```powershell
winget upgrade --id UnslothAI.Unsloth -e
```

{% endcode %}
{% endtab %}
{% endtabs %}
{% endstep %}

{% step %}
**Search and download Qwen4**

Go to [Unsloth Chat](https://unsloth.ai/docs/new/studio/chat.md) or the Model hub, search for `unsloth/Qwen4-35B-A3B-GGUF`, and download a quant from the [requirements table](#qwen4-35b-a3b-requirements).
{% endstep %}

{% step %}
**Run Qwen4**

Select the GGUF in **Chat**. Unsloth automatically chooses where to keep the engram. On Mac, you can also [use the text-only MLX quant](#run-qwen4-on-mac-with-mlx).
{% endstep %}

{% step %}
**Serve Qwen4 with Unsloth's API or via Desktop**

If you want an API server, use `unsloth run` or use Unsloth Desktop directly.

{% code overflow="wrap" collapsedlinecount="10" %}

```bash
unsloth run --model unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL
```

{% endcode %}
{% endstep %}

{% step %}
**Unsloth is now ready**

Chat with Qwen4 locally or via `unsloth start` . See the [Unsloth start guide](https://unsloth.ai/docs/integrations/unsloth-start.md).

<figure><img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2F1BsX4t32qLOQKC736Vcu%2FAllFour_grid.gif?alt=media&amp;token=f4000742-8d4e-4d9b-9cc0-e66e8334b8da" alt=""><figcaption></figcaption></figure>
{% endstep %}
{% endstepper %}

{% hint style="success" %}
**When the model does not fit in VRAM:** Unsloth keeps the MoEs in a GPU cache which gets 2x faster.

| VRAM          | Decode with `--moe-cache-mib` | Decode normally |
| ------------- | ----------------------------: | --------------: |
| 24 GB         |       **131-138 (2x faster)** |           69-72 |
| 16 GB         |                           127 |              70 |
| 8 GB          |                            95 |              53 |
| {% endhint %} |                               |                 |

#### Run Qwen4 in llama.cpp <a href="#run-qwen4-in-llama-cpp" id="run-qwen4-in-llama-cpp"></a>

{% stepper %}
{% step %}
**Install llama.cpp**

Qwen4 support is in mainline llama.cpp from [ggml-org/llama.cpp#33626](https://github.com/ggml-org/llama.cpp/pull/33626) onwards, so build the latest `master`. Use `-DGGML_CUDA=OFF` for CPU only or Apple Mac / Metal devices (Metal is on by default). See the [llama.cpp build guide](https://github.com/ggml-org/llama.cpp/blob/master/docs/build.md) for Windows and other GPU backends.

{% code overflow="wrap" collapsedlinecount="10" %}

```bash
apt-get update
apt-get install pciutils build-essential cmake curl libcurl4-openssl-dev -y
git clone https://github.com/ggml-org/llama.cpp
cmake llama.cpp -B llama.cpp/build \
    -DBUILD_SHARED_LIBS=OFF -DGGML_CUDA=ON
cmake --build llama.cpp/build --config Release -j --clean-first --target llama-cli llama-mtmd-cli llama-server llama-gguf-split
cp llama.cpp/build/bin/llama-* llama.cpp
```

{% endcode %}
{% endstep %}

{% step %}
**Run Qwen4**

`-hf` downloads the quant (both files) and the vision projector. `--load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU` reads the engram from SSD on demand.

Thinking mode (default):

{% code collapsedlinecount="10" %}

```bash
./llama.cpp/llama-server \
    -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL \
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0
```

{% endcode %}

Non-thinking mode:

{% code collapsedlinecount="10" %}

```bash
./llama.cpp/llama-server \
    -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL \
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    --reasoning off \
    --temp 0.7 --top-p 0.8 --top-k 20 --min-p 0.0 --presence-penalty 1.5
```

{% endcode %}

{% hint style="info" %}
When using smaller quants like UD-IQ1\_S, UD-IQ1\_M and UD-IQ2\_XXS, set `min_p=0.01` and use a `presence_penalty=1.5` - Unsloth auto does this. We found smaller quants to sometimes loop.
{% endhint %}
{% endstep %}

{% step %}
**Vision and manual downloads**

The vision projector ships as `mmproj-BF16.gguf`, `mmproj-F16.gguf` and `mmproj-F32.gguf`. See [the vision results](#vision) for lower-bit quants.

{% code collapsedlinecount="10" %}

```bash
pip install -U huggingface_hub
hf download unsloth/Qwen4-35B-A3B-GGUF \
    --include "UD-Q4_K_XL/*" "mmproj-BF16.gguf" \
    --local-dir unsloth/Qwen4-35B-A3B-GGUF

./llama.cpp/llama-server \
    --model unsloth/Qwen4-35B-A3B-GGUF/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf \
    --mmproj unsloth/Qwen4-35B-A3B-GGUF/mmproj-BF16.gguf \
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0
```

{% endcode %}
{% endstep %}
{% endstepper %}

#### MTP Speculative Decoding

We found **MTP to allow 1.3x faster decoding.** For speed on consumer devices (`UD-Q4_K_XL`, greedy, thinking off, decode tokens/s, mainline llama.cpp):

| Device              | No draft (code / prose) |      n-max 1 code |     n-max 1 prose |  n-max 3 code | n-max 3 prose |
| ------------------- | ----------------------: | ----------------: | ----------------: | ------------: | ------------: |
| RTX 5090 (32 GB)    |           174.9 / 168.6 | 224.0 (**1.28x**) | 205.3 (**1.22x**) | 221.2 (1.27x) | 174.9 (1.04x) |
| Mac M5 Max (128 GB) |             91.2 / 91.2 | 118.5 (**1.30x**) | 111.1 (**1.22x**) | 118.8 (1.30x) |  95.9 (1.05x) |
| RTX Spark (128 GB)  |             62.8 / 62.8 |  81.3 (**1.29x**) |  75.1 (**1.20x**) |  84.9 (1.35x) |  65.8 (1.05x) |

**Draft depth 2 is the recommended default** (`--spec-draft-n-max 2`) - we auto set that in Unsloth.

* **A100:** 216-219 tokens/s at depth 2 vs 195-196 at depth 1; at 8K context, 188 vs 175.
* **Mac M5 Max:** code **1.40x** at depth 2 vs 1.33x at depth 1; prose 1.21x vs 1.24x.
* Depth 3 and 4 were slower than depth 2.

Every Qwen4 GGUF includes the [MTP](https://unsloth.ai/docs/models/mtp.md) head, so there is **no separate MTP file** and no `-md` flag.

{% code collapsedlinecount="10" %}

```bash
./llama.cpp/llama-server \
    -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL \
    --spec-type draft-mtp --spec-draft-n-max 2 \
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0
```

{% endcode %}

The MTP head is one extra layer that shares the model's token embedding and output layer:

| Quants                       | MTP head precision | Head size |
| ---------------------------- | ------------------ | --------: |
| UD-IQ1\_S up to UD-Q3\_K\_XL | Q4\_K              |   0.49 GB |
| UD-IQ4 and UD-Q4 quants      | Q5\_K              |   0.59 GB |
| UD-Q5 quants                 | Q6\_K              |   0.71 GB |
| UD-Q6\_K, UD-Q6\_K\_XL       | Q8\_0              |   0.92 GB |
| UD-Q8\_K\_XL                 | BF16               |   1.72 GB |

For the acceptance rate, it's about 0.89 at `--spec-draft-n-max 1`, 0.68 at 2 and 0.48-0.51 at 3.

#### Engram Table Swaps

We made the last file of GGUFs the engram, and the [`engram/`](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/main/engram) folder has the same engrams at other precisions, so any quant can mix n match!

<details>

<summary>Click to reveal full engram breakdown table:</summary>

| File                                    | Table type |     Size | Relative RMSE vs BF16 | Mean KLD with UD-Q4\_K\_XL | Notes                                                 |
| --------------------------------------- | ---------- | -------: | --------------------: | -------------------------: | ----------------------------------------------------- |
| `Qwen4-35B-A3B-engram-BF16.gguf_file`   | BF16       | 40.96 GB |                     0 |                     0.0352 | lossless                                              |
| `Qwen4-35B-A3B-engram-Q8_0.gguf_file`   | Q8\_0      | 21.76 GB |                0.0053 |                     0.0352 | same table as in UD-Q6\_K, UD-Q6\_K\_XL, UD-Q8\_K\_XL |
| `Qwen4-35B-A3B-engram-Q5_1.gguf_file`   | Q5\_1      | 15.36 GB |                0.0377 |                     0.0358 | same table as in the UD-Q5 quants                     |
| `Qwen4-35B-A3B-engram-IQ4_NL.gguf_file` | IQ4\_NL    | 11.52 GB |                0.0758 |                     0.0375 | same table as in UD-IQ1\_S up to UD-Q4\_K\_XL         |

Mean KLD uses the same 11 evaluation sets as the quant tables.

</details>

![Mean KLD by download size and engram precision](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FGmGY50bHc5YAa0njDp9W%2Fqwen4-engram-kld-vs-size.png?alt=media)

We also checked KLD for each engram precision, compariong IQ4\_NL, Q5\_1, Q8\_0 and BF16 engrams on WikiText with 32K-token documents. A Q8\_0 table reduced mean KLD by about 6% on `UD-Q4_K_XL` and BF16 showed no improvement vs Q8\_0. Dropping `UD-Q8_K_XL` to IQ4\_NL raised mean KLD by 33%.

#### **Switching the engram in Unsloth**

We allow you to directly switch the engram in Unsloth as well!

<figure><img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FM9TPVdcnEdkYOrYnP2Rz%2Fimage.png?alt=media&amp;token=16a6dc3d-f5d1-4303-aec2-ba03baa4a1cc" alt=""><figcaption></figcaption></figure>

##### **Switch the engram with `--ple`**

In llama.cpp, use `--ple`. And download the engram you want for eg Q8\_0 for the UD-Q4\_K\_XL quant:

{% code expandable="true" collapsedlinecount="10" %}

```bash
hf download unsloth/Qwen4-35B-A3B-GGUF \
    --include "UD-Q4_K_XL/*" "engram/*Q8_0*" \
    --exclude "UD-Q4_K_XL/*-00002-of-00002.gguf" \
    --local-dir unsloth/Qwen4-35B-A3B-GGUF

./llama.cpp/llama-server \
    --model unsloth/Qwen4-35B-A3B-GGUF/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf \
    --ple Qwen4-35B-A3B-GGUF/engram/Qwen4-35B-A3B-engram-Q8_0.gguf_file \
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0
```

{% endcode %}

### MLX - Run on Mac

[**unsloth/Qwen4-35B-A3B-MLX-4bit**](https://huggingface.co/unsloth/Qwen4-35B-A3B-MLX-4bit) is a **34.0 GB** MLX 4-bit quant: routed experts and the engram tables in 4-bit (the experts' down projection in 5-bit), every other layer in 8-bit, and the MoE router kept in BF16. It is text only (no vision encoder and no MTP head).

{% code expandable="true" collapsedlinecount="10" %}

```python
from mlx_qwen4_moe import patch_qwen4_moe
patch_qwen4_moe()

from mlx_lm import load, generate
from mlx_lm.sample_utils import make_sampler

model, tokenizer = load("unsloth/Qwen4-35B-A3B-MLX-4bit")
messages = [{"role": "user", "content": "Give me a short introduction to large language models."}]
prompt = tokenizer.apply_chat_template(messages, add_generation_prompt=True, enable_thinking=True)
sampler = make_sampler(temp=1.0, top_p=0.95, top_k=20, min_p=0.0)
print(generate(model, tokenizer, prompt=prompt, max_tokens=4096, sampler=sampler, verbose=True))
```

{% endcode %}

**Speed on a MacBook Pro M5 Max** (128 GB, mlx 0.32.5, 128 generated tokens):

| Prompt length | Prefill (tokens/s) | Decode (tokens/s) | Peak memory |
| ------------: | -----------------: | ----------------: | ----------: |
|           512 |              2,711 |                75 |     35.0 GB |
|         4,096 |              3,977 |                69 |     36.2 GB |

#### MLX quantization analysis

<img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FRalqHdzHJFl6NUhMxjiR%2Fqwen4-mlx-kld-vs-gguf-r2.png?alt=media" alt="Mean KLD vs size for Unsloth MLX 4-bit and standard MLX 4-bit" width="563">

We compare Unsloth's MLX Dynamic 4-bit with a standard `mlx_lm.convert -q` conversion. All 21 Unsloth Dynamic GGUFs are shown for reference, with their MTP head excluded from file size. Our dynamic MLX 4-bit has **87% lower mean KLD** than a standard `mlx_lm.convert -q` 4-bit conversion and is on par with our UD3.1 GGUFs:

<details>

<summary>Click to reveal full MLX quant breakdown table:</summary>

| Model                              | Format |    Size |   Mean KLD | 99th pct KLD | Top-1 agreement | PPL vs BF16 |
| ---------------------------------- | ------ | ------: | ---------: | -----------: | --------------: | ----------: |
| **Unsloth MLX 4-bit**              | MLX    | 34.0 GB | **0.0432** |    **0.620** |      **92.80%** |  **+3.94%** |
| Standard `mlx_lm.convert -q` 4-bit | MLX    | 31.3 GB |     0.3356 |        3.316 |          79.44% |     +21.04% |
| GGUF UD-IQ4\_NL (reference)        | GGUF   | 32.5 GB |     0.0474 |        0.689 |          92.34% |      +3.83% |
| GGUF UD-Q4\_K\_S (reference)       | GGUF   | 33.6 GB |     0.0429 |        0.632 |          92.72% |      +3.56% |
| GGUF UD-Q4\_K\_M (reference)       | GGUF   | 34.6 GB |     0.0387 |        0.574 |          93.20% |      +3.59% |
| GGUF UD-Q4\_K\_XL (reference)      | GGUF   | 35.6 GB |     0.0375 |        0.543 |          93.20% |      +3.49% |

</details>

#### Qwen4 GGUF quantization benchmarks <a href="#quantization-benchmarks" id="quantization-benchmarks"></a>

Unsloth dynamic `UD-Q4_K_XL` scored 95.0% across GSM8K, MATH-500, CRUXEval-O and MMLU-Pro, compared with 95.3% for BF16. We tested 300 questions with four samples per question and thinking enabled.

{% columns %}
{% column width="50%" %}
![Overall accuracy vs GGUF download size](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FEx09H39PyyLNC6ESVJ6Z%2Fqwen4-accuracy-vs-size.png?alt=media)
{% endcolumn %}

{% column width="50%" %}
![Accuracy by benchmark vs GGUF download size](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FZNbwSNvnYVZngXWAGWRu%2Fqwen4-accuracy-per-benchmark-vs-size.png?alt=media)
{% endcolumn %}
{% endcolumns %}

For top-1% and KLD, we ran many benchmarks for all quants as well.

<img src="https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FxywviZDEPXkNThXieoQG%2Fqwen4-top1-vs-size.png?alt=media" alt="Top-1 agreement versus GGUF download size" width="563">

| Quant        | Accuracy | Top-1 agreement | Mean KLD | Prefill (tok/s) | Decode (tok/s) |
| ------------ | -------: | --------------: | -------: | --------------: | -------------: |
| `UD-IQ1_S`   |    89.6% |          80.10% |   0.3008 |           6,887 |          168.2 |
| `UD-IQ2_XS`  |    93.8% |          85.42% |   0.1616 |           6,647 |          162.4 |
| `UD-Q3_K_XL` |    94.0% |          91.39% |   0.0569 |           6,606 |          170.6 |
| `UD-IQ4_XS`  |    95.2% |          91.83% |   0.0532 |           6,148 |          172.3 |
| `UD-Q4_K_XL` |    95.0% |          93.20% |   0.0375 |           7,533 |          167.3 |
| `UD-Q6_K_XL` |    94.9% |          94.52% |   0.0247 |           7,119 |          167.9 |
| `UD-Q8_K_XL` |    94.8% |          95.49% |   0.0171 |           7,727 |          152.5 |

#### Quantization analysis

We did mean KLD across **11 evaluation sets** (Wikipedia, chat, code, math, agentic tool use, Chinese, Japanese, French, mixed web text, multilingual chat and 32K-token documents).

![Mean KLD vs GGUF download size](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FXZGhV47EU6H5cWpgYtID%2Fqwen4-kld-vs-size.png?alt=media) ![Top-1 agreement vs GGUF download size](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FxywviZDEPXkNThXieoQG%2Fqwen4-top1-vs-size.png?alt=media)

![Mean KLD vs GGUF size without the engram](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FD61HFcbMnjadLQDftcmt%2Fqwen4-kld-vs-size-no-engram.png?alt=media) ![Top-1 agreement vs GGUF size without the engram](https://3215535692-files.gitbook.io/~/files/v0/b/gitbook-x-prod.appspot.com/o/spaces%2FxhOjnexMCB3dmuQFQ2Zq%2Fuploads%2FkqeDrc96PPtGTo6pMQdJ%2Fqwen4-top1-vs-size-no-engram.png?alt=media)

The last two plots show KLD and top-1% without the engram (since it's on the SSD anyways). Speed was determined via llama-bench (`-fa on`, engram on CPU, 5 repeats) on one NVIDIA B200

<details>

<summary>Click for the full quant table</summary>

| Quant        | Engram table      | MoE total size | Download size | Weights with engram on disk | Mean KLD | Top-1 agreement | Accuracy (vs BF16) | pp4096 (t/s) | tg128 (t/s) |
| ------------ | ----------------- | -------------: | ------------: | --------------------------: | -------: | --------------: | -----------------: | -----------: | ----------: |
| UD-IQ1\_S    | IQ4\_NL / 11.5 GB |         7.6 GB |       21.3 GB |                      9.8 GB |   0.3008 |          80.10% |       89.6% (-5.8) |         6887 |       168.2 |
| UD-IQ1\_M    | IQ4\_NL / 11.5 GB |         8.6 GB |       22.3 GB |                     10.8 GB |   0.2458 |          81.99% |       93.4% (-1.9) |         6697 |       165.9 |
| UD-IQ2\_XXS  | IQ4\_NL / 11.5 GB |         9.5 GB |       23.4 GB |                     11.9 GB |   0.1935 |          84.00% |       93.6% (-1.8) |         6942 |       165.0 |
| UD-IQ2\_XS   | IQ4\_NL / 11.5 GB |        10.4 GB |       24.5 GB |                     13.0 GB |   0.1616 |          85.42% |       93.8% (-1.6) |         6647 |       162.4 |
| UD-IQ2\_S    | IQ4\_NL / 11.5 GB |        11.6 GB |       25.5 GB |                     14.0 GB |   0.1312 |          86.80% |       94.7% (-0.7) |         6431 |       157.3 |
| UD-IQ2\_M    | IQ4\_NL / 11.5 GB |        12.6 GB |       26.6 GB |                     15.1 GB |   0.1084 |          88.00% |       94.3% (-1.0) |         6511 |       156.9 |
| UD-Q2\_K\_XL | IQ4\_NL / 11.5 GB |        13.4 GB |       27.7 GB |                     16.2 GB |   0.0928 |          88.98% |       94.8% (-0.6) |         6588 |       159.0 |
| UD-IQ3\_XXS  | IQ4\_NL / 11.5 GB |        14.4 GB |       28.7 GB |                     17.2 GB |   0.0760 |          89.96% |       94.8% (-0.5) |         6881 |       163.1 |
| UD-IQ3\_S    | IQ4\_NL / 11.5 GB |        15.7 GB |       29.8 GB |                     18.3 GB |   0.0664 |          90.66% |       94.7% (-0.7) |         6561 |       168.0 |
| UD-Q3\_K\_XL | IQ4\_NL / 11.5 GB |        16.4 GB |       30.9 GB |                     19.4 GB |   0.0569 |          91.39% |       94.0% (-1.3) |         6606 |       170.6 |
| UD-IQ4\_XS   | IQ4\_NL / 11.5 GB |        17.7 GB |       32.0 GB |                     20.5 GB |   0.0532 |          91.83% |       95.2% (-0.1) |         6148 |       172.3 |
| UD-IQ4\_NL   | IQ4\_NL / 11.5 GB |        18.5 GB |       33.1 GB |                     21.6 GB |   0.0474 |          92.34% |       95.0% (-0.3) |         7075 |       171.8 |
| UD-Q4\_K\_S  | IQ4\_NL / 11.5 GB |        19.5 GB |       34.2 GB |                     22.7 GB |   0.0429 |          92.72% |       94.5% (-0.8) |         6159 |       171.4 |
| UD-Q4\_K\_M  | IQ4\_NL / 11.5 GB |        20.4 GB |       35.2 GB |                     23.7 GB |   0.0387 |          93.20% |       94.4% (-0.9) |         7450 |       169.7 |
| UD-Q4\_K\_XL | IQ4\_NL / 11.5 GB |        21.6 GB |       36.2 GB |                     24.7 GB |   0.0375 |          93.20% |       95.0% (-0.3) |         7533 |       167.3 |
| UD-Q5\_K\_S  | Q5\_1 / 15.4 GB   |        22.3 GB |       41.3 GB |                     25.9 GB |   0.0319 |          93.78% |        95.3% (0.0) |         6503 |       168.7 |
| UD-Q5\_K\_M  | Q5\_1 / 15.4 GB   |        23.8 GB |       42.4 GB |                     27.0 GB |   0.0292 |          94.00% |       95.2% (-0.2) |         6849 |       169.1 |
| UD-Q5\_K\_XL | Q5\_1 / 15.4 GB   |        24.4 GB |       43.2 GB |                     27.8 GB |   0.0278 |          94.20% |       95.0% (-0.3) |         6698 |       168.7 |
| UD-Q6\_K     | Q8\_0 / 21.8 GB   |        25.5 GB |       50.9 GB |                     29.2 GB |   0.0259 |          94.35% |        95.3% (0.0) |         6816 |       167.0 |
| UD-Q6\_K\_XL | Q8\_0 / 21.8 GB   |        26.6 GB |       52.2 GB |                     30.5 GB |   0.0247 |          94.52% |       94.9% (-0.4) |         7119 |       167.9 |
| UD-Q8\_K\_XL | Q8\_0 / 21.8 GB   |        34.6 GB |       62.3 GB |                     40.5 GB |   0.0171 |          95.49% |       94.8% (-0.5) |         7727 |       152.5 |

</details>

#### Tool Calling and long context Benchmarks

**Tool calling** tests are ran with BFCL v3 AST (200 items \* 2 samples, thinking on, official sampling) on an A100 80GB, compared with `UD-Q8_K_XL` paired by item (95% bootstrap CI).

<details>

<summary>Click for the full tool calling and long context analysis table</summary>

| Quant        | Score | vs UD-Q8\_K\_XL (points) | 95% CI        |
| ------------ | ----: | -----------------------: | ------------- |
| UD-IQ1\_S    | 0.818 |                 **-5.2** | \[-9.2, -1.8] |
| UD-IQ1\_M    | 0.840 |                     -3.0 | \[-6.5, +0.2] |
| UD-IQ2\_XXS  | 0.860 |                     -1.0 | \[-4.0, +2.0] |
| UD-IQ2\_XS   | 0.875 |                     +0.5 | \[-2.5, +3.8] |
| UD-IQ2\_S    | 0.873 |                     +0.2 | \[-2.2, +2.8] |
| UD-IQ2\_M    | 0.868 |                     -0.2 | \[-3.0, +2.5] |
| UD-Q2\_K\_XL | 0.873 |                     +0.2 | \[-2.5, +2.8] |
| UD-IQ3\_XXS  | 0.868 |                     -0.2 | \[-2.5, +1.8] |
| UD-IQ3\_S    | 0.863 |                     -0.8 | \[-3.0, +1.5] |
| UD-Q3\_K\_XL | 0.868 |                     -0.2 | \[-3.2, +2.8] |
| UD-IQ4\_XS   | 0.868 |                     -0.2 | \[-3.0, +2.2] |
| UD-IQ4\_NL   | 0.885 |                     +1.5 | \[-0.8, +4.0] |
| UD-Q4\_K\_XL | 0.863 |                     -0.8 | \[-4.0, +2.3] |
| UD-Q8\_K\_XL | 0.870 |                reference |               |

</details>

**Long context** is checked via a RULER-style set (needle retrieval and variable tracking, thinking off, greedy) at 32K, 64K and 128K. `UD-Q8_K_XL` scores 1.000 at all three lengths.

`UD-Q3_K_XL`, `UD-IQ4_XS` and `UD-Q4_K_XL` also score 1.000 at all three lengths, and every other quant tested at 128K scores 0.980 to 1.000. Only `UD-IQ1_S` is clearly lower when pooled over lengths (0.983, -1.7 points \[-3.9, -0.1])

#### Vision benchmarks

We tested 300 items (100 ChartQA relaxed accuracy, 100 DocVQA ANLS, 100 TextVQA VQA accuracy), greedy, thinking off, `mmproj-BF16`, on an A100 80GB:

<details>

<summary>Click for the full vision analysis table</summary>

| Quant        | Score | ChartQA | DocVQA | TextVQA | vs UD-Q8\_K\_XL (points) | 95% CI        |
| ------------ | ----: | ------: | -----: | ------: | -----------------------: | ------------- |
| UD-Q4\_K\_M  | 0.880 |   0.840 |  0.953 |   0.848 |                     +0.8 | \[-1.2, +2.8] |
| UD-Q4\_K\_XL | 0.880 |   0.850 |  0.942 |   0.848 |                     +0.7 | \[-1.6, +3.1] |
| UD-Q5\_K\_S  | 0.877 |   0.830 |  0.952 |   0.848 |                     +0.4 | \[-1.7, +2.5] |
| UD-Q5\_K\_M  | 0.888 |   0.840 |  0.968 |   0.855 |                     +1.5 | \[-0.5, +3.7] |
| UD-Q5\_K\_XL | 0.868 |   0.830 |  0.939 |   0.835 |                     -0.4 | \[-2.9, +2.0] |
| UD-Q6\_K     | 0.883 |   0.850 |  0.954 |   0.844 |                     +1.0 | \[-1.1, +3.1] |
| UD-Q6\_K\_XL | 0.874 |   0.830 |  0.933 |   0.859 |                     +0.2 | \[-1.9, +2.2] |
| UD-Q8\_K\_XL | 0.873 |   0.830 |  0.947 |   0.841 |                reference |               |

</details>

#### Official Qwen4 benchmarks

These are Qwen's official benchmarks, separate from the GGUF quantization tests above.

<figure><img src="https://content.gitbook.com/content/xhOjnexMCB3dmuQFQ2Zq/blobs/L1Dq9mZ0L4mKS1U691oz/qwen4-35b-a3b-official-benchmarks.png" alt="" width="563"><figcaption><p>Source scores and evaluation notes are in the <a href="https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF#benchmark-results">Qwen4 benchmark results</a>.</p></figcaption></figure>

| Benchmark           | Qwen4-35B-A3B | Qwen3.8-Flash-Next | Qwen3.8-27B | Inkling2 Mini |
| ------------------- | ------------: | -----------------: | ----------: | ------------: |
| Terminal Bench 4.1  |      **21.2** |               24.2 |         5.6 |           5.6 |
| DeepSWE v1.1        |      **61.8** |               58.7 |        42.2 |          48.2 |
| FrontierCode-AA 2.0 |      **16.1** |               27.1 |        14.9 |          15.1 |
| NL2Repo             |      **51.7** |               48.1 |        42.3 |          41.8 |
| APEX Agents v1.1    |      **59.0** |               61.0 |        47.5 |          50.9 |

<details>

<summary>Show more benchmarks</summary>

| Benchmark                | Qwen4-35B-A3B | Qwen3.8-Flash-Next | Qwen3.8-27B | Inkling2 Mini |
| ------------------------ | ------------: | -----------------: | ----------: | ------------: |
| Work360                  |      **42.9** |               43.7 |        37.1 |          30.4 |
| AA-Briefcase v1.1 (Elo)  |      **1486** |               1567 |        1391 |          1263 |
| AutomationBench-AA       |      **57.9** |               55.9 |        48.2 |          41.8 |
| HealthBench Professional |      **47.4** |               34.8 |        29.8 |          45.7 |
| GPQA                     |      **86.9** |               91.7 |        89.2 |          86.9 |
| Chartography             |      **27.8** |               24.6 |        27.8 |          22.1 |
| VideoIndex               |      **52.9** |               51.4 |        51.9 |          44.0 |

</details>

### About Qwen4-35B-A3B <a href="#about-qwen4-35b-a3b" id="about-qwen4-35b-a3b"></a>

Released December 4, 2026 under Apache 2.0.

* **Architecture:** 40 layers arranged in 10 blocks (3 Gated DeltaNet linear-attention layers + 1 Qwen Sparse Attention layer), each followed by MoE. Hidden size: 2,048; vocabulary: 248,320 tokens.
* **MoE:** 256 experts, with 8 routed and 1 shared active; expert intermediate size of 512.
* **Parameters:** 35B total (3B active), plus a 20B n-gram embedding (10M bigram/trigram entries at layer 2) and a 2B multi-step MTP module.
* **Context & inputs:** 1,048,576-token native context; supports text, images, and video.
* **Long video:** Qwen recommends setting `longest_edge` to `469762048` in `video_preprocessor_config.json` to support approximately 224K video tokens for hour-long videos.


---

# Agent Instructions
This documentation is published with GitBook. GitBook is the documentation platform designed so that both humans and AI agents can read, navigate, and reason over technical content effectively. Learn more at gitbook.com.

## Querying This Documentation
If you need additional information that is not directly available in this page, you can query the documentation by asking a question.

Perform an HTTP GET request on the following URL with the `ask` and `goal` query parameters:

```
GET https://unsloth.ai/docs/models/qwen4.md?ask=<question>&goal=<user_goal>
```

`ask` is the immediate question: it should be specific, self-contained, and written in natural language.
`goal` is what the user is ultimately trying to achieve, the reason they need the answer. Sharing it helps GitBook give you a better, more relevant answer. A goal is most helpful when it describes the outcome the user wants rather than restating the question. For example, with `ask=how do I create an API token`, a goal like `automate deployments from our CI pipeline` lets GitBook tailor the answer to that use case.

The response will contain a direct answer to the question and relevant excerpts and sources from the documentation.

Use this mechanism when the answer is not explicitly present in the current page, you need clarification or additional context, or you want to retrieve related documentation sections.
