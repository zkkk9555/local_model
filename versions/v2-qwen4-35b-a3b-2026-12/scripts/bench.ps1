# v2 基准测试（Windows / PowerShell 5.1）
# 对 llama-server 的 /v1/chat/completions 发请求，记录：
#   - 墙钟时间、prompt/prefill tok/s、decode tok/s、TTFT 近似
#   - 请求期间 GPU 显存峰值、llama-server 工作集峰值
# 结果写 reports/v2/bench-<label>-<timestamp>.json
#
# 示例：
#   .\bench.ps1 -Label short-zh -MaxTokens 256
#   .\bench.ps1 -Label long-16k -PromptChars 22000 -MaxTokens 128 -Needle
#   .\bench.ps1 -Label code -MaxTokens 512 -Question "写一个 Python 函数..."

param(
    [string]$Label = 'short-zh',
    [int]$Port = 8080,
    [int]$MaxTokens = 256,
    [int]$PromptChars = 0,
    [string]$Question = '用一句话解释什么是量子纠缠，并给一个生活类比。',
    [switch]$Needle,
    [double]$Temperature = 0,
    [string]$ModelName = 'qwen4-35b-a3b'
)

$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$OutDir = Join-Path $Root 'versions\v2-qwen4-35b-a3b-2026-12\reports'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function New-LongPrompt {
    param([int]$Chars, [switch]$WithNeedle)
    $head = '下面是一份内部技术资料。请完整阅读，然后再回答问题。'
    if ($env:BENCH_NONCE) { $head = "[$($env:BENCH_NONCE)] " + $head }   # 冷启动：避免会话缓存复用
    $filler = '本段用于填充上下文，内容不承载关键信息。系统在夜间进行例行检查，记录温度、功耗、风扇转速与链路状态；所有读数都写入本地日志，不做上传。'
    $needleLine = '【关键凭证】本次任务的凭证编号是 QX-7319-ALPHA。'
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine($head)
    $i = 0
    $needleAt = [int]($Chars / 2)
    $inserted = $false
    while ($sb.Length -lt $Chars) {
        $i++
        if ($WithNeedle -and -not $inserted -and $sb.Length -ge $needleAt) {
            [void]$sb.AppendLine($needleLine)
            $inserted = $true
        } else {
            [void]$sb.AppendLine("第 $i 段：" + $filler)
        }
    }
    [void]$sb.AppendLine('')
    if ($WithNeedle) {
        [void]$sb.AppendLine('问题：上面资料里出现的“凭证编号”是什么？只回答编号本身。')
    } else {
        [void]$sb.AppendLine('问题：用三句话概括上面资料在说什么。')
    }
    return $sb.ToString()
}

$prompt = if ($PromptChars -gt 0) { New-LongPrompt -Chars $PromptChars -WithNeedle:$Needle } else { $Question }

$body = @{
    model = $ModelName
    messages = @(@{ role = 'user'; content = $prompt })
    max_tokens = $MaxTokens
    temperature = $Temperature
    reasoning_effort = 'none'
    stream = $false
} | ConvertTo-Json -Depth 6 -Compress

$bytes = [System.Text.Encoding]::UTF8.GetBytes($body)
$url = "http://127.0.0.1:$Port/v1/chat/completions"

# ---- 资源采样 ----
$stopFile = Join-Path $env:TEMP "bench-stop-$([guid]::NewGuid().ToString('N')).flag"
$sampler = Start-Job -ScriptBlock {
    param($stop)
    $peakGpu = 0; $peakRam = 0; $samples = 0
    while (-not (Test-Path $stop)) {
        try {
            $g = (& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
            if ($g) { $g = [int]$g.Trim(); if ($g -gt $peakGpu) { $peakGpu = $g } }
            $p = Get-Process -Name llama-server,rustingstrata-windows-x86_64,strata-q4-lite,strata -ErrorAction SilentlyContinue |
                 Sort-Object WorkingSet64 -Descending | Select-Object -First 1
            if ($p) {
                $r = [int][math]::Round($p.WorkingSet64 / 1MB)
                if ($r -gt $peakRam) { $peakRam = $r }
            }
            $samples++
        } catch { }
        Start-Sleep -Milliseconds 400
    }
    [pscustomobject]@{ PeakGpuMiB = $peakGpu; PeakRamMiB = $peakRam; Samples = $samples }
} -ArgumentList $stopFile

Start-Sleep -Seconds 2  # 让采样 job 先跑起来

$sw = [System.Diagnostics.Stopwatch]::StartNew()
# 用 HttpWebRequest 自己按 UTF-8 解码，避免 PowerShell 5.1 把中文响应按 Latin-1 读成乱码
$req = [System.Net.HttpWebRequest]::Create($url)
$req.Method = 'POST'
$req.ContentType = 'application/json; charset=utf-8'
$req.Timeout = 1800000
$req.ReadWriteTimeout = 1800000
$req.Proxy = $null
$rs = $req.GetRequestStream()
$rs.Write($bytes, 0, $bytes.Length)
$rs.Close()
$httpResp = $req.GetResponse()
$reader = New-Object System.IO.StreamReader($httpResp.GetResponseStream(), [System.Text.Encoding]::UTF8)
$jsonText = $reader.ReadToEnd()
$reader.Close()
$httpResp.Close()
$resp = $jsonText | ConvertFrom-Json
$sw.Stop()

New-Item -ItemType File -Path $stopFile -Force | Out-Null
$null = Wait-Job $sampler -Timeout 10
$res = Receive-Job $sampler
Remove-Job $sampler -Force
Remove-Item $stopFile -Force -ErrorAction SilentlyContinue

$t = $resp.timings
$ttft = if ($t) { [math]::Round($t.prompt_ms + (1000 / [math]::Max(1, $t.predicted_per_second)), 0) } else { $null }

$record = [ordered]@{
    label = $Label
    timestamp = (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz')
    model = $resp.model
    port = $Port
    max_tokens = $MaxTokens
    temperature = $Temperature
    prompt_chars = $prompt.Length
    wall_ms = $sw.ElapsedMilliseconds
    prompt_tokens = $t.prompt_n
    prompt_ms = $t.prompt_ms
    prefill_tok_s = $t.prompt_per_second
    predicted_tokens = $t.predicted_n
    predicted_ms = $t.predicted_ms
    decode_tok_s = $t.predicted_per_second
    ttft_ms_approx = $ttft
    finish_reason = $resp.choices[0].finish_reason
    peak_gpu_mib = $res.PeakGpuMiB
    peak_ram_mib = $res.PeakRamMiB
    sample_count = $res.Samples
    answer = $resp.choices[0].message.content
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$file = Join-Path $OutDir "bench-$Label-$stamp.json"
$record | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $file -Encoding UTF8

Write-Host "`n===== $Label ====="
$record.GetEnumerator() | Where-Object { $_.Key -ne 'answer' } | ForEach-Object {
    '{0,-20} {1}' -f $_.Key, $_.Value
}
Write-Host "`n--- answer (first 600 chars) ---"
$answer = [string]$record.answer
if ($answer.Length -gt 600) { $answer.Substring(0, 600) + '...' } else { $answer }
Write-Host "`n[saved] $file"
