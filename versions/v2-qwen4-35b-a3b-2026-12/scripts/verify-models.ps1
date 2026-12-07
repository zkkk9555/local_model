# v2 模型完整性校验（Windows / PowerShell）
# 用法： .\verify-models.ps1
# 只校验，不下载；适合下载完成后单独复核。

$ErrorActionPreference = 'Stop'
$ModelDir = 'C:\Project\local_model\models\Qwen4-35B-A3B\UD-Q3_K_XL'
$Expected = @(
    [pscustomobject]@{
        Name = 'Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf'
        Size = 19360743520
        Sha  = '3ecae346a732f093669d01389afa4f2c3a2cf5cc0642a4fc58e4cc2733050967'
    },
    [pscustomobject]@{
        Name = 'Qwen4-35B-A3B-UD-Q3_K_XL-00002-of-00002.gguf'
        Size = 11520258240
        Sha  = '419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4'
    }
)

foreach ($f in $Expected) {
    $p = Join-Path $ModelDir $f.Name
    if (-not (Test-Path $p)) { throw "MISSING $($f.Name)" }
    $len = (Get-Item -LiteralPath $p).Length
    if ($len -ne $f.Size) { throw "SIZE MISMATCH $($f.Name) got=$len want=$($f.Size)" }
    Write-Host "[size ok] $($f.Name)"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $sha = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant()
    $sw.Stop()
    if ($sha -ne $f.Sha) { throw "SHA256 MISMATCH $($f.Name) got=$sha want=$($f.Sha)" }
    Write-Host ("[sha ok] {0} {1} ({2:N1}s)" -f $f.Name, $sha, $sw.Elapsed.TotalSeconds)
}
Write-Host "`n全部通过。"
