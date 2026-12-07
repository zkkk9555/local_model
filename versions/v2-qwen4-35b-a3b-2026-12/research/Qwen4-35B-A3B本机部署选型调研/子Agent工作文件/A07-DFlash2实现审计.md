# A07：Qwen4-35B-A3B 的 DFlash2 真实可用状态审计

> 独立核查快照：2026-12-07 15:50（Asia/Shanghai）。目标硬件口径固定为 RTX 4060 Ti 8 GB（SM89）+ 32 GB RAM + Windows 11。
> 结论口径：只有端到端启动并生成过目标模型，才写“可部署”；只有真实硬件/系统路径有记录，才写“支持”。源码里存在、CI 编译通过、或通用 DFlash2 可运行，均不自动等于“Qwen4 在 4060 Ti Windows 上可用”。

## 1. 一句话结论

**PR #33695 尚未合并；它在 llama.cpp 上给 Qwen4 补齐了 DFlash2 需要的 target hidden-state tap，SM89/CUDA 在源码和社区构建中有证据可跑，但没有 4060 Ti 8 GB + Windows 的同配置端到端实证。Windows 还叠加 open issue #33789 的 Qwen4 中文长 prompt 崩溃风险。**

对本机最终裁决：

1. **默认生产档：MTP，单槽、`draft-mtp`、`n-max=1`。** 它不需要独立草稿模型，权重已随 Qwen4 GGUF 交付，且 8 GB/CPU-MoE 场景已有多组正收益记录。
2. **DFlash2：只作为代码/结构化输出的实验增强。** 必须使用 PR #33695 或等价补丁构建；主模型用 Q3/Q4，草稿用 Q8_0（约 0.40 GiB）；先 `n-max=2`，与 MTP1 同机 A/B，不能把 PR 的 depth 5/7 直接照搬到 8 GB。
3. **SGLang 不是本机路线。** 官方 Qwen4 Cookbook 虽有 DFlash2，但 Qwen4 主支持仍指向 open PR #55182；列出的 DFlash2 本机硬件是 DGX Spark、RTX PRO 6000、RTX 5090，没有 4060 Ti/SM89。它的 8 GB 路线也不提供 llama.cpp 式逐层 CPU expert offload。

## 2. PR #33695 当前状态

### 2.1 合并状态：未合并

- PR 页面在本次抓取时明确显示 `data-status="pullOpened"`，标题旁为 **Open**。
- PR 内嵌数据：`state=OPEN`、`mergedTime=null`、`mergedBy=null`、`mergeCommitSha=null`。
- 当前 head：`b50ae14ff36d3ffaafd098a4782bda202a6d96a0`，6 个提交，目标分支 `ggml-org:master`。
- 最新提交时间：2026-12-07 16:11:17 +01:00（即 15:11:17 UTC），提交说明为 “common : make the internal header search path private to the target”。
- 结论：**截至快照仍未合并，不能把 `master` 构建描述成已含 Qwen4 DFlash2 支持。**

### 2.2 PR 究竟补了什么

PR 不是单纯“把 DFlash2 草稿转 GGUF”，它同时修了 Qwen4 与草稿的接口：

1. converter 支持从 RadixArk 原始 Safetensors 转出 DFlash2 GGUF，并复用 Qwen4 target 的 tokenizer / M-RoPE 元数据。
2. converter 写入 `dflash.target.feature_source`；Qwen4 支持 `mean` 与 `attn_mix` 两种 target 特征。
3. `common/speculative.cpp` 读取草稿声明的来源，并让 target graph 捕获对应层的 attention-mix 输入，而不是默认 residual mean。
4. 对未声明来源的旧 RadixArk Qwen4-35B-A3B DFlash2 GGUF，保留 Qwen4/DFlash2 legacy fallback 到 `attn_mix`。
5. 增加 CPU-only 的 Qwen4 capture 单测和 Python converter 测试。
6. 新增文档要求转换 DFlash2 时传 `--target-model-dir`，并在推理时同时加载 target 与独立 draft。

