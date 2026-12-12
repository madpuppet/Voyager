# Compiles a VIZC program with Voyager's folders and libraries. Takes vizcomp's arguments:
#   powershell -ExecutionPolicy Bypass -File tools\vizc.ps1 game.vc -o build\game.exe --debug --run
# vizcomp is the VizC repository's release build beside this one (..\VizC), or the file in VIZCOMP.
$repo = Split-Path $PSScriptRoot
$vizcomp = if ($env:VIZCOMP) { $env:VIZCOMP } else { "$repo\..\VizC\bin\x64\Release\vizcomp.exe" }
if (-not (Test-Path $vizcomp)) { Write-Host "vizcomp not found at $vizcomp; build VizC or set VIZCOMP"; exit 1 }
& "$PSScriptRoot\native.ps1"                # the engine's C code, when it has changed
if ($LASTEXITCODE -ne 0) { exit 1 }
# ucrt: the C library's maths functions (sqrtf, sinf, ...). Other platforms have the same functions in libm.
& $vizcomp @args "-I$repo\engine" "-I$repo\engine\platform\windows" "$repo\build\native\voyager_native.lib" -lucrt
exit $LASTEXITCODE
