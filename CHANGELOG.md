# Changelog

## 1.11.1 (2026-12-30)

- `--help` shows the commands the way you type them: `l2launch <server> --check`. Before it was written for a copy in the client folder (`./l2myserver.sh --check`), also when the script is installed as `l2launch`. With a server name (`l2launch L2Dion --help`) it shows that name, and a copy in a client folder shows its own file name
- The messages do the same: "add one: `l2launch --add ...`", "to stop it: `l2launch L2Dion --kill`"
- `--help` has the defaults of `--hud` (on) and `--vkbasalt` (auto), and `--status` and `--exe` at the right place
- README: the quick start has only one way now, the copy in a client folder is in *For server owners*

## 1.11.0 (2026-12-30)

- **The ping in the server list is honest now.** Before it was the time of a TCP connect, but many mobile networks
  answer that themselves: then every server looked near, and a server that is down looked alive. Now the first packet
  of the game goes to the server (protocol number -2, the client's own "are you there") and the time until the server
  closes the connection counts
- For server admins: `server-ping.conf` needs the **game port** now, default 7777 (before: the login port, 2106). A file
  without ports needs no change when the game port is 7777

## 1.10.1 (2026-12-26)

- A client's own start file can be 64-bit now. `--check` and the colour fix look at the `L2.exe` next to it,
  so they still ask for the 32-bit Vulkan driver and the 32-bit vkBasalt.

## 1.10.0 (2026-12-25)

- **Interface size:** `--ui 125` sets the size of windows and text for a client that ships more sizes (`ui-sizes.zip` and its own start file next to `L2.exe`), `--ui` shows it. The same setting as in the game. `--settings` shows `UI`, `--settings --json` has `UI`, `UI_NOW` and `UI_SIZES`
- For such a client the start file is found and used by itself, `--exe` is not needed. Clients without `ui-sizes.zip`: nothing changes

## 1.9.0 (2026-12-24)

- **Ping in the game's server list:** a client that ships a `server-ping.conf` (entry = address) shows the player's own ping behind every server name, `My Server - EU - 48 ms`. It is the whole way player → proxy → server (a TCP connect that the server behind a forwarding proxy answers), measured before every start. `--ping` measures now and shows both parts (you → proxy, proxy → server), `--ping off` keeps the plain names. Clients without that file: nothing changes
- `--settings` shows `PING` for such a client, `--settings --json` always has it

## 1.8.0 (2026-12-06)

- **A name that is not in the server list is refused** (unless `--client` / `L2_CLIENT` gives the folder), with the closest registered name: `l2launch elmorlab --vkbasalt on` → "elmorlab is not in the server list. Did you mean L2ElmoreLab?". Before, a typo silently made a new, empty client with its own settings (and the script folder as client folder). `--add`, `--list`, `--remove`, `--help`, `--version` still take any name
- **New defaults:** fps counter on (`--hud off` to hide it), colour fix `auto` = on when the vkBasalt layer for `L2.exe`'s bitness is installed, quietly off when not (no warning on every start). `--vkbasalt on|off|auto`; `on` still warns when the layer is missing. Settings you set yourself stay as they are

## 1.7.1 (2026-12-06)

- A plain server name works like `--name`: `l2launch.sh L2Dion`, `l2launch.sh L2Dion --box 2`, `l2launch.sh L2Dion --check`
- README rewritten around the server list (way A: one `l2launch` in `~/.local/bin`, way B: a copy in the client folder), new "Updating the script" section (raw.githubusercontent.com cache), multibox without `--box`, placeholders for the planned GUI and Flatpak

## 1.7.0 (2026-12-06)

- **Server list:** the script no longer has to live in the client folder. `--add <name> <client folder>` registers a client once (`~/.config/l2launch/clients.conf`, one `Name=folder` line each), then `l2launch.sh --name <name>` starts it from anywhere; every other command works after `--name` too. `--list` shows the list (folder missing? which windows run?), `--remove <name>` takes a client off the list (prefix and settings stay). Names compare like the technical name (`L2ELMORELAB` = `L2ElmoreLab`)
- Same name = same client: registering `L2ElmoreLab` uses the prefix and settings a copy `L2ElmoreLab.sh` already made, nothing is set up again. Copies in client folders keep working as before
- Started without a client (no exe next to the script, no `--name`) and with servers in the list: it shows the list instead of an error
- `--exe <file>`: the client's exe by hand, relative to the client folder or a full path (`--exe auto` = find it as before)
- `--desktop` for a registered client writes only `--name` into the menu entry, so a moved client needs only `--add` again
- `--json` for `--list`, `--add`, `--remove` (`clients`: name, id, title, client, exists, running)
- Clearer messages when a name is not in the list or a registered folder is gone
- Fix: saving a value with `/` (`--updater-exe bin/Updater.exe`, `--exe system/l2.exe`) broke the settings file (the value went into a `sed s///`)

## 1.6.0 (2026-12-06)

Hooks for the coming GTK4 front end; the command line works as before.

- **One script for many clients:** `--client <folder>` and `--name <name>` (or `L2_CLIENT` / `L2_NAME`) in front of any command do what a renamed copy in the client folder does: `l2launch.sh --client ~/Games/L2Dion --name L2Dion` = `~/Games/L2Dion/L2Dion.sh`. Same prefix, settings and window class. `--desktop` writes them into the menu entry
- **`--json`** (anywhere on the line): `--check`, `--settings`, `--status`, `--version` and every setting command answer with one JSON object on stdout (`ok`, name, title, client, exe, the fields of the command, and `messages` with level + text). `--check --json` has one field per check (`vulkan`, `userns`, `vkbasalt32`, `local_d3d9`, `updater`, `updater_dotnet`, `disk_free_mb` ...) and if Proton, umu and the runtime are already there. Errors give `"ok":false` with `error`, exit code 1
- **`--status`**: which windows of the client run (`--json`: `"running":[1,3]`), plus updater, local `d3d9.dll`, prefix and log path
- No colour codes when the output is not a terminal (pipe, log, GUI) or with `NO_COLOR` set
- The name keeps letters, digits, space and `._-` (max 40); the technical name stays a-z 0-9 as before

## 1.5.0 (2026-12-06)

- **Server updater / launcher.** `--update` runs the client's `Updater.exe` (or `Launcher.exe`, any case; or the file set with `--updater-exe`) once in window 1's prefix, with the client folder as working folder, then exits. Its output goes to `last-update.log`. It refuses while a game window runs, because the updater changes files the game uses
- `--updater launch`: every start of window 1 opens the updater instead of `L2.exe`, and you start the game with its own button (servers that patch files or log in through their launcher). The game inherits the frame limit, HUD and colour fix. Boxes 2-9 still start `L2.exe` directly. `--updater off` (default) goes back
- `--check` shows the updater it found and if it is a .NET program (Proton's wine-mono runs those; tested with the ElmoreLab updater)
- **`--local-d3d9 off`**: some clients ship their own `d3d9.dll` next to `L2.exe` (e.g. Kegetys' antilag wrapper with ElmoreLab Bartz). Wine loads it in front of DXVK and the game window stays black. With `off` it is renamed to `d3d9.dll.l2launch-off` before every start, and while the updater runs (twice a second) in case the updater restores it. `--local-d3d9 on` (default) puts it back. `--check` warns when such a file is there
- Menu icon: `--desktop` also finds the icon with exactly the script's name (`L2MyServer.png` for `L2MyServer.sh`), not only the lowercase name, and says which icon it used
- `--kill` and the start check no longer print `/proc/<pid>/environ: No such file or directory` when a process ends between the search and the read (the redirection error came before `2>/dev/null`)
- README: Proton from Steam's `compatibilitytools.d` in the file table, crash popup on game exit (`TSFImpl::Uninitialize`) in Troubleshooting

## 1.4.2 (2026-11-27)

- `--kill` and the start check also find Wine processes that stay behind. Closing the terminal ends `L2.exe`, but its wineserver can stay in the prefix; 1.4.1 looked only for the umu-run process, so `--kill` said "not running" and the next start waited behind the old wineserver (looked like a hang). Now every process of the prefix counts (`WINEPREFIX` / `STEAM_COMPAT_DATA_PATH`; Proton runs Wine in `<prefix>/pfx/`)
- The running check reads `/proc/<pid>/environ` without a pipe: with `pipefail`, a `tr | grep -q` that stopped early could miss a running game
- "not running" says which folder was checked

## 1.4.1 (2026-11-03)

- Default on/off key for the colour fix is now `Delete` (was `Scroll_Lock`; many keyboards have no Scroll Lock). A key set with `--vkbasalt-key` stays as it is
- Changing `--saturation`, `--contrast`, `--sharpness` or `--vkbasalt-key` while vkBasalt is off now says so (`--vkbasalt on` first); when it is on, it reminds that the game reads them at start

## 1.4.0 (2026-11-02)

- Colour fix with vkBasalt (optional): `--vkbasalt on|off`, `--saturation` and `--contrast` (0.5-2.0, default 1.05), `--sharpness` (AMD CAS, 0-1, default 0.3, 0 = off). The script writes a 17³ colour table (`colour.cube`) and `vkBasalt.conf` next to the settings on every start. Nothing neutral is loaded: at 1.0 / 1.0 / 0 vkBasalt stays off
- `--vkbasalt-key` (default `Scroll_Lock`): key that switches the effect on/off in game, to compare. Not Home, L2 uses it for the camera
- `--check` shows the vkBasalt layer in 64- and 32-bit (`found` / `missing`) and which one `L2.exe` needs, with the package names for Arch (AUR), Debian/Ubuntu and Fedora. With `--vkbasalt on` and the needed one missing, every start warns
- `L2_VKBASALT=on|off` for one start; `--settings` shows the colour values

## 1.3.0 (2026-11-02)

- Finds the client exe also in `system-*` folders (e.g. `system-eu` of EU clients), not only `system/`.
- Starts the exe from its own folder, so clients with a renamed system folder load their files.

## 1.2.0 — 2026-10-24

- Start it again (terminal or menu entry) while it runs → the next window opens (box 2, 3 ... up to 9), like on Windows. `--multi off` brings back "already running"
- `--kill` without `--box` stops every window of the client; `--box N --kill` only that one

## 1.1.1 — 2026-10-24

- `--box N --desktop` uses `<name>N.png` as icon if it exists (own icon per box), else `<name>.png`

## 1.1.0 — 2026-10-24

- `--box N` (2-9): more windows of the same client (multibox). Each box has its own Wine prefix (`prefix-boxN`), log and window class (`steam_app_<name>N`); settings are shared
- The "already running" check now looks at the prefix, so boxes and other clients don't block each other

## 1.0.1 — 2026-10-24

- Refuses a second start of the same client: Proton waited behind the running one, which looked like a hang
- `--kill`: stops this client and any stuck start (wineserver -k on its prefix)

## 1.0.0 — 2026-10-24

First public version.

- GE-Proton9-27 and umu-launcher 1.4.4, pinned with sha512 / sha256 checks
- Own Wine prefix per client, named after the script file
- Saved settings per client: `--fps`, `--hud`, `--mangohud`, `--title`
- `--check`: Python, download tools, user namespaces, Vulkan driver in the bitness of `L2.exe` (PE header + ICD ELF class), disk space
- `--desktop`, `--winecfg`, `--reset-prefix`, `--version`
- Finds `system/L2.exe` in any case (`l2.exe`)
- Reuses GE-Proton9-27 from Steam's `compatibilitytools.d` if present
