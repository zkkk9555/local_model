# v2.1 外部资料与项目调研（2026-12-08）

目标机器：RTX 4060 Ti 8GB（PCIe 4.0 x8）/ Ryzen 7 7800X3D / 32GB DDR5-6000 / Windows。
以下内容来自 2026-12-04 Qwen4 发布后 1–5 天的公开报告，几乎都是单机数据，版本敏感。

## 一、最值得借鉴的 10 条

1. **Qwen4 的 KV 很小，500K 是“内存调度”问题，不是“塞进 8GB”问题。**
   只有 10 层 QSA 保留 KV，int8 约 10.5KB/token，q4 约 5.6KB/token。
   500K 的 KV = 2.8–5.4GB，必须放主机内存；PLE 表 10.7GB 必须走 NVMe/懒加载。
2. **KV 放主机内存反而更快（RustingStrata 6GB 卡实测）**：
   `STRATA_KV_HOST=all` + `--ctx 262144 --kv q4`：专家槽 333→1825，
   decode 37.6→42.7，28K 34.3→38.1；再加 `--chunk 2048` → 44.3/40.0。
   这证明 Qwen4 的稀疏注意力只读被选中的行，KV 过 PCIe 不是灾难。
3. **iq3_xxs 是 32GB 上的质量甜点**（ISTA-DASLab 独立复测）：
   IQ2_S 95.3%、Q2_K_XL 96.0%、**IQ3_XXS 100.2%（对 BF16）**、IQ3_S 98.4%。
   Unsloth：IQ4_XS 17.7GB/KLD 0.0532，IQ3_XXS 14.4GB/KLD 0.0760，IQ2_XS 10.4GB/KLD 0.1616。
   因此 500K 档优先 IQ3_XXS，而不是直接掉到 IQ2。
4. **MTP 在 8GB 上不是免费的**：官方 Q8_0 draft 1.9–2.5GB 显存会把专家缓存挤没，
   多份报告里 MTP 反而慢 2–3 倍。本机把 MTP 压到 1.07GB 后才转为正收益
   （短问答 41–43 → 66–70）。
5. **预填充 chunk 不要用 `auto` 的最小值**：Vibed-Strata 在 8GB/32GB 上实测
   `--prefill auto` 有时选小 chunk，损失最多 40% prefill；它按日志里的
   “prefill plan: chunk N” 手动钉住（128K 7168，256K 5888）。
   本机 512K 档 auto 选 2048，值得试 4096。
6. **k8v4 + 流式 KV 是陷阱**：Strata 官方记录 128K 时 k8v4 25.8 tok/s，
   int8/q4_0 58–64。GGUF 路线的自动降级顺序也是 int8 → q4_0，跳过 k8v4。
7. **PCIe x8 主要伤 prefill/TTFT，不直接砍 decode**：
   #4610 同机换链路：prefill −16–22%，decode 不变；#6340 x8 上 follow-up TTFT 慢 14–29%。
   本机 decode 低主要是专家字节/token、常驻内存和热专家命中，不是单纯 x8。
8. **Windows WDDM 在 ~7,770MiB 会静默分页**，之后速度掉到个位数。
   保持 300–500MiB 空闲；`--vram-reserve-mib 384` 是底线。
9. **1M 在 32GB 上不现实**：公开的 900K 报告用 q4 KV 仍只剩 18 tok/s；
   1M 明确“does not fit 32GB”。512K 是本机合理上限。
10. **不要在这台机器上试 vLLM / SGLang / TensorRT-LLM / KTransformers / MLC / ExLlamaV2**：
    它们要么要求 17–40GB 权重常驻，要么是 layer/UVA/上传式 offload，
    在 PCIe x8 + 8GB 上是负优化。

## 二、20+ 项目/线程速查

