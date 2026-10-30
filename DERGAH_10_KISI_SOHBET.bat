@echo off
setlocal
cd /d "%~dp0"
echo 10 kisilik dergah sohbet denemesi aciliyor...
echo Normal kaydiniz degismez. Megafon, mikrofon ve hoparlor hazirdir.
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0SOHBET_DENEMESI.ps1"
if errorlevel 1 (
 echo Deneme acilamadi. Yukaridaki hata mesajini kontrol edin.
 pause
 exit /b 1
)
endlocal
