@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - V0.7 BUYUK GUNCELLEME TESTI
set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "CONFIG_FILE=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
set "GODOT_EXE="
if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%~P" set "GODOT_EXE=%%~P"
if not defined GODOT_EXE (
 echo Godot.exe bulunamadi. Once OYNA.bat ile Godot'u tanit.
 pause
 exit /b 2
)
echo V0.7 [1/4] Godot import ve GDScript kontrolu...
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import > "%GAME_DIR%\V07_IMPORT.log" 2>&1
if errorlevel 1 goto FAIL
echo V0.7 [2/4] V0.7 smoke test...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV07.gd > "%GAME_DIR%\V07_TEST.log" 2>&1
if errorlevel 1 goto FAIL
echo V0.7 [3/4] V0.6 geriye donuk test...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV06.gd > "%GAME_DIR%\V07_REGRESSION.log" 2>&1
if errorlevel 1 goto FAIL
echo V0.7 [4/4] V0.5 geriye donuk test...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV05.gd > "%GAME_DIR%\V07_V05_REGRESSION.log" 2>&1
if errorlevel 1 goto FAIL
echo.
echo V0.7 + V0.6 + V0.5 TEST PASS!
type "%GAME_DIR%\V07_TEST.log"
pause
exit /b 0
:FAIL
echo.
echo HATA: Testlerden biri basarisiz. Asagidaki loglardan ilgili olanlari gonder.
echo V07_IMPORT.log V07_TEST.log V07_REGRESSION.log V07_V05_REGRESSION.log
if exist "%GAME_DIR%\V07_IMPORT.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" "%GAME_DIR%\V07_IMPORT.log"
if exist "%GAME_DIR%\V07_TEST.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" /C:"V0.7 SMOKE FAIL:" "%GAME_DIR%\V07_TEST.log"
if exist "%GAME_DIR%\V07_REGRESSION.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" "%GAME_DIR%\V07_REGRESSION.log"
if exist "%GAME_DIR%\V07_V05_REGRESSION.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" "%GAME_DIR%\V07_V05_REGRESSION.log"
pause
exit /b 1
