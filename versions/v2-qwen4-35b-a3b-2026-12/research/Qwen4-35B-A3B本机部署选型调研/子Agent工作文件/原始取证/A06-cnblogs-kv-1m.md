Title: Qwen4-35B-A3B 开源：3B 激活，1M 上下文 KV 只占 8GiB

URL Source: https://www.cnblogs.com/badhope/p/23874417/qwen4-35b-a3b-3b-active-1m-kv-8gib

Published Time: 2026-12-04T16:54:00.0000000+08:00

Markdown Content:
本文目录 _约 7 分钟_
1.   [35B、3B、56B 是三个数](https://www.cnblogs.com/badhope/p/23874417/qwen4-35b-a3b-3b-active-1m-kv-8gib#35b3b56b-%E6%98%AF%E4%B8%89%E4%B8%AA%E6%95%B0)
2.   [1M 上下文的 KV 账](https://www.cnblogs.com/badhope/p/23874417/qwen4-35b-a3b-3b-active-1m-kv-8gib#1m-%E4%B8%8A%E4%B8%8B%E6%96%87%E7%9A%84-kv-%E8%B4%A6)
3.   [权重也不是 35B 那么小](https://www.cnblogs.com/badhope/p/23874417/qwen4-35b-a3b-3b-active-1m-kv-8gib#%E6%9D%83%E9%87%8D%E4%B9%9F%E4%B8%8D%E6%98%AF-35b-%E9%82%A3%E4%B9%88%E5%B0%8F)
4.   [跑分：对 Flash-Next 是 6 胜 6 负](https://www.cnblogs.com/badhope/p/23874417/qwen4-35b-a3b-3b-active-1m-kv-8gib#%E8%B7%91%E5%88%86%E5%AF%B9-flash-next-%E6%98%AF-6-%E8%83%9C-6-%E8%B4%9F)
5.   [我的判断](https://www.cnblogs.com/badhope/p/23874417/qwen4-35b-a3b-3b-active-1m-kv-8gib#%E6%88%91%E7%9A%84%E5%88%A4%E6%96%AD)

56B 的权重，推理时只动 3B。  
 1M 上下文，vLLM 说一张 B300 就能放下。  
 两个数字放在一起，先别急着信。

12 月 4 日，Qwen4-35B-A3B 的权重挂上 Hugging Face。  
 Apache-2.0。文本、图像、视频输入，输出文本。原生 1,048,576 token 上下文。  
 模型卡写 35B 主参、3B 激活，外加 20B n-gram embedding 和 2B MTP。

同一天还有 Salesforce 的 31B 语音 Agent，和腾讯的 HyProver 数学证明系统。  
 一个只支持英语、单轮；另一个偏垂直数学。我都放掉了。  
 选 Qwen4 的理由很实际：config、量化文件和推理框架文档都能下，账能算。

我没下 56B 权重，也没在 B300 上跑。  
 下面的数字来自模型卡、config.json、vLLM 12 月 4 日的实测博客和 GGUF 卡。  
 算的是部署账，不是跑分复现。

## 35B、3B、56B 是三个数

35B 是主模型。  
 3B 是每个 token 激活的参数量：256 个专家里选 8 个，再加 1 个共享专家。  
 20B 是第二层的 n-gram embedding 表，10,000,000 个 bigram/trigram 条目。  
 2B 是 MTP 草稿模块，训练时做多步预测。

加起来大约 56B。  
 Hugging Face 的发布博文写“约 3.8B 激活、约 56B 总参”；模型卡写“3B 激活”。  
 两个口径差 0.8B。我按模型卡的 3B 说。显存账不受影响，算力账会差一截。

层数是 40，只有 10 层是全注意力。  
 结构是 10 个重复块：3 层 Gated DeltaNet 线性注意力，接 1 层 Qwen Sparse Attention（QSA）。  
 每个注意力层后面都跟 MoE。

这个结构决定了两个东西。  
 计算只看激活的 3B。存储得把 56B 全留下。  
 MoE 的专家不能临时从磁盘变出来；n-gram 表也不是每个 token 都查，但得在。

## 1M 上下文的 KV 账

Qwen4 只有 10 层 QSA 留 KV cache。  
 30 层 Gated DeltaNet 是固定大小的状态，不随 token 数线性涨。

按 config.json 算：10 层 QSA、2 个 KV head、head_dim 256、1,048,576 token。

`L_FULL = 10       # 10 层 QSA 留 KVH_KV = 2D = 256T = 1_048_576 for name, bytes_per in [("BF16", 2), ("FP8", 1), ("NVFP4", 0.5)]:    gib = 2 * L_FULL * H_KV * D * T * bytes_per / 1024**3    print(name, round(gib, 1), "GiB")`
输出是 BF16 20.0 GiB、FP8 10.0 GiB、NVFP4 5.0 GiB。

vLLM 的实测写 1M 上下文 8 GiB NVFP4 cache。  
 纯 KV 5 GiB，剩下 3 GiB 给 indexer、linear state 和对齐。  
 这个数不是拍脑袋来的。

它也给了反例：如果 40 层全用 BF16 全注意力，同样 1M 上下文要 80 GiB。  
 Qwen4 把 80 压到 8，靠的是“只留 10 层 KV”加“NVFP4”。  
 两个条件缺一个都不成立。

![Image 1: 1M 上下文的 KV：全 40 层 BF16 要 80GiB，Qwen4 只留 10 层](https://img2024.cnblogs.com/blog/3237984/202612/3237984-20261204165300818-283361544.png)

B300 上，FP8 权重单请求 514 tok/s。  
 测试是 SPEED-Bench prompts，采样参数按官方推荐。这个数字是单请求，不是吞吐上限。

vLLM 自己也提醒：3B 激活太小，CPU 工作、kernel launch 和采样在 decode 步里占的比例会变大。  
 小模型的“理论算力”很容易被这些开销吃掉。

## 权重也不是 35B 那么小

这里最容易看错。

FP8 checkpoint 是 39.7GB 模型加 20.5GB n-gram 表；BF16 是 72.7GB 加 41GB。  
 vLLM 把 n-gram 表放在 pinned host memory，不占 GPU 显存。  
 所以“单卡 1M”说的是 GPU 侧放得下，不是整台机器只有 40GB 内存。

| 格式 | 模型权重 | 20B n-gram 表 | 备注 |
| --- | --- | --- | --- |
| BF16 | 72.7GB | 41.0GB | 全放显存，1M 上下文还要另算 KV |
| FP8 | 39.7GB | 20.5GB | vLLM 把表放主机内存 |
| Q4_K_M | 36.0GB 文件 | 懒加载 | 驻留 21.9GB，官方说 32GB Mac 能跑 |
| Q6_K | 51.0GB 文件 | 懒加载 | 驻留 29.2GB，建议 48GB Mac |

Q4_K_M 的 36GB 文件和 21.9GB 驻留不是一回事。  
 llama.cpp 默认懒加载，n-gram 表留在磁盘，按需读。  
 省内存，但长上下文下会变成随机读，SSD 速度可能比 GPU 更早成为瓶颈。

“量化版单卡能跑”这句话，要加一个条件：跑多长上下文。  
 32GB Mac 装得下 Q4_K_M 的权重，不等于装得下 1M token 的 KV。

![Image 2: 56B 的账：FP8 模型 39.7GB，20.5GB ngram 表还得另放](https://img2024.cnblogs.com/blog/3237984/202612/3237984-20261204165258972-1724641388.png)

## 跑分：对 Flash-Next 是 6 胜 6 负

模型卡给了 12 项。挑 6 项能看清方向的：

| benchmark | Qwen4-35B-A3B | Qwen3.8-Flash-Next | Qwen3.8-27B | Inkling2 Mini |
| --- | --- | --- | --- | --- |
| DeepSWE v1.1 | 61.8 | 58.7 | 42.2 | 48.2 |
| NL2Repo | 51.7 | 48.1 | 42.3 | 41.8 |
| HealthBench Professional | 47.4 | 34.8 | 29.8 | 45.7 |
| VideoIndex | 52.9 | 51.4 | 51.9 | 44.0 |
| Terminal Bench 4.1 | 21.2 | 24.2 | 5.6 | 5.6 |
| GPQA | 86.9 | 91.7 | 89.2 | 86.9 |

对 Qwen3.8-Flash-Next，12 项里 6 项赢、6 项输。

赢的 6 项：DeepSWE +3.1、NL2Repo +3.6、HealthBench +12.6、AutomationBench +2.0、Chartography +3.2、VideoIndex +1.5。

输的 6 项：FrontierCode-AA 16.1 对 27.1、Terminal Bench 21.2 对 24.2、GPQA 86.9 对 91.7、Work360 42.9 对 43.7、APEX-Agents 59.0 对 61.0、AA-Briefcase 1486 对 1567 Elo。

对 Qwen3.8-27B，是 9 胜、1 平、2 负。  
 官方微博说“10 项得分超过 27B”，图里严格超过的是 9 项，Chartography 是 27.8 对 27.8 持平。  
 这个差 1 项的口径，不影响结论，但写“10 项超过”容易让人以为全赢。

“部分能力可媲美千亿参数”也是选择性说法。  
 HealthBench 高 12.6 个点，DeepSWE 高 3.1 个点，确实能打。  
 但 FrontierCode 低 11 个点，Terminal Bench 低 3 个点，GPQA 低 4.8 个点。  
 写代码不是全面赢，前端和终端任务还是 Flash-Next 更强。

![Image 3: Qwen4-35B-A3B 对 Qwen3.8-Flash-Next：6 胜 6 负](https://img2024.cnblogs.com/blog/3237984/202612/3237984-20261204165257070-1825760078.png)

## 我的判断

Qwen4-35B-A3B 的卖点，是把 1M 上下文的 KV 压到单卡能放。  
 不是“35B 打赢千亿”。

这个卖点成立，但条件写清楚：10 层 QSA、NVFP4、n-gram 表放主机内存。  
 三个条件少一个，账就变。

对本地部署，Q4_K_M 的 21.9GB 驻留是入口，不是终点。  
 32GB Mac 能加载权重，跑到 32K 上下文还剩多少内存、tok/s 掉到多少，官方没给。我也没测。

下一篇要补的是这个：在 32GB 机器上量 Q4_K_M 的 32K、128K 上下文内存曲线，看 PLE 懒加载的随机读到底有多贵。  
 这个数出来之前，“单卡 1M”只能当服务器侧的结论，不能当桌面的结论。

上次写单卡 27B Agent 时也算过一笔显存账，感兴趣的可以连着看：[单卡 80GB 跑 27B Agent](https://www.cnblogs.com/badhope/p/23818965/opencsg-agentic-27b-v2-single-gpu)。
