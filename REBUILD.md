# 从零重建（REBUILD）· Qwen4-35B-A3B / 8 GB / 500K 上下文

> 目标：**C 盘全部格式化、重装系统之后**，只看 GitHub 上的这个仓库，就能把本机
> （RTX 4060 Ti 8 GB · 32 GB 内存 · Windows）恢复成"500K 上下文可用"的部署。
>
> 本文件里的每个数字都是本机实测或从已装组件里读出来的，不是抄来的；
> 凡是**未验证**的步骤都明确标注。最近核对时间：2026-12-08。

---

## 0. 先决条件（核对过）

| 项 | 本机实测值 | 为什么重要 |
|---|---|---|
| CPU / 内存 | Ryzen 7 7800X3D（8 核 16 线程）/ 2×16 GB DDR5-6000 | MoE 专家在 CPU 上算，内存是第二道墙 |
| 显卡 | RTX 4060 Ti **8 GB**（sm_89，8,188 MiB） | 35B 权重装不下，必须分层 |
| PCIe | **4.0 x8**（实测 13.4 GB/s） | 长上下文专家 miss 的上传带宽减半 |
| 系统 | Windows 11 26300 x64，Secure Boot 关闭 | WDDM 在 ~7,770 MiB 会静默分页 |
| 显卡驱动 | **591.86**（报告 CUDA 12.6） | 0.1.76-cuda13 引擎的 `engine-component.json` 写 **min_driver 580.65**；560.94 会被安装器直接拒绝 |
| 页面文件 | `C:\pagefile.sys` 已分配 11,379 MB | 不能补显存，但影响 commit 上限 |
| 磁盘 | 模型 32 GB + 引擎 8.5 GB，建议放 NVMe（本机 `E:`） | 权重与 PLE 表都在这条盘上被流式读 |
| 启动前空闲内存 | **≥ 20 GB** | 低于此值 `--resident-budget-gib 14` 会被钳到 10.9 GiB，甚至 `pinned-memory-exhausted` |

> 独显不接显示器是优势：模型可用显存接近满 8 GB（桌面基线仅 97 MiB）。

---

## 1. 引擎与控制面（Strata Terminal 0.1.75.2）

引擎**不随仓库分发**，全部来自公开 release：

```powershell
# 一行安装（把 strata 放进 PATH；自带 Python 3.12.15 与全部依赖，不需要 pip/编译器）
irm -TimeoutSec 120 https://github.com/Niko1221/Strata/releases/latest/download/install.ps1 | iex
# 或者手工：下载 strata-terminal-0.1.75.2-windows-x86_64.zip 解压后
.\bin\strata.cmd --help
```

本机落地形态（`engines/strata-niko/`，**该目录 .gitignore，不入库**）：

| 路径 | 身份 |
|---|---|
| `control/` | Control **0.1.75.2**（`BUNDLE.json`），自带 Python **3.12.15**（build 20261009，sha256 `194c8f0d…b93b`），`COMMIT e1fa6a33…` |
| `components/shapes/q4_lite/engine/0.1.76-windows-x86_64-cuda-cuda13/` | 引擎组件 **0.1.76**（`BUILD.json`: commit `f0ba0f79a39f`，CUDA **13.0**，archs 75;86;89;120） |
| `engine/` | 旧的 **0.1.75.1**（CUDA 12.9）——**注意：文档说"0.1.76"只对 components 成立** |
| `install/*.json` | 各档位运行配置（由 setup 写入） |

> **精确身份已钉进仓库**：[`engine-manifest/`](versions/v2.1-qwen4-500k-2026-12/engine-manifest/README.md)
> 存了 BUILD.json、engine-component.json（每个文件的 sha256）、control BUNDLE/COMMIT、
> feed 状态（stable / sequence 150）以及当时的 11 份活动运行配置。重建后逐条比对即可确认"一模一样"。

引擎来源与更新（签名 feed）：

