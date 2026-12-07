# A16｜Ollama、LM Studio、Unsloth Desktop 的 GUI／一键路线复核

> 调查截止：2026-12-07 23:59（Asia/Shanghai；部分页面抓取跨至 2026-12-08 00:05）  
> 目标机：Windows 11、Ryzen 7 7800X3D、32 GB DDR5、RTX 4060 Ti 8 GB  
> 目标模型：`Qwen4-35B-A3B`（约 35B 主体 + 20.5B n-gram/PLE + 约 2B MTP）  
> 口径：只检索文本页，外网经 `http://127.0.0.1:7897`；未下载模型、二进制或视频。  
> 证据：`子Agent工作文件/原始取证/A16-*`；同话题已有 A02/A03/A05/A08/A13 证据仅作交叉引用。

## 0. 结论先行

1. **三条路线都已有 Windows/Qwen4 支持信号，但没有一条能被证明为目标硬件上的“一键可用”。**
   在 Ollama、LM Studio、Unsloth 三个官方 GitHub issue 库中检索 `Qwen4 "4060 Ti" 8GB` 均为 **0 结果**；也没有找到三条 GUI 路线各自的 4060 Ti 8GB + 32GB 端到端日志。[A16-40][A16-41][A16-42]

2. **若只按“低显存下最接近一键”的能力排序：Unsloth Desktop > Ollama > LM Studio。**
   这只是兼容性排序，不是 8GB 实测背书。Unsloth 原生提供 2-bit/3-bit 低内存量化并自动处理 Engram/RAM offload；Ollama 最省步骤但官方库最低只有 Q4；LM Studio 的官方精选 Qwen4 也只有 Q4，且已有 32 GB 内存下 API 失去响应的 open issue。

3. **低内存量化选择**
   - Ollama：官方 Qwen4 库最低为 `qwen4:35b-a3b-q4_K_M`，约 37 GB；未提供 Q2/Q3 标签。更低量化只能自行导入外部 GGUF，已不再是官方一键路线。[A16-12][A16-14]
   - LM Studio：官方精选模型页实际指向 `lmstudio-community/Qwen4-35B-A3B-GGUF`；仓库最低是 `Q4_K_M`（33.60 GiB），另有 Q6/Q8，没有 Q2/Q3。[A16-30][A16-33]
   - Unsloth Desktop：Model Hub 可直接选择 Unsloth 动态量化；官方 Qwen4 文档给出 1/2/3/4/5/6/8-bit 档位，3-bit 约需 17–19 GB“RAM+VRAM 合计”，低内存建议从 `UD-IQ3_XXS`、短上下文起步。[A16-05]

4. **MTP**
   - Ollama：**可调**。`draft_num_predict` 已是官方 Modelfile 参数；设为 `0` 可关闭，打包的 Qwen4 默认深度为 4，已有 Windows 16 GB CUDA 卡实测建议在专家溢出场景优先试 0 或 2。[A16-14][A16-16]
   - LM Studio：**引擎支持 bundled MTP**；0.4.22 加入 MTP assistant drafter，0.4.27 修复切换 bundled MTP 后残留旧 draft model。没有找到 LM Studio 对 Qwen4 的专门 MTP 操作文档，故只能判为“能力存在、Qwen4 GUI 路径弱文档化”。[A16-07][A16-08]
   - Unsloth Desktop：**可调**。Qwen4 GGUF 内嵌 MTP；Unsloth 默认深度 2，GUI 的 Advanced → Speed → Speculative Decoding 可改深度，无需独立 draft 文件。[A16-05][A16-31]

5. **n-gram/PLE offload**
   - Ollama：自动。Windows 实测日志出现 `per_layer_token_embd.weight ... lazy read enabled`；未见官方文档提供 GUI 开关。[A16-16]
   - LM Studio：自动。0.4.29 生成的命令为 `--lazy-mode auto -ot per_layer_token_embd=CPU`；0.4.30 专门改进了 Qwen4 懒加载嵌入表的显存估算，但没有公开“直接控制 PLE 放哪里”的普通 GUI 选项。[A16-07][A16-17]
   - Unsloth Desktop：自动把 Engram 放 SSD，并自动配置 RAM offload；可切换 Engram 精度，但官方 Qwen4 指南没有说明可手动选择其存储层级。[A16-05][A16-31]

