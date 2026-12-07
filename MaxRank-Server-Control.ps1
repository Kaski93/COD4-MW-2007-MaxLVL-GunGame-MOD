# MaxRank Server Control - settings window for the CoD4 maxrank mod server.
# Lives in the game folder (Install.bat puts it there). Start it with Server-Control.bat.
param(
    [string]$GameDir = $PSScriptRoot,
    [string]$Snapshot = "",      # testing: save a picture of each tab to this folder and exit
    [switch]$NoElevate,
    [switch]$NoGui               # testing: only load the functions
)

$ErrorActionPreference = "Stop"

# Saving into Program Files needs admin rights, so ask once at start.
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin -and -not $NoElevate -and -not $Snapshot -and -not $NoGui) {
    Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList @(
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
        "-File", "`"$PSCommandPath`"", "-GameDir", "`"$GameDir`"")
    exit
}

$Latin1   = [Text.Encoding]::GetEncoding(28591)   # keeps characters like the server name's
$ModDir   = Join-Path $GameDir "Mods\maxrank"
$MainCfg  = Join-Path $ModDir "maxrank_server.cfg"
$PwCfg    = Join-Path $ModDir "passwords.cfg"
$StartBat = Join-Path $GameDir "Start-MaxRank-Server.bat"
$Port     = 28960
$MaxRankVersion = "16"   # this copy's mod version (set by the release build)

$MapNames = [ordered]@{
    mp_backlot = "Backlot"; mp_bloc = "Bloc"; mp_bog = "Bog"; mp_broadcast = "Broadcast"
    mp_carentan = "Chinatown"; mp_cargoship = "Wet Work"; mp_citystreets = "District"
    mp_convoy = "Ambush"; mp_countdown = "Countdown"; mp_crash = "Crash"
    mp_crash_snow = "Winter Crash"; mp_creek = "Creek"; mp_crossfire = "Crossfire"
    mp_farm = "Downpour"; mp_killhouse = "Killhouse"; mp_overgrown = "Overgrown"
    mp_pipeline = "Pipeline"; mp_shipment = "Shipment"; mp_showdown = "Showdown"
    mp_strike = "Strike"; mp_vacant = "Vacant"
}

# Modes for "Load map". Gun Game and Free-for-all are both the dm game type;
# scr_gungame_once tells the mod which one to play (for that map only).
$GameModes = [ordered]@{
    "Gun Game"         = @{ Type = "dm"; GunGame = "1" }
    "Free-for-all"     = @{ Type = "dm"; GunGame = "0" }
    "Team Deathmatch"  = @{ Type = "war" }
    "Search & Destroy" = @{ Type = "sd" }
    "Domination"       = @{ Type = "dom" }
    "Headquarters"     = @{ Type = "koth" }
    "Sabotage"         = @{ Type = "sab" }
}

# ---------------------------------------------------------------- config files

function Read-Cfg([string]$path) {
    if (Test-Path -LiteralPath $path) { return [IO.File]::ReadAllText($path, $Latin1) }
    return ""
}

function Write-Cfg([string]$path, [string]$text) {
    [IO.File]::WriteAllText($path, $text, $Latin1)
}

function Get-CfgValue([string]$text, [string]$name, [string]$default = "") {
    $m = [regex]::Match($text, '(?m)^\s*set\s+' + [regex]::Escape($name) + '\s+"([^"]*)"')
    if ($m.Success) { return $m.Groups[1].Value }
    return $default
}

# Replaces the value of "set <name> "...""; comments on the line stay. Adds the line if missing.
function Set-CfgValue([string]$text, [string]$name, [string]$value) {
    $value = $value -replace '"', ''
    $re = New-Object Text.RegularExpressions.Regex ('(?m)^(\s*set\s+' + [regex]::Escape($name) + '\s+)"[^"]*"')
    if ($re.IsMatch($text)) {
        $eval = [Text.RegularExpressions.MatchEvaluator] { param($m) $m.Groups[1].Value + '"' + $value + '"' }
        return $re.Replace($text, $eval, 1)
    }
    return $text.TrimEnd() + "`r`nset $name `"$value`"`r`n"
}

function Get-Mode([string]$text) {
    $m = [regex]::Match($text, '(?m)^\s*exec\s+mode_(\w+)\.cfg')
    if ($m.Success) { return $m.Groups[1].Value }
    return "gungame"
}

function Set-Mode([string]$text, [string]$mode) {
    $re = '(?m)^(\s*)exec\s+mode_\w+\.cfg'
    if ([regex]::IsMatch($text, $re)) { return [regex]::Replace($text, $re, "`${1}exec mode_$mode.cfg") }
    return $text.TrimEnd() + "`r`nexec mode_$mode.cfg`r`n"
}

# "gametype dm map mp_shipment gametype dm map mp_bloc" -> mp_shipment, mp_bloc
function Get-RotationMaps([string]$modeName) {
    $text = Read-Cfg (Join-Path $ModDir "mode_$modeName.cfg")
    $rot = Get-CfgValue $text "sv_mapRotation"
    return @([regex]::Matches($rot, 'map\s+(\S+)') | ForEach-Object { $_.Groups[1].Value })
}

function Set-RotationMaps([string]$modeName, [string]$gametype, [string[]]$maps) {
    $path = Join-Path $ModDir "mode_$modeName.cfg"
    $rot = ($maps | ForEach-Object { "gametype $gametype map $_" }) -join " "
    Write-Cfg $path (Set-CfgValue (Read-Cfg $path) "sv_mapRotation" $rot)
}

# ---------------------------------------------------------------- server

# The dedicated server's window is titled "CoD4 Console" (the game's is "Call of
# Duty 4"). Windows often hides another process's command line, so the title is
# the main check; a visible "+set dedicated" command line also counts.
function Get-ServerProcess {
    $ids = @{}
    Get-Process -Name iw3mp -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowTitle -eq "CoD4 Console" } |
        ForEach-Object { $ids[$_.Id] = $true }
    try {
        Get-CimInstance Win32_Process -Filter "Name='iw3mp.exe'" -ErrorAction Stop |
            Where-Object { $_.CommandLine -match 'dedicated' } |
            ForEach-Object { $ids[[int]$_.ProcessId] = $true }
    } catch { }
    return @($ids.Keys)
}

function Get-ServerType {
    if ((Test-Path -LiteralPath $StartBat) -and ((Get-Content -LiteralPath $StartBat -Raw) -match 'dedicated 2')) { return 2 }
    return 1
}

function Set-ServerType([int]$type) {
    if (-not (Test-Path -LiteralPath $StartBat)) { return }
    $t = [IO.File]::ReadAllText($StartBat)
    $t = $t -replace '\+set dedicated \d', "+set dedicated $type"
    [IO.File]::WriteAllText($StartBat, $t, (New-Object Text.ASCIIEncoding))
}

