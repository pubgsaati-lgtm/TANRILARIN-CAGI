param([string]$GodotExe)
$ErrorActionPreference = 'Stop'
$gameRoot = $PSScriptRoot
if (-not $GodotExe) {
    $savedPath = Join-Path $env:LOCALAPPDATA 'TANRILARIN-CAGI/godot_exe.txt'
    if (Test-Path -LiteralPath $savedPath) {
        $GodotExe = (Get-Content -LiteralPath $savedPath -Raw).Trim()
    }
}
if (-not $GodotExe -or -not (Test-Path -LiteralPath $GodotExe)) {
    $candidate = Get-ChildItem -Path (Join-Path $env:USERPROFILE 'Desktop/Godot*.exe') -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($candidate) { $GodotExe = $candidate.FullName }
}
if (-not $GodotExe -or -not (Test-Path -LiteralPath $GodotExe)) {
    throw 'Godot bulunamadi. V08_TEST.ps1 -GodotExe C:\Godot\Godot.exe ile tekrar deneyin.'
}
$originalAppData = $env:APPDATA
$originalLocalData = $env:LOCALAPPDATA
$testRoot = Join-Path $gameRoot ('.test-runs/' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $testRoot | Out-Null
$env:APPDATA = Join-Path $testRoot 'user'
$env:LOCALAPPDATA = Join-Path $testRoot 'local'
New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
try {
    $tasks = @(@{Name='Import'; Args='--headless --editor --import --quit'})
    foreach ($test in @('SmokeV03','SmokeV04','SmokeV05','SmokeV06','SmokeV07','RegressionV08','SmokeV08','EdgesV08','SmokeV09HUD','CheckupV09','SmokeOmens','ContentCatalogTest','ContentRulesTest','ContentProphecyTest','RitualStepsTest','ContentSaveTest','RitualPersistenceTest','ContentPanelTest','HudLayoutTest','CottageTest','CottageInteractionTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    foreach ($test in @('LifeStateTest','LifeCatalogTest','LivingWorldTest','WorldConsequencesTest','LifeEdgesTest','LifeUiTest','RemoteOperationsTest','RemoteEdgesTest','CommunityTest','TailoringTest','GatheringsTest','SettlementTest','SettlementTimeTest','VoiceBroadcastTest','HousingPopulationTest','CommunityPersistenceTest','CommunityUiTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    foreach ($test in @('ExpansionSystemsTest','HouseholdMigrationTest','InteriorVariantsTest','BroadcastNetworkTest','ConstructionPersistenceTest','PopulationAutonomyTest','SupplyEconomyTest','SocialGroupsTest','ExpansionTimeTest','NpcHousingTest','ConstructionClockTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    $tasks += @{Name='MainScene'; Args='--headless --quit-after 120'}
    foreach ($test in @('WorldZonesTest','EventRulesTest','PropertyLinksTest','HaulingTest','CivicLinksTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    foreach ($test in @('HomeStorageTest','SleepScheduleTest','LivingLedgerTest','SpiritualPowerTest','EscortTest','LessonsTest','WorshipCareerTest','CivicClockTest','DemographyTest','BirthTest','RelationshipsTest','FuneralTest','StorageRecoveryTest','OrphanCareTest','ToolkitRuntimeTest','LivingTuningTest','PantryMigrationTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    foreach ($task in $tasks) {
        $outPath = Join-Path $testRoot ($task.Name + '.log')
        $errPath = Join-Path $testRoot ($task.Name + '-errors.log')
        $arguments = $task.Args + ' --path "' + $gameRoot + '"'
        $process = Start-Process -FilePath $GodotExe -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $outPath -RedirectStandardError $errPath
        if (-not $process.WaitForExit(90000)) {
            Stop-Process -Id $process.Id
            throw "$($task.Name) zaman asimi. Loglar: $testRoot"
        }
        $process.Refresh()
        $standardOutput = Get-Content -LiteralPath $outPath -Raw -ErrorAction SilentlyContinue
        $standardError = Get-Content -LiteralPath $errPath -Raw -ErrorAction SilentlyContinue
        $diagnostic = [string]$standardError + "`n" + [string]$standardOutput
        if ($process.ExitCode -ne 0 -or $diagnostic -match '(SCRIPT ERROR|ERROR:|Parse Error)') {
            Write-Output "--- $($task.Name) STDOUT (Import.log / test log) ---"
            Write-Output $standardOutput
            Write-Output "--- $($task.Name) STDERR (Import-errors.log / test errors) ---"
            Write-Output $standardError
            throw "$($task.Name) basarisiz (exit $($process.ExitCode)). Loglar: $testRoot"
        }
        Write-Output "$($task.Name) PASS"
    }
    Write-Output "TUM TESTLER PASS. Loglar: $testRoot"
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalData
}
