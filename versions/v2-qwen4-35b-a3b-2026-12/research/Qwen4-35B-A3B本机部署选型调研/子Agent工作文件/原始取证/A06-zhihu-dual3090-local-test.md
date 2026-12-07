Title: （五）Qwen4-35B-A3B 本地部署实测

URL Source: https://zhuanlan.zhihu.com/p/2112517654623868731

Markdown Content:
## 双 RTX 3090 跑 1M 上下文：Qwen4-35B-A3B [本地部署](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E6%9C%AC%E5%9C%B0%E9%83%A8%E7%BD%B2&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLmnKzlnLDpg6jnvbIiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.SlTGPusL-crr47S_siyMQfsfFcaVjF0jtstFWJ8wVpE&zhida_source=entity)实测与踩坑指南

> 实测环境：[Ubuntu](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=Ubuntu&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJVYnVudHUiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.lsvoRH1XgEEdusQYezpIgSNms9CMS_vPrDt3iAP_XwM&zhida_source=entity)20.04 + 2 × RTX 3090 24G（[CUDA 13](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=CUDA+13&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJDVURBIDEzIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4OTA1MTYxLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.Z0kxfKDIgQu2oVDgqJ8syCLLtxLRVJaLyIum_FJ8abM&zhida_source=entity)） 实测日期：2026-12-04 关键词：llama.[cpp](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=cpp&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJjcHAiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.VzQf1O_8_YRfck6irZkaHfiDKY39TgsvPzkxF_Uq_t4&zhida_source=entity)、GGUF、[MoE](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=MoE&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJNb0UiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.rGwVsoGcluHrTg0WAExGIlvLTmxqZ66U-hXrp-xeJEI&zhida_source=entity)、长上下文、[MTP 投机解码](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=MTP+%E6%8A%95%E6%9C%BA%E8%A7%A3%E7%A0%81&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJNVFAg5oqV5py66Kej56CBIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4OTA1MTYxLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.GG7KXzkyeGnEs-VdDJs-J_Yxf_MuZTdCuYTWj66exng&zhida_source=entity)

### 一、为什么值得折腾这台机器

qwen4刚发布指标不错，赶紧实测下，以前qwen3.8-27B太慢了，没法干活、这次的实测结果超出了预期，速度很快能干活：

*   **总参数约 56B 的 MoE 模型，解码稳定 120 tok/s 左右**；
*   **上下文从 10k 拉到 500k，解码速度只掉 6.6%**（传统 [Transformer](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=Transformer&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJUcmFuc2Zvcm1lciIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.n7SD9lR0DranfnjUozkBEwu4pcAGifJfyH17qSzjneI&zhida_source=entity) 通常直接[腰斩](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E8%85%B0%E6%96%A9&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLohbDmlqkiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.LXbCy3MTD9KAdtq7XJLkZ0MDwKiAEgdiTEyP6_HielU&zhida_source=entity)）；
*   **1M（1048576 tokens）上下文实测跑通**，预填充约 2000 tok/s；
*   全量 [GPU](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=GPU&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJHUFUiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.VbHNPXUB6-kS2TSzw7cRne8N1Po5LRT-5JOvisAi7Ws&zhida_source=entity) 推理，不爆显存，开机自启，[OpenAI 兼容 API](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=OpenAI+%E5%85%BC%E5%AE%B9+API&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJPcGVuQUkg5YW85a65IEFQSSIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.OSQVnWK1wX8vktFNvjM86nFlJasRZqgY4lE_AFyhqPE&zhida_source=entity) 直接接入编程 Agent 和 RAG。

这篇文章把完整的部署过程、编译踩坑、性能数据和调参结论都记录下来，供同样想在消费级双卡环境跑大模型的朋友参考。

### 二、先看[硬件环境](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E7%A1%AC%E4%BB%B6%E7%8E%AF%E5%A2%83&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLnoazku7bnjq_looMiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9._YBSI_yu_rNo5GXYhM0LCupMS2hZVd8hZx0Ha9pChTw&zhida_source=entity)