function Start-Server {
    $argLine = "+set dedicated $(Get-ServerType) +set net_port $Port +set fs_game mods/maxrank +exec maxrank_server.cfg +map_rotate"
    Start-Process -FilePath (Join-Path $GameDir "iw3mp.exe") -WorkingDirectory $GameDir -ArgumentList $argLine
}

function Stop-Server {
    Get-ServerProcess | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }
}

# Sends a console command to the running server over rcon (UDP, localhost).
# Returns Ok (server answered and accepted the password), Text (its answer
# without colour codes) and Message (a line for the status bar).
$script:LastRcon = [Environment]::TickCount - 10000
function Invoke-Rcon([string]$command, [string]$password = "") {
    $result = [pscustomobject]@{ Ok = $false; Text = ""; Message = "" }
    $pw = $password
    if (-not $pw) { $pw = Get-CfgValue (Read-Cfg $PwCfg) "rcon_password" }
    if (-not $pw) {
        $result.Message = "Set an rcon password on the Server tab (and restart the server) to use live controls."
        return $result
    }
    # CoD4 silently drops an rcon packet that comes less than ~0.5 s after the
    # previous one from the same address, so keep them at least 0.7 s apart.
    $wait = 700 - ([Environment]::TickCount - $script:LastRcon)
    if ($wait -gt 0 -and $wait -le 700) { Start-Sleep -Milliseconds $wait }
    $udp = New-Object Net.Sockets.UdpClient
    try {
        $script:LastRcon = [Environment]::TickCount
        $udp.Client.ReceiveTimeout = 1500
        $bytes = [byte[]](255, 255, 255, 255) + $Latin1.GetBytes("rcon $pw $command")
        [void]$udp.Send($bytes, $bytes.Length, "127.0.0.1", $Port)
        $ep = New-Object Net.IPEndPoint ([Net.IPAddress]::Any, 0)
        $resp = $udp.Receive([ref]$ep)
        $text = $Latin1.GetString($resp, 4, $resp.Length - 4) -replace '^print\n', ''
        # long answers (status, serverinfo) come in several packets
        while ($udp.Client.Poll(300000, [Net.Sockets.SelectMode]::SelectRead)) {
            $resp = $udp.Receive([ref]$ep)
            $text += $Latin1.GetString($resp, 4, $resp.Length - 4) -replace '^print\n', ''
        }
        $result.Text = ($text -replace '\^\d', '').Trim()
        if ($result.Text -match 'Invalid password|Bad rcon') {
            $result.Message = "The server refused the rcon password. If you just changed it, press Save + restart server."
        } else {
            $result.Ok = $true
            $result.Message = "Sent: $command"
        }
    } catch {
        $result.Message = "No answer from the server. Is it running?"
    } finally {
        $udp.Close()
    }
    return $result
}

function Send-Rcon([string]$command) {
    return (Invoke-Rcon $command).Message
}

# Reads a dvar from the running server: answer looks like  "mapname" is:"mp_shipment" default:"..."
function Get-RconDvar([string]$name) {
    $r = Invoke-Rcon $name
    if ($r.Ok -and $r.Text -match 'is:\s*"([^"]*)"') { return $Matches[1].Trim() }
    return $null
}

# Mod version of the running server ("v13"), or a note if it can't be read.
function Get-ServerVersion {
    $r = Invoke-Rcon "maxrank_version"
    if (-not $r.Ok) { return $null }
    if ($r.Text -match 'is:\s*"([^"]+)"') { return "v" + $Matches[1].Trim() }
    return "older than v13"
}

# Players from rcon "status". Returns a message string if the server didn't answer.
function Get-StatusPlayers {
    $r = Invoke-Rcon "status"
    if (-not $r.Ok) { return $r.Message }
    $list = @()
    $nameAt = -1
    foreach ($line in ($r.Text -split "`n")) {
        # the guid column is blank for bots, so the name is found by the header's position
        if ($line -match '^num\s+score') { $nameAt = $line.IndexOf("name"); continue }
        if ($nameAt -lt 0 -or $line.Length -le $nameAt) { continue }
        $front = $line.Substring(0, $nameAt); $rest = $line.Substring($nameAt)
        if ($rest -notmatch '^(.+?)\s+(\d+)\s+(\S+)\s+(-?\d+)\s+(\d+)\s*$') { continue }
        $name = $Matches[1].Trim(); $addr = $Matches[3]
        if ($front -notmatch '^\s*(\d+)\s+(-?\d+)\s+(\d+|CNCT|ZMBI)\b') { continue }
        if ($Matches[3] -eq 'ZMBI') { continue }   # just left, slot frees up in a moment
        $list += [pscustomobject]@{
            Num = [int]$Matches[1]; Score = $Matches[2]; Ping = $Matches[3]
            Name = $name; Bot = ($addr -match '^0{8}\.|^bot$'); Version = ""
        }
    }
    return ,$list
}

# Adds the mod version each player started the game with. Play-MaxRank.bat (the
# COD4 MAXRANK shortcut) sends it to the server as the userinfo key "maxrank_ver".
function Get-Players {
    $list = Get-StatusPlayers
    if ($list -is [string]) { return $list }
    foreach ($p in $list) {
        if ($p.Bot) { $p.Version = "bot"; continue }
        $u = Invoke-Rcon ('dumpuser "' + $p.Name + '"')
        if ($u.Text -match '(?m)^maxrank_ver\s+(\S+)') { $p.Version = "v" + $Matches[1] }
        elseif ($u.Text -match 'userinfo') { $p.Version = "unknown: before v13, or not started with COD4 MAXRANK" }
        else { $p.Version = "?" }
    }
    return ,$list
}

# Bots that stay through a map change get stuck connecting, so the mod takes them
# off first (scr_bots -2) and adds them back once the new map has loaded.
function Invoke-MapChange([string]$command, [string[]]$before = @()) {
    # settings for the new map go first: if one fails, nothing changes
    foreach ($c in $before) {
        $r = Invoke-Rcon $c
        if (-not $r.Ok) { return $r }
    }
    $r = Invoke-Rcon "set scr_bots -2"
    if (-not $r.Ok) { return $r }
    Start-Sleep -Milliseconds 1300
    return Invoke-Rcon $command
}

