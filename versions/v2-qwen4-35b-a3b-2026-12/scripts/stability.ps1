# v2 连续请求稳定性测试
# 目的：验证同一进程连续处理多个不同 prompt 时，不会从秒级恶化到分钟级。
# 用法： .\stability.ps1 -Port 8081 -ModelName qwen4-35b-a3b-strata -Count 20
# 结果写 reports/stability-<label>-<timestamp>.json

param(
    [int]$Port = 8081,
    [string]$ModelName = 'qwen4-35b-a3b-strata',
    [int]$Count = 20,
    [int]$MaxTokens = 64
)

$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$OutDir = Join-Path $Root 'versions\v2-qwen4-35b-a3b-2026-12\reports'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$prompts = @(
    '用一句话解释什么是量子纠缠。',
    '用三句话说明为什么天空是蓝色的。',
    '写一个 Python 函数，判断一个整数是否为素数。',
    '把“今天天气很好，我们出去散步吧”翻译成英文。',
    '解释一下什么是数据库索引，以及它为什么能加速查询。',
    '列出三种常见的排序算法，并各用一句话说明特点。',
    '用 100 字左右介绍光合作用。',
    '写一个 SQL 查询：从 users 表里找出最近 7 天注册的用户。',
    '解释 TCP 三次握手的过程。',
    '用一句话概括相对论的核心思想。',
    '给一个 8 岁小朋友解释什么是电流。',
    '写一段 50 字左右的产品文案，主题是“降噪耳机”。',
    '解释一下什么是缓存穿透，以及怎么避免。',
    '用 JSON 表示一本书的信息，包含 title、author、year 三个字段。',
    '说明一下 Git 中 merge 和 rebase 的区别。',
    '用三句话说明为什么需要单元测试。',
    '解释什么是过拟合，以及两种缓解方法。',
    '写一个正则表达式，匹配中国大陆手机号。',
    '用一句话解释什么是区块链。',
    '给出五个提高睡眠质量的小建议。',
    '解释一下什么是零拷贝技术。',
    '写一个 bash 命令，统计当前目录下文件的数量。',
    '用三句话说明什么是 MoE 模型。',
    '解释一下 HTTP 和 HTTPS 的主要区别。'
)

$url = "http://127.0.0.1:$Port/v1/chat/completions"
$rows = @()
$n = [math]::Min($Count, $prompts.Count)

for ($i = 0; $i -lt $n; $i++) {
    $body = @{
        model = $ModelName
        messages = @(@{ role = 'user'; content = $prompts[$i] })
        max_tokens = $MaxTokens
        temperature = 0
        reasoning_effort = 'none'
        stream = $false
    } | ConvertTo-Json -Depth 6 -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($body)

    $req = [System.Net.HttpWebRequest]::Create($url)
    $req.Method = 'POST'
    $req.ContentType = 'application/json; charset=utf-8'
    $req.Timeout = 600000
    $req.ReadWriteTimeout = 600000
    $req.Proxy = $null
    $rs = $req.GetRequestStream(); $rs.Write($bytes, 0, $bytes.Length); $rs.Close()

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $httpResp = $req.GetResponse()
    $reader = New-Object System.IO.StreamReader($httpResp.GetResponseStream(), [System.Text.Encoding]::UTF8)
    $resp = ($reader.ReadToEnd()) | ConvertFrom-Json
    $sw.Stop()
    $reader.Close(); $httpResp.Close()

    $t = $resp.timings
    $proc = Get-Process -Name llama-server,rustingstrata-windows-x86_64 -ErrorAction SilentlyContinue |
            Sort-Object WorkingSet64 -Descending | Select-Object -First 1
    $gpu = (& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits 2>$null | Select-Object -First 1)

    $row = [pscustomobject]@{
        i = $i + 1
        wall_ms = $sw.ElapsedMilliseconds
        prompt_n = $t.prompt_n
        prefill_tok_s = [math]::Round($t.prompt_per_second, 1)
        predicted_n = $t.predicted_n
        decode_tok_s = [math]::Round($t.predicted_per_second, 1)
        gpu_mib = [int]$gpu
        proc_ws_mib = if ($proc) { [int][math]::Round($proc.WorkingSet64 / 1MB) } else { 0 }
        prompt = $prompts[$i]
    }
    $rows += $row
    Write-Host ("[{0:D2}/{1}] wall={2}ms prefill={3} tok/s decode={4} tok/s gpu={5}MiB ws={6}MiB" -f $row.i, $n, $row.wall_ms, $row.prefill_tok_s, $row.decode_tok_s, $row.gpu_mib, $row.proc_ws_mib)
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$file = Join-Path $OutDir "stability-$ModelName-$stamp.json"
$rows | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $file -Encoding UTF8

$dec = $rows | Measure-Object decode_tok_s -Average -Minimum -Maximum
$wal = $rows | Measure-Object wall_ms -Average -Minimum -Maximum
Write-Host "`ndecode: avg=$([math]::Round($dec.Average,1)) min=$($dec.Minimum) max=$($dec.Maximum) tok/s"
Write-Host "wall:   avg=$([math]::Round($wal.Average,0)) min=$($wal.Minimum) max=$($wal.Maximum) ms"
Write-Host "[saved] $file"
