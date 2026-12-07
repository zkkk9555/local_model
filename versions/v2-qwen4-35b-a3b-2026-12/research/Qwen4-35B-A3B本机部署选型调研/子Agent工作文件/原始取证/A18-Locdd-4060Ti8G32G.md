# A18 取证：4060 Ti 8GB + 32GB 同数值 A/B 与 TTFT

抓取时间：2026-12-08（Asia/Shanghai）

- URL: https://www.locdd.com/t/topic/117653
- 页面发布时间：2026-12-07T01:07:39Z
- 标题：RTX 4060 Ti 8GB + 32GB 内存实测 Qwen4-35B-A3B：RustingStrata 1.5.2 vs llama.cpp b13023（64K / 工具调用 / Heretic LoRA 踩坑复盘）

## 固定基线（原文摘录）

- 机器：Win11 / i5-14600KF / RTX 4060 Ti 8GB / 32GB DDR5-4800 / NVMe SSD
- 权重：`unsloth/Qwen4-35B-A3B-GGUF` 的 `UD-IQ4_XS` 双分片（主分片 19.1 GiB + Engram 10.7 GiB）
- 固定采样：`temp=1.0, top_p=0.95, top_k=20, min_p=0, seed=42`，`--reasoning-effort low`，**单并发**
- A/B 条件：同权重、同采样、**4K 输入 / 128 输出，3 次热态中位数**，每 0.5 秒采样显存/内存

## 双引擎 A/B 表（原文数据）

| 引擎 | 上下文 | KV / 缓存 | Prefill (tok/s) | Decode (tok/s) | 整卡显存峰值 | 系统可用内存最低 | 进程 RSS 峰值 |
|---|---:|---|---:|---:|---:|---:|---:|
| RustingStrata 1.5.2 | 32K | q8 / t8 | 1,489 | **62.7** | 8,000 MiB | 6.91 GiB | 14.91 GiB |
| RustingStrata 1.5.2 | 64K | q8 / t8 | 1,486 | **53.7** | 7,993 MiB | 6.46 GiB | 15.09 GiB |
| RustingStrata 1.5.2 | 128K | q8 / t8 | 1,459 | 55.1 | 8,000 MiB | 6.34 GiB | 15.19 GiB |
| llama.cpp b13023 | 32K | f16 / MoE 2048M | 529 | **43.8** | 6,544 MiB | 3.39 GiB | 18.92 GiB |
| llama.cpp b13023 | 64K | f16 / MoE 2048M | 526 | **43.8** | 7,355 MiB | 3.50 GiB | 18.93 GiB |

文章原文的 llama.cpp 命令片段：

```text
-ngl 99 --fit off -cmoe --moe-cache-mib 2048 --moe-cache-cpu-share 0.85
--load-mode none --lazy-mode auto -ot per_layer_token_embd=CPU
-fa on -ctk f16 -ctv f16
```

RustingStrata 启动片段：

```text
rustingstrata.exe serve --model Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf
  --gpu --backend cuda --ctx 65536 --kv q8 --mtp 0 --parallel 1 --threads 8
  ... --cache-ram 0 --auto-unload 600
```

## 长上下文 TTFT（原文数据）

文章写明：EvalScope perf，RustingStrata 64K 上下文，每档 3 次、不同 offset 避开缓存复用、128 token 输出。

| 输入长度 | TTFT 中位数 (s) | Decode 中位数 (tok/s) | 总耗时中位数 (s) |
|---:|---:|---:|---:|
| 1K | 4.03 | 51.3 | 7.09 |
| 8K | 27.68 | 38.1 | 30.66 |
| 16K | 51.81 | 41.1 | 55.00 |
| 24K | 54.40 | 53.9 | 56.26 |
| 32K | 43.31 | 54.9 | 45.62 |
| 49K | 35.74 | 60.2 | 37.48 |

文章原文补充：

> 极端满载 64K 压测时，整卡显存峰值到 8,065 MiB、系统可用内存最低掉到 0.65 GiB。32GB 内存跑 64K 没问题，但开大上下文时最好关掉其他吃内存的大户；求稳日常直接用 32K。

## 审计注记

- 这是 #248 同数值的 fuller write-up；它补出了热态、单并发、内存和 TTFT，但不是第二台独立机器。
- “热态”指模型/运行环境已加载、3 次热态中位数；TTFT 表另用不同 offset 避免 prompt cache 复用，不能把它当成冷启动。
- llama.cpp 的 43.8 与 RustingStrata 的 62.7/53.7 不是同引擎；KV 也不同（F16 vs q8）。
