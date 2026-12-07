# v2 RustingStrata 启动脚本（Windows / PowerShell）
# 用途：与 llama.cpp 做 A/B。Strata 直接吃 Unsloth GGUF，传第一分片即可。
# 文档：https://github.com/RustingStudio/RustingStrata/blob/main/docs/USAGE.md
#
# 用法：
#   .\start-strata.ps1 -Profile strata-16k
#   .\start-strata.ps1 -Profile strata-32k
#   .\start-strata.ps1 -Profile strata-32k-mtp2
#   .\start-strata.ps1 -Profile strata-16k-vulkan
#
# 注意：
#   - CUDA 需要 NVRTC；已把 12.6 的 nvrtc DLL 放在 exe 同目录。
#   - 一张 8 GB 卡同一时刻只能跑一个引擎：起 Strata 前先停 llama-server。
#   - 首次 CUDA 启动会编译内核（约 15 s），之后走缓存。

param(
    [ValidateSet('strata-4k-vulkan','strata-16k','strata-32k','strata-16k-mtp2','strata-32k-mtp2','strata-16k-vulkan','strata-32k-vulkan','strata-16k-vulkan-mtp2','strata-32k-vulkan-mtp2','strata-64k-vulkan-mtp2')]
    [string]$Profile = 'strata-16k',
    [int]$Port = 8081
)

$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$Exe = Join-Path $Root 'engines\strata\rustingstrata-windows-x86_64.exe'
$Model = Join-Path $Root 'models\Qwen4-35B-A3B\UD-Q3_K_XL\Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf'
$LogDir = Join-Path $Root 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

foreach ($p in @($Exe, $Model)) { if (-not (Test-Path $p)) { throw "MISSING $p" } }

$common = @(
    'serve',
    '--gpu',
    '--model', $Model,
    '--alias', 'qwen4-35b-a3b-strata',
    '--addr', "127.0.0.1:$Port",
    '--parallel', '1',
    '--kv', 'q8',
    '--vram-margin', '384',
    '--chunk', '1024',
    '--cache-ram', '1024'
)

switch ($Profile) {
    'strata-16k'         { $args = $common + @('--ctx','16384') }
    'strata-32k'         { $args = $common + @('--ctx','32768') }
    'strata-16k-mtp2'    { $args = $common + @('--ctx','16384','--mtp','2') }
    'strata-32k-mtp2'    { $args = $common + @('--ctx','32768','--mtp','2') }
    'strata-16k-vulkan'  { $args = $common + @('--ctx','16384','--backend','vulkan') }
    'strata-32k-vulkan'  { $args = $common + @('--ctx','32768','--backend','vulkan') }
    'strata-4k-vulkan'   { $args = $common + @('--ctx','4096','--chunk','512','--cache-ram','512','--vram-margin','512','--backend','vulkan') }
    'strata-16k-vulkan-mtp2' { $args = $common + @('--ctx','16384','--mtp','2','--backend','vulkan') }
    'strata-32k-vulkan-mtp2' { $args = $common + @('--ctx','32768','--mtp','2','--backend','vulkan') }
    'strata-64k-vulkan-mtp2' { $args = $common + @('--ctx','65536','--mtp','2','--backend','vulkan') }
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$log = Join-Path $LogDir "strata-$Profile-$stamp.log"
$err = Join-Path $LogDir "strata-$Profile-$stamp.err.log"

Write-Host "[start] profile=$Profile port=$Port"
Write-Host "[log] $log"
$proc = Start-Process -FilePath $Exe -ArgumentList $args -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError $err
Write-Host "[pid] $($proc.Id)"
$proc.Id | Set-Content (Join-Path $LogDir 'strata.pid')