### 2.3 target tap 是必需条件吗

**对 RadixArk 这枚 target 的实际收益而言：是。**

- PR 文档写明：RadixArk 草稿列出的辅助层是 `[19, 23, 27, 31, 35]`；Qwen4 路径实际捕获这些层之后的 attention 输入，即 blocks `[20, 24, 28, 32, 36]`。
- 普通 Qwen4 layer capture 返回 4 条 residual streams 的均值；RadixArk 这枚草稿训练时读取的是 attention-stage 的混合输入。两者形状相同但语义不同。
- PR 讨论中的同机对照：mean → mix 后，代码五次完整 paired request 的 acceptance length `3.35 -> 4.96`（+47.9%），中位 API 输出率 `109.6 -> 144.3 tok/s`（+31.6%）；另一个 SM80 测试为 `1.99 -> 2.38` accepted/round、decode +15%。
- 失去正确 tap 的长上下文反例：50–100K context 只有约 16% 草稿 token 被接受，decode 降到 93 tok/s，低于内置 MTP 的 133 tok/s。

因此：

- “程序是否能初始化”：可能能；DFlash2 通用 worker 在错误 tap 下仍会跑。
- “是否算 RadixArk 的真实可用路径”：**不能**。没有对应 capture，性能可能从大幅增益跌到与 MTP 相同或更差。

### 2.4 PR 给出的收益不能直接当本机承诺

PR 自测条件为：Unsloth `UD-Q6_K` + Q8 embedding、RadixArk Q8 DFlash2、depth 5、F16 KV。两条 192-token probe：

- 合计 decode `1.35×`；
- 代码 acceptance 87%，`199 -> 428 tok/s`（约 `2.15×`）；
- 散文 acceptance 17%，`200 -> 196 tok/s`（约 `0.98×`，略慢）。

这证明“正确 tap + 合适 prompt 时 DFlash2 能赚”，不证明 4060 Ti 8 GB/Windows 能赚。draft/verifier 越大，越同时命中更多 cold experts，收益会直接受 VRAM 和 PCIe/CPU expert 读取限制。

### 2.5 CI 状态

本次抓取时，`b50ae14` 触发的 workflows 页面仍处在 queued/started，当前选中作业 `video-demo-label` 的 DOM 状态为 `data-job-status="queued"`；页面没有显示该 head 已完成的全绿结果。

**裁决：最新 head 尚无“CI 全绿后合并”证据。** 不能写“已通过 CI”，也不能把早期 commit 的测试结果冒充当前 head 结果。

## 3. Windows CUDA / SM89 / 8 GB 判断

### 3.1 哪些部分是确定的

- RTX 4060 Ti 是 Ada `sm_89`；PR 走的 llama.cpp target capture 和 DFlash2 kernel 没有拒绝 SM89 的条件。
- SGLang 的 DFlash2 CUDA selector PR 明确在 `RTX 4000 SFF Ada`（SM 8.9、CUDA 13.0）通过 CUDA parity 和 kernel 测试。这证明 **SM89 kernel 本身不是禁区**，不是 Qwen4 端到端证明。
- PR 讨论里有一个 NixOS 配置明确写明从 #33695 构建 `CUDA, sm_89`，并服务 `UD-IQ4_XS`；另有 RTX 4070 Ti SUPER 上约 2.6-bit Qwen4 + Q8 DFlash2 的 capture 对照。

### 3.2 Windows 为什么仍只能判“实验可行”

- **没有** PR #33695 + Qwen4 DFlash2 + RTX 4060 Ti 8 GB + Windows 的直接成功日志。
- Qwen4 的 Windows CUDA target 本身仍有 open issue #33789：RTX 4070 SUPER 12 GB / 32 GB DDR5、`UD-Q3_K_XL`、16K，中文长 prompt 一开始 prefill 就静默 exit 1；英文正常，`b13002` 和 `b13004` 都复现。
- PR 讨论中的 DFlash2 实测主要是 Linux CUDA（GB10、SM86/SM89）、Vulkan AMD 或 macOS/Metal；Windows 证据不足以覆盖 8 GB + CPU MoE + draft + tap 的组合。