# Starts the saved mode's rotation again from its first map, right away.
function Invoke-BackToRotation {
    $mode = Get-Mode (Read-Cfg $MainCfg)
    return Invoke-MapChange "map_rotate" @("set scr_gungame_once `"`"", "exec mode_$mode.cfg")
}

# ---- kick / ban. The mod (_rank.gsc) keeps out every name in scr_maxrank_bans
# (joined with "|", compared without colour codes). Lasts until Unban or a server restart.
function Get-PlainName([string]$name) { return ($name -replace '\^\d', '' -replace '[|"]', '') }

# Banned names, or $null if the server didn't answer.
function Get-Bans {
    $r = Invoke-Rcon "scr_maxrank_bans"
    if (-not $r.Ok) { return $null }
    $list = @()
    if ($r.Text -match 'is:\s*"([^"]*)"') { $list = @($Matches[1] -split '\|' | Where-Object { $_ }) }
    return ,$list
}

function Set-Bans([string[]]$names) {
    return Invoke-Rcon ("set scr_maxrank_bans `"" + ($names -join '|') + "`"")
}

# Kicks one player (by status slot number). With -Ban they can't come back until unbanned.
function Invoke-Kick($player, [switch]$Ban) {
    if ($Ban) {
        $bans = Get-Bans
        if ($null -eq $bans) { return Invoke-Rcon "scr_maxrank_bans" }
        $name = Get-PlainName $player.Name
        $r = Set-Bans (@($bans | Where-Object { $_ -ne $name }) + $name)
        if (-not $r.Ok) { return $r }
    }
    return Invoke-Rcon "clientkick $($player.Num)"
}

function Invoke-Unban([string]$name) {
    $bans = Get-Bans
    if ($null -eq $bans) { return Invoke-Rcon "scr_maxrank_bans" }
    return Set-Bans @($bans | Where-Object { $_ -ne $name })
}

# Loads one map in one mode now. The rotation goes on from there after it.
function Invoke-LoadMap([string]$map, [string]$modeName) {
    $m = $GameModes[$modeName]
    $once = if ($m.GunGame) { $m.GunGame } else { "" }
    return Invoke-MapChange "map $map" @("set scr_gungame_once `"$once`"", "set g_gametype $($m.Type)")
}

if ($NoGui) { return }

# ---------------------------------------------------------------- window

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

if (-not (Test-Path -LiteralPath $MainCfg)) {
    [Windows.Forms.MessageBox]::Show("Could not find $MainCfg`n`nRun Install.bat first.", "MaxRank Server Control") | Out-Null
    exit 1
}

$font = New-Object Drawing.Font ("Segoe UI", 9)
$bold = New-Object Drawing.Font ("Segoe UI", 9, [Drawing.FontStyle]::Bold)

function New-Ctl([string]$type, $parent, [int]$x, [int]$y, [int]$w, [int]$h, [string]$text = "") {
    $c = New-Object "Windows.Forms.$type"
    $c.Location = New-Object Drawing.Point ($x, $y)
    $c.Size = New-Object Drawing.Size ($w, $h)
    $c.Font = $font
    if ($text) { $c.Text = $text }
    $parent.Controls.Add($c)
    return $c
}

function New-Num($parent, [int]$x, [int]$y, [int]$min, [int]$max) {
    $n = New-Ctl NumericUpDown $parent $x $y 70 24
    $n.Minimum = $min; $n.Maximum = $max
    return $n
}

function New-Heading($parent, [int]$y, [string]$text) {
    $l = New-Ctl Label $parent 12 $y 520 20 $text
    $l.Font = $bold
    return $l
}

function Set-Num($num, [string]$value) {
    $v = 0
    if ([int]::TryParse($value, [ref]$v)) { $num.Value = [Math]::Min([Math]::Max($v, $num.Minimum), $num.Maximum) }
}

$form = New-Object Windows.Forms.Form
$form.Text = "MaxRank Server Control  v$MaxRankVersion"
$form.ClientSize = New-Object Drawing.Size (560, 686)
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false
$form.StartPosition = "CenterScreen"
$form.Font = $font
$iconPath = Join-Path $GameDir "iw3mp.exe"
if (Test-Path -LiteralPath $iconPath) { $form.Icon = [Drawing.Icon]::ExtractAssociatedIcon($iconPath) }

$tabs = New-Ctl TabControl $form 8 8 544 452
$tabGG     = New-Object Windows.Forms.TabPage "Gun Game";     $tabs.TabPages.Add($tabGG)
$tabMaps   = New-Object Windows.Forms.TabPage "Maps & Mode";  $tabs.TabPages.Add($tabMaps)
$tabPlay   = New-Object Windows.Forms.TabPage "Gameplay";     $tabs.TabPages.Add($tabPlay)
$tabServer = New-Object Windows.Forms.TabPage "Server";       $tabs.TabPages.Add($tabServer)

# ---- Gun Game tab
[void](New-Heading $tabGG 10 "Gun Game  (played on Free-for-all maps)")
$ggOn = New-Ctl CheckBox $tabGG 16 34 500 22 "Free-for-all maps are played as Gun Game"

[void](New-Heading $tabGG 70 "Weapons")
[void](New-Ctl Label $tabGG 16 96 120 20 "Weapon list:")
$ggRandom = New-Ctl ComboBox $tabGG 140 93 370 24
$ggRandom.DropDownStyle = "DropDownList"
[void]$ggRandom.Items.AddRange(@("Random guns, new every map", "My own list, shuffled every map", "My own list, in order"))
$ggAttach = New-Ctl CheckBox $tabGG 140 124 370 22 "Random attachments (red dot, ACOG, silencer...)"

[void](New-Heading $tabGG 160 "Length")
$ggFixed = New-Ctl RadioButton $tabGG 16 186 130 22 "Fixed:"
$ggCount = New-Num $tabGG 150 185 2 60
[void](New-Ctl Label $tabGG 226 188 200 20 "weapons (knife included)")
$ggRange = New-Ctl RadioButton $tabGG 16 218 130 22 "Random, from"
$ggMin = New-Num $tabGG 150 217 2 60
[void](New-Ctl Label $tabGG 226 220 24 20 "to")
$ggMax = New-Num $tabGG 252 217 2 60
[void](New-Ctl Label $tabGG 328 220 190 20 "weapons, new every map")
[void](New-Ctl Label $tabGG 16 250 120 20 "Time limit:")
$ggTime = New-Num $tabGG 150 249 0 120
[void](New-Ctl Label $tabGG 226 252 280 20 "minutes  (0 = none, highest level wins)")

[void](New-Heading $tabGG 290 "Rules")
[void](New-Ctl Label $tabGG 16 316 130 20 "Kills per weapon:")
$ggKills = New-Num $tabGG 150 315 1 20
[void](New-Ctl Label $tabGG 226 318 280 20 "(the knife always needs 1)")
$ggSteal = New-Ctl CheckBox $tabGG 16 346 500 22 "Knife kill steals a level from the victim"
$ggSuicide = New-Ctl CheckBox $tabGG 16 372 500 22 "Suicide or falling costs a level"
$ggNote = New-Ctl Label $tabGG 16 404 510 20 "Own weapon list and the random pool: edit maxrank_server.cfg."
$ggNote.ForeColor = [Drawing.Color]::Gray

# ---- Maps & Mode tab
[void](New-Heading $tabMaps 10 "Mode  (the server stays in it until you change it)")
$modeGG    = New-Ctl RadioButton $tabMaps 16 34 160 22 "Gun Game only"
$modeTDM   = New-Ctl RadioButton $tabMaps 180 34 170 22 "Team Deathmatch only"
$modeMixed = New-Ctl RadioButton $tabMaps 356 34 170 22 "Mixed (TDM + GG)"

[void](New-Heading $tabMaps 70 "Maps  (ticked maps are played top to bottom)")
[void](New-Ctl Label $tabMaps 16 94 240 20 "Gun Game maps")
$listGG = New-Ctl CheckedListBox $tabMaps 16 114 200 226
[void](New-Ctl Label $tabMaps 280 94 240 20 "Team Deathmatch maps")
$listTDM = New-Ctl CheckedListBox $tabMaps 280 114 200 226
foreach ($l in $listGG, $listTDM) { $l.CheckOnClick = $true; $l.IntegralHeight = $false }

function Add-MoveButtons($list, [int]$x) {
    $up = New-Ctl Button $tabMaps $x 114 40 30 "Up"
    $down = New-Ctl Button $tabMaps $x 148 40 30 "Dn"
    $up.Tag = $list; $down.Tag = $list
    $move = {
        param($sender, $e)
        $lb = $sender.Tag
        $i = $lb.SelectedIndex
        $j = if ($sender.Text -eq "Up") { $i - 1 } else { $i + 1 }
        if ($i -lt 0 -or $j -lt 0 -or $j -ge $lb.Items.Count) { return }
        $item = $lb.Items[$i]; $checked = $lb.GetItemChecked($i)
        $lb.Items.RemoveAt($i); $lb.Items.Insert($j, $item)
        $lb.SetItemChecked($j, $checked); $lb.SelectedIndex = $j
    }
    $up.Add_Click($move); $down.Add_Click($move)
}
Add-MoveButtons $listGG 222
Add-MoveButtons $listTDM 486

[void](New-Ctl Label $tabMaps 16 352 112 20 "TDM score limit:")
$tdmScore = New-Num $tabMaps 130 350 0 5000
$tdmScore.Increment = 50
[void](New-Ctl Label $tabMaps 216 352 112 20 "FFA score limit:")
$ffaScore = New-Num $tabMaps 330 350 0 5000
$ffaScore.Increment = 10
[void](New-Ctl Label $tabMaps 16 382 112 20 "Time limit:")
$allTime = New-Num $tabMaps 130 380 0 120
[void](New-Ctl Label $tabMaps 206 382 320 20 "minutes, all modes  (0 = none)")
$mixNote = New-Ctl Label $tabMaps 16 408 510 20 "Gun Game has its own time limit; S&D's is per round. Mixed mode maps: edit mode_mixed.cfg."
$mixNote.ForeColor = [Drawing.Color]::Gray

# ---- Server tab
[void](New-Heading $tabServer 10 "Server")
[void](New-Ctl Label $tabServer 16 38 120 20 "Server name:")
$svName = New-Ctl TextBox $tabServer 140 35 380 24
[void](New-Ctl Label $tabServer 16 70 120 20 "Welcome text:")
$svMotd = New-Ctl TextBox $tabServer 140 67 380 24
[void](New-Ctl Label $tabServer 16 102 120 20 "Max players:")
$svMax = New-Num $tabServer 140 100 2 32
[void](New-Ctl Label $tabServer 216 102 300 20 "(server restart needed)")
[void](New-Ctl Label $tabServer 16 134 120 20 "Server type:")
$svType = New-Ctl ComboBox $tabServer 140 131 380 24
$svType.DropDownStyle = "DropDownList"
[void]$svType.Items.AddRange(@("LAN  (Radmin VPN / ZeroTier / same network)", "Internet  (forward UDP port 28960)"))

[void](New-Heading $tabServer 172 "Passwords")
[void](New-Ctl Label $tabServer 16 200 120 20 "Join password:")
$pwJoin = New-Ctl TextBox $tabServer 140 197 200 24
[void](New-Ctl Label $tabServer 346 200 180 20 "(empty = anyone can join)")
[void](New-Ctl Label $tabServer 16 232 120 20 "Rcon password:")
$pwRcon = New-Ctl TextBox $tabServer 140 229 200 24
$pwRcon.UseSystemPasswordChar = $true
$pwShow = New-Ctl CheckBox $tabServer 346 231 80 22 "Show"
$pwShow.Add_CheckedChanged({ $pwRcon.UseSystemPasswordChar = -not $pwShow.Checked })
$pwNote = New-Ctl Label $tabServer 16 258 510 18 "The rcon password also lets this window control the running server."

# ---- Gameplay tab
[void](New-Heading $tabPlay 10 "Gameplay")
$svMaxRank  = New-Ctl CheckBox $tabPlay 16 34 500 22 "Give everyone max rank (level 55 + all unlocks)"
[void](New-Ctl Label $tabPlay 16 64 120 20 "Friendly fire:")
$svFF = New-Ctl ComboBox $tabPlay 140 61 200 24
$svFF.DropDownStyle = "DropDownList"
[void]$svFF.Items.AddRange(@("Off", "On", "Reflect damage", "Shared damage"))
$svKillcam  = New-Ctl CheckBox $tabPlay 16 92 240 22 "Killcam"
$svHardcore = New-Ctl CheckBox $tabPlay 260 92 260 22 "Hardcore (no HUD, low health)"
$svUav      = New-Ctl CheckBox $tabPlay 16 118 240 22 "Radar always on"
$svOld      = New-Ctl CheckBox $tabPlay 260 118 260 22 "Old school (no classes)"

[void](New-Heading $tabPlay 158 "Respawn, watching while dead, spawn protection")
$lblNormal = New-Ctl Label $tabPlay 160 184 160 20 "Normal"
$lblHard   = New-Ctl Label $tabPlay 340 184 160 20 "Hardcore"
[void](New-Ctl Label $tabPlay 16 212 140 20 "Respawn delay:")
$rsNormal = New-Num $tabPlay 160 210 0 60
[void](New-Ctl Label $tabPlay 236 212 80 20 "seconds")
$rsHard = New-Num $tabPlay 340 210 0 60
[void](New-Ctl Label $tabPlay 416 212 80 20 "seconds")
[void](New-Ctl Label $tabPlay 16 244 140 20 "Watch while dead:")
$spNormal = New-Ctl ComboBox $tabPlay 160 241 150 24
$spHard   = New-Ctl ComboBox $tabPlay 340 241 150 24
foreach ($c in $spNormal, $spHard) {
    $c.DropDownStyle = "DropDownList"
    [void]$c.Items.AddRange(@("Nobody (black screen)", "Own team", "Everyone"))
}
[void](New-Ctl Label $tabPlay 16 276 140 20 "Spawn protection:")
$prNormal = New-Num $tabPlay 160 274 0 30
[void](New-Ctl Label $tabPlay 236 276 80 20 "seconds")
$prHard = New-Num $tabPlay 340 274 0 30
[void](New-Ctl Label $tabPlay 416 276 80 20 "seconds")
$rsNote = New-Ctl Label $tabPlay 16 308 510 52 ("The Hardcore tick above picks which column is used. Respawn delay 0 = right away; Search & Destroy has no respawns. " +
    "Spawn protection: no damage for that long after spawning, ends early when the player shoots, throws a grenade or knifes. 0 = off.")
$rsNote.ForeColor = [Drawing.Color]::Gray; $rsNote.UseMnemonic = $false
# show which column is in use
$markColumn = {
    $lblNormal.Font = if ($svHardcore.Checked) { $font } else { $bold }
    $lblHard.Font = if ($svHardcore.Checked) { $bold } else { $font }
    $lblNormal.Text = if ($svHardcore.Checked) { "Normal" } else { "Normal  (in use)" }
    $lblHard.Text = if ($svHardcore.Checked) { "Hardcore  (in use)" } else { "Hardcore" }
}
$svHardcore.Add_CheckedChanged($markColumn)
$pwNote.ForeColor = [Drawing.Color]::Gray

# ---- bottom: server buttons + live controls
$status = New-Ctl Label $form 12 466 536 36 ""
$status.Font = $bold
$status.AutoEllipsis = $true

$btnSave    = New-Ctl Button $form 8 506 130 30 "Save"
$btnRestart = New-Ctl Button $form 146 506 130 30 "Save + restart server"
$btnStart   = New-Ctl Button $form 284 506 130 30 "Start server"
$btnStop    = New-Ctl Button $form 422 506 130 30 "Stop server"

$live = New-Ctl GroupBox $form 8 542 544 136 "Running server (live, no restart)"
$btnApply   = New-Ctl Button $live 8 24 100 30 "Send settings"
$btnRestMap = New-Ctl Button $live 114 24 92 30 "Restart map"
$btnNext    = New-Ctl Button $live 212 24 84 30 "Next map"
[void](New-Ctl Label $live 304 30 34 20 "Bots:")
$botNum = New-Num $live 340 28 1 17
$botNum.Width = 46; $botNum.Value = 5
$btnBots = New-Ctl Button $live 392 24 70 30 "Add"
$btnKick = New-Ctl Button $live 468 24 68 30 "Kick all"
[void](New-Ctl Label $live 8 66 34 20 "Map:")
$liveMap = New-Ctl ComboBox $live 44 63 150 24
$liveMap.DropDownStyle = "DropDownList"
$liveMap.MaxDropDownItems = 21
# sorted by the name players know; the map id is found again when loading
foreach ($n in @($MapNames.Values | Sort-Object)) { [void]$liveMap.Items.Add($n) }
$liveMap.SelectedIndex = 0
[void](New-Ctl Label $live 204 66 40 20 "Mode:")
$liveMode = New-Ctl ComboBox $live 246 63 150 24
$liveMode.DropDownStyle = "DropDownList"
foreach ($n in $GameModes.Keys) { [void]$liveMode.Items.Add($n) }
$liveMode.SelectedIndex = 0
$btnLoadMap = New-Ctl Button $live 406 60 130 30 "Load map now"
$btnPlayers = New-Ctl Button $live 8 96 100 30 "Players"
$btnRotation = New-Ctl Button $live 114 96 130 30 "Back to rotation"
$lblVer = New-Ctl Label $live 252 98 284 34 ""

$tip = New-Object Windows.Forms.ToolTip
$tip.SetToolTip($btnSave, "Saves the settings. A running server uses them after a restart (or after Send settings).")
$tip.SetToolTip($btnApply, "Saves and sends the settings to the running server, without restarting it.`nPasswords, name and limits change at once; the rest when a map loads.")
$tip.SetToolTip($btnRestMap, "Reloads the current map so new settings apply now (fresh Gun Game list).`nEveryone reconnects automatically.")
$tip.SetToolTip($btnNext, "Ends the current map and loads the next one in the rotation (use after changing the mode).")
$tip.SetToolTip($btnBots, "Adds test bots. They stand still and respawn.")
$tip.SetToolTip($btnLoadMap, "Loads the chosen map in the chosen mode right away. Everyone reconnects automatically.`nWhen it ends, the server goes on with the normal map rotation.")
$tip.SetToolTip($btnRotation, "Goes back to the saved map rotation (Maps & Mode tab) right away,`nstarting again from its first map.")
$tip.SetToolTip($btnPlayers, "Lists who is on the server and which MaxRank version each player has.`nKick, ban and unban players there.")

# ---------------------------------------------------------------- load / save

function Fill-MapList($list, [string]$modeName) {
    $list.Items.Clear()
    $current = Get-RotationMaps $modeName
    foreach ($m in $current) {
        if ($MapNames.Contains($m)) { $i = $list.Items.Add($MapNames[$m]); $list.SetItemChecked($i, $true) }
    }
    foreach ($m in $MapNames.Keys) {
        if ($current -notcontains $m) { [void]$list.Items.Add($MapNames[$m]) }
    }
}

function Get-CheckedMaps($list) {
    $ids = @()
    for ($i = 0; $i -lt $list.Items.Count; $i++) {
        if ($list.GetItemChecked($i)) {
            $name = $list.Items[$i]
            $ids += @($MapNames.Keys | Where-Object { $MapNames[$_] -eq $name })[0]
        }
    }
    return ,$ids
}

function Load-Settings {
    $c = Read-Cfg $MainCfg
    $p = Read-Cfg $PwCfg

    $ggOn.Checked = (Get-CfgValue $c "scr_gungame" "1") -ne "0"
    $r = [int](Get-CfgValue $c "scr_gungame_random" "2")
    $ggRandom.SelectedIndex = @(2, 1, 0)[[Math]::Min([Math]::Max($r, 0), 2)]
    $ggAttach.Checked = (Get-CfgValue $c "scr_gungame_attachments" "1") -ne "0"
    $count = Get-CfgValue $c "scr_gungame_count" "20"
    if ($count -match '^\s*(\d+)\s*-\s*(\d+)\s*$') {
        $ggRange.Checked = $true; Set-Num $ggMin $Matches[1]; Set-Num $ggMax $Matches[2]; Set-Num $ggCount 20
    } else {
        $ggFixed.Checked = $true; Set-Num $ggCount $count; Set-Num $ggMin 10; Set-Num $ggMax 30
    }
    Set-Num $ggTime (Get-CfgValue $c "scr_gungame_timelimit" "15")
    Set-Num $ggKills (Get-CfgValue $c "scr_gungame_kills" "1")
    $ggSteal.Checked = (Get-CfgValue $c "scr_gungame_knife_steal" "1") -ne "0"
    $ggSuicide.Checked = (Get-CfgValue $c "scr_gungame_suicide_demote" "1") -ne "0"

    switch (Get-Mode $c) { "tdm" { $modeTDM.Checked = $true } "mixed" { $modeMixed.Checked = $true } default { $modeGG.Checked = $true } }
    Fill-MapList $listGG "gungame"
    Fill-MapList $listTDM "tdm"
    Set-Num $tdmScore (Get-CfgValue $c "scr_war_scorelimit" "750")
    Set-Num $ffaScore (Get-CfgValue $c "scr_dm_scorelimit" "150")
    Set-Num $allTime (Get-CfgValue $c "scr_war_timelimit" "10")
    Set-Num $rsNormal (Get-CfgValue $c "scr_maxrank_respawn_normal" "0")
    Set-Num $rsHard (Get-CfgValue $c "scr_maxrank_respawn_hardcore" "0")
    Set-Num $prNormal (Get-CfgValue $c "scr_maxrank_spawnprotect_normal" "3")
    Set-Num $prHard (Get-CfgValue $c "scr_maxrank_spawnprotect_hardcore" "3")
    $spNormal.SelectedIndex = [Math]::Min([Math]::Max([int](Get-CfgValue $c "scr_maxrank_spectate_normal" "1"), 0), 2)
    $spHard.SelectedIndex = [Math]::Min([Math]::Max([int](Get-CfgValue $c "scr_maxrank_spectate_hardcore" "0"), 0), 2)

    $svName.Text = Get-CfgValue $c "sv_hostname"
    $svMotd.Text = Get-CfgValue $c "scr_motd"
    Set-Num $svMax (Get-CfgValue $c "sv_maxclients" "18")
    $svType.SelectedIndex = (Get-ServerType) - 1
    $svMaxRank.Checked = (Get-CfgValue $c "scr_maxrank" "1") -ne "0"
    $svFF.SelectedIndex = [Math]::Min([Math]::Max([int](Get-CfgValue $c "scr_team_fftype" "1"), 0), 3)
    $svKillcam.Checked = (Get-CfgValue $c "scr_game_allowkillcam" "1") -ne "0"
    $svHardcore.Checked = (Get-CfgValue $c "scr_hardcore" "0") -ne "0"
    $svUav.Checked = (Get-CfgValue $c "scr_game_forceuav" "0") -ne "0"
    $svOld.Checked = (Get-CfgValue $c "scr_oldschool" "0") -ne "0"
    & $markColumn
    $pwJoin.Text = Get-CfgValue $p "g_password"
    $pwRcon.Text = Get-CfgValue $p "rcon_password"
}

function B([bool]$v) { if ($v) { "1" } else { "0" } }

function Save-Settings {
    $gg = @(Get-CheckedMaps $listGG)
    $tdm = @(Get-CheckedMaps $listTDM)
    if ($gg.Count -eq 0 -or $tdm.Count -eq 0) {
        [Windows.Forms.MessageBox]::Show("Tick at least one map in both map lists.", "MaxRank Server Control") | Out-Null
        return $false
    }

    $c = Read-Cfg $MainCfg
    $oldMax = Get-CfgValue $c "sv_maxclients"
    $oldMode = Get-Mode $c
    $oldType = Get-ServerType
    $c = Set-CfgValue $c "scr_gungame" (B $ggOn.Checked)
    $c = Set-CfgValue $c "scr_gungame_random" ([string]@(2, 1, 0)[$ggRandom.SelectedIndex])
    $c = Set-CfgValue $c "scr_gungame_attachments" (B $ggAttach.Checked)
    if ($ggRange.Checked) {
        $lo = [int][Math]::Min($ggMin.Value, $ggMax.Value); $hi = [int][Math]::Max($ggMin.Value, $ggMax.Value)
        $c = Set-CfgValue $c "scr_gungame_count" "$lo-$hi"
    } else {
        $c = Set-CfgValue $c "scr_gungame_count" ([string][int]$ggCount.Value)
    }
    $c = Set-CfgValue $c "scr_gungame_timelimit" ([string][int]$ggTime.Value)
    $c = Set-CfgValue $c "scr_gungame_kills" ([string][int]$ggKills.Value)
    $c = Set-CfgValue $c "scr_gungame_knife_steal" (B $ggSteal.Checked)
    $c = Set-CfgValue $c "scr_gungame_suicide_demote" (B $ggSuicide.Checked)

    $mode = if ($modeTDM.Checked) { "tdm" } elseif ($modeMixed.Checked) { "mixed" } else { "gungame" }
    $c = Set-Mode $c $mode
    $c = Set-CfgValue $c "scr_war_scorelimit" ([string][int]$tdmScore.Value)
    $c = Set-CfgValue $c "scr_dm_scorelimit" ([string][int]$ffaScore.Value)
    # one time limit for every mode (S&D's is per round, Gun Game has its own)
    foreach ($gt in "dm", "war", "dom", "koth", "sab") {
        $c = Set-CfgValue $c "scr_$($gt)_timelimit" ([string][int]$allTime.Value)
    }

    # Normal and Hardcore keep their own respawn delay and spectating; the
    # pair that matches the Hardcore tick goes into the dvars the game reads
    $c = Set-CfgValue $c "scr_maxrank_respawn_normal" ([string][int]$rsNormal.Value)
    $c = Set-CfgValue $c "scr_maxrank_respawn_hardcore" ([string][int]$rsHard.Value)
    $c = Set-CfgValue $c "scr_maxrank_spawnprotect_normal" ([string][int]$prNormal.Value)
    $c = Set-CfgValue $c "scr_maxrank_spawnprotect_hardcore" ([string][int]$prHard.Value)
    $c = Set-CfgValue $c "scr_maxrank_spectate_normal" ([string]$spNormal.SelectedIndex)
    $c = Set-CfgValue $c "scr_maxrank_spectate_hardcore" ([string]$spHard.SelectedIndex)
    $respawn = if ($svHardcore.Checked) { $rsHard.Value } else { $rsNormal.Value }
    $spectate = if ($svHardcore.Checked) { $spHard.SelectedIndex } else { $spNormal.SelectedIndex }
    $c = Set-CfgValue $c "scr_game_spectatetype" ([string]$spectate)
    foreach ($gt in "dm", "war", "dom", "koth", "sab") {
        $c = Set-CfgValue $c "scr_$($gt)_playerrespawndelay" ([string][int]$respawn)
    }

    $c = Set-CfgValue $c "sv_hostname" $svName.Text
    $c = Set-CfgValue $c "scr_motd" $svMotd.Text
    $c = Set-CfgValue $c "sv_maxclients" ([string][int]$svMax.Value)
    $c = Set-CfgValue $c "scr_maxrank" (B $svMaxRank.Checked)
    $c = Set-CfgValue $c "scr_team_fftype" ([string]$svFF.SelectedIndex)
    $c = Set-CfgValue $c "scr_game_allowkillcam" (B $svKillcam.Checked)
    $c = Set-CfgValue $c "scr_hardcore" (B $svHardcore.Checked)
    $c = Set-CfgValue $c "scr_game_forceuav" (B $svUav.Checked)
    $c = Set-CfgValue $c "scr_oldschool" (B $svOld.Checked)
    Write-Cfg $MainCfg $c

    $p = Read-Cfg $PwCfg
    if (-not $p) { $p = "// Server passwords (maxrank mod). Install.bat never overwrites this file.`r`n" }
    $p = Set-CfgValue $p "g_password" ($pwJoin.Text -replace '\s', '')
    $p = Set-CfgValue $p "rcon_password" ($pwRcon.Text -replace '\s', '')
    Write-Cfg $PwCfg $p

    Set-RotationMaps "gungame" "dm" $gg
    Set-RotationMaps "tdm" "war" $tdm
    Set-ServerType ($svType.SelectedIndex + 1)

    # remember what only a full server restart (or the next map) can apply
    if ($oldMax -ne [string][int]$svMax.Value -or $oldType -ne ($svType.SelectedIndex + 1)) { $script:ExeRestartPending = $true }
    $script:ModeChanged = ($oldMode -ne $mode)
    return $true
}

function Update-Status([string]$message = "") {
    $running = (Get-ServerProcess).Count -gt 0
    $state = if ($running) { "Server is running." } else { "Server is not running." }
    $status.ForeColor = if ($running) { [Drawing.Color]::DarkGreen } else { [Drawing.Color]::DimGray }
    $status.Text = ("$state  $message").Trim()
    $btnStart.Enabled = -not $running
    $btnStop.Enabled = $running
    $live.Enabled = $running
}

$script:ExeRestartPending = $false
$script:ModeChanged = $false

function Get-RestartNote {
    if ($script:ExeRestartPending) { return " Max players / server type only change with Save + restart server." }
    return ""
}

$btnSave.Add_Click({
    if (-not (Save-Settings)) { return }
    if ((Get-ServerProcess).Count -gt 0) { Update-Status ("Saved. Press Send settings to use it without restarting." + (Get-RestartNote)) }
    else { Update-Status "Saved." }
})
$btnRestart.Add_Click({
    if (-not (Save-Settings)) { return }
    $form.Cursor = "WaitCursor"
    Stop-Server; Start-Sleep -Milliseconds 1500; Start-Server; Start-Sleep -Milliseconds 1500
    $script:ExeRestartPending = $false
    $form.Cursor = "Default"
    Update-Status "Saved and restarted."
})
$btnStart.Add_Click({ $script:ExeRestartPending = $false; Start-Server; Start-Sleep -Milliseconds 1500; Update-Status "Starting..." })
$btnStop.Add_Click({
    if ([Windows.Forms.MessageBox]::Show("Stop the server? Everyone on it gets disconnected.", "MaxRank Server Control", "YesNo") -ne "Yes") { return }
    Stop-Server; Start-Sleep -Milliseconds 800; Update-Status "Stopped."
})
$btnApply.Add_Click({
    # the server still knows the old rcon password until it gets these settings
    $oldPw = Get-CfgValue (Read-Cfg $PwCfg) "rcon_password"
    if (-not (Save-Settings)) { return }
    $r = Invoke-Rcon "exec maxrank_server.cfg" $oldPw
    if (-not $r.Ok) { Update-Status $r.Message; return }
    if ($script:ModeChanged) { $next = "The new mode starts with the next map: press Next map." }
    else { $next = "Passwords, name and limits are live. Press Restart map for the rest (Gun Game etc.)." }
    Update-Status ("Settings sent. " + $next + (Get-RestartNote))
})
$btnRestMap.Add_Click({
    $map = Get-RconDvar "mapname"
    if (-not $map -or $map -notmatch '^mp_\w+$') { Update-Status (Invoke-Rcon "mapname").Message; return }
    # a Free-for-all map loaded with "Load map now" stays Free-for-all (and Gun Game stays Gun Game)
    $before = @()
    if ((Get-RconDvar "g_gametype") -eq "dm") {
        $gg = Get-RconDvar "scr_gungame_active"
        if ($gg -eq "0" -or $gg -eq "1") { $before = @("set scr_gungame_once $gg") }
    }
    $r = Invoke-MapChange "map $map" $before
    if ($r.Ok) { Update-Status "Reloading $map with the new settings. Players reconnect automatically." }
    else { Update-Status $r.Message }
})
$btnRotation.Add_Click({
    $r = Invoke-BackToRotation
    if ($r.Ok) { $script:ModeChanged = $false; Update-Status "Back to the normal map rotation, from its first map." }
    else { Update-Status $r.Message }
})
$btnLoadMap.Add_Click({
    $name = [string]$liveMap.SelectedItem
    $map = @($MapNames.Keys | Where-Object { $MapNames[$_] -eq $name })[0]
    $mode = [string]$liveMode.SelectedItem
    $r = Invoke-LoadMap $map $mode
    if ($r.Ok) { Update-Status "Loading $name as $mode. Players reconnect automatically; then the rotation goes on." }
    else { Update-Status $r.Message }
})
$btnNext.Add_Click({
    $r = Invoke-MapChange "map_rotate"
    if ($r.Ok) { $script:ModeChanged = $false; Update-Status "Loading the next map." } else { Update-Status $r.Message }
})
$btnBots.Add_Click({ Update-Status (Send-Rcon "set scr_bots $([int]$botNum.Value)") })
$btnKick.Add_Click({
    $r = Invoke-Rcon "set scr_bots -1"
    if (-not $r.Ok) { Update-Status $r.Message; return }
    # bots stuck connecting are not in the game yet, so kick them by slot
    Start-Sleep -Milliseconds 1300
    $players = Get-StatusPlayers
    if ($players -isnot [string]) {
        foreach ($p in @($players | Where-Object { $_.Bot })) { [void](Invoke-Rcon "clientkick $($p.Num)") }
    }
    Update-Status "Bots kicked."
})

function Update-ServerVersion {
    $v = Get-ServerVersion
    if (-not $v) { return $false }
    if ($v -eq "v$MaxRankVersion") {
        $lblVer.ForeColor = [Drawing.Color]::DarkGreen
        $lblVer.Text = "Server runs MaxRank $v (same as installed)."
    } else {
        $lblVer.ForeColor = [Drawing.Color]::DarkRed
        $lblVer.Text = "Server runs MaxRank $v, installed is v$MaxRankVersion. Use Save + restart server."
    }
    return $true
}

$btnPlayers.Add_Click({
    Update-Status "Checking players..."
    [Windows.Forms.Application]::DoEvents()
    [void](Update-ServerVersion)
    $players = Get-Players
    if ($players -is [string]) { Update-Status $players; return }
    Update-Status ""

    $bans = Get-Bans

    $dlg = New-Object Windows.Forms.Form
    $dlg.Text = "Players"
    $dlg.ClientSize = New-Object Drawing.Size (520, 470)
    $dlg.FormBorderStyle = "FixedDialog"; $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false
    $dlg.StartPosition = "CenterParent"; $dlg.Font = $font
    [void](New-Ctl Label $dlg 10 10 500 36 ($lblVer.Text + "`nPlayers who show an old version should run the newest Install.bat."))
    $lv = New-Ctl ListView $dlg 10 50 500 200
    $lv.View = "Details"; $lv.FullRowSelect = $true; $lv.HeaderStyle = "Nonclickable"; $lv.MultiSelect = $false
    [void]$lv.Columns.Add("Player", 150); [void]$lv.Columns.Add("Score", 50)
    [void]$lv.Columns.Add("Ping", 50); [void]$lv.Columns.Add("MaxRank version", 245)
    foreach ($p in $players) {
        $item = New-Object Windows.Forms.ListViewItem ($p.Name)
        [void]$item.SubItems.Add($p.Score); [void]$item.SubItems.Add($p.Ping); [void]$item.SubItems.Add($p.Version)
        if ($p.Version -match '^v' -and $p.Version -ne "v$MaxRankVersion") { $item.ForeColor = [Drawing.Color]::DarkRed }
        $item.Tag = $p
        [void]$lv.Items.Add($item)
    }
    if (-not $players.Count) { [void]$lv.Items.Add("(nobody on the server)") }

    $btnKickP = New-Ctl Button $dlg 10 256 110 28 "Kick"
    $btnBanP  = New-Ctl Button $dlg 126 256 110 28 "Kick + ban"
    $kickNote = New-Ctl Label $dlg 244 261 266 20 "Kick: can come back right away."
    $kickNote.ForeColor = [Drawing.Color]::Gray

    $banHead = New-Ctl Label $dlg 10 298 500 20 "Banned  (kept out until you unban them, or the server restarts)"
    $banHead.Font = $bold
    $banList = New-Ctl ListBox $dlg 10 320 380 104
    $btnUnban = New-Ctl Button $dlg 400 320 110 28 "Unban"
    $dlgStatus = New-Ctl Label $dlg 10 436 400 28 ""
    $dlgStatus.AutoEllipsis = $true

    $fillBans = {
        param($names)
        $banList.Items.Clear()
        foreach ($n in @($names)) { [void]$banList.Items.Add($n) }
        if ($null -eq $names) { [void]$banList.Items.Add("(could not read the ban list)") }
        elseif (-not $banList.Items.Count) { [void]$banList.Items.Add("(nobody)") }
    }
    & $fillBans $bans

    $doKick = {
        param($sender, $e)
        $ban = ($sender -eq $btnBanP)
        if ($lv.SelectedItems.Count -eq 0 -or -not $lv.SelectedItems[0].Tag) { $dlgStatus.Text = "Pick a player in the list first."; return }
        $item = $lv.SelectedItems[0]; $p = $item.Tag
        $q = if ($ban) { "Kick and ban $($p.Name)? They can't come back until you unban them." } else { "Kick $($p.Name)? They can join again right away." }
        if ([Windows.Forms.MessageBox]::Show($q, "MaxRank Server Control", "YesNo") -ne "Yes") { return }
        $r = Invoke-Kick $p -Ban:$ban
        if (-not $r.Ok) { $dlgStatus.Text = $r.Message; return }
        $lv.Items.Remove($item)
        $dlgStatus.Text = if ($ban) { "Kicked and banned $($p.Name)." } else { "Kicked $($p.Name)." }
        if ($ban) { & $fillBans (Get-Bans) }
    }
    $btnKickP.Add_Click($doKick); $btnBanP.Add_Click($doKick)

    $btnUnban.Add_Click({
        $name = [string]$banList.SelectedItem
        if (-not $name -or $name -match '^\(') { $dlgStatus.Text = "Pick a name in the banned list first."; return }
        $r = Invoke-Unban $name
        if (-not $r.Ok) { $dlgStatus.Text = $r.Message; return }
        $dlgStatus.Text = "Unbanned $name. They can join again."
        & $fillBans (Get-Bans)
    })

    $ok = New-Ctl Button $dlg 420 436 90 28 "Close"
    $dlg.AcceptButton = $ok; $dlg.CancelButton = $ok
    $ok.Add_Click({ $dlg.Close() })
    [void]$dlg.ShowDialog($form)
})

$timer = New-Object Windows.Forms.Timer
$timer.Interval = 3000
$timer.Add_Tick({
    $running = (Get-ServerProcess).Count -gt 0
    if ($running -ne $live.Enabled) { Update-Status }
    if (-not $running) { $script:VerKnown = $false; $script:VerTries = 0; $lblVer.Text = "" }
    elseif (-not $script:VerKnown -and $script:VerTries -lt 6) {
        $script:VerTries++
        $script:VerKnown = Update-ServerVersion
    }
})
$script:VerKnown = $false; $script:VerTries = 0

Load-Settings
Update-Status

if ($Snapshot) {
    $form.StartPosition = "Manual"
    $form.Location = New-Object Drawing.Point (-4000, -4000)
    $form.ShowInTaskbar = $false
    $form.Show()
    for ($i = 0; $i -lt $tabs.TabPages.Count; $i++) {
        $tabs.SelectedIndex = $i
        [Windows.Forms.Application]::DoEvents()
        $bmp = New-Object Drawing.Bitmap ($form.Width, $form.Height)
        $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle (0, 0, $form.Width, $form.Height)))
        $bmp.Save((Join-Path $Snapshot "tab$i.png"), [Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
    }
    $form.Close()
    exit
}

$timer.Start()
[void]$form.ShowDialog()
