# A05：Qwen4-35B-A3B 量化文件与 llama.cpp 参数交叉复核

> 复核对象：A03 的 `UD-Q3_K_XL` + Q8 KV + Engram/NVMe + CPU MoE + MTP 方案。
> 复核截止：2026-12-07。只抓文本页；外网均经 `http://127.0.0.1:7897`。
> 本稿独立读取 Hugging Face 文件树、Unsloth 文档、ggml-org/llama.cpp 当前 master 源码与 Windows release，不以 A03 的二手表述作为事实依据。

## 0. 结论先行

1. **`UD-Q3_K_XL` 确实存在，A03 没有把名字写错。**
   Unsloth 仓库中它是**两分片** GGUF，精确文件名为：

   - `Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf`
   - `Qwen4-35B-A3B-UD-Q3_K_XL-00002-of-00002.gguf`

   两片总计 **30,881,001,760 bytes = 30.881 GB = 28.76 GiB**。

2. **两个分片不是近似等长模型切片。**
   分片 1 是 **19.36 GB / 18.03 GiB** 的主体权重（含内嵌 MTP）；
   分片 2 是 **11.52 GB / 10.73 GiB**，字节数恰好等于仓库单独列出的 `engram-IQ4_NL.gguf_file`。Unsloth 文档也明确说“GGUF 的最后一个文件是 engram”。因此 32GB 机器的 RAM 预算不能按 30.9GB 全量常驻来算，Engram 必须靠 mmap/按行读取留在 SSD。

3. **按真实文件字节和官方 56,823,261,843 参数计算，`UD-Q3_K_XL` 的实际平均文件 BPW 是 4.348，不是字面上的 3.0。**
   这由动态量化决定：专家大头约 3-bit/4-bit 混合，关键非专家张量、注意力、embedding 等被上采样到更高位宽。仓库文档没有单列这个名字的 BPW；4.348 是“全文件字节 × 8 ÷ 官方总参数”的有效值，属于计算值，不是厂商标称值。
   若把 11.52GB 的 Engram 分片从“主体 BPW”中剔除，并按 Engram BF16 文件反推约 20.48B Engram 参数，则主体分片的有效 BPW 约 **4.26**。

4. **32GB RAM + 8GB VRAM 的首发选择：`UD-Q3_K_XL` 更稳，`UD-IQ4_XS` 是内存放宽后的第一升级项。**
   两者常驻权重大约只差 1.1GB：

   | 量化 | 下载量 | Engram 放 SSD 后权重占用 | 相对 Q3 增量 | Unsloth 公开质量摘要 |
   |---|---:|---:|---:|---|
   | `UD-IQ4_XS` | 32.0GB | **20.5GB** | +1.1GB | 准确率 95.2%，Top-1 同一率 91.83%，Mean KLD 0.0532 |
   | `UD-Q3_K_XL` | 30.9GB | **19.4GB** | 基准 | 准确率 94.0%，Top-1 同一率 91.39%，Mean KLD 0.0569 |

   `UD-IQ4_XS` 的公开分布指标确实更好，但本机基线采样时 31.86GB 内存里只有 **20.7GB available**。Q3 的 19.4GB 模型常驻量还剩约 1.3GB 给 server、页表和短时峰值；IQ4_XS 只剩约 0.2GB，Windows 很容易转入页面文件或把 mmap 权重赶出页缓存。故：

   - **当前这台 Windows、8GB 显卡、实际可用内存约 20.7GB：首发 `UD-Q3_K_XL`。**
   - **若重启并关掉占内存程序后可用 RAM 能稳定到 23GB 以上，或改用 Linux/WSL2：首发可改 `UD-IQ4_XS`。**
   - 不把 `UD-Q4_K_XL`（24.7GB 常驻）作为 Windows 32GB 的默认首发；它需要近乎“整机只为模型服务”的内存状态。