### 3.3 8 GB 实际上多付了什么

RadixArk Q8_0 草稿权重约 **431 MB**；BF16 约 **801 MB**。此外还有草稿 KV（BF16 为 5,120 B/token，滑窗 2,048 封顶约 10 MiB）、selector/临时 buffer，以及 target tap 的 hidden-state 捕获。

- 草稿本身不是大头，**真正成本是挤占 target 的 GPU expert cache**。
- 4060 Ti 的 8 GB 原本已需要 `--cpu-moe` / `--moe-cache-mib`；DFlash2 若迫使 cache 再降一档，多出来的专家 miss 可能吃掉接受率收益。
- 因此本机 DFlash2 的合理初始预算不是“PR 的 depth 5”，而是 `n-max=2`（最多验证 1 anchor + 2 drafts），成功后最多试 3；`7/8` 属于大显存/全 GPU 配方。

### 3.4 主模型量化要求

PR 没有硬编码“只能 Q6/Q8”。它测过 `UD-Q6_K`，但讨论里已有 `UD-Q4_K_XL` 和约 2.6-bit GGUF 的正向 capture 结果。因而：

- 代码层要求是 **兼容的 Qwen4 GGUF 架构、tokenizer、M-RoPE/target 元数据和对应 target graph**，不是某个固定量化档。
- 对本机，主模型应优先 `UD-Q3_K_XL` 或 `UD-Q4_K_M/IQ4_XS`；Q6/Q8 的 47–56 GiB 总权重不适合 32 GB RAM。
- DFlash2 草稿应使用 **Q8_0 GGUF**，不要在本机加载 BF16 版；这能省约 0.37 GiB。
- 没有“必须保留 Qwen4 内置 MTP 头”这一代码限制，但保留主 GGUF 的完整 Qwen4 元数据和 tokenizer 是必须的；草稿不携带领取 tokenizer / output head。

## 4. llama.cpp：MTP 与 DFlash2 的命令行差异

### 4.1 MTP（推荐默认）

```powershell
llama-server.exe `
  -m .\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf `
  --spec-type draft-mtp `
  --spec-draft-n-max 1 `
  --parallel 1
```

- MTP head 在主模型 GGUF 内，**不加 `-md`**。
- 默认单槽、depth 1；Qwen4 + CUDA 的 depth ≥2、双槽、CUDA graph 组合有 open issue #33673（illegal memory access）。
- 本机不要追 depth 2/3；先拿稳定的 +10% 左右，再谈其他。

### 4.2 DFlash2（实验增强）

```powershell
llama-server.exe `
  -m .\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf `
  -md .\dflash2-Qwen4-35B-A3B-Q8_0.gguf `
  --spec-type draft-dflash2 `
  --spec-draft-n-max 2 `
  --spec-draft-ngl 99 `
  --parallel 1
```

- 必须显式加载独立草稿 `-md`。
- draft 类型应为 `draft-dflash2`；若依赖自动识别也必须确认日志检测为 DFlash2，而不是普通 `draft-dflash`。
- llama.cpp 文档允许 `--spec-draft-p-min`，但不要照搬 SGLang 的 confidence pruning；DFlash2 是一次并行起草，先保持 0。
- 8 GB 第一轮固定 `n-max=2`，只看代码/JSON/tool-call；散文不作为收益判据。

### 4.3 SGLang 的对应关系

- MTP：`--speculative-algorithm NEXTN`，Qwen4 Cookbook 推荐 3 steps / top-k 1 / 4 draft tokens。
- DFlash2：`--speculative-algorithm DFLASH` + `--speculative-draft-model-path RadixArk/Qwen4-35B-A3B-Dflash2` + `--speculative-dflash-block-size 8` + BF16 draft KV + block verification。
- 这不是“把 llama.cpp CLI 改几个词”；worker、KV pool、graph capture 和 target tap 都在 SGLang 内独立实现。

