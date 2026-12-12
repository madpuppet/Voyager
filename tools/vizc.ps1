# Compiles a VIZC program with Voyager's folders and libraries. Takes vizcomp's arguments:
#   powershell -ExecutionPolicy Bypass -File tools\vizc.ps1 game.vc -o build\game.exe --debug --run
# SDL3.dll is put beside the program. The Vulkan SDK and SDL3 (SDL3_DIR, or ..\VizC\third_party\SDL3\lib\x64) are needed.
# vizcomp is the VizC repository's release build beside this one (..\VizC), or the file in VIZCOMP.
$repo = Split-Path $PSScriptRoot
$vizcomp = if ($env:VIZCOMP) { $env:VIZCOMP } else { "$repo\..\VizC\bin\x64\Release\vizcomp.exe" }
$vizclib = "$(Split-Path $vizcomp)\..\..\..\lib"          # for vulkan.vc
if (-not (Test-Path $vizcomp)) { Write-Host "vizcomp not found at $vizcomp; build VizC or set VIZCOMP"; exit 1 }
& "$PSScriptRoot\native.ps1"                # the engine's C code, when it has changed
if ($LASTEXITCODE -ne 0) { exit 1 }
$sdl = if ($env:SDL3_DIR) { $env:SDL3_DIR } else { "$repo\..\VizC\third_party\SDL3\lib\x64" }
if (-not (Test-Path "$sdl\SDL3.lib")) { Write-Host "SDL3.lib not found in $sdl; set SDL3_DIR to the folder with SDL3.lib and SDL3.dll"; exit 1 }
if (-not $env:VULKAN_SDK) { Write-Host "the Vulkan SDK isn't installed: VULKAN_SDK isn't set"; exit 1 }
$at = [array]::IndexOf($args, "-o")                    # SDL3.dll goes beside the program
if ($at -ge 0) {
    $folder = Split-Path $args[$at + 1]
    if (-not $folder) { $folder = "." }
    New-Item -ItemType Directory -Force $folder | Out-Null
    $dll = Get-Item "$folder\SDL3.dll" -ErrorAction SilentlyContinue
    if (-not $dll -or $dll.LastWriteTime -ne (Get-Item "$sdl\SDL3.dll").LastWriteTime) { Copy-Item "$sdl\SDL3.dll" $folder -Force }
}
$libraries = "$repo\build\native\voyager_native.lib", "-lucrt", "-L$sdl", "-lSDL3", "-L$env:VULKAN_SDK\Lib", "-lvulkan-1"
# ucrt: the C library's maths functions (sqrtf, sinf, ...). Other platforms have the same functions in libm.
& $vizcomp @args "-I$repo\engine" "-I$repo\engine\platform\windows" "-I$vizclib" @libraries
exit $LASTEXITCODE