6. **已知 OOM/API hang**
   - Ollama：没有找到 Qwen4 + 8GB CUDA 的 OOM/API hang 报告；现有最接近证据是 Windows 11、4070 Ti SUPER 16 GB、32 GB DDR5 的 Q4 专家溢出实测，能推理但 MTP 默认深度 4 对首见 prompt 可慢 15%–32%。[A16-16]
   - LM Studio：**有直接 API hang 记录**。Q4_K_M 在 24 GB RTX 3090 + 32 GB RAM 上因 `mmap+mlock` 与懒加载冲突，空闲 RAM 压到约 0.5 GB，本地 API 直到杀掉 `llama-server` 才恢复；截至抓取时 issue #2703 仍为 open。0.4.30 只明确写了“改进显存估算”，未写修复 mlock/API hang。[A16-07][A16-17]
   - Unsloth Desktop：Windows 曾有 Auto fit 无限找层、界面停在 “Finding a GPU layer split that fits in memory”，报告者在最新更新后确认修复并关闭 #21711；Linux ROCm 的 mmap/内存占用问题 #21549 仍 open，但不属于目标 Windows/CUDA。没有目标 8GB 的 OOM/API hang 日志。[A16-22][A16-23]

7. **最终判断：不能写成“8GB 一键可用”。**
   最稳妥的结论是：
   - **Unsloth Desktop**：目标硬件上“有机会用 3-bit/短上下文跑通”，且 GUI 最接近所需能力，但当前仍是 Beta，缺 8GB 同配实测。
   - **Ollama**：最稳定、最省步骤，但官方最低 Q4 约 37 GB，32 GB 主机内存余量很小，8GB 显存溢出更深，未实测。
   - **LM Studio**：GUI 成熟，但精选模型量化下限高，且有与本任务高度相关的 32 GB RAM API hang，暂不宜作为一键首选。

---

## 1. 当前版本基线

| 工具 | 当前版本／状态 | 发布时间（页面口径） | 与 Qwen4 直接相关的要点 |
|---|---|---|---|
| Ollama | **v0.40.21 stable** | 2026-12-04 | Release notes 首条即 “Qwen4-35B-A3B now available”；Windows 原生支持。[A16-01] |
| LM Studio | **0.4.30 Build 2 stable** | 2026-12-05 | 改进 Qwen4 懒加载嵌入表的显存估算；改进 Qwen4 GGUF 默认参数。[A16-03][A16-07] |
| Unsloth Desktop | **v0.1.930-beta** | 2026-12-07 | Qwen4 Windows follow-up 提速；Qwen4 spill-to-RAM 保持驻留；GGUF 训练等。官方仍标 Beta。[A16-04][A16-06] |

版本判断以官方 release/下载页为准；GitHub API 对 LM Studio/Unsloth 出现共享 IP 限流，因此这两项用官方 changelog、下载页和 `releases.atom` 交叉完成。

---

## 2. 三路线总表

| 能力 | Ollama v0.40.21 | LM Studio 0.4.30 | Unsloth Desktop 0.1.930-beta |
|---|---|---|---|
| Windows 11 原生 | 是 | 是 | 是 |
| Qwen4 官方/精选入口 | `qwen4` 库 | LM Studio Qwen4 模型页 | Qwen4 Model Hub / Chat |
| 最低官方精选量化 | **Q4_K_M，约 37 GB** | **Q4_K_M，33.60 GiB** | **UD-IQ1_S 起，多个 1/2/3-bit 档** |
| 能否在应用内选更低量化 | 否；外部 GGUF 需导入 | 官方精选页否；可用 `lms import` 导入外部 GGUF | 是 |
| MTP | 是；`draft_num_predict`，默认深度 4 | 引擎支持 bundled MTP；Qwen4 专门说明不足 | 是；默认深度 2，GUI 可调 |
| n-gram/PLE 控制 | 自动 lazy read；无文档化开关 | 自动 lazy + CPU override；高级 mmap/mlock/direct I/O | 自动 Engram SSD + RAM offload；可换 Engram 精度 |
| 高级 GPU/MoE offload | 自动调度；未文档化逐专家控制 | 可选 GPU offload；底层参数可高级覆盖 | 自动配置；issue 显示可切 Manual GPU layers / Load mode |
| 已知 32 GB API hang | 未见 Qwen4 CUDA 报告 | **有，open #2703** | Windows Auto-fit 卡住已修；无 8GB 报告 |
| 4060 Ti 8GB + 32GB 实测 | 未找到 | 未找到 | 未找到 |
| 一键/一步程度 | 一条 `ollama run` 命令 | 模型页 “Run in LM Studio” + Load | 下载后 Chat，自动配置 |
| 当前对本机的一键结论 | 不能保证 | 不推荐未验证使用 | 最接近，但仍未验证 |

