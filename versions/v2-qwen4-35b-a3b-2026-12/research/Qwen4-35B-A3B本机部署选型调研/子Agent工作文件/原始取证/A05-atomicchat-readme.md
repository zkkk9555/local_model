---
base_model: Qwen/Qwen4-35B-A3B
base_model_relation: quantized
quantized_by: AtomicChat
license: apache-2.0
library_name: gguf
pipeline_tag: image-text-to-text
tags:
- gguf
- llama-cpp
- atomic-chat
- qwen4
- moe
- multimodal
- imatrix
---

# Read our guide: [How to Run Qwen4-35B-A3B Locally](https://atomic.chat/blog/guides/how-to-run-qwen-4-35b-locally?utm_source=huggingface&utm_medium=referral&utm_campaign=hf_qwen4_35b_a3b&utm_content=h1_guide)
<div>
  <p style="margin: 0 0 0px 0; margin-top: 0px;">
    <em>Atomic Dynamic GGUFs of Qwen’s text-and-vision model, built from the original weights. Each GGUF build includes the n-gram lookup table and Qwen’s multi-token prediction head.</em>
  </p>
  <div style="display: flex; gap: 8px; align-items: center; margin-top: 10px; margin-bottom: 10px;">
    <a href="https://atomic.chat/?utm_source=huggingface&utm_medium=referral&utm_campaign=hf_qwen4_35b_a3b&utm_content=btn_atomic"><img src="https://huggingface.co/AtomicChat/Qwen3.8-27B-GGUF/resolve/main/btn_atomic.png" width="162" alt="Atomic Chat"></a>
    <a href="https://discord.gg/8wGSsvmg4V"><img src="https://huggingface.co/AtomicChat/Qwen3.8-27B-GGUF/resolve/main/btn_discord.png" width="119" alt="Discord"></a>
    <a href="https://github.com/AtomicBot-ai/Atomic-Chat"><img src="https://huggingface.co/AtomicChat/Qwen3.8-27B-GGUF/resolve/main/btn_github.png" width="115" alt="GitHub"></a>
    <a href="https://x.com/atomic_chat_hq"><img src="https://huggingface.co/AtomicChat/Qwen3.8-27B-GGUF/resolve/main/btn_x.png" width="108" alt="X"></a>
  </div>
  <ul style="margin: 0;">
    <li>llama.cpp can read the Qwen4 n-gram table from your SSD as it needs it. Our 24.23 GB AD-IQ2_XS ran under an 8 GB RAM limit on a Linux CPU. <a href="#run-the-2-bit-ggufs-with-8-12-or-16-gb-of-ram">Hardware and launch settings</a></li>
    <li><a href="https://atomic.chat/?utm_source=huggingface&amp;utm_medium=referral&amp;utm_campaign=hf_qwen4_35b_a3b&amp;utm_content=bullet_app">Atomic Chat</a> is the best way to run it locally. It also runs in llama.cpp.</li>
    <li>For mlx-vlm on Apple Silicon, get the <a href="https://huggingface.co/AtomicChat/Qwen4-35B-A3B-MLX-AD-4bit">MLX 4-bit release</a>. The <a href="https://huggingface.co/AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF">Uncensored GGUFs</a> and the rest of the <a href="https://huggingface.co/collections/AtomicChat/qwen-4-35b-a3b-6b1266868eebb7a64cd95391">Qwen4 collection</a> are separate repos.</li>
    <li>Or run Qwen4-35B-A3B Uncensored <a href="https://aimlapi.com/lp/qwen4-35b-a3b-uncensored?utm_source=huggingface&amp;utm_medium=referral&amp;utm_campaign=hf_qwen4_35b_a3b&amp;utm_content=bullet_api">via API</a>.</li>
  </ul>
</div>

<a href="https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/assets/tram-in-atomic.mp4"><img width="900" alt="Qwen4-35B-A3B builds a 3D Shanghai tram street in Atomic Chat" src="https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/assets/tram-in-atomic.gif"></a>

**A 1930s Shanghai tram street.** Qwen wrote the street as Python geometry and our renderer added the camera and light. The 3D viewer is [tram-3d.html](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/blob/main/assets/tram-3d.html). Download it and open it in a browser.

<details>
<summary>The prompt we used</summary>

**Tram street, Python.** Create a beautifully art-directed sunny 1930s Shanghai tram-street miniature as a photogenic, intricately detailed collectible stop-motion set. A handsome large historic coral red tram is the foreground hero, 6 units long along X, its near side at negative Y, cream roof and trim, 6 tall glazed windows with dividers, visible faces, round lamps, wheels on rails, pantograph and suspended wire. Arrange 3 narrow, distinct two-storey shophouses behind it: a pale butter Art Deco shopfront with stepped parapet, a peach brick building with earthen tiled roof, and a mint corner cafe with striped awning. Repeated windows on the viewer-facing wall need inset dark teal panes plus bright mullions, doors, pots, ornamental cornices or shutters. Foreground blue-gray cobblestones, little puddles, rounded leafy trees, benches, tiny people, no gloomy shadows. Make a charming rich sunlit scene with variety and a readable composition. Animate the tram slowly gliding along rails in a seamless loop. Write a complete Python function scene(t), t in [0,1). The renderer provides these already-defined primitives; call them directly: box(x,y,z,dx,dy,dz,color,angle=0) for a centered block with full dimensions, rotated about vertical z by angle DEGREES; cyl(x,y,z,r,h,color,n=32) for a centered vertical cylinder; cone(x,y,z,r_bottom,r_top,h,color,n=32) for a centered tapered tower or roof; ball(x,y,z,rx,ry,rz,color) ellipsoid radii; rod(x1,y1,z1,x2,y2,z2,r,color) round beam connecting two endpoints; tri(a,b,c,color) triangle where a,b,c are xyz tuples. Colors are '#RRGGBB'. import math and random only. Everything else is supplied by the renderer. Coordinates Z up, X right, Y away. Camera is near (13,-20,14) looking toward (0,0,2), showing fronts at negative Y. Frame covers approximately x -8 to 8 and y -5 to 5 at ground level. Miniature should fill the frame. Real shadows and a pale warm background are supplied. Use bright warm colors and carefully layer the objects in xyz depth. No text, no labels or generated images, only geometry. Write approx 60-90 lines of compact Python and finish the function in under 2500 output tokens. No explanatory text, no def render, no window, no file IO. Keep positions, pole thickness and objects physically sensible.

