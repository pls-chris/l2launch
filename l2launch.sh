#!/usr/bin/env bash
# l2launch — start a Lineage II client on Linux without Steam
# https://github.com/pls-chris/l2launch   (MIT, pls-chris)
#
# First, once per server: give its client folder a name. That is the folder where
# system/ is (system-eu/ on EU clients).
#   l2launch --add L2Dion ~/Games/L2Dion   put it in your server list
#   l2launch --list                        your servers, and which of them run
#   l2launch --remove L2Dion               off the list (prefix and settings stay)
#
# Then, from any folder (<server> = the name you gave it):
#   l2launch <server>                  play
#   l2launch <server> --check          only check this PC (nothing is downloaded)
#   l2launch <server> --desktop        add it to the application menu
#   l2launch <server> --status         which windows of this client run
#   l2launch <server> --kill           stop all its windows, also a start that hangs
#   l2launch <server> --update         run the server's own updater once, then exit
#   l2launch <server> --winecfg        Wine settings of this client's prefix
#   l2launch <server> --reset-prefix   start with a new prefix (the old one is kept aside)
#   l2launch --version
#
# More windows (multibox): start it again — while window 1 runs, the next start
# opens window 2, then 3 ... (each with its own prefix). Same from the menu entry.
#   l2launch <server> --box 2          exactly window 2 (--box 2 --kill, --box 2 --desktop ...)
#   l2launch <server> --multi off      only one window: a 2nd start says "already running"
#
# Settings, saved per server and used on every start, e.g.
#   l2launch <server> --fps 144
#   --settings                       show the saved settings
#   --fps 144 | --fps off            frame limit, default 60
#   --hud on|off                     fps counter in the corner (DXVK HUD), default on
#   --mangohud on|off                MangoHud overlay (if installed), default off
#   --vkbasalt on|off|auto           colour fix: saturation/contrast + sharpening (vkBasalt layer,
#                                    install it yourself, 64- and 32-bit; Delete = on/off in game).
#                                    auto (default) = on when vkBasalt is installed
#   --vkbasalt-key Delete            key that switches the effect on/off (X11 key name, e.g. Pause)
#   --saturation 1.05                vkBasalt colour, 1.0 = unchanged (0.5-2.0), default 1.05
#   --contrast 1.05                  vkBasalt contrast, 1.0 = unchanged (0.5-2.0), default 1.05
#   --sharpness 0.3                  vkBasalt sharpening (CAS), 0 = off (0-1), default 0.3
#   --multi on|off                   next start opens another window (default on)
#   --updater launch|off             launch: every start runs the server's updater instead of
#                                    L2.exe, you press its start button (window 1 only)
#   --updater-exe Updater.exe        which file is the updater (default: auto = Updater.exe or
#                                    Launcher.exe in the client folder)
#   --exe system/l2.exe              which file is the game (default: auto)
#   --local-d3d9 off|on              off: move a d3d9.dll next to L2.exe aside before every start
#                                    (a server's d3d9 wrapper in front of DXVK = black screen)
#   --ping                           ping of every entry in the game's server list, now
#   --ping on|off                    on (default): measure before every start and show it in the
#                                    game, behind the server name. Only for clients that ship a
#                                    server-ping.conf (see the README, "Ping in the server list")
#   --ui 125                         size of windows and text in the game, --ui = show it. Only for
#                                    clients that ship ui-sizes.zip (see the README, "Interface size")
#   --title "My Server"              name in messages and in the menu
#
# The name decides everything that belongs to one server. L2Dion:
# prefix ~/.local/share/l2dion/, settings ~/.config/l2dion/, window class
# steam_app_l2dion. Proton and umu are shared and downloaded only once.
#
# Other ways to start:
#   l2launch --client ~/Games/L2Dion --name L2Dion   without the server list
#                                    (or L2_CLIENT=... L2_NAME=... l2launch)
#   ./l2dion.sh                      a copy of this script in the client folder, named after the
#                                    server: the same as "l2launch L2Dion", with the same prefix
#                                    and settings. For server owners who ship it with the client
#
# For programs: --json makes --check, --settings, --status, --list, --version and the
# setting commands answer with one JSON object on stdout. No colour codes when the
# output is not a terminal, or with NO_COLOR=1.
#
# What it does: downloads GE-Proton9-27 and umu-launcher once (pinned versions,
# checksums checked), keeps its own Wine prefix per client and starts
# system/L2.exe through umu-run, which runs Proton inside the Steam Linux
# Runtime container — same behaviour on every distro. A server's own
# launcher/updater runs only with --update or --updater launch.
#
# Environment variables override the settings for one start:
#   L2_FPS=off  L2_HUD=off  L2_MANGOHUD=on  L2_VKBASALT=off, e.g. L2_FPS=off l2launch <server>
#
# Files: ~/.local/share/l2launch/ (Proton, umu — shared; GE-Proton9-27 from Steam's
#                                  compatibilitytools.d is used instead if you have it)
#        ~/.local/share/<name>/   (prefix, last-run.log, last-update.log)
#        ~/.local/share/umu/      (Steam Linux Runtime, downloaded by umu-run)
set -euo pipefail

L2LAUNCH_VERSION="1.11.1"

GE_VER="GE-Proton9-27"
GE_URL="https://github.com/GloriousEggroll/proton-ge-custom/releases/download/${GE_VER}/${GE_VER}.tar.gz"
GE_SHA512="86a2b2962a2509104201b3532bc829d058d666bc8220417f71bd4af660b6d05781e9f684b3982339d695a5fd4babe19e97ec42a82a78311faf99fc1257280623"
UMU_VER="1.4.4"
UMU_URL="https://github.com/Open-Wine-Components/umu-launcher/releases/download/${UMU_VER}/umu-launcher-${UMU_VER}-zipapp.tar"
UMU_SHA256="eb590691841f7fad3fc3ad8fd5db4ccb87849fe7948e62b28ece7a4ee48cc851"

SELF="$(readlink -f "${BASH_SOURCE[0]}")"

# --json anywhere: --check / --settings / --status / --version (and the setting
# commands) answer with one JSON object on stdout instead of text (for a GUI)
JSON=0
args=()
for a in "$@"; do if [ "$a" = --json ]; then JSON=1; else args+=("$a"); fi; done
set -- ${args[@]+"${args[@]}"}

# Options in front of the command, any order:
#   --box N (2-9)    another window of the same client. Each box needs its own
#                    Wine prefix — in one prefix a 2nd start only waits behind the 1st.
#   --name NAME      client name instead of the script's file name (one script, many clients)
#   --client DIR     client folder instead of the script's folder
BOX=""
BOX_SET=0
OPT_NAME="${L2_NAME:-}"
OPT_CLIENT="${L2_CLIENT:-${L2NOSTOS_CLIENT:-}}"
while [ $# -gt 0 ]; do
    case "$1" in
        --box)    case "${2:-}" in [2-9]) BOX="$2"; BOX_SET=1 ;; *) echo "use --box <2-9>" >&2; exit 1 ;; esac
                  shift 2 ;;
        --name)   [ -n "${2:-}" ] || { echo "use --name <name>" >&2; exit 1; }
                  OPT_NAME="$2"; shift 2 ;;
        --client) [ -d "${2:-}" ] || { echo "use --client <client folder> (an existing folder)" >&2; exit 1; }
                  OPT_CLIENT="$2"; shift 2 ;;
        -*|"")    break ;;
        *)        # a plain word = the server name: "l2launch L2Dion" = "l2launch --name L2Dion"
                  [ -z "$OPT_NAME" ] || [ "$OPT_NAME" = "${L2_NAME:-}" ] || break
                  OPT_NAME="$1"; shift ;;
    esac
done
# Name: --name, else the script's file name (l2dion.sh -> l2dion).
# NAME keeps only a-z 0-9 (umu needs that for the window class).
clean_name() { printf '%s' "$1" | tr -cd 'A-Za-z0-9 ._-' | cut -c1-40; }
norm_name()  { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9'; }
BASE="$(clean_name "${OPT_NAME:-$(basename "$SELF" .sh)}")"
NAME="$(norm_name "$BASE")"
[ -n "$NAME" ] || NAME="l2launch"
[ -n "$BASE" ] || BASE="$NAME"
LABEL="$BASE"            # replaced by the saved --title below

# The server list (--add / --remove / --list): one "Name=/client/folder" line per client.
# With it, --name alone finds the client folder, so the script can live anywhere.
REG="${XDG_CONFIG_HOME:-$HOME/.config}/l2launch/clients.conf"
reg_lines() {  # the name=folder lines
    [ -f "$REG" ] || return 0
    grep -v '^[[:space:]]*#' "$REG" | grep '=' || true
}
reg_get() {  # name -> its folder (names compare like NAME: lowercase, a-z 0-9)
    local want line; want=$(norm_name "$1")
    while IFS= read -r line; do
        [ "$(norm_name "${line%%=*}")" = "$want" ] && { echo "${line#*=}"; return 0; }
    done < <(reg_lines)
    return 1
}
reg_name() {  # name -> the name as written in the list
    local want line; want=$(norm_name "$1")
    while IFS= read -r line; do
        [ "$(norm_name "${line%%=*}")" = "$want" ] && { echo "${line%%=*}"; return 0; }
    done < <(reg_lines)
    return 1
}
reg_write() {  # name folder — add or replace (folder empty = remove)
    local want line tmp; want=$(norm_name "$1")
    mkdir -p "$(dirname "$REG")"
    tmp=$(mktemp "$REG.XXXXXX")
    {
        echo "# l2launch server list — change with l2launch --add / --remove"
        while IFS= read -r line; do
            [ "$(norm_name "${line%%=*}")" = "$want" ] || echo "$line"
        done < <(reg_lines)
        [ -z "$2" ] || echo "$1=$2"
    } > "$tmp"
    mv "$tmp" "$REG"
}

REG_HIT=0
if [ -z "$OPT_CLIENT" ] && [ -n "$OPT_NAME" ] && OPT_CLIENT=$(reg_get "$NAME"); then
    REG_HIT=1
    BASE="$(reg_name "$NAME")"
fi
CLIENT="$(readlink -f "${OPT_CLIENT:-$(dirname "$SELF")}")"

# How to call this client again, for --help and the messages: "l2launch L2Dion", or
# "./l2dion.sh" for a copy in the client folder.
quoted() { case "$1" in *\ *) printf '"%s"' "$1" ;; *) printf '%s' "$1" ;; esac; }
PROG="$(basename "$SELF")"
if [ "$REG_HIT" = 0 ] && [ -n "$OPT_CLIENT" ]; then
    CALL="$PROG --client \"$CLIENT\" --name $(quoted "$BASE")"
