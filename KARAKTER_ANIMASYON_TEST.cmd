@echo off
setlocal
set "founderGodot="
for %%G in ("%USERPROFILE%\Desktop\Godot*.exe") do if exist "%%~fG" set "founderGodot=%%~fG"
if not defined founderGodot (
  echo Godot bulunamadi. Godot calistiricisini masaustune koyun.
  pause
  exit /b 1
)
"%founderGodot%" --path "%~dp0." --script res://tools/FounderAnimationPreview.gd