</details>

---

# Qwen4-35B-A3B GGUF

**We ran a 24.23 GB Qwen4 file under an 8 GB Linux RAM limit.** With a local SSD, `AD-IQ2_XS` generated **8.26 tokens/s** on a 16-thread EPYC. The same file reached **77.40 tokens/s** on a physical M4 Max using its full 48 GiB of unified memory. In the Linux run, llama.cpp could read individual n-gram rows and expert weights from the SSD as it needed them. [Hardware and launch settings](#run-the-2-bit-ggufs-with-8-12-or-16-gb-of-ram)

![AD-IQ2_XS has 12.71 GB outside the lookup table and 11.52 GB in it. AD-IQ2-Quality has 17.64 GB outside and 5.76 GB in it.](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/assets/iq2-weight-layout.png)

## Choose a GGUF

**Start with AD-Q4-Quality if you can accommodate the 36.23 GB file.** It matched BF16’s next token on **92.76%** of held-out text positions. At around 23 GB there are two useful choices. The IQ2-Quality builds spend more bytes on the experts. IQ2_XS leaves more of the file in a lookup table that llama.cpp can page from SSD.

| What you want to run | Download | On disk | Same next token as BF16 |
|---|---|---:|---:|
| General text, tools and vision | [AD-Q4-Quality](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4-Quality.gguf?download=true) | 36.23 GB | 92.76% |
| Closest match to BF16 among our 23–24 GB files | [AD-IQ2-Quality-v3](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/tree/main/split-ple/AD-IQ2-Quality-v3) | 23.39 GB | 85.75% |
| Smaller download at the UD-IQ1_S size | [AD-IQ1-Quality-v4](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/tree/main/split-ple/AD-IQ1-Quality-v4) | 21.27 GB | 81.36% |
| IQ1 as a single file | [AD-IQ1-Quality](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ1-Quality.gguf?download=true) | 21.27 GB | 80.04% |
| The tested 8, 12 and 16 GB Linux preset | [AD-IQ2_XS](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ2_XS.gguf?download=true) | 24.23 GB | 79.83% |
| Higher fidelity with a larger download | AD-Q6-Quality · [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q6-Quality/Qwen4-35B-A3B-AD-Q6-Quality-00001-of-00002.gguf?download=true) / [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q6-Quality/Qwen4-35B-A3B-AD-Q6-Quality-00002-of-00002.gguf?download=true) | 52.18 GB | 94.86% |
| Q6 as a single file | [AD-Q6_K](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q6_K.gguf?download=true) | 54.14 GB | 94.22% |

Sizes are decimal GB for the complete GGUF. Allow additional memory for the context and runtime buffers.

<!-- release-files:start -->
### Separate model weights and PLE

Shard 1 holds the model weights. Shard 2 contains only the lookup tensor, `per_layer_token_embd.weight`. Download both files for the same quant into one folder, keep the filenames, and pass shard 1 to a Qwen4-compatible llama.cpp build. Both files are required for this command.

| Quant | Model weights | PLE table |
|---|---|---|
| AD-IQ2-Quality-v3 | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2-Quality-v3/Qwen4-35B-A3B-AD-IQ2-Quality-v3-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2-Quality-v3/Qwen4-35B-A3B-AD-IQ2-Quality-v3-00002-of-00002.gguf?download=true) |
| AD-IQ1-Quality-v3 | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v3/Qwen4-35B-A3B-AD-IQ1-Quality-v3-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v3/Qwen4-35B-A3B-AD-IQ1-Quality-v3-00002-of-00002.gguf?download=true) |
| AD-IQ1-Quality-v4 | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v4/Qwen4-35B-A3B-AD-IQ1-Quality-v4-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v4/Qwen4-35B-A3B-AD-IQ1-Quality-v4-00002-of-00002.gguf?download=true) |
| AD-IQ1-PLE4-Mixed-v1 | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-PLE4-Mixed-v1/Qwen4-35B-A3B-AD-IQ1-PLE4-Mixed-v1-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-PLE4-Mixed-v1/Qwen4-35B-A3B-AD-IQ1-PLE4-Mixed-v1-00002-of-00002.gguf?download=true) |
| AD-IQ2-PLE4-Mixed-v1 | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2-PLE4-Mixed-v1/Qwen4-35B-A3B-AD-IQ2-PLE4-Mixed-v1-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2-PLE4-Mixed-v1/Qwen4-35B-A3B-AD-IQ2-PLE4-Mixed-v1-00002-of-00002.gguf?download=true) |
| AD-IQ2_XS | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2_XS/Qwen4-35B-A3B-AD-IQ2_XS-PLE-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2_XS/Qwen4-35B-A3B-AD-IQ2_XS-PLE-00002-of-00002.gguf?download=true) |
| AD-Q4-Quality | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q4-Quality/Qwen4-35B-A3B-AD-Q4-Quality-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q4-Quality/Qwen4-35B-A3B-AD-Q4-Quality-00002-of-00002.gguf?download=true) |
| AD-Q5-Quality | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q5-Quality/Qwen4-35B-A3B-AD-Q5-Quality-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q5-Quality/Qwen4-35B-A3B-AD-Q5-Quality-00002-of-00002.gguf?download=true) |
| AD-Q6-Quality | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q6-Quality/Qwen4-35B-A3B-AD-Q6-Quality-00001-of-00002.gguf?download=true) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q6-Quality/Qwen4-35B-A3B-AD-Q6-Quality-00002-of-00002.gguf?download=true) |
| Q8_0 | [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf) | [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-Q8_0-00002-of-00002.gguf) |

