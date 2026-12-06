@echo off
rem Starts CoD4 multiplayer with the maxrank mod loaded.
rem Works when this file sits in the game folder (Install.bat puts a copy there).
rem maxrank_ver tells the server which mod version you have (Server Control > Players).
cd /d "%~dp0"
if not exist "iw3mp.exe" (
    echo Run Install.bat first, then use the Play-MaxRank.bat inside the game folder.
    pause
    exit /b 1
)
start "" "iw3mp.exe" +set fs_game mods/maxrank +setu maxrank_ver 13
