# A11：原生 Windows 11 CUDA 与 WSL2 CUDA 比较

> 调查截止：2026-12-07  
> 目标机：Ryzen 7 7800X3D、32 GB DDR5-6000、RTX 4060 Ti 8 GB、Windows 11  
> 目标负载：`Qwen4-35B-A3B`、llama.cpp、`UD-Q3_K_XL`、16K～32K、CPU MoE + 8GB GPU 热缓存、Engram mmap  
> 取证口径：外网经 `http://127.0.0.1:7897`；只保存文本信息页；未下载模型或二进制，未在本机运行 llama.cpp。

## 0. 结论先行

**默认先用原生 Windows 11 CUDA，不把 WSL2 作为首发环境。**

理由不是“原生 Windows 一定更稳”，而是：

1. **原生 Windows 的容量、文件路径和安装链最短。** 32GB RAM、8GB VRAM、GGUF 和 NVMe 都直接可见；官方 b13045 同时提供 Windows CUDA 12.4、CUDA 13.5 和 Vulkan 预编译包，无需先装虚拟化环境。
2. **现有 Qwen4 4060 Ti 8GB + 32GB 的真实运行数据来自 Windows。** A08 已找到同机 `UD-IQ4_XS` 的 RAM/VRAM 日志；WSL2 侧没有 Qwen4 同配实测。
3. **WSL2 默认只有约 16GB 内存可见。** Microsoft 文档写明 `.wslconfig` 的 `memory` 默认是 Windows 总内存的 50%；本机 32GB 会只给 WSL VM 约 16GB，低于 Qwen4 Q3 预计 18～20GiB 的进程 RSS，必须先手工扩到约 24GB。
4. **#33789 是“特定 Windows CUDA 组合”的未确认风险，不是 Windows 已全灭。** 原报告在 RTX 4070 SUPER 12GB + 32GB 上复现；另一位 RTX 5070 Ti 16GB 用户用同模型、同 release 和 1,582 token 中文 prompt 未复现。截至抓取时 issue 仍为 open / `bug-unconfirmed`。
5. **#33789 在 WSL2 有“机制上可能绕开”的解释，但没有任何公开 WSL2 复现或修复记录。** Windows 崩溃落在 `cublasLt64_12.dll`；WSL2 使用 Linux CUDA 用户态库，理论上不调用该 DLL，但仍经过 Windows NVIDIA 驱动和 GPU 半虚拟化路径，不能写成“WSL2 已修”。
6. **原生 Windows 崩溃时，优先切 Windows Vulkan，而不是立刻重装 WSL2。** #33789 原报告明确记录：CUDA 11/12/13 均崩，Vulkan 32K、约 35 tok/s 正常。Vulkan 是零重启、零虚拟化的隔离实验；如果 Vulkan 速度和功能可接受，就不需要 WSL2。

## 1. 默认路线与迁移判据

### 1.1 推荐顺序

| 顺序 | 平台/后端 | 用途 | 何时停止继续往下走 |
|---:|---|---|---|
| 1 | **原生 Windows 11 + llama.cpp CUDA 12.4** | 默认首跑、同机基准、保留完整 32GB 与直接 mmap | 16K/32K 代表中文 prompt 连续通过，显存峰值可控，速度可接受 |
| 2 | **原生 Windows 11 + llama.cpp Vulkan** | #33789 CUDA 崩溃、CUDA 驱动 reset 的诊断/临时生产 | 中文长 prompt 稳定，速度与上下文满足需求 |
| 3 | **WSL2 Ubuntu + llama.cpp Linux CUDA** | CUDA 稳定性和 CPU/GPU 混合性能的替代路径 | 只有 WSL2 同机 A/B 明显胜出才保留 |
| 4 | 专用引擎/其他框架 | 前三条都不满足时的后续选型 | 不属于本路结论 |

这里的“原生 Windows”同时包含 CUDA 和 Vulkan，不是只准用 CUDA。**默认先原生，不等于死磕原生 CUDA。**

### 1.2 满足以下任一条件，才进入 WSL2

1. 原生 Windows CUDA 在目标模型的代表性中文 prompt 上稳定复现 #33789：
   - 进程 `exit 1` 或 `0xC000001D`；
   - Windows Event Viewer 指向 `cublasLt64_12.dll`；
   - 多版本 CUDA / `-fa off` / mmap 与 no-mmap 均不能消除。
