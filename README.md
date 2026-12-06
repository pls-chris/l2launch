# l2launch

Start a **Lineage II** client on Linux **without Steam**, on any distro, with one script.

- No Wine, Proton, Lutris or Steam to install. The first start downloads everything into your home folder.
- **GE-Proton9-27** and **umu-launcher 1.4.4**, pinned. Every download is checked against a checksum written in the script.
- Proton runs inside Valve's **Steam Linux Runtime** container, so it behaves the same on Arch, Debian/Ubuntu, Fedora, openSUSE and SteamOS.
- **Own Wine prefix per client.** Rename the script and you have a second, separate client.
- **Frame limit** (default 60), fps counter, MangoHud, application-menu entry.
- **Colour fix** (optional, vkBasalt): more saturation and contrast plus light sharpening for the pale look of old L2 clients, one key switches it on/off in game.
- **Server updater** (optional): run the client's own `Updater.exe` once with `--update`, or use it as the launcher with `--updater launch`.
- **Server list** (optional): one script for all your clients, `--add` once, then `--name <server>` from anywhere.
- **`--check`** tells you what your PC is missing before anything is downloaded.

Written for the L2Nostos server (Classic 2.0 Saviors, First Age client), usable for other L2 clients of the same generation.

---

## Quick start

```bash
cd /path/to/your/L2/client                    # the folder where system/ is
curl -LO https://raw.githubusercontent.com/pls-chris/l2launch/main/l2launch.sh
mv l2launch.sh l2myserver.sh                  # name it after the server
chmod +x l2myserver.sh
./l2myserver.sh --check                       # checks your PC, downloads nothing
./l2myserver.sh                               # play
```

The first start takes some minutes (about 650 MB download), then every start is fast.

```bash
./l2myserver.sh --title "My Server"           # name in messages and in the menu
./l2myserver.sh --desktop                     # add it to the application menu
```