elif [ -n "$OPT_NAME" ]; then
    CALL="$PROG $(quoted "$BASE")"
elif [[ "$PROG" =~ ^l2launch(\.sh)?$ ]]; then
    CALL="$PROG"
else
    CALL="./$PROG"
fi

help_text() {  # the comment at the top of this file, with the name that this script or client has
    local text prog="$PROG" server="<server>"
    text=$(sed -n '2,/^set -euo/p' "$SELF" | sed '$d; s/^# \{0,1\}//')
    if [ "${CALL#./}" != "$CALL" ]; then        # a copy: no server list, the file is the server
        text=$(sed '/^First, once per server/,/^$/d; s/^Then, from any folder .*/In the client folder:/; s/^  l2launch --version/  l2launch <server> --version/' <<< "$text")
        text="${text//l2launch <server>/$CALL}"
        prog="l2launch"
    elif [ -n "$OPT_NAME" ]; then
        server="$(quoted "$BASE")"
    fi
    text="${text//l2launch <server>/$prog $server}"
    text="${text//  l2launch --/  $prog --}"
    printf '%s\n' "$text"
}

SHARE="${XDG_DATA_HOME:-$HOME/.local/share}"
TOOLS="$SHARE/l2launch"                 # Proton + umu, shared by every copy
DATA="$SHARE/$NAME"                     # prefix + log of this client
PREFIX="$DATA/prefix${BOX:+-box$BOX}"
UMU="$TOOLS/umu-$UMU_VER/umu-run"
LOG="$DATA/last-run${BOX:+-box$BOX}.log"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/$NAME/launcher.conf"
# settings file of pre-1.0 versions (then called l2nostos.sh)
[ -f "$CONF" ] || [ ! -f "$(dirname "$CONF")/l2nostos.conf" ] || mv "$(dirname "$CONF")/l2nostos.conf" "$CONF"

# Colours only on a terminal (and not with NO_COLOR set), so a GUI or a log gets plain text
if [ -t 2 ] && [ -z "${NO_COLOR:-}" ]; then
    C_INFO=$'\033[1;36m' C_WARN=$'\033[1;33m' C_ERR=$'\033[1;31m' C_OFF=$'\033[0m'
else
    C_INFO="" C_WARN="" C_ERR="" C_OFF=""
fi
MSGS=()    # --json: "level<TAB>text" of every message, printed in the JSON answer
say()  { if [ "$JSON" = 1 ]; then MSGS+=("info"$'\t'"$*"); else printf '%s[%s]%s %s\n' "$C_INFO" "$LABEL" "$C_OFF" "$*"; fi; }
warn() { if [ "$JSON" = 1 ]; then MSGS+=("warn"$'\t'"$*"); else printf '%s[%s] WARNING:%s %s\n' "$C_WARN" "$LABEL" "$C_OFF" "$*" >&2; fi; }
die()  {
    if [ "$JSON" = 1 ]; then
        SETTINGS_PENDING=0
        MSGS+=("error"$'\t'"$*")
        printf '{"ok":false,"error":%s,%s,"messages":%s}\n' "$(json_str "$*")" "$(json_head)" "$(json_msgs)"
        JSON_DONE=1
    else
        printf '%s[%s] ERROR:%s %s\n' "$C_ERR" "$LABEL" "$C_OFF" "$*" >&2
    fi
    exit 1
}
have() { command -v "$1" >/dev/null 2>&1; }

# ── JSON (--json) ───────────────────────────────────────────────────────────
json_str() {  # text -> JSON string
    local s="$1"
    s=${s//\\/\\\\}; s=${s//\"/\\\"}; s=${s//$'\n'/\\n}; s=${s//$'\r'/\\r}; s=${s//$'\t'/\\t}
    s=$(printf '%s' "$s" | tr -d '\000-\010\013\014\016-\037')
    printf '"%s"' "$s"
}

json_bool() { if [ "$1" = 1 ] || [ "$1" = true ] || [ "$1" = on ]; then printf true; else printf false; fi; }

json_msgs() {  # MSGS -> [{"level":..,"text":..}, ...]
    local m out="" sep=""
    for m in ${MSGS[@]+"${MSGS[@]}"}; do
        out+="$sep{\"level\":$(json_str "${m%%$'\t'*}"),\"text\":$(json_str "${m#*$'\t'}")}"
        sep=","
    done
    printf '[%s]' "$out"
}

json_head() {  # common fields of every answer
    printf '"version":%s,"name":%s,"title":%s,"client":%s,"exe":%s' \
        "$(json_str "$L2LAUNCH_VERSION")" "$(json_str "$NAME")" "$(json_str "${TITLE:-$BASE}")" \
        "$(json_str "$CLIENT")" "$(json_str "${EXE:-}")"
}

SETTINGS_PENDING=0
json_settings() {  # --json answer of --settings and of every setting command
    local k out="" sep=""
    for k in TITLE:"$BASE" FPS:60 HUD:on MANGOHUD:off VKBASALT:auto SATURATION:1.05 CONTRAST:1.05 \
             SHARPNESS:0.3 VKBKEY:Delete MULTI:on PING:on UPDATER:off UPDATER_EXE:auto LOCAL_D3D9:on EXE:auto; do
        out+="$sep$(json_str "${k%%:*}"):$(json_str "$(conf_get "${k%%:*}" "${k#*:}")")"
        sep=","
    done
    if ui_has; then
        local now next list
        IFS=$'\t' read -r now next list < <(ui_size get 2>/dev/null) || true
        out+=",\"UI\":$(json_str "${next:-}"),\"UI_NOW\":$(json_str "${now:-}"),\"UI_SIZES\":$(json_str "${list:-}")"
    fi
    printf '{"ok":true,%s,"conf":%s,"settings":{%s},"messages":%s}\n' \
        "$(json_head)" "$(json_str "$CONF")" "$out" "$(json_msgs)"
}
JSON_DONE=0
json_exit() {  # --json: every command answers with one JSON object, also the ones without own fields
    local rc=$?
    [ "$JSON" = 1 ] && [ "$JSON_DONE" = 0 ] || return 0
    if [ "$SETTINGS_PENDING" = 1 ] && [ "$rc" = 0 ]; then
        json_settings
    else
        printf '{"ok":%s,%s,"messages":%s}\n' "$(json_bool $((rc == 0)))" "$(json_head)" "$(json_msgs)"
    fi
}
trap json_exit EXIT

# ── settings ────────────────────────────────────────────────────────────────
conf_get() {  # key default — plain KEY=value lines, the file is never executed
    local v=""
    [ -f "$CONF" ] && v=$(sed -n "s/^$1=//p" "$CONF" | tail -n 1 | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
    echo "${v:-$2}"
}

conf_set() {  # key value
    mkdir -p "$(dirname "$CONF")"
    [ -f "$CONF" ] || printf '# l2launch settings for %s — change with %s --fps / --hud / --vkbasalt / --updater / --local-d3d9 / --title ... (see --help)\n' "$NAME" "$CALL" > "$CONF"
    # no sed with the value in it: a value with / (paths) would break the s/// command
    local tmp; tmp=$(mktemp "$CONF.XXXXXX")
    grep -v "^$1=" "$CONF" > "$tmp" || true
    echo "$1=$2" >> "$tmp"
    mv "$tmp" "$CONF"
}

onoff() {  # normalise on/off/1/0/yes/no -> on|off, empty = invalid
    case "${1,,}" in on|1|yes|true) echo on ;; off|0|no|false) echo off ;; *) echo "" ;; esac
}

ratio_value() {  # 0.5-2.0 with up to 2 decimals -> normalised, empty = invalid
    [[ "$1" =~ ^[0-9]+(\.[0-9]{1,2})?$ ]] || { echo ""; return; }
    awk -v v="$1" 'BEGIN { if (v >= 0.5 && v <= 2.0) printf "%.2f\n", v }'
}

sharp_value() {  # 0-1 with up to 2 decimals -> normalised, empty = invalid
    [[ "$1" =~ ^[0-9]+(\.[0-9]{1,2})?$ ]] || { echo ""; return; }
    awk -v v="$1" 'BEGIN { if (v >= 0 && v <= 1) printf "%.2f\n", v }'
}

fps_value() {  # -> number, 0 = no limit, empty = invalid
    case "${1,,}" in
        off|none|0) echo 0 ;;
        *[!0-9]*|"") echo "" ;;
        *) [ "$1" -ge 15 ] && [ "$1" -le 1000 ] && echo "$1" || echo "" ;;
    esac
}

vkb_setting() {  # on | off | auto (default: auto = on when the vkBasalt layer is installed)
    local v="${L2_VKBASALT:-$(conf_get VKBASALT auto)}"
    if [ "${v,,}" = auto ]; then echo auto; else v=$(onoff "$v"); echo "${v:-auto}"; fi
}

vkb_active() {  # on | off — what the next start does
    local v; v=$(vkb_setting)
    if [ "$v" = auto ]; then
        local bits; bits=$(game_bits "${EXE:-}")
        if vkb_has "${bits:-32}"; then echo on; else echo off; fi
    else
        echo "$v"
    fi
}

vkb_note() {  # after changing a colour setting: remind that vkBasalt must be on + game restarted
    if [ "$(vkb_active)" != on ]; then
        warn "vkBasalt is off, so this setting does nothing yet — turn it on: $CALL --vkbasalt on"
    else
        say "used from the next game start (restart the game if it runs)"
    fi
}