- feed 地址：`https://github.com/Niko1221/Strata/releases/latest/download/strata-feed.json`
- 本机 `components/.updates/state.json`：channel `stable`，**sequence 150**，key_id `5d1bc23abbeffd0d`，checked 2026-12-07T20:38:54Z
- 升级/换版本：`strata update`、`strata components engines`、`strata components use 0.1.76`
- **⚠️ CUDA 12 的引擎在 8 GB 卡上跑 Qwen4 大约慢 9 倍**（0.1.75.2 的 setup.py 明确指出），必须用 CUDA 13 包

---

## 2. 权重（32 GB）· 必须两端同源

来源：**ModelScope `unsloth/Qwen4-35B-A3B-GGUF`**，目录 `UD-IQ4_XS/`。本机逐字节核对：

| 文件 | 字节 | SHA256（本机实测） |
|---|---:|---|
| `Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf` | 20,516,282,464 | `513d029c8c267ee07c9d6742dd9958629bb73d4046604524ce3a6734b813120c` |
| `Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf` | 11,520,258,240 | `419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4` |
| `mmproj-BF16.gguf`（视觉编码器，可选） | 902,822,144 | `db3ccef727493272bd338ca87a3e186caaf5fe442118de1c561f7e07ac15a70e` |

> **🟥 最容易踩的坑：两端同名文件字节不同。**
> HuggingFace 上同仓库的 shard1 大小一样（20,516,282,464）但 SHA256 是 `9ac1d6d2…1832`
> （该仓库 2026-12-07 修订）；shard2 两端一致（`419b9385…`）。
> **整套只能来自同一端。本机用的是 ModelScope 那套。** 混拼会加载失败或算出垃圾。

**一键下载 + 校验**（仓库自带脚本，ModelScope 直连）：

```powershell
powershell -File versions\v2.1-qwen4-500k-2026-12\scripts\download-models.ps1
# 数据根目录不同时：
powershell -File versions\v2.1-qwen4-500k-2026-12\scripts\download-models.ps1 -DataRoot 'D:\AI\Qwen4-35B-A3B'
```

脚本会断点续传、核对字节数、核对 SHA256；哈希清单也单独存在
[`engine-manifest/model-sha256.txt`](versions/v2.1-qwen4-500k-2026-12/engine-manifest/model-sha256.txt)。

落到本机路径（v2.1 的 configs 里是硬编码的，别改名）：

```text
E:\AI\123\Qwen4-35B-A3B\UD-IQ4_XS\   ← 两个 gguf + mmproj-BF16.gguf
E:\AI\123\Qwen4-35B-A3B\StrataData\   ← 由 setup 生成的 pack / prepared / mtp
```

---

## 3. 生成 native pack + prepared + MTP（一条 setup 命令）

`setup.py` 认 "自备 GGUF" 路径（`--gguf-dir`），Qwen4 家族名 `qwen4-35b-a3b`，arch `qwen4exp_q4_lite`：

```powershell
# 推荐：terminal 的 install 子命令（自动区分 shard1/shard2，写 prepared / pack / profile）
cd <终端目录>
.\bin\strata.cmd install --family qwen4-35b-a3b --model UD-IQ4_XS ^
    --gguf-dir "E:\AI\123\Qwen4-35B-A3B\UD-IQ4_XS" ^
    --data-dir "E:\AI\123\Qwen4-35B-A3B\StrataData" ^
    --context 524288 --mtp off --vision yes --yes --no-start
```

等价的底层两步（不经过 setup 的包装时）：

```powershell
cd <终端目录>\control
.\python\python.exe tools\qwen4_split_gguf.py --gguf "<shard1>" --out "<prepared>\trunk40-UD-IQ4_XS.gguf"
.\python\python.exe tools\iq_pack.py --gguf "<trunk40>" --out "<StrataData>\packs\qwen4-35b-a3b-ud-iq4_xs" --compat-bf16
```

它会产出：

