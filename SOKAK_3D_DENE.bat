@echo off
cd /d "%~dp0"
set "GODOT_EXE=%USERPROFILE%\Desktop\Godot_v4.7.1-stable_win64.exe"
if exist "%GODOT_EXE%" goto launch
where godot >nul 2>nul
if errorlevel 1 (
 echo Godot 4.7 bulunamadi. Godot exe dosyasini Masaustune koyun.
 pause
 exit /b 1
)
set "GODOT_EXE=godot"
:launch
"%GODOT_EXE%" --path . --rendering-method forward_plus res://experiments/street3d/playable_street.tscn %*
if errorlevel 1 pause