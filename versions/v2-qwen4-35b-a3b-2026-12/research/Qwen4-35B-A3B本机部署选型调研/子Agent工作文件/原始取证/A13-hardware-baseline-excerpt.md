# A13 本机硬件基线摘录

来源：`C:\Users\24310\Desktop\游戏机硬件详细报告.md`（硬件采样 2026-11-05，系统采样 2026-11-06）。

以下仅为与 Qwen4 本机部署直接相关的原文事实摘录，不改动原报告：

- 处理器：AMD Ryzen 7 7800X3D（8 核 16 线程，5 nm，AM5）。
- 缓存：L2 8 MB；L3 96 MB，3D V-Cache。
- 指令集清单：AVX、AVX2、AVX-512（DQ / BW / VL / CD / IFMA / VBMI / VBMI2 / VNNI / BITALG / VPOPCNTDQ / BF16）、FMA3、SHA；原报告未列 AMX。
- 内存：32 GB（2 × 16 GB）DDR5-6000 CL30-38-38-76，双通道；系统可见约 31.11 GB。
- 显卡：NVIDIA GeForce RTX 4060 Ti 8 GB（Ada / AD106），PCIe 4.0 x8；驱动报告显存总量 8188 MB，采样时专用显存已用 2617 MB。
- 存储：WD Blue SN550 1 TB（NVMe，PCIe 3.0 x4，系统盘）＋ YSSDXB-1TN5000 1 TB（NVMe，PCIe 4.0 x4，数据盘）。
- 系统：Windows 11 专业版 24H2（Build 26100.9445，x64）。

部署含义：

- CPU 没有 AMX，CPU expert 计算依赖 AVX-512/BF16 和 8 个物理核。
- 96 MB L3 有利于热点专家，但小于 Qwen4 每 token 的量化有效权重工作集。
- 32 GB RAM 不能同时容纳接近 31 GB 的完整 Q3 文件、Windows、server、KV 和 prompt cache；Engram 必须按行懒读。
- 8 GB VRAM 必须保留桌面、CUDA context、dense/attention/shared expert、KV 和 MoE cache 空间，routed experts 不能全留 GPU。

