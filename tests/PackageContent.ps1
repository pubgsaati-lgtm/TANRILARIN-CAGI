param(
    [Parameter(Mandatory=$true)][string]$OutputDirectory,
    [ValidatePattern('^[A-Za-z0-9_-]+\.zip$')][string]$ArchiveName = 'TANRILARIN-CAGI-KATALOG-AYIN-2026-10-20.zip'
)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Split-Path $PSScriptRoot -Parent))
$output = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Force -Path $output | Out-Null
$stage = Join-Path $output ('stage-' + [guid]::NewGuid().ToString('N'))
$project = Join-Path $stage 'TANRILARIN-CAGI'
New-Item -ItemType Directory -Path $project | Out-Null
$files = @()
foreach ($folder in @('assets','content','docs','scenes','scripts','tests')) {
    $files += Get-ChildItem -LiteralPath (Join-Path $root $folder) -Recurse -File | Where-Object { $_.Extension -notin @('.import','.uid','.log') }
}
$files += Get-ChildItem -LiteralPath $root -File -Force | Where-Object { $_.Extension -in @('.bat','.ps1','.md','.txt','.godot') -or $_.Name -eq '.gitignore' }
foreach ($file in $files) {
    $relative = $file.FullName.Substring($root.Length + 1)
    $destination = Join-Path $project $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $destination -Parent) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $destination
}
$archive = Join-Path $output $ArchiveName
if (Test-Path -LiteralPath $archive) { throw "Arsiv zaten var: $archive" }
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($stage,$archive)
Write-Output "ZIP: $archive"
Write-Output "STAGE: $stage"
Write-Output "FILES: $($files.Count)"
