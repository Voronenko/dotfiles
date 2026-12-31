#!/usr/bin/env zsh
# Custom fork of oh-my-zsh's bgnotify plugin with:
# - Native COSMIC Wayland active-window detection (ext_foreign_toplevel_list_v1
#   + zcosmic_toplevel_info_v1 via stdlib Python, zero external deps).
# - Safe X11/XWayland xprop fallback (treats empty / 0x0 as unknown instead of
#   matching forever and silently suppressing notifications).
# - Zellij active tab/pane check (notifies when a command finishes in an
#   unfocused Zellij tab/pane even inside the focused terminal window).
# - Audible alerts via bin/bell (audible inside zellij, which swallows BEL),
#   falling back to printf '\a' if bell is unavailable.
# - Optional bgnotify_blacklist_regex (with leading-alias expansion).

## Setup

[[ -o interactive ]] || return # don't load on non-interactive shells
[[ -z "${SSH_CLIENT:-}" && -z "${SSH_TTY:-}" ]] || return # don't load on an SSH connection

zmodload zsh/datetime # faster than `date`


## Zsh Hooks

function bgnotify_begin {
  bgnotify_timestamp=$EPOCHSECONDS
  bgnotify_lastcmd="${1:-$2}"
}

function bgnotify_end {
  {
    local exit_status=$?
    local elapsed=$(( EPOCHSECONDS - bgnotify_timestamp ))

    # check time elapsed
    [[ ${bgnotify_timestamp:-0} -gt 0 ]] || return 0
    [[ $elapsed -ge $bgnotify_threshold ]] || return 0

    # check if this terminal (and Zellij pane, if inside Zellij) is active
    if bgnotify_is_active; then
      return 0
    fi

    bgnotify_formatted "$exit_status" "$bgnotify_lastcmd" "$elapsed"
  } always {
    bgnotify_timestamp=0
  }
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec bgnotify_begin
add-zsh-hook precmd bgnotify_end


## Functions

function bgnotify_is_blacklisted {
  local cmd="$1"
  [[ -n "${bgnotify_blacklist_regex:-}" ]] || return 1

  # Expand leading alias so e.g. `alias n=nano` is also matched.
  local check="$cmd"
  local first="${${(z)cmd}[1]}"
  [[ -n "${aliases[$first]:-}" ]] && check="${aliases[$first]} ${cmd#$first}"
  print -rn -- "$check" | grep -q -E "$bgnotify_blacklist_regex"
}

function bgnotify_play_bell {
  local exit_status=$1
  [[ "${bgnotify_bell:-true}" == true ]] || return 0

  if (( ${+commands[bell]} )); then
    if [[ $exit_status -eq 0 ]]; then
      bell done >/dev/null 2>&1 &!
    else
      bell >/dev/null 2>&1 &!
    fi
  else
    printf '\a'
  fi
}

# allow custom function override
(( ${+functions[bgnotify_formatted]} )) || \
function bgnotify_formatted {
  local exit_status=$1
  local cmd="$2"

  bgnotify_is_blacklisted "$cmd" && return 0

  # humanly readable elapsed time
  local elapsed="$(( $3 % 60 ))s"
  (( $3 < 60 )) || elapsed="$((( $3 % 3600) / 60 ))m $elapsed"
  (( $3 < 3600 )) || elapsed="$(( $3 / 3600 ))h $elapsed"

  if [[ $exit_status -eq 0 ]]; then
    bgnotify "Completed (took $elapsed)" "$cmd"
  else
    bgnotify "Failure (took $elapsed)" "$cmd"
  fi
  bgnotify_play_bell "$exit_status"
}

# Print "<identifier>\t<app_id>\t<title>" for the currently activated window
# on COSMIC Wayland using ext_foreign_toplevel_list_v1 + zcosmic_toplevel_info_v1.
# When passed --find-zellij <session>, prints "zellij:<session>" if a matching
# io.zellij.Zellij window exists, else prints the activated window's identifier.
# Exits silently with empty output if unsupported or unreachable.
function bgnotify_find_cosmic_window {
  [[ -n "${WAYLAND_DISPLAY:-}" && -n "${XDG_RUNTIME_DIR:-}" ]] || return 1
  (( ${+commands[python3]} )) || return 1

  python3 - "$@" <<'PY' 2>/dev/null
import os, socket, struct, sys

find_zellij = None
if len(sys.argv) == 3 and sys.argv[1] == "--find-zellij":
    find_zellij = "Zellij: " + sys.argv[2]

sock_path = os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"])
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(0.5)
try:
    s.connect(sock_path)
    next_id = 2
    buf = b""

    def wl_str(text):
        b = text.encode("utf-8") + b"\x00"
        pad = (4 - (len(b) % 4)) % 4
        return struct.pack("<I", len(b)) + b + b"\x00" * pad

    def read_str(p, off=0):
        (n,) = struct.unpack_from("<I", p, off)
        return p[off + 4 : off + 4 + n - 1].decode("utf-8", "replace")

    def alloc():
        global next_id
        i = next_id
        next_id += 1
        return i

    def send(obj, op, payload=b""):
        s.sendall(struct.pack("<II", obj, ((8 + len(payload)) << 16) | op) + payload)

    def recv_msg():
        global buf
        while len(buf) < 8:
            chunk = s.recv(65536)
            if not chunk:
                return None
            buf += chunk
        obj, hdr = struct.unpack_from("<II", buf, 0)
        size, op = hdr >> 16, hdr & 0xFFFF
        while len(buf) < size:
            chunk = s.recv(65536)
            if not chunk:
                return None
            buf += chunk
        payload, buf = buf[8:size], buf[size:]
        return obj, op, payload

    def roundtrip(handler):
        cb = alloc()
        send(1, 0, struct.pack("<I", cb))
        while True:
            msg = recv_msg()
            if msg is None:
                return
            obj, op, p = msg
            if obj == cb and op == 0:
                return
            if obj == 1 and op == 0:
                raise RuntimeError("wayland display error")
            handler(obj, op, p)

    reg = alloc()
    send(1, 1, struct.pack("<I", reg))
    globals_map = {}

    def on_reg(obj, op, p):
        if obj == reg and op == 0:
            (name,) = struct.unpack_from("<I", p, 0)
            iface = read_str(p, 4)
            (slen,) = struct.unpack_from("<I", p, 4)
            pad = (4 - (slen % 4)) % 4
            (ver,) = struct.unpack_from("<I", p, 8 + slen + pad)
            globals_map[iface] = (name, ver)

    roundtrip(on_reg)
    if "ext_foreign_toplevel_list_v1" not in globals_map or "zcosmic_toplevel_info_v1" not in globals_map:
        raise SystemExit(1)

    fl_name, fl_ver = globals_map["ext_foreign_toplevel_list_v1"]
    ci_name, ci_ver = globals_map["zcosmic_toplevel_info_v1"]
    if ci_ver < 2:
        raise SystemExit(1)

    fl = alloc()
    send(reg, 0, struct.pack("<I", fl_name) + wl_str("ext_foreign_toplevel_list_v1") + struct.pack("<II", min(fl_ver, 1), fl))
    ci = alloc()
    send(reg, 0, struct.pack("<I", ci_name) + wl_str("zcosmic_toplevel_info_v1") + struct.pack("<II", min(ci_ver, 3), ci))

    handles = {}

    def on_list(obj, op, p):
        if obj == fl and op == 0:
            (fh,) = struct.unpack_from("<I", p, 0)
            handles[fh] = {"title": "", "app_id": "", "id": ""}
        elif obj in handles:
            if op == 2:
                handles[obj]["title"] = read_str(p)
            elif op == 3:
                handles[obj]["app_id"] = read_str(p)
            elif op == 4:
                handles[obj]["id"] = read_str(p)

    roundtrip(on_list)

    if find_zellij is not None:
        for h in handles.values():
            if h["app_id"] == "io.zellij.Zellij" and h["title"] == find_zellij:
                print("zellij:" + sys.argv[2])
                raise SystemExit(0)

    ch_to_fh = {}
    for fh in handles:
        ch = alloc()
        ch_to_fh[ch] = fh
        send(ci, 1, struct.pack("<II", ch, fh))

    active_fh = None
    while True:
        msg = recv_msg()
        if msg is None:
            break
        obj, op, p = msg
        if obj == 1 and op == 0:
            raise RuntimeError("wayland display error")
        if obj == ci and op == 2:  # done
            break
        if obj in ch_to_fh and op == 8:  # state
            (arr_len,) = struct.unpack_from("<I", p, 0)
            vals = struct.unpack_from("<%dI" % (arr_len // 4), p, 4)
            if 2 in vals:  # activated
                active_fh = ch_to_fh[obj]
            elif active_fh == ch_to_fh[obj]:
                active_fh = None

    if active_fh is not None:
        h = handles[active_fh]
        if h["id"]:
            print("%s\t%s\t%s" % (h["id"], h["app_id"], h["title"]))
except SystemExit:
    raise
except Exception:
    raise SystemExit(1)
finally:
    s.close()
PY
}

function bgnotify_is_cosmic_wayland {
  [[ -n "${WAYLAND_DISPLAY:-}" ]] && [[ "${XDG_CURRENT_DESKTOP:-}" == *COSMIC* ]]
}

function bgnotify_is_zellij_pane_active {
  [[ -n "${ZELLIJ:-}" && -n "${ZELLIJ_PANE_ID:-}" ]] || return 0
  (( ${+commands[zellij]} && ${+commands[python3]} )) || return 0

  local my_pane="${ZELLIJ_PANE_ID#terminal_}"
  local tabs_json panes_json
  tabs_json="$(zellij action list-tabs -s -j 2>/dev/null)" || return 0
  panes_json="$(zellij action list-panes -t -s -j 2>/dev/null)" || return 0

  ZELLIJ_MY_PANE="$my_pane" ZELLIJ_TABS_JSON="$tabs_json" ZELLIJ_PANES_JSON="$panes_json" python3 - <<'PY' 2>/dev/null
import json, os, sys

try:
    my_pane = int(os.environ["ZELLIJ_MY_PANE"])
    tabs = json.loads(os.environ["ZELLIJ_TABS_JSON"])
    panes = json.loads(os.environ["ZELLIJ_PANES_JSON"])
except (ValueError, json.JSONDecodeError):
    sys.exit(0)

active_tab_id = next((t.get("tab_id") for t in tabs if t.get("active")), None)
if active_tab_id is None:
    sys.exit(0)

for p in panes:
    if (
        not p.get("is_plugin")
        and p.get("tab_id") == active_tab_id
        and p.get("id") == my_pane
        and p.get("is_focused")
        and not p.get("is_suppressed")
    ):
        sys.exit(0)
sys.exit(1)
PY
}

function bgnotify_is_active {
  local window_active=0

  if bgnotify_is_cosmic_wayland; then
    local info active_id active_app active_title
    info="$(bgnotify_find_cosmic_window)"
    if [[ -n "$info" ]]; then
      IFS=$'\t' read -r active_id active_app active_title <<< "$info"
      if [[ -n "${ZELLIJ_SESSION_NAME:-}" && "${bgnotify_termid:-}" == "zellij:${ZELLIJ_SESSION_NAME}" ]]; then
        [[ "$active_app" == "io.zellij.Zellij" && "$active_title" == "Zellij: ${ZELLIJ_SESSION_NAME}" ]] && window_active=1
      elif [[ -n "${bgnotify_termid:-}" && "$active_id" == "$bgnotify_termid" ]]; then
        window_active=1
      fi
    else
      return 1
    fi
  else
    [[ "$(bgnotify_appid)" == "$bgnotify_termid" ]] && window_active=1
  fi

  (( window_active )) || return 1
  bgnotify_is_zellij_pane_active
}

function bgnotify_appid {
  if (( ${+commands[lsappinfo]} )); then
    lsappinfo info -only bundleid "$(lsappinfo front)" | awk -F= '{print $2}' | tr -d '"' 2>/dev/null
  elif (( ${+commands[osascript]} )); then
    osascript -e "tell application id \"$(bgnotify_programid)\" to get the {id, frontmost, id of front window, visible of front window}" 2>/dev/null
  elif [[ -n "${WAYLAND_DISPLAY:-}" ]] && ([[ -n "${SWAYSOCK:-}" ]] || [[ -n "${I3SOCK:-}" ]]) && (( ${+commands[swaymsg]} )); then # wayland+sway
    local app_id
    app_id="$(bgnotify_find_sway_appid)"
    [[ -n "$app_id" ]] && echo "$app_id" || echo "$EPOCHSECONDS"
  elif [[ -n "${NIRI_SOCKET:-}" ]]; then # niri
    local app_id
    app_id="$(bgnotify_find_niri_appid)"
    [[ -n "$app_id" ]] && echo "$app_id" || echo "$EPOCHSECONDS"
  elif bgnotify_is_cosmic_wayland; then # COSMIC Wayland (native + XWayland)
    local info active_id
    if [[ -n "${ZELLIJ_SESSION_NAME:-}" ]]; then
      info="$(bgnotify_find_cosmic_window --find-zellij "$ZELLIJ_SESSION_NAME")"
    else
      info="$(bgnotify_find_cosmic_window)"
    fi
    active_id="${info%%$'\t'*}"
    [[ -n "$active_id" ]] && echo "$active_id" || echo "$EPOCHSECONDS"
  elif [[ -n "${DISPLAY:-}" ]] && (( ${+commands[xprop]} )); then # X11 / XWayland (ignore 0x0)
    local wid
    wid="$(xprop -root _NET_ACTIVE_WINDOW 2>/dev/null | cut -d' ' -f5)"
    [[ -n "$wid" && "$wid" != "0x0" ]] && echo "$wid" || echo "$EPOCHSECONDS"
  else
    echo "$EPOCHSECONDS"
  fi
}

function bgnotify_find_sway_appid {
  if (( ${+commands[jq]} )); then
    swaymsg -t get_tree | jq '.. | select(.type?) | select(.focused==true) | {app_id, id} | join(",")'
  else
    swaymsg -t get_tree | awk '
      BEGIN { Id = ""; Appid = ""; FocusNesting = -1; Nesting = 0 }
      {
        if ($0 ~ /.*{$/) Nesting++
        if ($0 ~ /^[[:blank:]]*}.*/) { Nesting--; if (FocusNesting > 0 && Nesting < FocusNesting) exit 0 }
        if ($0 ~ /^[[:blank:]]*"id": [0-9]*,?$/)    { sub(/^[[:blank:]]*"id": /, "");      sub(/,$/,  ""); Id = $0 }
        if ($0 ~ /^[[:blank:]]*"app_id": ".*",?$/)  { sub(/^[[:blank:]]*"app_id": "/, ""); sub(/",$/, ""); Appid = $0 }
        if ($0 ~ /^[[:blank:]]*"focused": true,?$/) { FocusNesting = Nesting }
      }
      END {
        if (Appid != "" && Id != "" && FocusNesting != -1) print Appid "," Id
        else print ""
      }'
  fi
}

function bgnotify_find_niri_appid {
  if (( ${+commands[jq]} )); then
    niri msg -j windows | jq '.[] | select(.is_focused) | {app_id, id} | join(",")'
  fi
}

function bgnotify_programid {
  case "${TERM_PROGRAM:-}" in
    iTerm.app) echo 'com.googlecode.iterm2' ;;
    Apple_Terminal) echo 'com.apple.terminal' ;;
    ghostty) echo 'com.mitchellh.ghostty' ;;
  esac
}

