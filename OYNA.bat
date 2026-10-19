@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0"
set "GAME_DIR=%~dp0"
set "CONFIG_DIR=%LOCALAPPDATA%\TANRILARIN-CAGI"
set "CONFIG_FILE=%CONFIG_DIR%\godot_exe.txt"
set "GODOT_EXE="
if not "%~1"=="" if exist "%~1" set "GODOT_EXE=%~f1"
if not defined GODOT_EXE if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%P" set "GODOT_EXE=%%P"
if not defined GODOT_EXE for %%N in (godot.exe godot4.exe Godot.exe Godot_v4.7.1-stable_win64.exe) do if not defined GODOT_EXE for /f "delims=" %%P in ('where %%N 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%P"
if not defined GODOT_EXE for %%P in ("%GAME_DIR%Godot*.exe" "%USERPROFILE%\Desktop\Godot*.exe" "%USERPROFILE%\Downloads\Godot*.exe") do if not defined GODOT_EXE if exist "%%~fP" set "GODOT_EXE=%%~fP"
if not defined GODOT_EXE (
 echo Godot 4.7.x bulunamadi. Bir kez Godot EXE yolunu gir.
 set /p "GODOT_EXE=Godot EXE tam yolu: "
)
set "GODOT_EXE=%GODOT_EXE:"=%"
if not exist "%GODOT_EXE%" (
 echo [HATA] Godot EXE bulunamadi. EXE dosyasini OYNA.bat ustune surukleyebilirsin.
 pause
 exit /b 2
)
if not exist "%CONFIG_DIR%" mkdir "%CONFIG_DIR%"
>"%CONFIG_FILE%" echo(%GODOT_EXE%
if not exist "%GAME_DIR%.godot\imported" (
 echo [Ilk acilis] Godot assetleri import ediliyor.
 "%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import --quit
 if errorlevel 1 (
  echo [HATA] Import basarisiz. GODOT_HATA_TEST.bat ile log olustur.
  pause
  exit /b 1
 )
)
start "" "%GODOT_EXE%" --path "%GAME_DIR%"
exit /b 0
