@echo off
rem Opens a maxrank server file in Notepad with admin rights,
rem so saving into Program Files works. Restart the server after saving.
set "DIR=%~dp0Mods\maxrank"
if not exist "%DIR%\maxrank_server.cfg" (
    echo Run Install.bat first, then use the Edit-Server-Config.bat inside the game folder.
    pause
    exit /b 1
)

echo Which file do you want to edit?
echo   1 = Server settings  ^(Gun Game, limits, mode^)
echo   2 = Passwords
echo   3 = Gun Game maps    ^(mode_gungame.cfg^)
echo   4 = TDM maps         ^(mode_tdm.cfg^)
echo   5 = Mixed maps       ^(mode_mixed.cfg^)
choice /c 12345 /n /m "Press 1-5: "
if errorlevel 5 set "CFG=%DIR%\mode_mixed.cfg" & goto :open
if errorlevel 4 set "CFG=%DIR%\mode_tdm.cfg" & goto :open
if errorlevel 3 set "CFG=%DIR%\mode_gungame.cfg" & goto :open
if errorlevel 2 set "CFG=%DIR%\passwords.cfg" & goto :open
set "CFG=%DIR%\maxrank_server.cfg"

:open
if not exist "%CFG%" (
    echo "%CFG%" does not exist yet. Run the newest Install.bat first.
    pause
    exit /b 1
)
powershell -NoProfile -Command "Start-Process -FilePath notepad.exe -ArgumentList ('\"' + $env:CFG + '\"') -Verb RunAs"