---

## 3. 逐路线复核

### 3.1 Ollama

#### 版本与入口

- 当前稳定版 `v0.40.21` 于 2026-12-04 发布，release notes 明确加入 Qwen4-35B-A3B。[A16-01]
- 官方 Qwen4 库提供：
  - `qwen4:latest`：36–37 GB
  - `qwen4:35b-a3b`：36–37 GB
  - `qwen4:35b-a3b-q4_K_M`：37 GB
  - `qwen4:35b-a3b-bf16` / `gguf-bf16`：114 GB
  - `qwen4:35b-a3b-nvfp4`：36 GB
- 对目标 Ada 卡，真正现实的官方 GGUF 仍是 Q4；官方库没有 Q2/Q3。[A16-12]

#### 低内存量化

可以选 Q4，但 **没有官方 Q2/Q3**。  
若改用其他仓库的 Q2/Q3，需要：

1. 自行下载 GGUF；
2. 用 Modelfile / `ollama create` 导入；
3. 自行验证 Qwen4 tensor、tokenizer、MTP 与量化文件是否兼容。

这已经不属于“官方模型库一键跑”。官方 Modelfile 参数表能证明自定义入口存在，但不能证明外部低量化会自动保留 Qwen4 的全部能力。[A16-14]

#### MTP

当前官方 Modelfile 参数表已有：

```text
draft_num_predict
```

说明为：有 draft model 时的最大 speculative draft tokens；独立 draft model 默认 4，内嵌 MTP tensor 必须显式设置；设为 0 可关闭。[A16-14]

Windows 16 GB CUDA 卡 + 32 GB RAM 的 issue #20187 实测：

- 使用 `qwen4:35b-a3b`，Q4_K_M，约 36 GB；
- 专家张量溢出到 RAM；
- 打包命令实际为 `--spec-type draft-mtp --spec-draft-n-max 4`；
- `draft_num_predict 2` 在重复 prompt 上更快，但首见 prompt 的收益不稳定；
- 默认深度 4 在首见 chat prompt 上比关闭 MTP 慢约 32%。[A16-16]

因此 Ollama 的 MTP 是**真实可调**，但控制路径是 Modelfile/API，不是已文档化的 GUI 开关。

#### n-gram/PLE offload

issue 的 Windows 日志明确出现：

```text
per_layer_token_embd.weight (13428 MiB) lazy read enabled
```

这说明 Qwen4 PLE 表由运行时自动懒加载；没有找到 Ollama 官方 GUI/参数文档允许用户指定 PLE 常驻 RAM、常驻 SSD 或显式关闭。可理解为“自动管理，不可精细控制”。[A16-16]

#### 已知 OOM/API hang

- 官方 issue 检索未找到 Qwen4 + 4060 Ti 8GB 条目。[A16-40]
- `Qwen4 OOM OR hang OR memory` 检索结果主要是 MLX/Mac 的 PLE、内存增长与并行 slot 问题，不是目标 Windows CUDA。[A16-28]
- 最接近的 Windows CUDA 证据是 16 GB 显卡 + 32 GB RAM，能运行，但更慢、更依赖 RAM 溢出。[A16-16]

**判断：Ollama 的 8GB 风险没有被官方日志证实，也没有被排除。**

### 3.2 LM Studio

#### 版本与官方 Qwen4 入口

- 当前稳定版 0.4.30 Build 2，2026-12-05。[A16-03][A16-07]
- 0.4.30 的 Qwen4 条目：
  - 改进懒加载嵌入表（含 Qwen4）的显存估算；
  - 改进 Qwen4 GGUF 默认参数。[A16-07]
