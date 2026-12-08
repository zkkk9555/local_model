# start-profile.ps1 - start a v2.1 Qwen4 profile and wait until /v1/models is ready.
#   powershell -File start-profile.ps1 -Profile 256k
#   powershell -File start-profile.ps1 -Profile 512k-iq4 -Restart
param(
    [ValidateSet('32k', '128k', '256k', '512k-iq4', '512k-iq3')]
    [string]$Profile = '256k',
    [int]$Port = 8080,
    [switch]$Restart
)
$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$Ctl = Join-Path $Root 'engines\strata-niko\control'
$Configs = @{
    '32k'      = Join-Path $Root 'engines\strata-niko\install\strata-qwen4-32k.json'
    '128k'     = Join-Path $Root 'engines\strata-niko\install\strata-qwen4-128k-pcie0.json'
    '256k'     = Join-Path $Root 'engines\strata-niko\install\strata-qwen4-35b-a3b-ud-iq4_xs.json'
    '512k-iq4' = Join-Path $Root 'engines\strata-niko\install\strata-qwen4-512k-iq4.json'
    '512k-iq3' = Join-Path $Root 'engines\strata-niko\install\strata-qwen4-512k-iq3.json'
}
$Logs = @{
    '32k'      = Join-Path $Root 'logs\strata-32k.log'
    '128k'     = Join-Path $Root 'logs\strata-128k.log'
    '256k'     = Join-Path $Root 'logs\strata-256k.log'
    '512k-iq4' = Join-Path $Root 'logs\strata-512k-iq4.log'
    '512k-iq3' = Join-Path $Root 'logs\strata-512k-iq3.log'
}
$cfg = $Configs[$Profile]
if (-not (Test-Path $cfg)) { throw "config not found: $cfg" }
if ($Restart) {
    Get-Process strata, strata-vision -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process python -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -like '*strata-niko*' } | Stop-Process -Force
    Start-Sleep -Seconds 3
}
$env:STRATA_COMPONENTS_DIR = Join-Path $Root 'engines\strata-niko\components'
$log = $Logs[$Profile]
Start-Process (Join-Path $Ctl 'python\python.exe') `
    -ArgumentList @((Join-Path $Ctl 'serve\server.py'), '--engine', 'strata', '--config', $cfg, '--port', "$Port") `
    -WorkingDirectory $Ctl -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden
for ($i = 0; $i -lt 90; $i++) {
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
"NOT READY after 180s; see $log and $log.err"
Get-Content $log -Tail 20 -ErrorAction SilentlyContinue
exit 1
