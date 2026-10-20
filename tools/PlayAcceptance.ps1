param([string]$GodotExe = (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Godot_v4.7.1-stable_win64.exe'))
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path -LiteralPath $GodotExe -PathType Leaf)) { throw 'Godot bulunamadı. -GodotExe ile Godot 4.7.1 exe yolunu belirt.' }
$profileRoot = Join-Path $projectRoot '.test-profile/manual-acceptance'
$logRoot = Join-Path $projectRoot '.test-runs/manual-acceptance'
New-Item -ItemType Directory -Force -Path $profileRoot,$logRoot | Out-Null
$info = New-Object System.Diagnostics.ProcessStartInfo
$info.FileName = $GodotExe
$info.Arguments = '--path "' + $projectRoot + '" --log-file "' + (Join-Path $logRoot 'game.log') + '"'
$info.WorkingDirectory = $projectRoot
$info.UseShellExecute = $false
foreach ($pair in @(@('APPDATA','roaming'),@('LOCALAPPDATA','local'),@('XDG_DATA_HOME','data'),@('TEMP','temp'),@('TMP','temp'))) {
    $folder = Join-Path $profileRoot $pair[1]
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $info.EnvironmentVariables[$pair[0]] = $folder
}
Write-Host 'Ortak test profili açılıyor. Asıl oyuncu kayıtları kullanılmaz; test kayıtları sonraki açılışta korunur.'
$process = [Diagnostics.Process]::Start($info)
$process.WaitForExit()
exit $process.ExitCode
