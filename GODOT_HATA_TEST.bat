@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - HATA KONTROL
set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "CONFIG_FILE=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
set "GODOT_EXE="
if not "%~1"=="" if exist "%~1" set "GODOT_EXE=%~f1"
if not defined GODOT_EXE if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%~P" set "GODOT_EXE=%%~P"
if not defined GODOT_EXE (
  echo [HATA] Godot yolu yok. Once OYNA.bat calistirip Godot .exe sec.
  pause
  exit /b 2
)
if not exist "%GAME_DIR%\project.godot" (
  echo [HATA] project.godot bulunamadi.
  pause
  exit /b 2
)
echo [1/2] Ilk import ve GDScript parse kontrolu...
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import > "%GAME_DIR%\GODOT_IMPORT_HATA.log" 2>&1
set "IMPORT_CODE=%ERRORLEVEL%"
if not "%IMPORT_CODE%"=="0" goto SHOW_LOGS
findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"No loader found" /C:"Unrecognized file extension" "%GAME_DIR%\GODOT_IMPORT_HATA.log" >nul 2>&1
if not errorlevel 1 (
  set "IMPORT_CODE=1"
  goto SHOW_LOGS
)
echo [2/2] Sahne acilis testi (120 frame)...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --quit-after 120 > "%GAME_DIR%\GODOT_ACILIS_HATA.log" 2>&1
set "RUN_CODE=%ERRORLEVEL%"
if "%RUN_CODE%"=="0" (
  findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" "%GAME_DIR%\GODOT_ACILIS_HATA.log" >nul 2>&1
  if not errorlevel 1 set "RUN_CODE=1"
)
goto SHOW_LOGS
:SHOW_LOGS
if not defined RUN_CODE set "RUN_CODE=1"
echo.
echo Import cikis kodu: %IMPORT_CODE%
echo Oyun cikis kodu: %RUN_CODE%
echo.
echo GODOT_IMPORT_HATA.log ve GODOT_ACILIS_HATA.log dosyalarini gonder.
echo.
if exist "%GAME_DIR%\GODOT_IMPORT_HATA.log" (
  findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" "%GAME_DIR%\GODOT_IMPORT_HATA.log"
)
if exist "%GAME_DIR%\GODOT_ACILIS_HATA.log" (
  findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" "%GAME_DIR%\GODOT_ACILIS_HATA.log"
)
pause
if not "%IMPORT_CODE%"=="0" exit /b 1
if not "%RUN_CODE%"=="0" exit /b 1
exit /b 0
