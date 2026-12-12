# Remakes tests\run\maths_vahl.expected from Vahl's own C++ source: compiles its maths files, unchanged, into
# maths_reference.cpp and saves what it prints. Only needed when maths_reference.cpp changes; Vahl is only read.
#   powershell -ExecutionPolicy Bypass -File tests\vahl\make_reference.ps1 [-Vahl C:\Projects\Vahl]
param([string]$Vahl = "$PSScriptRoot\..\..\..\Vahl", [string]$Clang = $env:VIZC_CLANG)
$ErrorActionPreference = "Stop"
if (-not $Clang) {
    $vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -prerelease -property installationPath
    $Clang = "$vs\VC\Tools\Llvm\x64\bin\clang.exe"
}
$build = "$PSScriptRoot\..\..\build\vahl"
New-Item -ItemType Directory -Force $build | Out-Null
$source = "$Vahl\source"
# The .cpp files without their includes: maths_reference.cpp has what they need from them.
foreach ($name in "VMath", "MathUtils") {
    (Get-Content "$source\$name.cpp") -notmatch '^\s*#include' | Set-Content "$build\$($name.ToLower())_body.inc"
}
# The random number functions are the end of Vahl.cpp, from their table on.
$text = Get-Content "$source\Vahl.cpp" -Raw
$text.Substring($text.IndexOf("static u32 rndTable")) | Set-Content "$build\vahl_random.inc"
& $Clang -std=c++20 -O2 -w "-I$source" "-I$build" "$PSScriptRoot\maths_reference.cpp" -o "$build\maths_reference.exe"
if ($LASTEXITCODE -ne 0) { exit 1 }
$lines = & "$build\maths_reference.exe"
[System.IO.File]::WriteAllText("$PSScriptRoot\..\run\maths_vahl.expected", ($lines -join "`n") + "`n")
Write-Host "$($lines.Count) lines written to tests\run\maths_vahl.expected"
