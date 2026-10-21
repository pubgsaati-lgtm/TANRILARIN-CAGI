@echo off
setlocal EnableExtensions DisableDelayedExpansion
title TANRILARIN CAGI - OYNA

rem Always use this repository. Do not modify other games or Git folders.
set "GAME_DIR=%~dp0"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
cd /d "%GAME_DIR%"
if not exist "%GAME_DIR%\project.godot" (
  echo [HATA] project.godot bulunamadi.
  echo Bu BAT dosyasi oyunun kok klasorunde olmali.
  pause
  exit /b 2
)

set "CONFIG_DIR=%LOCALAPPDATA%\TANRILARIN-CAGI"
set "CONFIG_FILE=%CONFIG_DIR%\godot_exe.txt"
set "GODOT_EXE="
if not exist "%CONFIG_DIR%" mkdir "%CONFIG_DIR%" 2>nul

rem Godot executable can be dragged onto OYNA.bat once.
if not "%~1"=="" if exist "%~1" set "GODOT_EXE=%~f1"

rem Prefer remembered path from previous successful selection.
if not defined GODOT_EXE if exist "%CONFIG_FILE%" for /f "usebackq delims=" %%P in ("%CONFIG_FILE%") do if exist "%%~P" set "GODOT_EXE=%%~P"

rem Look for standard Godot executables on PATH.
if not defined GODOT_EXE for %%N in (godot.exe godot4.exe Godot.exe) do if not defined GODOT_EXE for /f "delims=" %%P in ('where %%N 2^>nul') do if not defined GODOT_EXE set "GODOT_EXE=%%P"

rem Look in common Windows directories; allow all Godot version names.
if not defined GODOT_EXE for %%P in ("%GAME_DIR%\Godot*.exe" "%USERPROFILE%\Desktop\Godot*.exe" "%USERPROFILE%\Downloads\Godot*.exe" "%ProgramFiles%\Godot\Godot*.exe") do if not defined GODOT_EXE if exist "%%~fP" set "GODOT_EXE=%%~fP"

rem Never close silently if Godot cannot be found: display a file picker.
if not defined GODOT_EXE call :SELECT_GODOT

if not defined GODOT_EXE (
  echo [HATA] Godot secilmedi. OYNA.bat tekrar calistir ve Godot .exe sec.
  pause
  exit /b 2
)
set "GODOT_EXE=%GODOT_EXE:"=%"
if not exist "%GODOT_EXE%" (
  echo [HATA] Bu yolda Godot yok: "%GODOT_EXE%"
  echo Godot .exe dosyasini OYNA.bat uzerine surukleyerek de tanitabilirsin.
  pause
  exit /b 2
)

>"%CONFIG_FILE%" echo(%GODOT_EXE%
echo Godot: "%GODOT_EXE%"
echo Oyun:  "%GAME_DIR%"

rem Import assets only the first time. Subsequent runs launch the game directly.
if not exist "%GAME_DIR%\.godot\imported" (
  echo [ILK CALISTIRMA] Godot assetleri iceri aktariliyor...
  "%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --import > "%GAME_DIR%\GODOT_IMPORT_HATA.log" 2>&1
  if errorlevel 1 goto IMPORT_FAILED
)

rem Compile project scripts before launching. Preserve all game saves and existing logs.
echo [KONTROL] GDScript dosyalari Godot ile kontrol ediliyor...
set "CHECK_LOG=%GAME_DIR%\GODOT_DERLEME_KONTROL.log"
"%GODOT_EXE%" --headless --editor --path "%GAME_DIR%" --quit > "%CHECK_LOG%" 2>&1
if errorlevel 1 goto CODE_FAILED
findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"Could not resolve script" /C:"Failed to load script" "%CHECK_LOG%" >nul 2>&1
if not errorlevel 1 goto CODE_FAILED

echo [BASLATILIYOR] Editor/F5 gerekmiyor.
echo Oyun acilmazsa bu klasordeki GODOT_OYNA_HATA.log dosyasini gonder.
if exist "%GAME_DIR%\GODOT_OYNA_HATA.log" del /q "%GAME_DIR%\GODOT_OYNA_HATA.log" >nul 2>&1
start "" /wait "%GODOT_EXE%" --path "%GAME_DIR%" --log-file "%GAME_DIR%\GODOT_OYNA_HATA.log"
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" goto GAME_FAILED
if exist "%GAME_DIR%\GODOT_OYNA_HATA.log" (
  findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" "%GAME_DIR%\GODOT_OYNA_HATA.log" >nul 2>&1
  if not errorlevel 1 goto GAME_FAILED
)
exit /b 0

:CODE_FAILED
echo.
echo [HATA] Godot derleme kontrolu basarisiz. Oyun kayitlari degistirilmedi.
echo Hatalar:
findstr /N /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"Could not resolve script" /C:"Failed to load script" "%CHECK_LOG%"
echo.
echo [AYRINTI] Son 80 derleme gunlugu satiri:
powershell.exe -NoProfile -Command "Get-Content -LiteralPath '%CHECK_LOG%' -Tail 80"
echo.
echo Tam hata kaydi: "%CHECK_LOG%"
echo Bu log dosyasini gonder. Mevcut .godot ve user:// kayitlarini SILME.
pause
exit /b 1

:IMPORT_FAILED
echo.
echo [HATA] Ilk Godot import islemi basarisiz.
echo GODOT_IMPORT_HATA.log dosyasini gonder.
if exist "%GAME_DIR%\GODOT_IMPORT_HATA.log" type "%GAME_DIR%\GODOT_IMPORT_HATA.log"
pause
exit /b 1

:GAME_FAILED
echo.
echo [HATA] Oyun acilamadi veya Godot hata kaydetti. Cikis kodu: %RESULT%
echo GODOT_OYNA_HATA.log dosyasini gonder.
if exist "%GAME_DIR%\GODOT_OYNA_HATA.log" (
  findstr /I /C:"SCRIPT ERROR:" /C:"Parse Error:" /C:"ERROR:" "%GAME_DIR%\GODOT_OYNA_HATA.log"
)
pause
exit /b 1

:SELECT_GODOT
echo Godot otomatik bulunamadi. Acilacak pencerede Godot .exe dosyasini sec.
set "PICK_FILE=%TEMP%\TANRILARIN_CAGI_GODOT_%RANDOM%.txt"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%GAME_DIR%\tools\GODOT_SEC.ps1" > "%PICK_FILE%"
if exist "%PICK_FILE%" for /f "usebackq delims=" %%P in ("%PICK_FILE%") do if not defined GODOT_EXE set "GODOT_EXE=%%P"
if exist "%PICK_FILE%" del /q "%PICK_FILE%" >nul 2>&1
exit /b 0