```sh
llama-cli -m ./Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf -p "Hello"
```

### Available downloads

<details>
<summary>All GGUF files, sizes and neutral-text measurements</summary>

| GGUF download | On disk (GB) | Mean KL ↓ | 99th-percentile KL ↓ | Same top-1 ↑ |
|---|---:|---:|---:|---:|
| AD-IQ2-Quality-v3 · [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2-Quality-v3/Qwen4-35B-A3B-AD-IQ2-Quality-v3-00001-of-00002.gguf?download=true) / [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ2-Quality-v3/Qwen4-35B-A3B-AD-IQ2-Quality-v3-00002-of-00002.gguf?download=true) | 23.39 | 0.15727 | 1.84427 | 85.75% |
| AD-IQ1-Quality-v3 · [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v3/Qwen4-35B-A3B-AD-IQ1-Quality-v3-00001-of-00002.gguf?download=true) / [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v3/Qwen4-35B-A3B-AD-IQ1-Quality-v3-00002-of-00002.gguf?download=true) | 21.27 | 0.27802 | 2.90846 | 81.26% |
| AD-IQ1-Quality-v4 · [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v4/Qwen4-35B-A3B-AD-IQ1-Quality-v4-00001-of-00002.gguf?download=true) / [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-IQ1-Quality-v4/Qwen4-35B-A3B-AD-IQ1-Quality-v4-00002-of-00002.gguf?download=true) | 21.27 | 0.27401 | 2.86919 | 81.36% |
| BF16 · [1](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-BF16-00001-of-00003.gguf?download=true) / [2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-BF16-00002-of-00003.gguf?download=true) / [3](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-BF16-00003-of-00003.gguf?download=true) | 112.81 | Reference | Reference | Reference |
| Q8_0 · [1](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-Q8_0-00001-of-00002.gguf?download=true) / [2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-Q8_0-00002-of-00002.gguf?download=true) | 59.99 | 0.02451 | 0.30347 | 94.36% |
| [AD-Q6_K](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q6_K.gguf?download=true) | 54.14 | 0.02580 | 0.31549 | 94.22% |
| AD-Q5-Quality · [weights](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q5-Quality/Qwen4-35B-A3B-AD-Q5-Quality-00001-of-00002.gguf?download=true) / [PLE](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/split-ple/AD-Q5-Quality/Qwen4-35B-A3B-AD-Q5-Quality-00002-of-00002.gguf?download=true) | 43.18 | 0.02766 | 0.33920 | 94.07% |
| [AD-Q5_K_M](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q5_K_M.gguf?download=true) | 43.65 | 0.03071 | 0.37609 | 93.64% |
| [AD-Q4_K_M-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4_K_M-v2.gguf?download=true) | 38.58 | 0.03609 | 0.43464 | 93.14% |
| [AD-Q4_K_M](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4_K_M.gguf?download=true) | 38.58 | 0.04247 | 0.50581 | 92.59% |
| [AD-Q4-Quality](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4-Quality.gguf?download=true) | 36.23 | 0.04030 | 0.48498 | 92.76% |
| [AD-Q4_K_M-Compact-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4_K_M-Compact-v2.gguf?download=true) | 36.02 | 0.04337 | 0.51814 | 92.47% |
| [AD-Q4_K_M-Compact](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4_K_M-Compact.gguf?download=true) | 36.02 | 0.04488 | 0.54569 | 92.28% |
| [AD-IQ4_XS-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ4_XS-v2.gguf?download=true) | 35.43 | 0.04576 | 0.54333 | 92.29% |
| [AD-IQ4_XS](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ4_XS.gguf?download=true) | 35.43 | 0.05317 | 0.62376 | 91.76% |
| [AD-IQ3_S](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ3_S.gguf?download=true) | 31.09 | 0.09126 | 1.05255 | 89.16% |
| [AD-IQ2_XS](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ2_XS.gguf?download=true) | 24.23 | 0.32003 | 3.21053 | 79.83% |
| [AD-IQ2-Quality](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ2-Quality.gguf?download=true) | 23.40 | 0.17619 | 1.93536 | 84.69% |
| [AD-IQ2-Quality-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ2-Quality-v2.gguf?download=true) | 23.39 | 0.16329 | 1.89763 | 85.48% |
| [AD-IQ2_XXS-Text](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ2_XXS-Text.gguf?download=true) | 23.14 | 0.40422 | 3.83616 | 77.28% |
| [AD-IQ2_XXS](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ2_XXS.gguf?download=true) | 23.14 | 0.41501 | 3.90123 | 77.02% |
| [AD-IQ1-Quality](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ1-Quality.gguf?download=true) | 21.27 | 0.31650 | 3.19129 | 80.04% |

The retired stock Q4_K_M, Q5_K_M and Q6_K builds are retained as measurement controls below.