- 模型页宣称最低约 **22 GB 系统内存**，该值来自 `minMemoryUsageBytes: 21500000000`。[A16-26][A16-30]

#### 低内存量化

LM Studio 官方 Qwen4 模型页实际使用：

```text
lmstudio-community/Qwen4-35B-A3B-GGUF
```

该仓库文件只有：

| 文件 | GiB |
|---|---:|
| `Qwen4-35B-A3B-Q4_K_M.gguf` | 33.60 |
| `Qwen4-35B-A3B-Q6_K.gguf` | 47.79 |
| `Qwen4-35B-A3B-Q8_0` 两分片 | 55.87 |

没有 Q2/Q3。[A16-30][A16-33]

因此：

- **官方精选一键页**不能选更低量化；
- 可用官方 `lms import` 导入外部 GGUF，但文档明确把 `lms import` 标为 **experimental**；这属于手动导入路线。[A16-36]

#### GPU/MoE 与 n-gram/PLE 控制

- GUI 支持每模型 GPU offload、上下文、Flash Attention。[A16-11]
- 0.4.21 更新了 mmap、mlock、direct I/O 高级加载设置。[A16-07]
- 0.4.24 加入高级 llama.cpp 参数覆盖，但这是 Engine Protocol/高级能力，不等于普通 GUI 暴露了所有 MoE/PLE 参数。[A16-07]
- issue #2703 捕获的 Qwen4 实际命令包含：

```text
--lazy-mode auto
--n-cpu-moe 0
--n-gpu-layers 23
--load-mode mmap+mlock
-ot per_layer_token_embd=CPU
```

可见 PLE 放置由 LM Studio 自动生成，用户主要看到的是整体 GPU offload、load mode 等。[A16-17]

#### MTP

- 0.4.22 正式加入 DFlash、DSpark、MTP assistant drafter。[A16-07]
- 0.4.27 修复“切换到 bundled MTP 后仍保留之前 draft model”的 bug。[A16-07]
- 当前官方 speculative-decoding 文档仍主要描述“主模型 + 独立 draft model”的普通路径，没有 Qwen4 bundled MTP 的专门步骤或截图。[A16-08]

**判断：引擎有 MTP 能力；Qwen4 GUI 具体入口缺少专门一手说明，不能按“文档已验证”处理。**

#### 已知 OOM/API hang

issue #2703 直接命中 32 GB RAM 场景：

- LM Studio 0.4.29 + Windows CUDA 2.86.0；
- Qwen4 Q4_K_M，36.98 GB；
- 24 GB RTX 3090 + 32 GB RAM；
- `mmap+mlock` 与 `--lazy-mode` 同时使用；
- 空闲 RAM 降到约 0.5 GB；
- LM Studio API 失去响应，直到杀掉 `llama-server` 才恢复；
- issue 抓取时仍为 **open**。[A16-17]

0.4.30 的 release note 只明确提到“改进显存估算”和“Qwen4 默认参数”，没有写已修复 mlock/API hang。不能把估算修复外推成完整修复。

另有 issue #2715：Windows Vulkan 后端在 Qwen4 三个以上并行请求时 `0xC0000005` 崩溃；报告环境剩余显存约 20 GB，更像并发 slot/state race，而不是 OOM。该问题不直接等于目标 CUDA 8GB，但说明 Qwen4 多并发仍有运行时风险。[A02-55]

**判断：LM Studio 当前最不适合作为未验证的一键方案。**

### 3.3 Unsloth Desktop

#### 版本与状态

- 当前最新 release：**v0.1.930-beta**，2026-12-07。[A16-06]
- 官方文档仍明确写 **Unsloth Desktop (Beta)**，支持 Windows。[A16-04]
- v0.1.930 的 Qwen4 相关变化：
  - Windows 上完全在 GPU 的 Qwen4，后续聊天首 token 约快 9 倍；
  - Windows NVIDIA GPU 上，Qwen4 溢出到系统 RAM 时“在 RAM 允许的情况下保持驻留”，示例 RTX 5090 从 73 到 150 tok/s；
  - 继续提供 Qwen4 GGUF / MTP / Engram 优化。[A16-06]

这些是 Windows 利好，但示例不是 4060 Ti 8GB。

#### 低内存量化