2. 原生 Windows Vulkan 也不可接受：
   - 崩溃或输出错误；或
   - 速度、上下文、MTP/工具调用等功能明显不满足使用。
3. 已确认瓶颈是 CPU/GPU 混合 prefill，而不是显存或模型容量；需要验证 Linux CPU 路径能否明显改善。  
4. 愿意为 WSL2 额外承担约 24GB 的 VM 内存配置、约 31GB 的 ext4 模型副本和独立故障面。

### 1.3 不建议因为“WSL2 是 Linux”就直接首发

WSL2 是轻量虚拟机，不是裸金属 Linux。它使用 Linux 内核与用户态，但：

- GPU 仍经 Windows NVIDIA 驱动、DXG/GPU-PV 路径；
- NVIDIA 明确列出 pinned system memory 容量受限；
- NVML/`nvidia-smi` 在 WSL 中只支持部分查询；
- 文件放在 `/mnt/c` 会跨 Windows/Linux 文件系统，Microsoft 明确建议 Linux 侧工作负载把文件放在 WSL 原生文件系统。

因此“Linux CPU 后端在裸机上有优势”不能直接等价为“这台机器的 WSL2 一定更快”。

## 2. 稳定性比较

| 维度 | 原生 Windows CUDA | WSL2 CUDA | 裁决 |
|---|---|---|---|
| 当前最贴近 Qwen4 的公开问题 | #33789：特定 Windows CUDA 组合中文 prompt 崩溃；Vulkan 可绕过 | 未找到 Qwen4 + WSL2 的复现/成功日志 | 原生风险已知，WSL 风险未知 |
| #33789 是否普遍 | 否。RTX 5070 Ti 16GB + 32GB 用户测试 34 token 与 1,582 token 中文均可运行 | 没有 WSL2 对照 | 不能写“所有 Windows 都崩” |
| #33789 是否已修 | 未见正式修复；issue 仍 open / `bug-unconfirmed` | 无 WSL2 结论 | 不能写“WSL2 已修” |
| 其他系统级问题 | #33908 `fit on` 覆盖 PLE 的 CPU override；#33970 默认 host cache 驱逐 mmap experts | #31670 曾报告 WSL2 显存发现错误；#32709 曾报告 WSL2 CUDA 13.5 `--list-devices` 段错误 | 两边都有独立兼容矩阵，不能只数 Windows issue |
| 显存自动发现 | 原生 `nvidia-smi` 和 llama.cpp 一般能看到完整设备信息 | WSL 中 NVML 查询不完整；已有特定 WSL2 显存发现错误报告 | 8GB 机器应显式设 offload/cache，避免依赖 `--fit on` |
| 崩溃观测 | Event Viewer、WER、驱动日志齐全 | Windows 侧仍有 NVIDIA 日志；Linux 侧另有 dmesg/进程 core | 原生排障链路更短 |

### 2.1 #33789 的事实边界

原报告事实：

- Windows 11 x64、Ryzen 7 9700X、RTX 4070 SUPER 12GB、32GB DDR5；
- `UD-Q3_K_XL`、`--n-cpu-moe 36`、16K；
- 英文和很短中文正常，特定中文 prompt 在 prompt processing 开始即退出；
- CUDA 11、12、13 在 LM Studio 的 llama.cpp runtime 下都出现 `0xC000001D`；
- Event Viewer 指向 `cublasLt64_12.dll`；
- Vulkan 32K、约 35 tok/s 正常。

反证：

- RTX 5070 Ti 16GB 用户用同 release、同模型、同命令，中文短 prompt 和 1,582 token 中文段落均正常；
- 说明这是驱动、显卡、运行时组合相关风险，不是 Qwen4 在所有 Windows 上的确定性 bug。

对目标机的外推：RTX 4060 Ti 8GB 没有 #33789 公开记录，必须真机复测。  
对 WSL2 的外推：Linux CUDA 用户态不加载崩溃的 Windows `cublasLt64_12.dll`，所以 WSL2 **有理由成为候选绕过路径**；但没有同机证据，不能升格为定论。

## 3. 内存与显存可见性

### 3.1 RAM

Microsoft 当前文档：

- WSL 2 的 `memory` 默认值为 Windows 总内存的 50%；
- `swap` 默认是可用 RAM 的 25%；
- `.wslconfig` 默认不存在，需在 `%UserProfile%\.wslconfig` 手工创建；
- `autoMemoryReclaim` 当前默认值是 `dropCache`，会立即回收缓存页。

