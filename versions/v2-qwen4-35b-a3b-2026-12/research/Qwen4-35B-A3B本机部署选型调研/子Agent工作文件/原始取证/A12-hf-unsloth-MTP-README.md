# Qwen4-35B-A3B MTP draft heads

Standalone GGUFs of the official Qwen4-35B-A3B MTP (multi-token prediction) layer, for speculative decoding in llama.cpp.
Every quant in this repo already has an MTP layer built in, so these files are optional.

| File | Precision |
|---|---|
| `mtp-Qwen4-35B-A3B-Q8_0.gguf` | Q8_0 |
| `mtp-Qwen4-35B-A3B-Q6_K.gguf` | Q6_K |
| `mtp-Qwen4-35B-A3B-Q5_K.gguf` | Q5_K |
| `mtp-Qwen4-35B-A3B-Q4_K.gguf` | Q4_K |
| `mtp-Qwen4-35B-A3B-BF16.gguf` | BF16 |

## Benchmarks: updated MTP (Dec 7) vs previous

llama.cpp on one NVIDIA B200, main model UD-Q4_K_XL, 13 prompts (chat, code, math, 8K context), greedy, 384 tokens,
3 draft tokens. Without MTP: 146.6 tokens/s.

| MTP | Acceptance (draft 1 / 2 / 3) | Mean accepted length | Tokens/s | Speedup |
|---|---|---|---|---|
| Previous, built in | 0.87 / 0.49 / 0.16 | 2.51 | 192.1 | 1.31x |
| Updated, built in | 0.85 / 0.68 / 0.54 | 3.07 | 220.8 | 1.51x |
| Previous, `mtp-...-Q8_0.gguf` | 0.87 / 0.49 / 0.15 | 2.51 | 196.0 | 1.34x |
| Updated, `mtp-...-Q8_0.gguf` | 0.85 / 0.68 / 0.55 | 3.07 | 237.9 | 1.63x |

Mean accepted length with the updated MTP is the same across quant sizes (previous to updated, 3 draft tokens):
UD-IQ1_S 2.43 to 3.07, UD-IQ2_M 2.44 to 3.06, UD-Q2_K_XL 2.45 to 3.07, UD-Q4_K_XL 2.51 to 3.07.
The gain comes from draft tokens 2 and 3, so use `--spec-draft-n-max` 2 or higher.

## Use with llama.cpp

Built-in MTP layer:

```bash
./llama-server -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL --spec-type draft-mtp --spec-draft-n-max 2
```

Separate MTP file:

```bash
hf download unsloth/Qwen4-35B-A3B-GGUF MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf --local-dir .
./llama-server -hf unsloth/Qwen4-35B-A3B-GGUF:UD-Q4_K_XL \
    -md MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf --spec-type draft-mtp --spec-draft-n-max 2
```

## Update the MTP layer in files you already downloaded

`graft_mtp.py` downloads only the MTP bytes of each file and patches it in place. It writes nothing unless your file is
byte-for-byte the previous release and the result is byte-for-byte the current one (sha256 checked).

```bash
pip install huggingface_hub
hf download unsloth/Qwen4-35B-A3B-GGUF MTP/graft_mtp.py --local-dir .
python MTP/graft_mtp.py path/to/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf
```