官方 Qwen4 指南给出：

- 1-bit：10–11 GB
- 2-bit：12–16 GB
- 3-bit：17–19 GB
- 4-bit：21–25 GB
- 5-bit：26–28 GB
- 6-bit：29–31 GB
- 8-bit：41 GB

并明确：

- 18 GB 总内存可试 3-bit `UD-IQ3_XXS`，短上下文；
- 12 GB RAM+VRAM 用 `UD-IQ2_XXS`；
- 16 GB GPU 用 2-bit 或 3-bit；
- Unsloth 自动把 Engram 放 SSD，减少 30% RAM/VRAM 占用。[A16-05]

Unsloth 文档另有 8GB VRAM 的 MoE cache 速度表：

| VRAM | 开 `--moe-cache-mib` | 正常 |
|---:|---:|---:|
| 8 GB | 95 tok/s | 53 tok/s |

但该表没有给出系统 RAM、具体量化、上下文和日志；不能把它等同于“Desktop 在 4060 Ti 8GB + 32GB 上一键可用”。官方文档问答也确认没有该同配测试。[A16-05][A16-39]

#### GUI 可控项

官方 Qwen4 指南直接支持：

- 在 Model Hub 选择量化；
- 在 Chat 选择 GGUF；
- 自动选择 Engram 位置；
- 自动配置 RAM offload 和多 GPU；
- 默认 MTP depth 2，并可在 Advanced → Speed → Speculative Decoding 修改。[A16-05][A16-31]

GitHub issue 的真实 UI 日志进一步表明：

- #21711 可通过 **GPU allocation = Manual**、固定 GPU layers、固定 context 绕过 Auto fit bug；
- #21549 可把 **Load mode** 改为 `none`，避免 mmap 相关问题；
- #21549 还可调 **MTP draft head maximum**。[A16-22][A16-23]

但官方 Qwen4 指南没有把这些高级控件都写成稳定文档项；它们是“实际 GUI 存在，但文档覆盖不足”。

#### n-gram/PLE

- 自动：Engram 放 SSD，RAM offload 自动配置；
- 可切换 Engram 表精度；
- 未文档化“手动选择 PLE 常驻 RAM / SSD / GPU”的普通开关。[A16-05][A16-31]

#### 已知 OOM/hang

1. **Windows Auto-fit 卡住 #21711**
   - 停在 “Finding a GPU layer split that fits in memory”；
   - 报告者日志路径为 Windows；
   - 根因表现为层计数回绕，持续尝试不合理的层数；
   - 手动 GPU layers 可绕过；
   - 报告者在 2026-12-06 确认最新更新已修，issue 已关闭。[A16-22]

2. **Linux ROCm mmap 问题 #21549**
   - 32 GB RAM、7900 XTX；
   - Auto/mmap 下系统 RAM 看似不增长，速度低到 <1 tok/s；
   - 改 Load mode `none` 后约 40–50 tok/s，更新后 70–100 tok/s；
   - 维护者确认是 Linux ROCm + mmap 页面计入 cache 的问题；
   - issue 抓取时仍 open。[A16-23]

3. **旧引擎不认 Qwen4 tokenizer #21397**
   - b12858 报 `unknown pre-tokenizer type: 'qwen4'`；
   - b12966 起可读；
   - v0.1.930 包含更新/错误提示修复；
   - issue 在 2026-12-07 被重新打开等待用户现场验证。[A16-24]

4. **AMD R9700 Qwen4 GGUF hang #21520**
   - AMD ROCm/Vulkan 路线，不是目标 NVIDIA CUDA。[A16-29]

**判断：Unsloth 的 Windows Auto-fit 卡住已有修复证据；但没有 4060 Ti 8GB 同配日志，不能把“修复”写成“该硬件验证通过”。**

---

## 4. Windows 实际日志对照

