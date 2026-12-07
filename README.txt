CoD4 MaxRank mod v16 (for private games with friends)
=====================================================

WHAT IT DOES
  - Everyone who joins gets the top rank (level 55) and everything that
    comes with it: all weapons, perks and Create-a-Class.
    Attachments and camos are not included: you still unlock those
    with each gun's challenges.
    The rank stays on your profile after you leave.
  - Adds Gun Game: every kill gives you the next gun, and a kill with
    the last weapon (the knife) wins.
  - A settings window (Server Control) for running your own server.


INSTALL (everyone)
  1. Unzip CoD4-MaxRank.zip (right-click > Extract All).
  2. Double-click Install.bat and click Yes when Windows asks.
  3. You get 3 shortcuts on your desktop:
       COD4 MAXRANK          play the game with the mod
       COD4 MAXRANK SERVU    start the server
       COD4 MAXRANK CONTROL  server settings window

  Always start the game with the COD4 MAXRANK shortcut.
  Everyone should have the same version as the host. When the host
  updates, send the new zip to everyone and run Install.bat again.


PLAYING
  Host:
    Start the server with COD4 MAXRANK SERVU (or from Server Control),
    then start the game with COD4 MAXRANK and join it.
  Friends:
    Start the game with COD4 MAXRANK and join the host's server
    from the server list.
  When you see "Max rank unlocked!", you have the rank. Restart the
  game once to see it in the menus.

  Playing over the internet: the easiest way is Radmin VPN or ZeroTier,
  so it works like everyone is on the same network.


SERVER CONTROL (the settings window)
  Open it with the COD4 MAXRANK CONTROL shortcut (click Yes when
  Windows asks). Change things, then press Save.

  Gun Game tab
    Turn Gun Game on or off, choose random guns or your own list,
    how many guns, kills needed per gun, and the Gun Game time limit.

  Maps & Mode tab
    Mode: Gun Game only, Team Deathmatch only, or Mixed (both).
    Tick the maps you want and use Up / Dn to change the order.
    Score limits for Team Deathmatch and Free-for-all.
    Time limit for all other modes (Gun Game has its own on the
    Gun Game tab).

  Gameplay tab
    Max rank on/off, friendly fire, killcam, hardcore, radar always on,
    old school.
    Respawn delay, watching others while dead, and spawn protection.
    These have two settings: one for normal and one for hardcore.
    The Hardcore tick decides which one is used.
    Spawn protection = you can't be hurt for a few seconds after you
    spawn. It ends as soon as you shoot, throw a grenade or knife.

  Server tab
    Server name, welcome text, max players, LAN or Internet,
    join password and rcon password.

  Buttons
    Save                   saves your settings
    Save + restart server  saves and restarts the server
    Start / Stop server

  Running server box (changes the game while it runs)
    These need an rcon password (Server tab). Nobody has to restart.
    Send settings     sends your saved settings to the server
    Restart map       starts the current map again
    Next map          goes to the next map in the list
    Bots: Add         adds test bots (they stand still)
    Kick all          removes all bots
    Map + Mode        pick any map and any mode, then press
      Load map now    Load map now to play it right away. After that
                      map the normal map list continues.
    Back to rotation  goes back to your normal map list, from the start
    Players           shows who is playing and their mod version.
                      Kick: removes the player, they can join again.
                      Kick + ban: removes the player and keeps them out
                      until you press Unban (or the server restarts).

  Only max players and LAN/Internet need Save + restart server.


GUN GAME RULES
  - Everyone starts with the same gun. Each kill gives you the next one.
  - The last weapon is the knife. Get a knife kill to win.
  - Knifing someone takes one gun away from them.
  - Killing yourself or falling takes one gun away from you.
  - Classes, perks and killstreaks are off. Ammo refills by itself.
  - If time runs out, the player furthest in the list wins.
  - With random guns, every map gets a new list (the same for everyone).


TESTING ALONE
  Start the server, join it, and press Add in Server Control to add
  bots. They stand still and don't shoot back, so you can try the whole
  Gun Game list.


VERSIONS
  Every release has one number (this is v16). You can see it:
  - at the end of Install.bat,
  - in the Server Control title bar,
  - in the game, in the corner when you spawn.
  The Players button shows which version each player has. Red means
  an old version: they should install the new one.


UNINSTALL
  Delete the folder  <game folder>\Mods\maxrank  and the 3 desktop
  shortcuts. Ranks you already got stay on your profile.


GOOD TO KNOW
  - Use this only on your own private server: everyone who joins gets
    the max rank.
  - Want to be able to go back to your old rank? Copy your profile
    folder first: <game folder>\players\profiles\<your name>\
  - Hosting on the internet without a VPN: choose Internet on the
    Server tab and open UDP port 28960 on your router.


FOR ADVANCED USERS
  All settings are text files in  <game folder>\Mods\maxrank\
    maxrank_server.cfg   all server settings
    passwords.cfg        passwords (Install.bat never overwrites it)
    mode_gungame.cfg, mode_tdm.cfg, mode_mixed.cfg   map lists
  Edit-Server-Config.bat in the game folder opens them in Notepad.
  Restart the server after editing.
  Install.bat replaces these files (except passwords.cfg), but keeps a
  copy of your old settings as maxrank_server.cfg.bak.
  Never put a "map ..." line in these files: the server crashes.
  Server console commands:
    exec mode_tdm.cfg    switch mode (starts with the next map)
    map_rotate           go to the next map now
    set scr_bots 5       add 5 bots      set scr_bots -1   remove bots
    set scr_maxrank 0    turn the max rank off