5. **A03 的参数大方向正确，但首跑命令应改两处。**
   - `--cache-ram 0` 是对的，但它的正式语义是“关闭 llama-server 的 host-RAM prompt cache”，不是直接限制 mmap 模型权重缓存。默认 8192MiB 会额外占匿名内存，从而间接触发 mmap expert 被驱逐。
   - `--moe-cache-mib 1792` 不是 Unsloth 官方推荐值，而且 8GB 卡在保留桌面显示占用后可能过紧。首跑应从 **1024 MiB** 起，再按 128/256MiB 递增；不要一上来锁 1792。
   - 可优先试 `--n-cpu-moe 40` 而不是 `--cpu-moe`。主线语义是“前 N 层的 MoE 专家留 CPU”；Qwen4 主体为 40 层，这样理论上能把第 41 层即 MTP 的专家投影留在 GPU。`--cpu-moe` 则按正则命中所有 MoE 专家张量。由于 Q3 文件里 MTP 的具体 tensor tag 未逐张验证，此条列为待真机 A/B 的优化项，不当作已证结论。

6. **MTP 参数名准确，但“depth 1”是保守首发，不是当前主线的唯一默认。**
   - 类型：`--spec-type draft-mtp`
   - 草稿深度：`--spec-draft-n-max N`
   - 主线源码当前默认 `N=3`；Unsloth 文档建议默认 `N=2`。
   - 8GB + CPU expert offload + `parallel 1` 的首跑可先用 `N=1`，稳定后再测 `N=2`。
   - 若开 `--parallel 2` 且启用 CUDA graphs，当前 open issue #33673 已有 Qwen4 MTP depth≥2 非法显存访问的 6/6 复现；depth 1、parallel 1 或关闭 CUDA graphs 均正常。

## 1. `UD-Q3_K_XL` 文件树核验

### 1.1 精确分片大小

来源：`A05-unsloth-hf-api-blobs.json`，仓库 revision `400b9113d44de8dfb8541a690aebbeaf8f597d3b`。

| 文件 | 精确字节 | GB（十进制） | GiB |
|---|---:|---:|---:|
| `UD-Q3_K_XL/Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf` | 19,360,743,520 | 19.361 | 18.031 |
| `UD-Q3_K_XL/Qwen4-35B-A3B-UD-Q3_K_XL-00002-of-00002.gguf` | 11,520,258,240 | 11.520 | 10.728 |
| **合计** | **30,881,001,760** | **30.881** | **28.760** |

交叉印证：

- Unsloth 文档量化表写 `UD-Q3_K_XL` 的 Download size 为 **30.9GB**。
- 同一页面写 Engram IQ4_NL 为 **11.52GB**，与分片 2 精确一致。
- 同一页面写 `UD-Q3_K_XL` “Weights with engram on disk” 为 **19.4GB**，与分片 1 四舍五入一致。

### 1.2 BPW 计算

- 官方 `Qwen/Qwen4-35B-A3B` HF API 的 `safetensors.total`：**56,823,261,843** 参数。
- Q3 两片总字节：**30,881,001,760**。
- 全文件有效 BPW：`30,881,001,760 × 8 ÷ 56,823,261,843 = 4.348`。
- Engram BF16 文件 40,960,917,696 bytes，按每参数 2 bytes 反推约 20,480,458,848 个 Engram 参数。
- 非 Engram 主体参数约 36,342,802,995 个；主体分片有效 BPW 约 `19,360,743,520 × 8 ÷ 36,342,802,995 = 4.262`。

说明：这是“文件有效 BPW”，不是把每个 tensor 都设成 4.35/4.26 bit。`UD` 是动态量化，混合位宽；读者不能再用“4.35 × 35B / 8”估下载量，因为真实存储参数还包含约 20.48B Engram 和 MTP。

### 1.3 8GB/32GB 所需 RAM、VRAM 的正确口径

RAM：

- **权重常驻目标：约 19.4GB**（Engram 在 SSD、按行读取）。
- 加上 llama-server 普通 host allocation、Windows 和后台应用：实际整机 RAM 建议至少留到 **27～30GB**。
- 本机 32GB 物理内存够，但“available=20.7GB”时只剩 1.3GB 安全边距，必须 `--cache-ram 0`、关闭浏览器/录屏/大模型应用，并避免视觉 mmproj。

VRAM：