| 工具 | 是否有 Windows 日志 | 硬件／上下文 | 能证明什么 | 不能证明什么 |
|---|---|---|---|---|
| Ollama | 是，issue #20187 | 4070 Ti SUPER 16 GB + 32 GB，Qwen4 Q4 | Windows CUDA 可加载；专家可溢出；PLE lazy read；MTP depth 4 有首见 prompt 退化 | 8GB 可加载、峰值 RAM、API 稳定 |
| LM Studio | 是，issue #2703 | 3090 24 GB + 32 GB，Q4 | `mmap+mlock` 可造成内存耗尽与 API hang；估算器曾把 PLE 计入 VRAM | 0.4.30 已完全修复；8GB 可运行 |
| Unsloth Desktop | 是，issue #21711 的 Windows 日志 | Auto-fit 卡住；非目标 GPU | Windows GUI Auto fit 曾会无限找层；手动层数可绕过；后续更新修复 | 4060 Ti 8GB + 32GB 的实际量化、VRAM、RAM、tok/s |

另外，同话题 A08 已找到 **RTX 4060 Ti 8GB + 32GB Windows** 的原始 llama.cpp `UD-IQ4_XS` 实测：32K 约 6.54 GiB VRAM、RSS 约 18.92 GiB、约 43.8 tok/s。[A08]

这份日志很重要，但它运行的是**直接 llama.cpp**，不是 Ollama、LM Studio 或 Unsloth Desktop。不能把直接 llama.cpp 的成功移植成三条 GUI 路线的一键成功。

---

## 5. 目标机可行性与操作边界

### 5.1 可以说什么

- 三款软件都提供 Windows 版本，且都有 Qwen4 支持信号。
- 三款软件都存在某种 MTP 路径；Ollama 与 Unsloth 的参数控制更明确，LM Studio 的 Qwen4 GUI 路径弱文档化。
- 三款软件都会自动处理 Qwen4 的 PLE/Engram；没有一款提供与本任务完全等价的普通 GUI “PLE 固定放 SSD/RAM/GPU”开关。
- Unsloth Desktop 的量化覆盖最适合 8GB 显存；Ollama 与 LM Studio 的官方入口量化下限都太高。

### 5.2 不能说什么

- 不能说 Ollama 在 8GB 上“一键可跑”。官方 Q4 约 37 GB，32 GB RAM 很紧，且没有同配日志。
- 不能说 LM Studio 0.4.30 “已经修好 32 GB API hang”。Release note 只证明显存估算改进。
- 不能说 Unsloth 的 8GB speed table 等于 Desktop 在 4060 Ti 上的端到端结果。
- 不能把 16 GB 显卡、24 GB 显卡、R9700、M5 Max 的结果外推到 4060 Ti 8GB。

### 5.3 若后续真机验收，建议顺序

1. **Unsloth Desktop**
   - 从 `UD-IQ3_XXS` 或 `UD-IQ2_XXS` 起；
   - context 先 8K，文本模式，不加载视觉；
   - 先关闭 MTP，通过后再试 depth 1/2；
   - 若 Auto fit 卡住，手动 GPU layers + 固定 context；
   - 记录 RAM、VRAM、swap/pagefile、首 token、连续请求。

2. **Ollama**
   - 先 `qwen4:35b-a3b-q4_K_M`；
   - `draft_num_predict 0` 首跑，再试 2；
   - 用 `ollama ps` 看 CPU/GPU split；
   - 若 OOM/严重换页，停止，不要用默认 Q4 强行证明“可用”。

3. **LM Studio**
   - 先等 #2703 有 0.4.30 回归结果，或自行用 Q4 做短上下文实测；
   - 将 “Keep model in memory” 关闭，避免 mlock 把懒加载表锁死；
   - 若必须用 Q2/Q3，只能导入外部 GGUF，且需重测 Qwen4/MTP；
   - 不建议作为第一轮 8GB 验收对象。

---

## 6. 证据索引

### 版本／官方文档