settings() {
    local fps; fps=$(conf_get FPS 60)
    if [ "$JSON" = 1 ]; then
        SETTINGS_PENDING=1     # printed on exit, so later messages (vkb_note ...) are in it too
        return 0
    fi
    say "settings ($CONF):"
    echo "  TITLE    = $LABEL"
    echo "  FPS      = $([ "$(fps_value "$fps")" = 0 ] && echo "off (no limit)" || echo "$fps")"
    echo "  HUD      = $(conf_get HUD on)"
    echo "  MANGOHUD = $(conf_get MANGOHUD off)"
    echo "  VKBASALT = $(vkb_setting)$([ "$(vkb_setting)" != auto ] || echo " -> $(vkb_active) (on when the layer is installed)")   (saturation $(conf_get SATURATION 1.05), contrast $(conf_get CONTRAST 1.05), sharpness $(conf_get SHARPNESS 0.3), key $(conf_get VKBKEY Delete))"
    echo "  MULTI    = $(conf_get MULTI on)   (next start opens another window)"
    [ ! -f "$CLIENT/server-ping.conf" ] || echo "  PING     = $(conf_get PING on)   (behind the names in the game's server list)"
    ! ui_has || echo "  UI       = $(ui_text)"
    echo "  UPDATER  = $(conf_get UPDATER off)   (exe: $(conf_get UPDATER_EXE auto))"
    echo "  LOCAL_D3D9 = $(conf_get LOCAL_D3D9 on)   (off = a d3d9.dll next to L2.exe is moved aside before every start)"
    echo "  EXE      = $(conf_get EXE auto)   (found: ${EXE:-none})"
    echo "  CLIENT   = $CLIENT$([ "$REG_HIT" = 1 ] && echo "   (from the server list)")"
}

TITLE="$(conf_get TITLE "$BASE")"

use_box() {  # "" = window 1, 2-9 = boxes
    BOX="$1"
    PREFIX="$DATA/prefix${BOX:+-box$BOX}"
    LOG="$DATA/last-run${BOX:+-box$BOX}.log"
    LABEL="$TITLE${BOX:+ #$BOX}"
}
use_box "$BOX"

# ── interface size ──────────────────────────────────────────────────────────
# A client can ship ui-sizes.zip and its own start file next to L2.exe (L2Nostos does). The player
# chooses the size in the game or with --ui, both only note it in WindowsInfo.ini. The client's start
# file writes the interface in that size before it starts L2.exe. This script does not touch these files.
ui_starter() {  # system folder -> the client's start file, empty if it has none
    local f
    [ -f "$1/ui-sizes.zip" ] || return 0
    for f in "$1"/*.[Ee][Xx][Ee]; do
        # a name with a minus (L2Nostos-2.exe) is a start file for a second monitor, only with --exe
        case "${f##*/}" in *-*|[Ll]2.*) continue ;; esac
        # "l2start" in its version text (UTF-16)
        if LC_ALL=C grep -qaP 'l\x002\x00s\x00t\x00a\x00r\x00t\x00' "$f" 2>/dev/null; then echo "$f"; return 0; fi
    done
    return 0
}

ui_has() { [ -n "${EXE:-}" ] && [ -f "$(dirname "$EXE")/ui-sizes.zip" ]; }

ui_size() {  # get -> "now<TAB>chosen<TAB>all sizes", or: set <size>. An error is one line on stderr
    python3 -I - "$EXE" "$@" <<'PY'
import json, os, re, shutil, sys, zipfile

exe, mode = sys.argv[1:3]
folder = os.path.dirname(exe)


def find(folder, name):
    return next((os.path.join(folder, f) for f in os.listdir(folder) if f.lower() == name.lower()), None)


def load(path):
    try:
        with open(path, "rb") as f:
            return f.read()
    except (OSError, TypeError):
        return b""


try:
    with zipfile.ZipFile(os.path.join(folder, "ui-sizes.zip")) as z:
        index = json.loads(z.read("index.json"))
    section, key = index["section"], index["key"]
    sizes = sorted((s for s in index["sizes"] if s.isdigit()), key=int)
except (OSError, ValueError, KeyError, zipfile.BadZipFile):
    sys.exit("ui-sizes.zip can not be read")

# more start files (L2Nostos-2.exe) have their own settings, only one set is in the system folder now
name = os.path.splitext(os.path.basename(exe))[0].partition("-")[2]
window = re.sub(r"[^A-Za-z0-9]", "", name) or "1"
own = os.path.join(folder, "window-settings")
try:
    state = json.loads(load(os.path.join(own, "state.json")))
    last, known = state["last"], state["sizes"]
except (ValueError, KeyError, TypeError):
    last, known = "1", {}
if window != last and window not in known:
    sys.exit(f"start {os.path.basename(exe)} once first, then it has its own size")
path = find(folder, "WindowsInfo.ini") or os.path.join(folder, "WindowsInfo.ini")
if window != last:
    path = os.path.join(own, window, "WindowsInfo.ini")

now = re.search(rb"\[(1\d\d)\]\0", load(find(folder, "Interface.xdat")))
now = str(known.get(window) or (now.group(1).decode() if now else 100))
info = load(path)
line = re.compile(rb"(?im)^(\[%s\][^\[]*?^%s=)(\d+)" % (re.escape(section).encode(), re.escape(key).encode()))
found = line.search(info)
if mode == "get":
    print(now, found.group(2).decode() if found else now, " ".join(sizes), sep="\t")
    sys.exit()

size = sys.argv[3]
if size not in sizes:
    sys.exit(f"this client has the sizes {' '.join(sizes)}")
if found:
    info = line.sub(rb"\g<1>" + size.encode(), info)
else:
    end = b"\n" if info and b"\r\n" not in info else b"\r\n"
    info += (b"" if not info or info.endswith(b"\n") else end) + f"[{section}]".encode() + end + f"{key}={size}".encode() + end
with open(path + ".new", "wb") as f:       # a new file: hardlinked copies stay as they are
    f.write(info)
if os.path.exists(path):
    shutil.copymode(path, path + ".new")
os.replace(path + ".new", path)
PY
}

ui_text() {  # one line for --ui and --settings
    local now next list
    IFS=$'\t' read -r now next list < <(ui_size get 2>&1) || true
    [ -n "${list:-}" ] || { echo "$now"; return 0; }
    if [ "$now" = "$next" ]; then echo "$now %   (sizes: $list)"
    else echo "$next % from the next start, now $now %   (sizes: $list)"; fi
}

find_exe() {  # system/L2.exe, any case (some clients ship l2.exe);
              # EU clients keep it in system-eu/ (their l2.ini says ../System-eu).
              # A client with its own start file (interface sizes) is started with that one.
              # --exe <file> (saved as EXE) sets it by hand: relative to the client folder or absolute
    local d f s want
    want=$(conf_get EXE auto)
    if [ "$want" != auto ]; then
        [ "${want#/}" != "$want" ] || want="$CLIENT/$want"
        [ -f "$want" ] && echo "$want"
        return 0
    fi
    for d in "$CLIENT"/[Ss]ystem "$CLIENT"/[Ss]ystem-*; do
        [ -d "$d" ] || continue
        for f in "$d"/*; do
            case "${f##*/}" in [Ll]2.[Ee][Xx][Ee]) s=$(ui_starter "$d"); echo "${s:-$f}"; return 0 ;; esac
        done
    done
    return 1
}
EXE="$(find_exe || true)"

# ── helpers for the Vulkan check ────────────────────────────────────────────
exe_bits() {  # Windows exe -> 32 / 64 (PE "Machine" field), empty if unknown
    [ -f "$1" ] || return 0
    local off m
    off=$(od -An -t u4 -j 60 -N 4 "$1" 2>/dev/null | tr -d ' ')
    [ -n "$off" ] || return 0
    m=$(od -An -t x2 -j $((off + 4)) -N 2 "$1" 2>/dev/null | tr -d ' ')
    case "$m" in 014c|14c) echo 32 ;; 8664) echo 64 ;; esac
}
game_bits() {  # 32 / 64 of the game: a client's own start file can be 64-bit, then the L2.exe next to it counts
    local f
    [ -n "${1:-}" ] || return 0
    for f in "$(dirname "$1")"/[Ll]2.[Ee][Xx][Ee]; do
        [ -f "$f" ] && { exe_bits "$f"; return 0; }
    done
    exe_bits "$1"
}

exe_dotnet() {  # Windows exe -> true if it is a .NET program (CLR header = data directory 14)
    [ -f "$1" ] || return 1
    local off magic dd rva
    off=$(od -An -t u4 -j 60 -N 4 "$1" 2>/dev/null | tr -d ' ')
    [ -n "$off" ] || return 1
    magic=$(od -An -t x2 -j $((off + 24)) -N 2 "$1" 2>/dev/null | tr -d ' ')
    case "$magic" in
        010b|10b) dd=$((off + 24 + 96)) ;;     # PE32
        020b|20b) dd=$((off + 24 + 112)) ;;    # PE32+
        *) return 1 ;;
    esac
    rva=$(od -An -t u4 -j $((dd + 14 * 8)) -N 4 "$1" 2>/dev/null | tr -d ' ')
    [ -n "$rva" ] && [ "$rva" != 0 ]
}

elf_bits() {  # Linux library -> 32 / 64 (ELF class byte)
    case "$(od -An -t u1 -j 4 -N 1 "$1" 2>/dev/null | tr -d ' ')" in 1) echo 32 ;; 2) echo 64 ;; esac
}

