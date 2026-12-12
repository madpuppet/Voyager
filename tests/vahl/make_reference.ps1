# Remakes the tests\run\*_vahl.expected files from Vahl's own C++ source: compiles its files, unchanged, into each
# *_reference.cpp here and saves what that prints. Only needed when one of those changes; Vahl is only read. TrainDefense2's
# Terrain.cpp is done the same way.
#   powershell -ExecutionPolicy Bypass -File tests\vahl\make_reference.ps1 [-Vahl C:\Projects\Vahl] [-Game C:\Projects\TrainDefense2]
param([string]$Vahl = "$PSScriptRoot\..\..\..\Vahl", [string]$Game = "$PSScriptRoot\..\..\..\TrainDefense2", [string]$Clang = $env:VIZC_CLANG)
$ErrorActionPreference = "Stop"
if (-not $Clang) {
    $vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -prerelease -property installationPath
    $Clang = "$vs\VC\Tools\Llvm\x64\bin\clang.exe"
}
$build = "$PSScriptRoot\..\..\build\vahl"
New-Item -ItemType Directory -Force $build | Out-Null
$source = "$Vahl\source"
# The .cpp files without their includes: the reference programs have what they need from them.
foreach ($name in "VMath", "MathUtils", "StringUtils", "MemBlock", "Serializer", "Shad") {
    (Get-Content "$source\$name.cpp") -notmatch '^\s*#include' | Set-Content "$build\$($name.ToLower())_body.inc"
}
foreach ($name in "Serializer", "Shad") {
    (Get-Content "$source\$name.h") -notmatch '^\s*#include' | Set-Content "$build\$($name.ToLower())_h.inc"
}
# The random number functions are the end of Vahl.cpp, from their table on.
$text = Get-Content "$source\Vahl.cpp" -Raw
$text.Substring($text.IndexOf("static u32 rndTable")) | Set-Content "$build\vahl_random.inc"
# The parts of Terrain.cpp that don't draw, with the height that the shaders have for the plains.
(Get-Content "$Game\source\Terrain.h") -notmatch '^\s*#(include|pragma)' | Set-Content "$build\terrain_h.inc"
$text = Get-Content "$Game\source\Terrain.cpp" -Raw
$parts = @(("float fract(float a)", "Terrain::Terrain()"), ("bool overlaps(const vec2", "#if 0"), ("void Terrain::SubdivideNode", "// run compute passes"),
    ("float Terrain::CalcHeight", "void Terrain::RenderStats")) | ForEach-Object {
    $from = $text.IndexOf($_[0])
    $text.Substring($from, $text.IndexOf($_[1], $from) - $from)
}
($parts -join "`n").Replace("* 64.0f + 64.0f", "* 128.0f + 32.0f") | Set-Content "$build\terrain_body.inc"
foreach ($test in "maths", "strings", "serializer", "shad", "terrain") {
    $zlib = if ($test -in "serializer", "shad") { "adler32", "crc32", "deflate", "inffast", "inflate", "inftrees", "trees", "zutil" |
        ForEach-Object { "$Vahl\thirdParty\zlib\$_.c" } }
    foreach ($c in $zlib) { & $Clang -O2 -w -c $c -o "$build\$([IO.Path]::GetFileNameWithoutExtension($c)).obj" }
    $zlib = $zlib | ForEach-Object { "$build\$([IO.Path]::GetFileNameWithoutExtension($_)).obj" }
    & $Clang -std=c++20 -O2 -w "-I$source" "-I$build" "-I$Vahl\thirdParty\zlib" "$PSScriptRoot\${test}_reference.cpp" $zlib -o "$build\$test.exe"
    if ($LASTEXITCODE -ne 0) { exit 1 }
    # through cmd, which writes the bytes as they are
    $sample = if ($test -eq "shad") { "`"$PSScriptRoot\sample.shad`"" }
    cmd /c "`"$build\$test.exe`" $sample > `"$PSScriptRoot\..\run\${test}_vahl.expected`""
    Write-Host "wrote tests\run\${test}_vahl.expected"
}
