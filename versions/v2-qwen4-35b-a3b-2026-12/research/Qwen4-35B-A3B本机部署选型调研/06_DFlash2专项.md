# 06 DFlash2 专项

## 一句话结论

DFlash2 是独立并行 draft 体系；通用 llama.cpp 已有 DFlash2，但 Qwen4 RadixArk 所需的正确 `attn_mix` target tap 仍在 open PR #33695，因此不能作为本机默认。

## 关键数据

- RadixArk draft：395,158,784 参数；Q8 GGUF 约 0.40 GiB。
- 验证宽度默认 8；本机实验应从 `n-max=2` 起，不可照搬 7/8。
- PR #33695：补 Qwen4 DFlash2 converter、target tap、attn-mix 与测试；抓取时仍为 Open。
- 同任务证据：代码/JSON可能获益；散文可持平或变慢；12GB 显卡上独立 draft 挤掉 expert cache 时可比 MTP 慢 15–19%。
- 8GB 5060 Ti 的 +7%–13% 回执未证明包含正确 Qwen4 tap，不能升格为本机承诺。

## 来源

- <https://github.com/ggml-org/llama.cpp/pull/33695>
- <https://huggingface.co/RadixArk/Qwen4-35B-A3B-Dflash2>
- <https://inco.ai/blog/dflash2/>
- 过程稿：`A07`、`A15`、`A20`

## 本路缺口

- 无 4060 Ti 8GB + 32GB Windows 的 Qwen4 DFlash2 端到端成功日志。
- 正确 `attn_mix` tap 未进入 stable main；需要自建 PR/等价补丁。
