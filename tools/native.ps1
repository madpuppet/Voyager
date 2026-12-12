# Builds build\native\voyager_native.lib, the C code the engine uses (native\), if it's missing or older than its source.
# tools\vizc.ps1 runs this before every build. Clang is the one VizC uses: VIZC_CLANG, or Visual Studio's.
$ErrorActionPreference = "Stop"
$repo = Split-Path $PSScriptRoot
$out = "$repo\build\native"
$lib = "$out\voyager_native.lib"
$newest = (Get-ChildItem "$repo\native" -Recurse -File | Measure-Object LastWriteTime -Maximum).Maximum
if ((Test-Path $lib) -and (Get-Item $lib).LastWriteTime -ge $newest) { exit 0 }

$clang = $env:VIZC_CLANG
if (-not $clang) {
    $vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -prerelease -property installationPath
    $clang = "$vs\VC\Tools\Llvm\x64\bin\clang.exe"
}
New-Item -ItemType Directory -Force $out | Out-Null
$objects = @()
foreach ($file in Get-ChildItem "$repo\native" -Recurse -Filter *.c) {
    $obj = "$out\$($file.BaseName).obj"
    & $clang -O2 -w -DNO_GZIP -c $file.FullName -o $obj
    if ($LASTEXITCODE -ne 0) { exit 1 }
    $objects += $obj
}
& "$(Split-Path $clang)\llvm-lib.exe" /nologo "/out:$lib" $objects
if ($LASTEXITCODE -ne 0) { exit 1 }
Write-Host "built $lib"