| 产物 | 本机实测 | 生成工具（pack 自述） |
|---|---|---|
| `StrataData\packs\qwen4-35b-a3b-ud-iq4_xs\` | dense.bin 0.75 GB + index/tokenizer | `iq_pack` v1 |
| `StrataData\models\qwen4-35b-a3b\prepared\UD-IQ4_XS\trunk40-UD-IQ4_XS.gguf` | 18.55 GB | `qwen4_split_gguf` v1 |
| `…\prepared\UD-IQ4_XS\expert-profile-40x256.bin` | 专家热度画像 | setup |
| `StrataData\mtp\mtp-Qwen4-35B-A3B-Q8_0.gguf` | **2,006,805,984 B**，sha256 `397b01d27efe1fc0f3f53bafb33f9d4f065cb1c22d7e4b5d042823e03b571f89` | setup 从 checkpoint 生成 |

> 说明：`--family qwen4-35b-a3b` 与 `--model UD-IQ4_XS` 由 `strata_control/qwen4_family.py` 的
> `FAMILY` / `GGUF_BUILDS` 保证（本机没有"从零整套跑过"，是分步落地的）；报错时用 `strata launch` 走同一路径。
>
> **MTP sidecar 不在 setup 的自动下载清单里**：`MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf` 要自己从
> 模型仓库的 `MTP/` 目录取（本机 sha256 `397b01d2…1f89`）。

---

## 4. MTP 压缩（本仓库自有脚本，**顺序不可换**）

Q8_0 的 MTP runtime 占 1961 MiB 显存，8 GB 卡上会把专家缓存挤没（实测只有 44 tok/s）。
压到 1073 MiB 后专家槽回到 1138，速度 65–71 tok/s。

```powershell
$M = "E:\AI\123\Qwen4-35B-A3B\StrataData\mtp"
$T = "C:\Project\local_model\engines\strata-niko\control\tools"

# 1) Q8_0 gguf -> runtime（dense 1.07 GB + experts 0.82 GB）
python $T\mtp_qwen4_rt.py --gguf "$M\mtp-Qwen4-35B-A3B-Q8_0.gguf" --out "$M\rt"

# 2) 路由专家 Q8_0 -> IQ4_NL（816 -> 432 MB）
python versions\v2.1-qwen4-500k-2026-12\scripts\mtp_experts_iq4nl.py --rt-in "$M\rt" --rt-out "$M\rt-iq4nl"

