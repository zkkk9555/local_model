Title: Qwen4-35B-A3B在低配置电脑(MacminiM4/16G)上部署记录

URL Source: https://www.cnblogs.com/zhaolongisme/p/23881942

Published Time: 2026-12-05T17:25:00.0000000+08:00

Markdown Content:
Qwen4发布,而且对个人用户电脑级别的配置很友好, 赶紧搭起来测试了一下, 确实非常的Good!

环境: Mac mini M4 / 16GB 统一内存, llama.cpp v1.1.1 (这个版本起才支持Qwen4, brew 还停在 1.1.0), macOS 27.0.1，Metal 4，Xcode CLT + clang 21 .

模型: Qwen4-35B-A3B-GGUF:UD-IQ2_XXS

实测: 生成速度 29~31 tok/s 、读取上下文速度 309~346 tok/s, 冷加载24s、热加载6~7秒.

下边是安装步骤:

1、用编译原码方式安装 cmake + 编 v1.1.1（Xcode 已有，Metal 默认开）

```
brew install cmake
git clone --depth 1 --branch v1.1.1 https://github.com/ggml-org/llama.cpp
cmake -S llama.cpp -B llama.cpp/build -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF
cmake --build llama.cpp/build --config Release -j 8 --target llama-server llama-cli
```

2、 下载模型

```
mkdir -p ~/llama.cpp/models

# 本身安装过HF了, 需要的自行查找安装方法
hf download unsloth/Qwen4-35B-A3B-GGUF \
  --include "UD-IQ2_XXS/*" \
  --local-dir ~/llama.cpp/models/qwen4
```

3、启动参数和测试检验

```
/Users/zhaolongisme/llama.cpp/llama.cpp/build/bin/llama-server \
    -m /Users/zhaolongisme/llama.cpp/models/qwen4/UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf \
    --alias qwen4-35b-a3b --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    -c 16384 -np 1 -ngl 99 -fa on --reasoning off --jinja \
    --host 127.0.0.1 --port 18080
```

参数说明:

--load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU#把 11.5GB 查词表固定在SSD/CPU侧按需读，让Mini4能跑  
 -c 16384#上下文压到16K, 硬件配置高的可以放宽, 模型本身默认是1,000,000 token（1M，输入上限 991K）

**验证接口地址: http://127.0.0.1:18080 , 也让dsh跑了检测, 结果如下:**

