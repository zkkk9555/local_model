# 8GB 显存跑 Qwen4-35B-A3B 500K+ 上下文：Strata 配方调研

调研日期：2026-12-08 · 本机基准：RTX 4060 Ti 8GB（PCIe 4.0 x8，13.4 GB/s）/ Ryzen 7 7800X3D / 32GB DDR5-6000 / Win11 26300 / driver 591.86
引擎：Strata 0.1.76 CUDA13（shape `q4_lite`），控制面 0.1.75.2；模型 Unsloth Qwen4-35B-A3B UD-IQ4_XS + native pack，MTP 压为 `rt-iq4nl-q4emb`
当前 512K 档实测（482,145 tok）：prefill 1477、decode **53.7**、TTFT 326s；`--kv q4_0 --kv-resident 16384 --resident-budget-gib 14 --ple-io direct --prefill auto --vram-reserve-mib 384`、`STRATA_ROUTE_TAIL_SKIP=7`、`STRATA_MTP_ROOM_MIN=32768`、`--spec 2`

> 标记：**✅已核实** = 上游文档/issue/实测报告里明确写出；**⚠️推测** = 由已验证数据推断，本机尚未实测。
> 本轮**没有**在本机启动引擎跑基准，判断来自 `engines/strata-niko/control/` 的源码与本机历史实测。

---

## 0. 一句话结论

「500K+ 上下文 + 8GB 卡」在官方与社区手里只有**三条互相独立的加速轴**，本机目前只吃到一条半：

1. **prompt 路径的 chunk 太小**（8GB 卡的天然瓶颈）→ `--prefill-head-alias` 是找到的**最大单点**（官方 8GB 卡实测 prefill 中位 +125%）。
2. **MTP 置信阈值 + spec 深度没配对**（`--spec-min-p 0.5` 是开关，不带它把 spec 提到 3/4 几乎白给）→ 8GB 卡上官方实测 **+12% decode**。
3. **KV 格式与 resident 预算的取舍**（我们 q4_0 是内存最省但精度最差、prompt 读最慢的一档）。

而 `630K @ 62.6 tok/s`（wiseaser，3060 8G / 32G）**不是**为 500K 专门调的：那是**800K 档**，`--max-context 1048576 --kv k8v4 --kv-resident 20480 --prefill auto --vram-reserve-mib 384 --expert-cache auto --spec 2` 的一整组组合。

---

## 1. 可执行配方（按优先级，可直接在本机试）

### P0-1 `--prefill-head-alias`（预期 prefill/TTFT 收益最大）✅上游实测 / ⚠️本机待验证

- 官方页：`docs/PREFILL_HEAD_ALIAS.md`（"Lend the output head's VRAM to the prompt path"）
- 机制：输出头（native head）与 prompt buffer **从不同时使用**；prompt 期间把 head 的显存借给 prompt 路径，decode 前再装回（重装 ~255 ms）。借到后 auto chunk 从 512 升到 **2048**。
- 8GB 卡实测（RTX PRO 2000 Laptop 8,151 MiB / WDDM / 262K ctx）：同一 29,854-token prompt，chunk 512 → 292.5 tok/s；chunk 2048 + head alias → **667.1 tok/s**。
- **硬性前提**（引擎会拒绝）：必须 `--serve`、单卡、不带 `--batch`、不带 `--pipeline-windows`、`--short-read 0`、**必须有 `--mtp`**、不能固定 `--expert-cache` >1。
- 代价：短 prompt（≤512 fresh token）每次多 0.6–0.75 s；decode 期间空闲显存可能压到 0 MiB（WDDM 下会开始分页）。
- **本机动作**：0.1.76 的 `--help` 里**确认存在**该 flag（已核对）；把 `--prefill auto` 保留、加 `--prefill-head-alias --short-read 0`，同时把 `--vram-reserve-mib` 抬到 ~590。

### P0-2 `--spec 3/4` + `--spec-min-p 0.5`（必须成对）✅上游 8GB 实测

- 依据：issue #8749（RTX 4070 Laptop 8GB，UD-Q4_K_XL，64K int8 KV）：同一张 8GB 卡上 `--spec 2` = 55.4 tok/s，`--spec 4 + --spec-min-p 0.5` = **62.1（+12%）**；不带 min-p 0.5 时窗口 3/4 的接受率掉到 47–56%。
- 本机现状：setup 注入的是 `--spec 2 --spec-min-p 0.5`（min-p 已经是 0.5）；**缺的是把 spec 提到 3/4**。
- 本机动作：`--spec 4`（先 3 再 4，逐档看 `drafts accepted` 与 decode）。

### P0-3 chunk 侧减重 ✅DETAILS opt-in 表

- `STRATA_PF_GROUP_SCRATCH=1`、`STRATA_PF_HC_REGION=1`：释放 0.3–0.5 GiB 借出槽位让 auto chunk 变大（官方在模拟 8G 卡上 +7~11%，配 `STRATA_PREFILL_CPU_SHARE=0`）。
- `--prefill auto:8192` / `auto:16384` / `auto:32768`（或 `STRATA_PREFILL_AUTO_MAX`）：本机 512K 档 auto 只选到 2048；P100 上 64K 读从 200.7 s → 186.4 s。
- ⚠️ 这两个环境变量在本机 0.1.76 的 `--help` 里**没有出现**（可能在 `data/settings-register.json` 里但未公开），需要实测确认生效。

### P2 KV / resident 预算交换（非免费）

