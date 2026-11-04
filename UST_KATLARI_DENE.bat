@echo off
cd /d "%~dp0"
set "APPDATA=%~dp0.test-runs\upper-demo\user"
set "LOCALAPPDATA=%~dp0.test-runs\upper-demo\local"
for %%G in ("%USERPROFILE%\Desktop\Godot*.exe") do (
 "%%~fG" --path "%~dp0." --script res://tests/AnatolianHouseDemo.gd -- --upper
 exit /b
)
echo Godot Desktop klasorunde bulunamadi.
pause
