# download-models.ps1 - v2.1 所需权重的唯一公开来源（ModelScope），带 SHA256 校验
#
#   powershell -File download-models.ps1
#   powershell -File download-models.ps1 -DataRoot 'D:\AI\Qwen4-35B-A3B'
#   powershell -File download-models.ps1 -SkipMmproj    # 不要视觉编码器
#
# 为什么必须用 ModelScope 这一套：HF 上同名 shard1 大小相同但 SHA256 不同（9ac1d6d2...），
# 两端混拼必失败。详见仓库根 REBUILD.md 第 2 节。
param(
    [string]$DataRoot = 'E:\AI\123\Qwen4-35B-A3B',
    [switch]$SkipMmproj
)
$ErrorActionPreference = 'Stop'

$Base = 'https://www.modelscope.cn/models/unsloth/Qwen4-35B-A3B-GGUF/resolve/master/'
$Files = @(
    @{ rel = "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
       out = "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
       size = 20516282464;
       sha  = "513d029c8c267ee07c9d6742dd9958629bb73d4046604524ce3a6734b813120c" },
    @{ rel = "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf";
       out = "UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf";
       size = 11520258240;
       sha  = "419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4" },
    @{ rel = "mmproj-BF16.gguf";
       out = "UD-IQ4_XS/mmproj-BF16.gguf";
       size = 902822144;
       sha  = "db3ccef727493272bd338ca87a3e186caaf5fe442118de1c561f7e07ac15a70e" },
    @{ rel = "MTP/mtp-Qwen4-35B-A3B-Q8_0.gguf";
       out = "StrataData/mtp/mtp-Qwen4-35B-A3B-Q8_0.gguf";
       size = 2006805984;
       sha  = "397b01d27efe1fc0f3f53bafb33f9d4f065cb1c22d7e4b5d042823e03b571f89" }
)

Write-Output "目标目录: $DataRoot"
foreach ($f in $Files) {
    if ($SkipMmproj -and $f.rel -like "*mmproj*") { Write-Output ("跳过  " + $f.out); continue }
    $dst = Join-Path $DataRoot $f.out
    $dir = Split-Path $dst -Parent
    New-Item -ItemType Directory -Force -Path $dir | Out-Null

    if (Test-Path $dst) {
        $len = (Get-Item $dst).Length
        if ($len -eq $f.size) {
            $h = (Get-FileHash $dst -Algorithm SHA256).Hash.ToLower()
            if ($h -eq $f.sha) { Write-Output ("已存在且校验通过  " + $f.out); continue }
            Write-Output ("已存在但哈希不符，重新下载  " + $f.out + "  实际=" + $h)
        }
        else { Write-Output ("已存在但字节数不符(" + $len + "/" + $f.size + ")，续传  " + $f.out) }
    }

    $url = $Base + $f.rel
    Write-Output ("下载  " + $f.out + "  (" + [math]::Round($f.size / 1GB, 2) + " GB) ...")
    & curl.exe -L -C - --retry 5 --retry-delay 5 --connect-timeout 20 -o $dst $url
    if ($LASTEXITCODE -ne 0) { throw ("下载失败: " + $url + " (exit " + $LASTEXITCODE + ")") }

    $len = (Get-Item $dst).Length
    if ($len -ne $f.size) { throw ("字节数不符: " + $f.out + " 得到 " + $len + " 期望 " + $f.size) }
    $h = (Get-FileHash $dst -Algorithm SHA256).Hash.ToLower()
    if ($h -ne $f.sha) { throw ("SHA256 不符: " + $f.out + " 得到 " + $h + " 期望 " + $f.sha) }
    Write-Output ("校验通过  " + $f.out)
}

Write-Output ""
Write-Output "全部完成。下一步按 REBUILD.md 第 3-5 节生成 pack / prepared / MTP，再启动。"