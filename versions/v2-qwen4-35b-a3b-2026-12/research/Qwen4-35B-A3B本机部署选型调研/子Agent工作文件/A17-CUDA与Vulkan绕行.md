# A17：CUDA 长中文崩溃与 Vulkan 绕行

- 任务：RTX 4060 Ti 8GB / Windows 11 / Qwen4-35B-A3B，判断 b13045 若复现 `#33789`，应先关 Flash Attention、切 CUDA 12.4/13.5，还是直接用 Vulkan；并核实 Vulkan 是否支持 CPU MoE、PLE lazy、MTP 及其性能代价。
- 检索日期：2026-12-08。
- 外网：均经 `http://127.0.0.1:7897`；只取 HTML/Markdown/JSON 文本页，未下载模型或安装包。

## 结论先行

**若 b13045 在本机复现 `#33789` 的同一签名，优先把 Vulkan 作为可工作的退路；CUDA 版本切换只做一次诊断，不应作为第一修复。**

判断顺序：

1. 先用 `-lv 4` 和 Windows 事件查看器确认是否是同一故障：`cublasLt64_12.dll`、`0xc000001d / STATUS_ILLEGAL_INSTRUCTION`，且 prompt processing 一开始即退出。
2. 用最小配置做一次排除：`-fa off`、MTP 关闭、`-np 1`、`--no-mmproj`、较小上下文。若仍出现同一 `cublasLt` 签名，基本可停止在 CUDA 参数里绕圈。
3. 若必须继续用 CUDA，只值得试 **CUDA 13.5** 的干净目录；不要期待 CUDA 12.4 能解决，因为原报告和后续交叉测试已覆盖 CUDA 11/12/13，均在同一 `cublasLt64_12.dll` 路径崩溃。
4. 生产可用性优先切 **Vulkan**。`#33789` 的原报告者在完全相同模型、中文 prompt、Windows、32K 上下文下，Vulkan 正常，约 **35 tok/s**；CUDA 11/12/13 均报 `0xC000001D`。这不是 CUDA 性能调参问题，而是 CUDA/cuBLAS 执行路径在当前硬件、驱动组合上的故障。
5. Vulkan 不是“无代价等价替代”。官方 Windows b13045 有 Vulkan x64 包，且 CPU MoE、PLE CPU override、mmap/lazy、MTP 都是通用 llama.cpp 参数；但 **4060 Ti 8GB + Windows + Vulkan + Qwen4 + CPU MoE/PLE/MTP 的完整同机实测目前没有找到**。因此应把它当作“高概率可运行、需本机验收”的方案，而不是已认证配置。

## b13045 官方状态

- `b13045` 是 2026-12-07 发布的 Pre-release，commit `330e9e8`。
- Windows x64 资产同时提供：
  - `llama-b13045-bin-win-cuda-12.4-x64.zip`
  - `llama-b13045-bin-win-cuda-13.5-x64.zip`
  - `llama-b13045-bin-win-vulkan-x64.zip`
- 该 release 的正文主要是 Metal Flash Attention 宏清理，没有列出 `#33789`、`#33673`、`#33970`、`#33908` 的修复。
- 因此：**b13045 可加载 Qwen4，但不能因为版本更新就假定中文长 prompt CUDA 崩溃已修。**

来源：

- <https://github.com/ggml-org/llama.cpp/releases/tag/b13045>
- 本地取证：`原始取证/A08-llama-release-b13045.md`

## `#33789` 证据链

原报告环境：Windows 11、Ryzen 7 9700X、RTX 4070 SUPER 12GB、32GB DDR5，模型 `UD-Q3_K_XL`，CUDA 12.4，`--n-cpu-moe 36`，`-ot per_layer_token_embd=CPU`。

- 英文或很短中文：约 11–25 tok/s，正常。
- 较长中文：prompt processing 开始时立即 exit 1，无正常错误信息。
- 原报告已试：`b13002`、`b13004`、mmap/none、`-fa off`、不同 CPU DLL，仍崩。
- Windows 事件：`cublasLt64_12.dll`，`0xc000001d`（十进制 `3221225501`）。
- 后续在 LM Studio 的交叉测试：CUDA 11、12、13 都崩；同一模型和中文 prompt 的 Vulkan 正常，32K 约 **35 tok/s**。
- 另一位 RTX 5070 Ti 16GB / 32GB 用户未能复现；他在 CUDA 12.4 和 CUDA 13.5 master 上都能处理同样的中文 prompt，VRAM 约 5GB。