目标机推算：

| 项目 | 原生 Windows | WSL2 默认 | WSL2 必配 |
|---|---:|---:|---:|
| 可见物理内存 | 约 32GB，系统与后台共同使用 | 约 16GB VM 上限 | `memory=24GB` 或按实测调到 24～26GB |
| Qwen4 Q3 预计进程工作集 | 18～20GiB（A08 外推） | 16GB 放不下 | 24GB 才给 guest 留 4～6GB |
| Windows 侧剩余 | 与进程共享 32GB | VM 上限之外约 16GB，但 guest 也可能用满 | 关浏览器/录屏/游戏，监控 Windows available |
| mmap 页缓存归属 | Windows system/page cache | Linux guest page cache；底层仍落在 VHDX | 不要用 `/mnt/c` |

**WSL 不能凭空增加 32GB。** 它只是把 Windows 原生进程的一部分内存搬进可控上限的 Linux VM。Q3 仍然紧，IQ4 仍然更紧。

建议 `.wslconfig` 起点：

```ini
[wsl2]
memory=24GB
processors=8
swap=8GB

[experimental]
autoMemoryReclaim=gradual
```

说明：

- `memory=24GB` 是容量起点，不是性能承诺；若 Windows 桌面明显被挤压，先关后台而不是继续加。
- `autoMemoryReclaim=gradual` 用于避免默认 `dropCache` 在 mmap 工作集上过度回收；做严格 A/B 时可临时设 `disabled`，测完恢复。
- 不应依赖 8GB swap 救 Qwen4；swap 只防止硬 OOM，持续进入 swap 就表示设置不合格。

### 3.2 VRAM

原生 Windows：

- `nvidia-smi` 可直接查看总量、进程、利用率、温度；
- llama.cpp 自动显存发现通常完整；
- 仍应关闭桌面/浏览器硬件加速，因为 8GB 中已有系统与显示器占用。

WSL2：

- WSL 能看到真实 NVIDIA GPU，并运行 CUDA；
- NVIDIA 文档限制 `nvidia-smi` 查询，GPU utilization、active compute process 等并非全部可用；
- WSL 还限制 pinned system memory，可能影响 CPU expert 到 GPU 热缓存的搬运；
- 已有 #31670 报告 WSL2 显存发现错误，虽不是 4060 Ti，但足以反对依赖自动 fit。

因此两种平台在 Qwen4 上都应：

- `--fit off`；
- 显式 `--n-cpu-moe` / `--cpu-moe`；
- 显式 `--moe-cache-mib`；
- 首跑按 1024MiB GPU expert cache，7.2GiB 告警、7.6GiB 硬停；
- 用 Windows 侧 `nvidia-smi` 作为最终 VRAM 真值，不只看 guest 内读数。

## 4. 文件 mmap 与页缓存

### 4.1 原生 Windows

- GGUF 就在 NTFS/NVMe 上，`mmap` 直接映射，无文件复制。
- 系统 page cache 与 llama.cpp `--cache-ram` 是两层不同机制；A08 已确认默认 host cache 会驱逐 mmap experts，应设 `--cache-ram 0`。
- 优点是文件路径最短、没有 9P/DrvFs；缺点是 Windows 页缓存和后台程序共同竞争同一可用内存。

### 4.2 WSL2

两条路径差别很大：

| 模型位置 | 行为 | 建议 |
|---|---|---|
| `/mnt/c/...` | WSL 通过 DrvFs/跨文件系统路径访问 Windows 盘；Microsoft 明确说 Linux 侧工作负载放 `/mnt` 性能较差 | **不要用于首跑或性能基准** |
| `/home/...` 的 ext4.vhdx | Linux 原生 mmap/页缓存，符合 Microsoft 的“Linux 工具读取 Linux 文件系统”建议 | **WSL2 唯一推荐路径** |

代价：

- 需要把约 30.9GB 的两分片 GGUF 放进 WSL 的 ext4；Windows 原件若保留会占双份盘；
- VHDX 会动态增长，需预留磁盘并管理容量；
- guest Linux page cache 受 `memory=24GB` 上限约束；
- `autoMemoryReclaim=dropCache` 会让 mmap 热页更容易被回收。

仍应设 `--cache-ram 0`。这是 A08 #33970 的跨平台维护结论，不是 Windows 特有问题。

### 4.3 文件行为的结论

