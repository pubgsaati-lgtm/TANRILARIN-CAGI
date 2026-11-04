@echo off
cd /d "%~dp0"
set "APPDATA=%~dp0.test-runs\cutaway-demo\user"
set "LOCALAPPDATA=%~dp0.test-runs\cutaway-demo\local"
for %%G in ("%USERPROFILE%\Desktop\Godot*.exe") do (
 "%%~fG" --path "%~dp0." --script res://tests/CutawayHouseDemo.gd
 exit /b
)
echo Godot Desktop klasorunde bulunamadi.
pause