结论：

- `-fa off` 不是充分修复。原报告已经试过，且仍崩。
- CUDA 12.4 不是高概率修复，因为它就是原故障版本。
- CUDA 13.5 只能算一次有依据的尝试，不能视为已证实修复。
- Vulkan 的直接对照最强：同一用户、同一模型、同一中文 prompt，CUDA 三版本失败而 Vulkan 成功。

来源：

- <https://github.com/ggml-org/llama.cpp/issues/33789>
- 本地取证：`原始取证/A08-issue-33789-latest.md`、`原始取证/A17-llama-issue-33789.html`

## Vulkan 官方支持与能力边界

### 官方支持

- llama.cpp 官方构建文档明确提供 Vulkan 后端；Windows 构建方式为 `-DGGML_VULKAN=ON`，运行时用 `-ngl` 将层放到 Vulkan 设备。
- b13045 官方 release 直接提供 Windows x64 Vulkan 二进制，不需要自行编译。
- 官方文档说明 Vulkan 是通用 GPU 后端，不是 CUDA 的附属诊断开关；它与 CPU 后端可以同时存在于一个构建中。

来源：

- <https://github.com/ggml-org/llama.cpp/blob/master/docs/build.md>
- <https://github.com/ggml-org/llama.cpp/releases/tag/b13045>
- 本地取证：`原始取证/A17-llama-build.md`、`原始取证/A17-llama-readme.md`

### CPU MoE、PLE lazy、MTP 是否支持

在 **llama.cpp 参数/调度层**，这三项都是通用机制，不绑定 CUDA：

- `--cpu-moe` / `--n-cpu-moe N`：把全部或前 N 层 MoE 专家权重放到 CPU。
- `-ot per_layer_token_embd=CPU`：把 Qwen4 的 PLE/Engram 张量指定到 CPU 缓冲。
- `--load-mode mmap` + `--lazy-mode on`：对 per-layer embedding 等大张量按需从磁盘读取，要求 mmap。
- `--spec-type draft-mtp` / `--spec-draft-n-max`：通用 speculative decoding 接口，MTP head 在主 GGUF 内。

因此，**Vulkan 二进制“能接受”这套参数组合**。但这只证明接口存在，不等于 Vulkan 后端对 Qwen4 的每个 kernel、每种多 token 验证批次都已在 4060 Ti 8GB 上验证稳定。

实际 Vulkan Qwen4 故障记录：

- `#33827`：AMD gfx1151 / Strix Halo，Qwen4 在 Vulkan 下只要 decode step 多于 1 token 就 `0xC0000409`；`GGML_VK_DISABLE_COOPMAT=1` 可绕过，后来确认是旧 AMD Windows 驱动 bug，更新驱动后恢复。说明 Vulkan 的“多 token”路径确实可能受驱动影响。
- `#33763`：Intel UHD iGPU，Vulkan 在约 23K token 长 prompt 后输出空串/异常，重启才恢复。说明 Vulkan 不是所有设备上的长上下文稳定保证。
- `#33862`：多块 Polaris10 RX 580，Vulkan `--split-mode layer` 下 Qwen4 输出连续 `////`。这是多 GPU/旧 AMD 驱动组合的失败记录，不是 NVIDIA Ada 单卡结论。
- LM Studio `#2715`：Qwen4 的 Vulkan runtime 在 Windows 上 3 个以上并行请求时崩溃；单请求/低并发不等于高并发安全。

补充：`#33763` 的命令实际已经使用了 `--flash-attn off --lazy-mode on -ot per_layer_token_embd=CPU`，说明 Vulkan 后端确实跑过 PLE lazy + CPU override；它在约 16K 时仍能回答，到约 23K 才出现空输出。该 issue 后来被标为 `#32370` 的 duplicate，因此不能把它当作未归档的新故障，但可以作为“Vulkan 组合已实例化、长上下文仍有设备相关风险”的证据。

来源：

- <https://github.com/ggml-org/llama.cpp/issues/33827>
- <https://github.com/ggml-org/llama.cpp/issues/33763>
- <https://github.com/ggml-org/llama.cpp/issues/33862>
- <https://github.com/lmstudio-ai/lmstudio-bug-tracker/issues/2715>
- 本地取证：`原始取证/A17-llama-issue-33827.html`、`A17-llama-issue-33763.html`、`A17-llama-issue-33862.html`、`A17-lmstudio-issue-2715.html`

### Vulkan 性能代价