**原生 Windows 在“无复制、无跨文件系统层”上天然更简单。WSL2 只有把模型放进 ext4 后才值得比较；用 `/mnt/c` 跑 Qwen4 是本机 32GB/8GB 条件下的反模式。**

## 5. 安装成本

### 5.1 原生 Windows

最省步骤：

1. 下载 b13045 Windows CUDA 12.4 ZIP 与 CUDA runtime DLL ZIP；
2. 解压；
3. 直接用 GGUF 启动 `llama-server.exe`；
4. 若 CUDA 崩溃，再下载同版本 Windows Vulkan ZIP 做对照。

无需管理员开启虚拟化、无需重启、无需迁移模型。  
风险是 #33789、驱动差异和 Windows 页缓存竞争。

### 5.2 WSL2

最少步骤：

1. 管理员 PowerShell 运行 `wsl --install`；
2. 重启 Windows；
3. 初始化 Ubuntu 用户；
4. `wsl --update`，确认 WSL 2 与内核版本；
5. 保持 Windows NVIDIA 驱动，**不要在 WSL 内安装 Linux display driver / `cuda-drivers` / `nvidia-open`**；
6. 验证 `nvidia-smi`（必要时用 `/usr/lib/wsl/lib/nvidia-smi`）；
7. 下载 b13045 Ubuntu CUDA 12.8 预编译包和 runtime；
8. 把约 31GB 模型放进 ext4；
9. 建 `.wslconfig`、重启 WSL；
10. 建立 Windows 侧启动、日志和显存监控。

官方 b13045 有 Ubuntu CUDA 预编译包，因此不必一定自行编译；若走源码构建，llama.cpp 文档要求安装 CUDA Toolkit，成本再增加。

**成本判断：Windows 是分钟级、低权限、低迁移；WSL2 是半小时级、管理员 + 重启 + 双份盘 + 配置。**

## 6. 预期性能

必须拆成三种负载，不能给一个“谁快多少”的总数。

### 6.1 全 GPU、模型完全驻显存

GitHub CUDA 性能讨论 #15013 有一条 WSL2 自报：

- RTX 3060 12GB、Windows + WSL2 Ubuntu 24.04、CUDA 13.3；
- Llama 2 7B Q4_0、FA on；
- WSL2 `pp512 = 2407.93 ± 10.64 t/s`，与现有原生 Windows 3060 条目 `2407.67` 基本相同；
- WSL2 `tg128 = 75.58 ± 0.09 t/s`，作者按原生条目估算约 1.7% decode 损失；
- Windows 桌面有后台 GPU 负载时，WSL2 decode 降到 `67.27 ± 1.36 t/s`，关闭后台后恢复 75.58，差约 12%。

裁决：

- 全 GPU 路径上，WSL2 的 CUDA 半虚拟化开销通常很小；
- 对本机更重要的不是虚拟化，而是 **Windows 桌面是否偷走 8GB 显存**；
- 这条是单一社区样本，且模型/显卡不是 Qwen4/4060 Ti，只能用于量级判断。

### 6.2 CPU/GPU 混合 MoE

这是本机真实形态：Qwen4 的大部分 routed experts 在 CPU，GPU 只保留热缓存。

两侧证据的方向相反：

- 2024 年 llama.cpp #6442：Mixtral 部分 offload，Windows 比 Linux 慢约 20%～33%；完全相同，全 GPU 7B 基本持平。
- 2026-04-27 r/LocalLLaMA 同机基准：RTX 5080 16GB + i9-14900KF，Qwen3.5-35B-A3B 在 CPU/GPU hybrid 下，Linux prompt processing `742 t/s`，Windows `305 t/s`，Linux 高约 143%；decode Linux `52.2` 对 Windows `48.1 t/s`，仅高约 8.5%。

这说明：

- **原生 Linux 的 CPU 侧 prefill 可能大幅优于 Windows；**
- 对本机这种 CPU-heavy MoE，WSL2 有潜在性能动机；
- 但上述数据是裸金属 Linux，不是 WSL2；WSL2 的 pinned memory、VM 内存上限和 `/mnt/c` 会吃掉部分收益，Qwen4 也没有 WSL2 实测。

合理预期：

- 全 GPU decode：WSL2 与原生 Windows 近似，损失通常个位数百分比；
- CPU MoE hybrid prefill：若使用 ext4 + 足够 VM 内存，WSL2 **可能明显快于原生 Windows**；
- CPU pinned-memory 与专家搬运很重时，WSL2 也可能不如裸金属 Linux，甚至接近 Windows；
- 没有同机 A/B 前，不能承诺“WSL2 快 2 倍”。