- 官方没有公布 `UD-Q3_K_XL` 的单一最低 VRAM 常数。Unsloth 文档给出 8GB 档使用 `--moe-cache-mib` 的实测表，说明 8GB 卡属于支持档，但不是“8GB 全部可用”。
- 结构上，8GB 卡必须把专家放 CPU，GPU 只装非专家主干、内嵌 MTP、KV 和一部分专家热缓存。
- A03 的 1792MiB MoE cache 不是官方固定要求。首跑应从 **`--moe-cache-mib 1024`** 开始；如果 `nvidia-smi` 峰值仍低于约 7GB，再测试 1280/1536MiB。

## 2. 其他 GGUF 仓库核验结果

### 2.1 ggml-org

仓库：`ggml-org/Qwen4-35B-A3B-GGUF`

- **没有 `UD-Q3_K_XL`。**
- 仅有 `Q2_K`、`Q4_K` / `Q4_K_M`、`Q8_0`，以及独立的 `mtp-...-BF16/Q8_0/Q4_0.gguf` sidecar。
- README 明确：默认 `--lazy-mode auto` 会把 PLE n-gram table 从磁盘懒加载，因此不常驻 RAM。
- 其 MTP 是独立 sidecar；这不能直接套到 Unsloth 的 UD 文件上。Unsloth 的每一种 UD 量化已经内嵌 MTP，不需要 `-md`。

### 2.2 bartowski

仓库：`bartowski/Qwen4-35B-A3B-GGUF`

- **没有 `UD-Q3_K_XL`。**
- 接近的 3-bit 单文件有 `Qwen4-35B-A3B-Q3_K_M.gguf`（29.72GB，README 标 4.22 bpw）、`IQ3_XS`（28.62GB / 4.06 bpw）、`Q3_K_S`（28.62GB / 4.06 bpw）。
- 这些文件不是 Unsloth Dynamic 动态配方，质量表也不同：Q3_K_M 的 Mean KLD 为 0.1291，明显差于 Unsloth UD-Q3_K_XL 的 0.0569，不能只按文件名都是 Q3 就互换。

### 2.3 AtomicChat

仓库：`AtomicChat/Qwen4-35B-A3B-GGUF`

- **没有 `UD-Q3_K_XL`。**
- 接近档位是 `Qwen4-35B-A3B-AD-IQ3_S.gguf`，31.09GB；它不是 Unsloth 文件，质量/内存布局也不同。
- 其 8/12/16GB 低内存实验主要是 **`AD-IQ2_XS` + Linux cgroup + mmap/lazy + CPU-only**，不能直接外推成 Windows CUDA 8GB 的可用承诺。

## 3. llama.cpp 当前主线和 Windows 参数

### 3.1 版本状态

- Qwen4 主支持 PR `ggml-org/llama.cpp#33626`：**MERGED，合并时间 2026-12-03 18:18:57Z**。
- 当前 master commit feed 顶端：`a9d9b7e28652799f30aae1dafb540fb4231bf034`（2026-12-07T15:01:49Z）。
- 最新可见 nightly：**`b13045`**。官方 release 含有 Windows x64 CPU、Windows x64 CUDA 12.4、Windows x64 CUDA 13.5、Vulkan 等 x64 包。
- 因此 Windows 不存在“主线完全没有 Qwen4”的问题；问题主要在具体量化、CUDA graph/MTP depth 和长中文 prompt 的稳定性。
- DFlash2 专用 PR `#33695` 当前仍是 **OPEN**，不能把通用 `draft-dflash2` 文档等同于 Qwen4 DFlash2 已在主线落地。

### 3.2 `--n-cpu-moe`

当前源码准确定义：

```text
-ncmoe, --n-cpu-moe N
keep the Mixture of Experts (MoE) weights of the first N layers in the CPU
```

- 解析器只拒绝 `N < 0`；**源码没有校验上限**。
- 实现是对 `blk.0` 到 `blk.(N-1)` 逐层生成 CPU override。
- Qwen4 主体是 40 个 MoE 层，另有 1 个 MTP 层；因此实际有意义的范围是 **0～40**。
- `--cpu-moe` / `-cmoe` 是另一个参数：按正则把**所有**匹配到 MoE expert 的张量放 CPU。
- 若目标是给 MTP 留 GPU 空间，优先试 `--n-cpu-moe 40`；若目标是确保所有 expert 不占显存，`--cpu-moe` 更直接。两者首跑 A/B 时不要混用后误判。

