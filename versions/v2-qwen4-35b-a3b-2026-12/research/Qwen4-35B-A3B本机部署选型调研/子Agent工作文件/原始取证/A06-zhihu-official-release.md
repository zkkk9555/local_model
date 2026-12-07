Title: Qwen4-35B-A3B，开源！

URL Source: https://zhuanlan.zhihu.com/p/2112132896379114757

Markdown Content:
[![Image 2](https://zhuanlan.zhihu.com/p/2112132896379114757)](javascript:void(0))

![Image 3: ZhiHu logo](https://static.zhihu.com/heifetz/assets/wechat-share-logo.39ea9ecd.png)

[](https://www.zhihu.com/)

[关注](https://www.zhihu.com/signin?next=%2Ffollow)[推荐](https://www.zhihu.com/signin?next=%2F)[热榜](https://www.zhihu.com/signin?next=%2Fhot)[专栏](https://www.zhihu.com/signin?next=%2Fcolumn-square)[圈子](https://www.zhihu.com/signin?next=%2Fring-feeds)[AI Works Beta](https://www.zhihu.com/project-square)[故事](https://www.zhihu.com/fiore/h5/vip-web)

​ 

[直答](https://zhida.zhihu.com/)

切换模式

登录/注册

Qwen4-35B-A3B，开源！

切换模式

![Image 4: Qwen4-35B-A3B，开源！](https://pica.zhimg.com/v2-e502324f7b2e90dc73fbbb601668be0d_720w.jpg?source=172ae18b)

# Qwen4-35B-A3B，开源！

[![Image 5: 千问大模型](https://picx.zhimg.com/v2-59f06237abc1311047f72fce1fc4f8f9_l.jpg?source=32738c0c&needBackground=1)](https://www.zhihu.com/org/qwen-39-8)

[千问大模型](https://www.zhihu.com/org/qwen-39-8)

[​![Image 6](https://picx.zhimg.com/v2-2ddc5cc683982648f6f123616fb4ec09_l.png?source=32738c0c)](https://www.zhihu.com/question/48510028)

已认证机构号

500 人赞同了该文章

今天，我们正式开源Qwen4-35B-A3B。

Qwen4-35B-A3B采用Qwen4新一代架构，原生多模态，支持百万上下文。新模型性能增强，[推理速度](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E6%8E%A8%E7%90%86%E9%80%9F%E5%BA%A6&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLmjqjnkIbpgJ_luqYiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.sQQivatzR64VjygOJmrjHpRKmvY2xw_j9BJ7vMNdFK4&zhida_source=entity)更快，每次推理仅激活3B，部分能力即可媲美千亿参数的[Qwen3.8-Flash](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=Qwen3.8-Flash&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiJRd2VuMy44LUZsYXNoIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4ODM1NDIwLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.9KrzFS4vflugH4q12Z7mwyEYNfXiXqK5bi6UD5WrD1k&zhida_source=entity)，并在大多数评测中超过了海外同等参数规模的[Inkling2 Mini](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=Inkling2+Mini&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiJJbmtsaW5nMiBNaW5pIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4ODM1NDIwLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.r-qMyDD1Q2yE8z9tB6J64jDZHKzJ_135CKbn5Nf6BnY&zhida_source=entity)和稠密模型Qwen3.8-27B等热门中小尺寸模型。

![Image 7](https://pic1.zhimg.com/v2-4457c3c711db5fb233703e1a0cd32682_1440w.jpg)

评测结果还显示，Qwen4-35B-A3B拥有更强的[智能体](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E6%99%BA%E8%83%BD%E4%BD%93&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLmmbrog73kvZMiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.sTqwROALDqJxSLUjUdmxvsB-c9yPVoixyHYmWPbYAO8&zhida_source=entity)能力，擅长处理各类专业知识领域工作，在长文档分析、实时[高并发](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E9%AB%98%E5%B9%B6%E5%8F%91&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLpq5jlubblj5EiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.XGo59sc8WR0lOx4x6OxtvDRVCo2ZepOC-ZnYhbMsxow&zhida_source=entity)线上服务、[企业知识库](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E4%BC%81%E4%B8%9A%E7%9F%A5%E8%AF%86%E5%BA%93&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLkvIHkuJrnn6Xor4blupMiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.A03hTAfP7BQyTytnS0mzUI8rwiQoRdsDTi49aXqbq8E&zhida_source=entity)、端侧部署应用等诸多实用场景，均可胜任，[量化](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E9%87%8F%E5%8C%96&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLph4_ljJYiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.deTdxKHkdOWhnoLWnro83mnMCr1dhJ7J54M5nIfcTBU&zhida_source=entity)版本新模型甚至可直接跑在单张显卡上。

现在，Qwen4-35B-A3B 的模型权重已在魔搭社区和[Hugging Face](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=Hugging+Face&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiJIdWdnaW5nIEZhY2UiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.dulORfUSlPNU8xyHDV4nTlf7-Adm3c_tbacW_HppqaI&zhida_source=entity)开源。本次开源采用宽松的Apache2.0协议，全球所有开发者、[科研机构](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E7%A7%91%E7%A0%94%E6%9C%BA%E6%9E%84&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLnp5HnoJTmnLrmnoQiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.LUHUvddq84f0FS4mdbwX6L_N7j5r5wv2nrX06EwQWzU&zhida_source=entity)和企业均可免费下载、部署和商用。我们感谢全球AI[开源社区](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E5%BC%80%E6%BA%90%E7%A4%BE%E5%8C%BA&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLlvIDmupDnpL7ljLoiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.QNtin5vECjHMtpfo0X8WpMb1Oxh-wSclKW7v54PS3a0&zhida_source=entity)的支持，SGLang、vLLM、[TokenSpeed](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=TokenSpeed&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiJUb2tlblNwZWVkIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4ODM1NDIwLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.cx-tfdTG5APJMGFalZdVS2xnF7jWCCHI8Wr00e4s3yU&zhida_source=entity)、LiteRT-LM、llama.cpp、[MLX-VLM](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=MLX-VLM&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiJNTFgtVkxNIiwiemhpZGFfc291cmNlIjoiZW50aXR5IiwiY29udGVudF9pZCI6Mjg4ODM1NDIwLCJjb250ZW50X3R5cGUiOiJBcnRpY2xlIiwibWF0Y2hfb3JkZXIiOjEsInpkX3Rva2VuIjpudWxsfQ.k4UXLqHScvmvCLevFydIitwu1P17iTzq1anUWAtzZTQ&zhida_source=entity)、Ollama、Unsloth等主流推理框架和引擎均已提前适配Qwen4-35B-A3B。

*   **魔搭社区：**

_[https://modelscope.cn/models/Qw en/Qwen4-35B-A3B](https://link.zhihu.com/?target=https%3A//modelscope.cn/models/Qwen/Qwen4-35B-A3B)_

*   **Hugging Face：**

_[https://huggingface.co/Qwen/Qwe n4-35B-A3B](https://link.zhihu.com/?target=https%3A//huggingface.co/Qwen/Qwen4-35B-A3B)_

同时，Qwen4-35B-A3B 现已上架[千问AI平台](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E5%8D%83%E9%97%AEAI%E5%B9%B3%E5%8F%B0&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLljYPpl65BSeW5s-WPsCIsInpoaWRhX3NvdXJjZSI6ImVudGl0eSIsImNvbnRlbnRfaWQiOjI4ODgzNTQyMCwiY29udGVudF90eXBlIjoiQXJ0aWNsZSIsIm1hdGNoX29yZGVyIjoxLCJ6ZF90b2tlbiI6bnVsbH0.BRgfjddObixRjbiq7FgnKHBUVgPkJb8grc9XmQK4lNo&zhida_source=entity)，可基于平头哥[真武](https://zhida.zhihu.com/search?content_id=288835420&content_type=Article&match_order=1&q=%E7%9C%9F%E6%AD%A6&zd_token=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJ6aGlkYV9zZXJ2ZXIiLCJleHAiOjE3OTY4MzA2NTcsInEiOiLnnJ_mraYiLCJ6aGlkYV9zb3VyY2UiOiJlbnRpdHkiLCJjb250ZW50X2lkIjoyODg4MzU0MjAsImNvbnRlbnRfdHlwZSI6IkFydGljbGUiLCJtYXRjaF9vcmRlciI6MSwiemRfdG9rZW4iOm51bGx9.aJQ5nzdYwvDzaVMgSmvvHChR09I2SLtUCgX-5H5C_DA&zhida_source=entity)芯片对外提供稳定、快速的大规模推理服务。

*   **千问AI平台：**

_[https://www.qianwenai.com/models/qw en4-35b-a3b](https://link.zhihu.com/?target=https%3A//www.qianwenai.com/models/qwen4-35b-a3b)_

发布于 2026-12-03 18:38・浙江

​赞同 500​​112 条评论​185 ​2 

​分享

​申请转载​

​

![Image 8](https://pic1.zhimg.com/v2-d41c2ceaed8f51999522f903672a521f_l.jpeg)

未登录用户

  

112 条评论

默认

最新

[![Image 9: 不稳定暂留平台](https://picx.zhimg.com/v2-e71114e29573bad6736667ad1f741384_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/45640cc296e261745107129e4629f89d)

[不稳定暂留平台](https://www.zhihu.com/people/45640cc296e261745107129e4629f89d)

感谢qwen为本地小模型做出的贡献。![Image 10: [机智]](https://pic1.zhimg.com/v2-4e025a75f219cf79f6d1fda7726e297f.png)

12-03 · 陕西

​回复​124

[![Image 11: Bimu](https://picx.zhimg.com/v2-b093656d357306d20c1ade2a0a1d3323_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/2e03452145fcfd63a03b6645f7a629dc)

[Bimu](https://www.zhihu.com/people/2e03452145fcfd63a03b6645f7a629dc)

小模型之神

12-03 · 北京

​回复​41

[![Image 12: Karlakarma](https://picx.zhimg.com/v2-2da01cb5cf231bf18d8f1b6d80827357_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/f5a198fcde48be3f8760def0974429c1)

[Karlakarma](https://www.zhihu.com/people/f5a198fcde48be3f8760def0974429c1)

虚假的开源普惠：雷霆大模型，只有大公司，政府机构和有钱人能玩转

真正的开源普惠：开源在普通人的消费级pc上就能随意运行的模型

12-03 · 广东

​回复​28

展开其他 1 条回复​

[![Image 13: DataSearch](https://pic1.zhimg.com/v2-abed1a8c04700ba7d72b45195223e0ff_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/230190be9302d5fb939efc54d2e08692)

[DataSearch](https://www.zhihu.com/people/230190be9302d5fb939efc54d2e08692)

在哪可以打赏qwen呢？坚持搞小模型的大厂真的不多了，就怕你们不搞了![Image 14: [大哭]](https://pic1.zhimg.com/v2-41f74f3795489083630fa29fde6c1c4d.png)

12-03 · 上海

​回复​27

[![Image 15: AkashiNya](https://pic1.zhimg.com/v2-e73485722f2bb897bff64897dce0122b_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/3767de5687f3536eb95b756de43be41b)

[AkashiNya](https://www.zhihu.com/people/3767de5687f3536eb95b756de43be41b)

![Image 16](https://pic1.zhimg.com/v2-4812630bc27d642f7cafcd6cdeca3d7a.jpg?source=88ceefae)

去千问充token plan呗![Image 17: [大笑]](https://pic1.zhimg.com/v2-3ac403672728e5e91f5b2d3c095e415a.png)

12-03 · 四川

​回复​35

[![Image 18: 点击编辑用户名](https://picx.zhimg.com/v2-d24ed870663f60e7a6b4a38a7e3ed4df_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/90c77fd3cc55e87f635fd3b1f124ce7e)

[点击编辑用户名](https://www.zhihu.com/people/90c77fd3cc55e87f635fd3b1f124ce7e)

多借点花呗然后逾期不还积攒利息![Image 19: [大笑]](https://pic1.zhimg.com/v2-3ac403672728e5e91f5b2d3c095e415a.png)

12-04 · 上海

​回复​20

查看全部 12 条回复​

[![Image 20: BVVD木琴观测员](https://picx.zhimg.com/v2-abed1a8c04700ba7d72b45195223e0ff_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/0c14397db95ce184b327d97b299b8286)

[BVVD木琴观测员](https://www.zhihu.com/people/0c14397db95ce184b327d97b299b8286)

你是我爹

12-03 · 北京

​回复​12

[![Image 21: chinnoe7](https://picx.zhimg.com/v2-8ad3d9f84724cb020a297138fcc89e82_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/62c384842c289b135de56f59e62245a3)

[chinnoe7](https://www.zhihu.com/people/62c384842c289b135de56f59e62245a3)

大小姐再次坐回源神宝座![Image 22: [爱]](https://pic1.zhimg.com/v2-0942128ebfe78f000e84339fbb745611.png)

12-03 · 山东

​回复​12

[![Image 23: DeepSky](https://pica.zhimg.com/bc676fb4a7f7973afe5399796b78ff3d_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/652769e677b0375285ea58a2e2e3354d)

[DeepSky](https://www.zhihu.com/people/652769e677b0375285ea58a2e2e3354d)

之前inkling mini差点有隐隐占据本地小模型之王的倾向，而且那玩意官方明说了中文不利索  
  
现在Qwen王者归位了，可喜可贺![Image 24: [酷]](https://pic4.zhimg.com/v2-c96dd18b15beb196b2daba95d26d9b1c.png)

12-03 · 山东

​回复​13

展开其他 1 条回复​

[![Image 25: 张泊松](https://picx.zhimg.com/v2-ad2637a7b42790fbcb7076532a1b74a8_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/f79e1bee442d5ef3fd694eae1bad5a96)

[张泊松](https://www.zhihu.com/people/f79e1bee442d5ef3fd694eae1bad5a96)

![Image 26: [思考]](https://pic4.zhimg.com/v2-bffb2bf11422c5ef7d8949788114c2ab.png) Qwen4-Flash-Next 啥时候来？

12-03 · 上海

​回复​5

展开其他 2 条回复​

[![Image 27: 智商税务官.skill](https://picx.zhimg.com/v2-4c165bb43fe02f9d64d290a0506e3660_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/dca6388b95d14024aad9c4b3cff9417e)

[智商税务官.skill](https://www.zhihu.com/people/dca6388b95d14024aad9c4b3cff9417e)

​![Image 28](https://pic1.zhimg.com/v2-2ddc5cc683982648f6f123616fb4ec09_l.png?source=32738c0c)

9b呢，我没有90系显卡

12-03 · 上海

​回复​3

展开其他 5 条回复​

[![Image 29: 奥德修斯](https://picx.zhimg.com/v2-2d96ba2b202975596248fe20fecc7d4b_l.jpg?source=06d4cd63)](https://www.zhihu.com/people/c5825e442680580f23b19ff477cff978)

[奥德修斯](https://www.zhihu.com/people/c5825e442680580f23b19ff477cff978)

![Image 30](https://picx.zhimg.com/v2-4812630bc27d642f7cafcd6cdeca3d7a.jpg?source=88ceefae)

Qwen对中国AI技术的推动是巨大的！十分感谢你们的努力！![Image 31: [赞]](https://pic1.zhimg.com/v2-c71427010ca7866f9b08c37ec20672e0.png) 加油，继续努力！

12-03 · 福建

​回复​2

点击查看全部评论

[](https://zhuanlan.zhihu.com/p/2112132896379114757)

关于作者

[![Image 32: 千问大模型](https://picx.zhimg.com/v2-59f06237abc1311047f72fce1fc4f8f9_l.jpg?source=32738c0c&needBackground=1)](https://www.zhihu.com/org/qwen-39-8)

[千问大模型](https://www.zhihu.com/org/qwen-39-8)

阿里巴巴千问大模型官方账号。

[​](https://zhuanlan.zhihu.com/p/96956163)

已认证机构号

[回答 **12**](https://www.zhihu.com/org/qwen-39-8/answers)[文章 **135**](https://www.zhihu.com/org/qwen-39-8/posts)[关注者 **6,874**](https://www.zhihu.com/org/qwen-39-8/followers)

​关注​发私信

大家都在搜

换一换

[特朗普回应华人厨师被殴身亡 511 万](https://www.zhihu.com/search?q=%E7%89%B9%E6%9C%97%E6%99%AE%E5%9B%9E%E5%BA%94%E5%8D%8E%E4%BA%BA%E5%8E%A8%E5%B8%88%E8%A2%AB%E6%AE%B4%E8%BA%AB%E4%BA%A1&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

[27天女婴候诊插队无果夭折 482 万](https://www.zhihu.com/search?q=27%E5%A4%A9%E5%A5%B3%E5%A9%B4%E5%80%99%E8%AF%8A%E6%8F%92%E9%98%9F%E6%97%A0%E6%9E%9C%E5%A4%AD%E6%8A%98&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

[美航逼华人女子降舱给白人让座 454 万](https://www.zhihu.com/search?q=%E7%BE%8E%E8%88%AA%E9%80%BC%E5%8D%8E%E4%BA%BA%E5%A5%B3%E5%AD%90%E9%99%8D%E8%88%B1%E7%BB%99%E7%99%BD%E4%BA%BA%E8%AE%A9%E5%BA%A7&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

[中科院通报中国天眼付费参观 428 万](https://www.zhihu.com/search?q=%E4%B8%AD%E7%A7%91%E9%99%A2%E9%80%9A%E6%8A%A5%E4%B8%AD%E5%9B%BD%E5%A4%A9%E7%9C%BC%E4%BB%98%E8%B4%B9%E5%8F%82%E8%A7%82&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)新

[饶毅个人公众号被禁止关注 415 万](https://www.zhihu.com/search?q=%E9%A5%B6%E6%AF%85%E4%B8%AA%E4%BA%BA%E5%85%AC%E4%BC%97%E5%8F%B7%E8%A2%AB%E7%A6%81%E6%AD%A2%E5%85%B3%E6%B3%A8&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)

[江西萍乡一烟花爆竹厂发生爆炸 401 万](https://www.zhihu.com/search?q=%E6%B1%9F%E8%A5%BF%E8%90%8D%E4%B9%A1%E4%B8%80%E7%83%9F%E8%8A%B1%E7%88%86%E7%AB%B9%E5%8E%82%E5%8F%91%E7%94%9F%E7%88%86%E7%82%B8&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

[黄仁勋安全许可已被撤销 372 万](https://www.zhihu.com/search?q=%E9%BB%84%E4%BB%81%E5%8B%8B%E5%AE%89%E5%85%A8%E8%AE%B8%E5%8F%AF%E5%B7%B2%E8%A2%AB%E6%92%A4%E9%94%80&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

[福建隧道火灾致26死 362 万](https://www.zhihu.com/search?q=%E7%A6%8F%E5%BB%BA%E9%9A%A7%E9%81%93%E7%81%AB%E7%81%BE%E8%87%B426%E6%AD%BB&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

[黄仁勋被问觉得猫王还活着吗 356 万](https://www.zhihu.com/search?q=%E9%BB%84%E4%BB%81%E5%8B%8B%E8%A2%AB%E9%97%AE%E8%A7%89%E5%BE%97%E7%8C%AB%E7%8E%8B%E8%BF%98%E6%B4%BB%E7%9D%80%E5%90%97&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)

[黄仁勋离职概率再飙升 325 万](https://www.zhihu.com/search?q=%E9%BB%84%E4%BB%81%E5%8B%8B%E7%A6%BB%E8%81%8C%E6%A6%82%E7%8E%87%E5%86%8D%E9%A3%99%E5%8D%87&search_source=Trending&utm_content=search_hot&utm_medium=organic&utm_source=zhihu&type=content&request_click_id=8146d694-cc59-4a88-ae7f-2fdae6aba6ce)热

### 推荐阅读

[![Image 33: Qwen-Agent：从8k推广到1M上下文](https://pic1.zhimg.com/v2-d1618885d285338b307a3250e8e814f1_250x0.jpg?source=172ae18b) # Qwen-Agent：从8k推广到1M上下文 lucas大叔](https://zhuanlan.zhihu.com/p/704654499)[![Image 34: Qwen3.6-Plus：走向现实世界智能体](https://picx.zhimg.com/v2-56bcc59b149d8b9dd28714febf507008_250x0.jpg?source=172ae18b) # Qwen3.6-Plus：走向现实世界智能体 千问大模型](https://zhuanlan.zhihu.com/p/2023018327287580140)[![Image 35: Qwen3.6-27B开源：小小身材，超级码力](https://picx.zhimg.com/v2-06b5a7910d7c3d88889338d1a81d2e1b_250x0.jpg?source=172ae18b) # Qwen3.6-27B开源：小小身材，超级码力 千问大模型](https://zhuanlan.zhihu.com/p/2030389090131165374)# [Qwen3.6-35B-A3B开源了，本地部署教程 刚刚，Qwen3.6-开源了 Qwen3.6-35B-A3B 比较失望，不是我，还有众多网友期待的 Qwen3.6-27B Qwen3.5 本地部署终极指南，强烈推荐 Qwen3.5-27B Qwen3.5 系列大模型，无脑选 Qwen3.5-27B Clau… Ai学习的老章](https://zhuanlan.zhihu.com/p/2028273911045866184)

_想来知乎工作？请发送邮件到 jobs@zhihu.com_

打开知乎App

在「我的页」左上角侧边栏打开扫一扫

![Image 36](https://picx.zhimg.com/v2-9e41ea16bdfbe9cf4896617ecad5b4ca.png)

其他扫码方式：微信

下载知乎App

无障碍模式

验证码登录

密码登录

[开通机构号](https://zhuanlan.zhihu.com/org/signup)

中国 +86

获取短信验证码

忘记密码

登录/注册

其他方式登录

未注册手机验证后自动登录，注册即代表同意[《知乎协议》](https://www.zhihu.com/term/zhihu-terms)[《隐私保护指引》](https://www.zhihu.com/term/privacy)

扫码下载知乎 App

关闭二维码

打开知乎App

在「我的页」左上角侧边栏打开扫一扫

![Image 37](https://picx.zhimg.com/v2-9e41ea16bdfbe9cf4896617ecad5b4ca.png)

其他扫码方式：微信

下载知乎App

无障碍模式

验证码登录

密码登录

[开通机构号](https://zhuanlan.zhihu.com/org/signup)

中国 +86

获取短信验证码

忘记密码

登录/注册

其他方式登录

未注册手机验证后自动登录，注册即代表同意[《知乎协议》](https://www.zhihu.com/term/zhihu-terms)[《隐私保护指引》](https://www.zhihu.com/term/privacy)

扫码下载知乎 App

关闭二维码
