@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - V0.5 TEST
set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
set "CONFIG_FILE=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
set "GODOT_EXE="
if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%~P" set "GODOT_EXE=%%~P"
if not defined GODOT_EXE (
 echo Godot EXE bulunamadi. Once OYNA.bat dosyasindan Godot'u sec.
 pause
 exit /b 2
)
echo [1/2] GDScript ve kaynaklar iceri aktariliyor.
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import > "%GAME_DIR%\V05_IMPORT.log" 2>&1
if errorlevel 1 goto FAILED
echo [2/2] V0.5 kelime, NPC, hava, gorev smoke testi...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --script res://tests/SmokeV05.gd > "%GAME_DIR%\V05_TEST.log" 2>&1
if errorlevel 1 goto FAILED
echo V0.5 TEST PASS
type "%GAME_DIR%\V05_TEST.log"
pause
exit /b 0
:FAILED
echo V0.5 TEST FAIL - V05_IMPORT.log ve V05_TEST.log dosyalarini gonder.
if exist "%GAME_DIR%\V05_IMPORT.log" findstr /I /C:"ERROR:" /C:"Parse Error" /C:"SCRIPT ERROR" "%GAME_DIR%\V05_IMPORT.log"
if exist "%GAME_DIR%\V05_TEST.log" type "%GAME_DIR%\V05_TEST.log"
pause
exit /b 1
