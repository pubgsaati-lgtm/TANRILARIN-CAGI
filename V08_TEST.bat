@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - V0.8 GOTIK HUD TEST
set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "CONFIG_FILE=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
set "GODOT_EXE="
if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%~P" set "GODOT_EXE=%%~P"
if not defined GODOT_EXE (
 echo Godot.exe bulunamadi. Once OYNA.bat ile Godot'u sec.
 pause
 exit /b 2
)
echo [1/4] Godot import ve GDScript kontrol...
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import > "%GAME_DIR%\V08_IMPORT.log" 2>&1
if errorlevel 1 goto FAIL
echo [2/4] V0.8 HUD testi...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV08.gd > "%GAME_DIR%\V08_TEST.log" 2>&1
if errorlevel 1 goto FAIL
echo [3/4] V0.7 oyun mekanikleri regresyonu...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV07.gd > "%GAME_DIR%\V08_V07_REGRESSION.log" 2>&1
if errorlevel 1 goto FAIL
echo [4/4] V0.6 iklim testi...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV06.gd > "%GAME_DIR%\V08_V06_REGRESSION.log" 2>&1
if errorlevel 1 goto FAIL
echo V0.8 HUD TEST PASS
type "%GAME_DIR%\V08_TEST.log"
pause
exit /b 0
:FAIL
echo.
echo V0.8 TEST FAIL. Bu loglari gonder:
echo V08_IMPORT.log V08_TEST.log V08_V07_REGRESSION.log V08_V06_REGRESSION.log
if exist "%GAME_DIR%\V08_IMPORT.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" "%GAME_DIR%\V08_IMPORT.log"
if exist "%GAME_DIR%\V08_TEST.log" type "%GAME_DIR%\V08_TEST.log"
if exist "%GAME_DIR%\V08_V07_REGRESSION.log" type "%GAME_DIR%\V08_V07_REGRESSION.log"
if exist "%GAME_DIR%\V08_V06_REGRESSION.log" type "%GAME_DIR%\V08_V06_REGRESSION.log"
pause
exit /b 1
