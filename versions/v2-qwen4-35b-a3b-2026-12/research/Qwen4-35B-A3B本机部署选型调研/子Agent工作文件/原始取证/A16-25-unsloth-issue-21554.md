Title: [Bug] Your GPU not detected! APP crash qwen4 start

URL Source: https://github.com/unslothai/unsloth/issues/21554

Published Time: 2026-12-05T08:21:58Z

Markdown Content:
[![Image 1: @gitmeatarru](https://avatars.githubusercontent.com/u/206706284?v=4&size=48)](https://github.com/gitmeatarru)

## Environment

*   Unsloth desktop application (`unsloth` deb 0.1.929-beta) Unsloth web UI (`unsloth studio`) Unsloth CLI Python package or notebook Colab or Kaggle  

**OS:** Ubuntu 26.04.1 LTS, kernel 7.0.0-44-generic, KDE Plasma / Wayland, Mesa 26.0.8.  
**GPU:** AMD Ryzen 7 PRO 8845HS + Radeon 780M iGPU (Phoenix, gfx1103, 12 CU). Backend: **ROCm/HIP** (runtime detected, no `/opt/rocm` SDK tree). 4 GiB dedicated VRAM + 24 GiB GTT, 27.8 GiB RAM, 5 GiB swap.  
**Versions:** Unsloth 2026.12.3 · unsloth_zoo 2026.12.2 · llama.cpp b12966-mix-e49c75f (rocm asset `gfx110X`) · Python 3.13.17 · transformers 5.5.4 · trl 0.23.1 · peft 0.18.1 · accelerate 1.16.0 · datasets 4.3.0 · **PyTorch: not installed**.

## What happened?

Two problems, the second follows from the first.

**1. The installer never installs a GPU backend, so the app reports no GPU at all.** On this AMD gfx1103 machine the installer picks `gpu_branch=no_torch`, `torch_index_family=none` and explicitly skips PyTorch, even though it correctly detects the Radeon 780M and the ROCm runtime. The resulting venv has no `torch`, so the backend falls back to CPU and cannot enumerate any GPU. The UI reports that there is no GPU.

**2. Loading Qwen4-35B-A3B Q4_K_M (33.5 GB GGUF) kills the app.** Because no GPU is enumerable, the load is planned with no device info and no memory budget; `llama-server` is SIGKILLed by the OOM killer and the desktop app's own systemd unit ends failed with result `oom-kill`.

**Steps to reproduce:**

1.   Install Unsloth Desktop 0.1.929-beta on Ubuntu 26.04 with an AMD 780M iGPU and ROCm runtime (no `/opt/rocm` SDK tree).
2.   Observe the installer branch: `skip_torch=true`, `gpu_branch=no_torch`, `torch_index_family=none`, `skipping PyTorch (--no-torch or Intel Mac x86_64)`, and later `Hardware detected: CPU training backend (no PyTorch/MLX GPU backend available)`. The app shows no GPU.
3.   In Studio, load `Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf` (native context 1048576).

**Expected behavior:**

On Linux with a supported AMD GPU and ROCm runtime present, the installer should install a ROCm/HIP PyTorch build (or clearly tell the user why it refuses and how to get a GPU backend). The app should enumerate the Radeon 780M and use it. Loading a model should never take down the desktop app.

**Actual behavior:**

No GPU is ever available; model load runs with `GPUs free: []`, `selected: None`, and then `llama-server` is killed with signal 9 while the app itself is also terminated:

```
systemd: app-Unsloth@....service: Main process exited, code=exited, status=143/n/a
systemd: app-Unsloth@....service: Failed with result 'oom-kill'.
systemd: app-Unsloth@....service: Consumed ... 20.1G memory peak, 663.2M memory swap peak.
```

**Model and operation involved:**`Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf` (55.52B params, 256 experts / 8 used) — GGUF inference, model load.

## Diagnostics and logs

Installer branch decision (the root cause of "no GPU"):

```
[TAURI:DIAG] platform=linux arch=x86_64 python_version=3.13 skip_torch=true mac_intel=false gpu_branch=no_torch torch_index_family=none
  gpu            AMD Radeon 780M Graphics (gfx1103)
                 ROCm: runtime detected (no SDK tree at /opt/rocm)
[TAURI:STEP] Installing PyTorch
                 skipping PyTorch (--no-torch or Intel Mac x86_64).
  deps           ... dependency overrides (skipped, no torch) ... torchcodec (skipped, no torch)
```

Backend after install:

```
Hardware detected: CPU training backend (no PyTorch/MLX GPU backend available)
[backend] Event: Unsloth could not enumerate any GPU, so this load was planned without device information: torch is not importable, so no GPU could be enumerated
[backend] Event: GGUF size: 33.5 GB, est. KV cache: 25.2 GB, context: 1048576, GPUs free: [], selected: None, --fit: on
```

llama-server launch and death:

```
llama-server -m .../Qwen4-35B-A3B-Uncensored-Q4_K_M.gguf --parallel 4 --flash-attn on \
  --no-context-shift -c 1048576 --fit on --kv-unified --jinja --ctx-checkpoints 5 --reasoning on

ggml_cuda_init: found 1 ROCm devices (Total VRAM: 24576 MiB):
  Device 0: AMD Radeon 780M Graphics, gfx1103 (0x1103), VMM: no, Wave Size: 32, VRAM: 24576 MiB
common_params_fit_impl: projected to use 51223 MiB of device memory vs. 24428 MiB of free device memory
common_params_fit_impl: context size set by user to 1048576 -> no change
common_fit_params: successfully fit params to free device memory
load_tensors: loading model tensors, this can take a while... (load_mode = none)
[studio] attempt end reason=exited exit_code=-9
```

OOM:

```
oom-kill:constraint=CONSTRAINT_NONE,...,global_oom,task=llama-server,uid=1000
Out of memory: Killed process (llama-server) ... shmem-rss:20290892kB ... oom_score_adj:200
```

UI error:

```
RuntimeError: llama-server was stopped by the operating system (signal 9), most likely out of memory.
Try a smaller or more quantized GGUF, lower the context length, or free memory (on WSL, raise the memory limit in .wslconfig).
```

## Additional context

1.   The PC's hardware is fully supported by ROCm (`rocminfo` shows `gfx1103`, `amdgcn-amd-amdhsa--gfx1103`, 12 CUs), but the installer classified the machine as "no torch" while simultaneously printing the detected GPU. The `no_torch` branch looks like a mis-detection on Linux+AMD rather than a deliberate CPU-only install (`--no-torch` was not passed by the user).
2.   Because the GPU is missing, llama.cpp is the only thing that touches the hardware at all; it does find the device (`found 1 ROCm devices`), but Studio itself plans the load blind (`GPUs free: []`) and keeps the GGUF's native 1M context, whose KV cache alone is 25.2 GB.
3.   The reported `Total VRAM: 24576 MiB` is GTT (host RAM); dedicated VRAM is 4096 MiB. On APUs this makes the fit step plan 21 layers into memory the OS also needs — that is what triggers the global OOM.
4.   Error text suggests a WSL `.wslconfig` fix on native Ubuntu.
5.   The desktop app should not die with the model load; here the whole systemd unit failed with `oom-kill` (20.1G peak).
6.   `--fit` reports "successfully fit params to free device memory" right before the load is killed, so the fit heuristic is the failing component, not tensor loading.