| Historical control | On disk (GB) | Mean KL ↓ | 99th-percentile KL ↓ | Same top-1 ↑ |
|---|---:|---:|---:|
| Q6_K (baseline) | 51.31 | 0.03645 | 0.43555 | 93.03% |
| Q5_K_M (baseline) | 41.02 | 0.05909 | 0.67656 | 91.14% |
| Q4_K_M (baseline) | 36.08 | 0.12243 | 1.36148 | 87.30% |

AD-IQ2_XXS-Text is an experimental MTP-off build. It passed three of four functional checks. For the original 23.14 GB layout with all four checks passed, choose AD-IQ2_XXS. [Text build measurements](presets/linux-8gb/results-iq2-xxs-text.json)

For Q8_0 and BF16, download every part into the same directory and pass part 1 to llama.cpp. Both vision projectors work with all variants. [BF16 projector, 903 MB](mmproj-Qwen4-35B-A3B-BF16.gguf) · [F16 projector, 899 MB](mmproj-Qwen4-35B-A3B-F16.gguf)

</details>
<!-- release-files:end -->

## Run with llama.cpp

Use the Hugging Face CLI and a llama.cpp build with Qwen4 support. The following starts a local chat server at `http://localhost:8080`. Change `label` to `AD-IQ2-Quality-v2` for the smaller quality build. [Tested llama.cpp revision](https://github.com/ggml-org/llama.cpp/commit/72a780e6a6b5e64aee96379f67765760003d7948)

```sh
repo=AtomicChat/Qwen4-35B-A3B-GGUF
label=AD-Q4-Quality
file="Qwen4-35B-A3B-${label}.gguf"
hf download "$repo" "$file" --local-dir ./weights
llama-server -m "./weights/$file" --jinja -c 4096
```

**Images.** Download the projector into `./weights` and add `--mmproj ./weights/mmproj-Qwen4-35B-A3B-BF16.gguf` to the server command. Both Quality builds passed the text, tool-call and two image-color checks. [Download the BF16 projector](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/mmproj-Qwen4-35B-A3B-BF16.gguf?download=true)

### Hermes, Pi and OpenCode

All three clients completed a streamed tool call and returned the requested file contents with AD-IQ4_XS, Atomic Core 0.7.4 and a patched Atomic Engine on one A100 at 65,536 context. The guide includes working client configs. [Connect Hermes, Pi or OpenCode](clients/README.md)

## Run the 2-bit GGUFs with 8, 12 or 16 GB of RAM

Each of Qwen4’s 40 main layers selects eight of 256 routed experts per token. Its n-gram lookup table works differently. Recent tokens select just a few rows. With a memory-mapped GGUF and lazy lookup, Linux can read those rows from SSD and reuse pages in RAM. The low-memory preset also reads ahead the three weight matrices for each selected expert.

On **AD-IQ2_XS**, a lookup under the 8 GB cap left only **1.45 MB** of the 11.52 GB table in RAM. Its other 12.71 GB still exceeded the cap, so Linux also paged expert weights. At 12 GB, **8,198 of the 10,240 main experts** had all three matrices resident after a lookup and generation. At 16 GB, a separate run kept every weight outside the table resident and peaked at **13.51 GB** for the whole cgroup. [12 GB page residency](presets/linux-8gb/results-expert-residency-12gb.json) · [16 GB locked-weight test](presets/linux-8gb/results-full-nonple-16gb.json)

| AD-IQ2_XS hardware | Decode speed | Conditions |
|---|---:|---|
| [Linux CPU, 8 GB limit](docs/low-memory.md#8-gb-ram) | 8.26 tok/s | 16-thread EPYC 7J13, local SSD, swap off |
| [Linux CPU, 12 GB limit](docs/low-memory.md#12-gb-ram) | 10.89 tok/s | Same host and preset |
| [Linux CPU, 16 GB limit](docs/low-memory.md#16-gb-ram) | 12.01 tok/s | Median of two cold launches |
| Apple M4 Max, 48 GiB unified memory | 77.40 tok/s | Metal, full memory pool, median of three requests |
| NVIDIA A100, 80 GB VRAM | 95.18 tok/s | CUDA with separate host RAM, median of three launches |

Each run included a 520-token lookup followed by a 44-token prompt with a 48-token answer. The Linux limits cover the server and file cache on a larger machine. Performance on a physical 8 GB laptop or Android phone is still unmeasured. Use the low-memory launcher for the Linux results above. [Setup and commands for 8, 12 and 16 GB](docs/low-memory.md#download-and-build-once) · [Metal results](presets/hardware/results-m4-max.json) · [CUDA results](presets/hardware/results-a100.json)

## Measured quality

We ran each pair on the same tokens against the BF16 conversion. **Mean KL** measures how far the predicted token probabilities move from BF16. **Top-1** counts positions where both models pick the same next token. The complete Q4-Quality, IQ2-Quality-v2 and IQ1-Quality files are 8.43 MB, 3.45 MB and 1.15 MB smaller than their respective Unsloth controls. [Download the nine comparisons as CSV](benchmarks/size-matched/quality-comparison.csv) for exact bytes, mean KL, top-1 agreement and perplexity.

![Mean KL is lower in all nine comparisons of Q4-Quality, IQ2-Quality-v2 and IQ1-Quality against size-matched Unsloth files. Unsloth leads Q4 agent-dialogue top-1 by 0.024 percentage points.](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/assets/quality-at-matched-sizes.png)

**Q4 and the original IQ2-Quality release**

| Pair | Held-out set | Atomic mean KL ↓ | Unsloth mean KL ↓ | Atomic top-1 ↑ | Unsloth top-1 ↑ |
|---|---|---:|---:|---:|---:|
| Q4 | Multilingual text | 0.040302 | 0.041941 | 92.761% | 92.525% |
| Q4 | Code | 0.033095 | 0.033905 | 94.402% | 94.135% |
| Q4 | Agent dialogues | 0.009903 | 0.010502 | 97.880% | 97.904% |
| IQ2 | Multilingual text | 0.176190 | 0.248983 | 84.692% | 81.450% |
| IQ2 | Code | 0.137746 | 0.182868 | 88.246% | 86.058% |

IQ2-Quality cut mean KL by **29.2% on multilingual text** and **24.7% on code**. On the observed next tokens, Unsloth IQ2 had lower perplexity on both sets (5.35 vs. 6.04 on text and 3.85 vs. 4.21 on code). Q4-Quality had lower mean KL on all three sets. On agent dialogues, Unsloth chose BF16’s top token 0.024 percentage points more often. Each JSON includes the exact file sizes, hashes, per-set metrics and paired confidence intervals. [Q4 measurements](benchmarks/size-matched/AD-Q4-Quality.json) · [IQ2 measurements](benchmarks/size-matched/AD-IQ2-Quality.json) · [Unsloth revision](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/85a51187d937d87d799be9a10fa30732ee31432c)

### IQ1-Quality and IQ2-Quality-v2

At 21.27 GB, IQ1-Quality is 1.15 MB smaller than both UD-IQ1_S shards combined. Its routed expert tensors use mixed precision, including 13 IQ1_S tensors across the main layers. IQ2-Quality-v2 is 3.45 MB smaller than UD-IQ2_XXS and 2.10 MB smaller than our original IQ2-Quality. We changed precision on 19 routed expert tensors and refitted the projections that read the n-gram table. Both files include the full table and the MTP head.

| GGUF | Evaluation set | Mean KL, Atomic / Unsloth ↓ | BF16 top-1, Atomic / Unsloth ↑ |
|---|---|---:|---:|
| AD-IQ1-Quality | Multilingual text | 0.316496 / 0.400884 | 80.043% / 76.477% |
| AD-IQ1-Quality | Code | 0.250898 / 0.285909 | 84.643% / 82.650% |
| AD-IQ1-Quality | Agent dialogues | 0.043014 / 0.059933 | 95.641% / 94.909% |
| AD-IQ2-Quality-v2 | Multilingual text | 0.163285 / 0.248983 | 85.478% / 81.450% |
| AD-IQ2-Quality-v2 | Code | 0.125899 / 0.182868 | 88.566% / 86.058% |
| AD-IQ2-Quality-v2 | Agent dialogues | 0.026056 / 0.038201 | 96.579% / 95.922% |

Both new builds had lower mean KL and higher top-1 agreement than their respective Unsloth controls on all three sets. Unsloth had lower observed-token perplexity in five of the six comparisons. On agent dialogues, IQ1-Quality scored 1.402 versus 1.412 for UD-IQ1_S. Relative to our first IQ2-Quality, v2 cut mean KL by 7.3% on text and 8.6% on code. On agent dialogues, the paired 95% interval for the change in mean KL included zero. Both passed chat, tool calling and two vision prompts. [IQ1 results and hash](benchmarks/size-matched/AD-IQ1-Quality.json) · [IQ2 v2 results and hash](benchmarks/size-matched/AD-IQ2-Quality-v2.json)

The lookup table occupies 5.76 GB in both new files. IQ1-Quality has 15.51 GB outside the table and IQ2-Quality-v2 has 17.63 GB. The 8 GB throughput measurements on this page apply to the original AD-IQ2_XS.

### AD-IQ1-Quality-v4

Starting with AtomicChat v3, we refitted the block scales in all 40 routed expert down projections using the quantized gate and up activations and BF16 expert outputs. Both required shards total 21,271,187,936 bytes.

| Set | Mean KL ↓ (this / v3 / Unsloth) | Top-1 % ↑ (this / v3 / Unsloth) | Perplexity ↓ (this / v3 / Unsloth) |
|---|---:|---:|---:|
| Multilingual text | 0.27401 / 0.27802 / 0.40088 | 81.36 / 81.26 / 76.48 | 6.193 / 6.247 / 5.696 |
| Code | 0.21901 / 0.22035 / 0.28591 | 85.48 / 85.41 / 82.65 | 4.310 / 4.334 / 4.016 |
| Long-context text | 0.30335 / 0.30487 / 0.43506 | 78.28 / 78.20 / 73.69 | 9.515 / 9.606 / 8.591 |

On the same 48 GSM8K test questions, this build, v3 and Unsloth scored **47 / 47 / 43** respectively. We used greedy decoding, thinking disabled, a 512-token answer limit and exact numeric matching. This small panel complements the distribution metrics. Chat, tool calling and both vision checks passed. The two exact-answer MTP checks passed with drafting on and off. [Measurements, paired intervals, hashes and sample indices](benchmarks/size-matched/AD-IQ1-Quality-v4.json)

### AD-IQ1-PLE4-Mixed-v1

This GGUF is derived from [Unsloth UD-IQ1_S](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/85a51187d937d87d799be9a10fa30732ee31432c). We moved the three MTP expert projections from Q4_K to Q3_K and used the recovered bytes to raise target-model tensor precision.

The required pair occupies 21,270,892,832 bytes versus 21,272,334,624 bytes for the pinned Unsloth pair. The table shows this build / Unsloth / AtomicChat IQ1-Quality-v4.

| Evaluation set | Mean KL to BF16 ↓ | Observed-token perplexity ↓ | BF16 top-1 agreement % ↑ |
|---|---:|---:|---:|
| Multilingual text | 0.39089 / 0.40088 / 0.27401 | 5.6467 / 5.6964 / 6.1934 | 76.84 / 76.48 / 81.36 |
| Code | 0.28041 / 0.28591 / 0.21901 | 3.9926 / 4.0163 / 4.3100 | 82.89 / 82.65 / 85.48 |
| Long-context text | 0.42859 / 0.43506 / 0.30335 | 8.5081 / 8.5909 / 9.5152 | 73.91 / 73.69 / 78.28 |
| WikiText-2 test | 0.26874 / 0.27363 / 0.18706 | 5.9750 / 6.0098 / 6.3122 | 79.30 / 79.06 / 83.29 |

The first three sets were used to choose among four precision layouts. WikiText-2 was held out of that choice. On WikiText-2 the paired 95% block-bootstrap intervals for this build minus Unsloth were [-0.00587, -0.00378] for mean KL and [-0.00828, -0.00330] for log perplexity.
AtomicChat IQ1-Quality-v4 gives the closest match to BF16 by mean KL among these three builds on all four sets.

On the same 96 new GSM8K questions (greedy, thinking disabled, exact final answer) the three builds scored 90 / 90 / 87. On a five-prompt MTP check, this build accepted 121/141 draft tokens and Unsloth accepted 124/138. Chat, tool use and both vision checks passed when loading the final shards. [Paired uncertainty, per-question scores, source revisions and SHA-256](benchmarks/size-matched/AD-IQ1-PLE4-Mixed-v1.json)

### AD-IQ2-PLE4-Mixed-v1

This GGUF is derived from [Unsloth UD-IQ2_XXS](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/85a51187d937d87d799be9a10fa30732ee31432c). We moved the three MTP expert projections from Q4_K to Q3_K and used the recovered bytes to raise target-model tensor precision.

The required pair occupies 23,390,925,088 bytes versus 23,396,782,368 bytes for the pinned Unsloth pair. The table shows this build / Unsloth / AtomicChat IQ2-Quality-v3.

| Evaluation set | Mean KL to BF16 ↓ | Observed-token perplexity ↓ | BF16 top-1 agreement % ↑ |
|---|---:|---:|---:|
| Multilingual text | 0.24499 / 0.24898 / 0.15727 | 5.3397 / 5.3528 / 5.9651 | 81.72 / 81.45 / 85.75 |
| Code | 0.18051 / 0.18287 / 0.12171 | 3.8404 / 3.8495 / 4.1567 | 86.21 / 86.06 / 89.01 |
| Long-context text | 0.26984 / 0.27303 / 0.15219 | 8.1406 / 8.1550 / 9.0670 | 79.05 / 78.94 / 84.19 |
| WikiText-2 test | 0.17413 / 0.17594 / 0.10325 | 5.7419 / 5.7517 / 6.0632 | 83.33 / 83.26 / 87.19 |

The first three sets were used to choose among four precision layouts. WikiText-2 was held out of that choice. On WikiText-2 the paired 95% block-bootstrap intervals for this build minus Unsloth were [-0.00267, -0.00099] for mean KL and [-0.00306, -0.00043] for log perplexity.
AtomicChat IQ2-Quality-v3 gives the closest match to BF16 by mean KL among these three builds on all four sets.

On the same 96 new GSM8K questions (greedy, thinking disabled, exact final answer) the three builds scored 89 / 91 / 87. On a five-prompt MTP check, this build accepted 121/141 draft tokens and Unsloth accepted 120/140. Chat, tool use and both vision checks passed when loading the final shards. [Paired uncertainty, per-question scores, source revisions and SHA-256](benchmarks/size-matched/AD-IQ2-PLE4-Mixed-v1.json)

### What changed in IQ1 and IQ2 v3

Both v3 builds refit the scales in 80 routed expert gate and up-projection tensors using activations collected from the BF16 model. The expert tensor types and the 5.76 GB lookup table are unchanged from v2. Each pair of GGUF shards adds 192 bytes of split metadata. On all three sets, v3 had lower mean KL and higher top-1 agreement than both v2 and the size-matched Unsloth control. Unsloth had lower observed-token perplexity on those same sets.

### AD-IQ2-Quality-v3

The two required GGUF shards total 23,393,335,776 bytes. The PLE tensor uses Q2_0 and occupies 5,760,129,024 bytes. The table compares v3, AtomicChat v2 and Unsloth UD-IQ2_XXS on the same 4,096-token windows against BF16.

| Set (windows) | Mean KL ↓ (v3 / v2 / Unsloth) | BF16 top-1 % ↑ (v3 / v2 / Unsloth) | Perplexity ↓ (v3 / v2 / Unsloth) |
|---|---:|---:|---:|
| Multilingual text (87) | 0.15727 / 0.16329 / 0.24898 | 85.75 / 85.48 / 81.45 | 5.965 / 5.992 / 5.353 |
| Code (20) | 0.12171 / 0.12590 / 0.18287 | 89.01 / 88.57 / 86.06 | 4.157 / 4.170 / 3.850 |
| Long-context text (20) | 0.15219 / 0.15814 / 0.27303 | 84.19 / 83.62 / 78.94 | 9.067 / 9.105 / 8.155 |

Chat, tool calling and two vision prompts passed. On the two exact-answer checks, v3 scored 2/2 with MTP off and 2/2 with MTP on. [File hashes, paired confidence intervals and measurements](benchmarks/size-matched/AD-IQ2-Quality-v3.json)

### AD-IQ1-Quality-v3

The two required GGUF shards total 21,271,187,936 bytes. The PLE tensor uses Q2_0 and occupies 5,760,129,024 bytes. The table compares v3, AtomicChat v2 and Unsloth UD-IQ1_S on the same 4,096-token windows against BF16.

| Set (windows) | Mean KL ↓ (v3 / v2 / Unsloth) | BF16 top-1 % ↑ (v3 / v2 / Unsloth) | Perplexity ↓ (v3 / v2 / Unsloth) |
|---|---:|---:|---:|
| Multilingual text (87) | 0.27802 / 0.30086 / 0.40088 | 81.26 / 80.49 / 76.48 | 6.247 / 6.422 / 5.696 |
| Code (20) | 0.22035 / 0.23781 / 0.28591 | 85.41 / 84.95 / 82.65 | 4.334 / 4.443 / 4.016 |
| Long-context text (20) | 0.30487 / 0.32214 / 0.43506 | 78.20 / 77.59 / 73.69 | 9.606 / 9.838 / 8.591 |

Chat, tool calling and two vision prompts passed. On the two exact-answer checks, v3 scored 2/2 with MTP off and 2/2 with MTP on. [File hashes, paired confidence intervals and measurements](benchmarks/size-matched/AD-IQ1-Quality-v3.json)

### Size-matched Q5 and Q6 fidelity

Each value below is the reduction in mean KL divergence to the same BF16 reference against the corresponding Unsloth UD-XL quant. The German evaluation used 20 windows held back until both candidates were selected. Sizes include both GGUF shards.

| Quant | Atomic / Unsloth, GB | Multilingual text | Code | Agent dialogues | German holdout |
|---|---:|---:|---:|---:|---:|
| [AD-Q5-Quality](benchmarks/size-matched/AD-Q5-Quality.json) | 43.18 / 43.20 | 8.8% | 9.3% | 9.6% | 13.2% |
| [AD-Q6-Quality](benchmarks/size-matched/AD-Q6-Quality.json) | 52.18 / 52.21 | 18.1% | 21.3% | 19.0% | 22.8% |

Both keep the main attention and recurrent projections in BF16. Q5 uses an IQ4_NL lookup table and Q6 uses Q5_1. Both passed chat, tool calling, both vision prompts, and both exact-answer checks with MTP on and off.

### Improvements over the previous AtomicChat GGUFs

We evaluated 27 candidates across 13 profiles. The four files below had lower mean KL to BF16 and higher BF16 top-1 agreement than their previous AtomicChat releases on all three sets. Each file fits its previous byte budget. The percentages show relative reductions in mean KL.

| Download | Size | Multilingual text | Code | Agent dialogues | Full measurements |
|---|---:|---:|---:|---:|---|
| [AD-IQ4_XS-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ4_XS-v2.gguf?download=true) | 35.43 GB | 13.9% | 13.1% | 10.8% | [JSON](benchmarks/ladder-refit/AD-IQ4_XS-v2.json) |
| [AD-Q4_K_M-Compact-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4_K_M-Compact-v2.gguf?download=true) | 36.02 GB | 3.4% | 5.8% | 4.7% | [JSON](benchmarks/ladder-refit/AD-Q4_K_M-Compact-v2.json) |
| [AD-Q4_K_M-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-Q4_K_M-v2.gguf?download=true) | 38.58 GB | 15.0% | 15.7% | 11.1% | [JSON](benchmarks/ladder-refit/AD-Q4_K_M-v2.json) |
| [AD-IQ1-Quality-v2](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/resolve/main/Qwen4-35B-A3B-AD-IQ1-Quality-v2.gguf?download=true) | 21.27 GB | 4.9% | 5.2% | 1.2% | [JSON](benchmarks/ladder-refit/AD-IQ1-Quality-v2.json) |

All four passed chat, tool calling and two vision prompts. On a separate five-prompt panel with two exact-answer checks, IQ1-Quality-v2 scored 1/2 with MTP on and off. Its previous release scored 2/2 in both modes. The other three v2 files scored 2/2 in both modes.

### Where the extra precision went

For **Q4-Quality**, we measured how changing precision in each routed projection affected the expert’s output on BF16 calibration inputs. We used those measurements to choose which tensors got more bits within the 36.23 GB budget. The n-gram table uses IQ4_NL.

For **IQ2-Quality**, reducing the lookup table to Q2_0 freed **5.76 GB**. We spent those bytes on the routed experts. Most of their projections use IQ3_S or IQ4_XS, which is why this file has a different RAM profile from IQ2_XS despite their similar download sizes.

## Speed with MTP

The GGUF includes Qwen’s draft head. To try it with the pinned llama.cpp build, add `--spec-type draft-mtp --spec-draft-n-max 1` to the server command. On one A100 80 GB we used greedy decoding, 2,048 context and the n-gram table on CPU. Speed is pooled over the three longer prompts. Acceptance and matching output sequences cover all five prompts.

| GGUF | MTP off | MTP depth 1 | Accepted draft tokens | Identical outputs, on vs. off |
|---|---:|---:|---:|---:|
| AD-Q4-Quality | 89.9 tok/s | 106.8 tok/s | 114 / 147 | 3 / 5 |
| AD-IQ2-Quality | 102.1 tok/s | 120.6 tok/s | 120 / 141 | 2 / 5 |

### Atomic Engine performance

<details>
<summary>H100 decode speed for Qwen4, Flash-Next and Inkling</summary>

One Lambda H100 PCIe 80 GB ran four short prompts twice, using greedy decoding, one slot and an 8,192-token context. The Qwen4 measurements use the standard Q4_K_M from release revision `bbb8676f` and an experimental Atomic Engine build based on `cf192cbf`. Decode speed counts generated tokens. Request speed includes prompt processing and HTTP overhead with the model already loaded.

| Model and mode | Decode tok/s | Request tok/s | Accepted draft tokens | Exact responses versus Qwen4 baseline |
| --- | ---: | ---: | ---: | ---: |
| Qwen4 Q4_K_M | 133.53 | 116.89 | — | 8/8 |
| Qwen4 Q4_K_M, embedded MTP depth 1 | 160.51 | 137.79 | 474/538 | 8/8 |
| Qwen4 Q4_K_M, embedded MTP depth 3 | 178.17 | 155.40 | 619/1,173 | 2/8 |
| Qwen3.8-Flash-Next, AtomicChat AD-4.27bpw-Q4_K_M-M64 | 78.59 | 70.31 | — | — |
| Inkling-2-Mini, Unsloth UD-Q4_K_M | 56.01 | 52.64 | — | — |

At depth 1, all eight generated sequences matched the baseline. At depth 3, six sequences differed. Each model used its own tokenizer and chat template.

Qwen reports DeepSWE v1.1 scores of 61.8 for Qwen4, 58.7 for Flash-Next and 48.2 for Inkling-2-Mini. Flash-Next leads on Terminal Bench 4.1 at 24.2, followed by Qwen4 at 21.2 and Inkling at 5.6. These are upstream scores for the original models. [Qwen benchmark figure](https://qianwen-res.oss-cn-beijing.aliyuncs.com/qwen4-35ba3b/score.png) · [Inkling release](https://thinkingmachines.ai/news/inkling-2-mini/)

</details>

### Q4_K_M-v2 vs. hosted DeepSeek on identical tasks

DeepSeek-V4.1-Flash-1017 served by BaseTen scored **7/64** and our **AD-Q4_K_M-v2 scored 4/64** on a fixed set of business operations tasks. We sent the same messages to each model once at temperature 0 with thinking disabled and a 512-token output limit. The GGUF ran on one Lambda A100 80 GB. Each task had a programmatically verified JSON answer. Scoring required all fields, values and array order to match. A single enclosing Markdown code fence was accepted. Extra prose and truncated responses scored zero.

| Task family | Qwen GGUF | Hosted DeepSeek |
|---|---:|---:|
| Apply the latest ledger revision and total signed cents | 0/16 | 0/16 |
| Find the earliest common meeting across time zones | 0/16 | 4/16 |
| Route Russian orders after partial status updates | 2/16 | 2/16 |
| Reserve stock for whole orders in sequence | 2/16 | 1/16 |
| **Total** | 4/64 | 7/64 |

**One Qwen win:** in `inventory-01`, Qwen returned the four accepted order IDs and all five final stock counts. DeepSeek also accepted R35, which the remaining stock could not fill. Qwen alone solved `inventory-01`, `inventory-14`, `russian-triage-02` and `russian-triage-09`. DeepSeek alone solved seven cases. Both missed the other 53. Twelve Qwen responses reached the output limit; all DeepSeek responses finished within it.

The 64 cases come from four synthetic templates with 16 cases each. The one-case inventory lead is descriptive and the panel does not establish a general advantage. [Prompts and keys](benchmarks/cloud-paired-deepseek-flash/tasks.json) · [All final answers](benchmarks/cloud-paired-deepseek-flash/answers.json) · [Scores by case outcome](benchmarks/cloud-paired-deepseek-flash/results.json) · [Fixed protocol](benchmarks/cloud-paired-deepseek-flash/protocol.txt) · [Scoring script](benchmarks/cloud-paired-deepseek-flash/score.py)

### Original models on cloud benchmarks

<details>
<summary>Qwen4 and cloud model scores on three agent and coding benchmarks</summary>

Artificial Analysis evaluated Qwen4-35B-A3B (xhigh), OpenAI GPT-6 Luna (max) and Google Gemini 3.5 Flash-Lite using the same protocol for each benchmark. These scores apply to the original models. Higher is better.

| Benchmark | Qwen4-35B-A3B xhigh | GPT-6 Luna max | Gemini 3.5 Flash-Lite |
| --- | ---: | ---: | ---: |
| Terminal-Bench 4.1 | 21.2% | 12.6% | 1.0% |
| AutomationBench-AA | 57.9% | 53.2% | 25.0% |
| FrontierCode-AA 2.0 | 16.1% | 25.2% | 6.0% |

[Qwen4 and GPT-6 Luna](https://artificialanalysis.ai/models/comparisons/qwen4-35b-a3b-vs-gpt-6-luna) · [Qwen4 and Gemini](https://artificialanalysis.ai/models/comparisons/qwen4-35b-a3b-vs-gemini-3-5-flash-lite) · [Evaluation methodology](https://artificialanalysis.ai/methodology/intelligence-benchmarking)

</details>

## How we evaluate the files

The Atomic Dynamic (AD) builds use an importance matrix collected on 4.82 million training tokens in 9,412 chunks. Two routed experts received zero activations, and 31 tensor entries fell below the half-versus-full convergence threshold. The neutral quality table uses 87 held-out multilingual windows of 4,096 tokens. The size-matched comparisons add 20 code windows and, for Q4, 32 agent-dialogue windows at the same context length.

The text model, vision projector and chat template come from Qwen’s Apache-2.0 release. [Original Qwen checkpoint](https://huggingface.co/Qwen/Qwen4-35B-A3B/tree/849378c8db0d4537b7c6731738147378729d8920) · [Tested llama.cpp build](https://github.com/ggml-org/llama.cpp/commit/72a780e6a6b5e64aee96379f67765760003d7948) · [License](LICENSE)
