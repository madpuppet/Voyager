# Builds and runs an example. Arguments after its name go to it; -DebugBuild builds it with --debug, and -Profile with --profile.
# -Inspect is for VizC's live inspector (..\VizC\examples\inspector), with its heat map and profile.
# It only compiles when something has changed since the last build (vizcomp's --dependancy); -Force always compiles.
#   powershell -ExecutionPolicy Bypass -File examples\run.ps1 triangle vsync=0
param([Parameter(Mandatory)][string]$Name, [switch]$DebugBuild, [switch]$Profile, [switch]$Inspect, [switch]$Force, [Parameter(ValueFromRemainingArguments = $true)][string[]]$ProgramArgs)
$repo = Split-Path $PSScriptRoot
& "$repo\tools\shaders.ps1"
if ($LASTEXITCODE -ne 0) { exit 1 }
$exe = "$repo\build\examples\$Name.exe"
$mode = @(if ($DebugBuild) { "--debug" } else { "--release" })
if ($Profile -or $Inspect) { $mode += "--profile" }
if ($Inspect) { $mode += "--inspect", "--heatmap" }
if (-not $Force) { $mode += "--dependancy" }
& "$repo\tools\vizc.ps1" "$PSScriptRoot\$Name\main.vc" -o $exe @mode
if ($LASTEXITCODE -ne 0) { exit 1 }
Push-Location $repo
& $exe @ProgramArgs
$code = $LASTEXITCODE
Pop-Location
exit $code