vulkan_has() {  # bits — is there a Vulkan driver (ICD) library of this bitness?
    local json lib d
    for json in /usr/share/vulkan/icd.d/*.json /etc/vulkan/icd.d/*.json \
                "${XDG_DATA_HOME:-$HOME/.local/share}"/vulkan/icd.d/*.json; do
        [ -f "$json" ] || continue
        lib=$(sed -n 's/.*"library_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$json" | head -n 1)
        [ -n "$lib" ] || continue
        if [ "${lib#/}" != "$lib" ]; then
            [ "$(elf_bits "$lib")" = "$1" ] && return 0
        else  # bare name (NVIDIA): look in the usual library folders
            for d in /usr/lib /usr/lib32 /usr/lib64 /usr/lib/x86_64-linux-gnu /usr/lib/i386-linux-gnu; do
                [ -f "$d/$lib" ] && [ "$(elf_bits "$d/$lib")" = "$1" ] && return 0
            done
        fi
    done
    return 1
}

# ── checks ──────────────────────────────────────────────────────────────────
declare -A CK=()   # results of check(), for --check --json
check() {
    local bad=0
    CK[arch]=ok CK[python]=ok CK[download]=ok CK[tools]=ok CK[userns]=ok CK[vulkan]=unknown
    [ "$(uname -m)" = "x86_64" ] || { warn "needs an x86_64 PC (this is $(uname -m))"; bad=1; CK[arch]=fail; }

    if have python3 && python3 -c 'import sys; sys.exit(sys.version_info < (3, 10))'; then :; else
        warn "python3 3.10 or newer is needed (umu-run)"; bad=1; CK[python]=fail
    fi
    have curl || have wget || { warn "curl or wget is needed for the first download"; bad=1; CK[download]=fail; }
    for t in tar sha256sum sha512sum; do have "$t" || { warn "$t is missing"; bad=1; CK[tools]=fail; }; done

    # pressure-vessel (Steam runtime container) needs unprivileged user namespaces
    have unshare || CK[userns]=unknown
    if have unshare && ! unshare --user --map-root-user true 2>/dev/null; then
        CK[userns]=blocked
        warn "unprivileged user namespaces are blocked — the Steam runtime container can not start."
        warn "  Ubuntu 24.04+: AppArmor blocks them (kernel.apparmor_restrict_unprivileged_userns=1)."
        warn "  If the game does not start, this is the reason."
    fi

    # Vulkan driver with the same bitness as L2.exe (DXVK runs inside the game)
    local bits; bits=$(game_bits "$EXE")
    CK[exe_bits]="$bits"
    [ -z "$bits" ] || CK[vulkan]=ok
    if [ -n "$bits" ] && ! vulkan_has "$bits"; then
        CK[vulkan]=missing
        warn "no ${bits}-bit Vulkan driver found (L2.exe is ${bits}-bit). Install it:"
        if [ "$bits" = 32 ]; then
            warn "  Arch/CachyOS: lib32-vulkan-radeon (AMD), lib32-vulkan-intel (Intel), lib32-nvidia-utils (NVIDIA)"
            warn "  Debian/Ubuntu: dpkg --add-architecture i386 && apt install mesa-vulkan-drivers:i386"
            warn "  Fedora: mesa-vulkan-drivers.i686"
        else
            warn "  Arch/CachyOS: vulkan-radeon (AMD), vulkan-intel (Intel), nvidia-utils (NVIDIA)"
            warn "  Debian/Ubuntu: mesa-vulkan-drivers    Fedora: mesa-vulkan-drivers"
        fi
    fi

    # vkBasalt (optional colour fix): the layer must exist in the bitness of L2.exe
    local vkb; vkb=$(vkb_setting)
    if [ "${CHECK_ONLY:-0}" = 1 ] || [ "$vkb" = on ]; then
        local b64=missing b32=missing need="${bits:-32}"
        vkb_has 64 && b64=found
        vkb_has 32 && b32=found
        CK[vkbasalt64]=$b64 CK[vkbasalt32]=$b32
        [ "${CHECK_ONLY:-0}" = 1 ] && say "vkBasalt layer: 64-bit $b64, 32-bit $b32 (setting --vkbasalt $vkb; L2.exe needs the ${need}-bit one)"
        if ! vkb_has "$need"; then
            if [ "$vkb" = on ]; then
                warn "--vkbasalt is on, but the ${need}-bit vkBasalt layer is missing — colours stay unchanged. Install:"
                vkb_hint "$need"
            elif [ "${CHECK_ONLY:-0}" = 1 ]; then
                say "  (only needed for the colour fix — install the ${need}-bit vkBasalt package for it; with --vkbasalt auto it is used then)"
            fi
        fi
    fi

    if [ -z "$EXE" ]; then
        bad=1
        if [ "$(conf_get EXE auto)" != auto ]; then
            warn "the exe set with --exe ($(conf_get EXE auto)) does not exist in $CLIENT — fix it: --exe <file> or --exe auto"
        elif [ -n "$OPT_NAME" ] && [ "$REG_HIT" = 0 ] && [ -z "${L2_CLIENT:-${L2NOSTOS_CLIENT:-}}" ] && [ "$CLIENT" = "$(dirname "$SELF")" ]; then
            warn "$BASE is not in the server list — add it: $PROG --add \"$BASE\" <client folder> (list: --list)"
        elif [ ! -d "$CLIENT" ]; then
            warn "client folder $CLIENT does not exist — moved? Register it again: $PROG --add \"$BASE\" <folder>"
        else
            warn "no system/L2.exe (or system-eu/L2.exe) in $CLIENT — put this script in the client folder, register the client with --add <name> <folder>, or set the exe with --exe"
        fi
    fi

    # a d3d9.dll next to L2.exe is loaded instead of DXVK's (e.g. Kegetys' antilag wrapper)
    local d3d; d3d=$(local_d3d9)
    CK[local_d3d9]="$d3d"
    if [ -n "$d3d" ]; then
        if [ "$(onoff "$(conf_get LOCAL_D3D9 on)")" = off ]; then
            say "${d3d#"$CLIENT"/}: moved aside before every start (--local-d3d9 off)"
        else
            warn "${d3d#"$CLIENT"/} is the client's own D3D9 wrapper, loaded in front of DXVK."
            warn "  If the game window stays black: $CALL --local-d3d9 off"
        fi
    fi

    # the server's updater/launcher (only used with --update / --updater launch)
    if [ "${CHECK_ONLY:-0}" = 1 ]; then
        local upd; upd=$(find_updater)
        CK[updater]="$upd" CK[updater_dotnet]=0
        exe_dotnet "$upd" && CK[updater_dotnet]=1
        if [ -n "$upd" ]; then
            say "updater: ${upd#"$CLIENT"/}$(exe_dotnet "$upd" && echo " (.NET, runs with Proton's wine-mono)") — setting --updater $(conf_get UPDATER off)"
        elif [ "$(conf_get UPDATER off)" != off ]; then
            warn "--updater $(conf_get UPDATER off) is set, but no updater was found in $CLIENT"
        fi
    fi

    mkdir -p "$DATA" "$TOOLS"
    local free; free=$(df -Pm "$TOOLS" | awk 'NR==2 {print $4}')
    CK[disk_free_mb]="${free:-0}"
    [ "${free:-0}" -ge 3000 ] || warn "less than 3 GB free in $TOOLS (Proton + runtime + prefix need ~2.5 GB)"

    return $bad
}

# ── downloads ───────────────────────────────────────────────────────────────
fetch() {  # url dest
    if have curl; then curl -fL --retry 3 --progress-bar -o "$2" "$1"
    else wget -q --show-progress -O "$2" "$1"; fi
}

find_proton() {
    local d
    # (~/.local/share/l2nostos = location used by pre-1.0 versions)
    for d in "$TOOLS/$GE_VER" \
             "$SHARE/l2nostos/$GE_VER" \
             "$HOME/.steam/root/compatibilitytools.d/$GE_VER" \
             "$HOME/.local/share/Steam/compatibilitytools.d/$GE_VER" \
             "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/compatibilitytools.d/$GE_VER"; do
        [ -x "$d/proton" ] && { echo "$d"; return 0; }
    done
    return 1
}

get_proton() {
    find_proton >/dev/null && return 0
    say "downloading $GE_VER (~450 MB download, 1.3 GB unpacked, only the first time)"
    local tmp; tmp=$(mktemp -d "$TOOLS/.dl.XXXXXX")
    fetch "$GE_URL" "$tmp/ge.tar.gz"
    echo "$GE_SHA512  $tmp/ge.tar.gz" | sha512sum -c --quiet - || { rm -rf "$tmp"; die "$GE_VER checksum is wrong — download damaged or changed"; }
    say "unpacking $GE_VER"
    tar -xzf "$tmp/ge.tar.gz" -C "$tmp"
    mv "$tmp/$GE_VER" "$TOOLS/$GE_VER"
    rm -rf "$tmp"
}

get_umu() {
    [ -x "$UMU" ] && return 0
    local old="$SHARE/l2nostos/umu-$UMU_VER/umu-run"   # pre-1.0 location
    if [ -x "$old" ]; then mkdir -p "$(dirname "$UMU")"; cp "$old" "$UMU"; return 0; fi
    say "downloading umu-launcher $UMU_VER"
    local tmp; tmp=$(mktemp -d "$TOOLS/.dl.XXXXXX")
    fetch "$UMU_URL" "$tmp/umu.tar"
    echo "$UMU_SHA256  $tmp/umu.tar" | sha256sum -c --quiet - || { rm -rf "$tmp"; die "umu-launcher checksum is wrong"; }
    tar -xf "$tmp/umu.tar" -C "$tmp"
    mkdir -p "$TOOLS/umu-$UMU_VER"
    mv "$tmp/umu/umu-run" "$UMU"
    chmod +x "$UMU"
    rm -rf "$tmp"
}

# ── running instance ────────────────────────────────────────────────────────
running_pids() {  # processes of this user that run in a prefix (default: this box's): the
                  # umu-run wrapper and the Wine processes (L2.exe, wineserver ...), so a game
                  # whose terminal was closed is found too. No pipes: with pipefail a
                  # `tr | grep -q` that stopped early made the check miss the game now and then.
    local want="${1:-$PREFIX}" pid v
    local -a env
    for pid in $(pgrep -u "$(id -u)" -f -- 'umu-run|wineserver|\.[Ee][Xx][Ee]' 2>/dev/null); do
        env=()
        # braces: a process that ended since pgrep makes the < fail, and that message
        # comes before a 2>/dev/null written after it
        { mapfile -d '' -t env < "/proc/$pid/environ"; } 2>/dev/null || continue
        for v in "${env[@]}"; do
            case "$v" in
                "WINEPREFIX=$want"|"WINEPREFIX=$want/"|"STEAM_COMPAT_DATA_PATH=$want"|"STEAM_COMPAT_DATA_PATH=$want/")
                    echo "$pid"; break ;;
            esac
        done
    done
    return 0
}

kill_client() {  # this box with --box N, otherwise every window of the client
    local boxes b any=0 pids proton
    proton=$(find_proton || true)
    if [ "$BOX_SET" = 1 ]; then boxes="$BOX"; else boxes="1 2 3 4 5 6 7 8 9"; fi
    for b in $boxes; do
        [ "$b" = 1 ] && b=""
        use_box "$b"
        pids=$(running_pids)
        [ -n "$pids" ] || continue
        any=1
        say "stopping"
        if [ -n "$proton" ]; then
            WINEPREFIX="$PREFIX" "$proton/files/bin/wineserver" -k 2>/dev/null || true
        fi
        sleep 2
        # shellcheck disable=SC2086
        kill $pids 2>/dev/null || true
        sleep 1
        pids=$(running_pids)
        # shellcheck disable=SC2086
        [ -z "$pids" ] || kill -9 $pids 2>/dev/null || true
    done
    [ "$BOX_SET" = 1 ] || use_box ""
    if [ "$any" = 1 ]; then say "stopped"; else say "not running (no process uses a prefix in $DATA)"; fi
}

# ── vkBasalt colour fix ─────────────────────────────────────────────────────
vkb_has() {  # bits — vkBasalt Vulkan layer (json + library) of this bitness installed?
    local json lib d
    for json in /usr/share/vulkan/implicit_layer.d/vkBasalt*.json /etc/vulkan/implicit_layer.d/vkBasalt*.json \
                /usr/local/share/vulkan/implicit_layer.d/vkBasalt*.json \
                "${XDG_DATA_HOME:-$HOME/.local/share}"/vulkan/implicit_layer.d/vkBasalt*.json; do
        [ -f "$json" ] || continue
        lib=$(sed -n 's/.*"library_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$json" | head -n 1)
        [ -n "$lib" ] || continue
        if [ "${lib#/}" != "$lib" ]; then
            [ -f "$lib" ] && [ "$(elf_bits "$lib")" = "$1" ] && return 0
        else  # bare name: the Vulkan loader looks in the library folders of its own bitness
            for d in /usr/lib /usr/lib32 /usr/lib64 /usr/lib/x86_64-linux-gnu /usr/lib/i386-linux-gnu \
                     /usr/local/lib /usr/local/lib32 /usr/local/lib64; do
                [ -f "$d/$lib" ] && [ "$(elf_bits "$d/$lib")" = "$1" ] && return 0
            done
        fi
    done
    return 1
}

vkb_hint() {  # bits — how to install vkBasalt
    if [ "$1" = 32 ]; then
        warn "  Arch/CachyOS (AUR): lib32-vkbasalt    Debian/Ubuntu: dpkg --add-architecture i386 && apt install vkbasalt:i386"
        warn "  Fedora: vkBasalt.i686    (the 64-bit package too: vkbasalt / vkBasalt)"
    else
        warn "  Arch/CachyOS (AUR): vkbasalt    Debian/Ubuntu: apt install vkbasalt    Fedora: dnf install vkBasalt"
    fi
}

vkb_prepare() {  # writes vkBasalt.conf + a colour LUT next to the settings, prints the conf path
    local dir sat con shp key
    dir="$(dirname "$CONF")"; mkdir -p "$dir"
    key=$(conf_get VKBKEY Delete); [[ "$key" =~ ^[A-Za-z0-9_]+$ ]] || key=Delete
    sat=$(ratio_value "$(conf_get SATURATION 1.05)"); [ -n "$sat" ] || sat=1.05
    con=$(ratio_value "$(conf_get CONTRAST 1.05)");   [ -n "$con" ] || con=1.05
    shp=$(sharp_value "$(conf_get SHARPNESS 0.3)");   [ -n "$shp" ] || shp=0.30
    local fx=""
    [ "$sat" = 1.00 ] && [ "$con" = 1.00 ] || fx="lut"
    [ "$shp" = 0.00 ] || fx="${fx:+$fx:}cas"
    [ -n "$fx" ] || return 1          # everything neutral -> no effect at all
    # 17x17x17 3D LUT: contrast around mid-grey, then saturation around Rec.709 luma
    awk -v s="$sat" -v k="$con" 'function cl(v) { return v < 0 ? 0 : (v > 1 ? 1 : v) }
        BEGIN { n = 17; print "TITLE \"l2launch colour\""; print "LUT_3D_SIZE " n
            for (b = 0; b < n; b++) for (g = 0; g < n; g++) for (r = 0; r < n; r++) {
                R = (r/(n-1) - 0.5)*k + 0.5; G = (g/(n-1) - 0.5)*k + 0.5; B = (b/(n-1) - 0.5)*k + 0.5
                L = 0.2126*R + 0.7152*G + 0.0722*B
                printf "%.6f %.6f %.6f\n", cl(L + (R-L)*s), cl(L + (G-L)*s), cl(L + (B-L)*s) } }' \
        > "$dir/colour.cube"
    printf '%s\n' "# written by l2launch — change with --saturation / --contrast, not here" \
        "effects = $fx" "lutFile = $dir/colour.cube" "casSharpness = $shp" "toggleKey = $key" \
        > "$dir/vkBasalt.conf"
    echo "$dir/vkBasalt.conf"
}

# ── the client's own d3d9.dll and the server's updater ─────────────────────
local_d3d9() {  # a d3d9.dll next to L2.exe (any case), empty if none. Wine loads it before
                # DXVK's; some servers ship a wrapper (Kegetys' antilag) that stays black there
    local f
    [ -n "$EXE" ] || return 0
    for f in "$(dirname "$EXE")"/*; do
        case "${f##*/}" in [Dd]3[Dd]9.[Dd][Ll][Ll]) echo "$f"; return 0 ;; esac
    done
    return 0
}

