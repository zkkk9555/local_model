# A01 · ModelScope 官方模型页与 HTTP 状态台账

## ModelScope 官方页

- URL: https://modelscope.cn/models/Qwen/Qwen4-35B-A3B
- HTTP 状态: 200（经 `http://127.0.0.1:7897` 文本 GET）
- 页面标题: `Qwen4-35B-A3B - ModelScope 魔搭社区`

页面直读：

> Qwen4-35B-A3B
>
> Qwen/Qwen4-35B-A3B
>
> [@千问](https://modelscope.cn/organization/Qwen) 提供
>
> 22,390 下载
>
> 113.68GB
>
> 2026-12-07 更新
>
> 视觉多模态理解
>
> 52.84B
>
> Safetensors
>
> 开源协议：apache-2.0
>
> qwen4_moe

说明：ModelScope 的 `52.84B` 是平台侧参数计数展示；官方模型卡明确拆分核心语言模型 35B/激活 3B，另加 20B n-gram embedding 与 2B MTP，Hugging Face 元数据及文件总量对应 57B 量级。因此涉及“MoE 总参数/激活参数”时采用 35B/3B 口径，不把平台总计数当成 MoE 主模型口径。

## HTTP 状态台账

抓取方式：`curl.exe -L --proxy http://127.0.0.1:7897 -o NUL -w "%{http_code}" <URL>`；只读取文本页或 JSON，不下载二进制。

| URL | 状态 |
| --- | --- |
| https://huggingface.co/Qwen/Qwen4-35B-A3B | 200 |
| https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/config.json | 200 |
| https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/README.md | 200 |
| https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/LICENSE | 200 |
| https://huggingface.co/Qwen/Qwen4-35B-A3B-FP8 | 200 |
| https://huggingface.co/Qwen/Qwen3.5-35B-A3B | 200 |
| https://huggingface.co/Qwen/Qwen3.5-35B-A3B/raw/main/config.json | 200 |
| https://github.com/QwenLM/Qwen4 | 200 |
| https://raw.githubusercontent.com/QwenLM/Qwen4/main/README.md | 200 |
| https://raw.githubusercontent.com/QwenLM/Qwen3.8/main/README.md | 200 |
| https://modelscope.cn/models/Qwen/Qwen4-35B-A3B | 200 |
| https://www.qwencloud.com/models/qwen4-35b-a3b | 200 |
| https://qwen.ai/blog?id=qwen4 | 200，但正文为空 |
| https://qwen.ai/blog?id=qwen4-35b-a3b | 200，但正文为空 |

备注：批量复核期间 Hugging Face 的一次重复 TLS 握手曾出现 `schannel` 瞬时失败；上表只登记实际成功返回 200 的结果，同一页面另已由 browser-act 渲染并直读文本。

