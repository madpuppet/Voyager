# Builds and runs an example. Arguments after its name go to it; -DebugBuild builds it with --debug, and -Profile with --profile.
#   powershell -ExecutionPolicy Bypass -File examples\run.ps1 triangle vsync=0
param([Parameter(Mandatory)][string]$Name, [switch]$DebugBuild, [switch]$Profile, [Parameter(ValueFromRemainingArguments = $true)][string[]]$ProgramArgs)
$repo = Split-Path $PSScriptRoot
& "$repo\tools\shaders.ps1"
if ($LASTEXITCODE -ne 0) { exit 1 }
$exe = "$repo\build\examples\$Name.exe"
$mode = @(if ($DebugBuild) { "--debug" } else { "--release" })
if ($Profile) { $mode += "--profile" }
& "$repo\tools\vizc.ps1" "$PSScriptRoot\$Name\main.vc" -o $exe @mode
if ($LASTEXITCODE -ne 0) { exit 1 }
Push-Location $repo
& $exe @ProgramArgs
$code = $LASTEXITCODE
Pop-Location
exit $code