| 项目/线程 | 硬件 | 实测上下文 | 速度 | 结论 |
|---|---|---|---|---|
| wiseaser/qwen4-35b-on-8gb-vram-80toks | 3060 8GB x16 / 32GB DDR4 | 128K–630K | 80.5@100K，74@200K，62.6@630K | 本机的主要参照；MTP+mmap+prefill auto+vram 384 |
| HF #57 PHDowl | **4060 Ti 8GB** / 32GB DDR5 | 32K/64K/128K | 62.7/53.7/55.1 | 同卡同内存级别；MTP off，q8 KV |
| norn010/qwen4-local-strata-thai | 4060 Ti 8GB / 32GB | 128K | 44.6 code / 41.6 prose | MTP 反而慢；`--ple-io direct` 释放 10.7GB |
| HF #29 davbarro | 4060 8GB OCuLink x4 / 59GB | 65K | 51.3–55.1 | x4 也能 50+，说明 decode 不全靠链路 |
| jincheng/qwen4-35b-a3b-8gb-128k | 4060 8GB / 32GB | 1M | 42.4/33.75/26.36/14.1 @32K/128K/256K/1M | 1M 只有 14 tok/s |
| Sisyphbaous 4070 Laptop 8GB | 8GB / 32GB | **512K** | 30.6，prefill 1112 | 官方 Strata 512K 的现实值 |
| Vibed-Strata fork | 4070 Laptop 8GB / 32GB | 128K/256K/512K/900K | 60/60/47/18 | 0.2.14 每 token 计算路径更快；512K 47 |
| PolyStrata BasinKV | 5060 Laptop 8GB / 32GB | 8K/256K | 50.0/33.6 | 256K 可用，但比 Strata 慢 |
| RustingStrata #57 | 4060 Ti 8GB / 32GB | 32K/64K/128K | 62.7/53.7/55.1 | 与本机同档，MTP off |
| Strata #5187 | 2×4060 Ti 16GB x8 | 256K | 55–65 | 16GB 卡才适合 256K+ |
| Strata #6666 | 4060 Ti 16GB / 64GB | 512K/1M | 42/33.3 | 16GB 卡才能 1M |
| Strata #8059 | 3060 12GB | 131K/256K | 75–88 / 61.1 | 12GB 卡是另一个世界 |
| Strata #6143 | 2×4060 Ti 16GB x8 | 256K | +16% 槽位只 +2% decode | 容量不直接买速度，字节/token 才买 |
| Strata #4610 | 同机 Gen3/Gen4 | 20K–100K | decode 不变，prefill −16–22% | x8 主要伤 prefill |
| llama.cpp #52 | 5070 Laptop 8GB / 32GB | 128K | 50.5 | llama.cpp 可到 50，但 prefill 低 |
| llama.cpp #57 | 4060 Ti 8GB / 32GB | 64K | 43–44.7 | 同卡 llama.cpp 上限 |
| llama.cpp #14 (7900XT) | 20GB / 32GB | 200K | 35.7–38.5 | 大显存也受长上下文拖累 |
| ebello RTX PRO 1000 8GB | 8GB / 64GB | 278K | 19.5–22 | 64GB 内存也救不了 8GB |
| OdeenChang 5060 Laptop 8GB | 8GB / 实际 14GB | 128K | 22.13 | 内存不足时急剧下降 |
| sergqwer/strata-nvfp4 | 8GB 模拟/4060 Laptop | 512K | 113–118 | 64GB/模拟，不可直接比 |
| MFlashKV fork | 4060 Ti 8GB | 1M（132K 验证） | 40.8–42.7 | 未复现，风险高 |
| lmstudio PLE bug | 8GB | – | 掉 5× | PLE 被误算进显存 |
| Ollama Qwen4 | 8GB | 32K | 个位数–低 | 无 MoE 精细 offload |
| vLLM / SGLang / TRT-LLM | 24GB+ | 1M | 高 | 8GB 不可用 |

## 三、已排除的路线

- `.strata` Compact/Balanced/Ultra 全驻留：Compact 需 12.9GiB 显存，8GB 卡装不下；
  之前实测 Compact 只有 20–24 tok/s。
- `--kv-grow`：要求“所有专家在 RAM”，本机 512K 时不可能；128K 试过直接
  pinned-memory 崩溃。
- `--ram-reserve-mib`：GGUF 路线不支持。
- `--parallel/--batch`：Control 对 GGUF 直接剥掉；8GB 也没有余量。
- 1M 上下文：32GB 装不下 KV + PLE + 专家；900K 也只有 18 tok/s。
- llama.cpp / RustingStrata 作为 500K 主力：同卡 64–128K 只有 43–55，
  500K 预计 30–38，低于本机当前 40.8。
- vLLM / SGLang / TensorRT-LLM / KTransformers / MLC / ExLlamaV2：
  权重常驻或上传式 offload，不适合 8GB/32GB。

## 四、对 v2.1 的直接结论

- 日常档：32K / 256K，IQ4_XS + int8 KV + 14GB 专家 + MTP IQ4_NL/Q4_0。
- 500K 档：IQ4_XS + q4_0 KV + 16K KV 驻显存 + 14GB 专家；实测 300K 40.8 tok/s。
- IQ3_XXS 已实测为负结果：100K prefill **924 tok/s**（IQ4 是 1826），decode 50.3；
  0.1.76 的 IQ3 专家 down kernel 不成熟。500K 档继续 IQ4_XS + q4_0 + `TAIL_SKIP=7`。
- `STRATA_ROUTE_TAIL_SKIP=7` 实测 decode +19–36%，100K/301K/482K 针全部答对；
  作为“快速档”，默认质量档仍保留不跳尾。
