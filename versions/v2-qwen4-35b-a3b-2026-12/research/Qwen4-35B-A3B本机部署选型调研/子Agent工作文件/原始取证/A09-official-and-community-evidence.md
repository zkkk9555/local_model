# A09 一手与社区取证摘录

> 抓取日期：2026-12-07。外网经 `http://127.0.0.1:7897`。仅保存信息页/API 文本，无模型权重或二进制下载。

## 1. Unsloth 官方 Qwen4 指南

来源：<https://unsloth.ai/docs/models/qwen4.md>

页面更新时间：2026-12-04。页面明确把硬件档位写成 “RAM + VRAM, or unified memory”，不是仅指主机 RAM：

> Hardware requirements for Qwen4 (RAM + VRAM, or unified memory):
> | 1-bit | 2-bit | 3-bit | 4-bit | 5-bit | 6-bit | 8-bit |
> | 10-11 GB | 12-16 GB | 17-19 GB | 21-25 GB | 26-28 GB | 29-31 GB | 41 GB |

页面还写：

> Start with 4-bit `UD-IQ4_XS` on a Mac with 24 GB of unified memory or a 24 GB GPU ...
> For 24GB GPUs and RAM setups, UD-IQ4_XS and 32GB and Macs: UD-Q4_K_XL.

量化表原文（速度是单张 NVIDIA B200 上的 `llama-bench`，不能直接外推到 8GB 显卡 + CPU 专家卸载）：

| Quant | Engram table | MoE total size | Download size | Weights with engram on disk | Mean KLD | Top-1 agreement | Accuracy | pp4096 t/s | tg128 t/s |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| `UD-Q3_K_XL` | IQ4_NL / 11.5 GB | 16.4 GB | 30.9 GB | 19.4 GB | 0.0569 | 91.39% | 94.0% | 6606 | 170.6 |
| `UD-IQ4_XS` | IQ4_NL / 11.5 GB | 17.7 GB | 32.0 GB | 20.5 GB | 0.0532 | 91.83% | 95.2% | 6148 | 172.3 |
| `UD-Q4_K_XL` | IQ4_NL / 11.5 GB | 21.6 GB | 36.2 GB | 24.7 GB | 0.0375 | 93.20% | 95.0% | 7533 | 167.3 |

方法说明原文：

> We did mean KLD across 11 evaluation sets (Wikipedia, chat, code, math, agentic tool use, Chinese, Japanese, French, mixed web text, multilingual chat and 32K-token documents).

