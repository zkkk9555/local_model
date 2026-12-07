# A08：Windows 32GB 真实内存与稳定性

> 调查截止：2026-12-07  
> 目标机：Windows 11、Ryzen 7 7800X3D、32GB DDR5-6000、RTX 4060 Ti 8GB  
> 目标权重：`unsloth/Qwen4-35B-A3B-GGUF` 的 `UD-Q3_K_XL`，第二分片 Engram 放 NVMe SSD  
> 取证口径：只抓公开文本页，外网走 `http://127.0.0.1:7897`；本轮没有下载模型、二进制、视频或附件，也没有实际启动模型。

## 0. 结论先行

1. **`UD-Q3_K_XL` 在 32GB Windows + 8GB VRAM 上属于“能稳定开工但仍要控后台”的紧内存方案。** 主分片 18.03 GiB；第二片 10.73 GiB 是 Engram，留在 SSD 时不计入常驻权重。按同配置 `UD-IQ4_XS` 的 Windows 实测向下折算，llama.cpp 进程 RSS 预计约 **18～20 GiB**，整机占用约 **27～30 GiB**，空闲物理内存约 **2～5 GiB**；为桌面、浏览器、杀软和短时分配至少留 2 GiB 才比较像“可长期挂着用”。

2. **显存预算约 6.0～7.4 GiB。** 同配置、同引擎的 `UD-IQ4_XS` 实测是：32K 峰值 **6,544 MiB**，64K 峰值 **7,355 MiB**。`UD-Q3_K_XL` 主分片比 IQ4_XS 小约 1.1 GiB，但 8GB 卡通常会用专家缓存把卡填到接近上限，所以不能把 1.1 GiB 全当新增安全边际。首跑应把 GPU 专家缓存从 1024 MiB 起，峰值控制在 **7.2 GiB 以下**。

3. **资源层面：16K 可控，32K 是日常上限，64K 是边界测试。** 这是“内存/显存能否装下”的排序，不是“Windows CUDA 绝对不崩”的保证：

   | 上下文 | 预计 llama.cpp 进程 RSS | 预计显存峰值 | 判断 |
   |---:|---:|---:|---|
   | 16K | 18～19.5 GiB | 约 6.0～6.6 GiB | **最稳首跑档**；文本模式、`parallel 1`、无视觉 |
   | 32K | 18.5～20 GiB | 约 6.2～7.0 GiB | **可用档**；同配置 IQ4_XS 实测 6.54 GiB，需关大户 |
   | 64K | 19～21 GiB | 约 7.0～7.4 GiB | **边界档**；同配置 IQ4_XS 实测 7.36 GiB，只有在预检和监控下试 |

4. **最新 Windows release `b13045` 包含主线 Qwen4 架构支持，但没有证据表明已知的 Windows 稳定性问题已经修完。** `b13045` 是 2026-12-07 发布的 Pre-release（commit `330e9e8`），提供 Windows x64 CUDA 12.4、CUDA 13.5、Vulkan、CPU 等包。Qwen4 支持来自更早合入的 PR #33626；`b13045` 发布说明本身主要是在清理 Metal FA 宏，没有列出 #33789、#33970、#33673、#33908 的修复。

5. **中文长 prompt 的 `exit 1` 已从“可能是内存爆掉”缩小到 CUDA 库执行路径问题。** #33789 的原报告在 RTX 4070 SUPER 12GB + 32GB、`UD-Q3_K_XL` 上复现：CUDA 11/12/13 均可能立即退出，Event Viewer 指向 `cublasLt64_12.dll`、异常 `0xc000001d (STATUS_ILLEGAL_INSTRUCTION)`；同一模型与中文 prompt 在 Vulkan 后端 32K 约 35 tok/s 正常。另一位 RTX 5070 Ti 16GB + 32GB 用户未能复现，因此现在应表述为“特定 Windows/驱动/硬件组合的未关闭风险”，不是所有人的确定故障。

6. **`fit on` 是本机配置的明确地雷。** issue #33908 记录 Qwen4 在 `--fit on` 时 `-ot per_layer_token_embd=CPU` 可能被忽略，Engram 被放到 GPU；同配置实测文章也记录 `--fit on` 时长时间首 token 和内存被压到只剩约 13 MiB。首跑必须显式 `--fit off`。

