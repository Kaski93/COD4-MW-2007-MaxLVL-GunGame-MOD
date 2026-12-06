Version 13 CoD4 MaxRank mod (for private games with friends)
=================================================

Made 100% with Claude Code and may have errors. Everything should work just like advertised. Let me know, if there is a problem.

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
  1. Start the game with Play-MaxRank.bat (in the game folder),
     or open the game and pick  Mods > maxrank > Launch.
  2. Multiplayer > Start New Server, pick a map, start.
  3. You should see "Max rank unlocked!" when you join.

  Friends:
  1. Start with Play-MaxRank.bat too, then join the host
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
    Maps & Mode  Gun Game / TDM / Mixed, which maps and in what order
    Server       name, max players, LAN/Internet, max rank, passwords
  Buttons: Save, Save + restart server, Start, Stop.
  Live, without restarting the server (needs an rcon password):
    Send settings  passwords, server name and limits change at once
    Restart map    reloads the current map so everything else applies now
                   (fresh Gun Game list; players reconnect by themselves)
    Next map       loads the next map (use it after changing the mode)
    Add / Kick all test bots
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
  Bots stand still and respawn, so you can shoot your way through the
  whole Gun Game list and win with the knife. They don't fight back,
  and they don't get the max rank boost.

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