- [A16-01] `A16-01-ollama-latest-release.json`：Ollama v0.40.21，2026-12-04。
- [A16-03] `A16-03-lmstudio-download.html`：LM Studio 0.4.30 Build 2。
- [A16-04] `A16-04-unsloth-desktop.md`：Unsloth Desktop Beta、Windows 支持。
- [A16-05] `A16-05-unsloth-qwen4.md`：Qwen4 量化表、MTP、Engram、8GB 速度表。
- [A16-06] `A16-06-unsloth-releases.atom`：v0.1.930-beta，2026-12-07。
- [A16-07] `A16-07-lmstudio-changelog.html`：LM Studio 0.4.30/0.4.27/0.4.22/0.4.21。
- [A16-08] `A16-08-lmstudio-speculative.md`：LM Studio speculative decoding 通用文档。
- [A16-11] `A16-11-lmstudio-per-model.md`：每模型 GPU offload、context、Flash Attention。
- [A16-12] `A16-12-ollama-qwen4-tags.html`：Ollama Qwen4 官方 tags 与体积。
- [A16-14] `A16-14-ollama-modelfile.md`：`draft_num_predict` 官方参数。
- [A16-31] `A16-31-unsloth-docs-ask-ui.md`：Unsloth 官方文档问答，量化/context/MTP/自动 offload。
- [A16-36] `A16-36-lmstudio-import-model.md`：`lms import` 为 experimental。
- [A16-39] `A16-39-unsloth-docs-ask-8gb.md`：官方确认没有 4060 Ti 8GB + 32GB 一键验证。

### 实际日志／issue

- [A16-16] `A16-16-ollama-issue-20187.md`：Windows 16 GB CUDA + 32 GB，Qwen4 Q4/MTP。
- [A16-17] `A16-17-lmstudio-issue-2703.md`：32 GB RAM，Q4 `mmap+mlock`，API hang，open。
- [A16-22] `A16-22-unsloth-issue-21711.md`：Windows Auto-fit 卡住，已修复/关闭。
- [A16-23] `A16-23-unsloth-issue-21549.md`：Linux ROCm mmap/RAM 问题，open。
- [A16-24] `A16-24-unsloth-issue-21397.md`：旧引擎不认 Qwen4 tokenizer，v0.1.930 修复，仍待现场确认。
- [A16-25] `A16-25-unsloth-issue-21554.md`：Linux AMD Qwen4 OOM kill，非目标 Windows。
- [A02-55] `A02-55-lmstudio-issue-2715-qwen4-windows-vulkan.html`：Windows Vulkan ≥3 并发崩溃，open。
- [A08] `A08-locdd-4060ti8g32g.md`：同配 4060 Ti 8GB + 32GB 的**直接 llama.cpp**实测，不是 GUI。

### 搜索缺口证明

- [A16-40] Ollama 官方 issue：`Qwen4 "4060 Ti" 8GB` → 0 results。
- [A16-41] LM Studio 官方 issue：`Qwen4 "4060 Ti" 8GB` → 0 results。
- [A16-42] Unsloth 官方 issue：`Qwen4 "4060 Ti" 8GB` → 0 results。
- [A16-18] LM Studio `Qwen4` issue 总表：15 条，包含 #2703/#2715 等。
- [A16-19] Ollama `Qwen4` issue 总表：18 条，未出现 8GB CUDA OOM/API hang。
- [A16-20] Unsloth `Qwen4` issue 总表：28 条，含 #21711/#21549/#21397 等。
- [A16-27] LM Studio `Qwen4 OOM/hang/memory` 检索：6 条，核心仍是 #2703/#2715。
- [A16-28] Ollama `Qwen4 OOM/hang/memory` 检索：5 条，未出现目标 Windows CUDA 8GB。
- [A16-29] Unsloth `Qwen4 OOM/hang/memory` 检索：17 条，含 Windows Auto-fit 与 AMD hang。

### 主要原始 URL

