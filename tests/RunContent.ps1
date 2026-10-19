param([string]$Test = 'ContentCatalogTest', [string]$GodotExe)
$ErrorActionPreference = 'Stop'
if ($Test -notmatch '^[A-Za-z0-9]+$') { throw 'Gecersiz test adi' }
if (-not $GodotExe) {
    $candidate = Get-ChildItem -Path (Join-Path $env:USERPROFILE 'Desktop/Godot*.exe') -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($candidate) { $GodotExe = $candidate.FullName }
}
if (-not $GodotExe -or -not (Test-Path -LiteralPath $GodotExe)) { throw '-GodotExe ile Godot calistiricisini belirtin.' }
$root = Split-Path $PSScriptRoot -Parent
$scratch = Join-Path $root ('.test-runs/content-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $scratch | Out-Null
$originalAppData = $env:APPDATA
$originalLocalData = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $scratch 'user'
    $env:LOCALAPPDATA = Join-Path $scratch 'local'
    New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $process = Start-Process -FilePath $GodotExe -ArgumentList "--headless --path `"$root`" --script res://tests/$Test.gd" -WindowStyle Hidden -PassThru -RedirectStandardOutput "$scratch/out.log" -RedirectStandardError "$scratch/err.log"
    if (-not $process.WaitForExit(30000)) { Stop-Process -Id $process.Id; Get-Content "$scratch/err.log"; throw 'Test timeout' }
    $process.Refresh()
    Get-Content "$scratch/out.log"
    Get-Content "$scratch/err.log"
    if ($process.ExitCode -ne 0 -or ((Get-Content "$scratch/err.log" -Raw) -match 'ERROR|Parse Error')) { throw "Test basarisiz: $Test" }
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocalData
}