## 5. SGLang 的真实状态

### 5.1 官方文档说了什么

SGLang Qwen4 Cookbook 已公开列出 DFlash2 策略，并给出 Qwen4 target + draft 的选项；也明确区分：

- MTP = `NEXTN`；
- DFlash2 = RadixArk 草稿、`block_size=8`、BF16 draft KV、block verification；
- 本机支持示例只点名 DGX Spark、RTX PRO 6000、RTX 5090。

但安装段仍要求：

```bash
git fetch origin refs/pull/55182/head
git checkout --detach FETCH_HEAD
```

而 PR #55182 本次抓取仍为 **Open**。所以：

- 文档证明“Qwen4 + DFlash2 已有完整配方”；
- 不等于“SGLang stable/main 版本已经合并 Qwen4 支持”。

### 5.2 相关 PR 仍未完成

- `#55182`：Qwen4 day-0 总支持，**Open**，CI 未触发。
- `#55681`：为 EAGLE3/DFlash draft 在 Qwen4 捕获 auxiliary hidden states；**Open**，当前 CI 三个主项均 Skipped。它正是 target tap 的 SGLang 对应工作。
- `#55468`：Qwen4 双锚 DMTP（native MTP T1 + DFlash2 block），**Open**，CI 有一次 required checks failed。
- `#55476`：DFlash2 CUDA selector/walk 优化，**Open**；SM89 kernel 测试通过，但这是性能内核，不是 Qwen4 8 GB 端到端部署。

通用 `DFlashWorkerV2` / selector 已在 SGLang 生态里存在，不代表 Qwen4 target 的 tap 已进 stable main。

### 5.3 为何不推荐在 4060 Ti 上试 SGLang

- 官方 Qwen4 支持硬件没有 SM89 8 GB 消费卡。
- FP8 QSA indexer 配方要求 SM90/SM100/SM12x。
- DFlash2 高性能示例围绕 GB300 / RTX PRO 6000 / RTX 5090，主模型是 NVFP4/FP8；8 GB 无法承载同样的 checkpoint 和 expert 放置。
- SGLang 没有 llama.cpp 的 `--cpu-moe` + mmap PLE + GPU hot-expert cache 这套细粒度机制；Qwen4 的 8 GB 显存不是“调低 batch”就能解决。

## 6. 三个仓库/来源到底各是什么

| 来源 | 实际内容 | 是否可直接替代主模型 | 是否为营销标签 | 部署判断 |
|---|---|---:|---:|---|
| `RadixArk/Qwen4-35B-A3B-Dflash2` | 395,158,784 参数的 BF16 原始 DFlash2 draft，81 tensors，约 790 MB；target 另提供 embedding/output head/tokenizer | 否 | 不是纯营销；是真实 draft checkpoint | 可用作 SGLang draft，或经 converter 转 GGUF；卡上写明 target NVFP4 + 专用 SGLang 分支 |
| `foobarbif/Qwen4-35B-A3B-DFlash2-GGUF` | 由 RadixArk 转出的 **draft-only** GGUF：Q8_0 431,124,512 B、BF16 801,484,832 B，外加 conversion patch | 否 | “First GGUF release”是作者自述，不是官方发布；但文件是真实转换产物 | 可作为 llama.cpp 的 `-md`，前提是 #33695 的 tap/converter 路径；不是主模型 |
| `inco.ai/blog/dflash2` | DFlash2 算法、selector、通用引擎列表、Qwen3.8-27B 示例 | 否 | 算法官方文，不是 Qwen4 产品或部署证明 | 不能据此说 Qwen4/8 GB/Windows 可用 |

补充辨识：

