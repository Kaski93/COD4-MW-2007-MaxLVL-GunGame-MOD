CoD4 MaxRank mod v16 (for private games with friends)
=====================================================

What it does
  Anyone who joins a server running this mod is raised to the top rank
  (level 55) and gets every rank unlock: weapons, perks, attachments,
  camos, Create-a-Class and the challenges that unlock with rank.
  The rank is saved to each player's own profile, so it stays after
  you leave the server. Prestige is left as it is.

Install (everyone)
  1. Double-click Install.bat and click Yes on the admin prompt.
     It copies the "maxrank" folder into  <game folder>\Mods\maxrank
     It also puts 3 shortcuts on your desktop:
       COD4 MAXRANK          play with the mod
       COD4 MAXRANK SERVU    start the dedicated server
       COD4 MAXRANK CONTROL  server settings window

Play
  Host:
  1. Start the game with the COD4 MAXRANK desktop shortcut
     (or Play-MaxRank.bat in the game folder).
  2. Multiplayer > Start New Server, pick a map, start.
  3. You should see "Max rank unlocked!" when you join.

  Friends:
  1. Start with the COD4 MAXRANK shortcut too, then join the host
     (LAN list, or console:  connect <host IP>).
  2. Once you see "Max rank unlocked!", the rank is on your profile.
     Finish or leave the match and restart the game to see it in menus.

Turn it off without uninstalling
  Host opens the console (~) and types:   set scr_maxrank 0
  then restarts the map.

