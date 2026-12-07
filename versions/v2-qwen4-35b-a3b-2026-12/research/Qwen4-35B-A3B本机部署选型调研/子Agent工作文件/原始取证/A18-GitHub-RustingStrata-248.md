# A18 取证：RustingStrata issue #248

抓取时间：2026-12-08（Asia/Shanghai）

- URL: https://github.com/RustingStudio/RustingStrata/issues/248
- API: https://api.github.com/repos/RustingStudio/RustingStrata/issues/248
- 状态：`closed`
- 创建：2026-12-06T12:46:21Z
- 更新/关闭：2026-12-07T01:51:51Z
- 作者：WFMinerva

## Issue 正文（原文摘录）

### Environment

- **RustingStrata**: `v1.5.2` (`rustingstrata-windows-x86_64.exe`, Windows x86_64 CUDA)
- **Hardware**: Windows 11, i5-14600KF, RTX 4060 Ti 8GB, 32GB DDR5, NVMe
- **Base Model**: `unsloth/Qwen4-35B-A3B-GGUF` (`UD-IQ4_XS`, 2-shard)
- **LoRA**: `OS-Software/Qwen4-35B-A3B-Uncensored-Heretic-v2-GGUF` (`lora/Qwen4-35B-A3B-Uncensored-Heretic-v2-LoRA.gguf`, 208 MB)

### Observation

Without `--lora`, RustingStrata 1.5.2 runs `UD-IQ4_XS` at 64K (`--kv q8 --threads 8 --mtp 0`) at **~1,486 tok/s prefill / 53.7 tok/s decode** (32K hits **62.7 tok/s**).

With `--lora Qwen4-35B-A3B-Uncensored-Heretic-v2-LoRA.gguf` attached on the exact same machine and config:

- RustingStrata loaded **35 tensors** (+756 MB F32).
- A 512-token warm-up took **51.2 s**, with **7.7 tok/s prefill** and **7.5 tok/s decode**.

For comparison on the same machine with the exact same base model and LoRA file, `llama.cpp b13023` (`-cmoe --moe-cache-mib 1792 --moe-cache-cpu-share 0.85 --load-mode none --lazy-mode auto`) loaded 98 LoRA tensors (`CUDA_Host 55 MiB + CUDA 128.8 MiB + CPU 15 MiB`) and maintained **~23–25 tok/s decode** (peak VRAM 7,493.9 MiB).

## 维护者评论（原文摘录）

> You were right, the adapter on the expert down weights pushed most of the work back to the CPU. Prefill went token by token, CUDA graphs were off, and every expert delta was added on the host after a readback.
>
> Now on CUDA the expert part of the adapter runs on the GPU, and prefill and decode keep their normal fast paths with an adapter loaded. Experts that sit in RAM get their delta in the CPU expert code, so the hybrid offload case is covered too. The numbers match the old path up to float rounding.
>
> On my 3060 with Qwen4 35B A3B Q5_K_M ... prefill went from about 1 tok/s to 300 to 420 tok/s and decode from about 1 tok/s to 37 to 59 tok/s. Without the adapter the same runs give 290 to 390 prefill and 66 to 84 decode ...

> The fix is merged into main now.

## 审计注记

- issue 的主题是 LoRA 导致的掉速；base model 的 53.7/62.7 是对照，不是官方 benchmark。
- issue 正文没有报告 32K 的 prefill、TTFT、冷/热状态、并发或测量次数。
- LoRA 的 7.5 tok/s 和 23–25 tok/s 不能混入 base model 速度表。