- Hugging Face 搜索 `linsonkurian/foobarbif` 得到空数组；实际抓到的 GGUF 仓库是 **`foobarbif/Qwen4-35B-A3B-DFlash2-GGUF`**。前者不存在或名称记错。
- RadixArk 仓库元数据写 `library_name: sglang`、`base_model_relation: adapter`，意为“target 的辅助 draft”，不是完整 Qwen4。
- `foobarbif` 模型卡的标签还列了 `base_model: Qwen/Qwen4-35B-A3B`，但它下载文件里只有 draft；不要把它的 0.43/0.80 GiB 误当成完整 35B 模型。
- RadixArk 卡要求的 `radixark/sglang-day0-qwen4@e5465283` 在 2026-12-07 抓取时 GitHub 返回 404，不能作为现在可复现的安装地址；应以 SGLang PR `#55182` / 当前 Cookbook 指定的 ref 为准。

## 7. DFlash2 相比 MTP 的净收益与风险

### 7.1 净收益（只在正确 tap 与合适 workload 下）

- Qwen4 PR 自测：code `2.15×`，prose `0.98×`，合计 `1.35×`。
- 讨论中的 RTX 3090 CUDA：code 场景 DFlash2 Q4_K + ngram `132.3 tok/s`，MTP2 + ngram `162.7 tok/s`，**短代码 MTP 更快**；code edit `279.7 vs 250.5`、thinking `196.4 vs 174.8`，DFlash2 才领先；长上下文/concurrency MTP 更好。
- Vulkan 32 GB 测试：code/refactor DFlash2 depth 3/7 明显高于 MTP2；prose depth 7 只有 `59.8 tok/s`，低于无草稿的约 91 tok/s。
- Mac Metal 对照：MTP2 短代码 `121–134`、58.5K `122–123`；DFlash2 mean 约 `139–145/137–141`，attn-mix 约 `179–196/158–167`，说明正确 tap 的增益在长上下文也可保留。

### 7.2 本机净收益预期

- **代码补全/重构、JSON、tool call**：有机会比 MTP1 快 20–50%，但 8 GB 上不能保证 PR 那种倍数。
- **中文通用对话、散文、创作**：可能持平或更慢，不应默认开启。
- **长 prompt TTFT**：两者都不加速 prefill；DFlash2 的 tap 还可能多搬运 hidden states，长 prompt 不应期待 TTFT 下降。
- **bit-exact**：贪心与 sampling 下是否完全复现 target 取决于 verifier/采样路径；有严格复现要求时使用无草稿或自行做 golden output 校验。

### 7.3 风险排序

1. **实现风险最高：** #33695 未合并；SGLang 的 Qwen4 总支持和 aux-state tap 也仍是 open PR。更新很快，今天能跑的 commit 明天可能变。
2. **Windows 风险：** Qwen4 target 自身已有 Windows CUDA 中文长 prompt 崩溃 issue，DFlash2 不修这个底層问题。
3. **8 GB 风险：** 草稿权重不大，但 target tap + draft KV + selector 会压缩 hot-expert cache；expert miss 可能反噬 decode。
4. **prompt 风险：** 收益高度依赖 acceptance；开放散文的接受率可能低到绝对值变慢。
5. **版本风险：** SGLang 模型卡分支 404；GGUF 转换器曾多次修 `set_vocab`/target tokenizer 回归，必须锁 commit。
6. **许可证/来源风险：** RadixArk 当前模型卡标 Apache-2.0；foobarbif 是第三方转换，仍需锁定 revision 与 SHA，而不是追 `main`。

## 8. 本机执行裁决

### 8.1 直接采用

- 先用 **llama.cpp 主线可用的 Qwen4 Q3/Q4 + MTP1**，验证 Windows 中文长 prompt、RAM、mmap PLE 和 expert cache。
- 固定单槽、Q8 target KV、`--cache-ram 0`、`--moe-cache-mib` 从 1.5–1.8 GiB 起。
- 只有 target 本身稳定后，才讨论 DFlash2。

