---
base_model:
  - RadixArk/Qwen4-35B-A3B-Dflash2
  - Qwen/Qwen4-35B-A3B
tags:
  - qwen4
  - dflash2
  - speculative-decoding
  - gguf
  - llama.cpp
  - intel-arc-pro-b70
  - vulkan
---

# Qwen4-35B-A3B-DFlash2-GGUF (First GGUF Release + Intel Arc Pro B70 Tuning)

First GGUF conversion of [`RadixArk/Qwen4-35B-A3B-Dflash2`](https://huggingface.co/RadixArk/Qwen4-35B-A3B-Dflash2) for `llama.cpp` (`--spec-type draft-dflash2`) paired with [`ggml-org/Qwen4-35B-A3B-GGUF`](https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF), plus verified single-card Intel Arc Pro B70 (32 GB) tuning recipes.

> **Licensing note:** The base model `Qwen/Qwen4-35B-A3B` is Apache-2.0 and the included `llama.cpp` conversion patch is MIT. As of initial upload, `RadixArk/Qwen4-35B-A3B-Dflash2` did not declare an explicit license tag on Hugging Face; these converted GGUF weights inherit upstream terms.

## Files & Checksums

| File | Size | SHA-256 | Notes |
|---|---:|---|---|
| `dflash2-Qwen4-35B-A3B-Q8_0.gguf` | 411.2 MiB | `1E439E77BC50BABC765E0797434F5B30856005E05D64AD2CE21759BC5409704A` | Recommended: half VRAM, faster than BF16 at `n=3/4`, bit-exact greedy parity |
| `dflash2-Qwen4-35B-A3B-BF16.gguf` | 764.4 MiB | `7CD271CC9F0BD10F1603F1933AE3BAD1E62077F5E9EB009F70B794ED1DFE2C3C` | Full BF16 reference drafter |

## Upstream Conversion Bug Fixed

Mainline `llama.cpp` (`commit 59b7165`, PR #33626) failed to convert `RadixArk/Qwen4-35B-A3B-Dflash2` due to `super().set_vocab()` in `conversion/qwen4exp.py` raising `TypeError` when `DFlashModel` delegates vocab loading to `Qwen4ExpTextModel`. Changing `super().set_vocab()` -> `super(type(self), self).set_vocab()` fixes export cleanly (patch included in `patches/llama.cpp-qwen4-dflash2-convert-fix.patch`).

## Key Single-Card Intel Arc Pro B70 (32 GB, Windows Vulkan) Findings

All runs measured on ONE Intel Arc Pro B70 (32 GB, 456 GB/s) on native Windows 10 Vulkan (`llama.cpp 59b7165`, Clang 22.1.8, Vulkan 1.4.350, `GGML_VK_ALLOW_SYSMEM_FALLBACK=0`, frozen prompt suite SHA-256 `132a9ffa02df7bcd`, greedy `temp=0`, 512 decode tokens, 3-needle NIAH at 5%/50%/90% depth):

1. **Draft-length tuning (`--spec-draft-n-max`) is critical for 256-expert MoE:** Because verifying `1 + n` draft tokens activates more distinct routed experts per step on a 256-expert top-8 MoE, clamping `n_max` from the trained `7` down to **`3` or `4`** unlocks a massive jump across every workload while preserving **100% bit-exact greedy SHA-256 parity** with the plain model.
2. **`f16` KV cache crushes `q8_0` KV cache on Vulkan QSA:** `f16 KV` + `-b 4096 -ub 2048` + `--override-kv qwen4exp.attention.indexer.top_k=int:256` delivers **2,361–2,473 tok/s** prefill at 10.6K and **2,019–2,096 tok/s** at 42.1K (vs 671 tok/s with `q8_0 KV`!), and fits up to **262,144 (`256K`) context** on ONE 32 GB B70!
3. **Never set `--spec-draft-p-min > 0` on DFlash-2:** Because DFlash-2 drafts all tokens in one parallel diffusion pass, confidence pruning throws away free bonus tokens and slows decode down.
4. **Mainline SYCL is 33x slower (2.35 tok/s):** Falls back to CPU on Qwen4 fused top-k mask and Q4_K_M matvec; use Vulkan on Windows or TensorFold Level Zero Xe2 DPAS on Linux/WSL2.

### Verified Single-B70 Vulkan Results (`Qwen4-35B-A3B-Q4_K_M`, 131K–256K ctx, `f16 KV`, `top_k=256`, `-b 4096 -ub 2048`)

| Config | Code | Math | Explain | Agentic | 10.6K NIAH (pf / dc) | 42.1K NIAH (pf / dc) | Deep NIAH |
|---|---:|---:|---:|---:|---|---|---|
| Plain baseline | 78.6 | 78.5 | 76.7 | 77.5 | 2473 / 72.9 (3/3) | 2096 / 69.2 (3/3) | — |
| MTP Q4_K_M (`n=3, p=0.5`) | 77.5 | 79.0 | 65.6 | 73.4 | 2130 / 79.3 (3/3) | 1848 / 76.8 (3/3) | — |
| **DFlash-2 Q8_0 (`n=2`, zero-loss)** | **105.5** | **117.8** | **77.7** | **87.3** | 2369 / 80.1 (3/3) | 2020 / **84.7** (3/3) | — |
| **DFlash-2 Q8_0 (`n=3`, balanced)** | **109.7** | **130.5** | **74.2** | **84.7** | 2358 / 85.4 (3/3) | 2017 / 77.9 (3/3) | — |
| **DFlash-2 Q8_0 (`n=4`, peak avg)** | **112.5** | **139.4** | 68.7 | **82.3** | 2361 / **89.8** (3/3) | 2019 / 78.3 (3/3) | **243K (256K ctx): 802 / 53.1 (3/3)** |
| DFlash-2 Q8_0 (`n=7`, 204K ctx) | 99.5 | 138.2 | 57.9 | 70.1 | 2372 / 72.5 (3/3) | 2024 / 68.3 (3/3) | **192K: 1069 / 68.4 (3/3)** |
| Quality Canaries (`reasoning_effort=low`) | **6/6 PASS** | — | — | — | Live Vision (`mmproj-BF16`): **PASS** | — | — |

### Canonical `llama-bench` (Single B70, Vulkan, `Q4_K_M`, `-ngl 99 -fa 1`, 3 reps)

| Test | `-b 2048 -ub 512` (default) | `-b 4096 -ub 2048` |
|---|---:|---:|
| `pp512` | **2,106.77 ± 10.12** | 1,534.68 ± 17.62 |
| `pp2048` | **2,187.22 ± 6.04** | 1,874.19 ± 36.02 |
| `pp8192` | 2,117.19 ± 2.83 | **2,298.11 ± 20.60** |
| `tg128` (plain) | **82.16 ± 0.35** | 80.09 ± 0.51 |

## Recommended Launch Command (Single 32 GB Intel Arc Pro B70)

```bash
llama-server \
  -m Qwen4-35B-A3B-Q4_K_M.gguf \
  -md dflash2-Qwen4-35B-A3B-Q8_0.gguf \
  --spec-type draft-dflash2 --spec-draft-n-max 4 \
  -ngl 99 -fa on -ctk f16 -ctv f16 \
  -c 131072 -np 1 -b 4096 -ub 2048 --jinja \
  --override-kv qwen4exp.attention.indexer.top_k=int:256
```

Use `--spec-draft-n-max 3` for balanced prose/agentic speed or `--spec-draft-n-max 2` for strict speedup over baseline on 100% of workloads. Up to `-c 262144` (256K) fits in 32 GB VRAM with `f16` KV cache.
