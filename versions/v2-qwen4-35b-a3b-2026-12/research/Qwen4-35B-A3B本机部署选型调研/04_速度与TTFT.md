# 04 速度与 TTFT

## 一句话结论

不要把不同引擎的数字合成一个区间：llama.cpp 近似机基线是 43.8 tok/s；RustingStrata 同卡用户结果是 32K/64K 的 62.7/53.7 tok/s；Q3_K_XL 没有同配公开测速。

## 关键数据

- llama.cpp b13023 + IQ4_XS + F16 KV，4060 Ti 8GB/32GB Windows：43.8 tok/s decode，526–529 tok/s prefill。
- 近似 8GB llama.cpp 样本：约 35–44 tok/s。
- RustingStrata v1.5.2 + IQ4_XS + Q8 KV + MTP off：32K 62.7、64K 53.7 tok/s，prefill 约 1.3–1.5K tok/s。
- llama.cpp 规划 TTFT：4K 约 8–12 秒、32K 约 60–75 秒、64K 约 120–150 秒；由 prefill 反算，未实测。
- 首次冷加载可能几十秒；冷态首问不能代表稳态 decode。

## 来源

- <https://github.com/RustingStudio/RustingStrata/issues/248>
- <https://www.bilibili.com/video/BV1Nqkaz4E1L>
- <https://github.com/tobias-nawa/tona/pull/525>
- 过程稿：`A04`、`A13`、`A18`、`A20`

## 本路缺口

- 没有目标机四项硬件完全一致的实测。
- 43.8 是单篇同机 A/B 的单源；62.7/53.7 是同一作者同源发布，不能算第二台独立复现。
