# v2 模型下载与校验（Windows / PowerShell）
# 用法： powershell -ExecutionPolicy Bypass -File .\download-models.ps1
# 说明：整套使用 ModelScope 的同一份文件，不与 HuggingFace 分片混拼。
#       ModelScope 第一分片与 HF 同名同大小但 SHA256 不同（已实测确认），混拼会校验失败。

$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$ModelDir = Join-Path $Root 'models\Qwen4-35B-A3B\UD-Q3_K_XL'
New-Item -ItemType Directory -Force -Path $ModelDir | Out-Null

$Base = 'https://www.modelscope.cn/models/unsloth/Qwen4-35B-A3B-GGUF/resolve/master/UD-Q3_K_XL'
$Files = @(
    [pscustomobject]@{
        Name = 'Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf'
        Url  = "$Base/Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf"
        Size = 19360743520
        Sha  = '3ecae346a732f093669d01389afa4f2c3a2cf5cc0642a4fc58e4cc2733050967'
    },
    [pscustomobject]@{
        Name = 'Qwen4-35B-A3B-UD-Q3_K_XL-00002-of-00002.gguf'
        Url  = "$Base/Qwen4-35B-A3B-UD-Q3_K_XL-00002-of-00002.gguf"
        Size = 11520258240
        Sha  = '419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4'
    }
)

foreach ($f in $Files) {
    $out = Join-Path $ModelDir $f.Name
    if ((Test-Path $out) -and ((Get-Item $out).Length -eq $f.Size)) {
        Write-Host "[skip] $($f.Name) 已是完整大小"
    } else {
        Write-Host "[down] $($f.Name)"
        # -C - 断点续传；--retry 处理短暂断流
        & curl.exe -L -C - --retry 50 --retry-all-errors --retry-delay 3 `
            --speed-limit 1024 --speed-time 60 -A 'Mozilla/5.0' -o $out $f.Url
    }
}

Write-Host "`n[verify] 字节数 + SHA256"
foreach ($f in $Files) {
    $out = Join-Path $ModelDir $f.Name
    if (-not (Test-Path $out)) { throw "MISSING $($f.Name)" }
    $len = (Get-Item $out).Length
    if ($len -ne $f.Size) { throw "SIZE MISMATCH $($f.Name) got=$len want=$($f.Size)" }
    $sha = (Get-FileHash -LiteralPath $out -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($sha -ne $f.Sha) { throw "SHA256 MISMATCH $($f.Name) got=$sha" }
    Write-Host "[ok] $($f.Name) $sha"
}
Write-Host "`n全部通过。"
