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
    $tasks += @{Name='CleanUiTest'; Args='--headless --script res://tests/CleanUiTest.gd'}
    foreach ($test in @('PlayerFacingUiTest','InteriorObjectsTest','LibraryResearchTest','PlayerAuditTest','MeetingAbuseTest','AcquaintanceTest','PhysicalActionsTest','VisualAssetsTest','ShortBookStandTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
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
    foreach ($test in @('WorldZonesTest','EventRulesTest','PropertyLinksTest','HaulingTest','CivicLinksTest','FurnitureSeatsTest','SeatConversationTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    foreach ($test in @('HomeStorageTest','SleepScheduleTest','LivingLedgerTest','SpiritualPowerTest','EscortTest','LessonsTest','WorshipCareerTest','CivicClockTest','DemographyTest','BirthTest','RelationshipsTest','FuneralTest','StorageRecoveryTest','OrphanCareTest','ToolkitRuntimeTest','LivingTuningTest','PantryMigrationTest','DailyLifeTest','WorldStoriesTest','SocialLifeTest','ActionVisualTest','WorldBlueprintTest','LivingWorld2Test','PersonalityTest','JourneyTest','HomeChoiceTest','ProgressionTest','SeatTransitionTest')) {
        $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"}
    }
    foreach ($test in @('SeasonalSurvivalTest','FuneralCeremonyTest','CareerRewardsTest','MysteryChapterTest','MysteryExpansionTest','MysteryCatalogValidationTest','WorkplaceIdentityTest','StartFlowTest','PersonalPrayerTest','WorkplaceStaffTest','VillageChapterSaveTest','MultiRoomInteriorTest','SermonLexiconTest','PlatinumReadabilityTest')) {
        if (Test-Path (Join-Path $gameRoot "tests/$test.gd")) { $tasks += @{Name=$test; Args="--headless --script res://tests/$test.gd"} }
    }
    foreach ($task in $tasks) {
        # A prior test's disk saves must never become the next test's fixtures.
        $env:APPDATA = Join-Path $testRoot ($task.Name + '/user')
        $env:LOCALAPPDATA = Join-Path $testRoot ($task.Name + '/local')
        New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
        $outPath = Join-Path $testRoot ($task.Name + '.log')
        $errPath = Join-Path $testRoot ($task.Name + '-errors.log')
        $arguments = $task.Args + ' --path "' + $gameRoot + '"'
        # Start-Process -PassThru can yield an empty ExitCode under Windows PowerShell.
        # Own the .NET Process until exit, capturing BOTH output streams asynchronously
        # (no pipe deadlock) and reading a real integer exit code before disposal.
        $startInfo = New-Object System.Diagnostics.ProcessStartInfo
        $startInfo.FileName = $GodotExe
        $startInfo.Arguments = $arguments
        $startInfo.WorkingDirectory = $gameRoot
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true
        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = $startInfo
        try {
            if (-not $process.Start()) { throw "Godot baslatilamadi: $GodotExe" }
            $outTask = $process.StandardOutput.ReadToEndAsync()
            $errTask = $process.StandardError.ReadToEndAsync()
            if (-not $process.WaitForExit(90000)) {
                $process.Kill()
                $process.WaitForExit()
                throw "$($task.Name) zaman asimi. Loglar: $testRoot"
            }
            $process.WaitForExit()
            $exitCode = [int]$process.ExitCode
            $standardOutput = $outTask.GetAwaiter().GetResult()
            $standardError = $errTask.GetAwaiter().GetResult()
        } finally {
            $process.Dispose()
        }
        [System.IO.File]::WriteAllText($outPath, [string]$standardOutput)
        [System.IO.File]::WriteAllText($errPath, [string]$standardError)
        Set-Content -LiteralPath (Join-Path $testRoot ($task.Name + '-exitcode.txt')) -Value $exitCode -Encoding Ascii
        $diagnostic = [string]$standardError + "`n" + [string]$standardOutput
        if ($exitCode -ne 0 -or $diagnostic -match '(SCRIPT ERROR|ERROR:|Parse Error)') {
            Write-Output "--- $($task.Name) STDOUT (Import.log / test log) ---"
            Write-Output $standardOutput
            Write-Output "--- $($task.Name) STDERR (Import-errors.log / test errors) ---"
            Write-Output $standardError
            throw "$($task.Name) basarisiz (exit $exitCode). Loglar: $testRoot"
        }
        Write-Output "$($task.Name) PASS"
    }
    Write-Output "TUM TESTLER PASS. Loglar: $testRoot"
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalData
}
