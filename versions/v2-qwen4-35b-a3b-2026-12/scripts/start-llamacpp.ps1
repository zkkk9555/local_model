# v2 llama.cpp 启动脚本（Windows / PowerShell）
# 依据：Qwen4-35B-A3B 本机选型调研 A19 / 90 附录，并在本机实测后固化。
#
# 用法：
#   .\start-llamacpp.ps1 -Profile q3-16k
#   .\start-llamacpp.ps1 -Profile q3-32k
#   .\start-llamacpp.ps1 -Profile q3-16k-mtp1
#   .\start-llamacpp.ps1 -Profile q3-32k-mtp1
#   .\start-llamacpp.ps1 -Profile q3-32k-q8kv
#   .\start-llamacpp.ps1 -Profile q3-16k-cpu   # 故障对照：不用 -ot PLE=CPU
#
# 约定：
#   - 只传第一分片，第二分片按文件名自动发现。
#   - -fa off 必须配 F16 KV；Q8 KV 必须 -fa on。
#   - --cpu-moe 与 --n-cpu-moe 40 二选一，不能同时写。
#   - --cache-ram 0 防止 host prompt cache 驱逐 mmap experts。

param(
    [ValidateSet('q3-16k','q3-32k','q3-64k','q3-16k-mtp1','q3-32k-mtp1','q3-32k-q8kv','q3-16k-cpu','q3-16k-cache2g','q3-32k-cache2g','q3-16k-cache3g','q3-32k-cache3g','q3-16k-mtp1-cache3g')]
    [string]$Profile = 'q3-16k',
    [int]$Port = 8080
)

$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$Exe = Join-Path $Root 'engines\llama.cpp\b13045\llama-b13045-bin-win-cuda-12.4-x64\llama-server.exe'
$Model = Join-Path $Root 'models\Qwen4-35B-A3B\UD-Q3_K_XL\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf'
$LogDir = Join-Path $Root 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

foreach ($p in @($Exe, $Model)) {
    if (-not (Test-Path $p)) { throw "MISSING $p" }
}

$common = @(
    '-m', $Model,
    '--alias', 'qwen4-35b-a3b',
    '--gpu-layers', '999',
    '-ot', 'per_layer_token_embd=CPU',
    '--load-mode', 'mmap',
    '--lazy-mode', 'on',
    '--fit', 'off',
    '--cache-ram', '0',
    '--parallel', '1',
    '--no-mmproj',
    '--host', '127.0.0.1',
    '--port', "$Port",
    '-lv', '4'
)

switch ($Profile) {
    'q3-16k' {
        $args = $common + @('--ctx-size','16384','--cpu-moe','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-32k' {
        $args = $common + @('--ctx-size','32768','--cpu-moe','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-64k' {
        $args = $common + @('--ctx-size','65536','--cpu-moe','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-16k-mtp1' {
        $args = $common + @('--ctx-size','16384','--n-cpu-moe','40','-fa','off','-ctk','f16','-ctv','f16','--spec-type','draft-mtp','--spec-draft-n-max','1')
    }
    'q3-32k-mtp1' {
        $args = $common + @('--ctx-size','32768','--n-cpu-moe','40','-fa','off','-ctk','f16','-ctv','f16','--spec-type','draft-mtp','--spec-draft-n-max','1')
    }
    'q3-32k-q8kv' {
        $args = $common + @('--ctx-size','32768','--cpu-moe','-fa','on','-ctk','q8_0','-ctv','q8_0','--spec-type','none')
    }
    'q3-16k-cpu' {
        # 对照档：不把 PLE / Engram 钉到 CPU，交给自动 fit，观察显存与速度差异
        $a = $common | Where-Object { $_ -ne '-ot' -and $_ -ne 'per_layer_token_embd=CPU' }
        $args = $a + @('--ctx-size','16384','--cpu-moe','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-16k-cache2g' {
        $args = $common + @('--ctx-size','16384','--cpu-moe','--moe-cache-mib','2048','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-32k-cache2g' {
        $args = $common + @('--ctx-size','32768','--cpu-moe','--moe-cache-mib','2048','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-16k-cache3g' {
        $args = $common + @('--ctx-size','16384','--cpu-moe','--moe-cache-mib','3072','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-32k-cache3g' {
        $args = $common + @('--ctx-size','32768','--cpu-moe','--moe-cache-mib','3072','-fa','off','-ctk','f16','-ctv','f16','--spec-type','none')
    }
    'q3-16k-mtp1-cache3g' {
        $args = $common + @('--ctx-size','16384','--n-cpu-moe','40','--moe-cache-mib','3072','-fa','off','-ctk','f16','-ctv','f16','--spec-type','draft-mtp','--spec-draft-n-max','1')
    }
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$log = Join-Path $LogDir "llama-$Profile-$stamp.log"
$err = Join-Path $LogDir "llama-$Profile-$stamp.err.log"

Write-Host "[start] profile=$Profile port=$Port"
Write-Host "[log] $log"
$proc = Start-Process -FilePath $Exe -ArgumentList $args -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError $err
Write-Host "[pid] $($proc.Id)"
$proc.Id | Set-Content (Join-Path $LogDir 'llama.pid')