| 项 | 配置 |
| --- | --- |
| 操作系统 | Ubuntu 20.04 |
| GPU | 2 × RTX 3090 24G（驱动 580.126.09，CUDA 13.0） |
| 显存合计 | 约 48G |
| 内存 | 125 [GiB](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=GiB&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJHaUIiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.pUUXkr9RoWkG9rekcmSmHsz97ujuB1NyK4kkmmJM3iA&zhida_source=entity)（可用 115 GiB）+ 19G swap |
| 磁盘 | 根分区 1.8T，可用 1.1T |
| [CPU](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=CPU&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJDUFUiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.hi-SnSUunbveBmTfTKKOzkSi79y-OZIljTVKeR96ZLM&zhida_source=entity) | Intel Xeon [Platinum](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=Platinum&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJQbGF0aW51bSIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.ERFtlW8idP_w8m5LjPO7NDDhwvNrTOc1c0iBDcLQ6G0&zhida_source=entity) 8268 @ 2.90GHz，24 [线程](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E7%BA%BF%E7%A8%8B&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLnur_nqIsiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.UUsTUVhukRhluRoxWGZJCvPKYyps5rj33jSyeJGXkGQ&zhida_source=entity) |

推理框架选的是 **llama.cpp**（Qwen4 的支持合并在 master 分支，PR #33626），模型格式为 GGUF。

### 三、Qwen4-35B-A3B 是个什么模型

先看架构要点，理解它为什么能在双 3090 上跑出长上下文：

| 项目 | 值 |
| --- | --- |
| 架构 | Qwen4MoeForConditionalGeneration |
| 参数规模 | 35B 主体 + 20B n-gram [embedding](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=embedding&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJlbWJlZGRpbmciLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.cTrKXrONj73xJRqUj5ynIY_Ox21Iv39n7matN1LpDuc&zhida_source=entity) + 2B MTP ≈ 56.4B 总参，每 token 仅激活约 3B |
| 专家 | 256 个 routed 专家，每 token 激活 8 routed + 1 shared |
| 层结构 | 40 层 = 10 × (3 × [Gated DeltaNet](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=Gated+DeltaNet&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJHYXRlZCBEZWx0YU5ldCIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.d85ee-gJibC2waV5m1paTmbR0EixHlUVt9tUzGs7-aY&zhida_source=entity) + 1 × Qwen Sparse Attention) |
| 原生上下文 | 1,048,576 tokens（1M） |
| [多模态](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E5%A4%9A%E6%A8%A1%E6%80%81&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLlpJrmqKHmgIEiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.yaDtIIznX-B2Vko4IRfqyCpYD2dF98p5qTDN6PGanq4&zhida_source=entity) | 原生支持文本 / 图像 / 视频 |
| 许可证 | Apache-2.0，可商用 |

**长上下文为什么可行**：[线性注意力](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E7%BA%BF%E6%80%A7%E6%B3%A8%E6%84%8F%E5%8A%9B&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLnur_mgKfms6jmhI_lipsiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.T6Bps5HAQJUlH8zhszPDZIhKfzx-tHB4Sg93x8D14Zw&zhida_source=entity)（Gated DeltaNet）把历史压缩成固定状态，[稀疏注意力](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E7%A8%80%E7%96%8F%E6%B3%A8%E6%84%8F%E5%8A%9B&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLnqIDnlo_ms6jmhI_lipsiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.OVJ_G_DixdutRhZ8ihWXvzCdKVw_TiaxMsup1EgZ1Yw&zhida_source=entity)每 4 层才挑 2048 个 token 精读，所以 [KV cache](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=KV+cache&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJLViBjYWNoZSIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.tCgzVH5TXBUOdUP8zxzfp_qEGfO9JnYNPLPhsb0GgFI&zhida_source=entity) 远小于传统稠密模型。这是后面「500k 上下文解码只掉 6.6%」的根本原因。