> The last two plots show KLD and top-1% without the engram (since it's on the SSD anyways). Speed was determined via llama-bench (`-fa on`, engram on CPU, 5 repeats) on one NVIDIA B200.

长上下文结果原文：

> `UD-Q3_K_XL`, `UD-IQ4_XS` and `UD-Q4_K_XL` also score 1.000 at all three lengths [32K, 64K, 128K].

Engram 文件说明原文：

> We made the last file of GGUFs the engram, and the engram/ folder has the same engrams at other precisions, so any quant can mix n match!

> `Qwen4-35B-A3B-engram-IQ4_NL.gguf_file` | IQ4_NL | 11.52 GB

卸载/运行参数原文：

> `--load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU` reads the engram from SSD on demand.

## 2. HF 与 ModelScope 文件树

HF API：

- <https://huggingface.co/api/models/unsloth/Qwen4-35B-A3B-GGUF?blobs=true>
- revision: `400b9113d44de8dfb8541a690aebbeaf8f597d3b`

ModelScope API：

- `https://modelscope.cn/api/v1/models/unsloth/Qwen4-35B-A3B-GGUF/repo/files?Revision=master&Root=UD-Q3_K_XL`
- 同一 API，`Root=UD-IQ4_XS`、`Root=UD-Q4_K_XL`、`Root=engram`

两站给出的关键文件字节完全一致：

| Quant | shard 1 bytes | shard 2 / Engram bytes | total bytes | Decimal GB | GiB |
|---|---:|---:|---:|---:|---:|
| `UD-Q3_K_XL` | 19,360,743,520 | 11,520,258,240 | 30,881,001,760 | 30.881 | 28.760 |
| `UD-IQ4_XS` | 20,516,282,464 | 11,520,258,240 | 32,036,540,704 | 32.037 | 29.836 |
| `UD-Q4_K_XL` | 24,719,106,144 | 11,520,258,240 | 36,239,364,384 | 36.239 | 33.750 |

三种量化的第二个分片字节完全相同，均等于独立的 `engram/Qwen4-35B-A3B-engram-IQ4_NL.gguf_file`。ModelScope 给出的该文件 SHA256 为 `419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4`。如果保留多套量化，可按文件哈希做 hardlink/reflink，不应机械乘以三份 Engram 空间。

独立 Engram 文件：

| 文件 | bytes | GB |
|---|---:|---:|
| BF16 | 40,960,917,696 | 40.961 |
| Q8_0 | 21,760,487,616 | 21.760 |
| Q5_1 | 15,360,344,256 | 15.360 |
| IQ4_NL | 11,520,258,240 | 11.520 |

文本用量不加载视觉投影器；若需要视觉，另加 `mmproj-BF16.gguf` 902,822,144 bytes（0.903GB，0.841GiB）。

## 3. ggml-org 官方 GGUF 文件树

来源：<https://huggingface.co/api/models/ggml-org/Qwen4-35B-A3B-GGUF?blobs=true>

- 无 Unsloth `UD-Q3_K_XL`、`UD-IQ4_XS`、`UD-Q4_K_XL`。
- 有标准 `Q4_K` / `Q4_K_M` 三分片，总计 32,897,838,496 bytes（32.898GB，30.638GiB）。
- MTP 是独立 sidecar：BF16 3,763,560,128 bytes；Q8_0 2,006,806,176 bytes；Q4_0 1,087,188,640 bytes。
- 因此不能把 ggml-org 的 Q4_K 与 Unsloth 的 `UD-Q4_K_XL` 当成同一文件；文件名相近不等于配方、质量或内嵌 MTP 布局相同。

## 4. 质量、稳定性与速度社区交叉核验

### 社区质量评测 1：454 道题

来源：<https://github.com/Niko1221/Strata/pull/8389>

原文结果：

> Quality (`quality/`): 454 questions (HumanEval 164, GSM8K 150, MMLU-Pro 140), thinking on, temperature 0...
> Qwen4 builds: UD-Q4_K_XL 93.4 %, UD-IQ4_XS 92.5 %, UD-IQ3_XXS 92.3 % ...

作者限制原文：

> Quality uses one temperature-0 run per configuration, so differences under about 3 points are not significant.

因此社区结果支持“Q4 略高于 IQ4”，但 0.9 个百分点落在作者自述的不显著区；没有在该社区评测中直接测 Q3。

### 社区质量评测 2：独立 agent 工程任务

来源：<https://github.com/knopkem/opencode-bench/issues/27>

`strata/qwen4-35b-a3b-ud-q4_k_xl` 在 `spriteforge-lite` 上报告 `quality: 1.0`、20/20 hidden tests、`eligible: true`、`integrity_violation: false`。该结果确认 `Q4_K_XL` 在真实 agent 工程任务上可用，但不是 Q3/IQ4 的同机对照，故只能作为质量感知旁证。

### 社区速度/稳定性评测：RTX 4080 Laptop 12GB + 31GiB

来源：<https://github.com/simplexai-labs/PolyStrata/issues/559>

- 同一机器、同一引擎版本系列，Q3 与 Q4 的第二个分片是硬链接共享的 Engram。
- `UD-Q3_K_XL`，262K context，embedded MTP + `--kv nvfp4`：decode 中位 130.7 tok/s，agent decode 130.6 tok/s。
- `UD-Q4_K_XL`，262K context，embedded MTP + BasinKV：decode 中位 88.4 tok/s，agent decode 106.6 tok/s；14.9GiB experts pinned in RAM，31GiB 机器未 OOM。
- 这个会话不是质量题集；长上下文 needle 只对 Q3 做了 5/5，因此不能把它当作 Q3/Q4 质量对比。

该结果只说明：在 31GiB 主机内存、12GB 显存、较大的专家工作集下，同一引擎系列里 Q4 比 Q3 明显慢。目标机只有 8GB 显存，Q4 被迫放更多 experts 到主机内存，性能与稳定性风险只会更高。

## 5. 有效 BPW 计算

官方完整检查点参数数：`56,823,261,843`（`https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B?blobs=true`）。

Engram BF16 文件为 40,960,917,696 bytes，按 BF16 每参数 2 bytes 反推约 `20,480,458,848` 参数；非 Engram 参数约 `36,342,802,995`。

| Quant | 全文件有效 BPW = total bytes × 8 / 56.823B | 剔除共享 Engram 后主体有效 BPW |
|---|---:|---:|
| `UD-Q3_K_XL` | 4.348 | 4.262 |
| `UD-IQ4_XS` | 4.511 | 4.516 |
| `UD-Q4_K_XL` | 5.102 | 5.442 |

这些是“文件有效 BPW”计算值，不是发布者标称的单一张量位宽。Unsloth Dynamic v2 方法说明原文：

> Rather than modifying only select layers, we now dynamically adjust the quantization type of every possible layer, and the combinations will differ for each layer and model.

`UD-Q3_K_XL` 的名字表示产品档位/专家主体大概落在 3-bit 配方的系列，不表示文件里的每个张量都是 3.0 bit：关键非专家张量、Embedding、部分专家投影等由动态量化保留在更高位宽；同时还有量化 block scale、元数据和共享的 IQ4_NL Engram。因此 4.262 主体有效 BPW 并不与 “Q3” 名称矛盾。

## 6. 未闭合

1. 没有公开的 Qwen4 `UD-Q3_K_XL` 逐 tensor 位宽清单，无法给出发布者级“官方 BPW”单值。
2. 没有 4060 Ti 8GB/32GB Windows 上 Q3、IQ4 的同机同参数 A/B 峰值 RAM、pagefile、decode 与长中文 prompt 稳定性。
3. 官方速度表来自 B200；“本机速度排序”依赖内存工作集推断，而不是目标机实测。
4. 454 题社区评测没有 Q3 行，Q3 与 IQ4 的质量差异主要依赖 Unsloth 同一发布者表，缺少独立第三方直接交叉。