d3d9_aside() {  # --local-d3d9 off: rename it to <name>.l2launch-off (a newer copy replaces an older one)
    [ "$(onoff "$(conf_get LOCAL_D3D9 on)")" = off ] || return 0
    local f; f=$(local_d3d9)
    [ -n "$f" ] || return 0
    mv -f "$f" "$f.l2launch-off" && say "moved ${f#"$CLIENT"/} aside (--local-d3d9 off), DXVK draws the game"
}

d3d9_back() {  # --local-d3d9 on: put a file this script moved aside back
    local f
    [ -n "$EXE" ] || return 0
    [ -z "$(local_d3d9)" ] || return 0
    for f in "$(dirname "$EXE")"/*.l2launch-off; do
        case "${f##*/}" in [Dd]3[Dd]9.[Dd][Ll][Ll].l2launch-off)
            mv "$f" "${f%.l2launch-off}" && say "put $(basename "${f%.l2launch-off}") back (it was moved aside by --local-d3d9 off)"
            return 0 ;;
        esac
    done
    return 0
}

find_updater() {  # the server's updater/launcher in the client root, empty if none
    local want f p
    want=$(conf_get UPDATER_EXE auto)
    if [ "$want" != auto ]; then
        [ -f "$CLIENT/$want" ] && echo "$CLIENT/$want"
        return 0
    fi
    for p in '[Uu]pdater.[Ee][Xx][Ee]' '[Ll]auncher.[Ee][Xx][Ee]'; do
        for f in "$CLIENT"/*; do
            # shellcheck disable=SC2254
            case "${f##*/}" in $p) [ -f "$f" ] && { echo "$f"; return 0; } ;; esac
        done
    done
    return 0
}

any_running() {  # true if any window of this client runs
    local b
    for b in "" 2 3 4 5 6 7 8 9; do
        [ -z "$(running_pids "$DATA/prefix${b:+-box$b}")" ] || return 0
    done
    return 1
}

run_updater() {  # updater_exe log — window 1's prefix, client root as working folder
    local upd="$1"
    RUN_DIR="$CLIENT" RUN_WHAT="the updater (${upd#"$CLIENT"/})"
    LOG="$2"
    # while it runs, a d3d9.dll it brings back is moved aside again (--local-d3d9 off)
    WATCH_D3D9=1
    if exe_dotnet "$upd" && [ ! -d "$PREFIX/pfx" ]; then
        say "the updater is a .NET program: Proton sets up wine-mono in the new prefix first, give it a minute"
    fi
    run_umu "$upd"
}