7. **默认 `--cache-ram 8192` 会把速度问题伪装成“模型太慢”。** #33970 在 30GB Linux 机器上复现：mmap 的 CPU experts 被默认 8 GiB host prompt cache 逐出，20 个不同 prompt 内从约 3 秒/请求恶化到数分钟；第 19 个请求 364 秒。加 `--cache-ram 0` 后，60 个请求 3.3 分钟完成。Windows 32GB 更应显式关闭。

8. **“API hang”有两个互不相同的已知路径。**
   - LM Studio 的 Q4_K_M（36.98GB）在 32GB Windows 上以 `mmap+mlock` 加 lazy load 启动，空闲 RAM 被压到约 0.5GiB，API 直到杀掉 `llama-server` 才恢复。
   - llama.cpp 的 mmap experts 被默认 host cache 驱逐时不一定会杀 API，但会表现为请求迟迟不回、磁盘读持续、从秒级恶化到分钟级；这类应先查 `Page Input`、磁盘占用和 `--cache-ram`，不要误判为模型生成慢。

## 1. 目标权重的内存账本

### 1.1 文件与可回收部分

`UD-Q3_K_XL` 是两分片：

| 项目 | 体积 | 部署含义 |
|---|---:|---|
| 第一片，主体权重（含内嵌 MTP） | 19.3607 GB = **18.03 GiB** | 需常驻主机或通过专家卸载参与计算 |
| 第二片，Engram/PLE | 11.5203 GB = **10.73 GiB** | 以 `mmap + lazy + -ot per_layer_token_embd=CPU` 留在 NVMe |
| 合计下载 | 30.8810 GB = **28.76 GiB** | **不能把 28.76 GiB 当作 RAM 工作集** |

“Engram 放 SSD”的收益来自它是查表、不是整表矩阵乘；每 token 只读少量行。它仍会产生 SSD 读带宽、页缓存占用和冷 token 延迟，但不应该把整张 10.73 GiB 表锁进匿名内存。

### 1.2 预计峰值主机内存

最贴近的目标数据来自同机型的公开 Windows 实测：

- 机器：Win11、RTX 4060 Ti 8GB、**32GB DDR5-4800**、NVMe；
- 权重：`UD-IQ4_XS`，主片 19.1 GiB，Engram 10.7 GiB；
- llama.cpp b13023：
  - 32K：进程 RSS 峰值 **18.92 GiB**，系统可用内存最低 **3.39 GiB**，显存峰值 **6,544 MiB**；
  - 64K：进程 RSS 峰值 **18.93 GiB**，系统可用内存最低 **3.50 GiB**，显存峰值 **7,355 MiB**。

`UD-Q3_K_XL` 的主片比 IQ4_XS 小约 1.1 GiB，但 server、KV、CUDA host buffer、日志和 Windows 后台占用不会同比缩小。因此合理写法是：

- **进程 RSS：约 18～20 GiB**；
- **整机使用：约 27～30 GiB**；
- **最低可用物理内存：约 2～5 GiB**；
- 若后台浏览器/游戏/录屏占用 3～5 GiB，必须按 64K 边界处理，不能同时开。

这里的 `RSS` 不是“模型文件全部被读入”。`mmap` 页可回收，`Private Bytes` / Commit 才能真正区分“锁在内存里的匿名分配”和“SSD/页缓存映射”。监控时两者都要看。

### 1.3 预计峰值显存

同配置 llama.cpp 的 IQ4_XS 已在 32K/64K 测到 6,544/7,355 MiB。Q3 更小的主体主要省主机内存；GPU 仍会装：

- dense / attention / shared experts / router；
- 内嵌 MTP；
- KV；
- `--moe-cache-mib` 指定的专家热缓存；
- CUDA context、compute buffer、GDN recurrent state。

所以合理预算写 **6.0～7.4 GiB**，而不是按主体缩小 1.1 GiB 后直接写 5.4～6.3 GiB。8GB 卡还有桌面显示占用，实践中应设 7.2 GiB 为告警线、7.6 GiB 为硬停线。

## 2. 16K / 32K / 64K 的安全性

以下判断都假设：

