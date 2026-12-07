# A15 取证：8 GB Windows RTX 5060 Ti 的 MTP vs DFlash2

- Repo：<https://github.com/Travellerr0x/qwen4-35b-8gb-vram>
- MTP JSON：<https://github.com/Travellerr0x/qwen4-35b-8gb-vram/blob/main/benchmarks/results/ULT_mtp2_lmNone_t7p_c3950_s094_q4kv.bench.json>
- DFlash2 JSON：<https://github.com/Travellerr0x/qwen4-35b-8gb-vram/blob/main/benchmarks/results/ULT_df2n4_lmNone_t7p_c3450_s094_q4kv.bench.json>

## 共同配置

- GPU：RTX 5060 Ti 8 GB，`sm_120`。
- OS：Windows 11 Pro。
- CPU/RAM：i7-12700F，32 GB DDR5-4800。
- 主模型：`unsloth/Qwen4-35B-A3B-GGUF` `UD-IQ4_XS`。
- 引擎：`llama.cpp b12977`。
- KV：`q4_0/q4_0`。
- Context：32,768；`-np 1`；`-b 2048 -ub 128`。
- CPU：7 threads，mask `0x5554`，`--poll 100 --prio 2`。
- `-lm none --lazy-mode auto`，`--moe-cache-cpu-share 0.94`。
- T=0。

## 两臂差异

| 项 | MTP 臂 | DFlash2 臂 |
|---|---|---|
| Drafter | embedded `draft-mtp` n=2 | external Q8_0 `draft-dflash2` n=4 |
| `moe-cache-mib` | 3950 | 3450 |
| Extra VRAM | MTP head in main GGUF | 411.2 MiB Q8_0 drafter + draft KV/workspace |

## JSON 实测

| Task | Prompt | Completion | MTP tok/s | DFlash tok/s | DFlash gain |
|---|---:|---:|---:|---:|---:|
| code_gen | 132 | 600 | 72.88 | 82.27 | +12.9% |
| prose_explain | 114 | 512 | 61.93 | 66.36 | +7.2% |
| json_structured | 118 | 600 | 74.76 | 80.90 | +8.2% |

接受率：

- MTP：code 355/488，prose 262/496，JSON 363/470。
- DFlash2：code 397/804，prose 289/885，JSON 393/823。

## 限制

- RTX 5060 Ti 的 GDDR7/PCIe 5.0/sm_120 明显强于 4060 Ti 的 GDDR6/PCIe 4.0/sm_89。
- 两臂 MoE cache 不同，且 DFlash n=4 vs MTP n=2，属于部署级近比较而非纯算法隔离。
- JSON 输出被 600-token 上限截断，`json_valid=false`；只能看 decode 速度，不能看 JSON 成功率。
- 未验证 b12977 是否包含 PR #33695 的 Qwen4 `attn_mix` tap。
- 没有中文长 prompt。
