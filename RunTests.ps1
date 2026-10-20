param(
    [Parameter(Mandatory=$true)][string]$GodotPath
)
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$testOutput = Join-Path $projectRoot 'test-results'
New-Item -ItemType Directory -Force -Path $testOutput | Out-Null
if (-not (Test-Path -LiteralPath $GodotPath)) { throw 'Godot executable not found.' }
$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
$testProfile = Join-Path $projectRoot '.test-profile'
New-Item -ItemType Directory -Force -Path $testProfile | Out-Null
try {
    $env:APPDATA = $testProfile
    $env:LOCALAPPDATA = $testProfile
    $importLog = Join-Path $testOutput 'import.log'
    $importArguments = @('--headless','--editor','--path',('"' + $projectRoot + '"'),'--import','--log-file',('"' + $importLog + '"'))
    $importProcess = Start-Process -FilePath $GodotPath -ArgumentList $importArguments -PassThru -Wait -WindowStyle Hidden
    $importText = Get-Content -LiteralPath $importLog -Raw
    if ($importProcess.ExitCode -ne 0 -or $importText -match 'SCRIPT ERROR|ERROR:') { throw ('Godot import failed: ' + $importText) }
    Write-Output 'PASS Godot import'
    $tests = @('test_character','test_inventory','test_adapter','test_interiors','test_world','test_playable','test_drag_drop')
    $failed = @()
    foreach ($testName in $tests) {
        $logPath = Join-Path $testOutput ($testName + '.log')
        $arguments = @('--headless','--path',('"' + $projectRoot + '"'),'--script',('res://tests/' + $testName + '.gd'),'--quit-after','1800','--log-file',('"' + $logPath + '"'))
        $process = Start-Process -FilePath $GodotPath -ArgumentList $arguments -PassThru -Wait -WindowStyle Hidden
        $log = Get-Content -LiteralPath $logPath -Raw
        if ($process.ExitCode -ne 0 -or $log -match 'SCRIPT ERROR|ERROR:|FAIL' -or $log -notmatch 'PASS') {
            $failed += $testName
            Write-Output ('FAIL ' + $testName)
            Write-Output $log
        } else {
            Write-Output ('PASS ' + $testName)
        }
    }
    if ($failed.Count -gt 0) { throw ('Failed: ' + ($failed -join ', ')) }
    Write-Output 'ALL 7 TEST GROUPS PASSED'
 } finally {
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
}
