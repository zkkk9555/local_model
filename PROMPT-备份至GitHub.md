# 提示词：备份仓库至 GitHub，使其重装系统后仍可复现

> 用法：把下面 `---` 之间的内容整段发给任意一个能读写本机文件的 Agent（DSH 等），
> 触发语就是第一行。它不需要任何前置上下文——所有路径、来源、纪律都写在里面。
> 仓库：<https://github.com/zkkk9555/local_model>

---

**备份仓库至 GitHub，使其重装系统后仍可复现。**

## 你要交付什么

把这个仓库做成「C 盘全部格式化 + 重装系统后，只凭 GitHub 就能重建本机部署」的存档，并推送。
**不要把权重/引擎/日志上传**——只保留下载出处、版本、大小、SHA256 和再生成命令。
目标是：重装后按文档重下、重生成，跑出来的状态与备份时一致；并且能接着上次的进度继续优化。

## 环境事实（先核对，不符就别往下做）

- 仓库路径：`C:\Project\local_model`，远端 `origin https://github.com/zkkk9555/local_model`
- 权重根目录：`E:\AI\123\Qwen4-35B-A3B`（`UD-IQ4_XS\`、`StrataData\packs|prepared|mtp`）
- 引擎：`engines\strata-niko\`（Terminal 控制面 + `components\shapes\q4_lite\engine\<ver>-cuda*`），**不入库**
- 机器：RTX 4060 Ti 8 GB（PCIe 4.0 x8）/ Ryzen 7 7800X3D / 32 GB DDR5-6000 / Win11 26300 / 驱动 ≥ 580.65
- 网：`github.com` **必须走代理** `http://127.0.0.1:7897`；`modelscope.cn` 直连；`huggingface.co` 直连不通

## 执行步骤

1. **现状快照**：`git status`、`git log --oneline -5`、`git tag -l`；
   从 `engines\strata-niko\install\*.json` 与 `versions\v2.1-qwen4-500k-2026-12\configs\*.json` 里
   读出**当前实际在跑的引擎参数**（args 全表 + env）。这是"要复现的东西"的定义。
2. **补文档**（缺哪补哪，已有就更新到最新事实）：
   - `REBUILD.md`：从零重建手册（先决条件 / 引擎来源 / 权重 URL+SHA256 / pack 生成 / MTP 压缩 / 启动 / 验收 / 硬规矩 / 恢复清单）
   - `VERSIONS.md`：新增一行版本（只写事实，没跑过的不写性能数字）
   - `README.md`：当前版本表 + 时间线 + 结构树 + REBUILD 入口
   - `hardware\<日期>-<摘要>.md`：硬件变更时新增（只增不改）
   - `versions\<ver>\NEXT.md`：未完成的实验队列（见第 8 步）