### [权重](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E6%9D%83%E9%87%8D&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLmnYPph40iLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.6XOFP98BaeTveaNK8uaQRBtGdzYI_bTK4V6bkSIlCq8&zhida_source=entity)来源与档位选择

一个重要的前置信息：**官方 `Qwen/Qwen4-35B-A3B` 只发布了 BF16 safe[tensor](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=tensor&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJ0ZW5zb3IiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.Uahi0yEfiEvoow53hTLpvM9XTKNpyO-ngckJkyXK2I4&zhida_source=entity)s（113.7GB），没有 GGUF**。本地部署需要转用社区量化版，我用的是 [ModelScope](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=ModelScope&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJNb2RlbFNjb3BlIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4OTA1MTYxLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.vVL1dSOmA-0JrJyRHMFVZP0Xz4kBcnaEEQP_gjNQ-xU&zhida_source=entity) 上的 `unsloth/Qwen4-35B-A3B-GGUF`（含动态量化 + 内置 MTP）。

| 档位 | 主体权重 | 说明 |
| --- | --- | --- |
| UD-Q6_K | 27.2G | 高质量档 |
| UD-Q4_K_XL | 24.7G | 速度/质量均衡档 |
| mmproj-F16 | 0.9G | 视觉投影（可选，多模态用） |

每个档位是 2 个[分片](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E5%88%86%E7%89%87&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLliIbniYciLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.ol_GRMGhk5tsn1yz3Q4iRpYdtmaISm005CK81l-ao-g&zhida_source=entity)：主体 + Engram（n-gram 查表，约 11.5~21.8G，[mmap](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=mmap&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJtbWFwIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4OTA1MTYxLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.RxVjskt4msBLPcm7jUtRuUJxTnCS835K1w7Go6hZpSw&zhida_source=entity) 留在 SSD/内存按需读取，不需要全进显存）。

### 四、安装部署实录

### 4.1 目录规划

```
<data>/vllm/
├── Qwen4-35B-A3B-GGUF/
│   ├── UD-Q6_K/          # Q6 权重（2 分片）
│   ├── UD-Q4_K_XL/       # Q4 权重（2 分片）
│   └── mmproj-F16.gguf   # 视觉投影
├── logs/                 # 下载/编译/服务/bench 日志
└── tools/                # 启动与测试脚本
<data>/llama.cpp/         # 源码 + build-qwen4/（新编译）
```

### 4.2 权重下载

用 ModelScope 的 Python SDK 下载，国内速度快（实测约 30MB/s，Q6 档 50G 约 30 分钟）：

```
from modelscope import snapshot_download
snapshot_download('unsloth/Qwen4-35B-A3B-GGUF',
    local_dir='<你的模型目录>/Qwen4-35B-A3B-GGUF',
    allow_patterns=['UD-Q6_K/*.gguf', 'UD-Q4_K_XL/*.gguf', 'mmproj-F16.gguf'])
```

### 4.3 更新并编译 llama.cpp（第一个大坑）

旧版 llama.cpp（2026-08 的 commit fa88ae936）还不支持 Qwen4，必须更新到 master。Qwen4 支持（PR #33626）于 2026-12-03 合并。

```
cd llama.cpp
# 通过 gh-proxy 镜像拉取 master
git fetch --depth 1 https://gh-proxy.com/https://github.com/ggml-org/llama.cpp.git master
git checkout -f FETCH_HEAD   # commit 59b716523，版本 1.1.0-dev

# 编译 llama-server 和 llama-bench
cmake -S . -B build-qwen4 \
  -DCMAKE_BUILD_TYPE=Release -DGGML_CUDA=ON \
  -DCMAKE_CUDA_COMPILER=/usr/local/cuda-13.0/bin/nvcc \
  -DCMAKE_CUDA_ARCHITECTURES=86 \
  -DGGML_CUDA_FA=ON -DGGML_CUDA_GRAPHS=ON -DGGML_CUDA_NCCL=ON -DGGML_CCACHE=OFF
PATH=/usr/local/cuda-13.0/bin:$PATH cmake --build build-qwen4 -j 16 \
  --target llama-server llama-bench
```