function bgnotify {
  local title="$1"
  local message="$2"
  local icon="$3"
  if (( ${+commands[terminal-notifier]} )); then # macOS
    local term_id
    term_id="$(bgnotify_programid)"
    terminal-notifier -message "$message" -title "$title" ${=icon:+-appIcon "$icon"} ${=term_id:+-activate "$term_id"} ${=bgnotify_extraargs:-} &>/dev/null
  elif (( ${+commands[growlnotify]} )); then # macOS growl
    growlnotify -m "$title" "$message" ${=bgnotify_extraargs:-}
  elif (( ${+commands[notify-send]} )); then
    notify-send "$title" "$message" ${=icon:+--icon "$icon"} ${=bgnotify_extraargs:-}
  elif (( ${+commands[kdialog]} )); then # KDE
    kdialog --title "$title" --passivepopup "$message" 5 ${=bgnotify_extraargs:-}
  elif (( ${+commands[notifu]} )); then # cygwin
    notifu /m "$message" /p "$title" ${=icon:+/i "$icon"} ${=bgnotify_extraargs:-}
  fi
}

## Defaults

# enable bell sound (uses bin/bell when present, else '\a')
bgnotify_bell=${bgnotify_bell:-true}

# notify if command took longer than 5s by default
bgnotify_threshold=${bgnotify_threshold:-5}

# cache starting window id (COSMIC Zellij windows also match by session title)
bgnotify_termid="$(bgnotify_appid)"