### 8.2 DFlash2 实验门槛

全部满足才开 DFlash2：

1. 自建 llama.cpp at `b50ae14` 或后续含同等 target-tap 的 commit；
2. 使用 Q8 DFlash2 GGUF，而非 BF16；
3. 主模型仍为 Q3/Q4，`n-max=2`，单槽，Q8 KV；
4. 先跑三组固定题：代码补全、JSON/tool call、中文散文；
5. 每组与 MTP1 同 seed、同上下文、同 expert cache，记录 acceptance、decode、TTFT、峰值 RAM/VRAM；
6. 若 DFlash2 为装下 draft/tap 必须把 `moe-cache-mib` 降低超过约 256–512 MiB，直接回退 MTP1。

### 8.3 不要做

- 不要在 4060 Ti 8 GB 上把 DFlash2 设成训练宽度 `n-max=7/8`。
- 不要把 `mean` tap 下的“能启动”当作 RadixArk 可用。
- 不要把 `foobarbif` 的 GGUF 当完整模型单独启动。
- 不要把 Inco 的 Qwen3.8-27B `2.7–3.4×` 或通用“主流引擎已支持”搬成 Qwen4-35B-A3B / SM89 / Windows 的承诺。
- 不要用 stock SGLang 文档的 RTX 5090/NVFP4 命令直接套 4060 Ti。

## 9. 来源与 A07 原始取证

一手/官方代码与模型：

- llama.cpp PR #33695：<https://github.com/ggml-org/llama.cpp/pull/33695>
- PR diff：<https://github.com/ggml-org/llama.cpp/pull/33695.diff>
- llama.cpp speculative docs：<https://github.com/ggml-org/llama.cpp/blob/master/docs/speculative.md>
- Windows Qwen4 crash issue #33789：<https://github.com/ggml-org/llama.cpp/issues/33789>
- Qwen4 MTP CUDA crash issue #33673：<https://github.com/ggml-org/llama.cpp/issues/33673>
- SGLang Qwen4 Cookbook：<https://docs.sglang.io/cookbook/autoregressive/Qwen/Qwen4-35B-A3B.md>
- SGLang Qwen4 day-0 PR #55182：<https://github.com/sgl-project/sglang/pull/55182>
- SGLang Qwen4 aux-state/DFlash tap PR #55681：<https://github.com/sgl-project/sglang/pull/55681>
- SGLang Qwen4 DMTP PR #55468：<https://github.com/sgl-project/sglang/pull/55468>
- SGLang SM89 DFlash2 kernel PR #55476：<https://github.com/sgl-project/sglang/pull/55476>
- RadixArk 原始 DFlash2：<https://huggingface.co/RadixArk/Qwen4-35B-A3B-Dflash2>
- foobarbif GGUF：<https://huggingface.co/foobarbif/Qwen4-35B-A3B-DFlash2-GGUF>
- Inco DFlash2 官方说明：<https://inco.ai/blog/dflash2/>

本次新增的 `子Agent工作文件/原始取证/A07-*`：

- `A07-llama-pr-33695-page.html` — PR 状态、正文、提交、讨论全文
- `A07-llama-pr-33695-commits.html` — 6 个提交及 head SHA
- `A07-llama-pr-33695-diff.txt` — target tap、converter、测试文件的实际差异
- `A07-llama-pr-33695-files.html` — changed files 页面
- `A07-llama-pr-33695-checks.html` — 当前 head 的 checks 页面快照
- `A07-sglang-qwen4-cookbook.md` — SGLang 官方 Qwen4 部署配方
- `A07-sglang-code-search-dflash.html` / `A07-sglang-code-search-qwen4.html` — 未登录代码搜索边界（只证明 GitHub 要求登录，不作结论）
- `A07-sglang-issues-search-dflash.html` / `A07-sglang-pulls-search-dflash.html` — SGLang 相关 PR 索引
- `A07-sglang-pr-55182.html` — Qwen4 day-0 支持 Open
- `A07-sglang-pr-55681.html` — Qwen4 aux hidden-state tap Open
- `A07-sglang-pr-55468.html` — Qwen4 DMTP Open
- `A07-sglang-pr-55476.html` — SM89 DFlash2 CUDA kernel 测试
- `A07-radixark-sglang-branch.html` — 模型卡所引分支 404 快照
- `A07-RadixArk-DFlash2-hf-api.json` — RadixArk 文件、参数、revision
- `A07-foobarbif-DFlash2-GGUF-hf-api.json` — 两个 draft GGUF 的实际大小、SHA 与元数据
- `A07-HF-search-linsonkurian-foobarbif.json` — 该名称空搜索结果
- `A07-Inco-DFlash2-blog.html` — Inco 算法与通用引擎声明原文