- 文本模式，不加载 mmproj；
- `--parallel 1`；
- `--fit off`；
- `--cache-ram 0`；
- Engram 使用 `mmap + lazy + CPU override`；
- MTP 首跑关闭；
- Q8_0 或 F16 KV，按实际版本实测取舍。

### 16K

**资源判断：可控。** 目标机的物理容量明显够，预计显存约 6.0～6.6 GiB、RSS 约 18～19.5 GiB。主要风险不是容量，而是软件缺陷：`fit on` 覆盖 PLE 设置、Windows CUDA 在特定驱动上的 `cublasLt` 退出。

### 32K

**资源判断：可用，但应视为日常上限。** 同配置 IQ4_XS 的 32K 已跑到 6.54 GiB VRAM，Q3 仍接近该量级。只要后台程序占用可控，32K 是 Qwen Code、文档总结和一般 Agent 的合理档。它不是“任意长中文 prompt 都能稳”的保证；issue #33871 在 16GB Windows 卡和 20K 输入上仍出现 FA/CUDA 崩溃。

### 64K

**资源判断：边界，不作为默认。** 同配置 IQ4_XS 的 64K llama.cpp 峰值 7.355 GiB，可用内存最低 3.5 GiB；同一篇文章的长上下文压测在 RustingStrata 64K 满载下还曾把可用内存压到 **0.65 GiB**。Q3 可能稍轻，但仍会触发 Windows 页缓存竞争和桌面卡顿。

只有在以下条件全部满足时才试 64K：

- 16K→32K 连续请求通过；
- `--fit off` 和 `--cache-ram 0` 已生效；
- 已关闭浏览器、游戏、录屏、会议、其他模型；
- nvidia-smi 峰值低于 7.2 GiB；
- `MemAvailable` 始终高于 1.5 GiB；
- 没有 CUDA Event 1000、驱动 reset 或 `nvlddmkm` 13/153。

## 3. 何时应判为 swap、exit 1 或 API hang

### 3.1 swap / pagefile 压力

Windows 不一定使用“swap”这个词，实际表现是 pagefile / hard page fault / commit pressure。建议判据：

- `Available MBytes < 1024` 持续数十秒；
- `Pages Input/sec` 在 decode 或 prompt 处理期间持续升高，同时磁盘活动不像是 Engram 正常查表；
- `Committed Bytes` 接近 `Commit Limit`，或 `% Committed Bytes In Use > 90%`；
- llama 进程 `Private Bytes` 快速上升，而 `Working Set` 不升，随后请求突然变慢；
- 任务管理器 pagefile 使用持续增长，而不是短暂波动。

不要把 Engram 的 SSD 读本身误判为换页。两者都读盘，区别是：Engram lazy read 在 prompt/decode 中有固定用途；pagefile 通常会伴随 commit、hard fault 和其他进程内存压力同时上升。

### 3.2 exit 1

已知路径：

- **中文长 prompt + CUDA**：#33789，`UD-Q3_K_XL`、RTX 4070 SUPER 12GB + 32GB。进程在 prompt processing 开始时立即退出，Event Viewer Event 1000 指向 `cublasLt64_12.dll`，异常 `0xC000001D`。同一用户 Vulkan 后端正常。
- **FA 长 prefill**：#33871，Windows CUDA、约 20K token prompt、`-fa on` 在 18,445 token 处间发 `CUDA illegal memory access`；`-fa off` 同 prompt 8/8 正常。Linux `sm_89` 未复现非法访问，说明存在 Windows/WDDM/CUDA 组合因素。
- **MTP depth ≥ 2**：#33673 仍 open，多个 Windows/Linux 复现；depth 1、无 MTP、单槽的更保守路径通常正常，但不能当作官方修复。

若看见 `3221225501`，它就是 `0xC000001D` 的十进制；若看见 `0xC0000409`，优先查 MTP/CUDA/驱动 reset，而不是先怪 32GB 内存。

### 3.3 API hang

判据应组合“进程仍活着、请求无返回、资源异常”三项：

- `/health` 长时间不返回或请求超过 120 秒无首 token；
- `llama-server` PID 仍在，但 CPU/GPU 利用率都很低；
- `Available MBytes < 512`，或 LM Studio 使用了 `mmap+mlock` 把大文件锁进 32GB；
- `nvidia-smi` 持续有显存占用但 GPU 利用率近 0；
- 进程被杀后 API 立即恢复。