| 本地证据 | 原始 URL |
|---|---|
| [A16-01] | <https://api.github.com/repos/ollama/ollama/releases/latest> |
| [A16-03] | <https://lmstudio.ai/download> |
| [A16-04] | <https://unsloth.ai/docs/desktop.md> |
| [A16-05] | <https://unsloth.ai/docs/models/qwen4.md> |
| [A16-06] | <https://github.com/unslothai/unsloth/releases.atom> |
| [A16-07] | <https://lmstudio.ai/changelog/lmstudio> |
| [A16-08] | <https://lmstudio.ai/docs/app/advanced/speculative-decoding> |
| [A16-11] | <https://lmstudio.ai/docs/app/advanced/per-model> |
| [A16-12] | <https://ollama.com/library/qwen4/tags> |
| [A16-14] | <https://docs.ollama.com/modelfile.md> |
| [A16-16] | <https://github.com/ollama/ollama/issues/20187> |
| [A16-17] | <https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues/2703> |
| [A16-18] | <https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues?q=is%3Aissue+Qwen4> |
| [A16-19] | <https://github.com/ollama/ollama/issues?q=is%3Aissue+Qwen4> |
| [A16-20] | <https://github.com/unslothai/unsloth/issues?q=is%3Aissue+Qwen4> |
| [A16-22] | <https://github.com/unslothai/unsloth/issues/21711> |
| [A16-23] | <https://github.com/unslothai/unsloth/issues/21549> |
| [A16-24] | <https://github.com/unslothai/unsloth/issues/21397> |
| [A16-26] | <https://lmstudio.ai/models/qwen4> |
| [A16-30] | <https://lmstudio.ai/models/qwen/qwen4-35b-a3b> |
| [A16-33] | <https://huggingface.co/api/models/lmstudio-community/Qwen4-35B-A3B-GGUF?blobs=true> |
| [A16-36] | <https://lmstudio.ai/docs/app/advanced/import-model> |
| [A16-39] | <https://unsloth.ai/docs/models/qwen4.md>（官方 GitBook `ask` 问答） |
| [A16-40] | <https://github.com/ollama/ollama/issues?q=is%3Aissue+Qwen4+%224060+Ti%22+8GB> |
| [A16-41] | <https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues?q=is%3Aissue+Qwen4+%224060+Ti%22+8GB> |
| [A16-42] | <https://github.com/unslothai/unsloth/issues?q=is%3Aissue+Qwen4+%224060+Ti%22+8GB> |

---

## 7. 缺口回执

### 可补派缺口

| 编号 | 缺口 | 为什么仍可补 | 建议补派 |
|---|---|---|---|
| A16-C1 | LM Studio 0.4.30 是否实际修复 #2703 的 `mmap+mlock`/API hang | release note 只写显存估算；维护者若补回归日志即可裁决 | 追踪 #2703 评论、0.4.30 issue、0.4.31 changelog |
| A16-C2 | LM Studio Qwen4 bundled MTP 的准确 GUI 入口和默认 depth | changelog 证明能力存在，但官方 speculative 文档仍只写独立 draft model | 补查 LM Studio Power User 截图、CLI `lms load` 参数、Qwen4 模型默认配置 |
| A16-C3 | Ollama 外部 Q2/Q3 GGUF 导入后是否保留 Qwen4 MTP/PLE 行为 | 官方库无低量化，但 Modelfile 支持外部导入 | 用 Unsloth `UD-IQ3_XXS`/`UD-IQ2_XXS` 做导入兼容性审计；不做 8GB 承诺 |
| A16-C4 | Unsloth Desktop 的 Manual GPU layers / Load mode 是否是当前 Windows 稳定 GUI 项 | issue 已展示控件，但 Qwen4 官方指南没有正式文档化 | 查 0.1.930 UI 源码、release notes 或官方截图 |

### 客观缺口

| 编号 | 缺口 | 类别 | 原因 |
|---|---|---|---|
| A16-O1 | 三条 GUI 路线均无 4060 Ti 8GB + 32GB + Qwen4 的公开端到端日志 | 需真人到场／端到端环境 | 官方 issue 检索为 0；公开网页无法替代目标机 |
| A16-O2 | 三条路线在目标机的峰值 VRAM、RAM、pagefile/swap、首 token、连续请求稳定性均未测 | 需真机 | 与驱动、桌面占用、SSD、Windows 页缓存强相关 |
| A16-O3 | Unsloth 8GB speed table 的系统 RAM、量化、上下文和完整命令未公开 | 官方未完整公开 | 只能作为方向性数据，不能组成可复现实验 |
| A16-O4 | Ollama/LM Studio 官方精选入口没有 Q2/Q3 低量化 | 官方未提供 | 要低量化只能导入外部 GGUF，改变“一键”边界 |
| A16-O5 | LM Studio Qwen4 API hang 的最终根因与修复版本未由维护者正式确认 | 官方未明确关闭 | #2703 抓取时仍 open；不能凭 release note 推定已修 |

**停派建议**：本路已把三条路线的一手版本、官方入口、MTP/PLE 控制、已知 Windows 日志和 8GB 证据空白核清。A16-C1～C4 若主控要追可继续补派；A16-O1～O5 不应通过继续搜网页伪装成实测。
