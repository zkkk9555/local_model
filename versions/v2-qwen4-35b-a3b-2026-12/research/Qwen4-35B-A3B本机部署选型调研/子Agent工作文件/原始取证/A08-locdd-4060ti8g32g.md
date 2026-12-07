RTX 4060 Ti 8GB + 32GB 内存实测 Qwen4-35B-A3B：RustingStrata 1.5.2 vs llama.cpp b13023（64K / 工具调用 / Heretic LoRA 踩坑复盘） - AI - 大佬说
[跳到主要内容](https://www.locdd.com/t/topic/117653#main-container)
[![大佬说](https://www.locdd.com/uploads/default/original/1X/b2eb97c8ceb5ab83656626686589bb2333d0882e.png)](https://www.locdd.com/)
注册
 登录
* ZH
* ​
* [话题](https://www.locdd.com/latest "所有话题")
* 更多
类别
* [![money_bag](https://www.locdd.com/images/emoji/twitter/money_bag.png?v=16 "money_bag")
   
  交易](https://www.locdd.com/c/trade/8)
* [开发](https://www.locdd.com/c/code/5)
* [![speech_balloon](https://www.locdd.com/images/emoji/twitter/speech_balloon.png?v=16 "speech_balloon")
   
  闲聊](https://www.locdd.com/c/talk/4)
* [![desktop_computer](https://www.locdd.com/images/emoji/twitter/desktop_computer.png?v=16 "desktop_computer")
   
  主机](https://www.locdd.com/c/server/6)
* [![globe_showing_europe_africa](https://www.locdd.com/images/emoji/twitter/globe_showing_europe_africa.png?v=16 "globe_showing_europe_africa")
   
  资源](https://www.locdd.com/c/resources/7)
* [![brain](https://www.locdd.com/images/emoji/twitter/brain.png?v=16 "brain")
   
  AI](https://www.locdd.com/c/ai/9)
* [所有类别](https://www.locdd.com/categories)
标签
* [llm探索](https://www.locdd.com/tag/llm/77)
* [ai应用实践](https://www.locdd.com/tag/76-tag/76)
* [ai工具对比](https://www.locdd.com/tag/253-tag/253)
* [ai吐槽](https://www.locdd.com/tag/79-tag/79)
* [ai写代码](https://www.locdd.com/tag/243-tag/243)
* [所有标签](https://www.locdd.com/tags)
​
[RTX 4060 Ti 8GB + 32GB 内存实测 Qwen4-35B-A3B：RustingStrata 1.5.2 vs llama.cpp b13023（64K / 工具调用 / Heretic LoRA 踩坑复盘）](https://www.locdd.com/t/topic/117653)
====================================================================================================================================
[![brain](https://www.locdd.com/images/emoji/twitter/brain.png?v=16 "brain")AI](https://www.locdd.com/c/ai/9)
* [ai模型评测](https://www.locdd.com/tag/260-tag/260),
* [本地部署ai](https://www.locdd.com/tag/241-tag/241)
您已选择 **0** 个帖子。
[全选]()
[取消选择]()
[12月 7 日](https://www.locdd.com/t/topic/117653/1 "跳到第一个帖子")
1
 / 1
12月 6 日
[15 小时 前](https://www.locdd.com/t/topic/117653/1)
由 BrightestStar 于 15 小时前 发布
---------------------------
[![](https://www.locdd.com/letter_avatar_proxy/v4/letter/b/f07891/96.png)](https://www.locdd.com/u/brighteststar)
[BrightestStar](https://www.locdd.com/u/brighteststar)
[15 小时](https://www.locdd.com/t/topic/117653 "发布日期")
周末试着在我的小8G卡主机上测试了一下 **Qwen4-35B-A3B**  
成果还是很喜人的，确实能跑通，初步实现了**前沿**大模型自由。  
但我也不用像公众号那样**吹牛逼**，能跑，能用，但是别指望他很强。  
不过有一说一，你在一张低显存卡上，又要快，又要强，这就是最优解。  
下面分享一下，双引擎 A/B、EvalScope 1K–49K 长上下文压测、Qwen Code 0.29.4 测试改代码、桌面端 Agent 接入和 208MB Heretic-v2 LoRA 全过程，方便同配置直接抄作业。
硬件与固定基线
-------
* **机器**：Win11 / i5-14600KF / RTX 4060 Ti 8GB / 32GB DDR5-4800 / NVMe SSD
* **权重**：`unsloth/Qwen4-35B-A3B-GGUF` 的 **`UD-IQ4_XS`** 双分片（主分片 19.1 GiB + Engram n-gram 嵌入表 10.7 GiB，均经 `gguf-radar` 扫描 CLEAN）
* **固定采样**：`temp=1.0, top_p=0.95, top_k=20, min_p=0, seed=42`，`--reasoning-effort low`，单并发
> 顺便解答一个反直觉的现象：为什么 30GB 的模型跑在 8GB 显卡上，吐字能到 50–60 tok/s，显卡风扇甚至经常不转？  
> 一是 10.7 GiB 的 Engram 嵌入表只做查表不做矩阵乘，留在 NVMe 上按需懒读、不强行塞进 32GB 内存；二是 40 层里 30 层是线性注意力，64K 的 KV Cache 极小；三是混合卸载下显卡算完热专家就在等 CPU 算冷专家，功耗根本吃不满 160W，温度顶不到启停线。
一、双引擎同权重 A/B：RustingStrata 1.5.2 vs llama.cpp b13023
----------------------------------------------------
同权重、同采样、4K 输入 / 128 输出，3 次热态中位数（0.5s 采样显存/内存）：
引擎  
上下文  
KV / 缓存  
Prefill (tok/s)  
Decode (tok/s)  
整卡显存峰值  
系统可用内存最低  
进程 RSS 峰值
**RustingStrata 1.5.2**  
32K  
q8 / t8  
**1,489**  
**62.7**  
8,000 MiB  
**6.91 GiB**  
**14.91 GiB**
**RustingStrata 1.5.2**  
64K  
q8 / t8  
**1,486**  
**53.7**  
7,993 MiB  
**6.46 GiB**  
**15.09 GiB**
**RustingStrata 1.5.2**  
128K  
q8 / t8  
**1,459**  
**55.1**  
8,000 MiB  
**6.34 GiB**  
**15.19 GiB**
**llama.cpp b13023**  
32K  
f16 / MoE 2048M  
529  
43.8  
6,544 MiB  
3.39 GiB  
18.92 GiB
**llama.cpp b13023**  
64K  
f16 / MoE 2048M  
526  
43.8  
**7,355 MiB**  
3.50 GiB  
18.93 GiB
**几个直接结论：**
1. **8GB 混合卸载场景下，RustingStrata 1.5.2 优势极大**：Prefill 快了近 **2.8 倍**，Decode 快一截，系统内存还少占近 **4 GiB**。32K 线程实测：`t6`=51.5、`t7`=62.6、`t8`=62.7 tok/s。
2. **`--auto-unload 600` 非常好用**：实测闲置 10 分钟后，RustingStrata 整卡显存自动从 7,691 MiB 降回 **919 MiB**（`/health` 返回 `unloaded: true`），新请求进来自动唤醒，挂在后台给本地 Agent 壳子随用随调很省心。
3. **llama.cpp 千万别用 `--fit on`**：原先用 b13002 + `--fit on --fit-target 1536` 跑 24K 首字要等 35 秒、可用内存一度掉到 13 MB；升到 `b13023` 并改为 `-ngl 99 --fit off -cmoe --moe-cache-mib 2048 --moe-cache-cpu-share 0.85 --load-mode none --lazy-mode auto -ot per_layer_token_embd=CPU -fa on -ctk f16 -ctv f16` 后，显存压在 7.35 GB、长中文无闪退，适合当备用和 LoRA 专用后端。
二、长上下文实测（EvalScope perf，RustingStrata 64K）
------------------------------------------
每档 3 次、不同 offset 避开缓存复用、128 token 输出：
输入长度  
TTFT 中位数 (s)  
Decode 中位数 (tok/s)  
总耗时中位数 (s)
1K  
4.03  
51.3  
7.09
8K  
27.68  
38.1  
30.66
16K  
51.81  
41.1  
55.00
24K  
54.40  
53.9  
56.26
32K  
43.31  
54.9  
45.62
49K  
35.74  
**60.2**  
37.48
*实话实说：极端满载 64K 压测时，整卡显存峰值到 8,065 MiB、系统可用内存最低掉到 **0.65 GiB**。32GB 内存跑 64K 没问题，但开大上下文时最好关掉其他吃内存的大户；求稳日常直接用 32K。*
三、真实能力边界：代码助手 & 工具调用能干到哪一步？
---------------------------
先用旧 32K `low` 基线做了能力摸底：
* **LiveCodeBench v6（`test6` 36 题可判分）**：**19/36** —— Easy **8/8 全过**、Medium **7/11**、Hard **4/17**（10 题在 8192 输出上限截断，当时用了 `temp=0` 贪婪解码更容易触发长思考）。
* **BFCL v4（24 题小样本）**：**20/24** —— `simple_python` **6/6**、`irrelevance`（不乱调工具）**6/6**、`live_parallel_multiple` **4/6**、`multi_turn_base` **4/6**。  
  升级到 **Qwen Code 0.29.4 + RustingStrata 64K** 跑隔离小仓库任务后：
* **稳的**：只读代码定位、单文件修复 + 跑单测（40.9s–57.7s 完成读文件→改代码→2/2 单测通过，比调优前的 91.6s 直接腰斩）、4 条失败测试的迭代修复（4/4 全过）、直接结构化工具调用。
* **仍不稳的**：跨文件修改 + 空字符串删除（`new_string: ""`）边界，两端各自翻车：
**RustingStrata 64K**：功能测试最后过了，但中途解析出一条 malformed 工具调用（`“new\_string”: "13K token 思考失控，撞 600 秒超时。
* **RustingStrata 64K**：功能测试最后过了，但中途解析出一条 malformed 工具调用（`“new\_string”: "13K token 思考失控，撞 600 秒超时。
* **中文写作**：不推荐。偏理工科味且原生 BF16 实测在中文散文里都有一定概率夹杂英文词。  
  **个人定位结论**：极佳的**免费离线本地执行器**（隐私文档抽取/总结、单文件修 Bug、小脚本、标准工具调用）；复杂跨文件重构和正常写作还是老老实实交给云端主力。
四、实测避坑清单（含 208MB Heretic-v2 LoRA）
---------------------------------
1. **Qwen4 已经取消了 `medium` 思考档**：只有 `off / low / high / xhigh`，日常 `low` 性价比最高。旧版客户端（如 Qwen Code 0.26.2）要升到 `0.28.0+`（当前 `0.29.4`）。
2. **Qwen Code 本地配置千万别写 `samplingParams`**：在 OpenAI provider 里填 `samplingParams` 会静默覆盖/关掉思考开关；采样参数建议统一锁在服务端命令行，客户端把 `max_tokens` 放大到 `>= 16384`、把流超时调高。
3. **llama.cpp CUDA 下别开 KV 量化（q4/q8）**：目前 CUDA 稀疏注意力核只走 f16，量化 KV 会退化成稠密扫描反而掉速；8GB 混合卸载也**别开 MTP（`--mtp 2`）**，验证步拉起近 3 倍冷专家读取，越开越慢。
4. **接入多工具桌面壳子（如 DSH）注意首轮 Prefill**：如果壳子默认塞进 3–4 万 token 的系统提示和几十个 MCP 工具定义，第一轮冷缓存需要等几十秒（llama.cpp 挂 LoRA 甚至要 ~3 分钟），但前缀缓存建好后同一对话后续轮次会很快。另外单并发下别让多个壳子交替互抢，会互相洗掉前缀缓存。
5. **208MB `Heretic-v2` GGUF LoRA 实测**：
* 测了 `OS-Software/Qwen4-35B-A3B-Uncensored-Heretic-v2-GGUF` 的 208MB GGUF LoRA（`gguf-radar` CLEAN，直接挂在现有 `UD-IQ4_XS` 上不用重下 30GB）。
* **别在 RustingStrata 上挂 LoRA**：加载 35 张量 (+756MB F32) 后暴跌到 **7.5 tok/s**（已提 #248）；换 **llama.cpp（`--moe-cache-mib 1792`）** 还能保持 **23–25 tok/s**，且 Qwen Code 单文件和结构化工具调用零掉点。
* **去拒答效果**：中英文 `low/high` 均未检出明确拒答措辞，**但**中文边界题非常容易长思考截断（放宽到 2048 token 复测，中文完整收尾率仍仅 1/3）。想找中文彻底稳定的低拒答底座，后面还得专门测 `yanauto` 整包。
五、可直接抄作业的启动命令
-------------
**主力入口（RustingStrata 1.5.2，64K，闲置 10 分钟自动卸显存）：**
```
rustingstrata.exe serve --model Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf 
  --alias qwen4-local --addr 127.0.0.1:18808 
  --gpu --backend cuda --ctx 65536 --kv q8 --mtp 0 --parallel 1 --threads 8 
  --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0 --force-sampling 
  --reasoning-effort low --max-tokens 16384 --no-webui --cache-ram 0 --auto-unload 600
```
*(Windows 下 RustingStrata 需要 CUDA 13 的 `nvrtc64_130_0.dll`，本机如果装了新版 Ollama 可直接借用其 `cuda_v13` 目录，通过环境变量 `STRATA_NVRTC` 指向。)*
**备用 / LoRA 入口（llama.cpp b13023，64K，f16 KV）：**
```
llama.exe serve -m Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf 
  --alias qwen4-local --host 127.0.0.1 --port 18808 
  -c 65536 -np 1 -ngl 99 --fit off -cmoe --moe-cache-mib 2048 --moe-cache-cpu-share 0.85 
  --load-mode none --lazy-mode auto -ot per_layer_token_embd=CPU 
  -fa on -ctk f16 -ctv f16 --jinja --reasoning-effort low 
  --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0 -n 16384 --sleep-idle-seconds 600
```
相关上游记录：
* RustingStrata XML 空字符串参数解析 Bug：#247（已有修复 PR #249）
* RustingStrata 8GB 混载 GGUF LoRA 掉速：#248
* 英文完整数据贴（Unsloth 讨论区）：Discussion #57  
  同是 8GB 显卡的大佬如果测出更猛的参数或 `yanauto` 实测数据，欢迎评论区交流！
我也是
​
 
​
2
浏览量
### 此话题将在最后一个回复的2 个月后关闭。
回复
  
### 新话题和未读话题
话题列表，带有按钮的列标题可以排序。
| 话题 | 回复 | 浏览量 | 活动 |
| --- | --- | --- | --- |
| [Agent 格式输出规范问题](https://www.locdd.com/t/topic/99401)  [brainAI](https://www.locdd.com/c/ai/9) | [7](https://www.locdd.com/t/topic/99401/1) | 22 | [10月 12 日](https://www.locdd.com/t/topic/99401/8) |
| [Claude 当起“数字考古学家”：不到 30 分钟揭开困扰密码学界 26 年的 NSA 参数来源之谜](https://www.locdd.com/t/topic/101207)  [brainAI](https://www.locdd.com/c/ai/9) | [0](https://www.locdd.com/t/topic/101207/1) | 4 | [10月 17 日](https://www.locdd.com/t/topic/101207/1) |
| [“这就是我要做的”：埃隆·马斯克表示，在Anthropic宣布5%基金后，他将向公众提供股份](https://www.locdd.com/t/topic/101802)  [brainAI](https://www.locdd.com/c/ai/9) | [3](https://www.locdd.com/t/topic/101802/1) | 2 | [10月 19 日](https://www.locdd.com/t/topic/101802/4) |
| [手机语音输入电脑小工具](https://www.locdd.com/t/topic/103508)  [brainAI](https://www.locdd.com/c/ai/9) | [0](https://www.locdd.com/t/topic/103508/1) | 4 | [10月 24 日](https://www.locdd.com/t/topic/103508/1) |
| [AI把我的服务器引导盘挂挂了](https://www.locdd.com/t/topic/103706)  [brainAI](https://www.locdd.com/c/ai/9) | [11](https://www.locdd.com/t/topic/103706/1) | 7 | [10月 25 日](https://www.locdd.com/t/topic/103706/12) |
### 想阅读更多？请浏览[brainAI](https://www.locdd.com/c/ai/9)中的其他话题或[查看最新话题](https://www.locdd.com/latest)。
