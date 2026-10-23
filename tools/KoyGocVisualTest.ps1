param([string]$GodotExe = "")
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
$runId = Get-Date -Format 'yyyyMMdd-HHmmss'
$logRoot = Join-Path $projectRoot ('.test-runs/goc-v2-' + $runId)
$profile = Join-Path $projectRoot ('.test-profile/goc-v2-' + $runId)
New-Item -ItemType Directory -Path $logRoot,$profile -Force | Out-Null
if (-not $GodotExe) {
    $config = Join-Path $env:LOCALAPPDATA 'TANRILARIN-CAGI/godot_exe.txt'
    if (Test-Path $config) { $GodotExe = (Get-Content $config -TotalCount 1).Trim() }
}
if (-not $GodotExe -or -not (Test-Path $GodotExe)) {
    Write-Host '[HATA] Godot 4.7.1 exe yolu bulunamadi. Once OYNA.bat ile exe sec ya da -GodotExe kullan.'
    exit 2
}
$failures = New-Object System.Collections.ArrayList
Write-Host '[GOC-V2] Yerel save dosyalarindan ayri, yeni test profili kullaniliyor.'
Write-Host ('[GOC-V2] Loglar: '+$logRoot)
foreach ($test in @('WorldVisualOverridesTest','StudioDirectSaveTest','LivingZoneEditorTest','MigrationLivingGrowthRegressionTest','VillageParkClockDialogueRegressionTest','VillageCrowdFamilyVisualRegressionTest','LivingNarrativeV2SourceTest','WorshipDoorQueueRegressionTest','WorshipEarlyEntryRegressionTest','WorshipFiveTimesRegressionTest','UiTalkWorshipFixRegressionTest')) {
    Write-Host ('[Node] '+$test)
    & node (Join-Path $projectRoot ('tests/'+$test+'.cjs')) *> (Join-Path $logRoot ($test+'.log'))
    if ($LASTEXITCODE -ne 0) { [void]$failures.Add($test) }
}
function Invoke-IsolatedGodot([string]$label,[string]$arguments) {
    $log = Join-Path $logRoot ($label+'.log')
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $GodotExe
    $info.Arguments = $arguments + ' --log-file "' + $log + '"'
    $info.WorkingDirectory = $projectRoot
    $info.UseShellExecute = $false
    foreach ($pair in @(@('APPDATA','roaming'),@('LOCALAPPDATA','local'),@('XDG_DATA_HOME','data'),@('TEMP','temp'),@('TMP','temp'))) {
        $folder = Join-Path $profile $pair[1]
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        $info.EnvironmentVariables[$pair[0]] = $folder
    }
    Write-Host ('[Godot] '+$label)
    $process = [System.Diagnostics.Process]::Start($info)
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { [void]$failures.Add($label) }
    if (Test-Path $log) {
        if (Select-String -Path $log -Pattern 'SCRIPT ERROR:','Parse Error:','ERROR:' -Quiet) {
            [void]$failures.Add($label+' script log')
        }
    }
}
Invoke-IsolatedGodot 'Import' ('--headless --editor --path "'+$projectRoot+'" --import --quit')
foreach($test in @('WorldVisualOverridesGodotSmoke','MigrantConstructionSaveGodotTest','MigrationFirstArrivalGodotTest','MigrationLivingNoMapGodotTest','FirstChapterTest','LivingNarrativeV2Test')) {
    Invoke-IsolatedGodot $test ('--headless --path "'+$projectRoot+'" --script res://tests/'+$test+'.gd')
}
Invoke-IsolatedGodot 'Start120Frames' ('--headless --path "'+$projectRoot+'" --quit-after 120')
if ($failures.Count -gt 0) {
    Write-Host ('[HATA] Basarisiz: '+($failures -join ', '))
    Write-Host ('Loglari incele: '+$logRoot)
    exit 1
}
Write-Host '[GOC-V2] Headless kod/parse testleri PASS. Gorsel ve hareket kabul testi oyunda ayrica yapilmali.'
exit 0
