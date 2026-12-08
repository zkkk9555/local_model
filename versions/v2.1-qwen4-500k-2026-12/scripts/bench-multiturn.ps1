# bench-multiturn.ps1 - 验证 500K 档"第二轮能不能复用上下文"（多轮可用性）
#   第一轮：长 prompt + 一个问题；第二轮：同一会话追问，看 prompt 复用与 TTFT 是否回落。
#
#   powershell -File bench-multiturn.ps1 -PromptChars 477000 -Label mt-512k
param(
    [string]$Label = 'multiturn',
    [int]$Port = 8080,
    [int]$PromptChars = 477000,
    [int]$MaxTokens = 48,
    [string]$ModelName = 'qwen4-35b-a3b'
)
$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$OutDir = Join-Path $Root 'versions\v2.1-qwen4-500k-2026-12\reports'
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function New-LongPrompt([int]$Chars, [string]$nonce) {
    $head = "[$nonce] 下面是一份内部技术资料。请完整阅读，然后再回答问题。"
    $filler = '本段用于填充上下文，内容不承载关键信息。系统在夜间进行例行检查，记录温度、功耗、风扇转速与链路状态；所有读数都写入本地日志，不做上传。'
    $needle = '【关键凭证】本次任务的凭证编号是 QX-7319-ALPHA。'
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine($head)
    $i = 0; $at = [int]($Chars / 2); $done = $false
    while ($sb.Length -lt $Chars) {
        $i++
        if (-not $done -and $sb.Length -ge $at) { [void]$sb.AppendLine($needle); $done = $true }
        else { [void]$sb.AppendLine("第 $i 段：" + $filler) }
    }
    [void]$sb.AppendLine("")
    [void]$sb.AppendLine('问题：上面资料里出现的凭证编号是什么？只回答编号本身。')
    return $sb.ToString()
}

function Invoke-Turn($messages, [int]$maxTokens) {
    $body = @{ model = $ModelName; messages = $messages; max_tokens = $maxTokens;
               temperature = 0; reasoning_effort = 'none'; stream = $false } | ConvertTo-Json -Depth 8 -Compress
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $resp = Invoke-RestMethod "http://127.0.0.1:$Port/v1/chat/completions" -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 1800
    $sw.Stop()
    $t = $resp.timings
    [pscustomobject]@{
        wall_s        = [math]::Round($sw.Elapsed.TotalSeconds, 1)
        prompt_tokens = $t.prompt_n
        prompt_tok_s  = if ($t.prompt_ms) { [math]::Round(1000 * $t.prompt_n / $t.prompt_ms, 1) } else { 0 }
        decode_tok_s  = if ($t.predicted_ms) { [math]::Round(1000 * $t.predicted_n / $t.predicted_ms, 1) } else { 0 }
        predicted     = $t.predicted_n
        answer        = $resp.choices[0].message.content
    }
}

$nonce = [guid]::NewGuid().ToString('N')
$prompt = New-LongPrompt -Chars $PromptChars -nonce $nonce
$conv = @(@{ role = 'user'; content = $prompt })
Write-Output "--- turn 1 (cold / first pass) ---"
$t1 = Invoke-Turn $conv $MaxTokens
$t1 | Format-List

$conv += @{ role = 'assistant'; content = $t1.answer }
$conv += @{ role = 'user'; content = '再确认一次：同一份资料里的凭证编号是什么？只回答编号本身。' }
Write-Output "--- turn 2 (same conversation, should reuse context) ---"
$t2 = Invoke-Turn $conv $MaxTokens
$t2 | Format-List

$speedup = 0
if ($t1.prompt_tok_s -gt 0 -and $t2.prompt_tok_s -gt 0) { $speedup = [math]::Round($t2.prompt_tok_s / $t1.prompt_tok_s, 2) }
$report = [pscustomobject]@{
    label = $Label; timestamp = (Get-Date).ToString("o"); nonce = $nonce
    prompt_chars = $PromptChars; model = $ModelName; port = $Port
    turn1 = $t1; turn2 = $t2; turn2_prompt_speedup = $speedup
}
$path = Join-Path $OutDir ('bench-' + $Label + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
($report | ConvertTo-Json -Depth 8) | Set-Content -Encoding UTF8 $path
Write-Output ""
Write-Output "[saved] $path"
Write-Output ("turn2/turn1 prompt 速度比 = " + $speedup + "（>1 说明复用了上下文）")