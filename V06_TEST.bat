@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - V0.6 IKLIM TESTI
set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "CONFIG_FILE=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
set "GODOT_EXE="
if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%~P" set "GODOT_EXE=%%~P"
if not defined GODOT_EXE (
 echo Godot.exe yolu bulunamadi. Once OYNA.bat ile Godot'u sec.
 pause
 exit /b 2
)
echo [1/2] Godot import ve GDScript kontrolu...
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import > "%GAME_DIR%\V06_IMPORT.log" 2>&1
if errorlevel 1 goto FAIL
echo [2/2] V0.6 iklim ve gun/gece smoke testi...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV06.gd > "%GAME_DIR%\V06_TEST.log" 2>&1
if errorlevel 1 goto FAIL
echo V0.6 TEST PASS!
type "%GAME_DIR%\V06_TEST.log"
pause
exit /b 0
:FAIL
echo V0.6 TEST FAIL. Lutfen V06_IMPORT.log ve V06_TEST.log dosyalarini gonder.
if exist "%GAME_DIR%\V06_IMPORT.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" "%GAME_DIR%\V06_IMPORT.log"
if exist "%GAME_DIR%\V06_TEST.log" type "%GAME_DIR%\V06_TEST.log"
pause
exit /b 1
