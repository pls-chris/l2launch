# l2launch

[![Latest release](https://img.shields.io/github/v/release/pls-chris/l2launch?label=latest%20release)](https://github.com/pls-chris/l2launch/releases/latest)
[![shellcheck](https://github.com/pls-chris/l2launch/actions/workflows/shellcheck.yml/badge.svg)](https://github.com/pls-chris/l2launch/actions/workflows/shellcheck.yml)

Start a **Lineage II** client on Linux **without Steam**, on any distro.

- No Wine, Proton, Lutris or Steam to install. The first start downloads everything into your home folder.
- **GE-Proton9-27** and **umu-launcher 1.4.4**, pinned. Every download is checked against a checksum written in the script.
- Proton runs inside Valve's **Steam Linux Runtime** container, so it behaves the same on Arch, Debian/Ubuntu, Fedora, openSUSE and SteamOS.
- **One launcher for all your servers:** register each client once, then `l2launch <server>` from anywhere. Every server has its own Wine prefix and settings.
- **Several windows** of one client (multibox): just start it again.
- **Frame limit** (default 60), fps counter, MangoHud, application-menu entry.
- **Colour fix** (optional, vkBasalt): more saturation and contrast plus light sharpening for the pale look of old L2 clients, one key switches it on/off in game.
- **Server updater** (optional): run the client's own `Updater.exe` once with `--update`, or use it as the launcher with `--updater launch`.
- **`--check`** tells you what your PC is missing before anything is downloaded.

Written for the L2Nostos server (Classic 2.0 Saviors, EU Classic 2.0 client), usable for other L2 clients of the same generation.

| Version | State |
|---|---|
| **Command line** (`l2launch.sh`) | Available — everything below |
| **GUI** (GTK4) | Planned — see [GUI](#gui-planned) |
| **Flatpak** | Planned — see [Flatpak](#flatpak-planned) |

---

## Quick start (command line)

Install the script once, register your clients, start them by name:

```bash
mkdir -p ~/.local/bin
curl -L -o ~/.local/bin/l2launch https://raw.githubusercontent.com/pls-chris/l2launch/main/l2launch.sh
chmod +x ~/.local/bin/l2launch

l2launch --add L2Nostos "$HOME/Games/Lineage 2 Nostos"   # the client folder (where system/ is)
l2launch --add L2Dion ~/Games/L2Dion
l2launch --list                                           # your servers
l2launch L2Nostos --check                                 # checks your PC, downloads nothing
l2launch L2Nostos                                         # play, from any folder
l2launch L2Nostos --desktop                               # add it to the application menu
```

- The first start takes some minutes (about 650 MB download), then every start is fast.
- Paths with spaces go in quotes, and inside quotes write `$HOME/…`, not `~/…`.
- `~/.local/bin` is in the `PATH` on most distros. If `l2launch` is "command not found", use `~/.local/bin/l2launch` or add the folder to your `PATH`.
- `L2Nostos` and `L2Dion` are examples. The name you give with `--add` is the name for every other command, and it decides the prefix and the settings.
- `l2launch --help` shows all commands, `l2launch L2Dion --help` shows them with your server's name.

**Menu icon:** put a PNG named like the server next to `system/` in the client folder (`l2dion.png`, or with the exact capitals, `L2Dion.png`). `--desktop` says which icon it used.

You have a server and want to ship the script with your client? See [For server owners](#for-server-owners).

---

## GUI (planned)

A GTK4/libadwaita app on top of this script: your server list on the left, and Play, + Window, Kill, Update, Check and the settings as buttons and switches. It uses the same server list and settings as the command line (`--list --json`, `--check --json` …), so both can be used side by side.

*Not released yet.*

---

## Flatpak (planned)

The launcher and the GUI as one Flatpak, with what it needs inside: its own Mesa **including the 32-bit Vulkan driver** (the part most players miss today), vkBasalt and MangoHud as Flatpak extensions, and Python. Then "What your PC needs" below shrinks to "Flatpak".

*Not released yet.* What still has to be tested: umu's runtime container inside the Flatpak sandbox, and access to the client folders.

---

## What your PC needs

| Need | Why | How to get it |
|---|---|---|
| 64-bit PC (x86_64) | Proton only runs there | — |
| Python 3.10 or newer | umu-run is a Python program | almost every distro has it already |
| curl or wget, tar | first download | almost every distro has them already |
| **Vulkan driver in the bitness of `L2.exe`** | the game draws with Vulkan (DXVK) | `--check` reads `L2.exe` and tells you. Most L2 clients are **32-bit** |
| User namespaces allowed | the runtime container needs them | default on most distros, see Troubleshooting for Ubuntu |
| ~3 GB free disk | Proton + runtime + Wine prefix | in your home folder |
| Internet on the first start | downloads | — |
| *vkBasalt, 64- and 32-bit (optional)* | only for the colour fix (on by default when installed) | see below; `--check` shows which one you have |

**32-bit Vulkan driver.** Every distro has the normal 64-bit one. The 32-bit one is what most people miss:

| Distro | AMD | Intel | NVIDIA |
|---|---|---|---|
| Arch, CachyOS, Manjaro, EndeavourOS | `lib32-vulkan-radeon` | `lib32-vulkan-intel` | `lib32-nvidia-utils` |
| Debian, Ubuntu, Mint, Pop!_OS | `sudo dpkg --add-architecture i386 && sudo apt update && sudo apt install mesa-vulkan-drivers:i386` | same | the `:i386` package of your NVIDIA driver |
| Fedora | `mesa-vulkan-drivers.i686` | same | `xorg-x11-drv-nvidia-libs.i686` (RPM Fusion) |

(On Arch the `lib32-` packages need the `[multilib]` repo.)

**vkBasalt (optional, only for the colour fix).** A Vulkan layer that changes the picture after the game draws it. Install both bitnesses: the game uses the one of `L2.exe` (most L2 clients are **32-bit**), and on Arch the 32-bit package needs the 64-bit one anyway.

| Distro | 64-bit | 32-bit |
|---|---|---|
| Arch, CachyOS, Manjaro, EndeavourOS (AUR) | `vkbasalt` | `lib32-vkbasalt` |
| Debian, Ubuntu, Mint, Pop!_OS | `sudo apt install vkbasalt` | `sudo dpkg --add-architecture i386 && sudo apt update && sudo apt install vkbasalt:i386` |
| Fedora | `sudo dnf install vkBasalt` | `sudo dnf install vkBasalt.i686` |

`--check` prints `vkBasalt layer: 64-bit found/missing, 32-bit found/missing` and which one your `L2.exe` needs. Without vkBasalt everything works, just without the colour fix.

Works on: Arch/CachyOS, Debian/Ubuntu, Fedora, openSUSE, SteamOS and other immutable distros. Nothing is installed system-wide, and no root is needed. It does **not** work on ARM PCs or on musl distros (Alpine).

---

## Updating the script

Download it again over the old file, with the same name. Prefixes, settings, the server list and menu entries stay.

```bash
curl -L -o ~/.local/bin/l2launch https://raw.githubusercontent.com/pls-chris/l2launch/main/l2launch.sh
l2launch --version
```

(For a copy in a client folder: the same with its own name, e.g. `-o l2dion.sh`.)

Right after a new release, `raw.githubusercontent.com` can still give the old file for about 5 minutes (cache). If `--version` shows the old number, wait, or download the release tag directly: `…/pls-chris/l2launch/v1.11.1/l2launch.sh` (the tag instead of `main`). The [Releases](https://github.com/pls-chris/l2launch/releases) and [CHANGELOG](CHANGELOG.md) say what changed.

---

## Your servers

```bash
l2launch --add L2Dion ~/Games/L2Dion        # register (once); again with a new folder if you moved it
l2launch --list                             # name, folder (missing?), which windows run
l2launch L2Dion                             # play (the same as l2launch --name L2Dion)
l2launch L2Dion --fps 144                   # any command after the name
l2launch L2Dion --exe system/l2.exe         # the exe by hand, only if it isn't found (default auto)
l2launch L2Dion --desktop                   # menu entry
l2launch --remove L2Dion                    # off the list; prefix and settings stay
```

- The list is `~/.config/l2launch/clients.conf` (`Name=/client/folder` per line).
- Names don't care about capitals: `l2dion`, `L2Dion` and `L2DION` are the same server. Only letters and digits count for the technical name (`L2-Dion` → `l2dion`).
- Started without a name and without a client next to it, the script shows the list.
- Moved a client folder? `--add` it again with the new folder. The menu entry keeps working, it has only the name.
- The exe is found by itself: `system/L2.exe` in any case, or `system-*/L2.exe` (EU clients use `system-eu/`). `--exe` is only for unusual clients.
- Without the list: `l2launch --client ~/Games/L2Dion --name L2Dion …`, or `L2_CLIENT=… L2_NAME=…`.

What belongs to one server, by its name:

| | `L2Nostos` | `L2Dion` |
|---|---|---|
| Wine prefix | `~/.local/share/l2nostos/prefix` | `~/.local/share/l2dion/prefix` |
| Settings | `~/.config/l2nostos/launcher.conf` | `~/.config/l2dion/launcher.conf` |
| Menu entry (`--desktop`) | its `--title`, icon `l2nostos.png` / `L2Nostos.png` | its `--title`, icon `l2dion.png` / `L2Dion.png` |
| Window class | `steam_app_l2nostos` | `steam_app_l2dion` |
| Proton + umu | shared (`~/.local/share/l2launch/`), downloaded once | shared |

---

## Several windows of one client (multibox)

**Just start it again.** While window 1 runs, the next `l2launch L2Dion` — from the terminal or the same menu entry — opens window 2, then 3, up to 9. Like starting `L2.exe` twice on Windows. You don't need `--box` for that.

```bash
l2launch L2Dion --status          # which windows run
l2launch L2Dion --kill            # stop all windows
l2launch L2Dion --box 2 --kill    # stop only window 2
l2launch L2Dion --multi off       # only one window: a 2nd start says "already running"
```

- Every window has its **own Wine prefix** (`~/.local/share/<name>/prefix-box2`, a few hundred MB, the first start of a new window takes a minute). In one shared prefix a second start would only wait behind the first one.
- Settings (fps, HUD, title) are shared by all windows.
- Window class: `steam_app_<name>2`, `steam_app_<name>3`… — window rules should match `^steam_app_<name>[0-9]*$`.
- Each window needs its **own account** (one account can't be online twice), and the **server** decides how many windows per PC it allows.
- `--box N` picks one exact window: to stop only that one (above), to start exactly that one (`l2launch L2Dion --box 3`), or for its own menu entry (`--box 2 --desktop` makes "<title> #2", icon `<name>2.png` if it exists).

---

## Settings

Saved per server and used on every start:

```bash
l2launch L2Dion --fps 144          # frame limit (15-1000), default 60
l2launch L2Dion --fps off          # no frame limit
l2launch L2Dion --hud off          # hide the fps counter (top-left corner, default on)
l2launch L2Dion --mangohud on      # MangoHud overlay instead (if installed)
l2launch L2Dion --multi off        # one window only (default on: next start = next window)
l2launch L2Dion --vkbasalt on      # colour fix: on / off / auto (default auto = on when vkBasalt is installed)
l2launch L2Dion --saturation 1.05  # colour, 1.0 = unchanged (0.5-2.0), default 1.05
l2launch L2Dion --contrast 1.05    # contrast, 1.0 = unchanged (0.5-2.0), default 1.05
l2launch L2Dion --sharpness 0.3    # sharpening (AMD CAS), 0 = off (0-1), default 0.3
l2launch L2Dion --vkbasalt-key Pause   # key that switches the effect on/off, default Delete
l2launch L2Dion --updater launch   # start the server's updater instead of L2.exe (see below)
l2launch L2Dion --local-d3d9 off   # move the client's own d3d9.dll aside (black screen fix, see below)
l2launch L2Dion --ping off         # no ping behind the server names (only for clients with a server-ping.conf, see below)
l2launch L2Dion --ui 125           # size of windows and text in the game (only for clients that ship it, see below)
l2launch L2Dion --exe system/l2.exe    # the exe by hand (default auto)
l2launch L2Dion --title "My Server"    # name in messages and in the menu
l2launch L2Dion --settings         # show what is set
```

Why 60 by default: L2 does not need more, and without a limit the GPU can run at full power even in the character select screen (heat, fan noise, battery on laptops).

**Colour fix.** Old L2 clients look pale on modern screens. When vkBasalt is installed (see "What your PC needs"), the colour fix is on by default (`--vkbasalt auto`); `--vkbasalt off` turns it off, `--vkbasalt on` forces it and warns if the layer is missing. When it is on, the script writes a small colour table (saturation + contrast) and a vkBasalt config next to the settings, and starts the game with the layer on. Press **Delete** in game to compare with and without (Home is a bad key: L2 uses it for the camera). Colour settings and the key are read when the game starts, so restart the game after a change. Sharpening alone already makes textures look crisper, so the game looks better even at saturation 1.0 and contrast 1.0; `--sharpness 0` turns it off. If all three are neutral (1.0 / 1.0 / 0), vkBasalt is not loaded at all.

For one start only:

```bash
L2_FPS=off l2launch L2Dion
L2_HUD=off l2launch L2Dion
L2_VKBASALT=off l2launch L2Dion               # once without the colour fix
```

Other commands: `--kill` (stop all windows, also stuck starts and Wine left behind by a closed terminal), `--status` (which windows run), `--update` (run the server's updater once, see below), `--winecfg` (Wine settings of this server's prefix), `--reset-prefix` (fresh prefix, the old one is kept aside), `--version`, `--help`.

---

## The server's updater / launcher

Many servers ship an `Updater.exe` (or `Launcher.exe`) in the client root, next to `system/`. The script finds it by itself (any case); for another name use `--updater-exe <file>` (`--updater-exe auto` goes back).

```bash
l2launch L2Dion --update            # run it once: patch the client, close it, done
l2launch L2Dion --updater launch    # every start opens the updater, its own button starts the game
l2launch L2Dion --updater off       # default: start L2.exe directly
```

- It runs in window 1's prefix with the same Proton, and with the client folder as working folder. Its output goes to `~/.local/share/<name>/last-update.log` (`--update`) or `last-run.log` (`--updater launch`).
- `--update` refuses while a game window runs, because the updater changes files the game uses. `--kill` first.
- With `--updater launch` the game started by the updater's button gets the same frame limit, HUD and colour fix. The script ends when the game is closed. Boxes 2-9 start `L2.exe` directly, so only window 1 runs the updater.
- Most of these updaters are **.NET** programs. Proton runs them with its built-in wine-mono, nothing to install. `--check` shows which updater it found and if it is .NET. Don't install the real .NET with winetricks into the prefix: in our test it broke the prefix (`--reset-prefix` fixes that).
- If the updater shows an error (for example `404 (Not Found)`), that is between the updater and the server. The client still starts with its start button or with `--updater off`.

---

## The client's own d3d9.dll (black screen)

Some clients ship a `d3d9.dll` in their system folder, for example Kegetys' "D3D9 antilag" (with an `antilag.cfg` next to it). Wine loads that file **in front of** DXVK, and the game window stays black (the splash and the sound may still work). `--check` warns when there is one.

```bash
l2launch L2Dion --local-d3d9 off    # rename it to d3d9.dll.l2launch-off before every start
l2launch L2Dion --local-d3d9 on     # default: leave it; also puts a moved file back
```

Nothing is lost: what the antilag wrapper does (frame limit) is done by DXVK (`--fps`). The rename happens before every start and, with an updater, twice a second while the updater runs, because an update can bring the file back. The script does this only if you set it.

---

## Ping in the server list

The game's server list has no ping column. When a server has more than one way in (a proxy per region), the player should see which one is the best **for him**. If the client has a `server-ping.conf` in its root folder, the script measures every address before the start and writes the result behind the name:

```
My Server - EU - 48 ms
My Server - EU (Backup) - 95 ms
```

```bash
l2launch MyServer --ping           # measure now and show the parts
# My Server - EU: 48 ms  (you to the proxy 28, proxy to the server 20)
l2launch MyServer --ping off       # names without ping (saved), --ping on = default
```

What the number is: the script sends the first packet of the game to the game port, with the protocol number -2. That is the client's own way to ask "are you there", and the server only closes the connection. The time until then is the **whole way**: you → proxy → server and back. A normal ping reaches only the proxy; the difference is the proxy → server part. The time of a TCP connect would not be enough: many mobile networks (and some DDoS filters) answer it themselves, and then every server looks near.

It is measured once per start (3 connections per address, about 2 seconds, up to 5 when a server does not answer, results kept for 60 seconds), not while you play. No answer at all = `offline`. If the proxy answers but the server behind it does not, the name stays without a number and the text output says so. A client that logs in at a private address (inside the server's own network) keeps the plain names, and `--updater launch` does not measure in window 1.

---

## Interface size

Old L2 clients have no option for a bigger interface, so windows and text are tiny on a big monitor. A client can ship more sizes: a `ui-sizes.zip` and its own small start file next to `L2.exe` (L2Nostos does). Then there are two ways to choose, both do the same:

- in the game (L2Nostos: the "tT" button at the chat), then close it and start it again
- or from here, with the game closed:

```bash
l2launch MyServer --ui             # the size now, and which sizes the client has
l2launch MyServer --ui 125         # from the next start
```

l2launch finds the start file by itself and starts it instead of `L2.exe`. It only writes your choice into the client's `WindowsInfo.ini`, the start file does the rest. Clients without `ui-sizes.zip`: nothing changes, `L2.exe` starts like before.

**Two monitors with different sizes:** every start file remembers its own size, places of the windows and resolution. Make a copy of it with a minus in the name, and give it a name of its own in the server list:

```bash
cd ~/Games/MyServer
cp system/MyServer.exe system/MyServer-2.exe
l2launch --add MyServer2 "$PWD"
l2launch MyServer2 --exe system/MyServer-2.exe
l2launch MyServer2                 # monitor 2: start it once, then choose the size
```

---

## How it works

```
l2launch L2Dion
 └─ umu-run 1.4.4             launcher by Open Wine Components
     └─ Steam Linux Runtime    Valve's container with fixed libraries
         └─ GE-Proton9-27      Wine + DXVK
             └─ Wine prefix    ~/.local/share/l2dion/prefix
                 └─ system/L2.exe
```

1. **Client.** The name gives the client folder (server list, or the script's own folder for a copy in a client folder), the prefix and the settings.
2. **Check.** It checks the list in "What your PC needs" and says what is missing.
3. **Download, once.** It downloads GE-Proton9-27 (~450 MB from GitHub) and umu-launcher 1.4.4 (~0.5 MB). Both versions and their checksums are fixed in the script. A damaged or changed download is refused. If Steam already has GE-Proton9-27 in `compatibilitytools.d`, that one is used.
4. **Runtime, once.** On the first start umu-run downloads Valve's Steam Linux Runtime (~200 MB from repo.steampowered.com). Proton runs inside it, so the game sees the same libraries on every distro.
5. **Prefix.** Each server gets its own Wine prefix (and each extra window one more). It never touches Steam's prefixes or any other Wine setup.
6. **Start.** It starts the client's exe — `system/L2.exe` in any case, `system-*/L2.exe` on EU clients, or the one set with `--exe` — from its own folder. The client draws with Direct3D 9, and DXVK turns that into Vulkan. The frame limit is DXVK's own (`DXVK_FRAME_RATE`).
7. **Log.** Proton's output goes to `~/.local/share/<name>/last-run.log`. When the game exits with an error, the last 25 lines are shown.

**Why GE-Proton 9 and not 10:** the Classic clients we tested crash at login with Proton 10. 9-27 is the last 9.x, so it is pinned on purpose.

**What it does not do:** by default it starts `L2.exe` directly, and a server's own launcher or updater runs only with `--update` or `--updater launch` (see above). The script does not patch or bypass anything in the client. It can change three things in the client folder: rename the client's own `d3d9.dll` with `--local-d3d9 off`, note the interface size in `WindowsInfo.ini` with `--ui`, and the server names in `ServerName*.dat` when the client ships a `server-ping.conf` (`--ping off` = never).

---

## Files

| Folder | What | Size |
|---|---|---|
| `~/.local/bin/l2launch` | the script | 70 KB |
| `~/.config/l2launch/clients.conf` | your server list | tiny |
| `~/.local/share/l2launch/GE-Proton9-27` | Proton (shared). If Steam already has GE-Proton9-27 in `~/.steam/root/compatibilitytools.d/`, that one is used and this folder stays empty | 1.3 GB |
| `~/.local/share/l2launch/umu-1.4.4` | umu-run (shared) | 0.5 MB |
| `~/.local/share/<name>/prefix` | Wine prefix of one server (`prefix-box2`… for more windows) | a few hundred MB each |
| `~/.local/share/<name>/last-run.log` | log of the last start | small |
| `~/.local/share/<name>/last-update.log` | log of the last `--update` | small |
| `~/.local/share/umu` | Steam Linux Runtime (shared with other umu games) | under 1 GB |
| `~/.config/<name>/launcher.conf` | settings of one server | tiny |
| `~/.config/<name>/vkBasalt.conf`, `colour.cube` | colour fix (written on every start with `--vkbasalt on`) | tiny |
| `~/.local/share/applications/<name>.desktop` | menu entry (only with `--desktop`) | tiny |

`<name>` is the server name in lowercase letters and digits (`L2Dion` → `l2dion`).

The script does not change the client folder, except `--local-d3d9 off` (renames `d3d9.dll`), `--ui` (one line in `WindowsInfo.ini`) and the ping in the server names (`ServerName*.dat`, only with a `server-ping.conf`). The game and the server's updater write their own files there (options, key bindings, patches) like on Windows.

**Remove everything:** `rm -rf ~/.local/share/l2launch ~/.config/l2launch ~/.local/bin/l2launch`, and per server `~/.local/share/<name> ~/.config/<name> ~/.local/share/applications/<name>*.desktop`. `~/.local/share/umu` is shared with other umu games (Lutris, Heroic, Faugus): delete it only if nothing else uses it.

---

## Troubleshooting

**Black screen, or the game closes right away.** Most of the time the 32-bit Vulkan driver is missing. Run `l2launch <server> --check`. The log is in `~/.local/share/<name>/last-run.log`.

**Black game window, but the splash showed and the log has no error.** The client has its own `d3d9.dll` in front of DXVK. `--check` warns about it; `--local-d3d9 off` fixes it (see "The client's own d3d9.dll").

**"… is not in the server list. Did you mean …?"** A typo in the server name — the script refuses it and names the closest server you have (`l2launch --list` shows all). Before 1.8.0 a typo made a new empty client: delete its `~/.config/<typo>` folder. "unknown option" for a name means the script is older than 1.7.1 (`l2launch --version`, see "Updating the script").

**"General protection fault!" when you exit the game** (history starts with `TSFImpl::Uninitialize <- … NCIME …`). Some clients crash in their text-input (IME) part while they shut down under Wine. It comes after the client saved its options, so nothing is lost: press OK. Turning off Wine's text services (`WINEDLLOVERRIDES=msctf=d`) does not help, the same crash then comes at start.

**"user namespaces are blocked" (Ubuntu 24.04 and newer).** AppArmor blocks them, and the runtime container can not start. Fix:
```bash
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0                                   # until reboot
echo 'kernel.apparmor_restrict_unprivileged_userns=0' | sudo tee /etc/sysctl.d/60-userns.conf  # permanent
```
This turns off one of Ubuntu's security hardening options. Only do it if you need it.

**The camera spins by itself.** A gamepad, or something that looks like one (some headsets, drawing tablets), is read as a joystick. In game: Options → turn off **Support Gamepad**. Server owners can ship `UseJoystick=False` in `L2.ini` / `Option.ini`.

**Colours look pale / washed out.** Install vkBasalt (see "What your PC needs"); with the default `--vkbasalt auto` it is then used. If nothing changes in game, run `--check`: most of the time the **32-bit** vkBasalt package is missing (`lib32-vkbasalt`, `vkbasalt:i386`, `vkBasalt.i686`). `--settings` shows `VKBASALT = auto -> on/off` — the key and the colour values do nothing while it is off. Delete switches the effect, so press it once in case it is just off.

**It stays at "starting…" and nothing opens.** The script prints nothing more while the game runs. The game window may simply be on another workspace or monitor. Starting it again opens a second window (see multibox); `--kill` stops all of them, including a stuck start.

**The terminal stays busy while you play.** That is normal: the script waits for the game and ends when the game closes. If you close the terminal, the game closes too, but Wine can stay behind in the background; the next start then waits for it and looks stuck. `--kill` cleans that up. Started from the menu entry, there is no terminal.

**The window opens on the wrong monitor, at a strange place or with a strange size** (several monitors). Wine places the game by XWayland's *primary* monitor, and XWayland may have none, or lay the monitors out differently than your desktop. `xrandr --listmonitors` shows its layout (`*` = primary); set it with `xrandr --output <name> --primary` and add that line to your compositor's autostart (it is lost when the compositor restarts). The client saves its window size and place on exit in `Option.ini` in its system folder (`GamePlayViewportX/Y` = size, `GamePlayViewportStartX/Y` = place, counted from the primary monitor's top-left corner): change the size in game, or edit those lines with the game closed. A compositor rule that sets the window size has no effect, the client sets its own size after it.

**It stopped starting after it worked before.** `--reset-prefix`, then start again. The old prefix is kept as `prefix.old.<date>`.

**Hyprland: a small empty window stays on screen.** That's the client's splash window: empty title, class `steam_app_<name>` (`steam_app_<name>2`… for more windows). The game window's title is `Lineage II`. Lua config:
```lua
hl.window_rule({
    name      = "l2-splash",
    match     = { class = "^steam_app_l2dion[0-9]*$", title = "^$" },
    workspace = "special:l2splash silent",
})
```

---

## For server owners

You can ship the script with your client. A copy in the client folder needs no server list: the **file name** is the server name.

```bash
cd /path/to/your/client                       # the folder where system/ is
curl -L -o l2myserver.sh https://raw.githubusercontent.com/pls-chris/l2launch/main/l2launch.sh
chmod +x l2myserver.sh
./l2myserver.sh --check
./l2myserver.sh                               # play
```

`./l2myserver.sh --help` shows the commands with that name. Everything else in this README works the same: where it says `l2launch L2Dion <command>`, it is `./l2myserver.sh <command>`.

1. Name the copy after your server, only small letters and digits (`l2myserver.sh`).
2. Add `l2myserver.png` next to it (menu icon).
3. Tell players to run `./l2myserver.sh --title "My Server"` once. If your client needs its updater, tell them `--updater launch` (or `--update` before playing); if it ships its own `d3d9.dll`, `--local-d3d9 off`.
4. More than one entry in the server list (a proxy per region)? Put a `server-ping.conf` in the client root, then every player sees his own ping behind each name:

   ```
   # entry in ServerName*.dat (= server id - 1) = address the players connect to[:game port, default 7777]
   1 = eu.example.org
   2 = eu-backup.example.org
   ```

   Use DNS names, so an address can change without a new client. Your firewall sees 3 new connections per address and start, and the game server must close the connection for protocol number -2 (Mobius does). Works with a `ServerName*.dat` that is written with the l2encdec key; one with NCSOFT's original key is left as it is.
5. Link this README for requirements and troubleshooting.

Players then need nothing else from you for Linux. Players who have `l2launch` already just add your client to their list: `l2launch --add MyServer /path/to/client`. **Same name = same client:** both ways use the same prefix and settings, so nothing is set up again.

---

## For programs (`--json`)

The coming GUI, or your own scripts, can drive the launcher without reading text. Add `--json` anywhere on the line:

```bash
l2launch --list --json
l2launch L2Dion --check --json
l2launch L2Dion --status --json      # {"running":[1,2], ...}
l2launch L2Dion --fps 144 --json     # answers with the new settings
```

Every answer is one JSON object on stdout with `ok`, `version`, `name`, `title`, `client`, `exe`, the command's own fields and `messages` (`[{"level":"info|warn|error","text":...}]`). An error gives `"ok":false`, an `error` text and exit code 1. `--check --json` has a `checks` object (`arch`, `python`, `download`, `tools`, `userns`, `vulkan`, `exe_bits`, `vkbasalt64`, `vkbasalt32`, `local_d3d9`, `updater`, `updater_dotnet`, `disk_free_mb`) plus `proton` (path or empty), `umu` and `runtime` (already downloaded or not). `--list --json` (also `--add`, `--remove`) gives `clients`: `[{"name","id","title","client","exists","running":[...]}]`. For starting the game use the text output (no colour codes when it is not a terminal; `NO_COLOR=1` also turns them off) and `last-run.log`.

---

## Updating the pins (maintainers)

The versions and checksums are at the top of the script (`GE_VER`, `GE_SHA512`, `UMU_VER`, `UMU_SHA256`):

```bash
curl -LO https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-ProtonX-Y/GE-ProtonX-Y.sha512sum
curl -LO https://github.com/Open-Wine-Components/umu-launcher/releases/download/<ver>/umu-launcher-<ver>-zipapp.tar && sha256sum umu-launcher-*-zipapp.tar
```

Test a new Proton with real clients first — the Classic clients we tested crash at login with Proton 10.

---

## Credits

- [GE-Proton](https://github.com/GloriousEggroll/proton-ge-custom) by GloriousEggroll
- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher) by Open Wine Components
- [vkBasalt](https://github.com/DadSchoorse/vkBasalt) by DadSchoorse (optional colour fix)
- [Steam Linux Runtime](https://gitlab.steamos.cloud/steamrt/steam-runtime-tools) and [Proton](https://github.com/ValveSoftware/Proton) by Valve, [DXVK](https://github.com/doitsujin/dxvk) by Philip Rebohle

Not affiliated with NCSOFT. Lineage II is a trademark of NCSOFT Corporation. This repository contains no game files.

## License

[MIT](LICENSE) © 2026 pls-chris