编译环节的三个坑，提前避开：

1.   **`/usr/local/cuda`[软链](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E8%BD%AF%E9%93%BE&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLova_pk74iLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.gl_mrGMX_9CdNFgeyiVt_BKjTOhLvHEVg6nj49bh-4M&zhida_source=entity)指向旧版**：这台机器上软链指向 11.6，必须显式指定 `/usr/local/cuda-13.0/bin/nvcc`，否则编译直接失败或产物不对；
2.   **系统 [cmake](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=3&q=cmake&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJjbWFrZSIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjozLCJ6ZF90b2tlbiI6bnVsbH0.4Faz0CXmFY-lAqt1NzwcEofOqWjEoDK1b5vCbeA19Ns&zhida_source=entity) 版本太低**：Ubuntu 20.04 自带 cmake 3.16，而 llama.cpp 要求 ≥ 3.18。我用的是 conda 环境里的 cmake 4.4.2，`-DCMAKE_CUDA_COMPILER` 指过去即可；
3.   **[gcc](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=gcc&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJnY2MiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.XPbm9z6ZLoJASzBCC99cLISuFcGBQn8wtfZ6EU-Tg9s&zhida_source=entity) 9.4 编 CUDA 13 没问题**：不用纠结编译器版本。

另外 `-DCMAKE_CUDA_ARCHITECTURES=86` 对应 3090（[Ampere](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=Ampere&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJBbXBlcmUiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.zbuIi9G7p6n5uFCrfclUpqK_oyoByE604sC7ZlhW86U&zhida_source=entity)）；其他[显卡](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E6%98%BE%E5%8D%A1&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLmmL7ljaEiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.AyRafw3pPlkWbqBCdtVTAtaQEzmY9cHWf8FIe9GpLno&zhida_source=entity)按自己的 [compute capability](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=compute+capability&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJjb21wdXRlIGNhcGFiaWxpdHkiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.fyKyl-FhwIvXJcLzuDkTuxR5O-2UHYM08L2fcq1Tk5E&zhida_source=entity) 改。

### 五、启动服务

### 5.1 推荐配置（默认服务）

最终定版的默认服务配置：**Q4_K_XL + 512K 上下文 + 思考模式 + 视觉（mmproj）+ MTP draft-2 + q8_0 KV**，监听 8081 端口。

等效的手动启动命令（路径按自己的环境替换）：

```
export LD_LIBRARY_PATH=<llama.cpp目录>/build-qwen4/bin:$LD_LIBRARY_PATH
export PATH=/usr/local/cuda-13.0/bin:$PATH
nohup setsid ./build-qwen4/bin/llama-server \
  -m <模型目录>/Qwen4-35B-A3B-GGUF/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf \
  --mmproj <模型目录>/Qwen4-35B-A3B-GGUF/mmproj-F16.gguf \
  -ngl 999 -fa on --jinja \
  -c 524288 -ctk q8_0 -ctv q8_0 \
  --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
  --spec-type draft-mtp --spec-draft-n-max 2 \
  --host 0.0.0.0 --port 8081 \
  > logs/qwen4-Q4_K_XL-8081.log 2>&1 &
```

实测：health=200，视觉模型加载成功，思考模式正常，显存占用 18.5G/21.8G（单卡口径），解码约 120 tok/s。

### 5.2 参数逐个说明