# ── run ─────────────────────────────────────────────────────────────────────
run_umu() {  # args for umu-run
    local proton; proton=$(find_proton) || die "Proton not found"
    export GAMEID="umu-$NAME$BOX" STORE="none"   # window class: steam_app_$NAME$BOX
    export WINEPREFIX="$PREFIX" PROTONPATH="$proton"
    export PROTON_LOG=0 WINEDEBUG="${WINEDEBUG:--all}"

    local fps hud mango
    fps=$(fps_value "${L2_FPS:-${L2NOSTOS_FPS:-$(conf_get FPS 60)}}")
    [ -n "$fps" ] || { warn "FPS setting is not valid (15-1000 or off), using 60"; fps=60; }
    hud=$(onoff "${L2_HUD:-${L2NOSTOS_HUD:-$(conf_get HUD on)}}")
    mango=$(onoff "${L2_MANGOHUD:-${L2NOSTOS_MANGOHUD:-$(conf_get MANGOHUD off)}}")
    [ "$fps" != "0" ] && export DXVK_FRAME_RATE="$fps"
    [ "$hud" = "on" ] && export DXVK_HUD="fps"
    [ "$mango" = "on" ] && export MANGOHUD=1
    local vkb; vkb=$(vkb_setting)
    [ "$vkb" != auto ] || vkb=$(vkb_active)     # auto: on when the layer is installed, else quietly off
    if [ "$vkb" = "on" ]; then
        local bits; bits=$(game_bits "$EXE")
        vkb_has "${bits:-32}" || { warn "vkBasalt is on, but no ${bits:-32}-bit vkBasalt layer was found (L2.exe is ${bits:-32}-bit) — the picture stays unchanged:"; vkb_hint "${bits:-32}"; }
        if VKBASALT_CONFIG_FILE=$(vkb_prepare); then
            export ENABLE_VKBASALT=1 VKBASALT_CONFIG_FILE
            say "vkBasalt on: saturation $(conf_get SATURATION 1.05), contrast $(conf_get CONTRAST 1.05), sharpness $(conf_get SHARPNESS 0.3) — $(conf_get VKBKEY Delete) toggles it in game"
        else
            say "vkBasalt on, but saturation 1.0, contrast 1.0 and sharpness 0 change nothing — not loaded"
        fi
    fi

    mkdir -p "$PREFIX"
    # the game expects its own folder (system/ or system-eu/) as cwd, an updater the client root
    cd "${RUN_DIR:-$(dirname "$EXE")}"
    [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/umu/steamrt3" ] || \
        say "first start: umu-run downloads the Steam Linux Runtime (~200 MB), this takes some minutes"
    say "starting ${RUN_WHAT:-}${RUN_WHAT:+ }(fps limit: ${DXVK_FRAME_RATE:-off}), log: $LOG"
    # --local-d3d9 off + updater: an updater that restores d3d9.dll and then starts the game
    # itself would bring the black screen back, so look for it twice a second while it runs.
    # The loop runs in the background (umu-run stays in the foreground for Ctrl+C) and ends
    # with this script.
    local watch=""
    if [ "${WATCH_D3D9:-0}" = 1 ] && [ "$(onoff "$(conf_get LOCAL_D3D9 on)")" = off ]; then
        ( while kill -0 $$ 2>/dev/null; do d3d9_aside; sleep 0.5; done ) &
        watch=$!
    fi
    set +e
    python3 "$UMU" "$@" >"$LOG" 2>&1
    local rc=$?
    [ -z "$watch" ] || kill "$watch" 2>/dev/null
    set -e
    if [ $rc -ne 0 ]; then
        warn "exited with code $rc — last lines of $LOG:"
        tail -n 25 "$LOG" >&2
    fi
    return $rc
}

# ── ping in the server list ─────────────────────────────────────────────────
# The game's server list has no ping column. A client can ship server-ping.conf in its root:
#     # entry in ServerName*.dat (= server id - 1) = address the players connect to[:port]
#     1 = eu.example.org
#     2 = eu-backup.example.org
# Before the start the first packet of the game goes to each address (game port, default 7777),
# with the protocol number -2: the client's own "are you there", the server closes the connection.
# The time until then is written behind the entry's name in ServerName*.dat ("My Server - 48 ms"):
# the whole way player -> proxy -> server. The time of a TCP connect is not enough, many mobile
# networks answer that themselves. A normal ping only reaches the proxy; both are printed.
# Few connections on purpose (3 per address, results kept for 60 s): servers limit new ones.
server_ping() {  # start | now | clear
    local line
    [ -f "$CLIENT/server-ping.conf" ] && [ -n "$EXE" ] || return 0
    mkdir -p "$DATA"
    while IFS=$'\t' read -r level line; do
        case "$level" in warn) warn "$line" ;; info) say "$line" ;; esac
    done < <(python3 -I - "$1" "$(dirname "$EXE")" "$CLIENT/server-ping.conf" "$DATA/ping.cache" <<'PY' 2>/dev/null || printf 'warn\tping: could not measure, the server list stays as it is\n'
import concurrent.futures, ipaddress, os, re, shutil, socket, statistics, struct, subprocess, sys, time, zlib

MODE, FOLDER, CONF, CACHE = sys.argv[1:5]
HEADER = "Lineage2Ver413".encode("utf-16-le")
# the public l2encdec key pair (acmi/L2crypt, MIT); files made with another key are left alone
N = int("75b4d6de5c016544068a1acf125869f43d2e09fc55b8b1e289556daf9b8757635593446288b3653da1ce91c87bb1a5c1"
        "8f16323495c55d7d72c0890a83f69bfd1fd9434eb1c02f3e4679edfa43309319070129c267c85604d87bb65bae205de3"
        "707af1d2108881abb567c3b3d069ae67c3a4c6a3aa93d26413d4c66094ae2039", 16)
READ, WRITE = 0x1d, int(
    "30b4c2d798d47086145c75063c8e841e719776e400291d7838d3e6c4405b504c6a07f8fca27f32b86643d2649d1d5f12"
    "4cdd0bf272f0909dd7352fe10a77b34d831043d9ae541f8263c6fe3d1c14c2f04e43a7253a6dda9a8c1562cbd493c1b6"
    "31a1957618ad5dfe5ca28553f746e2fc6f2db816c7db223ec91e955081c1de65", 16)
SUFFIX = re.compile(r" - (?:\d+ ms|offline)$")


def out(text, level="info"):
    print(f"{level}\t{text}", flush=True)


def decrypt(data):
    if data[:28] != HEADER:
        raise ValueError("format")
    plain = bytearray()
    for i in range(28, len(data) - (len(data) - 28) % 128, 128):
        block = pow(int.from_bytes(data[i:i + 128], "big"), READ, N).to_bytes(128, "big")
        size = block[3]
        if size > 124:
            raise ValueError("key")
        start = 128 - size - (124 - size) % 4
        plain += block[start:start + size]
    text = zlib.decompress(bytes(plain[4:]))
    if len(text) != struct.unpack("<I", plain[:4])[0]:
        raise ValueError("size")
    return text


def encrypt(text, like):
    plain = struct.pack("<I", len(text)) + zlib.compress(text, 9)
    data = bytearray(HEADER)
    for i in range(0, len(plain), 124):
        part = plain[i:i + 124]
        block = bytearray(128)
        block[3] = len(part)
        start = 128 - len(part) - (124 - len(part)) % 4
        block[start:start + len(part)] = part
        data += pow(int.from_bytes(block, "big"), WRITE, N).to_bytes(128, "big")
    tail = (len(like) - 28) % 128
    return bytes(data + (like[-tail:] if tail else b""))


def names_read(b):  # uint32 count, then uint32 id, uint32 flag, Unreal string
    pos, rows = 4, []
    for _ in range(struct.unpack_from("<I", b)[0]):
        head = b[pos:pos + 8]
        pos += 8
        x = b[pos]
        pos += 1
        size, shift = x & 0x3F, 6
        more = x & 0x40
        while more:
            y = b[pos]
            pos += 1
            size |= (y & 0x7F) << shift
            shift += 7
            more = y & 0x80
        if x & 0x80:
            name = b[pos:pos + 2 * size].decode("utf-16-le")
            pos += 2 * size
        else:
            name = b[pos:pos + size].decode("latin-1")
            pos += size
        rows.append([head, name.rstrip("\0"), bool(x & 0x80)])
    return rows, b[pos:]


def names_write(rows, tail):
    b = bytearray(struct.pack("<I", len(rows)))
    for head, name, wide in rows:
        size = len(name) + 1
        raw = (name + "\0").encode("utf-16-le" if wide else "latin-1")
        first = (0x80 if wide else 0) | (size & 0x3F)
        size >>= 6
        b += head
        b.append(first | (0x40 if size else 0))
        while size:
            low = size & 0x7F
            size >>= 7
            b.append(low | (0x80 if size else 0))
        b += raw
    return bytes(b) + tail


def lan_login():
    """The login address of a client inside the server's own network."""
    for f in os.listdir(FOLDER):
        if f.lower() == "l2.ini":
            try:
                m = re.search(rb"^ServerAddr=([^\r\n]+)", decrypt(open(os.path.join(FOLDER, f), "rb").read()), re.M)
                addr = m.group(1).decode().strip()
                return addr if ipaddress.ip_address(addr).is_private else None
            except Exception:
                return None
    return None


HELLO = struct.pack("<HBi264x", 271, 0x0E, -2)     # length, first packet of the game, protocol number, the rest empty


def answer(addr, port, rest, limit):
    """Time from the first packet to the answer (closed is an answer too). Before it the connection rests for a
    moment, so that a network that answers the connect itself can finish its own way to the server."""
    try:
        with socket.create_connection((addr, port), limit) as s:
            end = time.monotonic() + rest
            while (left := end - time.monotonic()) > 0:     # a login server speaks first, that is not the answer
                s.settimeout(left)
                try:
                    if not s.recv(1024):
                        return None
                except socket.timeout:
                    break
            s.settimeout(limit)
            start = time.perf_counter()
            s.sendall(HELLO)
            try:
                s.recv(1024)
            except ConnectionResetError:
                pass
            return (time.perf_counter() - start) * 1000
    except OSError:
        return None


def measure(host, port):
    try:
        addr = socket.getaddrinfo(host, port, socket.AF_INET, socket.SOCK_STREAM)[0][4][0]
    except OSError:
        return None, None
    proxy = None
    try:
        ping = subprocess.run(["ping", "-n", "-q", "-c", "3", "-i", "0.3", "-W", "1", addr],
                              capture_output=True, text=True, timeout=6, env={**os.environ, "LC_ALL": "C"})
        m = re.search(r"= [\d.]+/([\d.]+)/", ping.stdout)
        proxy = float(m.group(1)) if m else None
    except (OSError, subprocess.SubprocessError):
        pass
    # the first connection can be held back for about 1 s by a DDoS filter: not counted
    if answer(addr, port, 0, 5) is None:
        return None, proxy
    times = []
    for _ in range(2):
        time.sleep(0.2)
        t = answer(addr, port, 0.6, 3)
        if t is not None:
            times.append(t)
    return (statistics.mean(times) if times else None), proxy


def main():
    want = {}
    for line in open(CONF, encoding="utf-8", errors="replace"):
        m = re.match(r"\s*(\d+)\s*=\s*([A-Za-z0-9.-]+?)(?::(\d+))?\s*(?:#.*)?$", line)
        if m:
            want[int(m.group(1))] = (m.group(2), int(m.group(3) or 7777))
    files = []
    for f in sorted(os.listdir(FOLDER)):
        if re.match(r"servername.*\.dat$", f, re.I):
            path = os.path.join(FOLDER, f)
            data = open(path, "rb").read()
            try:
                text = decrypt(data)
                rows, tail = names_read(text)
                if names_write(rows, tail) == text:
                    files.append((path, data, text, rows, tail))
            except Exception:
                pass
    if not want or not files:
        out("ping: server-ping.conf has no entries, or the server names are not readable", "warn")
        return

    result, lan = {}, None
    if MODE != "clear":
        lan = lan_login()
        if lan and MODE == "start":
            out(f"ping: this client logs in at {lan} (LAN), so it does not go through a proxy")
        else:
            now, old = time.time(), {}
            try:
                for line in open(CACHE):
                    key, stamp, total, proxy = line.split()
                    if 0 <= now - float(stamp) < 60:
                        old[key] = tuple(None if v == "-" else float(v) for v in (total, proxy))
            except (OSError, ValueError):
                pass
            keys = {i: f"{h}:{p}" for i, (h, p) in want.items()}
            todo = {i: v for i, v in want.items() if keys[i] not in old}
            with concurrent.futures.ThreadPoolExecutor(8) as pool:
                jobs = {i: pool.submit(measure, *v) for i, v in todo.items()}
                result = {i: jobs[i].result() if i in jobs else old[keys[i]] for i in want}
            if jobs:
                with open(CACHE, "w") as f:
                    for i, (total, proxy) in result.items():
                        f.write(f"{keys[i]} {now:.0f} {'-' if total is None else f'{total:.1f}'} "
                                f"{'-' if proxy is None else f'{proxy:.1f}'}\n")

    if lan and MODE == "now":
        out(f"ping: this client logs in at {lan} (LAN). From the server's own network the way through a proxy "
            "usually can not be measured, use another one (phone hotspot)")
    shown = set()
    for path, data, text, rows, tail in files:
        for row in rows:
            entry = struct.unpack("<I", row[0][:4])[0]
            if entry not in want:
                continue
            base = SUFFIX.sub("", row[1])
            total, proxy = result.get(entry, (None, None))
            if total is not None:
                row[1] = f"{base} - {total:.0f} ms"
                note = f"{total:.0f} ms"
                if proxy is not None and proxy < total:
                    note += f"  (you to the proxy {proxy:.0f}, proxy to the server {total - proxy:.0f})"
            elif entry in result and proxy is None:
                row[1], note = f"{base} - offline", "no answer"
            else:
                row[1] = base
                note = f"the proxy answers ({proxy:.0f} ms), the server behind it does not" if entry in result else None
            if note and entry not in shown:
                shown.add(entry)
                out(f"{base}: {note}")
        new = names_write(rows, tail)
        if new != text:
            blob = encrypt(new, data)
            if decrypt(blob) != new:
                raise ValueError("self-check")
            with open(path + ".new", "wb") as f:   # a new file: hardlinked copies stay as they are
                f.write(blob)
            shutil.copymode(path, path + ".new")
            os.replace(path + ".new", path)


main()
PY
    )
}

