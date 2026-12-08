# NEXT · 接着优化（重装后从这里继续）

> 这是「续做钩子」：任何人（或任何 Agent）看完这一页，就能直接接着上次的进度往下调，
> 不需要重新摸索本机脾气。上次收尾：**2026-12-08 傍晚**。

## 1. 当前最佳已知配置（要复现就跑这几份）

| 档位 | 配置 | 启动 | 实测 |
|---|---|---|---|
| 日常 32K | `configs/32k.json`（int8 KV 全在显存、14 GiB 专家、视觉开、MTP spec2、`--ple-io direct`） | `start-profile.ps1 -Profile 32k -Restart` | 短问答 65–71 tok/s（热），24K 生成 prefill 1924 / decode 72.6 |
| 长文 256K | `configs/256k.json`（int8 KV、`--kv-resident 20480`、`--ple-io mmap`） | `-Profile 256k` | 100K 检索 prefill 1866 / decode 54.2；200K prefill 1759 / decode 42.7–55.7 |
| 100K 最快 | `configs/128k-pcie0.json`（q4_0 + `--pcie-frac 0` + tail skip） | `-Profile 128k` | 100K decode 63.3–65.6，检索 74.4 |
| **500K** | `configs/512k-iq4-fast.json`（q4_0、`--kv-resident 16384`、视觉关、`STRATA_ROUTE_TAIL_SKIP=7`、`STRATA_MTP_ROOM_MIN=32768`） | `-Profile 512k-iq4` | **482,145 tok：prefill 1476.8、decode 53.7（热稳态）、TTFT 326 s、针答对** |

**前提**：启动前空闲物理内存 ≥ 20 GB。低于此值引擎会把 14 GiB 专家预算钳到 5.9–12 GiB，
decode 从 53.7 掉到 8.8–35.5（见第 3 节）。

## 2. 引擎旋钮（0.1.76 已核对存在，`strata.exe --help`）

`--prefill` / `auto:16384|auto:32768`（另 `STRATA_PREFILL_AUTO_MAX`）、`--prefill-head-alias`、
`--short-read N`、`--spec N`、`--spec-min-p P`、`--expert-cache N|auto`、`--expert-cache-per-layer`、
`--expert-profile P`、`--expert-profile-save P`、`--expert-profile-save-every MIN`、
`--lookup-max-t N`、`--suffix-draft N`、`--mtp-max-t`、`--lookup-chain K`、
`--kv fp16|int8|q4_0|fp8|k8v4`、`--kv-resident N`、`--kv-grow`、
`--conversation-cache-mib N`、`--conversation-cache-slots N`、`--prompt-cache N`、`--prompt-cache-every N`、
`--pool-workers N`、`--pool-affinity all|auto|p-cores|measure`、`--pool-cores LIST`、`--host-core first|last|sibling`、
`--ram-keep-gib W`、`--resident-experts`、`--mmap-experts`、`--vram-elastic`、`--batch/--slots/--batch-mtp`

外部资料与出处：`research/2026-12-08-strata-500k-survey.md`（含 wiseaser 800K 档、issue #8749、PREFILL_HEAD_ALIAS 文档）。

## 3. 已实测数据（2026-12-08 傍晚，512K ctx，**300K prompt**，全部冷引擎第一请求）

| 臂 | 请求预算 / 起跑空闲 | resident RAM | decode 显存命中率 | prefill | decode | 针 |
|---|---|---|---|---:|---:|---|
| 基线（`512k-iq4-fast`） | 14 GiB，起跑只 ~16 GB → 钳到 5.88 | 5.88 GiB | 10.6% | 1628.3 | **8.8** | ✅ |
| 基线（`512k-iq4-b14`） | 14 GiB，空闲 21.5 GB | 11.57 GiB | 9.9% | 1566.8 | 30.5 | ✅ |
| + `--expert-cache-per-layer` | 14 GiB，空闲 23.3 GB | 13.34 GiB | 9.8% | 1617.3 | 35.5 | ✅ |
| + `--spec 4`（min-p 0.5） | 14 GiB，空闲 23.7 GB | 13.75 GiB | 7.3% | 1504.8 | **43.2** | ✅ |
| `--prefill-head-alias --short-read 0 --vram-reserve-mib 590 --prefill auto:32768` | 14 GiB | — | — | — | **未跑完**（用户要用机器，17:53 中止） | — |
| **热稳态参考**（先跑过 100K/301K 再跑 482K） | 14 GiB | 14.00 GiB | **55.9%** | 1476.8 | **53.7** | ✅ |

⚠️ **这几行不能直接互相比较**：resident RAM 每臂都不同（起跑时空闲内存不同），而 resident RAM 是 decode 的第一杠杆。
想比较某一旋钮，必须让「起跑空闲内存」与「resident RAM」一致，或至少把两者都记进报告。

报告都在 `reports/bench-iq4-512k-*.json`；汇总在 `reports/summary.csv`。

## 4. 未完成实验队列（按预期收益排序，逐条跑）

1. **让冷启动也热：`--expert-profile-save <path>` + `--expert-profile <path>`**
   - 动机：热稳态 55.9% 命中 / 53.7 tok/s，冷启动只有 9.9% / 30.5；差别是专家缓存"学"出来的。
   - 做法：一次会话连发两个 482K 请求（第一个学、第二个测），退出时保存 profile；下次启动预热。
   - 工具：`scripts/bench-multiturn.ps1`（两轮，报 turn2/turn1 速度比）可复用。
2. **`--spec 4` 干净复测**：今天 43.2 tok/s 但 resident RAM 也更高（13.75 vs 11.57）；固定 resident 后与 spec 2 对照。
3. **`--prefill-head-alias`**：把今天没跑完的臂补完（`--short-read 0`、`--vram-reserve-mib 590`；官方 8GB 卡 prefill 292→667）。
4. **`--prefill auto:32768` / `STRATA_PREFILL_AUTO_MAX`**：本机 512K 档 auto 只给 2048；看日志 "super-chunk(s) of up to N" 是否变大。
5. **多轮可用**：`--resident-budget-gib 10` + `--conversation-cache-mib 4096`，用 `bench-multiturn.ps1` 验证第二轮是否复用（现在 482K 会话快照 2.6 GB 一直 skip parking，等于每轮重算 5 分钟）。
6. **KV 交换**：`--kv int8 --resident-budget-gib 10` 在 480K 是否划算（RAM 持平、专家少 4 GiB）。
7. **CPU 池**：`--pool-affinity measure`、`--host-core sibling`（7800X3D 单 CCD + 3D 缓存）。

## 5. 实验纪律（不遵守就白跑）

- **一次只改一个变量**；每臂先 Stop-All 再启动，等 READY。
- **必记三项**：① 起跑前 `FREE-RAM-GB`；② `/metrics` 的 `expert_slots` / `vram_free_mib`；③ 引擎日志的 `resident RAM:` / `decode expert cache hit rate` / `prompt ... tokens =`。
- **300K prompt 迭代，482K 定稿**（300K 一轮约 8–10 分钟，482K 约 12–14 分钟）。
- 基准必带 `BENCH_NONCE=[guid]`，否则会话缓存会把冷启动测成热启动。
- **冷启动数字 ≠ 稳态数字**，报告里写明第几个请求。
- 显存只剩 < 500 MiB 时 prefill 可能直接失败（`the token id upload failed`）；先抬 `--vram-reserve-mib` 或降 `--max-context`。
- 跑 500K 前关浏览器/微信；门槛是 `FreePhysicalMemory ≥ 20 GB`。