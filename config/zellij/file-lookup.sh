#!/usr/bin/env bash
# Zellij port of config/kitty/popup_file_lookup.sh
# Runs as an invisible background job (Run keybind with `background true`,
# key: Ctrl /). Opens the zellij:strider filepicker popup; the picked file is
# "@"-mentioned into the pane where Ctrl / was pressed.
#
# ZELLIJ_ORIGIN_PANE_ID (terminal_N) names that pane; the job's cwd is
# inherited from it (zellij-server pty.rs run_in_background).

PARENT_ID="${ZELLIJ_ORIGIN_PANE_ID:-}"
[ -z "$PARENT_ID" ] && exit 1  # not run from a Run keybind — nowhere to send

sel=$(zellij pipe --plugin zellij:strider --name filepicker)
[ -z "$sel" ] && exit 0

GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || echo "$PWD")
relative_path="${sel#$GIT_ROOT/}"

zellij action write-chars --pane-id "$PARENT_ID" "@$relative_path"
