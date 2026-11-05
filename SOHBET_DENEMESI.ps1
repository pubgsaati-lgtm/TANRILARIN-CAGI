param([switch]$Yuruyus, [switch]$Dans)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$godot = Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE 'Desktop') -Filter 'Godot*.exe' | Where-Object { $_.Name -notmatch 'console' } | Select-Object -First 1
if (-not $godot) { throw 'Masaüstünde Godot çalıştırıcısı bulunamadı.' }
$scratch = Join-Path $root ('.test-runs/conversation-play-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $scratch | Out-Null
$previousAppData=$env:APPDATA
$previousLocalData=$env:LOCALAPPDATA
try {
    $env:APPDATA=Join-Path $scratch 'user'
    $env:LOCALAPPDATA=Join-Path $scratch 'local'
    New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $extra = if ($Yuruyus) { " -- --movement" } elseif ($Dans) { " -- --dance-demo" } else { "" }
    Start-Process -FilePath $godot.FullName -WorkingDirectory $root -ArgumentList "--path `"$root`" --script res://tools/ConversationPlaytest.gd$extra" -WindowStyle Normal -RedirectStandardOutput (Join-Path $scratch 'out.log') -RedirectStandardError (Join-Path $scratch 'err.log')
} finally { $env:APPDATA=$previousAppData; $env:LOCALAPPDATA=$previousLocalData }