没有找到 4060 Ti 8GB 的 Vulkan/CUDA 同 prompt、同量化、同上下文受控 A/B，因此不能给出精确百分比。可用证据只能给出量级：

- `#33789` 同一用户：CUDA 短英文约 11–25 tok/s；Vulkan 中文长 prompt 在 32K 下约 35 tok/s。这不是严格 A/B，但至少说明 Vulkan 在该故障机上不是“慢到不可用”。
- RTX 4060 Ti 8GB + 32GB、`UD-IQ4_XS`、llama.cpp b13023 的近似机实测：32K/64K decode 约 **43.8 tok/s**，prefill 约 526–529 tok/s，显存峰值 **6.54–7.36GB**。这是 CUDA/llama.cpp 基线，不是 Vulkan 数据。
- 另一个 RTX 4060 Ti 8GB + 64GB、`UD-IQ3_XXS`、40K 的公开记录：decode 约 **35–39 tok/s**，prefill 约 **900 tok/s**，显存峰值约 **7.5GB**，系统内存峰值约 **35.8GB**。该记录也没有明确证明后端是 Vulkan。
- 因此对目标机的合理预期是：Vulkan 若稳定，decode 可能落在 **30–45 tok/s** 量级；32K 上下文显存仍会逼近 7GB 左右，系统内存与 NVMe 仍是主要压力。这个区间是证据外推，不是承诺值。

来源：

- <https://github.com/ggml-org/llama.cpp/issues/33789>
- <https://www.locdd.com/t/topic/117653>
- 本地取证：`原始取证/A08-locdd-4060ti8g32g.md`、`原始取证/A08-issue-33789-latest.md`、`原始取证/A06-中文社区与B站实践.md`

## 推荐执行顺序

### 第 0 步：先固定故障签名

用 b13045 CUDA 12.4，保存完整启动参数和 `-lv 4` 日志。Windows 事件查看器确认：

- faulting module 是否为 `cublasLt64_12.dll`
- exception code 是否为 `0xc000001d`
- 是否在 prompt processing 开始时立即退出

只有签名相同，才把后续判断归入 `#33789`；否则不要把所有 Windows CUDA 崩溃都套到这个 issue。

### 第 1 步：一次最小 CUDA 排除

```
llama-server.exe -m <Qwen4-UD-Q3_K_XL-00001-of-00002.gguf> ^
  --n-cpu-moe 36 ^
  -ot per_layer_token_embd=CPU ^
  --load-mode mmap --lazy-mode on ^
  -c 16384 -np 1 -fa off --no-mmproj ^
  --spec-type none -lv 4
```

若同一 `cublasLt64_12.dll` / `0xc000001d` 仍出现，停止继续堆 CUDA 参数。原报告已证明 `-fa off`、不同 CPU DLL、mmap/none 不能解决。

### 第 2 步：CUDA 13.5 只做一次对照

使用独立的 `llama-b13045-bin-win-cuda-13.5-x64.zip` 和对应 DLL 目录，避免旧 `cublasLt64_12.dll` 混入 PATH。成功则保留为 CUDA 临时方案；失败则不再把 CUDA 12.4/13.5 当主要修复方向。

### 第 3 步：Vulkan 作为生产退路

先跑单并发、无 MTP、无视觉的保守配置：

```
llama-server.exe -m <Qwen4-UD-Q3_K_XL-00001-of-00002.gguf> ^
  --n-cpu-moe 36 ^
  -ot per_layer_token_embd=CPU ^
  --load-mode mmap --lazy-mode on ^
  -c 32768 -np 1 -fa off --no-mmproj ^
  --spec-type none -lv 4
```

验收通过后再逐项放开：

1. `-fa auto` 或 `-fa on`，比较 TTFT、decode 和显存。
2. `--spec-type draft-mtp --spec-draft-n-max 1`，先只测 depth 1。
3. 只有 depth 1 稳定且净收益为正，才试 depth 2；8GB + CPU 专家卸载场景已有“MTP 不升反降”的公开记录，不能默认开启。
4. 最后再测 64K；32K 是更适合 8GB/32GB 的日常档。

## 对 Vulkan MTP 的判断

