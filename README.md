# CoD4 MaxRank

A mod for **Call of Duty 4: Modern Warfare** (PC) for private games with friends.

> 🤖 **This mod is 100% vibecoded with [Claude Code](https://claude.com/claude-code).**
> Every script, the settings window and this README were written by Claude, based on plain-language requests.

## What it does

- **Max rank for everyone:** every player who joins your server gets level 55, plus all weapons, perks and Create-a-Class. The rank stays on their profile.
  *(Attachments and camos aren't included. You still unlock those with each gun's challenges.)*
- **Gun Game:** every kill gives you the next gun. The last weapon is the knife, and a knife kill wins. Guns can be random every map.
- **Server Control:** a settings window for running your own server. No config files needed.
- **Extras:** test bots, spawn protection, separate settings for normal and hardcore, kick and ban.

## Install

1. Download `COD4-MW-2007-MaxLVL-GunGame-MOD-main.zip` from the [Releases](../../releases) page and unzip it (right-click → **Extract All**).
2. Double-click **`Install.bat`** and click **Yes** when Windows asks.
3. You get three shortcuts on your desktop:

   | Shortcut | What it does |
   |---|---|
   | **COD4 MAXRANK** | Play the game with the mod |
   | **COD4 MAXRANK SERVU** | Start the server |
   | **COD4 MAXRANK CONTROL** | Server settings window |

> ⚠️ Everyone who plays needs the **same version** as the host. When the host updates, send the new zip to everyone and run `Install.bat` again.

## How to use it

**Host:**
1. Open **COD4 MAXRANK CONTROL** and press **Start server**.
2. Start the game with **COD4 MAXRANK** and join your server.

**Friends:**
1. Start the game with **COD4 MAXRANK**.
2. Join the host's server from the server list.

When you see **"Max rank unlocked!"**, you have the rank. Restart the game once to see it in the menus.

**Playing over the internet?** The easiest way is [Radmin VPN](https://www.radmin-vpn.com/) or [ZeroTier](https://www.zerotier.com/). They make it work as if everyone were on the same network.

## Use the Control window (recommended)

**COD4 MAXRANK CONTROL** is the easiest way to run your server. Change a setting, press **Save**, and that's it.

| Tab | What you can change |
|---|---|
| **Gun Game** | On/off, random guns or your own list, number of guns, kills per gun, time limit |
| **Maps & Mode** | Gun Game, Team Deathmatch or Mixed. Which maps and in what order, score limits and time limit |
| **Gameplay** | Max rank, friendly fire, killcam, hardcore, radar, respawn delay, watching while dead, spawn protection |
| **Server** | Server name, welcome text, max players, LAN/Internet, passwords |

**While the server is running** (set an rcon password on the Server tab first):

- **Load map now:** play any map in any mode right away (Gun Game, Free-for-all, TDM, S&D, Domination, Headquarters, Sabotage).
- **Back to rotation:** go back to your normal map list.
- **Restart map / Next map**
- **Add bots / Kick all:** test bots that stand still, good for trying Gun Game alone.
- **Players:** see who is playing and their mod version. **Kick**, or **Kick + ban** and **Unban** later.

## Good to know

- Use it only on your **own private server**. Everyone who joins gets the max rank.
- Want to keep your old rank? Back up your profile folder first: `<game folder>\players\profiles\<your name>\`
- **Uninstall:** delete `<game folder>\Mods\maxrank` and the desktop shortcuts. Ranks you already got stay on your profile.
- Settings are also plain text files in `<game folder>\Mods\maxrank\` if you prefer editing them by hand.