### 6.3 Windows Vulkan

#33789 的 Vulkan 对照是 RTX 4070 SUPER 12GB、Qwen4 Q3、32K、约 35 tok/s。  
这证明 Vulkan 可运行，但不证明 4060 Ti 8GB 的速度或 MTP 功能完整。Vulkan 应先作为稳定性旁路，不先作为速度冠军。

## 7. 两边必须共用的参数防线

无论选 Windows 还是 WSL：

```text
--load-mode mmap
--lazy-mode on
-ot per_layer_token_embd=CPU
--fit off
--cache-ram 0
--ctx-size 16384
--parallel 1
-ctk q8_0 -ctv q8_0
```

首跑再显式设置：

- `--n-cpu-moe 40` 或 `--cpu-moe`，二选一；
- `--moe-cache-mib 1024`，只按 128/256MiB 增量上调；
- MTP 首跑关闭；稳定后再测 `--spec-draft-n-max 1`；
- 视觉投影器首跑不加载；
- 不用 `--fit on`，它会掩盖真实 offload。

## 8. 最小 A/B 验证方案

要在后续真机阶段回答“是否值得迁 WSL2”，至少做同一模型、同一量化、同一提交、同一参数：

1. 准备三种固定中文 prompt：短、约 4K、约 16K；
2. 每种连续 3 次，记录：
   - 是否 exit / CUDA error；
   - Event Viewer 模块与异常码；
   - prompt processing t/s、decode t/s、TTFT；
   - Windows available RAM、Commit、Page Input；
   - GPU dedicated/used、峰值 VRAM；
3. 先测 Windows CUDA；
4. 若崩溃，测 Windows Vulkan；
5. 若 Vulkan 不可用或 CPU hybrid 性能不足，再测 WSL2：
   - 模型在 ext4；
   - `memory=24GB`；
   - 关所有 Windows GPU 消费者；
   - 用 Windows 侧 `nvidia-smi` 审最终 VRAM；
6. 只有当 WSL2 在 16K/32K 中文长会话上通过，并且相对原生 Vulkan/CUDA 的收益大于维护成本，才定为长期方案。

## 9. 证据索引

### 官方/一手

- Microsoft `.wslconfig`：<https://learn.microsoft.com/en-us/windows/wsl/wsl-config>
- Microsoft WSL 跨文件系统：<https://learn.microsoft.com/en-us/windows/wsl/filesystems>
- Microsoft WSL 安装：<https://learn.microsoft.com/en-us/windows/wsl/install>
- Microsoft WSL GPU 计算：<https://learn.microsoft.com/en-us/windows/wsl/tutorials/gpu-compute>
- NVIDIA CUDA on WSL：<https://docs.nvidia.com/cuda/wsl-user-guide/index.html>
- llama.cpp build 文档：<https://github.com/ggml-org/llama.cpp/blob/master/docs/build.md>
- llama.cpp b13045：<https://github.com/ggml-org/llama.cpp/releases/tag/b13045>
- llama.cpp #33789：<https://github.com/ggml-org/llama.cpp/issues/33789>
- llama.cpp #33789 对照与 Vulkan 结论：同 issue 评论
- llama.cpp CUDA 性能讨论 #15013：<https://github.com/ggml-org/llama.cpp/discussions/15013>
- WSL2 显存发现异常 #31670：<https://github.com/ggml-org/llama.cpp/issues/31670>
- WSL2 CUDA 13.5 `--list-devices` 段错误 #32709：<https://github.com/ggml-org/llama.cpp/issues/32709>
- 旧版 Windows/Linux partial-offload 差距 #6442：<https://github.com/ggml-org/llama.cpp/issues/6442>

### 社区/交叉证据

- Daniel Cosenza，2026-10-13，《Running llama.cpp in WSL 2: CUDA Offload, GGUF Selection, and Reproducible Benchmarks》：  
  <https://danielcosenza.com/posts/wsl-llama-cpp-cuda-offload/>  
  该文是复现模板，作者明确声明自己没有实际运行 GPU/WSL/模型/benchmark；不能拿它当性能实测。
- Brave 搜索快照中的 r/LocalLLaMA 2026-04-27 同机基准：  
  Windows 11 25H2 vs Lubuntu 26.04，llama.cpp b8929、CUDA 13.1、RTX 5080 16GB、i9-14900KF；混合 Qwen3.5-35B-A3B 的 Linux prompt prefill 高约 143%，decode 高约 8.5%。原始 Reddit 正文未稳定打开，存证与摘要见 `A11-brave-windows-wsl-llama-cpp.html`。