### 3.3 `--cache-ram`

当前源码：

```text
-cram, --cache-ram N
default 8192 MiB; -1 = no limit; 0 = disable
```

准确语义：这是 **llama-server 在 host RAM 中保存 prompt cache 的上限**，不是“模型 mmap 文件缓存上限”。但该 prompt cache 占普通匿名内存；在 RAM 吃紧时，它会把 mmap 的 CPU experts 从页缓存里挤出去，重新请求时从 SSD/页面文件回读。

本机 32GB 首发必须：

```text
-cram 0
```

该建议有一手复现支持：issue #33970 在当前 master 默认 8192MiB 下，30GB RAM 机器约 20 个不同 prompt 后单请求从数秒恶化到 364 秒；`--cache-ram 0` 后 60 个请求 3.3 分钟完成。该 issue 仍 **OPEN**，所以不能假定默认行为已修。

### 3.4 MoE GPU cache

```text
--moe-cache-mib N
--moe-cache-cpu-share F
```

- `--moe-cache-mib`：GPU 中给“原本放 CPU 的 MoE experts”的热缓存，默认 0。
- `--moe-cache-cpu-share`：缓存 miss 时按比例在 CPU 本地算，其余上传到 GPU；范围 0～1，默认 0。A03 的 0.75 是调优值，不是官方要求。
- 8GB 卡建议 1024MiB 起步；1792MiB 只作为见过稳定余量后的第二档。

### 3.5 Engram / PLE

Unsloth 官方命令的准确组合是：

```text
--load-mode mmap
--lazy-mode on
-ot per_layer_token_embd=CPU
```

- `--lazy-mode on`：对特定大张量按行从磁盘读取；要求 mmap。
- `-ot per_layer_token_embd=CPU`：把 PLE / Engram 指定到 CPU buffer。
- 替换 Engram 精度使用 `--ple <engram.gguf_file>`。
- 这三个参数不是“把 Engram 放入系统 RAM”的意思，相反，目的就是让它留在 SSD 并按行取。

### 3.6 MTP

```text
--spec-type draft-mtp
--spec-draft-n-max N
```

- `N` 的解析器同样只拒绝负数；主线当前默认值是 **3**。
- Unsloth 文档推荐 `N=2`，并说明其接受率约为 depth1 0.89、depth2 0.68、depth3 0.48～0.51。
- Unsloth 的 UD GGUF 内嵌 MTP；**不需要** `-md` 或单独 MTP 文件。ggml-org 仓库则另发 MTP sidecar。
- 当前 issue #33673 仍 OPEN：Qwen4 `draft-mtp` 在 `--parallel 2` + CUDA graphs + depth≥2 下报 CUDA illegal memory access；depth1、parallel1、关闭 CUDA graphs 单一槽位均正常。
- 对本机首发：`--parallel 1 --spec-draft-n-max 1` 是最稳组合；确认 Q3 中文长 prompt 不退出后再测 depth2。

### 3.7 可直接作为起点的参数骨架（不是实测通过承诺）

```powershell
llama-server.exe `
  -m .\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf `
  --ctx-size 16384 `
  --gpu-layers 999 `
  --n-cpu-moe 40 `
  --moe-cache-mib 1024 `
  -ot per_layer_token_embd=CPU `
  --load-mode mmap `
  --lazy-mode on `
  -cram 0 `
  -fa on `
  -ctk q8_0 `
  -ctv q8_0 `
  --cache-type-k q8_0 `
  --cache-type-v q8_0 `
  --parallel 1 `
  --spec-type draft-mtp `
  --spec-draft-n-max 1
