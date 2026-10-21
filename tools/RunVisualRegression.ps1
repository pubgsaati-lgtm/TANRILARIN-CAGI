param(
    [Parameter(Mandatory=$true)][string]$GodotExe,
    [string]$RunName = 'main-visual-baseline',
    [ValidateRange(1,60)][int]$TimeoutSeconds = 60,
    [string[]]$Tests = @()
)
$ErrorActionPreference = 'Stop'
$gameRoot = Split-Path $PSScriptRoot -Parent
if ($RunName -notmatch '^[a-zA-Z0-9_-]+$') { throw 'RunName must be a simple directory name.' }
$runRoot = Join-Path $gameRoot ".test-runs/$RunName"
$profileRoot = Join-Path $gameRoot ".test-profile/$RunName"
New-Item -ItemType Directory -Force -Path $runRoot,$profileRoot | Out-Null
# GitHub Desktop users frequently do not have git.exe on PATH.
# Metadata is useful but must not prevent Godot tests from starting.
$gitExe = $null
$command = Get-Command git -ErrorAction SilentlyContinue
if ($command) { $gitExe = $command.Source }
if (-not $gitExe) {
    $githubDesktop = Join-Path $env:LOCALAPPDATA 'GitHubDesktop'
    if (Test-Path $githubDesktop) {
        $installs = @(Get-ChildItem $githubDesktop -Directory -Filter 'app-*' -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
        foreach ($install in $installs) {
            foreach ($candidate in @((Join-Path $install.FullName 'resources/app/git/cmd/git.exe'),(Join-Path $install.FullName 'resources/app/git/bin/git.exe'))) {
                if (Test-Path $candidate) { $gitExe = $candidate; break }
            }
            if ($gitExe) { break }
        }
    }
}
$baseCommit = '(git not installed)'
$initialStatus = '(unavailable; working files preserved)'
if ($gitExe) {
    $baseCommit = (& $gitExe -c "safe.directory=$($gameRoot.Replace('\','/'))" -C $gameRoot rev-parse HEAD | Out-String).Trim()
    $initialStatus = (& $gitExe -c "safe.directory=$($gameRoot.Replace('\','/'))" -C $gameRoot status --short --untracked-files=no | Out-String).Trim()
}

$started = [DateTime]::UtcNow
$results = @()
$selected = @(Get-ChildItem (Join-Path $gameRoot 'tests/*.gd') | Where-Object {
    $_.Name -notlike 'Preview*' -and (Get-Content $_.FullName -Raw) -match '\bquit\('
} | Sort-Object Name)
if ($Tests.Count) { $selected = @($selected | Where-Object { $_.BaseName -in $Tests }) }
$tasks = @(@{Name='Import'; Args='--headless --editor --import --quit'})
foreach ($test in $selected) { $tasks += @{Name=$test.BaseName; Args="--headless --script res://tests/$($test.Name)"} }
$tasks += @{Name='MainScene'; Args='--headless --quit-after 120'}
$nodeCommand = Get-Command node -ErrorAction SilentlyContinue
if ($nodeCommand -and -not $Tests.Count) {
    foreach ($nodeTest in Get-ChildItem (Join-Path $gameRoot 'tests/*.cjs') | Sort-Object Name) {
        $tasks += @{Name=$nodeTest.BaseName; Args='"' + $nodeTest.FullName + '"'; Exe=$nodeCommand.Source}
    }
}
foreach ($task in $tasks) {
    $taskStarted = [DateTime]::UtcNow
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = if ($task.Exe) { $task.Exe } else { $GodotExe }
    $info.Arguments = if ($task.Exe) { $task.Args } else { $task.Args + ' --path "' + $gameRoot + '"' }
    $info.WorkingDirectory = $gameRoot
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    # Only child processes receive the isolated profile; never read real player saves.
    $taskProfile = Join-Path $profileRoot $task.Name
    foreach ($pair in @(@('APPDATA','roaming'),@('LOCALAPPDATA','local'),@('XDG_DATA_HOME','data'),@('TEMP','temp'),@('TMP','temp'))) {
        $location = Join-Path $taskProfile $pair[1]
        New-Item -ItemType Directory -Force -Path $location | Out-Null
        $info.EnvironmentVariables[$pair[0]] = $location
    }
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $info
    $timedOut = $false
    try {
        if (-not $process.Start()) { throw 'Godot failed to start' }
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            $timedOut = $true
            $process.Kill()
        }
        $process.WaitForExit()
        $code = $process.ExitCode
        $stdout = $stdoutTask.GetAwaiter().GetResult()
        $stderr = $stderrTask.GetAwaiter().GetResult()
    } finally { $process.Dispose() }
    [IO.File]::WriteAllText((Join-Path $runRoot "$($task.Name).log"),[string]$stdout)
    [IO.File]::WriteAllText((Join-Path $runRoot "$($task.Name)-errors.log"),[string]$stderr)
    $passed = -not $timedOut -and $code -eq 0 -and ($stdout + $stderr) -notmatch 'SCRIPT ERROR|ERROR:|Parse Error'
    $results += [pscustomobject]@{Name=$task.Name; Passed=$passed; ExitCode=$code; TimedOut=$timedOut; StartedUtc=$taskStarted.ToString('o'); Seconds=[math]::Round(([DateTime]::UtcNow-$taskStarted).TotalSeconds,3)}
    [pscustomobject]@{BaseCommit=$baseCommit; InitialTrackedStatus=$initialStatus; StartedUtc=$started.ToString('o'); UpdatedUtc=[DateTime]::UtcNow.ToString('o'); Godot=$GodotExe; ProfileRoot=$profileRoot; SelectedTests=$selected.Count; Results=$results} | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $runRoot 'manifest.json') -Encoding UTF8
    Write-Output "$($task.Name): $passed ($($results[-1].Seconds)s)"
    if ($task.Name -eq 'Import' -and -not $passed) { break }
}
$failures = @($results | Where-Object { -not $_.Passed })
Write-Output "Completed $($results.Count) tasks; $($failures.Count) failures. Logs: $runRoot"
if ($failures.Count) { exit 1 }