| 参数 | 作用 |
| --- | --- |
| -ngl 999 | 全部层放 GPU，双卡自动 layer split，无需手动 -ts |
| -fa on | 启用 Flash Attention |
| --mmproj mmproj-F16.gguf | 视觉投影（多模态；不加则纯文本） |
| -c 524288 | 上下文长度 512K（1M 见下文，必须关 MTP） |
| -ctk q8_0 -ctv q8_0 | KV cache 量化，长上下文不 OOM 的关键（可换 q4_0 更省） |
| --load-mode mmap --lazy-mode on | 按需加载，Engram 表留在 SSD |
| -ot per_layer_token_embd=CPU | token embedding 放 CPU，省显存 |
| --spec-type draft-mtp --spec-draft-n-max 2 | MTP 投机解码，实测提速约 9% |
| 思考模式 | 不传 --[reasoning](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=reasoning&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJyZWFzb25pbmciLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.uxEBLgbjgVfelrGrPFPq-nvEi2e5H23AP987Zbz--Xc&zhida_source=entity) off 即默认开启（reasoning_effort=high） |

### 5.3 思考模式切换

```
# 思考模式（复杂编程 / Agent 场景）
--reasoning on --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.0 --presence-penalty 0.0
# 非思考模式（快速问答）
--reasoning off --temp 0.7 --top-p 0.80 --top-k 20 --min-p 0.0 --presence-penalty 1.5
```

注意一个坑：**不要在请求体里传 `chat_template_kwargs.reasoning_effort`，会直接 [HTTP](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=HTTP&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJIVFRQIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4OTA1MTYxLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.4kaosHyyCrWJ_rvI_9eJYdzy_wSwbdcWhrILj5laTbM&zhida_source=entity) 500**。要么用启动参数，要么用请求顶层的 `reasoning_effort` 字段。

### 5.4 开机自启

用 [crontab](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=crontab&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJjcm9udGFiIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4OTA1MTYxLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.vZAMoZpajOOSz_CSOQ7KjzCScd__MzeQ4QkBz9XiDLk&zhida_source=entity) 一行搞定（sleep 30 等网络/GPU 就绪）：

`@reboot sleep 30 && <你的脚本路径>/qwen4-default.sh start >> <日志路径>/qwen4-autostart.log 2>&1`

### 六、性能实测数据

### 6.1 短上下文基准（llama-bench，pp + tg，r=3，[f16](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=f16&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJmMTYiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.jMfm-qqo_TFPplhnjcmMZN7sDXOc00wyyHwUvtFztO8&zhida_source=entity) KV）

| 测试项 | Q6_K | Q4_K_XL |
| --- | --- | --- |
| pp512 预填充 | 3717 tok/s | 3881 tok/s |
| pp4096 预填充 | 4697 tok/s | 4904 tok/s |
| pp16384 预填充 | 4629 tok/s | 4779 tok/s |
| tg128 解码 | 120.9 tok/s | 125.1 tok/s |

### 6.2 API [端到端](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E7%AB%AF%E5%88%B0%E7%AB%AF&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLnq6_liLDnq68iLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.cxRIGr1KNWXVLOU_u2Qt1yzeuTSiRTH4VePKkkp3WBc&zhida_source=entity)（Q6，含 MTP）

| 场景 | 总耗时 | 端到端吞吐 |
| --- | --- | --- |
| 短问答（冷） | 0.66s | 50.2 tok/s |
| 短问答（热） | 0.53s | 63.6 tok/s |
| 中输入约 2K 字 | 1.97s | 44.2 tok/s |
| 长输入约 16K 字 | 2.21s | 27.6 tok/s |
| 流式首 token 延迟 | 0.219s | - |

### 6.3 长上下文预填充梯度（Q6）

| 输入长度 | 预填充速度 | 耗时 | 显存占用 |
| --- | --- | --- | --- |
| 10k | 4668 tok/s | 约 2s | - |
| 50k | 4326 tok/s | 11.8s | - |
| 100k | 4099 tok/s | 25s | - |
| 200k | 3564 tok/s | 57s | 21.6G/21.7G |
| 500k | 2654 tok/s | 198s | 未 OOM |