## 10. 缺口（交主控登记台账）

| 编号 | 缺口 | 类别 | 当前判断 |
|---|---|---|---|
| A07-G01 | 无 `RTX 4060 Ti 8 GB + 32 GB RAM + Windows 11 + Qwen4 DFlash2` 的端到端成功日志 | 客观缺口：需真机/端到端环境 | 可用其他 SM89 + 8 GB 近似数据推断可行性，不能冒充本机实测 |
| A07-G02 | 无 PR #33695 在 Windows CUDA 的 Qwen4 DFlash2 专属测试 | 可补派/需真机 | issue #33789 已覆盖 target 本身，且当前 head CI 未完成 |
| A07-G03 | 无 4060 Ti 上 MTP1 vs DFlash2 的同机 A/B | 客观缺口：需真机 | 只能引用 RTX 3090、Vulkan 32 GB、Vulkan 8 GB 邻近代数据与 SM89 kernel 测试 |
| A07-G04 | PR #33695 最新 head CI 在抓取时未完成 | 可补派：新版页面重抓 | 待 CI 完成后复核；不能先写已绿 |
| A07-G05 | RadixArk 卡引用 `radixark/sglang-day0-qwen4@e5465283` 当前 404 | 可补派：查官方替代 | SGLang 官方 Cookbook 已给出 `#55182` 替代入口，本审计不把死分支作为部署依据 |
| A07-G06 | SGLang Qwen4 总支持 `#55182`、DFlash tap `#55681` 仍未合并 | 可补派：持续复核 | 当前只能按 PR ref 构建，不能写 stable mainline 支持 |
| A07-G07 | HF 没有 `linsonkurian/foobarbif` 这个仓库名 | 可补派：确认用户实际指代 | 实际可核验仓库为 `foobarbif/Qwen4-35B-A3B-DFlash2-GGUF` |
| A07-G08 | DFlash2 在真实 Windows CUDA + Q3/Q4 + CPU MoE 下的 tap 常驻量未量化 | 客观缺口：需真机 profile | 本稿只给约 0.5–0.8 GiB 的草稿/临时预算，不能当精确 VRAM 数 |

## 11. 回执

- 已独立核验 PR #33695 当前为 **Open，head `b50ae14`，未合并**；当前 head CI 未显示完成全绿。
- 已确认 **MTP 是内置头、主 GGUF 内、通常 depth 1；DFlash2 是独立 0.395B draft、需 `-md` 且必须匹配 target tap**。
- 已确认 **SM89 硬件和 CUDA kernel 不是禁区，但 Windows + 4060 Ti 8 GB 的 Qwen4 DFlash2 端到端支持没有证据**；Windows Qwen4 target 另有 open crash issue。
- 已确认 **RadixArk 是真实 draft、foobarbif 是真实 GGUF 转换产物、Inco 是算法来源**；三者都不是完整 target，也不能单凭任意一项推出本机可用。
- 最终工程裁决：**默认 MTP1；DFlash2 只在 #33695/等价补丁下作为代码场景实验档，n-max=2，严格同机 A/B，SGLang 不上 4060 Ti。**
