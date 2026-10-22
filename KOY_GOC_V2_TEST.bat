@echo off
setlocal
title TANRILARIN CAGI - KOY GOC V2 TEST
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\KoyGocVisualTest.ps1" %*
set "RC=%ERRORLEVEL%"
echo.
if "%RC%"=="0" (
  echo GOC V2 kod ve Godot headless testleri tamamlandi. Gercek oyun testi yine gerekli.
) else (
  echo [HATA] GOC V2 testlerinde sorun goruldu. .test-runs klasorundeki son loglara bak.
)
pause
exit /b %RC%