- 社区迁移痛点：WSL2 CUDA 可用，但 `/mnt/c` 慢、需把大模型放进 ext4、接近 GPU OOM 时主机显示可能受影响；此条来自搜索结果摘要，未取得原帖正文，因此只作运行注意事项，不作稳定性定论。

### 本路原始取证

- `A11-ms-wsl-config.html`
- `A11-ms-wsl-filesystems.html`
- `A11-ms-wsl-install.html`
- `A11-ms-wsl-gpu-compute.html`
- `A11-nvidia-cuda-wsl-user-guide.html`
- `A11-llama-build.md`
- `A11-llama-release-b13045.html`
- `A11-llama-issue-33789.html`
- `A11-llama-discussion-15013-cuda-performance.html`
- `A11-llama-issue-31670-wsl-free-vram.html`
- `A11-llama-issue-32709-wsl-cuda-list-devices.html`
- `A11-llama-issue-6442-windows-linux.html`
- `A11-danielcosenza-wsl-llama-cpp-cuda-offload.html`
- `A11-brave-windows-wsl-llama-cpp.html`
- `A11-brave-reddit-wsl2-llamacpp.html`
- `A11-github-llama-issues-wsl2-cuda.html`
- `A11-github-llama-issues-wsl-performance.html`
- `A11-github-llama-issues-qwen4-wsl.html`
- `A11-github-llama-issues-windows-wsl.html`

## 10. 缺口回执

### 可补派缺口

| 编号 | 缺口 | 为什么仍需补 | 当前状态 |
|---|---|---|---|
| A11-G1 | 只有一条 RTX 3060 的 WSL2 vs 原生 Windows llama.cpp CUDA 对照，且模型不是 Qwen4 | 全 GPU 性能“近似持平”需要第二独立样本；当前只能写成单一社区量级证据 | 待处置；按本次指令未继续扩搜 |
| A11-G2 | 没有 Qwen4 专用 WSL2 迁移案例 | 现有社区案例只证明 llama.cpp 能在 WSL2 CUDA 工作，不证明 Qwen4 架构、Engram、MTP 在 WSL2 的行为 | 待处置；按本次指令未继续扩搜 |
| A11-G3 | Windows Vulkan 在 4060 Ti 8GB 上的 Qwen4 速度、MTP 兼容性未验证 | #33789 只有 4070 SUPER 12GB 的 Vulkan 旁证，不能直接外推 | 待处置；需同配公开日志或真机 |

### 客观缺口

| 编号 | 缺口 | 类别 | 为什么不继续派 |
|---|---|---|---|
| A11-G90 | #33789 在目标 RTX 4060 Ti 8GB 上是否复现 | 需真机/端到端 | 公开 issue 无同卡记录，只能本机跑 |
| A11-G91 | #33789 在 WSL2 中是否消失 | 需真机/端到端 | 没有公开 WSL 复现；Windows 驱动下是否仍触发只能实测 |
| A11-G92 | Qwen4 Q3 在 WSL2 `memory=24GB` 下的真实 Windows/guest 峰值内存 | 需真机 | 受后台、VHDX、页缓存、驱动共同影响 |
| A11-G93 | WSL2 ext4 mmap 与原生 Windows mmap 的同机页缓存/磁盘读差异 | 需真机 | 必须用同一 NVMe、同一模型和同一 prompt 采样 |
| A11-G94 | WSL2 pinned-memory 限制对 Qwen4 CPU expert→GPU 热缓存的具体影响 | 官方从未量化 | NVIDIA 只说明受限，没有本模型/本驱动数值 |
| A11-G95 | CPU/GPU hybrid 下 WSL2 相对原生 Windows 的准确提升比例 | 需真机 A/B | 裸金属 Linux 数据不能替代 WSL2；虚拟机层仍会引入差异 |

## 11. 最终回执

**默认选择：原生 Windows 11 首跑。**

**执行顺序：Windows CUDA 12.4 → 若 #33789 复现则 Windows Vulkan → 只有 Vulkan 不可用或 hybrid prefill 被证实是硬瓶颈，才迁 WSL2。**

**WSL2 不是默认，也不是抢救性唯一解；它是第二诊断/性能实验环境。**

