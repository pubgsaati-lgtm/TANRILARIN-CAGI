@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - FULL REGRESSION
cd /d "%~dp0"
set "GODOT_EXE="
if not "%~1"=="" if exist "%~1" set "GODOT_EXE=%~f1"
set "REMEMBERED=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
if not defined GODOT_EXE if exist "%REMEMBERED%" for /f "usebackq delims=" %%P in ("%REMEMBERED%") do if exist "%%~P" set "GODOT_EXE=%%~P"
if not defined GODOT_EXE for %%F in ("%USERPROFILE%\Desktop\Godot*.exe" "%USERPROFILE%\Downloads\Godot*.exe") do if not defined GODOT_EXE if exist "%%~fF" set "GODOT_EXE=%%~fF"
if not defined GODOT_EXE (
 echo Godot 4.7.1 exe dosyasinin tam yolunu gir. Ya da Godot.exe'yi bu BAT'a surukle.
 set /p "GODOT_EXE=Godot.exe tam yol: "
)
set "GODOT_EXE=%GODOT_EXE:"=%"
if not exist "%GODOT_EXE%" (
 echo [HATA] Godot bulunamadi: "%GODOT_EXE%"
 pause
 exit /b 2
)
echo.
echo ================== FULL REGRESSION ===================
echo Godot: "%GODOT_EXE%"
echo Proje: "%CD%"
echo Gercek oyun kayitlari TESTLERDE kullanilmaz.
echo Kod degisiklikleri/yerel Git stash silinmez.
echo =======================================================
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\RunVisualRegression.ps1" -GodotExe "%GODOT_EXE%" -RunName full_acceptance_20261021 -TimeoutSeconds 60
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" (
 echo [FAIL] Tum testler PASS degil. Bu klasordeki manifest ve hata loglarini gonder:
 echo "%~dp0.test-runs\full_acceptance_20261021"
 pause
 exit /b %RESULT%
)
echo [OK] Otomatik regresyon komutu hata kodu 0 ile bitti.
echo [NOT] Gercek Windows GPU ve oyuncu davranisi henuz manueldir.
echo [MANUEL] Ayri test profiliyle kabul testini baslatmak icin E tusla.
choice /c EH /n /m "[E] Manuel oyun testine gec / [H] Simdi bitir: "
if errorlevel 2 (
 pause
 exit /b 0
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\PlayAcceptance.ps1" -GodotExe "%GODOT_EXE%"
echo.
echo Kabul testi oynandiktan sonra gozlemler ve loglar incelenmeden final PASS verilmez.
pause
exit /b %ERRORLEVEL%
