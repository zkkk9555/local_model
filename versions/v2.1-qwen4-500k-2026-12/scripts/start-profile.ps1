# start-profile.ps1 - 启动一个 v2.1 Qwen4 档位并等到 /v1/models 就绪。
#
#   powershell -File start-profile.ps1 -Profile 512k-iq4 -Restart
#   powershell -File start-profile.ps1 -Profile 32k
#   powershell -File start-profile.ps1 -Config <任意 config.json> -Port 8081
#   powershell -File start-profile.ps1 -Profile 512k-iq4 -DataRoot 'D:\AI\Qwen4-35B-A3B'
#
# 配置查找顺序（克隆后 install\ 不存在也能跑）：
#   1. engines\strata-niko\install\<setup 写的活动配置>   ← 本机实测用的就是这份
#   2. versions\v2.1-qwen4-500k-2026-12\configs\<入库快照>
param(
    [ValidateSet('32k', '128k', '256k', '512k-iq4', '512k-iq3')]
    [string]$Profile = '256k',
    [string]$Config = '',
    [int]$Port = 8080,
    [string]$DataRoot = '',   # 权重根目录；给了就把配置里的 E:\AI\123\Qwen4-35B-A3B 换掉
    [switch]$Restart
)
$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$Ctl = Join-Path $Root 'engines\strata-niko\control'
$Inst = Join-Path $Root 'engines\strata-niko\install'
$Snap = Join-Path $Root 'versions\v2.1-qwen4-500k-2026-12\configs'

# setup 写的活动配置 <-> 入库快照
$Map = @{
    '32k'      = @('strata-qwen4-32k.json',                 '32k.json')
    '128k'     = @('strata-qwen4-128k-pcie0.json',          '128k-pcie0.json')
    '256k'     = @('strata-qwen4-35b-a3b-ud-iq4_xs.json',   '256k.json')
    '512k-iq4' = @('strata-qwen4-512k-iq4.json',            '512k-iq4-fast.json')
    '512k-iq3' = @('strata-qwen4-512k-iq3.json',            '512k-iq3-negative.json')
}

if ($Config) {
    $cfg = (Resolve-Path $Config).Path
} else {
    $a, $b = $Map[$Profile]
    $cfg = $null
    foreach ($c in @((Join-Path $Inst $a), (Join-Path $Snap $b))) {
        if (Test-Path $c) { $cfg = (Resolve-Path $c).Path; break }
    }
    if (-not $cfg) {
        throw "找不到 $Profile 的配置：试过 $Inst\$a 与 $Snap\$b。请先按 REBUILD.md §3 生成，或用 -Config 指定。"
    }
}

# 数据根目录替换（可选）：配置里硬编码 E:\AI\123\Qwen4-35B-A3B
if ($DataRoot) {
    $raw = Get-Content $cfg -Raw
    $patched = $raw -replace [regex]::Escape('E:\AI\123\Qwen4-35B-A3B'), ($DataRoot -replace '\\', '\\')
    $cfg = Join-Path $env:TEMP ('strata-cfg-' + [guid]::NewGuid().ToString('N') + '.json')
    [System.IO.File]::WriteAllText($cfg, $patched, (New-Object System.Text.UTF8Encoding($false)))
    "DATA-ROOT   $DataRoot -> $cfg"
}

$log = Join-Path $Root ('logs\strata-' + $Profile + '.log')
New-Item -ItemType Directory -Force -Path (Join-Path $Root 'logs') | Out-Null

if ($Restart) {
    Get-Process strata, strata-q4-lite, strata-vision -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process python -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -like '*strata-niko*' } | Stop-Process -Force
    Start-Sleep -Seconds 5
}

$env:STRATA_COMPONENTS_DIR = Join-Path $Root 'engines\strata-niko\components'
"CONFIG      $cfg"
Start-Process (Join-Path $Ctl 'python\python.exe') `
    -ArgumentList @((Join-Path $Ctl 'serve\server.py'), '--engine', 'strata', '--config', $cfg, '--port', "$Port") `
    -WorkingDirectory $Ctl -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden

for ($i = 0; $i -lt 150; $i++) {
    Start-Sleep -Seconds 2
    try {
        $r = Invoke-RestMethod "http://127.0.0.1:$Port/v1/models" -TimeoutSec 5
        if ($r.data.Count -gt 0) {
            $m = Invoke-RestMethod "http://127.0.0.1:$Port/metrics" -TimeoutSec 5
            "READY profile=$Profile model=$($r.data[0].id) ctx=$($r.data[0].max_model_len)"
            $m.engine | Select-Object expert_slots, expert_cache_mib, vram_free_mib, prefill_cap, spec, mtp_max, drafting | Format-List
            exit 0
        }
    } catch { }
}
"NOT READY after 300s; see $log and $log.err"
Get-Content $log -Tail 20 -ErrorAction SilentlyContinue
exit 1
