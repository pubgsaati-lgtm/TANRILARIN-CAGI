@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0V08_TEST.ps1" %*
if errorlevel 1 (
    echo TEST BASARISIZ. Yukaridaki hata ve log yolunu kontrol edin.
    pause
    exit /b 1
)
pause