### 6.4 长上下文解码速度（Q6，各深度后生成 128 token）——本次最惊喜的数据

| 上下文深度 | 预填充 tok/s | 解码 tok/s | 解码降幅 |
| --- | --- | --- | --- |
| 10k | 4673 | 120.4 | 基准 |
| 50k | 4291 | 120.0 | -0.3% |
| 100k | 4079 | 118.9 | -1.2% |
| 200k | 3541 | 113.5 | -5.7% |
| 500k | 2747 | 112.4 | -6.6% |

**结论**：解码速度从 10k 到 500k 仅下降 6.6%。传统 Transformer 在这个区间通常要腰斩，这正是 Qwen4 混合架构（线性注意力 + 稀疏注意力）的价值——**500k 长上下文下仍保持 112 tok/s 的生成速度**，对长程 Agent、大[代码库](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E4%BB%A3%E7%A0%81%E5%BA%93&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLku6PnoIHlupMiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.-vpz-VIw6EMBCmq0cC4wuBRxojenDt_5HiFp85tGbTA&zhida_source=entity)编程场景非常关键。

### 6.5 Q4_K_XL 与 Q6_K 长上下文对比

| 深度 | Q6 预填充 | Q4 预填充 | Q6 解码 | Q4 解码 |
| --- | --- | --- | --- | --- |
| 100k | 4079 tok/s | 4246 tok/s | 118.9 tok/s | 123.7 tok/s |
| 500k | 2747 tok/s | 2862 tok/s | 112.4 tok/s | 117.5 tok/s |

Q4 在全长度段快约 4%，且 500k 时[显存](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=7&q=%E6%98%BE%E5%AD%98&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLmmL7lrZgiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6NywiemRfdG9rZW4iOm51bGx9.Y-zExIxNnLSTLR9wsNfB9qv514vFfbOdxLkVMADH4-A&zhida_source=entity)余量更大。

### 6.6 1M 上下文实测（Q4_K_XL）

| 项目 | 结果 |
| --- | --- |
| 服务启动 | 成功，n_ctx=1048576，health=200 |
| 配置 | Q4_K_XL + 视觉 mmproj + q4_0 KV + 无 MTP |
| 显存 | 21.0G / 20.6G（单卡口径，接近上限） |
| 1M 预填充（llama-bench） | 1999 tok/s，耗时约 525 秒 |
| 1M 配置解码吞吐 | 思考 109.0 / 非思考 110.2 tok/s |

**[关键约束](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E5%85%B3%E9%94%AE%E7%BA%A6%E6%9D%9F&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLlhbPplK7nuqbmnZ8iLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.9LnFwQtFX5vutTmPsHacZ-oQZ8AgFLFBMzI7qJ5UGtg&zhida_source=entity)**：1M 上下文**必须关闭 MTP**。`--spec-type draft-mtp` 会产生额外 draft context，导致 `failed to allocate compute buffers` 直接 OOM。这是全量 GPU 双卡下的硬限制。

### 6.7 吞吐加速配置对比（Q4_K_XL，512 output，非思考模式）

| 配置 | 解码吞吐 | 说明 |
| --- | --- | --- |
| 无 MTP | 110.7 tok/s | [基线](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E5%9F%BA%E7%BA%BF&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLln7rnur8iLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.nXxtHfFx3gA9PEJdeF3H2laL5c-QRL7eB0oKasI4YhA&zhida_source=entity) |
| MTP draft-1 | 120.8 tok/s | +9% |
| MTP draft-2（推荐） | 120.8 tok/s | 最优，思考模式也最快 |
| MTP draft-2 + --moe-cache-mib 8192 | 122.6 tok/s | 几乎无额外提升 |
| MTP draft-2 + q4_0 KV | 121.7 tok/s | q4_0 比 q8_0 省 1.5G 显存，速度持平 |

