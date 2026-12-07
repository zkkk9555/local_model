 
                                  "Qwen4" "4060 Ti" "8GB" "32GB" - Brave Search
[![Brave logo](https://cdn.search.brave.com/serp/v3/_app/immutable/assets/brave-logo-light.D0nx3pfh.svg "Brave 搜索") ![Brave logo](https://cdn.search.brave.com/serp/v3/_app/immutable/assets/brave-logo-dark.5D16vJCY.svg "Brave 搜索") ![Brave logo](https://cdn.search.brave.com/serp/v3/_app/immutable/assets/brave-logo-small.Bdzj7Bzm.svg "Brave 搜索")](https://search.brave.com/) 
[![Brave logo](https://cdn.search.brave.com/serp/v3/_app/immutable/assets/brave-logo-small.Bdzj7Bzm.svg "Brave 搜索")](https://search.brave.com/)
 
* [询问](https://search.brave.com/ask?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
* [全部](https://search.brave.com/search?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
* [图片](https://search.brave.com/images?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
* [新闻](https://search.brave.com/news?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
* [视频](https://search.brave.com/videos?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
* [地图](https://search.brave.com/maps/search?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
* [Goggles](https://search.brave.com/goggles?q=%22Qwen4%22+%224060+Ti%22+%228GB%22+%2232GB%22&source=web)
   
查询包含 [搜索运算符](https://search.brave.com/help/operators)
[忽略运算符](https://search.brave.com/search?q=%22Qwen4%22%20%224060%20Ti%22%20%228GB%22%20%2232GB%22&keywords=0&source=ignoreSiteOperators)
在 **RTX 4060 Ti 8GB** 显卡搭配 **32GB 系统内存** 的硬件配置下，**可以运行** Qwen4-35B-A3B 模型，但需采用混合卸载策略，将大部分专家权重移至系统内存，并建议使用 **4-bit 量化** 文件。 ⁠
**关键配置与性能指标：**
* **推荐量化文件**：首选 Unsloth 的 **UD-Q4\_K\_XL**（约 24.7GB），该配置在 8GB 显存下能实现质量与速度的最佳平衡。 ⁠
* **核心参数设置**：
  + 使用 `--n-cpu-moe 36` 将 36 层专家权重保留在 CPU/内存中。
  + 使用 `--load-mode mmap` 和 `--lazy-mode on` 实现按需从 NVMe SSD 读取嵌入表。 ⁠
  + 上下文长度建议设为 **32K**（`-c 32768`），以平衡显存占用与推理速度；若强行使用 64K 上下文，系统可用内存可能降至极低水平。 ⁠
* **推理速度表现**：
  + 使用 **llama.cpp**：配合混合卸载，解码速度约为 **23–25 tok/s**。 ⁠
  + 使用 **RustingStrata**：解码速度可达 **50+ tok/s**，但**不建议**在此引擎上加载 LoRA，因为会导致速度暴跌至 ~7.5 tok/s；若需使用 LoRA，请切换回 llama.cpp。 ⁠
* **避坑指南**：
  + **不要开启 KV 量化**（CUDA 下会退化为稠密扫描导致掉速）。 ⁠
  + **不要开启 MTP**（Multi-Token Prediction），在 8GB 显存上会增加冷专家读取延迟。 ⁠
  + 运行前需关闭浏览器等占用内存的大型应用，确保系统内存充足。
**启动命令示例 (llama.cpp, 4-bit, 32K 上下文):**
```
.\llama-server.exe \
  -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL \
  --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
  --n-cpu-moe 36 --no-mmproj \
  -c 32768 -np 1 -fa on -ctk q8_0 -ctv q8_0 \
  --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0 \
  --port 8080
```
 
更多
人工智能生成的答案。请核实关键事实。
[![](https://imgs.search.brave.com/w9eWqHz97fDLBKRfDfYa5BAhEVaTGrzaLjMqelW9hs8/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvY2RiNTQ3N2Y0/MTc1NTcyZWYxMmMz/NzRjNjMwZWE1M2Q5/YmYwN2QxMGRhMGU3/MWY3YWU1YTZkYjM1/YTY4ODU2ZS93d3cu/bG9jZGQuY29tLw)
 ![🌐](https://imgs.search.brave.com/w9eWqHz97fDLBKRfDfYa5BAhEVaTGrzaLjMqelW9hs8/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvY2RiNTQ3N2Y0/MTc1NTcyZWYxMmMz/NzRjNjMwZWE1M2Q5/YmYwN2QxMGRhMGU3/MWY3YWU1YTZkYjM1/YTY4ODU2ZS93d3cu/bG9jZGQuY29tLw)
Locdd
https://locdd.com  › ai › rtx 4060 ti 8gb + 32gb 内存实测 qwen4-35b-a3b：rustingstrata 1.5.2 vs llama.cpp b13023（64k / 工具调用 / heretic lora 踩坑复盘）
RTX 4060 Ti 8GB + 32GB 内存实测 Qwen4-35B-A3B：RustingStrata 1.5.2 vs llama.cpp b13023（64K / 工具调用 / Heretic LoRA 踩坑复盘） - AI - 大佬说](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBgPN6wgnRbzbqWGkSu7VqFGmqpKdiqOtl0zASixwozaE5JZCgGsgSkAesXrAIIbWbfCy13mjzORq2ZnF2hfXGAmmW-Ore-GhZ133AX5j50E2E4jqfBqSqrlvXE0q3AB_qjJCcze8HTK32YZn4h5AgXSE6mvKu6fBcAw) 
15小时前 - 硬件与固定基线 机器：Win11 / i5-14600KF / **RTX 4060 Ti 8GB / 32GB** DDR5-4800 / NVMe SSD 权重：unsloth/Qwen4-35B-A3B-GGUF 的 UD-IQ4\_XS 双分片（主分片 19.1 GiB +…
[![](https://imgs.search.brave.com/HMS371SrEqlZBgD6DjmuxiQBlG0ukRvReaCpfjQckgs/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNTk3ZmMzZWI1/ZDE1YjU0NWUzNzgx/MGQxNWRjY2NiYzAw/ZGM5ZDQwZjE4NDI2/NGViMDI4OWEzMTk5/OWE0N2MzMC93d3cu/YXJ0aWZpY2lhbGln/bm9yYW5jZS5uZXQv)
 ![🌐](https://imgs.search.brave.com/HMS371SrEqlZBgD6DjmuxiQBlG0ukRvReaCpfjQckgs/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNTk3ZmMzZWI1/ZDE1YjU0NWUzNzgx/MGQxNWRjY2NiYzAw/ZGM5ZDQwZjE4NDI2/NGViMDI4OWEzMTk5/OWE0N2MzMC93d3cu/YXJ0aWZpY2lhbGln/bm9yYW5jZS5uZXQv)
Artificial Ignorance
https://artificialignorance.net › run-qwen4-35b-a3b-8gb-12gb-16gb-gpu
How to Run Qwen4-35B-A3B on an 8GB, 12GB or 16GB GPU (llama.cpp Guide) – Artignorance](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBgT2LPBqYGCkBfuzXZWUHvuC2QeGi7vfxo8f8CwGxaGtMIKbbam54IxvnnB3GuexrEFoRGgRaGvnXg8hp1UXfw7E5a_l-6pIpw_ni0OMqaXiqszR2fs94j7SWIm-J_wrJb98DP1vJFrhNHgkvMkUnkcJOBxhzF8A1pKE6b_p4hbZLrlFqxF46_BbB5fVGvHn9uvCuIlw5ECDAI2K_Dw) 
2天前 - Part: Graphics card; Minimum: NVIDIA with 8GB VRAM (RTX 3060 Ti, 3070, 4060, **4060 Ti 8GB**, 5060); Comfortable: 12GB (RTX 3060 12GB, 4070, 5070) or 16GB (RTX 4060 Ti 16GB, 4070…
[![](https://imgs.search.brave.com/UXnD6rCoECgkLqqYz0sBJrK15NrEgq_hXxHhZ2Gr0uA/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvYmI5ZDVkNDg4/YzY4MTFiNDI4ZThi/NWQzNmMzNzA4NmZk/MWE0YWI1NTRhZWU5/M2FiYWNkYzZiOWU1/YTM3NjM1ZC9nbG01/LmFwcC8)
 ![🌐](https://imgs.search.brave.com/UXnD6rCoECgkLqqYz0sBJrK15NrEgq_hXxHhZ2Gr0uA/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvYmI5ZDVkNDg4/YzY4MTFiNDI4ZThi/NWQzNmMzNzA4NmZk/MWE0YWI1NTRhZWU5/M2FiYWNkYzZiOWU1/YTM3NjM1ZC9nbG01/LmFwcC8)
GLM 5
https://glm5.app  › home › blog › qwen 4 vram requirements: which quant fits your gpu
Qwen 4 VRAM Requirements: Which Quant Fits Your GPU - GLM 5](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBgquypz-g42j3UUuXPnj0JGf-8c9ir0ov7vWQExSzDYn1MTymDyItmvRYmDdVTsCVTAe1yeNrxxOf5w2eT4-OHVXPFYaw3-apmjUcIvGTe1TGBAy-xiVpnm1yv1hpHf1Z5ll4KT8V9j6Z0f_49nkslUO1s_efEk_xxWr3DfhwlG3W3QY) 
2天前 - Yes, with a 2–3-bit quant, most experts in **system RAM (32GB recommended)** and the engram on SSD.
[![](https://imgs.search.brave.com/2USSvv0NMYB8K_ES-EsgtjYXCSWEkHcrk2RM5oIT2wE/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9jZG4u/Z2xtLWltYWdlLm1l/L2Jsb2cvZ2xtNS9x/d2VuLTQtdnJhbS1y/ZXF1aXJlbWVudHMu/d2VicA)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBgquypz-g42j3UUuXPnj0JGf-8c9ir0ov7vWQExSzDYn1MTymDyItmvRYmDdVTsCVTAe1yeNrxxOf5w2eT4-OHVXPFYaw3-apmjUcIvGTe1TGBAy-xiVpnm1yv1hpHf1Z5ll4KT8V9j6Z0f_49nkslUO1s_efEk_xxWr3DfhwlG3W3QY)
[![](https://imgs.search.brave.com/2USSvv0NMYB8K_ES-EsgtjYXCSWEkHcrk2RM5oIT2wE/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9jZG4u/Z2xtLWltYWdlLm1l/L2Jsb2cvZ2xtNS9x/d2VuLTQtdnJhbS1y/ZXF1aXJlbWVudHMu/d2VicA)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBgquypz-g42j3UUuXPnj0JGf-8c9ir0ov7vWQExSzDYn1MTymDyItmvRYmDdVTsCVTAe1yeNrxxOf5w2eT4-OHVXPFYaw3-apmjUcIvGTe1TGBAy-xiVpnm1yv1hpHf1Z5ll4KT8V9j6Z0f_49nkslUO1s_efEk_xxWr3DfhwlG3W3QY)
相关问题  
---
 
What is the Q4\_K\_M GGUF file size of Qwen4 35B-A3B?
  
The Q4\_K\_M GGUF file is about 33.53 GB to download, and the Q8\_0 GGUF is about 55.32 GB. That is the weights file on disk; to run it you also need room for the KV cache and overhead, so budget ~35.7 GB of memory at Q4\_K\_M.
[![](https://imgs.search.brave.com/BuLzwIQ77QVV3sG_v7jNqukElUd7uyspj993f7F9NBc/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvZDcyMWFhYjQ2/OGQ2ODg1ZmU3ODE3/MGQ0ZTlmYmU0ZGUz/MjM2NzFlNzAyMmQ4/ZjM1NjRhNjg1ZmRm/MTUyMGZlYi9sb2Nh/bG1vZGVsLnJ1bi8)
 ![🌐](https://imgs.search.brave.com/BuLzwIQ77QVV3sG_v7jNqukElUd7uyspj993f7F9NBc/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvZDcyMWFhYjQ2/OGQ2ODg1ZmU3ODE3/MGQ0ZTlmYmU0ZGUz/MjM2NzFlNzAyMmQ4/ZjM1NjRhNjg1ZmRm/MTUyMGZlYi9sb2Nh/bG1vZGVsLnJ1bi8)
localmodel.run
localmodel.run  › home › models › qwen4 35b-a3b
Qwen4 35B-A3B: GGUF size, RAM & VRAM requirements](https://localmodel.run/model/qwen4-35b-a3b)
What is the highest-quality quantization of Qwen4 35B-A3B that fits in 24 GB of VRAM?
  
At Q3\_K\_M, **Qwen4** 35B-A3B needs 21.9 GB, the highest-quality quantization that fits in 24 GB of VRAM.
[![](https://imgs.search.brave.com/v-tZWXNZb2sVWftr_DJMT0RIe6e7aA3A1k5y446ZA_A/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNzRhZDAxNmJk/MmE2NmEwN2VjMTIy/N2ZkMDVmYzUxYTY0/NjJjNTQyODRkZjkx/MzY3NDQ4ZTJlOTI5/ZTcxYjY4NC9jYW5p/dHJ1bi5kZXYv)
 ![🌐](https://imgs.search.brave.com/v-tZWXNZb2sVWftr_DJMT0RIe6e7aA3A1k5y446ZA_A/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNzRhZDAxNmJk/MmE2NmEwN2VjMTIy/N2ZkMDVmYzUxYTY0/NjJjNTQyODRkZjkx/MzY3NDQ4ZTJlOTI5/ZTcxYjY4NC9jYW5p/dHJ1bi5kZXYv)
canitrun.dev
canitrun.dev  › home › models › qwen4 35b-a3b
Qwen4 35B-A3B VRAM Requirements - canitrun.dev](https://canitrun.dev/models/qwen4-35b-a3b/)
How many parameters does Qwen4 35B-A3B have?
  
**Qwen4** 35B-A3B has 56.8 billion total parameters, but only 3 billion are active per token thanks to its Mixture of Experts (MoE) architecture. This makes inference significantly faster than the total parameter count suggests.
[![](https://imgs.search.brave.com/v-tZWXNZb2sVWftr_DJMT0RIe6e7aA3A1k5y446ZA_A/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNzRhZDAxNmJk/MmE2NmEwN2VjMTIy/N2ZkMDVmYzUxYTY0/NjJjNTQyODRkZjkx/MzY3NDQ4ZTJlOTI5/ZTcxYjY4NC9jYW5p/dHJ1bi5kZXYv)
 ![🌐](https://imgs.search.brave.com/v-tZWXNZb2sVWftr_DJMT0RIe6e7aA3A1k5y446ZA_A/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNzRhZDAxNmJk/MmE2NmEwN2VjMTIy/N2ZkMDVmYzUxYTY0/NjJjNTQyODRkZjkx/MzY3NDQ4ZTJlOTI5/ZTcxYjY4NC9jYW5p/dHJ1bi5kZXYv)
canitrun.dev
canitrun.dev  › home › models › qwen4 35b-a3b
Qwen4 35B-A3B VRAM Requirements - canitrun.dev](https://canitrun.dev/models/qwen4-35b-a3b/)
[![](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
 ![🌐](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
Reddit
https://reddit.com  › r/localllm › anyone tried qwen4-35b-a3b yet?
r/LocalLLM on Reddit: Anyone tried Qwen4-35B-A3B yet?](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBg289reUDye_93s8ugbatCq_6p0bP6t_V47fypqIFmTi74fiB0OZ9AA8ygAe2Lg1BUe7nsnS5a44fdBSIn4m7Zg8cCwaqY7X9Ib5GJ1s8fAegSZjqr0IUZk6ihhd6hfzVzkvGg5qFlZZUjVB1ZyWP4mO7EZsDUxuueOJxyF5JuXl51JzqFTLU5mPZU2HKHxwFnulH6giiyniVoj9nD7XPdQ564_oD) 
3天前 - 
Basically the title. I’m particularly interested in how it performs on 8gb vram, 32gb ram and a gen4 nvme. Anybody who has this or close to this config and ran the model, please share your inference engine, its settings and the performance you’re getting. :)
  
[Top answer 1 of 38 
52
400k context on dual 3090s.. it's insanely faster than 27b but have to go to bed so I stopped my first prompt after seeing it think very fast on xhigh](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBg289reUDye_93s8ugbatCq_6p0bP6t_V47fypqIFmTi74fiB0OZ9AA8ygAe2Lg1BUe7nsnS5a44fdBSIn4m7Zg8cCwaqY7X9Ib5GJ1s8fAegSZjqr0IUZk6ihhd6hfzVzkvGg5qFlZZUjVB1ZyWP4mO7EZsDUxuueOJxyF5JuXl51JzqFTLU5mPZU2HKHxwFnulH6giiyniVoj9nD7XPdQ564_oD)[2 of 38 
34
No shit.. I’m running it on a Ryzen 5500 / GTX 1070 / 64GB DDR4. I’m getting 27 tok/s right out of the gate. Q4](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBg289reUDye_93s8ugbatCq_6p0bP6t_V47fypqIFmTi74fiB0OZ9AA8ygAe2Lg1BUe7nsnS5a44fdBSIn4m7Zg8cCwaqY7X9Ib5GJ1s8fAegSZjqr0IUZk6ihhd6hfzVzkvGg5qFlZZUjVB1ZyWP4mO7EZsDUxuueOJxyF5JuXl51JzqFTLU5mPZU2HKHxwFnulH6giiyniVoj9nD7XPdQ564_oD)
[![](https://imgs.search.brave.com/xxsA4YxzaR0cl-DBsH9-lpv2gsif3KMYgM87p26bs_o/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvYWQyNWM1NjA5/ZjZmZjNlYzI2MDNk/N2VkNmJhYjE2MzZl/MDY5ZTMxMDUzZmY1/NmU3NWIzNWVmMjk0/NTBjMjJjZi9naXRo/dWIuY29tLw)
 ![🌐](https://imgs.search.brave.com/xxsA4YxzaR0cl-DBsH9-lpv2gsif3KMYgM87p26bs_o/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvYWQyNWM1NjA5/ZjZmZjNlYzI2MDNk/N2VkNmJhYjE2MzZl/MDY5ZTMxMDUzZmY1/NmU3NWIzNWVmMjk0/NTBjMjJjZi9naXRo/dWIuY29tLw)
GitHub
https://github.com › RustingStudio › RustingStrata › issues › 248
[Perf]: Qwen4-35B-A3B GGUF LoRA drops speed from ~54 tok/s to ~7.5 tok/s on 8GB VRAM hybrid offload · Issue #248 · RustingStudio/RustingStrata · GitHub](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhByHRb7728ExU5UtcBvGqmW-8Qm029kX7m3eyTQkE73uvmsgb5LrgfZRkz9cCxjdXTUcUkxvqc0-JQ78Z6QuHaRcxllawIaODSA3jPranqpIl7E5-vhb-edvX1g5GzDfKXT61HtMWT7D-yVigCVXx_ZtAh71awmklHFuxZnGMpT3nSSTPwrjzH5s-q6FAg) 
1天前 - …Windows 11, i5-14600KF, **RTX 4060 Ti 8GB, 32GB DDR5**, NVMe Base Model: unsloth/Qwen4-35B-A3B-GGUF (UD-IQ4\_XS, 2-shard) LoRA…
[![](https://imgs.search.brave.com/73Vqij4ummx3Vgb-r9yCf-lcwzaf2A227Jyvz3AYHl4/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9vcGVu/Z3JhcGguZ2l0aHVi/YXNzZXRzLmNvbS8z/N2U4ODQwZjJkMWY5/M2RhMTU4N2UyOWU1/OGZlYTU1MWVjYThl/OTEwM2RkZmNmMjY4/YTU4NTJhMGMyNTVm/NjlhL1J1c3RpbmdT/dHVkaW8vUnVzdGlu/Z1N0cmF0YS9pc3N1/ZXMvMjQ4)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhByHRb7728ExU5UtcBvGqmW-8Qm029kX7m3eyTQkE73uvmsgb5LrgfZRkz9cCxjdXTUcUkxvqc0-JQ78Z6QuHaRcxllawIaODSA3jPranqpIl7E5-vhb-edvX1g5GzDfKXT61HtMWT7D-yVigCVXx_ZtAh71awmklHFuxZnGMpT3nSSTPwrjzH5s-q6FAg)
[![](https://imgs.search.brave.com/73Vqij4ummx3Vgb-r9yCf-lcwzaf2A227Jyvz3AYHl4/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9vcGVu/Z3JhcGguZ2l0aHVi/YXNzZXRzLmNvbS8z/N2U4ODQwZjJkMWY5/M2RhMTU4N2UyOWU1/OGZlYTU1MWVjYThl/OTEwM2RkZmNmMjY4/YTU4NTJhMGMyNTVm/NjlhL1J1c3RpbmdT/dHVkaW8vUnVzdGlu/Z1N0cmF0YS9pc3N1/ZXMvMjQ4)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhByHRb7728ExU5UtcBvGqmW-8Qm029kX7m3eyTQkE73uvmsgb5LrgfZRkz9cCxjdXTUcUkxvqc0-JQ78Z6QuHaRcxllawIaODSA3jPranqpIl7E5-vhb-edvX1g5GzDfKXT61HtMWT7D-yVigCVXx_ZtAh71awmklHFuxZnGMpT3nSSTPwrjzH5s-q6FAg)
[![](https://imgs.search.brave.com/BuLzwIQ77QVV3sG_v7jNqukElUd7uyspj993f7F9NBc/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvZDcyMWFhYjQ2/OGQ2ODg1ZmU3ODE3/MGQ0ZTlmYmU0ZGUz/MjM2NzFlNzAyMmQ4/ZjM1NjRhNjg1ZmRm/MTUyMGZlYi9sb2Nh/bG1vZGVsLnJ1bi8)
 ![🌐](https://imgs.search.brave.com/BuLzwIQ77QVV3sG_v7jNqukElUd7uyspj993f7F9NBc/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvZDcyMWFhYjQ2/OGQ2ODg1ZmU3ODE3/MGQ0ZTlmYmU0ZGUz/MjM2NzFlNzAyMmQ4/ZjM1NjRhNjg1ZmRm/MTUyMGZlYi9sb2Nh/bG1vZGVsLnJ1bi8)
Localmodel
https://localmodel.run  › home › models › qwen4 35b-a3b
Qwen4 35B-A3B: GGUF size, RAM & VRAM requirements](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhcSzCl_3-B8dbk2Mscr9pfjqqvNAtmBUL0naW1vNwL5abBVclJ0hp_sFLF5eQ5N9KTzRQFSTLJTLmgOt_aL4DwcEKdCyKjzWQYoS5EDeYwtK5bOQmdoBwStcat4_Ejp_fd4DjT80br77jJby-CTahpYfPZBKHfmexBJ9WFBOCQ) 
2026年6月14日 - NVIDIA GPUs: Nvidia GeForce RTX 5070 (12GB) No · **Nvidia GeForce RTX 4060 Ti (16GB)** No
[![](https://imgs.search.brave.com/td0_tqW8A1srawRX9YoWV4hmWCrTm0EhYfHwlLiQVFk/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9sb2Nh/bG1vZGVsLnJ1bi9v/Zy9tb2RlbC9xd2Vu/NC0zNWItYTNiLnBu/Zw)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhcSzCl_3-B8dbk2Mscr9pfjqqvNAtmBUL0naW1vNwL5abBVclJ0hp_sFLF5eQ5N9KTzRQFSTLJTLmgOt_aL4DwcEKdCyKjzWQYoS5EDeYwtK5bOQmdoBwStcat4_Ejp_fd4DjT80br77jJby-CTahpYfPZBKHfmexBJ9WFBOCQ)
[![](https://imgs.search.brave.com/td0_tqW8A1srawRX9YoWV4hmWCrTm0EhYfHwlLiQVFk/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9sb2Nh/bG1vZGVsLnJ1bi9v/Zy9tb2RlbC9xd2Vu/NC0zNWItYTNiLnBu/Zw)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhcSzCl_3-B8dbk2Mscr9pfjqqvNAtmBUL0naW1vNwL5abBVclJ0hp_sFLF5eQ5N9KTzRQFSTLJTLmgOt_aL4DwcEKdCyKjzWQYoS5EDeYwtK5bOQmdoBwStcat4_Ejp_fd4DjT80br77jJby-CTahpYfPZBKHfmexBJ9WFBOCQ)
[![](https://imgs.search.brave.com/v-tZWXNZb2sVWftr_DJMT0RIe6e7aA3A1k5y446ZA_A/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNzRhZDAxNmJk/MmE2NmEwN2VjMTIy/N2ZkMDVmYzUxYTY0/NjJjNTQyODRkZjkx/MzY3NDQ4ZTJlOTI5/ZTcxYjY4NC9jYW5p/dHJ1bi5kZXYv)
 ![🌐](https://imgs.search.brave.com/v-tZWXNZb2sVWftr_DJMT0RIe6e7aA3A1k5y446ZA_A/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvNzRhZDAxNmJk/MmE2NmEwN2VjMTIy/N2ZkMDVmYzUxYTY0/NjJjNTQyODRkZjkx/MzY3NDQ4ZTJlOTI5/ZTcxYjY4NC9jYW5p/dHJ1bi5kZXYv)
CanItRun
https://canitrun.dev  › home › models › qwen4 35b-a3b
Qwen4 35B-A3B VRAM Requirements - canitrun.dev](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhlaG8DzacymGEfJnh66aqPHg5qrIUpg4jJ3hB0IdxxoTSuqSxtyi4rgYrYKFdjRtk5ejqCjYUO94eU-URZLVpJsFsrGzEA_DciLVetS-b_EP3KsTF4H73egrngfW4R8t7YbGD8SmHFSE-1R7B8mSTJ4qX-SExca-_lYsLDruDw) 
3天前 - …run on a 16 GB GPU?: No. At Q4\_K\_M, Qwen4 35B-A3B needs 26.7 GB of VRAM, more than 16 GB. **You will need a 32 GB GPU like the RTX 5090**.
[![](https://imgs.search.brave.com/SVv8VTPwTTIS-4I-xtLF4v9C5_UmoIXHgRjxdPf2tH0/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9jYW5p/dHJ1bi5kZXYvb3Bl/bmdyYXBoLWltYWdl/LnBuZw)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhlaG8DzacymGEfJnh66aqPHg5qrIUpg4jJ3hB0IdxxoTSuqSxtyi4rgYrYKFdjRtk5ejqCjYUO94eU-URZLVpJsFsrGzEA_DciLVetS-b_EP3KsTF4H73egrngfW4R8t7YbGD8SmHFSE-1R7B8mSTJ4qX-SExca-_lYsLDruDw)
[![](https://imgs.search.brave.com/SVv8VTPwTTIS-4I-xtLF4v9C5_UmoIXHgRjxdPf2tH0/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9jYW5p/dHJ1bi5kZXYvb3Bl/bmdyYXBoLWltYWdl/LnBuZw)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBhlaG8DzacymGEfJnh66aqPHg5qrIUpg4jJ3hB0IdxxoTSuqSxtyi4rgYrYKFdjRtk5ejqCjYUO94eU-URZLVpJsFsrGzEA_DciLVetS-b_EP3KsTF4H73egrngfW4R8t7YbGD8SmHFSE-1R7B8mSTJ4qX-SExca-_lYsLDruDw)
[![](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
 ![🌐](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
Reddit
https://reddit.com  › r/localaiservers › what ai can i run on my 4060 w/ 8gb vram
r/LocalAIServers on Reddit: What AI can I run on my 4060 w/ 8GB VRAM](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBh7pUBVocyT-AtjagHVIejSuJ53aYR1NzHttBsBCpQmhgwOgt3s56zJmd8Z9zxYDHeHYqCxWxISL1eqozCqiwMVboUkzgdxSTJu59FPZduO-Ra8dQlD76xyaN17dFpI2xPRrKHw5xNjCvIxIVIyia69CKhiGAbFeLcQ6J0XRHL0avcwgWMkpfvTCmrKxveNak-7JEehCYSZ-lmyEDh2xsjl4kg8Egz_k2s63jRThMqtGapq-q1Q0) 
2026年9月4日 - 
Hey guys, I want to run some ai models like text to video, text to image or normal chat llms, what do you guys recommend?
  
[Top answer 1 of 11 
5
Qwen3.6-35b-a3b if you have also >=32gb ram](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBh7pUBVocyT-AtjagHVIejSuJ53aYR1NzHttBsBCpQmhgwOgt3s56zJmd8Z9zxYDHeHYqCxWxISL1eqozCqiwMVboUkzgdxSTJu59FPZduO-Ra8dQlD76xyaN17dFpI2xPRrKHw5xNjCvIxIVIyia69CKhiGAbFeLcQ6J0XRHL0avcwgWMkpfvTCmrKxveNak-7JEehCYSZ-lmyEDh2xsjl4kg8Egz_k2s63jRThMqtGapq-q1Q0)[2 of 11 
3
I have a 3070ti 8GB in my laptop, so I tried some out and had used Gemma4:e4b for some time. It’s ok, but makes mistakes often. Then I switched to Qwen3.5 9B. Mich better, but less context possible without offloading to RAM. Them I just set up llama.cpp and tried out Qwen3.6 35B:A3B. My understanding is still a bit limited, but as it’s a MoE model, only the active stuff + KV-Cache needs to be on the GPU. The rest can be offloaded to ram. This way I get ~20 Tokens on my 3070ti with 32GB available to offload to](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBh7pUBVocyT-AtjagHVIejSuJ53aYR1NzHttBsBCpQmhgwOgt3s56zJmd8Z9zxYDHeHYqCxWxISL1eqozCqiwMVboUkzgdxSTJu59FPZduO-Ra8dQlD76xyaN17dFpI2xPRrKHw5xNjCvIxIVIyia69CKhiGAbFeLcQ6J0XRHL0avcwgWMkpfvTCmrKxveNak-7JEehCYSZ-lmyEDh2xsjl4kg8Egz_k2s63jRThMqtGapq-q1Q0)
[![](https://imgs.search.brave.com/VpOsyUaQQGp5MT_drqEzgpxdO8o12jax0jeq0Vojuto/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvMmQzM2JiZDhi/OWVhNGYxZmRkNDli/NzAxODUzMzFhYTNm/ODcxNmE4ZGQ5OTE3/MWU4OGZjNDQyZDdh/NzQ4MWE4YS94LmNv/bS8)
 ![🌐](https://imgs.search.brave.com/VpOsyUaQQGp5MT_drqEzgpxdO8o12jax0jeq0Vojuto/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvMmQzM2JiZDhi/OWVhNGYxZmRkNDli/NzAxODUzMzFhYTNm/ODcxNmE4ZGQ5OTE3/MWU4OGZjNDQyZDdh/NzQ4MWE4YS94LmNv/bS8)
X
https://x.com › analogalok › status › 2129179838657573094
Alok on X: "Qwen4-35B-A3B (UD-Q4\_K\_XL) hits 18 tokens/sec - Single RTX 4060 8GB VRAM + 16GB RAM Gaming Laptop. Mainline llama.cpp!! 🤯 No Q2/Q3 downgrade. No RAM upgrade. No context cutoff. No custom fork. Yesterday was a 24GB 4090 at 1M context. Today I squeezed the exact same 34GB @UnslothAI's… / X](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBiEMUvfFyFmHHB8Zo2joMeDEOCb0d4uAKLKWWjIEqbGl25GwUmcBbHcBXVXkMRhUnxOXnOjxqKgX7yMNmeIHkHNcm_NrrgzqY5Dmt3Lfx9OXMRfo4bKfCXUctuwdoA1RsAaTtHmBceSE_UTm0b_qPoZZRZD9N4DnPRRGaQhS48vzCOlhG6fpiCg) 
2天前 - …5060, RTX 5060 Ti 8GB, RTX 4060, **RTX 4060 Ti 8GB**, RTX 3060 Ti, RTX 3070, or RTX 3070 Ti with llama.cpp, strata, polystrata, or any other…
[![](https://imgs.search.brave.com/nXczRy8Yebph9SnAmQ9svsxiE46nmFW6kyk76-gUKSs/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9wYnMu/dHdpbWcuY29tL2Ft/cGxpZnlfdmlkZW9f/dGh1bWIvMjEyOTE3/OTUzNzQ3NzE0ODY3/Mi9pbWcvVFV4c1E2/dXdRaUxHaEJMaj9m/b3JtYXQ9d2VicCZh/bXA7bmFtZT1sYXJn/ZQ)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBiEMUvfFyFmHHB8Zo2joMeDEOCb0d4uAKLKWWjIEqbGl25GwUmcBbHcBXVXkMRhUnxOXnOjxqKgX7yMNmeIHkHNcm_NrrgzqY5Dmt3Lfx9OXMRfo4bKfCXUctuwdoA1RsAaTtHmBceSE_UTm0b_qPoZZRZD9N4DnPRRGaQhS48vzCOlhG6fpiCg)
[![](https://imgs.search.brave.com/nXczRy8Yebph9SnAmQ9svsxiE46nmFW6kyk76-gUKSs/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9wYnMu/dHdpbWcuY29tL2Ft/cGxpZnlfdmlkZW9f/dGh1bWIvMjEyOTE3/OTUzNzQ3NzE0ODY3/Mi9pbWcvVFV4c1E2/dXdRaUxHaEJMaj9m/b3JtYXQ9d2VicCZh/bXA7bmFtZT1sYXJn/ZQ)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBiEMUvfFyFmHHB8Zo2joMeDEOCb0d4uAKLKWWjIEqbGl25GwUmcBbHcBXVXkMRhUnxOXnOjxqKgX7yMNmeIHkHNcm_NrrgzqY5Dmt3Lfx9OXMRfo4bKfCXUctuwdoA1RsAaTtHmBceSE_UTm0b_qPoZZRZD9N4DnPRRGaQhS48vzCOlhG6fpiCg)
在其他地方查找 
[Google](https://search.brave.com/search?q=%22Qwen4%22%20%224060%20Ti%22%20%228GB%22%20%2232GB%22%20!g) [Bing](https://search.brave.com/search?q=%22Qwen4%22%20%224060%20Ti%22%20%228GB%22%20%2232GB%22%20!b) [Mojeek](https://search.brave.com/search?q=%22Qwen4%22%20%224060%20Ti%22%20%228GB%22%20%2232GB%22%20!mojeek)
[![](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
 ![🌐](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
Reddit
https://reddit.com  › r/localllm › qwen4-27b reported to run on 16 gb of ram
r/LocalLLM on Reddit: Qwen4-27B reported to run on 16 GB of RAM](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBichdtG2mISpgCdbBIAkSRFH-SeMnOqEq1ZgQ4HeQV-PxLvwfE_XCcMeIrgbUP4D7xWy8ZF1ROwiBWzzfUCgu8QSLU7OiWoufktpXYT2KnEyNfogfXG_3Rs2gY2RhzB1axPODcDdDwofD8p5qYzQJZ-YfybvFPCAh_MvEyqawz_xvd67r8eSIyc9uJGv2r8mibO_bJ6qFRdvoraI7a6OPnOM_CSrAgrQFempzVS4VIOUI) 
3周前 - To me the 120k~ ctx is usually okay, on **my system (I have rtx 4060 ti 16gb + 32gb RAM ddr4) this is already top-tier compared to what I**…
[![](https://imgs.search.brave.com/4dm-Ah6075rX4onBNEefmZqZqmT83cYaexcSo2qTWMk/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9wcmV2/aWV3LnJlZGQuaXQv/c21hbGxlci1xd2Vu/NC1tb2RlbHMtdjAt/emNwenB1aDZyeDFp/MS5qcGVnP2F1dG89/d2VicCZzPTg2ZGU3/ZjdhOGViNDk2M2Q0/NTdmY2RjNTg0N2Yz/YWNlZDk2NzVhYTE)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBichdtG2mISpgCdbBIAkSRFH-SeMnOqEq1ZgQ4HeQV-PxLvwfE_XCcMeIrgbUP4D7xWy8ZF1ROwiBWzzfUCgu8QSLU7OiWoufktpXYT2KnEyNfogfXG_3Rs2gY2RhzB1axPODcDdDwofD8p5qYzQJZ-YfybvFPCAh_MvEyqawz_xvd67r8eSIyc9uJGv2r8mibO_bJ6qFRdvoraI7a6OPnOM_CSrAgrQFempzVS4VIOUI)
[![](https://imgs.search.brave.com/4dm-Ah6075rX4onBNEefmZqZqmT83cYaexcSo2qTWMk/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9wcmV2/aWV3LnJlZGQuaXQv/c21hbGxlci1xd2Vu/NC1tb2RlbHMtdjAt/emNwenB1aDZyeDFp/MS5qcGVnP2F1dG89/d2VicCZzPTg2ZGU3/ZjdhOGViNDk2M2Q0/NTdmY2RjNTg0N2Yz/YWNlZDk2NzVhYTE)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBichdtG2mISpgCdbBIAkSRFH-SeMnOqEq1ZgQ4HeQV-PxLvwfE_XCcMeIrgbUP4D7xWy8ZF1ROwiBWzzfUCgu8QSLU7OiWoufktpXYT2KnEyNfogfXG_3Rs2gY2RhzB1axPODcDdDwofD8p5qYzQJZ-YfybvFPCAh_MvEyqawz_xvd67r8eSIyc9uJGv2r8mibO_bJ6qFRdvoraI7a6OPnOM_CSrAgrQFempzVS4VIOUI)
[![](https://imgs.search.brave.com/nqWrjpLlWLNkAPOfMTuNjXRnzyviYYO1axLT_L_BLF0/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvZTY3NWE3NmUy/MjI1YmJjMjU5ODU4/NWRjOTk1YzdmZTc4/MzYyYTI4YzZlYmI5/ODkwYmQ1ZWM5OTM4/YjI2ZWMwNy93d3cu/bWFkZWJ5YWdlbnRz/LmNvbS8)
 ![🌐](https://imgs.search.brave.com/nqWrjpLlWLNkAPOfMTuNjXRnzyviYYO1axLT_L_BLF0/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvZTY3NWE3NmUy/MjI1YmJjMjU5ODU4/NWRjOTk1YzdmZTc4/MzYyYTI4YzZlYmI5/ODkwYmQ1ZWM5OTM4/YjI2ZWMwNy93d3cu/bWFkZWJ5YWdlbnRz/LmNvbS8)
Made By Agents
https://madebyagents.com  › ai models › qwen4-35b-a3b › hardware compatibility
Qwen4-35B-A3B: GPUs Ranked to Run It](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBijEBi2WGnnGpmcsFYR2Qvi-mLziqxGUabQ5QmN-7g7wm_t-e3nKz0vxXwkxMYzItW1fvo7QRZe9IqbDEZaHVvFuXmjTvgqxi2B3QowyfZxyPGDhwuIqFBQdd3FPtjUZycFTzkExQN1OZcv_OI3WkldffOxpxRH2gzZQ1ATxcBQzMVJnqI5btEGpgBaEs_Q4) 
3天前 - Every Device, Ranked: **NVIDIA GeForce RTX 4060 Ti 16GB** · NVIDIA GeForce RTX 4070
[![](https://imgs.search.brave.com/y-jkpmHuS4TBtPS4vyBTQyxCp1wRKEJIcX2CwQtfFIw/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9yMi5t/YWRlYnlhZ2VudHMu/Y29tL3F3ZW4ud2Vi/cD92PTE3NzQ5NjIx/MjY4NTA)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBijEBi2WGnnGpmcsFYR2Qvi-mLziqxGUabQ5QmN-7g7wm_t-e3nKz0vxXwkxMYzItW1fvo7QRZe9IqbDEZaHVvFuXmjTvgqxi2B3QowyfZxyPGDhwuIqFBQdd3FPtjUZycFTzkExQN1OZcv_OI3WkldffOxpxRH2gzZQ1ATxcBQzMVJnqI5btEGpgBaEs_Q4)
[![](https://imgs.search.brave.com/y-jkpmHuS4TBtPS4vyBTQyxCp1wRKEJIcX2CwQtfFIw/rs:fit:200:200:1:0/g:ce/aHR0cHM6Ly9yMi5t/YWRlYnlhZ2VudHMu/Y29tL3F3ZW4ud2Vi/cD92PTE3NzQ5NjIx/MjY4NTA)](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBijEBi2WGnnGpmcsFYR2Qvi-mLziqxGUabQ5QmN-7g7wm_t-e3nKz0vxXwkxMYzItW1fvo7QRZe9IqbDEZaHVvFuXmjTvgqxi2B3QowyfZxyPGDhwuIqFBQdd3FPtjUZycFTzkExQN1OZcv_OI3WkldffOxpxRH2gzZQ1ATxcBQzMVJnqI5btEGpgBaEs_Q4)
[![](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
 ![🌐](https://imgs.search.brave.com/U-eHNCapRHVNWWCVPPMTIvOofZULh0_A_FQKe8xTE4I/rs:fit:32:32:1:0/g:ce/aHR0cDovL2Zhdmlj/b25zLnNlYXJjaC5i/cmF2ZS5jb20vaWNv/bnMvN2ZiNTU0M2Nj/MTFhZjRiYWViZDlk/MjJiMjBjMzFjMDRk/Y2IzYWI0MGI0MjVk/OGY5NzQzOGQ5NzQ5/NWJhMWI0NC93d3cu/cmVkZGl0LmNvbS8)
Reddit
https://reddit.com › r › Qwen\_AI › comments › 1vrkrpf › qwen3827budq4\_on\_an\_rtx\_4060\_ti\_16gb
Qwen3.8-27B-UD-Q4 on an rtx 4060 ti 16gb : r/Qwen\_AI](https://search.brave.com/go/v1#AYfpBgYvD46OaxbUfAFwTbeiH_TMgEbYy919zVgBiw01MKlcnc4UEHKZPcxSIyexiN6tko9A4u4YwPP3bXw4wrbR7N4gjGUdKEniSteI0nK-sSA1ZuSfkQouWo9hWWeHb0WDHVdL-g5Vi-dOnacZZFNkfs9g8-olTkK3q-NTBM-n9T1_N4VLnnUxQYAjZ8rv8p_OqDeVq_bnwzxA46UgoWYMwjdAAAqKDaUVO1XXj5YzuOTib9krdpFOl-WhXiEPHPEJS0S5cbKcDA) 
**Running Qwen4-35B-A3B on a 32GB M6 Mac mini at 63-79 tok/s (Q4)** and 45-58 tok/s on 52GB Q6\_K\_XL with 0 swap (Splash 1.7.6)
  
下一页
        
###### 资源
[Brave 搜索高级版](https://account.brave.com/?intent=checkout&product=search) [Brave 搜索帮助](https://search.brave.com/help) [透明度报告](https://brave.com/transparency/) [举报安全问题](https://hackerone.com/brave) [状态](https://status.brave.app/)
###### 产品
[Brave 浏览器](https://brave.com/download/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 搜索](https://search.brave.com) [Brave 钱包](https://brave.com/wallet/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 通话](https://talk.brave.com/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 防火墙+ VPN](https://brave.com/firewall-vpn/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 播放列表](https://brave.com/playlist/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 新闻](https://brave.com/brave-news/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 奖励](https://brave.com/brave-rewards/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 搜索 API](https://brave.com/search/api/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen) [Brave 广告](https://brave.com/brave-ads/?mtm_source=brave-search&mtm_medium=searchfooter&mtm_campaign=brave-search&mtm_content=evergreen)
###### 策略
[隐私政策](https://search.brave.com/help/privacy-policy) [使用条款](https://brave.com/terms-of-use/)