已知 LM Studio 32GB 案例是 Q4_K_M 36.98GB 被 `mmap+mlock` 加载，空闲 RAM 约 0.5GiB，API 无响应；这不是 Q3 的文件尺寸问题，而是锁页策略把“本应流式读取的表”锁进了物理内存。

## 4. 首跑参数与降级顺序

### 4.1 首跑建议

```powershell
llama-server.exe `
  -m .\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf `
  --alias qwen4-35b-a3b `
  --ctx-size 16384 `
  --gpu-layers 999 `
  --n-cpu-moe 40 `
  --moe-cache-mib 1024 `
  -ot per_layer_token_embd=CPU `
  --load-mode mmap --lazy-mode on `
  --fit off `
  --cache-ram 0 `
  -fa on -ctk q8_0 -ctv q8_0 `
  --parallel 1 `
  --host 127.0.0.1 --port 8080
```

注意：

- 首跑不要开视觉、MTP、`--parallel 2`；
- `--n-cpu-moe 40` 与 `--cpu-moe` 二选一，不要同时加；
- 若 #33626 的 b13045 在这台机器上仍出现 33789 的 CUDA exit，先试 `-fa off`/Vulkan 诊断路径，并把“降低量化”排在其后；
- 如果 `--moe-cache-mib 1024` 的峰值低于 6.5 GiB，再以 128/256 MiB 递增，不要直接抄 2048 MiB。

### 4.2 降级顺序

1. 32K 资源不稳：降到 16K；
2. 主页/后台占内存：关闭大户，仍不稳则 `--load-mode none` 做诊断对照；
3. 显存 >7.2 GiB：`--moe-cache-mib` 从 1024 降到 768/512；
4. 长请求变慢：先查 `--cache-ram 0`、mmap 驱逐、`Pages Input/sec`；
5. 中文 prompt exit：记录 Event Viewer 后切 Vulkan，不要先换 Q2；
6. 仍 OOM：切 `UD-Q2_K_XL`，但明确这是容量降级，不是修 Windows CUDA bug。

## 5. 可监测的 PowerShell / CUDA 命令

> 以下仅给出模板，本轮没有执行。建议分别开两个 PowerShell 窗口；CSV 写到话题目录之外，避免污染知识库。

### 5.1 主机 RAM、Commit、Pagefile、进程峰值

```powershell
$out = "$env:TEMP\qwen4-host-monitor.csv"
$rows = @()
for ($i = 0; $i -lt 3600; $i++) {
  $os = Get-CimInstance Win32_OperatingSystem
  $pf = Get-CimInstance Win32_PageFileUsage
  $p  = Get-Process llama-server,llama-cli,llama -ErrorAction SilentlyContinue
  $rows += [pscustomobject]@{
    Time = Get-Date
    AvailableMB = [math]::Round($os.FreePhysicalMemory / 1KB, 1)
    TotalVisibleRAMMB = [math]::Round($os.TotalVisibleMemorySize / 1KB, 1)
    CommitMB = [math]::Round(($os.TotalVirtualMemorySize - $os.FreeVirtualMemory) / 1KB, 1)
    CommitLimitMB = [math]::Round($os.TotalVirtualMemorySize / 1KB, 1)
    PagefileCurrentMB = ($pf | Measure-Object CurrentUsage -Sum).Sum
    PagefilePeakMB = ($pf | Measure-Object PeakUsage -Sum).Sum
    LlamaRSSMB = [math]::Round((($p | Measure-Object WorkingSet64 -Sum).Sum) / 1MB, 1)
    LlamaPrivateMB = [math]::Round((($p | Measure-Object PrivateMemorySize64 -Sum).Sum) / 1MB, 1)
  }
  Start-Sleep -Seconds 1
}
$rows | Export-Csv -NoTypeInformation -Encoding UTF8 $out
```

只看一次快照：

```powershell
Get-CimInstance Win32_OperatingSystem |
  Select-Object @{n='AvailableMB';e={[math]::Round($_.FreePhysicalMemory/1KB,1)}},
                @{n='CommitMB';e={[math]::Round(($_.TotalVirtualMemorySize-$_.FreeVirtualMemory)/1KB,1)}},
                @{n='CommitLimitMB';e={[math]::Round($_.TotalVirtualMemorySize/1KB,1)}}
