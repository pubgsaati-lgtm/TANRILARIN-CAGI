@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"
set "GAME_DIR=%~dp0"
set "CONFIG_FILE=%LOCALAPPDATA%\TANRILARIN-CAGI\godot_exe.txt"
set "GODOT_EXE="
if not "%~1"=="" if exist "%~1" set "GODOT_EXE=%~f1"
if not defined GODOT_EXE if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%P" set "GODOT_EXE=%%P"
if not exist "%GODOT_EXE%" (
 echo Once OYNA.bat ile Godot yolunu tanit.
 pause
 exit /b 2
)
echo [1/2] Import ve GDScript kontrolu...
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import --quit > "%GAME_DIR%GODOT_IMPORT_HATA.log" 2>&1
set "R1=%ERRORLEVEL%"
echo [2/2] 120 frame baslatma testi...
"%GODOT_EXE%" --headless --path "%GAME_DIR%" --quit-after 120 > "%GAME_DIR%GODOT_ACILIS_HATA.log" 2>&1
set "R2=%ERRORLEVEL%"
echo Import: %R1% - Oyun: %R2%
echo Loglar: GODOT_IMPORT_HATA.log ve GODOT_ACILIS_HATA.log
pause