```

注：`-ctk/-ctv` 已是短别名；上面同时列出长参数是为了让复核者看清含义，实际命令保留一组即可。不要同时加 `--cpu-moe`。

## 4. 32GB RAM / 8GB VRAM 的量化排序

“风险”按这台 **Windows 32GB + 8GB VRAM + 当前约 20.7GB available** 判断，不是只看文件是否能放下。

### 4.1 32GB 首发真实可用档

| 排序 | 量化 | 常驻权重（Engram 在 SSD） | 适用判断 | 主要风险 |
|---:|---|---:|---|---|
| 1 | `UD-Q4_K_XL` | 24.7GB | 理论最高质量档，但只适合“干净启动、几乎不跑其他程序” | Windows 余量过小；极易触发换页和 mmap expert 驱逐；不推荐当默认 |
| 2 | `UD-Q4_K_M` | 23.7GB | 质量优先的极限档 | 仍要求关后台；KV/视觉必须进一步缩小；Windows 32GB 风险高 |
| 3 | `UD-Q4_K_S` | 22.7GB | 想比 IQ4_XS 再高一点时的尝试档 | 没有官方 8GB 32GB 同配实测；内存余量仍紧 |
| 4 | `UD-IQ4_NL` | 21.6GB | IQ4_XS 的质量补强版 | 下载/常驻都比 IQ4_XS 多约 1.1GB；收益主要是 KLD，不是准确率 |
| 5 | **`UD-IQ4_XS`** | **20.5GB** | **内存放宽后的第一升级项；质量/体积比最好** | 当前 available≈20.7GB 时只剩 0.2GB，Windows 很容易抖 |
| 6 | **`UD-Q3_K_XL`** | **19.4GB** | **本机首发推荐；A03 主推荐成立** | 只剩约 1.3GB 可用内存；中文长 prompt 仍有 Windows 崩溃 open issue |
| 7 | `UD-IQ3_S` | 18.3GB | Q3 仍紧时的第一降档 | 只省约 1.1GB；质量/分布不如 Q3，仍未必解决 Qwen4 Windows bug |
| 8 | `UD-IQ3_XXS` | 17.2GB | 3-bit 的最低常规稳定档 | 准确率高但 KLD/top1 比 Q3 差；小量化有重复循环风险，需 min_p/penalty |
| 9 | `UD-Q2_K_XL` | 16.2GB | 只有 OOM 或严重换页时使用 | 2-bit 质量明显下降；仅“能跑”不等于适合 coding/agent |
| 10 | `UD-IQ2_XS` | 13.0GB | 低内存保底 | 准确率约 93.8%，KLD 0.1616；复杂 agent 任务风险明显 |
| 11 | `UD-IQ2_XXS` | 11.9GB | 极低内存保底 | 93.6%，0.1935；更适合短对话，不适合作为主力 |
| 12 | `UD-IQ1_M` | 10.8GB | 仅展示/试验 | 严重质量退化；Unsloth 提示小量化可能循环 |
| 13 | `UD-IQ1_S` | 9.8GB | 最后保底 | 准确率 89.6%、Top-1 80.1%、KLD 0.3008；不建议本机主力 |

### 4.2 不推荐 Q5/Q6 的理由

Unsloth 量化表给出的 Engram-on-disk 权重：

- `UD-Q5_K_S`：25.9GB
- `UD-Q5_K_M`：27.0GB
- `UD-Q5_K_XL`：27.8GB
- `UD-Q6_K`：29.2GB
- `UD-Q6_K_XL`：30.5GB

这些数值已经接近或超过 32GB Windows 整机可给模型的现实预算。即使“算术上 <32GB”，也没有足够 space 给 Windows、页面表、CUDA host allocation、server 并发和短时峰值。Q5_K_S 可作为一次干净启动的实验项；Q5_K_M 及以上不应进入默认推荐表。

## 5. 与 A03 的差异和裁决

| 项目 | A03 | A05 独立复核 | 裁决 |
|---|---|---|---|
| `UD-Q3_K_XL` 是否存在 | 认为存在 | 存在，两片，30.881GB | 确认 |
| 分片大小 | 只说总下载 28.76GiB | 19.36GB + 11.52GB；后者就是 Engram | 补齐 |
| BPW | 未给 | 全文件 4.348；主体约 4.26 | 新增计算 |
| RAM | 19.5GiB 驻留估算 | 官方 19.4GB 常驻，Windows 整机仍要留 5～8GB | 同意主结论，收紧口径 |
| 首发量化 | Q3_K_XL “最稳” | 当前 available 20.7GB 下确实是 Q3；若可用内存≥23GB 则 IQ4_XS 更值得 | 有条件维持 |
| `--cache-ram 0` | 防止 experts 被驱逐 | 对；但它是关闭 prompt cache，非直接模型页缓存参数 | 校正语义 |
| `--moe-cache-mib 1792` | 直接写入首跑模板 | 1792MiB 非官方固定安全值；首跑 1024MiB | 下调 |
| CPU MoE | `--cpu-moe` | 可用；但 `--n-cpu-moe 40` 可能保留 MTP 专家在 GPU，值得 A/B | 新增待测项 |
| MTP depth | 首发 depth1 | 合理保守；主线默认 3、Unsloth 建议 2，parallel1 稳定后可测 2 | 同意首跑，放宽后续 |
| Windows | 有中文长 prompt 崩溃风险 | #33789 仍 OPEN；最新 b13045 有 Windows CUDA 包不等于已修 | 确认风险 |
| DFlash2 | 专用 PR open | #33695 仍 OPEN | 确认 |

## 6. 最终建议

### 给 32GB + 8GB Windows 的一句话

**首发用 `UD-Q3_K_XL`，不是因为它质量最高，而是因为它是当前可用内存下唯一仍有约 1GB 级安全边距的高质量档。**

第一次成功标准不应是“出现聊天窗口”，而应是：

1. 16K 中文长 prompt 不退出；
2. `--cram 0` 下连续 20～60 个不同 prompt 速度不衰减到分钟级；
3. `nvidia-smi` 峰值 VRAM 低于约 7.2GB；
4. Windows `available RAM` 不持续降到 0.5GB 以下；
5. 上述通过后，再把上下文升到 32K，并测试 MTP depth2。

若 Q3 在中文长 prompt 仍复现 #33789，应该先把“Windows + CUDA + Qwen4 target”判为 blocker，而不是继续降量化到 IQ3/Q2。量化降级主要节省文件/RAM，不能修 CUDA/wrapper 的确定性崩溃。

## 7. 取证文件索引

- `A05-unsloth-hf-api-blobs.json`：Unsloth 文件树、revision、全部分片字节。
- `A05-unsloth-hf-api.json`：无 blob 的仓库基本信息。
- `A05-unsloth-readme.md`：Unsloth HF 模型卡。
- `A05-unsloth-doc.html`：Unsloth Qwen4 使用文档，含硬件表、量化质量表、MTP/Engram 命令。
- `A05-hf-search-qwen4-gguf.json`：HF 仓库横向搜索。
- `A05-ggml-org-hf-api-blobs.json`、`A05-ggml-org-readme.md`：ggml-org 文件树与 lazy PLE/MTP sidecar 说明。
- `A05-bartowski-hf-api-blobs.json`、`A05-bartowski-readme.md`：bartowski 文件树、BPW 和质量表。
- `A05-atomicchat-hf-api-blobs.json`、`A05-atomicchat-readme.md`：AtomicChat 文件树、低内存实验与 MTP。
- `A05-qwen-official-hf-api-blobs.json`：官方 56,823,261,843 参数。
- `A05-llama-master-arg.cpp`：当前 master 参数定义。
- `A05-llama-master-common.h`：`cache_ram_mib=8192`、`moe_cache_size=0`、`moe_cache_cpu_share=0`、draft `n_max=3` 默认值。
- `A05-llama-master-speculative.md`：`draft-mtp`、`--spec-draft-n-max`、`draft-dflash2` 文档。
- `A05-llama-master-commits.atom`：当前 master commit 与时间。
- `A05-llama-pr-33626.html`：Qwen4 支持 PR，状态 MERGED。
- `A05-llama-pr-33695.html`：Qwen4 DFlash2 专用 PR，状态 OPEN。
- `A05-llama-release-b13045.html`：最新 Windows CUDA/CPU/Vulkan x64 release 资产清单。
- `A05-llama-pr-16391-cache-ram.html`：`--cache-ram` 的正式语义与合并依据。
- `A05-llama-issue-33970-ram-evict.html`：默认 prompt cache 导致 mmap expert 驱逐的当前 open 复现。
- `A05-llama-issue-33673-mtp-cuda.html`：Qwen4 MTP depth≥2 + parallel2/CUDA graphs 崩溃的当前 open issue。
- `A05-llama-issue-33789-windows-crash.html`：Windows 中文长 prompt exit 1 的当前 open issue。
- `A05-llama-qwen4exp.cpp`：主线 Qwen4 架构、40 层主体与 PLE 实现。

## 8. 未闭合缺口

### 可补派

1. **Qwen4 Q3 GGUF 的逐 tensor 位宽清单与 MTP 层真实 tag 未核验。**
   现状只用文件字节、Unsloth 文档和主线源码推得“4.35 全文件 BPW / 4.26 主体 BPW”，并推测 `--n-cpu-moe 40` 可把 MTP 层留在 GPU。需要 `llama-gguf-dump` 文本输出或官方 tensor table 才能把这条升为定论。

2. **`UD-Q3_K_XL` + 8GB VRAM 的确切最低/推荐 VRAM 预算没有同配实测。**
   Unsloth 只有 8GB 档解码速度表，未给每个上下文、KV 精度、mmproj 下的峰值 VRAM。需要本机或同卡 RTX 4060 Ti 的 `nvidia-smi` 峰值。

3. **Windows 32GB 下 Q3 与 IQ4_XS 的同机 A/B 未做。**
   当前推荐基于可用内存 20.7GB；若重启后 available 明显提高，IQ4_XS 可能成为更优点。需要同 prompt、同上下文、同 cache 的峰值 RAM/pagefile/tok/s 对比。

### 客观缺口

4. **Unsloth 没有给 `UD-Q3_K_XL` 标称 BPW。**
   4.348/4.262 是计算值；除非发布者补 tensor manifest，否则无法有官方 BPW 单值。

5. **Windows Qwen4 中文长 prompt 退出仍在 open issue，未看到官方修复公告/release note。**
   不能推定最新 b13045 已修，也不能用降低量化来保证修复。

6. **8GB 同配 DFlash2 的结果不存在于主线。**
   本任务只复核 MTP；Qwen4 DFlash2 PR #33695 仍 open，因此本轮不给 8GB DFlash2 可用承诺。

## 9. 抓取 URL

- `https://huggingface.co/api/models/unsloth/Qwen4-35B-A3B-GGUF?blobs=true`
- `https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/raw/main/README.md`
- `https://unsloth.ai/docs/models/qwen4`
- `https://huggingface.co/api/models/ggml-org/Qwen4-35B-A3B-GGUF?blobs=true`
- `https://huggingface.co/ggml-org/Qwen4-35B-A3B-GGUF/raw/main/README.md`
- `https://huggingface.co/api/models/bartowski/Qwen4-35B-A3B-GGUF?blobs=true`
- `https://huggingface.co/bartowski/Qwen4-35B-A3B-GGUF/raw/main/README.md`
- `https://huggingface.co/api/models/AtomicChat/Qwen4-35B-A3B-GGUF?blobs=true`
- `https://huggingface.co/AtomicChat/Qwen4-35B-A3B-GGUF/raw/main/README.md`
- `https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B?blobs=true`
- `https://raw.githubusercontent.com/ggml-org/llama.cpp/master/common/arg.cpp`
- `https://raw.githubusercontent.com/ggml-org/llama.cpp/master/common/common.h`
- `https://raw.githubusercontent.com/ggml-org/llama.cpp/master/docs/speculative.md`
- `https://raw.githubusercontent.com/ggml-org/llama.cpp/master/src/models/qwen4exp.cpp`
- `https://github.com/ggml-org/llama.cpp/commits/master.atom`
- `https://github.com/ggml-org/llama.cpp/pull/33626`
- `https://github.com/ggml-org/llama.cpp/pull/33695`
- `https://github.com/ggml-org/llama.cpp/releases/tag/b13045`
- `https://github.com/ggml-org/llama.cpp/pull/16391`
- `https://github.com/ggml-org/llama.cpp/issues/33970`
- `https://github.com/ggml-org/llama.cpp/issues/33673`
- `https://github.com/ggml-org/llama.cpp/issues/33789`
