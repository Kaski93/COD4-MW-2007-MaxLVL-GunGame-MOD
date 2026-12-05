@echo off
rem Starts a CoD4 dedicated server with the maxrank mod.
rem Settings (name, passwords, start map, rotation): Mods\maxrank\maxrank_server.cfg
rem dedicated 1 = LAN (use with Radmin VPN / ZeroTier), 2 = Internet (forward UDP 28960)
cd /d "%~dp0"
if not exist "iw3mp.exe" (
    echo Run Install.bat first, then use the Start-MaxRank-Server.bat inside the game folder.
    pause
    exit /b 1
)
start "" "iw3mp.exe" +set dedicated 1 +set net_port 28960 +set fs_game mods/maxrank +exec maxrank_server.cfg +map_rotate
