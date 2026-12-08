# 配置说明

所有配置都指向 `E:\AI\123\Qwen4-35B-A3B` 和压缩后的 MTP runtime
`StrataData\mtp\rt-iq4nl-q4emb`。启动用：

```powershell
powershell -File ..\scripts\start-profile.ps1 -Profile 32k -Restart
```

| 文件 | Profile | 用途 | 关键参数 |
|---|---|---|---|
| `32k.json` | `32k` | 日常/代理，最快 | int8 KV（全在显存）、14GB 专家、视觉、MTP spec2、`--ple-io direct` |
| `128k-pcie0.json` | `128k` | 100K 级长文，最快 | q4_0 KV、`--kv-resident 16384`、`--pcie-frac 0`、tail skip、视觉关；100K 63–66 tok/s |
| `256k.json` | `256k` | 长文日常 | int8 KV、`--kv-resident 20480`、14GB 专家、视觉、MTP、`--ple-io mmap`（实测配置） |
| `512k-iq4-fast.json` | `512k-iq4` | 500K 快速档 | q4_0 KV、`--kv-resident 16384`、视觉关、`STRATA_ROUTE_TAIL_SKIP=7`、`STRATA_MTP_ROOM_MIN=32768` |
| `512k-iq4-quality.json` | — | 500K 保守档 | 同上，但去掉 tail skip；300K 约 40.8 tok/s |
| `512k-iq3-negative.json` | `512k-iq3` | 负结果留档 | IQ3_XXS；100K prefill 只有 924 tok/s |

> 512K 档启动前至少留 20GB 空闲物理内存；否则 engine 会把 14GB 专家预算钳到
> 10.9GB，并可能在 verify 阶段 `pinned-memory-exhausted`。
