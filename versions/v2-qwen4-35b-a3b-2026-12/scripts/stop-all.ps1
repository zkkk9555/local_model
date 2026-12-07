# 停止本机 llama-server / Strata 进程
Get-Process -Name llama-server,llama-cli,rustingstrata,strata -ErrorAction SilentlyContinue |
    ForEach-Object { Write-Host "stop $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force }
Start-Sleep -Seconds 1
$g = (& nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits) -join ' '
Write-Host "gpu mem now: $g MiB"
