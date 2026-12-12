# Compiles the examples' shaders (the .vert, .frag and .comp files in examples\*) into build\shaders, when they have changed.
$repo = Split-Path $PSScriptRoot
$out = "$repo\build\shaders"
$include = "$repo\engine\gfx\shaders"
$shared = (Get-ChildItem $include | Measure-Object LastWriteTime -Maximum).Maximum
New-Item -ItemType Directory -Force $out | Out-Null
foreach ($file in Get-ChildItem "$repo\examples" -Recurse -Include *.vert, *.frag, *.comp) {
    $spv = "$out\$($file.Name).spv"
    if ((Test-Path $spv) -and (Get-Item $spv).LastWriteTime -ge $file.LastWriteTime -and (Get-Item $spv).LastWriteTime -ge $shared) { continue }
    & "$env:VULKAN_SDK\Bin\glslc.exe" --target-env=vulkan1.3 "-I$include" $file.FullName -o $spv
    if ($LASTEXITCODE -ne 0) { exit 1 }
}
exit 0