running_boxes() {  # windows of a client that run: "1 3" ... (default: this client)
    local data="${1:-$DATA}" b out=""
    for b in "" 2 3 4 5 6 7 8 9; do
        [ -z "$(running_pids "$data/prefix${b:+-box$b}")" ] || out+="${b:-1} "
    done
    echo "${out% }"
}

list_clients() {  # the server list with folder, title and running windows
    local line n dir nn title boxes json="" sep="" any=0
    while IFS= read -r line; do
        n=${line%%=*} dir=${line#*=} nn=$(norm_name "$n") any=1
        title=""
        [ ! -f "${XDG_CONFIG_HOME:-$HOME/.config}/$nn/launcher.conf" ] || \
            title=$(sed -n 's/^TITLE=//p' "${XDG_CONFIG_HOME:-$HOME/.config}/$nn/launcher.conf" | tail -n 1)
        boxes=$(running_boxes "$SHARE/$nn")
        if [ "$JSON" = 1 ]; then
            local b list="" s2=""
            for b in $boxes; do list+="$s2$b"; s2=","; done
            json+="$sep{\"name\":$(json_str "$n"),\"id\":$(json_str "$nn"),\"title\":$(json_str "${title:-$n}"),\"client\":$(json_str "$dir"),\"exists\":$(json_bool "$([ -d "$dir" ] && echo 1)"),\"running\":[$list]}"
            sep=","
        else
            printf '  %-20s %s%s%s\n' "$n" "$dir" "$([ -d "$dir" ] || echo "   (folder missing)")" \
                "$([ -z "$boxes" ] || echo "   running: window ${boxes// /, }")"
        fi
    done < <(reg_lines)
    if [ "$JSON" = 1 ]; then
        printf '{"ok":true,"version":%s,"list":%s,"clients":[%s],"messages":%s}\n' \
            "$(json_str "$L2LAUNCH_VERSION")" "$(json_str "$REG")" "$json" "$(json_msgs)"
        JSON_DONE=1
    elif [ "$any" = 0 ]; then
        echo "  (empty — add one: $PROG --add <name> <client folder>)"
    fi
}

status() {
    local boxes upd d3d; boxes=$(running_boxes); upd=$(find_updater); d3d=$(local_d3d9)
    if [ "$JSON" = 1 ]; then
        local b list="" sep=""
        for b in $boxes; do list+="$sep$b"; sep=","; done
        printf '{"ok":true,%s,"running":[%s],"updater":%s,"local_d3d9":%s,"prefix":%s,"log":%s,"messages":%s}\n' \
            "$(json_head)" "$list" "$(json_str "$upd")" "$(json_str "$d3d")" \
            "$(json_str "$DATA/prefix")" "$(json_str "$DATA/last-run.log")" "$(json_msgs)"
        JSON_DONE=1
        return 0
    fi
    if [ -n "$boxes" ]; then say "running: window ${boxes// /, }"; else say "not running"; fi
    say "client: $CLIENT (exe: ${EXE:-none})"
}

desktop() {
    local app="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
    # icon: <name>2.png for --box 2 ..., else <name>.png — the lowercase name (l2dion.png)
    # or exactly the name (L2Dion.png for L2Dion)
    local icon="" f
    for f in "$CLIENT/$NAME$BOX.png" "$CLIENT/$BASE$BOX.png" "$CLIENT/$NAME.png" "$CLIENT/$BASE.png"; do
        [ -f "$f" ] && { icon="$f"; break; }
    done
    icon="${icon:-applications-games}"
    # a client given with --client / --name (one script for many clients) keeps them in the entry
    local exec_opts=""
    # (registered clients need only the name: the folder comes from the list, so a moved
    # client needs only --add again, not a new menu entry)
    if [ "$REG_HIT" = 1 ]; then
        exec_opts=" --name \"$BASE\""
    else
        [ "$CLIENT" = "$(dirname "$SELF")" ] || exec_opts+=" --client \"$CLIENT\""
        [ -z "$OPT_NAME" ] || exec_opts+=" --name \"$BASE\""
    fi
    mkdir -p "$app"
    cat > "$app/$NAME$BOX.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$LABEL
Comment=Lineage II client — $LABEL
Exec="$SELF"$exec_opts${BOX:+ --box $BOX}
Path=$CLIENT
Icon=$icon
Terminal=false
Categories=Game;
EOF
    say "menu entry: $app/$NAME$BOX.desktop (icon: ${icon#"$CLIENT"/})"
}

# A name that is not in the server list (and no --client / L2_CLIENT): almost always a typo.
# Refuse instead of making a new, empty client with its own settings.
suggest_name() {  # closest name in the list (edit distance, a leading "l2" ignored), empty if none is close
    local want line nn best="" bestd=99 d
    want=$(norm_name "$1"); want=${want#l2}
    while IFS= read -r line; do
        nn=$(norm_name "${line%%=*}"); nn=${nn#l2}
        d=$(awk -v a="$want" -v b="$nn" 'BEGIN {
            la = length(a); lb = length(b)
            for (i = 0; i <= la; i++) D[i, 0] = i
            for (j = 0; j <= lb; j++) D[0, j] = j
            for (i = 1; i <= la; i++) for (j = 1; j <= lb; j++) {
                c = (substr(a, i, 1) != substr(b, j, 1))
                m = D[i-1, j] + 1; if (D[i, j-1] + 1 < m) m = D[i, j-1] + 1
                if (D[i-1, j-1] + c < m) m = D[i-1, j-1] + c
                D[i, j] = m }
            print D[la, lb] }')
        if [ "$d" -lt "$bestd" ]; then bestd=$d best=${line%%=*}; fi
        case "$nn" in *"$want"*) [ -n "$want" ] && { bestd=0; best=${line%%=*}; } ;; esac
    done < <(reg_lines)
    [ -n "$best" ] && [ "$bestd" -le 3 ] && echo "$best"
    return 0
}
if [ -n "$OPT_NAME" ] && [ "$REG_HIT" = 0 ] && [ -z "$OPT_CLIENT" ]; then
    case "${1:-}" in
        --add|--list|--remove|--help|-h|--version) ;;
        *)
            near=$(suggest_name "$OPT_NAME")
            die "$OPT_NAME is not in the server list.${near:+ Did you mean $near? ($PROG $(quoted "$near") ...)} Your servers: $PROG --list. A new one: $PROG --add \"$OPT_NAME\" <client folder>" ;;
    esac
fi

case "${1:-}" in
    -h|--help)    help_text; exit 0 ;;
    --version)
        if [ "$JSON" = 1 ]; then
            printf '{"ok":true,"version":%s,"ge_proton":%s,"umu":%s}\n' "$(json_str "$L2LAUNCH_VERSION")" \
                "$(json_str "$GE_VER")" "$(json_str "$UMU_VER")"
            JSON_DONE=1
        else
            echo "l2launch $L2LAUNCH_VERSION (GE-Proton: $GE_VER, umu-launcher: $UMU_VER)"
        fi
        exit 0 ;;
    --status)     status; exit 0 ;;
    --list)       [ "$JSON" = 1 ] || say "server list ($REG):"; list_clients; exit 0 ;;
    --add)
        n=$(clean_name "${2:-}"); dir="${3:-}"
        [ -n "$(norm_name "$n")" ] && [ -n "$dir" ] || die "use --add <name> <client folder>, e.g. --add L2Dion ~/Games/L2Dion"
        [ -d "$dir" ] || die "$dir is not a folder"
        dir=$(readlink -f "$dir")
        old=$(reg_get "$n" || true)
        reg_write "$n" "$dir"
        if [ -n "$old" ] && [ "$old" != "$dir" ]; then say "$n: folder changed ($old -> $dir)"; else say "added $n: $dir"; fi
        CLIENT="$dir" CONF="${XDG_CONFIG_HOME:-$HOME/.config}/$(norm_name "$n")/launcher.conf"
        EXE="$(find_exe || true)"
        [ -n "$EXE" ] || warn "no system/L2.exe (or system-eu/L2.exe) in $dir — set it: $PROG $(quoted "$n") --exe <file>"
        [ ! -d "$SHARE/$(norm_name "$n")" ] || say "uses the existing prefix and settings of $(norm_name "$n")"
        say "start it from anywhere: $PROG $(quoted "$n")"
        list_clients; exit 0 ;;
    --remove)
        n=$(reg_name "${2:-}") || die "${2:-(no name)} is not in the server list ($PROG --list)"
        reg_write "$n" ""
        say "removed $n from the list. Its prefix and settings stay (~/.local/share/$(norm_name "$n"), ~/.config/$(norm_name "$n")); delete them by hand if you want"
        list_clients; exit 0 ;;
    --exe)
        v="${2:-}"
        if [ "$v" != auto ]; then
            [ -n "$v" ] && [[ "$v" != *..* ]] || die "use --exe <file> (relative to the client folder, e.g. system/l2.exe, or a full path) or --exe auto"
            f="$v"; [ "${f#/}" != "$f" ] || f="$CLIENT/$f"
            [ -f "$f" ] || die "$f does not exist"
            case "${f,,}" in *.exe) ;; *) die "$f is not an .exe" ;; esac
        fi
        conf_set EXE "$v"; EXE="$(find_exe || true)"; settings; exit 0 ;;
    --title)
        v=$(printf '%s' "${2:-}" | tr -cd 'A-Za-z0-9 ._-' | cut -c1-40)
        [ -n "$v" ] || die "use --title \"My Server\" (letters, digits, space . _ -)"
        conf_set TITLE "$v"; TITLE="$v"; use_box "$BOX"; settings; exit 0 ;;
    --settings)   settings; exit 0 ;;
    --fps)
        v=$(fps_value "${2:-}"); [ -n "$v" ] || die "use --fps <15-1000> or --fps off"
        conf_set FPS "$([ "$v" = 0 ] && echo off || echo "$v")"; settings; exit 0 ;;
    --vkbasalt-key)
        v="${2:-}"; [[ "$v" =~ ^[A-Za-z0-9_]+$ ]] || die "use --vkbasalt-key <X11 key name>, e.g. Delete, Pause, Scroll_Lock, F12"
        conf_set VKBKEY "$v"; settings; vkb_note; exit 0 ;;
    --sharpness)
        v=$(sharp_value "${2:-}"); [ -n "$v" ] || die "use --sharpness <0-1>, 0 = off (e.g. --sharpness 0.3)"
        conf_set SHARPNESS "$v"; settings; vkb_note; exit 0 ;;
    --saturation|--contrast)
        v=$(ratio_value "${2:-}"); [ -n "$v" ] || die "use $1 <0.5-2.0>, 1.0 = unchanged (e.g. $1 1.2)"
        k=${1#--}; conf_set "${k^^}" "$v"; settings; vkb_note; exit 0 ;;
    --vkbasalt)
        if [ "${2:-}" = auto ]; then v=auto; else v=$(onoff "${2:-}"); fi
        [ -n "$v" ] || die "use --vkbasalt on, off or auto (default: on when vkBasalt is installed)"
        conf_set VKBASALT "$v"; settings; exit 0 ;;
    --ping)
        [ -f "$CLIENT/server-ping.conf" ] || die "this client has no server-ping.conf, so there is nothing to measure (README: \"Ping in the server list\")"
        if [ -n "${2:-}" ]; then
            v=$(onoff "$2"); [ -n "$v" ] || die "use --ping (measure now), --ping on or --ping off"
            conf_set PING "$v"; settings
            [ "$v" = on ] || server_ping clear
        else
            server_ping now
        fi
        exit 0 ;;
    --ui)
        ui_has || die "this client has only one interface size (README: \"Interface size\")"
        v="${2:-}"
        if [ -n "$v" ]; then
            [[ "$v" =~ ^[0-9]+$ ]] || die "use --ui (show it) or --ui <size>, e.g. --ui 125"
            ! any_running || die "close the game first (all windows), it writes this setting when it closes: $CALL --kill"
            e=$(ui_size set "$v" 2>&1) || die "$e"
            case "${EXE##*/}" in [Ll]2.[Ee][Xx][Ee])
                warn "L2.exe is started directly, so the size does not change. Use the client's start file: --exe auto" ;;
            esac
        fi
        say "interface size: $(ui_text)"; exit 0 ;;
    --hud|--mangohud|--multi)
        v=$(onoff "${2:-}"); [ -n "$v" ] || die "use $1 on or $1 off"
        k=${1#--}; conf_set "${k^^}" "$v"; settings; exit 0 ;;
    --local-d3d9)
        v=$(onoff "${2:-}"); [ -n "$v" ] || die "use --local-d3d9 off (move a d3d9.dll next to L2.exe aside before every start) or --local-d3d9 on (leave it, default)"
        conf_set LOCAL_D3D9 "$v"; settings
        f=$(local_d3d9)
        if [ "$v" = on ]; then d3d9_back
        elif [ -n "$f" ]; then say "${f#"$CLIENT"/} is moved aside at the next start"; fi
        exit 0 ;;
    --updater)
        case "${2:-}" in
            launch|on) v=launch ;;
            off) v=off ;;
            *) die "use --updater launch (every start runs the server's updater, you press its start button) or --updater off" ;;
        esac
        conf_set UPDATER "$v"; settings
        if [ "$v" = launch ] && [ -z "$(find_updater)" ]; then
            warn "no updater found in $CLIENT (Updater.exe / Launcher.exe) — set it with --updater-exe <file>"
        fi
        exit 0 ;;
    --updater-exe)
        v="${2:-}"
        if [ "$v" != auto ]; then
            [[ "$v" =~ ^[A-Za-z0-9._\ /-]+$ ]] && [[ "$v" != *..* ]] && [ "${v#/}" = "$v" ] || \
                die "use --updater-exe <file in the client folder> (e.g. Updater.exe) or --updater-exe auto"
            [ -f "$CLIENT/$v" ] || die "$CLIENT/$v does not exist"
        fi
        conf_set UPDATER_EXE "$v"; settings; exit 0 ;;
    --update)
        [ "$BOX_SET" = 0 ] || die "the updater runs only in window 1's prefix: $CALL --update"
        check || die "fix the warnings above first"
        upd=$(find_updater)
        [ -n "$upd" ] || die "no updater found in $CLIENT (Updater.exe / Launcher.exe) — set it with --updater-exe <file>"
        ! any_running || die "close the game first (all windows), the updater changes files it uses: $CALL --kill"
        get_proton; get_umu
        d3d9_aside
        run_updater "$upd" "$DATA/last-update.log" && rc=0 || rc=$?
        d3d9_aside
        exit "$rc" ;;
    --check)
        CHECK_ONLY=1
        if [ "$JSON" = 1 ]; then
            ok=1; check || ok=0
            out="" sep=""
            for k in "${!CK[@]}"; do
                case "$k" in
                    updater_dotnet) out+="$sep$(json_str "$k"):$(json_bool "${CK[$k]}")" ;;
                    exe_bits|disk_free_mb) out+="$sep$(json_str "$k"):${CK[$k]:-null}" ;;
                    *) out+="$sep$(json_str "$k"):$(json_str "${CK[$k]}")" ;;
                esac
                sep=","
            done
            proton=$(find_proton || true)
            printf '{"ok":%s,%s,"checks":{%s},"proton":%s,"umu":%s,"runtime":%s,"messages":%s}\n' \
                "$(json_bool "$ok")" "$(json_head)" "$out" "$(json_str "$proton")" \
                "$(json_bool "$([ -x "$UMU" ] && echo 1)")" \
                "$(json_bool "$([ -d "$SHARE/umu/steamrt3" ] && echo 1)")" "$(json_msgs)"
            JSON_DONE=1
            exit 0
        fi
        check && say "all checks OK" || die "fix the warnings above first"; exit 0 ;;
    --desktop)    desktop; exit 0 ;;
    --reset-prefix)
        [ -d "$PREFIX" ] && mv "$PREFIX" "$PREFIX.old.$(date +%Y%m%d-%H%M%S)" && say "old prefix moved aside"
        exit 0 ;;
    --kill)       kill_client; exit 0 ;;
    --winecfg)    check || die "fix the warnings above first"; get_proton; get_umu; run_umu winecfg; exit $? ;;
    "")           ;;
    *)            die "unknown option $1 (see --help)" ;;
