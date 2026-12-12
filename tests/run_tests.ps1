# Builds every tests\run\*.vc twice, optimised and with --debug, runs it, and checks that it prints exactly its
# .expected file and exits with 0.
#   powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 [name]       only the tests whose names match, e.g. maths*
param([string]$Name = "*")
$repo = Split-Path $PSScriptRoot
$out = "$repo\build\tests"
New-Item -ItemType Directory -Force $out | Out-Null
& "$repo\tools\shaders.ps1"
if ($LASTEXITCODE -ne 0) { exit 1 }
function Get-Lines([string]$path) { ,([System.IO.File]::ReadAllText($path).Replace("`r", "") -split "`n") }
$failed = 0
$ran = 0
foreach ($test in Get-ChildItem "$PSScriptRoot\run\$Name.vc") {
    foreach ($mode in "--release", "--debug") {
        $ran++
        $label = "$($test.BaseName) $mode"
        $exe = "$out\$($test.BaseName)$mode.exe"
        $build = & "$repo\tools\vizc.ps1" $test.FullName -o $exe $mode 2>&1 | ForEach-Object { "$_" } | Out-String
        if ($LASTEXITCODE -ne 0) { Write-Host "FAIL $label (build):`n$build"; $failed++; continue }
        cmd /c "`"$exe`" > `"$exe.txt`" 2>&1"      # to a file, so PowerShell doesn't decode it
        $code = $LASTEXITCODE
        $got = Get-Lines "$exe.txt"
        $want = Get-Lines "$PSScriptRoot\run\$($test.BaseName).expected"
        $line = 0
        while ($line -lt $got.Count -and $line -lt $want.Count -and $got[$line] -ceq $want[$line]) { $line++ }
        if ($line -lt $got.Count -or $line -lt $want.Count) {
            Write-Host "FAIL $label : line $($line + 1) is '$($got[$line])', expected '$($want[$line])'"; $failed++
        }
        elseif ($code -ne 0) { Write-Host "FAIL $label : exit code $code"; $failed++ }
        else { Write-Host "ok   $label" }
    }
}
if ($ran -eq 0) { Write-Host "no tests match $Name"; exit 1 }
if ($failed) { Write-Host "$failed FAILED"; exit 1 }
Write-Host "ALL TESTS PASSED"
