@echo off
setlocal
set "EDITOR=%~1"
if "%EDITOR%"=="" (
  echo Kullanim: WINDOWS_GODOT_TEST.bat "C:\path\Godot_v4.7.1-stable_win64.exe"
  echo Godot exe dosyasini bu BAT uzerine de surukleyebilirsin.
  pause
  exit /b 2
)
set "PROJ=%~dp0.."
echo [1/2] Import + Godot GDScript parse kontrolu
"%EDITOR%" --headless --path "%PROJ%" --editor --quit > "%PROJ%\godot_import_log.txt" 2>&1
set "R1=%ERRORLEVEL%"
echo [2/2] Headless 120 frame acilis kontrolu
"%EDITOR%" --headless --path "%PROJ%" --quit-after 120 > "%PROJ%\godot_run_log.txt" 2>&1
set "R2=%ERRORLEVEL%"
echo Editor sonuc: %R1%
echo Oyun sonuc: %R2%
echo Log: godot_import_log.txt ve godot_run_log.txt
if not "%R1%"=="0" echo HATA: Editor parse/import basarisiz.
if not "%R2%"=="0" echo HATA: Oyun acilisi basarisiz.
pause
endlocal
