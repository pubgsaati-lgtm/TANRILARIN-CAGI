@echo off
setlocal
cd /d "%~dp0"
title TANRILARIN CAGI - TOOLKIT / Asset Studio
where node >nul 2>&1
if errorlevel 1 (
 echo [HATA] Node.js bulunamadi. Node.js kurulu olmali ve PATH uzerinde gorunmeli.
 echo Tarayicidan dogrudan file:// ile acmak asset taramasini calistirmaz.
 pause
 exit /b 1
)
echo.
echo Proje PNG klasoru her Toolkit acilisinda okunacak.
echo Yeni PNG eklenince Asset klasorunu tekrar tara butonuna bas.
echo Tarayici: http://127.0.0.1:8765/toolkit/bridge.html
echo Kapatmak icin bu pencerede Ctrl+C.
echo.
start "" "http://127.0.0.1:8765/toolkit/bridge.html"
node tools\asset-studio.cjs
echo.
echo Bu baslatma penceresi tamamlandi. Yukaridaki sunucu durumuna bak.
pause