![Image 1: 截屏2026-12-05 18.59.59](https://img2024.cnblogs.com/blog/2682776/202612/2682776-20261205190033342-1015459680.png)

### 性能（9 项）

| 项目 | 结果 |
| --- | --- |
| 首请求延迟（短，含 engram 冷读） | 0.39s |
| **短上下文解码 ×3** | **31.0 tok/s 中位**（31.0 / 30.9 / 31.0，很稳） |
| 预填充 0.7K tokens | 334.8 tok/s（2.2s） |
| 预填充 2K tokens | 351.6 tok/s（5.8s） |
| 预填充 4K tokens | 334.6 tok/s（12.2s） |
| 预填充 6K tokens | 324.1 tok/s（18.9s） |
| 长上下文（约 4K）下解码 | 30.5 tok/s（几乎不衰减） |
| **接近上限：15,326 tokens / 16K ctx** | ✅ 成功，预填充 297.7 tok/s |
| 连续 20 次请求 | 0 错误，P50 0.64s / P95 0.67s |

### 质量（10 项，全部通过）

| 项目 | 结果 | 抽查输出 |
| --- | --- | --- |
| 指令跟随（只回复"收到"） | ✅ | `收到` |
| 数值推理 9.11 vs 9.9 | ✅ | 给出 9.9 更大，理由正确 |
| JSON 结构化输出 | ✅ | `{"city":"上海","population_million":24.9,"country":"中国"}` |
| 代码生成（回文函数） | ✅ | 函数定义 + 回文逻辑都正确 |
| 长上下文检索（needle ~3K） | ✅ | 准确答出`B7X-2049` |
| 工具调用 function calling | ✅ | 正确返回`tool_calls`（get_weather / city=北京） |
| 多轮对话记忆 | ✅ | 记住"张三 / Mac mini 项目" |
| `--reasoning off`生效 | ✅ | 无`<think>`、无 reasoning_content，答案 1024 正确 |
| temperature=0 确定性 | ✅ | 两次输出完全一致 |
| SSE 流式 | ✅ | 正常返回事件流 |

### 资源与边界（6 项）

| 项目 | 结果 | 解读 |
| --- | --- | --- |
| 峰值 wired 内存 | 12.8 GB | 16GB 机器的极限占用 |
| 峰值内存压缩器 | 1.7 GB | 内存压力大 |
| **峰值 swap** | **6.2 GB**（swapfile 从 2GB 涨到 7GB） | ⚠️ 压测期间新增 5 个 1GB swapfile |
| 内存可用率 | **仅 7%** | 已进入换页状态 |
| 过热/降频（`pmset -g therm`） | 无 thermal/performance 警告 | 16:57–17:01 压测期间未降频 |
| 磁盘可用 | 15 GB | 模型 23.4GB 常驻 |

### 附加检测（第二轮 6 项）

| 项目 | 结果 |
| --- | --- |
| 持续生成 256 tokens | 29.9 tok/s，无衰减 |
| 并发（np=1） | 两个并发请求串行排队（单 1.31s vs 并发合计 2.25s） |
| **上下文超限行为** | **静默截断**：提交约 19K tokens 被截到 13,604 后正常返回，不报错 |
| swap 文件 | 2GB → 7GB |
| 进程占用 | RSS 2.4–4.3GB，空闲 CPU 9.5% |
| 内存压力 | free 7% |

4、最后让dsh帮忙写了个启动脚本方便使用

保存成run-qwen4.sh文件, 放在llama.cpp目录下即可

```
#!/usr/bin/env bash
# Qwen4-35B-A3B (UD-IQ2_XXS) on Apple M4 / 16GB unified memory
# llama.cpp v1.1.1, engram(PLE) 表留在 SSD 按需读取
#
# 用法:
#   ./run-qwen4.sh start            # 启动并打印实际执行的 llama-server 命令
#   ./run-qwen4.sh show             # 只打印命令，不启动（等价 --dry-run）
#   ./run-qwen4.sh stop             # 停止并打印实际执行的停止命令
#   ./run-qwen4.sh status
#   CTX=4096 ./run-qwen4.sh start   # 内存更紧时用小上下文
#   REASONING=auto ./run-qwen4.sh start  # 打开思考（默认 off，省 8K 上下文）
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$ROOT/llama.cpp/build/bin/llama-server"
MODEL="$ROOT/models/qwen4/UD-IQ2_XXS/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf"
LOG="$ROOT/models/qwen4/server.log"
PIDFILE="$ROOT/models/qwen4/server.pid"
PORT="${PORT:-18080}"
CTX="${CTX:-16384}"
REASONING="${REASONING:-off}"
ALIAS="${ALIAS:-qwen4-35b-a3b}"

CMD=(
  "$BIN"
  -m "$MODEL"
  --alias "$ALIAS"
  --load-mode mmap
  --lazy-mode on
  -ot per_layer_token_embd=CPU
  -c "$CTX"
  -np 1
  -ngl 99
  -fa on
  --reasoning "$REASONING"
  --jinja
  --host 127.0.0.1
  --port "$PORT"
)

print_cmd() {
  printf '实际执行的命令:\n  '
  printf '%q ' "${CMD[@]}"
  printf '\n'
}

case "${1:-start}" in
  show|--dry-run)
    print_cmd
    ;;
  start)
    if curl -s --max-time 2 "http://127.0.0.1:$PORT/health" 2>/dev/null | grep -q ok; then
      echo "已在运行: http://127.0.0.1:$PORT  (pid $(cat "$PIDFILE" 2>/dev/null || echo '?'))"
      exit 0
    fi
    [ -f "$BIN" ]   || { echo "缺少 $BIN，先编译 llama.cpp v1.1.1"; exit 1; }
    [ -f "$MODEL" ] || { echo "缺少模型 $MODEL"; exit 1; }

    print_cmd
    nohup "${CMD[@]}" >"$LOG" 2>&1 &
    echo "$!" >"$PIDFILE"
    echo "pid $(cat "$PIDFILE") 已后台启动，日志: $LOG"

    for _ in $(seq 1 120); do
      if curl -s --max-time 2 "http://127.0.0.1:$PORT/health" 2>/dev/null | grep -q ok; then
        echo "就绪: http://127.0.0.1:$PORT   (模型别名 $ALIAS, ctx=$CTX, reasoning=$REASONING)"
        echo "提示: 16GB 机器，它常驻约 13GB；不用时执行 ./run-qwen4.sh stop"
        exit 0
      fi
      sleep 2
    done
    echo "启动超时，查看 $LOG"; exit 1
    ;;
  stop)
    if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
      echo "实际执行的停止命令: kill $(cat "$PIDFILE")"
      kill "$(cat "$PIDFILE")"
      rm -f "$PIDFILE"
      echo "已停止"
    elif pgrep -f "llama-server.*--port $PORT" >/dev/null 2>&1; then
      echo "实际执行的停止命令: pkill -f 'llama-server.*--port $PORT'"
      pkill -f "llama-server.*--port $PORT"
      echo "已停止"
    else
      echo "没有在运行"
    fi
    ;;
  status)
    if curl -s --max-time 2 "http://127.0.0.1:$PORT/health" 2>/dev/null | grep -q ok; then
      echo "运行中: http://127.0.0.1:$PORT  (pid $(cat "$PIDFILE" 2>/dev/null || pgrep -f "llama-server.*--port $PORT" | head -1))"
    else
      echo "没有在运行"
    fi
    ;;
  *)
    echo "用法: $0 [start|show|stop|status]"; exit 1
    ;;
esac
```

5、学习知识: Qwen4为什么能跑在这么小显存、内存的机器上? Qwen4-35G- A3B到底吃多少内存?

它不是一个普通的 35B 模型，而是 35B 主体（内含 MTP 是独立 2B 不在 35B 里）+ 约 20.5B 逐层 n-gram 嵌入 ≈ 56B，每 token 只激活约 3.8B。关键点是：查词表是“查表”不是“算矩阵”，每生成一个 token 只翻十几行，所以可以放在 SSD 上按需 mmap 读取，不占常驻内存——这正是“18GB 内存就能跑”的来源。

官方档位表（RAM+VRAM，Mac 看统一内存）：

| **量化** | **所需总内存** | **说明** |
| --- | --- | --- |
| 1-bit | 10–11 GB | 质量掉太多，易循环 |
| 2-bit | 12–16 GB | 16GB 机器唯一现实档 |
| 3-bit | 17–19 GB | 新闻里说的“18GB + 20GB SSD engram” |
| 4-bit | 21–25 GB | 推荐 24GB Mac 用 UD-IQ4_XS |
| 6/8-bit | 29–41 GB | 拥有高贵显卡的朋友才配拥有 |

至于模型选型, 现在就很简单了, 我是直接让DSH扫描本地配置, 再根据官方量化表给我推荐的模型量化版本：

| 量化 | 下载大小 | 磁盘上非 engram 权重 | MoE 主体 | 质量（Top-1/准确率） | 结论 |
| --- | --- | --- | --- | --- | --- |
| UD-IQ1_S | 21.3 GB | 9.8 GB | 7.6 GB | 80.1% / 89.6% | 不建议，会循环 |
| **UD-IQ2_XXS** | **23.4 GB** | **11.9 GB** | 9.5 GB | 84.0% / 93.6% | **我感觉最稳的选择(mini4可用只有12G)** |
| **UD-IQ2_XS** | **24.5 GB** | **13.0 GB** | 10.4 GB | 85.4% / 93.8% | 官方推荐的最小可用档 |
| UD-Q2_K_XL | 27.7 GB | 16.2 GB | 13.4 GB | 89.0% / 94.8% | 大概率 内存OMM 拖死 |

(PS: 官方推荐UD-IQ4_XS, 这个需要最好32G以上的统一内存Mac)
