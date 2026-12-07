# A18 取证：Tona PR #525 的 4060 Ti 8GB / 64GB 测量

抓取时间：2026-12-08（Asia/Shanghai）

- URL: https://github.com/tobias-nawa/tona/pull/525
- 状态：`open`，`merged=false`
- 创建：2026-12-07T12:34:28Z
- 更新：2026-12-07T16:00:38Z
- 标题：perf(backend): add 8 GB CUDA borrowed 2048 prefill, Inkling DSpark guard, and RTX 4060 Ti sweep (#40)
- 自述：AI use: Antigravity (gemini-4-neon) ran the RTX 4060 Ti 8 GB CUDA 6-model sweep ...

## 测试环境（原文）

```text
- CPU: Intel(R) Core(TM) i7-6700 CPU @ 3.40GHz, 4 cores / 8 threads
- GPU: NVIDIA GeForce RTX 4060 Ti, 8.0 GiB VRAM
- PCIe link: PCIe 3.0 x8
- RAM: 62.7 GiB, 59.5-60.3 GiB available before runs
- OS: Ubuntu 24.04.5 LTS
- CUDA 13.2 / driver 595.99.02
```

模型：`Qwen4-35B-A3B-Q4_K_M` + `mtp-Qwen4-35B-A3B-Q8_0.gguf`。

## Raw bench（原文数据）

`tona-cuda-bench`，4096p，`--ctx 4608 --gen 64`，5 runs / 5 warm rounds：

| Model | Prefill warm | Prefill cold | Decode `w=1` | Decode `w=4` | Peak VRAM / placement |
|---|---:|---:|---:|---:|---|
| Qwen4-35B-A3B (`Q4_K_M`) | 785 [785, 786] | 770 [743, 771] | **41.93 [41.90, 42.03]** | 86.34 [86.18, 86.87] | 7,048 MiB, 80.9% hits |

## End-to-end（原文数据）

`tona-server` + `bench-openai.py`，`--ctx 16384`，5 runs，MTP Q8_0：

| Model (drafter) | CSV | Rust | Explain | Tok/pass | VRAM | Load |
|---|---:|---:|---:|---|---:|---:|
| Qwen4-35B-A3B (`mtp-Q8_0`) | **50.2 [34.0, 50.4]** | **44.0 [38.3, 49.5]** | **45.5 [44.0, 45.7]** | 2.49 / 2.58 / 2.01 | 7.05 GB / peak 7,048 MiB | 11.3 s |

## 审计注记

- 42–50 是 MTP/E2E 的任务结果；raw no-spec `w=1` 是 41.93。
- 没有 TTFT 数据；11.3 s 是加载时间，不是首 token 时间。
- 62.7 GiB RAM、Ubuntu、Q4_K_M + MTP、Tona 引擎，与目标 32 GB/Windows/推荐量化不同。
- PR 仍 open，不能当作稳定发行版或最终合并行为。