三条加速结论：

*   **MTP draft-2 是双卡全 GPU 场景的最优投机配置**（+9%）。网上流传的 20-30% 提速出现在单卡专家溢出 CPU 的场景，双卡全 GPU 达不到那个幅度，别抱过高预期；
*   **`--moe-cache-mib` 对全 GPU 部署无效**：该参数只在专家权重放 CPU（`--cpu-moe`）时才有意义；
*   **KV 量化选 q8_0 或 q4_0**：q4_0 比 q8_0 省约 1.5G 显存（500k 时 16.9G vs 18.5G），速度基本不变；内存/显存充足时用 q8_0 质量略好。

### 七、三档上下文配置速查（按场景选）

| 场景 | -c | KV | MTP | 显存 | 解码吞吐 | 适用 |
| --- | --- | --- | --- | --- | --- | --- |
| 日常 / RAG | 32768 | q8_0 | draft-2 开 | ~17G | ~121 tok/s | 快速问答，首 token 0.2s |
| 长程 / 编程（推荐） | 524288 | q8_0 | draft-2 开 | 18.5G | ~120 tok/s | 大代码库、长文档 |
| 极限 1M | 1048576 | q4_0 | 关 | 21.0G | ~110 tok/s | [超长程任务](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E8%B6%85%E9%95%BF%E7%A8%8B%E4%BB%BB%E5%8A%A1&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLotoXplb_nqIvku7vliqEiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.C2no1MsNpj_0yTxeHFFD7kZ_c-iOxH9q4yS21w4KKq8&zhida_source=entity) |

注意事项汇总：

*   **MTP 与 1M 不可兼得**：1M + MTP 会因 compute buffer 分配失败无法启动；512K 及以下可放心开 MTP；
*   **KV [量化](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=5&q=%E9%87%8F%E5%8C%96&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLph4_ljJYiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6NSwiemRfdG9rZW4iOm51bGx9.NCD3ucSex0yFw34o7uQcUye3ySgwn9pEjwzRUO7qJ1c&zhida_source=entity)是长上下文成败关键**：f16 KV 在 500k 就 OOM；q8_0 撑 512K，q4_0 才能撑 1M；
*   **首次预填充慢**：500k 约 198s，1M 约 525s；同一会话内前缀 KV 可复用（[prompt cache](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=prompt+cache&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJwcm9tcHQgY2FjaGUiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.YMtOfIUYJ09hthPiaEaqrBpnmhsjQ6raGwY7hXqeo30&zhida_source=entity)），后续追问很快；
*   **解码速度稳定**：即使 500k/1M，解码仍保持 110-120 tok/s；
*   **显存接近上限**：1M 时双卡余量只剩约 3G/卡，不要再叠加其它占卡任务；
*   **Engram 表走 mmap**：125G 内存足够，无需手动干预。

### 八、Q6 还是 Q4？两档对比与最终推荐

| [维度](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=%E7%BB%B4%E5%BA%A6&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiLnu7TluqYiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg5MDUxNjEsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.fpRBewLcFc1B1CZ2hybAk82rvK2OKD9_ChYn8PIvyFU&zhida_source=entity) | UD-Q6_K | UD-Q4_K_XL |
| --- | --- | --- |
| 质量（300 题基准） | 约 95.1% | 95.0% |
| 短上下文解码 | 120.9 tok/s | 125.1 tok/s |
| 预填充 | 略慢 | 略快 3-4% |
| 体积 | 50.9G | 35.7G |
| 500k 解码 | 112.4 tok/s | 117.5 tok/s |
| 1M 可行性 | 未测 | 实测通过（q4_0 KV，无 MTP） |

我的最终推荐：

