# Has Unsloth verified Qwen4-35B-A3B in Unsloth Desktop on Windows 11 with an RTX 4060 Ti 8GB and 32GB system RAM? If not, what is the lowest tested NVIDIA VRAM and system RAM, and what quantization/context was used?

**No—not as a verified one-click configuration.** The docs say Qwen4 runs in Unsloth Desktop on Windows, but they don’t report a test on **Windows 11 + RTX 4060 Ti 8GB + 32GB system RAM**. So that exact setup is a compatibility inference, not a documented verification.

What the docs do establish:

* The lowest NVIDIA VRAM listed in Qwen4’s GPU-cache speed table is **8GB**. The table gives decode rates with and without `--moe-cache-mib`, but doesn’t specify the system RAM, quantization, or context used for that 8GB result.
* The lowest published memory guidance is **17–19GB total memory (RAM + VRAM, or unified memory) for 3-bit**; specifically, try `UD-IQ3_XXS` at **18GB total** with a **short context**. The docs don’t give a numeric context size for “short.”
* The guide also says 3-bit GGUFs can run on 18GB RAM with the 20GB engram on SSD. That is general memory guidance—not a reported test on your exact Windows/GPU/RAM combination.

So the docs provide a **3-bit/short-context low-memory recommendation** and an **8GB VRAM performance data point**, but don’t tie those together into a verified test configuration. See the [Qwen4](https://unsloth.ai/docs/models/qwen4.md) and [Windows](https://unsloth.ai/docs/get-started/install/windows-installation.md).

# Sources:

- [Qwen4 35B-A3B: How to Run Locally](https://unsloth.ai/docs/models/qwen4.md)
- [Install Unsloth on Windows](https://unsloth.ai/docs/get-started/install/windows-installation.md)