- **接口层：支持。** `--spec-type draft-mtp` 是 llama.cpp 通用参数，不要求 CUDA。
- **Ada 8GB 实机层：未证实。** 没找到 4060 Ti 8GB + Windows + Vulkan + Qwen4 + MTP depth 1/2 的完整日志。
- **风险层：不能把 CUDA 的 MTP 问题直接外推到 Vulkan，也不能把 Vulkan 的多 token 驱动问题忽略。** Vulkan 多 token/多并发路径已有 AMD 和 LM Studio 的失败记录；目标机必须先用单并发、MTP off 通过，再打开 MTP。
- **工程默认值：** Vulkan 首跑 MTP off；稳定后测 depth 1。对 8GB + CPU MoE，MTP 的冷专家读取成本很可能吞掉投机收益。

## 缺口回执

| 编号 | 缺口 | 类别 | 处置/状态 |
|---|---|---|---|
| A17-G01 | 没有 RTX 4060 Ti 8GB + Windows 11 + b13045 Vulkan + Qwen4 + CPU MoE + PLE lazy 的完整同机日志 | 客观：需真机/端到端 | 转人工；不可由继续搜网页补齐 |
| A17-G02 | 没有 RTX 4060 Ti 8GB 上 CUDA 与 Vulkan 同 prompt、同量化、同上下文的受控 A/B | 客观：需真机 | 转人工；当前只能用 4070 SUPER Vulkan 35 tok/s、4060 Ti CUDA 43.8 tok/s 做量级参考 |
| A17-G03 | 没有 4060 Ti 8GB Vulkan + MTP depth 1/2 的稳定性和收益数据 | 客观：需真机 | 转人工；首跑必须 MTP off，再单独测 depth 1 |
| A17-G04 | `#33789` 仍为 open / `bug-unconfirmed`，b13045 release notes 没有修复条目 | 客观：官方未公告修复 | 如实写“未见修复公告”，不能写成已修 |
| A17-G05 | 没有 NVIDIA Ada 单卡 Vulkan 长中文 32K 的第二个独立实测；现有最强对照是同一 `#33789` 报告者的 Vulkan 成功 | 可补派但本轮按指令停止扩搜 | 保留为证据强度缺口；主报告应标“单例交叉对照，非同机 A/B” |
| A17-G06 | Vulkan qwen4exp 的 HC_POST 融合优化 PR `#33710` 仍 Open | 可补派但本轮按指令停止扩搜 | 说明 b13045 Vulkan 可能仍有该融合性能损失；不影响“能否运行”的判断 |

## 本地取证索引

| 文件 | 内容 |
|---|---|
| `原始取证/A17-llama-readme.md` | llama.cpp 官方 README，后端/构建入口 |
| `原始取证/A17-llama-build.md` | 官方 Windows Vulkan/CUDA 构建说明 |
| `原始取证/A17-llama-backend-dir.html` | 官方 backend 文档目录 |
| `原始取证/A17-llama-release-b13045.json` | 未落盘：GitHub API 返回 403；以 A08 release 页面为准 |
| `原始取证/A08-llama-release-b13045.md` | b13045 Windows CUDA 12.4/13.5/Vulkan 资产 |
| `原始取证/A17-llama-issue-33789.html` | `#33789` 当前 HTML 快照 |
| `原始取证/A08-issue-33789-latest.md` | `#33789` 原报告、Vulkan 对照、CUDA 11/12/13 复现 |
| `原始取证/A17-llama-issue-33673.html` | Qwen4 MTP CUDA illegal memory access 长线程 |
| `原始取证/A17-llama-issue-33827.html` | Vulkan 多 token/AMD gfx1151 故障与驱动修复 |
| `原始取证/A17-llama-issue-33862.html` | Vulkan 多 GPU Polaris10 输出 `////` |
| `原始取证/A17-llama-issue-33763.html` | Vulkan Intel iGPU 长 prompt 空输出 |
| `原始取证/A17-llama-pull-33710.html` | Vulkan qwen4exp HC_POST 融合优化仍 Open |
| `原始取证/A17-llama-b13045-arg.cpp` | `--cpu-moe`、`--n-cpu-moe`、`-ot`、`--load-mode`、`--lazy-mode`、`--spec-type` 官方源码参数 |
| `原始取证/A17-lmstudio-issue-2715.html` | Windows Vulkan Qwen4 多并发崩溃 |
| `原始取证/A08-locdd-4060ti8g32g.md` | RTX 4060 Ti 8GB/32GB、llama.cpp 43.8 tok/s、6.54–7.36GB VRAM |
| `原始取证/A06-中文社区与B站实践.md` | RTX 4060 Ti 8GB/64GB、35–39 tok/s、7.5GB VRAM、MTP 不升反降 |