For a menu icon, put a PNG with the same name next to the script (`l2myserver.png`, or exactly the script's name like `L2MyServer.png`). `--desktop` says which icon it used.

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
| *vkBasalt, 64- and 32-bit (optional)* | only for the colour fix `--vkbasalt on` | see below; `--check` shows which one you have |

**32-bit Vulkan driver.** Every distro has the normal 64-bit one. The 32-bit one is what most people miss:

| Distro | AMD | Intel | NVIDIA |
|---|---|---|---|
| Arch, CachyOS, Manjaro, EndeavourOS | `lib32-vulkan-radeon` | `lib32-vulkan-intel` | `lib32-nvidia-utils` |
| Debian, Ubuntu, Mint, Pop!_OS | `sudo dpkg --add-architecture i386 && sudo apt update && sudo apt install mesa-vulkan-drivers:i386` | same | the `:i386` package of your NVIDIA driver |
| Fedora | `mesa-vulkan-drivers.i686` | same | `xorg-x11-drv-nvidia-libs.i686` (RPM Fusion) |

(On Arch the `lib32-` packages need the `[multilib]` repo.)

**vkBasalt (optional, only for `--vkbasalt on`).** A Vulkan layer that changes the picture after the game draws it. Install both bitnesses: the game uses the one of `L2.exe` (most L2 clients are **32-bit**), and on Arch the 32-bit package needs the 64-bit one anyway.

| Distro | 64-bit | 32-bit |
|---|---|---|
| Arch, CachyOS, Manjaro, EndeavourOS (AUR) | `vkbasalt` | `lib32-vkbasalt` |
| Debian, Ubuntu, Mint, Pop!_OS | `sudo apt install vkbasalt` | `sudo dpkg --add-architecture i386 && sudo apt update && sudo apt install vkbasalt:i386` |
| Fedora | `sudo dnf install vkBasalt` | `sudo dnf install vkBasalt.i686` |

`--check` prints `vkBasalt layer: 64-bit found/missing, 32-bit found/missing` and which one your `L2.exe` needs. Without vkBasalt everything works, just without the colour fix.

Works on: Arch/CachyOS, Debian/Ubuntu, Fedora, openSUSE, SteamOS and other immutable distros. Nothing is installed system-wide, and no root is needed. It does **not** work on ARM PCs or on musl distros (Alpine).

---

## Several clients

The **file name** of the script decides everything that belongs to one client:

| | `l2nostos.sh` | `l2dion.sh` |
|---|---|---|
| Wine prefix | `~/.local/share/l2nostos/prefix` | `~/.local/share/l2dion/prefix` |
| Settings | `~/.config/l2nostos/launcher.conf` | `~/.config/l2dion/launcher.conf` |
| Menu entry (`--desktop`) | its `--title`, icon `l2nostos.png` | its `--title`, icon `l2dion.png` |
| Window class | `steam_app_l2nostos` | `steam_app_l2dion` |
| Proton + umu | shared (`~/.local/share/l2launch/`), downloaded once | shared |

Only letters and digits count in the name (`l2-dion.sh` becomes `l2dion`).

### One script for all clients: the server list

Since 1.7.0 the script doesn't have to be in the client folder. Keep one `l2launch.sh` anywhere (for example `~/.local/bin/`), register your clients once, and start them by name:

```bash
l2launch.sh --add L2Dion ~/Games/L2Dion        # once per client
l2launch.sh --add L2Nostos ~/Games/L2Nostos
l2launch.sh --list                             # your servers, their folders, what runs
l2launch.sh --name L2Dion                      # play, from any folder
l2launch.sh L2Dion                             # the same, shorter
l2launch.sh --name L2Dion --fps 144            # every command works after --name
l2launch.sh --name L2Dion --exe system/l2.exe  # exe by hand, if it isn't found (default auto)
l2launch.sh --name L2Dion --desktop            # menu entry "L2Dion"
l2launch.sh --remove L2Dion                    # off the list; prefix and settings stay
```

- The list is `~/.config/l2launch/clients.conf` (`Name=/client/folder` per line).
- **Same name = same client** as a renamed copy: `--add L2Dion …` uses the prefix and settings that `L2Dion.sh` already made. Copies in client folders keep working.
- Started without `--name` and without a client next to it, the script shows the list.
- Moved a client folder? `--add` it again with the new folder; the menu entry keeps working (it has only the name).
- Without the list: `l2launch.sh --client ~/Games/L2Dion --name L2Dion …`, or `L2_CLIENT=… L2_NAME=…`.

---

## Several windows of one client (multibox)

**Just start it again.** While window 1 runs, the next start — from the terminal or the same menu entry — opens window 2, then 3, up to 9. Like starting `L2.exe` twice on Windows.

```bash
./l2myserver.sh --kill           # stop all windows
./l2myserver.sh --box 2 --kill   # stop only window 2
./l2myserver.sh --box 2          # start exactly window 2
./l2myserver.sh --multi off      # only one window: a 2nd start says "already running"
```

- Every window has its **own Wine prefix** (`~/.local/share/<name>/prefix-box2`, a few hundred MB, the first start of a new window takes a minute). In one shared prefix a second start would only wait behind the first one.
- Settings (fps, HUD, title) are shared by all windows.
- Window class: `steam_app_<name>2`, `steam_app_<name>3`… — window rules should match `^steam_app_<name>[0-9]*$`.
- Each window needs its **own account** (one account can't be online twice), and the **server** decides how many windows per PC it allows.
- Want separate menu entries anyway? `--box 2 --desktop` makes "<title> #2" (icon `l2myserver2.png` if it exists).

---

## Settings

Settings are saved per client and used on every start:

```bash
./l2myserver.sh --fps 144          # frame limit (15-1000), default 60
./l2myserver.sh --fps off          # no frame limit
./l2myserver.sh --hud on           # fps counter in the top-left corner
./l2myserver.sh --mangohud on      # MangoHud overlay instead (if installed)
./l2myserver.sh --multi off        # one window only (default on: next start = next window)
./l2myserver.sh --vkbasalt on      # colour fix (needs vkBasalt, see "What your PC needs")
./l2myserver.sh --saturation 1.05  # colour, 1.0 = unchanged (0.5-2.0), default 1.05
./l2myserver.sh --contrast 1.05    # contrast, 1.0 = unchanged (0.5-2.0), default 1.05
./l2myserver.sh --sharpness 0.3    # sharpening (AMD CAS), 0 = off (0-1), default 0.3
./l2myserver.sh --vkbasalt-key Pause   # key that switches the effect on/off, default Delete
./l2myserver.sh --updater launch   # start the server's updater instead of L2.exe (see below)
./l2myserver.sh --local-d3d9 off   # move the client's own d3d9.dll aside (black screen fix, see below)
./l2myserver.sh --title "My Server"
./l2myserver.sh --settings         # show what is set
```

Why 60 by default: L2 does not need more, and without a limit the GPU can run at full power even in the character select screen (heat, fan noise, battery on laptops).

**Colour fix.** Old L2 clients look pale on modern screens. With `--vkbasalt on` the script writes a small colour table (saturation + contrast) and a vkBasalt config next to the settings, and starts the game with the layer on. Press **Delete** in game to compare with and without (Home is a bad key: L2 uses it for the camera). Colour settings and the key are read when the game starts, so restart the game after a change. Sharpening alone already makes textures look crisper, so the game looks better even at saturation 1.0 and contrast 1.0; `--sharpness 0` turns it off. If all three are neutral (1.0 / 1.0 / 0), vkBasalt is not loaded at all.

For one start only:

```bash
L2_FPS=off ./l2myserver.sh
L2_HUD=on ./l2myserver.sh
L2_VKBASALT=off ./l2myserver.sh               # once without the colour fix
L2_CLIENT=/path/to/client ./l2myserver.sh     # script not inside the client folder
```

Other commands: `--box N` (exactly window N, see above), `--kill` (stop all windows, also stuck starts and Wine left behind by a closed terminal), `--status` (which windows run), `--update` (run the server's updater once, see below), `--winecfg` (Wine settings of this client's prefix), `--reset-prefix` (fresh prefix, the old one is kept aside), `--version`, `--help`.

---

## The server's updater / launcher

Many servers ship an `Updater.exe` (or `Launcher.exe`) in the client root, next to `system/`. The script finds it by itself (any case); for another name use `--updater-exe <file>` (`--updater-exe auto` goes back).

```bash
./l2myserver.sh --update            # run it once: patch the client, close it, done
./l2myserver.sh --updater launch    # every start opens the updater, its own button starts the game
./l2myserver.sh --updater off       # default: start L2.exe directly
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
./l2myserver.sh --local-d3d9 off    # rename it to d3d9.dll.l2launch-off before every start
./l2myserver.sh --local-d3d9 on     # default: leave it; also puts a moved file back
```

Nothing is lost: what the antilag wrapper does (frame limit) is done by DXVK (`--fps`). The rename happens before every start and, with an updater, twice a second while the updater runs, because an update can bring the file back. This is the only time the script changes something in the client folder, and only if you set it.

---

## How it works

```
l2myserver.sh
 └─ umu-run 1.4.4             launcher by Open Wine Components
     └─ Steam Linux Runtime    Valve's container with fixed libraries
         └─ GE-Proton9-27      Wine + DXVK
             └─ Wine prefix    ~/.local/share/l2myserver/prefix
                 └─ system/L2.exe
```

1. **Check.** It checks the list above and says what is missing.
2. **Download, once.** It downloads GE-Proton9-27 (~450 MB from GitHub) and umu-launcher 1.4.4 (~0.5 MB). Both versions and their checksums are fixed in the script. A damaged or changed download is refused. If Steam already has GE-Proton9-27 in `compatibilitytools.d`, that one is used.
3. **Runtime, once.** On the first start umu-run downloads Valve's Steam Linux Runtime (~200 MB from repo.steampowered.com). Proton runs inside it, so the game sees the same libraries on every distro.
4. **Prefix.** Each client gets its own Wine prefix. It never touches Steam's prefixes or any other Wine setup.
5. **Start.** It starts `system/L2.exe` (any case, `l2.exe` works too). The client draws with Direct3D 9, and DXVK turns that into Vulkan. The frame limit is DXVK's own (`DXVK_FRAME_RATE`).
6. **Log.** Proton's output goes to `~/.local/share/<name>/last-run.log`. When the game exits with an error, the last 25 lines are shown.

**Why GE-Proton 9 and not 10:** the Classic clients we tested crash at login with Proton 10. 9-27 is the last 9.x, so it is pinned on purpose.

**What it does not do:** by default it starts `L2.exe` directly, and a server's own launcher or updater runs only with `--update` or `--updater launch` (see above). The script does not patch or bypass anything in the client. The only change it can make in the client folder is renaming the client's own `d3d9.dll` with `--local-d3d9 off`.

---

## Files

| Folder | What | Size |
|---|---|---|
| `~/.local/share/l2launch/GE-Proton9-27` | Proton (shared). If Steam already has GE-Proton9-27 in `~/.steam/root/compatibilitytools.d/`, that one is used and this folder stays empty | 1.3 GB |
| `~/.local/share/l2launch/umu-1.4.4` | umu-run (shared) | 0.5 MB |
| `~/.local/share/<name>/prefix` | Wine prefix of one client | a few hundred MB |
| `~/.local/share/<name>/last-run.log` | log of the last start | small |
| `~/.local/share/<name>/last-update.log` | log of the last `--update` | small |
| `~/.local/share/umu` | Steam Linux Runtime (shared with other umu games) | under 1 GB |
| `~/.config/<name>/launcher.conf` | settings of one client | tiny |
| `~/.config/<name>/vkBasalt.conf`, `colour.cube` | colour fix (written on every start with `--vkbasalt on`) | tiny |
| `~/.local/share/applications/<name>.desktop` | menu entry (only with `--desktop`) | tiny |

The script does not change the client folder, except `--local-d3d9 off` (renames `d3d9.dll`). The game and the server's updater write their own files there (options, key bindings, patches) like on Windows.

---

## Troubleshooting

**Black screen, or the game closes right away.** Most of the time the 32-bit Vulkan driver is missing. Run `--check`. The log is in `~/.local/share/<name>/last-run.log`.

**Black game window, but the splash showed and the log has no error.** The client has its own `d3d9.dll` in front of DXVK. `--check` warns about it; `--local-d3d9 off` fixes it (see "The client's own d3d9.dll").

**"General protection fault!" when you exit the game** (history starts with `TSFImpl::Uninitialize <- … NCIME …`). Some clients crash in their text-input (IME) part while they shut down under Wine. It comes after the client saved its options, so nothing is lost: press OK. Turning off Wine's text services (`WINEDLLOVERRIDES=msctf=d`) does not help, the same crash then comes at start.

**"user namespaces are blocked" (Ubuntu 24.04 and newer).** AppArmor blocks them, and the runtime container can not start. Fix:
```bash
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0                                   # until reboot
echo 'kernel.apparmor_restrict_unprivileged_userns=0' | sudo tee /etc/sysctl.d/60-userns.conf  # permanent
```
This turns off one of Ubuntu's security hardening options. Only do it if you need it.

**The camera spins by itself.** A gamepad, or something that looks like one (some headsets, drawing tablets), is read as a joystick. In game: Options → turn off **Support Gamepad**. Server owners can ship `UseJoystick=False` in `L2.ini` / `Option.ini`.

**Colours look pale / washed out.** `--vkbasalt on` (see Settings). If nothing changes in game, run `--check`: most of the time the **32-bit** vkBasalt package is missing (`lib32-vkbasalt`, `vkbasalt:i386`, `vkBasalt.i686`). Check `--settings` says `VKBASALT = on` — the key and the colour values do nothing while it is off. Delete switches the effect, so press it once in case it is just off.

**It stays at "starting…" and nothing opens.** The script prints nothing more while the game runs. The game window may simply be on another workspace or monitor. Starting it again opens a second window (see multibox); `--kill` stops all of them, including a stuck start.

**The terminal stays busy while you play.** That is normal: the script waits for the game and ends when the game closes. If you close the terminal, the game closes too, but Wine can stay behind in the background; the next start then waits for it and looks stuck. `--kill` cleans that up (since 1.4.2).

**The window opens on the wrong monitor, at a strange place or with a strange size** (several monitors). Wine places the game by XWayland's *primary* monitor, and XWayland may have none, or lay the monitors out differently than your desktop. `xrandr --listmonitors` shows its layout (`*` = primary); set it with `xrandr --output <name> --primary` and add that line to your compositor's autostart (it is lost when the compositor restarts). The client saves its window size and place on exit in `Option.ini` in its system folder (`GamePlayViewportX/Y` = size, `GamePlayViewportStartX/Y` = place, counted from the primary monitor's top-left corner): change the size in game, or edit those lines with the game closed. A compositor rule that sets the window size has no effect, the client sets its own size after it.

**It stopped starting after it worked before.** `--reset-prefix`, then start again. The old prefix is kept as `prefix.old.<date>`.

**Hyprland: a small empty window stays on screen.** That's the client's splash window: empty title, class `steam_app_<name>` (`steam_app_<name>2`… for boxes). The game window's title is `Lineage II`. Lua config:
```lua
hl.window_rule({
    name      = "l2-splash",
    match     = { class = "^steam_app_l2myserver[0-9]*$", title = "^$" },
    workspace = "special:l2splash silent",
})
```

---

## For server owners

You can ship the script with your client:

1. Rename it after your server (`l2myserver.sh`) and put it in the client root, next to `system/`.
2. Add `l2myserver.png` (menu icon).
3. Tell players to run `./l2myserver.sh --title "My Server"` once, or put a `launcher.conf` note in your guide. If your client needs its updater, tell them `--updater launch` (or `--update` before playing); if it ships its own `d3d9.dll`, `--local-d3d9 off`.
4. Link this README for requirements and troubleshooting.

Players then need nothing else from you for Linux.

---

## For programs (`--json`)

A front end (the coming GTK app) or your own scripts can drive the launcher without reading text. Add `--json` anywhere on the line:

```bash
l2launch.sh --name L2Dion --check --json
l2launch.sh --name L2Dion --status --json      # {"running":[1,2], ...}
l2launch.sh --name L2Dion --fps 144 --json     # answers with the new settings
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

[MIT](LICENSE) © 2026 Christoforos Pliatsikas