*   **长程任务 / 编程首选 UD-Q4_K_XL**：全长度段快 3-4%、体积小 15G、500k/1M 显存余量更大，而质量差距仅 0.1%（95.0% vs 95.1%），几乎无感；且 1M 实测只有 Q4 跑通；
*   **UD-Q6_K 作为备选**：仅在对质量极致敏感（如医疗、法律长文档）且只用 ≤512K 时考虑；
*   这与 Unsloth 官方结论一致：**[4-bit](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=1&q=4-bit&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiI0LWJpdCIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.d7k-Yz_7vrOjRrcgyt6CSxIqvqvqv6aCcHy45OX_IHI&zhida_source=entity) 是拐点天花板，6/8-bit 提升微小**；
*   **默认部署配置**：Q4_K_XL + 524288 ctx + q8_0 KV + MTP draft-2 + mmproj + 思考模式；需要 1M 时切 q4_0 KV 并关 MTP。

### 九、接入方式（OpenAI 兼容 API）

llama-server 自带 OpenAI 兼容端点，可以直接接入各类编程 Agent、RAG 框架：

```
from openai import OpenAI

client = OpenAI(base_url="http://<服务器IP>:8081/v1", api_key="dummy")
resp = client.chat.completions.create(
    model="qwen4",  # 模型名任意
    messages=[{"role": "user", "content": "你好"}],
    temperature=0.7, top_p=0.8,
)
print(resp.choices[0].message.content)
```

思考模式下返回体会带 `reasoning_content` 字段，普通聊天客户端展示主内容即可。

### 十、故障排查速查表

| 问题 | 解决办法 |
| --- | --- |
| cmake 报 3.18 required | 换用新版 cmake（我用 [conda](https://zhida.zhihu.com/search?content_id=288905161&content_type=Article&match_order=2&q=conda&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2MDgsInEiOiJjb25kYSIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODkwNTE2MSwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoyLCJ6ZF90b2tlbiI6bnVsbH0.1HjE-bsVhEfDsDy5QPBDIEHUXEo7eXbvndYIm9s2kyE&zhida_source=entity) 的 4.4.2） |
| nvcc 找不到 / 版本旧 | 显式指定 CUDA 13 的 nvcc 完整路径 |
| gh-proxy 下载 429 | 重试几次即可 |
| HTTP 500 reasoning 冲突 | 不要在请求里传 chat_template_kwargs.reasoning_effort，改用启动参数或顶层字段 |
| 500k/1M OOM（failed to allocate compute buffers） | KV 用 q8_0（512K）或 q4_0（1M）；1M 必须关 MTP |
| 1M + MTP 启动失败 | 硬限制，去掉 --spec-type draft-mtp |
| checkpoint 有 unused tensor 警告 | 正常现象（MTP head 权重被忽略），不影响运行 |
| 视觉精度提示 --image-min-tokens 1024 | 加载 mmproj 时的 warning，遇精度问题可加上 |

### 十一、总结

这次双 3090 部署 Qwen4-35B-A3B 的核心结论：

1.   **可行性**：48G 显存跑 56B 总参 MoE（激活 3B）完全可行，Q4 档全量进 GPU 后单卡显存占用约 18.5G，还有余量；
2.   **性能**：短上下文 120+ tok/s，MTP draft-2 再提 9%；长上下文是最大亮点，500k 解码仅降 6.6%，1M 实测跑通；
3.   **关键开关**：KV 量化（q8_0/q4_0）决定长上下文成败，MTP 与 1M 互斥；
4.   **档位选择**：Q4_K_XL 是双卡环境的性价比之王，质量与 Q6 几乎无差；
5.   **部署形态**：llama-server + OpenAI 兼容 API + crontab 开机自启，已经可以作为日常编程 Agent / RAG 的后端长期运行。

如果你对具体的编译细节、参数调优或某类场景的实测数据有疑问，欢迎评论区交流。

* * *

_本文所有数据均为 2026-12-04 在双 RTX 3090 实机实测，测试工具为 llama-bench 与自建 API 测试脚本。_
