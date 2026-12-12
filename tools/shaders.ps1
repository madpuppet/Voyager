# Compiles the examples' shaders (the .vert and .frag files in examples\*) into build\shaders, when they have changed.
$repo = Split-Path $PSScriptRoot
$out = "$repo\build\shaders"
New-Item -ItemType Directory -Force $out | Out-Null
foreach ($file in Get-ChildItem "$repo\examples" -Recurse -Include *.vert, *.frag) {
    $spv = "$out\$($file.Name).spv"
    if ((Test-Path $spv) -and (Get-Item $spv).LastWriteTime -ge $file.LastWriteTime) { continue }
    & "$env:VULKAN_SDK\Bin\glslc.exe" --target-env=vulkan1.3 $file.FullName -o $spv
    if ($LASTEXITCODE -ne 0) { exit 1 }
}
exit 0
