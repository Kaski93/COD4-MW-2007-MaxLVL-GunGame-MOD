@echo off
rem Opens the MaxRank Server Control window (settings, start/stop, bots).
if not exist "%~dp0MaxRank-Server-Control.ps1" (
    echo Run Install.bat first, then use the Server-Control.bat inside the game folder.
    pause
    exit /b 1
)
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0MaxRank-Server-Control.ps1"