Get-CimInstance Win32_PageFileUsage |
  Select-Object Name, AllocatedBaseSize, CurrentUsage, PeakUsage
Get-Process llama-server -ErrorAction SilentlyContinue |
  Select-Object Id, CPU, WorkingSet64, PrivateMemorySize64
```

### 5.2 CUDA 显存与利用率

```powershell
nvidia-smi --query-gpu=timestamp,memory.total,memory.used,memory.reserved,utilization.gpu,power.draw,temperature.gpu `
  --format=csv,noheader,nounits -l 1 -f "$env:TEMP\qwen4-gpu-monitor.csv"
```

按 PID 对齐 llama-server：

```powershell
nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv -l 1
```

更轻的滚动观察：

```powershell
nvidia-smi dmon -s pucm -d 1
```

### 5.3 Windows 崩溃、驱动 reset、API 响应

```powershell
Get-WinEvent -FilterHashtable @{
  LogName='Application'; Id=1000; StartTime=(Get-Date).AddHours(-1)
} -ErrorAction SilentlyContinue |
  Format-List TimeCreated, ProviderName, Id, Message

Get-WinEvent -FilterHashtable @{
  LogName='System'; ProviderName='nvlddmkm'; StartTime=(Get-Date).AddHours(-1)
} -ErrorAction SilentlyContinue |
  Where-Object { $_.Id -in 13,153 } |
  Format-List TimeCreated, Id, Message
```

API 首 token/总耗时（发送一个已知短中文 prompt；不要拿长中文 prompt 当首轮稳定性探针）：

```powershell
$body = @{
  model='qwen4-35b-a3b'
  messages=@(@{role='user';content='用中文写一句：本地模型监控测试。'})
  max_tokens=32
  stream=$false
} | ConvertTo-Json -Depth 5

Measure-Command {
  Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:8080/v1/chat/completions' `
    -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 120
} | Select-Object TotalSeconds
```

## 6. b13045 与 Qwen4 支持状态

### 6.1 Release 本身

- 标签：`b13045`
- 页面状态：**Pre-release**
- 发布时间：页面显示 **2026-12-07 12:01**
- commit：`330e9e8999127091dbaf64e88a8831b853c6ae54`
- Windows x64 资产：CPU、CUDA 12.4、CUDA 13.5、Vulkan、OpenVINO 2026.5、SYCL、ROCm 10.0
- 本轮明确保留的 Windows 二进制：`llama-b13045-bin-win-cuda-12.4-x64.zip`、`llama-b13045-bin-win-cuda-13.5-x64.zip`、`llama-b13045-bin-win-vulkan-x64.zip`

### 6.2 Qwen4 支持

- `Qwen4-35B-A3B` 的主线架构支持由 `ggml-org/llama.cpp#33626` 提供，已合入。
- `b13045` 是该支持之后的 Windows build，因此**架构层面可以加载 `qwen4exp`**。
- 但“能加载”不等于“Windows 稳定性问题已修”：
  - #33789：中文长 prompt CUDA `exit 1`，截至本稿仍 **open / bug-unconfirmed**；
  - #33673：MTP depth ≥ 2 的 CUDA illegal memory access，仍 **open**；
  - #33970：默认 `--cache-ram` 驱逐 mmap experts，仍 **open / bug-unconfirmed**；
  - #33908：`fit on` 覆盖 `-ot per_layer_token_embd=CPU`，仍 **open / bug-unconfirmed**。

`b13045` 发布页没有为上述问题列出修复条目。因此部署判断应是：

> **用 b13045 可以试 Qwen4，但不要把版本号更新当作“中文 exit/hang 已解决”。**

## 7. 与现有 A03/A05 的关系

- A03/A05 给出的文件树、Q3 主片 18.03 GiB、Engram 10.73 GiB、lazy/mm-mapped 方案仍成立。
- 本稿新增的是 Windows 目标机附近的**真实内存/显存表现**、最新 issue 状态和风险边界。
- 需要明确纠正两点：
  1. `--fit on` 不能视作中性默认；对 Qwen4 Engram 可能直接失效。
  2. 32K 是资源可用档，而不是“所有 Windows CUDA 长 prompt 都安全档”；软件缺陷与容量是两条独立风险。

