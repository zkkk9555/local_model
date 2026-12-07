# A15 取证：PolyStrata #526（RTX 4070 SUPER 12 GB）

- URL：<https://github.com/simplexai-labs/PolyStrata/issues/526>
- HTTP：200。
- 标题：`[Benchmark] Qwen4-35B-A3B on CUDA: embedded MTP vs DFlash2 (RTX 4070 SUPER, RTX 4000 SFF Ada)`
- 状态：OPEN / Backlog。
- 创建：2026-12-06T18:21:26Z。

## 实验设计

同一张 RTX 4070 SUPER 12 GiB、同一 `strata-poly` CUDA 构建、同一主模型，仅切换 DFlash2 与内嵌 MTP：

- Host：Ryzen 7 8745HS，60.6 GiB RAM，Ubuntu 26.04.1。
- Link：Thunderbolt 4 eGPU；PCIe Gen4 x4。
- Engine：`strata-poly` CUDA `sm_89` at `df2c3ff3002c`。
- Model：`SC117/Qwen4-35B-A3B-abliterated-UD-GGUF` `UD-Q2_K_XL`。
- MTP：embedded `blk.40`，Q4_K。
- DFlash2：RadixArk Q8_0，5 layers，block=8，542.1 MiB VRAM。
- Flags：`--kv q8_0 --max-context 196608 --lock-experts --vram-reserve-mib 1024 --threads 8`。
- Thinking off，T=0。

## 结果

| Metric | DFlash2 | Embedded MTP | Delta |
|---|---:|---:|---:|
| Draft acceptance | 45.8% (981/2140) | 71.2% (1031/1449) | +25.3 pp |
| Routed experts in VRAM | 5396/10240 (6.6 GiB) + 542 MiB drafter | 5952/10496 (7.3 GiB) | +556 experts |
| Chat decode tok/s | 80.6 | 92.8 | +15.1% |
| 4K / 16K / 32K prompt tok/s | 796.4 / 1142.0 / 1224.7 | 835.3 / 1154.6 / 1228.3 | +4.9 / +1.1 / +0.3% |
| Agent decode tok/s | 101.3 | 120.2 | +18.7% |
| Agent turn TTFT | 4.74 s | 4.47 s | −5.7% |
| 48.1K prompt decode | 73.5 | 92.0 | MTP faster |
| 97.6K prompt decode | 91.9 | 97.0 | MTP faster |

## 解释

该实验的核心不是 DFlash2 权重本身，而是 12 GB 上 542.1 MiB drafter 挤掉主模型 expert cache：去掉 DFlash2 后，MTP 臂多驻留 556 个 routed experts。实际部署中因此 MTP 在 chat/agent/长上下文均领先。

## 限制

- Linux eGPU，不是 Windows。
- abliterated 派生主模型，不是 stock Unsloth 文件。
- chat/agent 实际上下文未披露；并发未明示。
- 没有质量/正确性门。
