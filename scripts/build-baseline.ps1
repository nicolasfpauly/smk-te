# Phase 1 only. Never accesses a physical device.
[CmdletBinding()]
param([string]$Toolchain = $env:FM1_PI32_TOOLCHAIN)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$pin = 'b2d6bcbcd724adb13bcf85e44cfa16bb2c8153a8'
$repo = 'https://github.com/m-vave/smk37_open.git'
$url = 'https://jl-update.oss-cn-shenzhen.aliyuncs.com/2.5.3.exe'
$upstream = Join-Path $root 'upstream'
$output = Join-Path $root 'out/baseline'
$diag = Join-Path $root 'out/diagnostics'
if ($env:OS -ne 'Windows_NT' -or -not [Environment]::Is64BitProcess) { throw 'Requires Windows x64 PowerShell.' }
if (Test-Path -LiteralPath $upstream) { throw 'Use a fresh checkout (upstream already exists).' }
if (Test-Path -LiteralPath $output) { throw 'Use a fresh checkout (output already exists).' }
New-Item -ItemType Directory -Force -Path $diag | Out-Null
function Run-Native([string]$Exe, [string[]]$Arguments) {
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Exe failed (exit $LASTEXITCODE)" }
}
function Hash-Lower([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
Run-Native 'git' @('-c','core.autocrlf=false','clone','--no-checkout',$repo,$upstream)
Run-Native 'git' @('-C',$upstream,'config','core.autocrlf','false')
Run-Native 'git' @('-C',$upstream,'checkout','--detach',$pin)
$actual = (& git -C $upstream rev-parse HEAD).Trim()
if ($LASTEXITCODE -ne 0 -or $actual -cne $pin) { throw 'Unexpected upstream revision.' }
$dirty = & git -C $upstream status --porcelain --untracked-files=all
if ($LASTEXITCODE -ne 0 -or $dirty) { throw 'Upstream must be pristine.' }
$manifest = Get-Content -LiteralPath (Join-Path $upstream 'sdk/manifest.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if ($manifest.external_toolchain.name -cne 'JieLi Windows 2.5.3 (PI32v2 clang 4.0.1 r3)') { throw 'Unexpected toolchain contract.' }
$entries = @($manifest.external_toolchain.files.PSObject.Properties)
if ($entries.Count -ne 22) { throw 'Unexpected toolchain manifest count.' }
function Test-Toolchain([string]$Candidate) {
    foreach ($entry in $entries) {
        $path = Join-Path $Candidate $entry.Name
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return $false }
        if ((Hash-Lower $path) -cne $entry.Value) { return $false }
    }
    return $true
}
if ([string]::IsNullOrWhiteSpace($Toolchain)) {
    $tempRoot = Join-Path ([IO.Path]::GetTempPath()) ('smk-te-jieli-' + [Guid]::NewGuid().ToString('N'))
    $installer = Join-Path $tempRoot 'jieli-2.5.3.exe'
    $extract = Join-Path $tempRoot 'extracted'
    New-Item -ItemType Directory -Force -Path $extract | Out-Null
    Run-Native 'curl.exe' @('--fail','--location','--retry','2','--connect-timeout','20','--max-time','300','--output',$installer,$url)
    "Installer SHA256 (diagnostic only): $(Hash-Lower $installer)" | Set-Content -LiteralPath (Join-Path $diag 'installer-sha256.txt')
    # Extract the Inno Setup payload without running the vendor installer.
    $extractorZip = Join-Path $tempRoot 'innoextract-1.9-windows.zip'
    $extractorDir = Join-Path $tempRoot 'innoextract'
    Run-Native 'curl.exe' @('--fail','--location','--retry','2','--connect-timeout','20','--max-time','120','--output',$extractorZip,'https://constexpr.org/innoextract/files/innoextract-1.9-windows.zip')
    Expand-Archive -LiteralPath $extractorZip -DestinationPath $extractorDir
    $extractor = Get-ChildItem -LiteralPath $extractorDir -Recurse -Filter 'innoextract.exe' -File | Select-Object -First 1
    if (!$extractor) { throw 'innoextract.exe missing from the official innoextract archive.' }
    Run-Native $extractor.FullName @('--extract','--output-dir',$extract,$installer)
    $matchingRoots = @()
    foreach ($clang in (Get-ChildItem -LiteralPath $extract -Recurse -Filter 'clang.exe' -File)) {
        $bin = $clang.Directory
        if ($bin.Name -ne 'bin') { continue }
        $candidate = $bin.Parent.FullName
        if (Test-Toolchain $candidate) { $matchingRoots += $candidate }
    }
    if ($matchingRoots.Count -eq 0) { throw 'No extracted toolchain matches all 22 SDK hashes.' }
    $Toolchain = $matchingRoots[0]
}
$Toolchain = [IO.Path]::GetFullPath($Toolchain)
if (!(Test-Toolchain $Toolchain)) { throw 'Toolchain does not match all 22 pinned SDK hashes.' }
Write-Host "Verified $($entries.Count) compiler files. Building pristine Elite OPEN V01."
$env:FM1_PI32_TOOLCHAIN = $Toolchain
Push-Location -LiteralPath $upstream
try { Run-Native 'powershell.exe' @('-NoProfile','-NonInteractive','-ExecutionPolicy','Bypass','-File',(Join-Path $upstream 'sdk/Build.ps1'),'-Model','elite','-FirmwareOnly','-Toolchain',$Toolchain) }
finally { Pop-Location }
$build = Join-Path $upstream 'build/elite'
$firmware = Join-Path $build 'generated/SMK37_ELITE_OPEN.fwsc'
$elf = Join-Path $build 'sdk.elf'
$reportPath = Join-Path $build 'firmware-report.json'
$packagePath = Join-Path $build 'package-report.json'
foreach ($f in @($firmware,$elf,$reportPath,$packagePath,(Join-Path $build 'build-identity.json'))) {
    if (!(Test-Path -LiteralPath $f -PathType Leaf) -or (Get-Item -LiteralPath $f).Length -eq 0) { throw "Missing output: $f" }
}
$r = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
$pkg = Get-Content -LiteralPath $packagePath -Raw | ConvertFrom-Json
if ($r.passed -ne $true -or $r.startup_entry_verified -ne $true -or $r.registration_tables_verified -ne $true -or $r.rtos_abi_verified -ne $true -or $r.audio_callbacks_in_sram -ne $true -or $r.runtime_heap_bytes -lt $r.minimum_runtime_heap_bytes) { throw 'Official firmware checks failed.' }
if ((Hash-Lower $elf) -cne $r.elf_sha256) { throw 'ELF report hash mismatch.' }
if ($pkg.fits -ne $true -or $pkg.flash_bytes -ne 1048576 -or $pkg.board_access -ne $false) { throw 'Official package checks failed.' }
$stock = Join-Path $upstream 'sdk/firmware/SMK37-Elite-V16.fwsc'
if ((Hash-Lower $firmware) -ceq (Hash-Lower $stock)) { throw 'Output is stock V16, not a newly built OPEN image.' }
New-Item -ItemType Directory -Path $output | Out-Null
foreach ($f in @($firmware,$elf,$reportPath,$packagePath,(Join-Path $build 'build-identity.json'))) { Copy-Item -LiteralPath $f -Destination $output }
Run-Native 'git' @('-C',$upstream,'archive','--format=zip','--prefix=smk37-open-v01/','-o',(Join-Path $output 'matching-upstream-source.zip'),$pin)
@{upstream=$repo; commit=$pin; model='elite'; phase='baseline-original'; firmware=$([IO.Path]::GetFileName($firmware)); firmware_sha256=(Hash-Lower $firmware); firmware_bytes=(Get-Item -LiteralPath $firmware).Length; hardware_validated=$false; overlay_applied=$false; toolchain=$manifest.external_toolchain.name; toolchain_files_verified=$entries.Count} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $output 'provenance.json') -Encoding UTF8
Get-ChildItem -LiteralPath $output -File | Sort-Object Name | ForEach-Object { "$(Hash-Lower $_.FullName)  $($_.Name)" } | Set-Content -LiteralPath (Join-Path $output 'SHA256SUMS.txt') -Encoding ASCII
Get-Content -LiteralPath (Join-Path $output 'provenance.json')
Write-Host 'PASS: pristine Elite firmware compiled, linked and packaged. Hardware NOT validated. Do not flash this diagnostic artifact.'
