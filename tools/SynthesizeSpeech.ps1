param([Parameter(Mandatory=$true)][string]$InputPath)
$ErrorActionPreference = 'Stop'
$request = Get-Content -LiteralPath $InputPath -Raw -Encoding UTF8 | ConvertFrom-Json
try {
    $synth = New-Object -ComObject SAPI.SpVoice
    $voices = $synth.GetVoices('Language=41f')
    $turkish = $voices.Count -gt 0
    if ($turkish) { $synth.Voice = $voices.Item(0) }
    $stream = New-Object -ComObject SAPI.SpFileStream
    $stream.Open([string]$request.output, 3, $false)
    $synth.AudioOutputStream = $stream
    $synth.Rate = -1
    $synth.Speak([string]$request.text, 0) | Out-Null
    $stream.Close()
    [IO.File]::WriteAllText([string]$request.output + '.ready', $(if ($turkish) { 'tr' } else { 'default' }))
} catch {
    [IO.File]::WriteAllText([string]$request.output + '.error', $_.Exception.Message)
    exit 1
}
