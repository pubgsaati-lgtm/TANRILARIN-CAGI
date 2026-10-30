param([Parameter(Mandatory=$true)][string]$InputPath)
$ErrorActionPreference = 'Stop'
$request = Get-Content -LiteralPath $InputPath -Raw -Encoding UTF8 | ConvertFrom-Json
try {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.Media.SpeechSynthesis.SpeechSynthesizer, Windows.Media.SpeechSynthesis, ContentType=WindowsRuntime]
    $null = [Windows.Storage.Streams.DataReader, Windows.Storage.Streams, ContentType=WindowsRuntime]
    $awaitMethod = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.IsGenericMethod -and $_.GetGenericArguments().Count -eq 1 -and $_.GetParameters().Count -eq 1 } | Select-Object -First 1
    function Await-WinRT($Operation, [Type]$ResultType) {
        $task = $awaitMethod.MakeGenericMethod($ResultType).Invoke($null, @($Operation))
        $task.Wait()
        return $task.Result
    }
    $voice = [Windows.Media.SpeechSynthesis.SpeechSynthesizer]::AllVoices | Where-Object { $_.Language -like 'tr-*' -and $_.Gender.ToString() -eq 'Male' } | Select-Object -First 1
    if (-not $voice) { throw 'Turkish male Windows voice is not installed.' }
    $synth = New-Object Windows.Media.SpeechSynthesis.SpeechSynthesizer
    $synth.Voice = $voice
    $audio = Await-WinRT ($synth.SynthesizeTextToStreamAsync([string]$request.text)) ([Windows.Media.SpeechSynthesis.SpeechSynthesisStream])
    $reader = New-Object Windows.Storage.Streams.DataReader($audio)
    $null = Await-WinRT ($reader.LoadAsync([uint32]$audio.Size)) ([uint32])
    $bytes = New-Object byte[] ([int]$audio.Size)
    $reader.ReadBytes($bytes)
    [IO.File]::WriteAllBytes([string]$request.output, $bytes)
    $reader.Dispose()
    $synth.Dispose()
    [IO.File]::WriteAllText([string]$request.output + '.ready', 'tr-male')
} catch {
    [IO.File]::WriteAllText([string]$request.output + '.error', $_.Exception.Message)
    exit 1
}
