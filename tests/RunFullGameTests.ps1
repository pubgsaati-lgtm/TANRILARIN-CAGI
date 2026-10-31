param([string]$GodotExe)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$report = Join-Path $root ('.test-runs/full-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force -Path $report | Out-Null
$results = @()
$tests = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*Test.gd' | Sort-Object Name)
foreach ($test in $tests) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $passed = $false
    $output = @()
    try {
        $limit = if ($test.BaseName -in @('LodgeWalkingServiceTest','ListenerPlacementTest')) { 180 } else { 30 }
        & (Join-Path $PSScriptRoot 'RunContent.ps1') -Test $test.BaseName -GodotExe $GodotExe -TimeoutSeconds $limit 2>&1 | ForEach-Object { $output += $_ }
        $output | Out-File -LiteralPath (Join-Path $report ($test.BaseName + '.log')) -Encoding utf8
        $passed = $true
    } catch {
        ($output | Out-String) + ($_ | Out-String) | Out-File -LiteralPath (Join-Path $report ($test.BaseName + '.log')) -Encoding utf8
        Write-Output ('FAIL ' + $test.BaseName)
    }
    $results += [pscustomobject]@{Test=$test.BaseName; Passed=$passed; Seconds=[math]::Round($timer.Elapsed.TotalSeconds,2)}
    $results | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $report 'results.json') -Encoding utf8
    Write-Output ('{0}/{1} {2}: {3}' -f $results.Count,$tests.Count,$test.BaseName,$passed)
}
$failures = @($results | Where-Object { -not $_.Passed })
Write-Output ('Report: ' + $report)
Write-Output ('Passed {0}/{1}' -f ($results.Count - $failures.Count),$results.Count)
if ($failures.Count) { throw ('Failed tests: ' + ($failures.Test -join ', ')) }
