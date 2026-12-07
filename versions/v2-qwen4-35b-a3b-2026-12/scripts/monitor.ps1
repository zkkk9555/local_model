# v2 资源监控（Windows / PowerShell）
# 用法： .\monitor.ps1 -Seconds 60
# 每 500 ms 采样一次 GPU 显存、GPU 利用率、系统可用内存、llama-server 工作集。

param(
    [int]$Seconds = 60,
    [string]$OutFile = 'C:\Project\local_model\versions\v2-qwen4-35b-a3b-2026-12\reports\monitor.csv'
)

$Root = 'C:\Project\local_model'
New-Item -ItemType Directory -Force -Path (Split-Path $OutFile) | Out-Null
$rows = @()
$end = (Get-Date).AddSeconds($Seconds)

while ((Get-Date) -lt $end) {
    $g = (& nvidia-smi --query-gpu=memory.used,utilization.gpu,temperature.gpu,power.draw --format=csv,noheader,nounits 2>$null) -join ','
    $parts = $g -split ',\s*'
    $os = Get-CimInstance Win32_OperatingSystem
    $proc = Get-Process -Name llama-server,rustingstrata-windows-x86_64 -ErrorAction SilentlyContinue |
            Sort-Object WorkingSet64 -Descending | Select-Object -First 1
    $rows += [pscustomobject]@{
        time = (Get-Date -Format 'HH:mm:ss.fff')
        gpu_mib = $parts[0]
        gpu_util = $parts[1]
        gpu_c = $parts[2]
        gpu_w = $parts[3]
        free_ram_mib = [int][math]::Round($os.FreePhysicalMemory / 1KB)
        llama_ws_mib = if ($proc) { [int][math]::Round($proc.WorkingSet64 / 1MB) } else { 0 }
    }
    Start-Sleep -Milliseconds 500
}

$rows | Export-Csv -LiteralPath $OutFile -NoTypeInformation -Encoding UTF8
$rows | Measure-Object gpu_mib -Maximum | ForEach-Object { "peak gpu = $($_.Maximum) MiB" }
$rows | Measure-Object llama_ws_mib -Maximum | ForEach-Object { "peak llama ws = $($_.Maximum) MiB" }
$rows | Measure-Object free_ram_mib -Minimum | ForEach-Object { "min free ram = $($_.Minimum) MiB" }
Write-Host "[saved] $OutFile"