3. **固定不可变身份**（写进 `versions\<ver>\engine-manifest\`）：
   - 引擎：`BUILD.json`、`engine-component.json`（每文件 sha256）、`control/BUNDLE.json`、`VERSION`、`COMMIT`、
     `components/.updates/state.json`（feed channel / sequence / key_id）
   - 模型：本地**实测**的 SHA256（`Get-FileHash`，不要抄文档），含大小；注明两端差异（ModelScope vs HF）
   - 活动运行配置原样快照：`install-configs\*.json`
4. **下载必须脚本化**：每个外部件都要有 `--url + 断点续传 + 字节数 + SHA256 校验` 的脚本；
   破坏性操作（重下、覆盖）先比对哈希。参考 `versions\v2.1-qwen4-500k-2026-12\scripts\download-models.ps1`。
5. **编码纪律（本仓库已被这个坑咬过两次）**：
   - 中文文件**只能**用 Write 工具或 `[System.IO.File]::WriteAllText(path, text, (New-Object System.Text.UTF8Encoding($false)))` 写；
   - **禁止** `Out-File`、`>`、`Set-Content`（默认编码会产出 GBK 字节或双重编码乱码）；
   - **控制台显示乱码 ≠ 文件乱码**：PowerShell 5.1 的 `Get-Content` 默认按 ANSI 读 UTF-8 文件，
     中文会显示成 `鎻愮ず` 这类假乱码。判断文件是否真的坏，要看**字节**（`e6 8f 90` = 提）或用能按 UTF-8 解码的读取器，
     不能用控制台输出下结论（这个坑已经让两个人白查过一轮）。
   - 每次提交前自检（用 Unicode 转义写，避免把检测模式本身写进文件）：
     `Get-ChildItem -Recurse -Include *.md,*.txt,*.json,*.ps1 | ? { (Get-Content $_.FullName -Raw) -match "\u951F\u951B\u6D93\u9544" }` 结果必须为空。
6. **收敛配置双轨**：`engines\...\install\`（活动、不入库）与 `versions\<ver>\configs\`（入库快照）要能对上；
   只在 install 里有的最新变体（例如 `256k-pcie0`）必须落到 `engine-manifest\install-configs\`。
7. **提交 + 打 tag**：语义化提交信息；`git tag -a v<版>-<YYYYMMDD> -m "..."`（恢复点）。
8. **续做钩子**：在 `versions\<ver>\NEXT.md` 写清「当前最佳配置 + 最新实测表 + 未完成实验队列 + 实验纪律」。
   判据：新人只看这个文件就能接着往下调，不用重新摸索。
9. **推送并验证**：
   ```powershell
   git -c http.proxy=http://127.0.0.1:7897 push origin main --tags
   git ls-tree -r --name-only origin/main   # 关键文件都在
   # 恢复测试：从 tag 浅克隆到临时目录，确认关键文件存在且无乱码，然后删掉
   git -c http.proxy=http://127.0.0.1:7897 clone --depth 1 --branch <tag> https://github.com/zkkk9555/local_model $env:TEMP\restore-test
   ```
10. **收尾**：停掉所有引擎（`Get-Process strata,strata-q4-lite` → stop），确认 `nvidia-smi` 显存回到 ~0 MiB；
    不要留下后台任务。

## 完成判据（全部满足才算做完）

- [ ] `git status` 干净，`HEAD == origin/main`，恢复点 tag 在**远端**存在（`git ls-remote --tags origin`）
- [ ] 从 tag 浅克隆能拿到：`REBUILD.md`、`README.md`、`VERSIONS.md`、`configs\*.json`、`scripts\*.ps1`、`engine-manifest\*`
- [ ] 克隆出来的文件**零乱码**
- [ ] `REBUILD.md` 里每个外部件都有：来源 URL / 版本 / 大小 / SHA256 / 一条可重放命令
- [ ] 仓库里**没有**任何 `.gguf` / `.exe` / `.dll` / 日志（`git ls-files | grep -Ei "\.(gguf|exe|dll)$"` 为空）
- [ ] `NEXT.md` 能让人直接接着优化
- [ ] 机器已回到空闲（GPU 0 MiB）

## 禁止

- ❌ 上传权重、引擎、日志（仓库永久保持 < 100 MB；大文件只会把仓库搞坏）
- ❌ 用 PowerShell 默认编码写中文（会乱码）
- ❌ 只在本地 commit 不 push，或不打 tag
- ❌ 把"未实测"的数字写进文档；跨版本引用单个性能数字
- ❌ 备份期间跑长时间基准/优化实验（这次只做存档）

---

## 恢复时的提示词（重装系统后用这句）

> **从 GitHub 恢复 local_model 到可运行状态，并按 NEXT.md 接着优化。**

Agent 应做：`git clone`（带代理）→ 读 `REBUILD.md` 从头执行（装 Terminal → `strata update` → `download-models.ps1`
→ `strata.cmd install` 生成 pack → MTP 压缩三步 → `start-profile.ps1`）→ 按 §6 验收表跑 32K/482K 各一次
→ 打开 `versions\v2.1-qwen4-500k-2026-12\NEXT.md` 从队列头部继续。