# 3) token_embd / output Q8_0 -> Q4_0（dense 1.07 -> 0.60 GB）
python versions\v2.1-qwen4-500k-2026-12\scripts\mtp_dense_q4_0.py --rt-in "$M\rt-iq4nl" --rt-out "$M\rt-iq4nl-q4emb"
```

期望结果：`rt-iq4nl-q4emb\experts.bin` ≈ 432 MB、`dense.bin` ≈ 610 MB，
`conversions.json` 里 `gu_type` 为 20。

---

## 5. 运行配置与启动

配置全部在版本目录（**已入库**，与 `engines/.../install/*.json` 是同一份内容的快照）：

```powershell
powershell -File versions\v2.1-qwen4-500k-2026-12\scripts\start-profile.ps1 -Profile 512k-iq4 -Restart
```

| Profile | ctx | KV | KV 驻显存 | 专家预算 | 用途 |
|---|---:|---|---:|---:|---|
| `32k` | 32768 | int8 | 全在显存 | 14 GiB | 日常最快 65–71 tok/s |
| `128k` | 131072 | q4_0 | 16384 | 14 GiB | 100K 级长文 + `--pcie-frac 0`，63–66 tok/s |
| `256k` | 262144 | int8 | 20480 | 14 GiB | 长文日常（100K/200K） |
| `512k-iq4` | 524288 | q4_0 | 16384 | 14 GiB | 500K 档，482K 实测 53.7 tok/s |
| `512k-iq3` | 524288 | q4_0 | 16384 | 14 GiB | **负结果留档**（IQ3_XXS prefill 只有 924 tok/s） |

启动脚本做的事（等价于手工）：

```powershell
$env:STRATA_COMPONENTS_DIR = "C:\Project\local_model\engines\strata-niko\components"
.\engines\strata-niko\control\python\python.exe serve\server.py --engine strata ^
    --config <config.json> --port 8080
```

---

## 6. 验收（重建后用这 5 条判断成功）

```powershell
# 1) 服务起来了，模型名与 ctx 正确
curl.exe -s http://127.0.0.1:8080/v1/models

# 2) 引擎指标：专家槽、显存余量
curl.exe -s http://127.0.0.1:8080/metrics

# 3) 32K 短问答（期望 65–71 tok/s）
$env:BENCH_NONCE=[guid]::NewGuid().ToString('N')
powershell -File versions\v2.1-qwen4-500k-2026-12\scripts\bench.ps1 -Label rebuild-32k -MaxTokens 128

# 4) 482K 长文 + 中段针（期望 prefill≈1477、decode≈53.7、针答对）
powershell -File versions\v2.1-qwen4-500k-2026-12\scripts\bench.ps1 -Label rebuild-482k -PromptChars 768000 -MaxTokens 64 -Needle

# 5) 报告落盘
Get-Content versions\v2.1-qwen4-500k-2026-12\reports\summary.csv -Tail 5
```

本机基线（重建后数字应与这些**同量级**，不是精确相等）：

| 场景 | prefill | decode | TTFT | 峰值显存/内存 |
|---|---:|---:|---:|---|
| 32K 短问答 | – | 65–71 tok/s | ≈0.2 s | 6.8 GiB / 14.4 GB |
| 24K 长生成 | 1924 tok/s | 72.6 tok/s | 13 s | 6.8 GiB / 15.7 GB |
| 100K 检索/生成 | 1822–1866 | 54–62.6 | 55 s | – / 16.6 GB |
| 301K 生成 | 1636 | 54.1 | 184 s | – |
| **482K 生成** | **1477** | **53.7** | **326 s** | – |

---

## 7. 重建时的硬规矩（都是踩过的坑）

1. **两端权重不混拼**：整套来自 ModelScope（或整套来自 HF）。
2. **必须 CUDA 13 引擎**：CUDA 12 在 8 GB 卡上约慢 9 倍。
3. **驱动 ≥ 580.65**（0.1.76-cuda13 的 `min_driver`），否则安装器拒绝；升级后要重启以免 WDDM 分页。
4. **启动前留 ≥ 20 GB 空闲内存**，否则专家预算被钳到 10.9 GiB 或 `pinned-memory-exhausted`。
5. **一次只改一个变量**；视觉 / 长上下文 / MTP / DFlash2 不同时开。
6. **路径纯 ASCII**，模型放 NVMe。
7. **k8v4 + 流式 KV 是陷阱**（512K 档 300K 只有 39.8 tok/s）；GGUF 路线用 `int8`（≤128K）或 `q4_0`（500K）。
8. **1M 上下文在这台机器上不可能**：KV + PLE + 专家超过 32 GB，公开报告 900K 也只有 18 tok/s。
9. **Strata CUDA 12.4 / RustingStrata 1.7 CUDA 会冻死整机**（2026-12-08 事故，Kernel-Power 41）；本机只用 CUDA13 组件或 Vulkan。
10. **首次请求慢 2–3 倍是正常的**（页缓存 + 专家缓存填充），测速前先 warm-up。

---

## 8. 仓库里哪些东西不入库（必须自己重下）

| 不入库 | 大小 | 来源 |
|---|---:|---|
| `engines/` | 8.5 GB | Strata release + feed（本文 §1） |
| `models/` | 100.5 GB | ModelScope（本文 §2） |
| `logs/` | 116 个文件 | 运行时生成 |

其余（文档、脚本、配置、实测报告 JSON）全部在库里，按 `git clone` → 本文 §1–§6 即可重建。
---

## 9. 恢复点与核对清单

本仓库的「可恢复存档」状态对应 git tag **`v2.1.2-20261208`**（2026-12-08 收尾）。
重装后按下面的顺序核对，任何一步不符就先停下来查，不要继续往后叠加变量：

| 步 | 核对命令 | 期望 |
|---|---|---|
| 1 | `git -c http.proxy=http://127.0.0.1:7897 clone --depth 1 https://github.com/zkkk9555/local_model` | 能看到 REBUILD.md / VERSIONS.md / versions/v2.1-*（**GitHub 直连不通，必须带代理**；或直接下 GitHub 的 zip） |
| 2 | `powershell -File versions\v2.1-qwen4-500k-2026-12\scripts\download-models.ps1` | 4 个文件全部「校验通过」 |
| 3 | 装 Strata Terminal + `strata update` | `components/shapes/q4_lite/engine/` 出现 `0.1.76-windows-x86_64-cuda-cuda13` |
| 4 | 比对 [engine-manifest/BUILD-0.1.76-cuda13.json](versions/v2.1-qwen4-500k-2026-12/engine-manifest/BUILD-0.1.76-cuda13.json) | version `0.1.76`、commit `f0ba0f79a39f`、cuda `13.0` |
| 5 | `strata.cmd install ...`（本文 §3） | 产出 pack / trunk40 / expert-profile |
| 6 | MTP 压缩三步（§4） | `rt-iq4nl-q4emb` 里 experts.bin ≈ 432 MB、dense.bin ≈ 610 MB |
| 7 | `start-profile.ps1 -Profile 32k` | `READY`，且 `/metrics` 的 expert_slots > 600 |
| 8 | `bench.ps1 -Label rebuild-32k -MaxTokens 128` | decode 落在 60–75 tok/s |
| 9 | 冷启动 482K（`-PromptChars 768000 -Needle`） | 针答对；decode 冷启动 30–40、热稳态 50–55 tok/s |

> 第 9 步别拿冷启动数字下结论：同一引擎再跑第二次才是稳态（见 [v2.1 README](versions/v2.1-qwen4-500k-2026-12/README.md) 的「冷启动 vs 稳态」表）。

### 恢复时的最短路径（按时间）

1. 装系统 + 驱动 **591.86**（≥ 580.65）+ 关掉浏览器留出 ≥ 20 GB 内存
2. `git clone` 仓库，读本文件
3. 装 Terminal（一行命令）→ `strata update`（拿 0.1.76-cuda13）
4. `download-models.ps1`（32 GB，本机 ModelScope 测速 14–28 MB/s，约 25–40 分钟）
5. `strata.cmd install`（生成 pack/prepared，写盘约 +20 GB，峰值内存 ~21 GB）
6. MTP 压缩三步（约 3 GB 读写，几分钟）
7. `start-profile.ps1 -Profile 512k-iq4 -Restart` → 按上表核对

**总计**：下载 32 GB + 生成 20 GB + 3 GB，主要成本是下载和一次 pack 生成；没有编译、没有 pip、没有 HuggingFace 账号。
---

## 10. 这套备份本身的用法（每次要做一次新备份时）

把 [`PROMPT-备份至GitHub.md`](PROMPT-备份至GitHub.md) 里 `---` 之间的内容整段发给 Agent 即可。
它规定了：哪些进仓库、哪些只留来源、必须固定哪些身份（引擎组件 sha256 / 模型 SHA256 / feed sequence）、
编码纪律（PowerShell 默认编码会写坏中文）、打 tag、推送后如何自证（浅克隆恢复测试），以及完成判据。

重装后的恢复提示词也在那个文件末尾；重装后想接着调模型，打开
[`versions/v2.1-qwen4-500k-2026-12/NEXT.md`](versions/v2.1-qwen4-500k-2026-12/NEXT.md)。