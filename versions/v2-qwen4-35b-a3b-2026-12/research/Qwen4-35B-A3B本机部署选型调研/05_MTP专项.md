# 05 MTP 专项

## 一句话结论

MTP 是 Qwen4 原生的一层自推测头，参数与 GGUF 支持明确，但在 8GB + CPU expert offload 下收益条件化，必须与无投机基线同机 A/B。

## 关键数据

- 参数：`--spec-type draft-mtp --spec-draft-n-max N`。
- Q3/Q4 档额外权重约 0.49 GB；随主 GGUF 交付，不需要独立 draft 模型。
- 大显存全 GPU 环境常见 1.2–1.3×；8GB 环境有 +10%、持平和明显回退案例。
- #33673：Qwen4 MTP depth≥2、并行和 CUDA graphs 有 illegal memory access；depth 1 也有 Windows 长生成反例。

## 来源

- <https://github.com/ggml-org/llama.cpp/blob/master/docs/speculative.md>
- <https://github.com/ggml-org/llama.cpp/issues/33673>
- <https://unsloth.ai/docs/models/qwen4>
- 过程稿：`A03`、`A05`、`A07`、`A15`、`A20`

## 本路缺口

- depth 1 在 Windows 长生成下的故障率未知。
- 目标机 no-draft/MTP1 的 decode 与 acceptance 未实测。
