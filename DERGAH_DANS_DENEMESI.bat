@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0SOHBET_DENEMESI.ps1" -Dans
if errorlevel 1 pause