## 8. 取证索引

| 文件 | 内容 |
|---|---|
| `原始取证/A08-locdd-4060ti8g32g.md` | 同配置 4060 Ti 8GB + 32GB Windows 的 IQ4_XS 实测：32K/64K RSS、可用内存、VRAM、命令和踩坑 |
| `原始取证/A08-issue-33789-latest.md` | Qwen4 Q3 中文长 prompt exit 1；CUDA Event、Vulkan 对照；截至抓取时状态 |
| `原始取证/A08-issue-33970-latest.md` | 默认 `--cache-ram` 导致 mmap experts 被驱逐，请求到分钟级 |
| `原始取证/A08-issue-33908-latest.md` | `fit on` 让 `-ot per_layer_token_embd=CPU` 失效 |
| `原始取证/A08-issue-33871-latest.md` | Windows 20K prompt + FA 的 CUDA illegal memory access；`-fa off` 对照 |
| `原始取证/A08-issue-33673-latest.md` | MTP depth ≥ 2 的 CUDA illegal memory access 与现有缓解路径 |
| `原始取证/A08-github-issues-qwen4-open.md` | GitHub Qwen4 开放 issue 列表快照 |
| `原始取证/A08-llama-release-b13045.md` | b13045 release 状态、commit、Windows 资产 |
| `原始取证/A08-brave-4060ti-8gb-32gb.md` | 目标硬件的搜索命中与同配实测摘要 |
| `原始取证/A08-brave-reddit-qwen4.md` | Reddit/搜索摘要中的低显存、低内存社区数据 |
| `原始取证/A08-bing-reddit-32gb8gb.md`、`A08-bing-reddit-qwen4.md` | Bing 对 Reddit 的覆盖结果（无独立命中） |
| `原始取证/A08-reddit-search-qwen4.md`、`A08-old-reddit-search-qwen4.md` | Reddit 直接检索被网络策略阻断的文本证据 |

## 9. 缺口回执

### 可补派缺口

1. **没有 RTX 4060 Ti 8GB + 32GB + Qwen4 `UD-Q3_K_XL` 的公开一手运行日志。**  
   当前最接近实测是 `UD-IQ4_XS` 同机 32/64K；Q3 数值是按其主分片小约 1.1 GiB 做的保守外推。需要找 Q3 + Windows + 8GB 的 issue/论坛帖，或本机端到端实测。

2. **没有该目标机上 `pagefile` 的实际增长曲线。**  
   同配文章报告了“系统可用内存最低”和 RSS，但没有逐秒收集 `Committed Bytes`、`Pages Input/sec`、pagefile current/peak。高频 post-cache 和 64K 满载的真实换页阈值仍需实测。

3. **b13045 是否改变 #33789 / #33673 / #33970 / #33908 的行为，尚无可复核回归日志。**  
   release 页面没有列出修复；不能因版本更晚推出“已修”。需要用同一 prompt/参数在 b13045 下复现，或补查后续 PR/commit。

4. **`--load-mode mmap` 与 `--load-mode none` 的同机 A/B 未有 Windows Q3 数据。**  
   当前可确认 mmap 容易被 host cache 驱逐、none 更抗驱逐但常驻匿名内存更高；最佳组合仍需本机测量。

5. **Reddit 原始帖正文未能稳定打开。**  
   直接搜索被 Reddit 网络策略阻断；现只能通过 Brave 搜索摘要和已存 A04 结果交叉。若要引用 Reddit 原评论的完整上下文，需换可用镜像/账号路径。

### 客观缺口

1. **四项硬件完全一致的峰值 RAM/VRAM 只能真机产生。**  
   静态网页无法替代目标机的 Windows 后台、驱动、页表和 SSD 状态。

2. **Windows 中文长 prompt CUDA crash 的根因尚无上游修复公告。**  
   现有证据能定位到 `cublasLt64_12.dll` / `STATUS_ILLEGAL_INSTRUCTION`，但官方尚未关闭 issue，因此不可能给出“已修复”的结论。

3. **精确的 GPU 专家缓存最优值不能从公开证据唯一推出。**  
   工程、KV、上下文、后台显存占用和 Qwen4 的稀疏/线性注意力实现共同决定，官方没有给 Q3 + 4060 Ti 8GB 的唯一常数。