482K 时 KV 的 RAM 成本（官方 5,760 / 8,160 / 10,560 B/token × 13 层）：int8 ≈ 6.6 GB、k8v4 ≈ 5.1 GB、q4_0 ≈ 3.6 GB。
所以可以试 `--kv int8 --resident-budget-gib 10`（RAM 持平，KV 多 3 GB、专家少 4 GiB）→ prefill 升、decode 降。
⚠️ **关键冲突**：本机 `strata_control/qwen4_fit.py` 明写 **GGUF 包跳过 k8v4**（"k8v4 decodes at 25.8 tok/s with streamed KV vs 58–64"），这解释了我们的 k8v4 负面结果，但与 wiseaser 800K 档用 k8v4 直接矛盾——只有本机复测能定。

---

## 2. 官方旋钮清单（本机 0.1.76 实测存在）

| 旋钮 | 作用 | 本机是否在用 |
|---|---|---|
| `--prefill-head-alias` | prompt 期间借出输出头显存，chunk 变大 | ❌ 未用（P0-1） |
| `--short-read N` | ≤N 个 fresh token 走 decode 窗口（head-alias 要求 0） | 默认 64 |
| `--spec N` | MTP 每次校验的提议窗口 | 2（setup 写 4） |
| `--spec-min-p P` | 延长窗口的置信阈值 | 0.5（server 注入） |
| `--expert-cache-per-layer` | 每层独立槽位（默认策略只有 2.97% 命中） | ❌（本机实验已试，5.88 GiB 预算下 prefill 崩） |
| `--expert-profile-save P` | 保存自适应层学到的东西，下次预热 | ❌ |
| `--lookup-max-t / --suffix-draft` | prompt 查表投机（本机已生效：suffix drafts 2 windows，4/6 接受） | 默认 |
| `--pool-affinity / --pool-cores / --host-core` | CPU 专家池线程布局（7800X3D 3D 缓存） | 默认 |
| `--kv fp8` | E4M3 K/V，字节数 = int8，CUDA 已验证 | ❌ |
| `--conversation-cache-mib` | 停放会话的 RAM 预算（482K 会话快照 ~2.6 GB，本机一直 skip parking） | 默认=空闲 RAM，最多 8192 |

## 3. 同档案例对照

| 案例 | 硬件 | 关键配置 | 结果 |
|---|---|---|---|
| [wiseaser](https://github.com/wiseaser/qwen4-35b-on-8gb-vram-80toks) | 3060 8G（**x16**）/ 32G DDR4 | 0.1.74，`--max-context 1048576 --kv k8v4 --kv-resident 20480 --prefill auto --vram-reserve-mib 384 --spec 2` | 215K 68.2 / 440K 66.8 / 630K **62.6** |
| issue #8749（同 8GB 档） | 4070 Laptop 8G | `--spec 2` vs `--spec 4 --spec-min-p 0.5` | 55.4 → **62.1** |
| PREFILL_HEAD_ALIAS 文档 | RTX PRO 2000 Laptop 8G | head alias + chunk 2048 | prefill 292 → **667** tok/s |
| 本机（v2.1） | 4060 Ti 8G（**x8**）/ 32G DDR5 | 0.1.76，q4_0 + kv-resident 16384 + 压 MTP | 482K **53.7** |

## 4. 已确认的负面结果

- `--kv-grow` 在 8G 上结构性到不了 500K（issue #8750：~32K cells 就 no VRAM）。
- `STRATA_KVA=1` 只对 Flash-Next 形状生效，对 Qwen4 无效。
- `STRATA_ROUTE_PRIOR=1.5` 明确"不适合长 agent"（长会话会重复）。
- `.strata` Compact 路径在 8G 上慢 4.5–15×。
- 1M 档 + 32G RAM：482K 对话快照 ~7.7 GB 而 park 预算硬顶 8192 MiB ≈ 490K（issue #7044）→ **多轮复用的天花板，不是旋钮能救**。
- `STRATA_ROUTE_TAIL_SKIP=7` 建议保留（RAM-budget 模式 ×1.24 decode），但 agent 工具调用异常时第一个关它（issue #5225）。
- `STRATA_PF_GROUP_SCRATCH` / `PF_HC_REGION`：本机 0.1.76 `--help` 未见，需实测。

## 5. calibrate 的真相（省得再等）

本机 `tools/calibrate.py` 只调：`--pcie-frac`（0/0.2/0.35/0.55/0.75/0.9/1）、`--spec-min-p`（0.3/0.5/0.7）、`--pool-workers`、`--adapt-*`、layer split 的 `--prefill-pipe`。
**必须比默认快 3%（MIN_GAIN=0.03）才写回 run config**，按 PC+模型记、换引擎不继承。
**它不碰 chunk / kv / kv-resident / resident-budget / MTP 窗口** —— 我们最想要的四项只能手工 A/B。

## 6. 待验证假设（本机下一步）

1. `--prefill-head-alias --short-read 0 --vram-reserve-mib 590` 在 524288 ctx 下能否启动（显存余量只有 ~500 MiB）。
2. `--spec 4` 在 500K 档的接受率是否仍 ≥ 60%（短上下文 6/8 接受，长上下文可能更差）。
3. `STRATA_PREFILL_AUTO_MAX=32768` 是否被 0.1.76 识别（看日志的 "super-chunk(s) of up to N"）。
4. q4_0 → int8 的 KV 交换在 **480K** 是否仍划算（RAM 是瓶颈时大概率不划算）。