Dedicated server (optional, instead of "Start New Server")
  1. Double-click Start-MaxRank-Server.bat in the game folder.
     A server console window opens and loads the first map.
  2. Start the game normally with Play-MaxRank.bat and join it:
     same PC:  connect localhost     others:  connect <host IP>
  Settings (name, passwords, maps, score limits) are in
     <game folder>\Mods\maxrank\maxrank_server.cfg
  Edit it with Edit-Server-Config.bat (game folder): pick the file
  (settings, passwords or a mode's maps) and it opens in Notepad as admin
  so Save works. Restart the server after saving.
  Passwords are in passwords.cfg, which Install.bat never overwrites.
  Modes: the config runs ONE mode file and the server stays in that mode:
     mode_gungame.cfg   Gun Game only (default)
     mode_tdm.cfg       Team Deathmatch only
     mode_mixed.cfg     TDM with a Gun Game map in between
  To switch, type in the server console:  exec mode_tdm.cfg
  It starts with the next map; type  map_rotate  after it to switch now.
  (From the game: set rcon_password in passwords.cfg, then
   rcon login <password>   rcon exec mode_tdm.cfg   rcon map_rotate)
  Each mode's maps are listed in its file. Reinstalling overwrites them.
  Never add a "map ..." line to these files: the server crashes with
  Hunk_FreeTempMemory: bad magic.
  It starts as a LAN server (dedicated 1), for Radmin VPN / ZeroTier.
  For a real internet server, change "dedicated 1" to "dedicated 2" in
  Start-MaxRank-Server.bat and forward UDP port 28960 on the router.

Server Control window (easiest)
  Double-click Server-Control.bat in the game folder (click Yes on the
  admin prompt). Tabs:
    Gun Game     on/off, random weapons, length, kills per weapon, rules
    Maps & Mode  Gun Game / TDM / Mixed, which maps and in what order,
                 TDM and FFA score limits, one time limit for all modes
    Gameplay     max rank, friendly fire, killcam, hardcore, radar, old school;
                 respawn delay, watching while dead and spawn protection,
                 one setting for normal and one for hardcore (the Hardcore
                 tick picks which). Spawn protection = no damage for a few
                 seconds after spawning; ends when the player shoots,
                 throws a grenade or knifes someone.
    Server       name, max players, LAN/Internet, passwords
  Buttons: Save, Save + restart server, Start, Stop.
  Live, without restarting the server (needs an rcon password):
    Send settings  passwords, server name and limits change at once
    Restart map    reloads the current map so everything else applies now
                   (fresh Gun Game list; players reconnect by themselves)
    Next map       loads the next map (use it after changing the mode)
    Map + Mode     pick any map and any mode (Gun Game, Free-for-all,
      Load map now Team Deathmatch, Search & Destroy, Domination,
                   Headquarters, Sabotage) and load it right away.
                   Only that map is played this way; after it the server
                   goes on with the normal rotation.
    Back to rotation  goes back to the saved rotation right away,
                   from its first map
    Add / Kick all test bots
    Players        who is on the server and which MaxRank version each
                   player has (see Versions below)
                   Kick: the player can join again right away.
                   Kick + ban: kept out (by name) until you press Unban in
                   the banned list, or the server restarts.
  Only max players and LAN/Internet need Save + restart server.

Gun Game
  Every Free-for-all ("dm") map in the rotation is played as Gun Game
  while  scr_gungame "1"  is set in maxrank_server.cfg (it is by default;
  the rotation has dm on Shipment, Killhouse and Bloc).
  - Everyone starts with the first weapon. Each kill = next weapon.
  - Last weapon is the knife (an empty Gold Desert Eagle): get a knife
    kill with it to win.
  - Knifing someone steals a level from them. Suicide or falling costs
    a level. Both can be turned off in the config.
  - Your class, perks and killstreaks are ignored. Ammo refills itself.
  - The scoreboard score shows each player's weapon level. If the time
    limit (15 min) runs out, the highest level wins.
  - Weapons are random by default (scr_gungame_random "2"): every Gun Game
    map picks 19 random guns + the knife, some with attachments, the same
    list for everyone. "1" shuffles your own list (scr_gungame_weapons),
    "0" uses it in order. The server log (games_mp.log) shows each map's list.
  - Length: scr_gungame_count "20" (knife included), or a range like
    "10-30" for a new random length every map.
  - Kills per weapon: scr_gungame_kills "2" means 2 kills for each new
    weapon (the knife always needs 1). A knife kill still skips you to the
    next weapon straight away.
  Gun Game on a quick server from the menu (Start New Server) also
  works: before starting, open the console and type  set scr_gungame 1
  then pick Free-for-all.

Testing alone (bots)
  Type in the server console window (or  rcon set ...  from the game):
     set scr_bots 5      adds 5 bots
     set scr_bots -1     kicks all bots
  Bots leave when a map ends and come back on the next one (bots that
  stayed through a map change used to get stuck "connecting").
  Bots stand still and respawn, so you can shoot your way through the
  whole Gun Game list and win with the knife. They don't fight back,
  and they don't get the max rank boost.

Versions
  Every release has one number (this is v16). You can see it:
  - Install.bat says "Installed maxrank mod version 13" at the end.
  - The Server Control window title, and under its live buttons:
    "Server runs MaxRank v13". Red means the running server is older
    than what is installed: press Save + restart server.
  - In game: "MaxRank v13 server" in the corner when you spawn, and
    maxrank_version in the server browser's server info.
  - Players button in Server Control: the version each player has.
    The COD4 MAXRANK shortcut tells the server your version. "unknown"
    means an install from before v13, or the game was started some
    other way (the Mods menu): have them run the newest Install.bat and
    start with the shortcut.
  The max rank, Gun Game and bot code all runs on the server, so the
  host's version is the one that decides what happens in the game.

Uninstall
  Delete  <game folder>\Mods\maxrank  (and Play-MaxRank.bat,
  Start-MaxRank-Server.bat).
  Ranks already given stay on the profiles.

Notes
  - Only run this on your own private server. Every player who joins
    gets boosted.
  - Make a backup of your profile first if you want to be able to go
    back:  <game folder>\players\profiles\<your name>\
    (on newer Windows it may be under
     %LOCALAPPDATA%\VirtualStore\Program Files (x86)\Activision\...)
  - The only file changed is maps/mp/gametypes/_rank.gsc inside
    z_maxrank.iwd: the game's own rank script plus one function,
    maxRankBoost(), at the end.
