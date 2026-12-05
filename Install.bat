@echo off
setlocal
set "VERSION=12b (desktop shortcuts fix)"
rem Copies the "maxrank" mod into Call of Duty 4's Mods folder.
rem Program Files needs admin rights, so this asks for them once.

if not exist "%~dp0maxrank\z_maxrank.iwd" (
    echo The mod files are missing next to Install.bat.
    echo Unzip CoD4-MaxRank.zip first ^(right-click ^> Extract All^),
    echo then run Install.bat from the extracted folder.
    pause
    exit /b 1
)

net session >nul 2>&1
if not errorlevel 1 goto :admin
echo Asking for admin rights to copy into the game folder...
powershell -NoProfile -Command "try { Start-Process -FilePath '%~f0' -Verb RunAs -Wait } catch { exit 1 }"
if errorlevel 1 (
    echo Admin rights were not given. Nothing was installed.
    pause
    exit /b 1
)
rem The admin window made the shortcuts on its own desktop. Make them here too,
rem in case an administrator account (a different desktop) approved the prompt.
call :findgame
if defined GAME if exist "%GAME%\Server-Control.bat" call :shortcuts
exit /b 0

:admin
call :findgame
if not defined GAME (
    echo Could not find Call of Duty 4 automatically.
    set /p "GAME=Paste the folder that contains iw3mp.exe: "
)
if not exist "%GAME%\iw3mp.exe" (
    echo iw3mp.exe was not found in "%GAME%". Nothing was installed.
    pause
    exit /b 1
)

set "DEST=%GAME%\Mods\maxrank"
if not exist "%DEST%" mkdir "%DEST%"

rem Keep the old server config (passwords etc.) as a backup if it is different
set "BACKUP="
if exist "%DEST%\maxrank_server.cfg" (
    fc /b "%~dp0maxrank\maxrank_server.cfg" "%DEST%\maxrank_server.cfg" >nul 2>&1
    if errorlevel 1 (
        copy /Y "%DEST%\maxrank_server.cfg" "%DEST%\maxrank_server.cfg.bak" >nul
        set "BACKUP=1"
    )
)

rem Passwords live in passwords.cfg, which is created once and never overwritten.
rem On the first install of this version, move them over from the old config.
set "PWMOVED="
if exist "%DEST%\passwords.cfg" goto :pwdone
copy /Y "%~dp0maxrank\passwords.cfg" "%DEST%\passwords.cfg" >nul || goto :fail
if not exist "%DEST%\maxrank_server.cfg" goto :pwdone
findstr /b /c:"set rcon_password" /c:"set g_password" /c:"set sv_privateClients" /c:"set sv_privatePassword" "%DEST%\maxrank_server.cfg" > "%TEMP%\maxrank_pw.cfg"
if errorlevel 1 goto :pwdone
> "%DEST%\passwords.cfg" echo // Server passwords (maxrank mod), moved here from maxrank_server.cfg.
>> "%DEST%\passwords.cfg" echo // Install.bat never overwrites this file.
type "%TEMP%\maxrank_pw.cfg" >> "%DEST%\passwords.cfg"
del "%TEMP%\maxrank_pw.cfg" >nul 2>&1
set "PWMOVED=1"
:pwdone

copy /Y "%~dp0maxrank\z_maxrank.iwd" "%DEST%\z_maxrank.iwd" >nul || goto :fail
copy /Y "%~dp0maxrank\maxrank_server.cfg" "%DEST%\maxrank_server.cfg" >nul || goto :fail
copy /Y "%~dp0maxrank\mode_*.cfg" "%DEST%\" >nul || goto :fail
copy /Y "%~dp0Play-MaxRank.bat" "%GAME%\Play-MaxRank.bat" >nul || goto :fail
copy /Y "%~dp0Start-MaxRank-Server.bat" "%GAME%\Start-MaxRank-Server.bat" >nul || goto :fail
copy /Y "%~dp0Edit-Server-Config.bat" "%GAME%\Edit-Server-Config.bat" >nul || goto :fail
copy /Y "%~dp0Server-Control.bat" "%GAME%\Server-Control.bat" >nul || goto :fail
copy /Y "%~dp0MaxRank-Server-Control.ps1" "%GAME%\MaxRank-Server-Control.ps1" >nul || goto :fail

rem Desktop shortcuts (replaced on every install, so they always point to this version)
call :shortcuts

echo.
echo Installed maxrank mod version %VERSION%
echo   to "%DEST%"
echo.
echo Server config:  %DEST%\maxrank_server.cfg
echo EASIEST: Server-Control.bat in the game folder opens a settings window
echo ^(Gun Game, maps, mode, passwords, start/stop server, bots^).
echo Or edit the files by hand with Edit-Server-Config.bat
echo ^(it opens Notepad with admin rights so Save works^).
echo Passwords:      %DEST%\passwords.cfg  ^(kept on every update^)
if defined PWMOVED echo Your passwords were moved there from your old server config.
if defined BACKUP echo Your previous server config was saved as maxrank_server.cfg.bak
echo.
if defined SHORTCUTS (
    echo Desktop shortcuts:
    echo   COD4 MAXRANK          play with the mod
    echo   COD4 MAXRANK SERVU    start the dedicated server
    echo   COD4 MAXRANK CONTROL  server settings, start/stop, bots
) else (
    echo Could not make desktop shortcuts. Use the .bat files in the game folder:
    echo   Play-MaxRank.bat, Start-MaxRank-Server.bat, Server-Control.bat
)
echo If a server is already running, close it and start it again.
pause
exit /b 0

:fail
echo.
echo Copy failed. Close the game and any running server, then try again.
pause
exit /b 1

:findgame
set "GAME="
for /f "tokens=2,*" %%A in ('reg query "HKLM\SOFTWARE\WOW6432Node\Activision\Call of Duty 4" /v InstallPath 2^>nul ^| find "InstallPath"') do set "GAME=%%B"
if not defined GAME if exist "C:\Program Files (x86)\Activision\Call of Duty 4 - Modern Warfare\iw3mp.exe" set "GAME=C:\Program Files (x86)\Activision\Call of Duty 4 - Modern Warfare"
if not defined GAME if exist "C:\Program Files (x86)\Steam\steamapps\common\Call of Duty 4\iw3mp.exe" set "GAME=C:\Program Files (x86)\Steam\steamapps\common\Call of Duty 4"
if defined GAME if not exist "%GAME%\iw3mp.exe" set "GAME="
exit /b 0

:shortcuts
set "SHORTCUTS="
set "MR_GAME=%GAME%"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$w = New-Object -ComObject WScript.Shell; $g = $env:MR_GAME; $d = [Environment]::GetFolderPath('Desktop'); foreach ($s in @(@('COD4 MAXRANK','Play-MaxRank.bat','Play CoD4 with the maxrank mod'), @('COD4 MAXRANK SERVU','Start-MaxRank-Server.bat','Start the maxrank dedicated server'), @('COD4 MAXRANK CONTROL','Server-Control.bat','Maxrank server settings, start/stop, bots'))) { $l = $w.CreateShortcut((Join-Path $d ($s[0] + '.lnk'))); $l.TargetPath = (Join-Path $g $s[1]); $l.WorkingDirectory = $g; $l.IconLocation = (Join-Path $g 'iw3mp.exe') + ',0'; $l.Description = $s[2]; $l.WindowStyle = 7; $l.Save() }" && set "SHORTCUTS=1"
exit /b 0