esac

# Started without a client (the script lives elsewhere, no --name): show the server list
if [ -z "$EXE" ] && [ -z "$OPT_NAME" ] && [ -z "$OPT_CLIENT" ] && [ -n "$(reg_lines)" ] \
   && [ "$(conf_get EXE auto)" = auto ]; then
    [ "$JSON" = 1 ] || say "no client in $CLIENT — your servers:"
    list_clients
    [ "$JSON" = 1 ] || say "start one: $PROG <server>"
    exit 1
fi

# One start per prefix: a second start in the same prefix only waits behind the
# first one (Proton waits for the running wineserver) and looks like a hang.
# Without --box (and MULTI on) the next free window is used instead.
if [ -n "$(running_pids)" ]; then
    if [ "$BOX_SET" = 1 ] || [ "$(onoff "$(conf_get MULTI on)")" != on ]; then
        die "already running (look on your other workspaces/monitors). To stop it: $CALL${BOX:+ --box $BOX} --kill"
    fi
    for b in 2 3 4 5 6 7 8 9 none; do
        [ "$b" = none ] && die "all 9 windows are running"
        [ -z "$(running_pids "$DATA/prefix-box$b")" ] && { use_box "$b"; break; }
    done
    [ -d "$PREFIX" ] || say "window $BOX: first start makes its own Wine prefix, about a minute"
fi

check || die "fix the warnings above first ($CALL --check)"
get_proton
get_umu
d3d9_aside

# --updater launch: window 1 starts the server's updater, and its start button starts the
# game in the same prefix (umu-run waits until the game is closed too). Boxes start L2.exe.
if [ -z "$BOX" ] && [ "$(conf_get UPDATER off)" = launch ]; then
    upd=$(find_updater)
    if [ -n "$upd" ]; then
        run_updater "$upd" "$LOG" && rc=0 || rc=$?
        d3d9_aside
        exit "$rc"
    fi
    warn "--updater launch is set, but no updater was found in $CLIENT — starting L2.exe"
fi
[ "$(onoff "$(conf_get PING on)")" = off ] || server_ping start
run_umu "$EXE"
