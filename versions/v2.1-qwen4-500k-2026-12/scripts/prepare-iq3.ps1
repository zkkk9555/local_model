# prepare-iq3.ps1 - prepare the UD-IQ3_XXS route (already downloaded shard1 + hardlinked PLE shard2)
# and write a 512K q4_0 run config beside the IQ4 ones.
#   powershell -File prepare-iq3.ps1
$ErrorActionPreference = 'Stop'
$Root = 'C:\Project\local_model'
$Ctl = Join-Path $Root 'engines\strata-niko\control'
$Inst = Join-Path $Root 'engines\strata-niko\install'
$Base = 'E:\AI\123\Qwen4-35B-A3B'
$Gguf = Join-Path $Base 'UD-IQ3_XXS'
$Data = Join-Path $Base 'StrataData-IQ3'
$env:STRATA_COMPONENTS_DIR = Join-Path $Root 'engines\strata-niko\components'

Push-Location $Ctl
try {
    & .\bin\strata.cmd install --family qwen4-35b-a3b --model UD-IQ3_XXS `
        --gguf-dir $Gguf --data-dir $Data --context 32768 --kv int8 `
        --mtp off --vision yes --yes --no-start
} finally {
    Pop-Location
}

$pack = Join-Path $Data 'packs\qwen4-35b-a3b-ud-iq3_xxs'
$prep = Join-Path $Data 'models\qwen4-35b-a3b\prepared\UD-IQ3_XXS'
$trunk = Join-Path $prep 'trunk40-UD-IQ3_XXS.gguf'
$profile = Join-Path $prep 'expert-profile-40x256.bin'
foreach ($p in @($pack, $trunk, $profile)) {
    if (-not (Test-Path $p)) { throw "missing after setup: $p" }
}

$src = Get-ChildItem $Inst -Filter 'strata-qwen4-35b-a3b-ud-iq3*.json' |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $src) { throw 'setup wrote no IQ3 run config' }
$c = Get-Content $src.FullName -Raw | ConvertFrom-Json
$ple = Join-Path $Gguf 'Qwen4-35B-A3B-UD-IQ3_XXS-00002-of-00002.gguf'
$args = @(
    '--pack', $pack,
    '--native', $trunk,
    '--native-dense-gguf', $trunk,
    '--ple-gguf', $ple,
    '--ple-io', 'direct',
    '--expert-profile', $profile,
    '--expert-cache', 'auto',
    '--gpu', '0',
    '--prefill', 'auto',
    '--vram-reserve-mib', '384',
    '--resident-budget-gib', '14',
    '--kv', 'q4_0',
    '--kv-resident', '16384',
    '--vision',
    '--max-context', '524288'
)
$c.args = $args
$c.args_written = $args
$c.log = 'E:\AI\123\strata-qwen4-512k-iq3.log'
$c.mtp = $true
$c | Add-Member -NotePropertyName qwen4_mtp -NotePropertyValue (Join-Path $Base 'StrataData\mtp\rt-iq4nl-q4emb') -Force
$c | Add-Member -NotePropertyName qwen4_mtp_mode -NotePropertyValue 'on' -Force
$c | Add-Member -NotePropertyName qwen4_mtp_spec -NotePropertyValue 2 -Force
$dest = Join-Path $Inst 'strata-qwen4-512k-iq3.json'
$c | ConvertTo-Json -Depth 20 | Set-Content $dest -Encoding UTF8
"wrote $dest"
