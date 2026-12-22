#!/usr/bin/env bash
# Zellij port of config/kitty/popup_skills_lookup.sh
# Runs in a floating pane (keybind Ctrl k -> s). Picks skills from
# .ai-files/skills and types "Use skills: **name**" into the pane that
# was focused before this float opened.

# === parent detection ===
# ZELLIJ_ORIGIN_PANE_ID (set by the Run keybind, 0.46+) names the pane where
# the key was pressed; its cwd comes from an exact pane-id lookup.
PARENT_ID="${ZELLIJ_ORIGIN_PANE_ID:-}"
[ -z "$PARENT_ID" ] && { echo "Could not detect parent pane"; sleep 2; exit 1; }
PARENT_CWD=$(zellij action list-panes --json --all | jq -r --arg p "$PARENT_ID" '
  .[] | select((.is_plugin | not) and "terminal_\(.id)" == $p) | .pane_cwd')

PROJECT_ROOT=$(git -C "$PARENT_CWD" rev-parse --show-toplevel 2>/dev/null || echo "$PARENT_CWD")
SKILLS_DIR="$PROJECT_ROOT/.ai-files/skills"

# Fall back to the global skills repo when project has none
if [ ! -d "$SKILLS_DIR" ] && [ -d "$HOME/dotfiles/.ai-files/skills" ]; then
  SKILLS_DIR="$HOME/dotfiles/.ai-files/skills"
fi

# Check if skills directory exists — show message in overlay, don't blink
if [ ! -d "$SKILLS_DIR" ]; then
  printf 'No .ai-files/skills directory found in %s\nPress any key to close...' "$PROJECT_ROOT"
  read -r -n 1 -s
  exit 0
fi

# Build list of skills with descriptions
skills_list=""
while IFS= read -r -d '' skill_dir; do
  skill_name=$(basename "$skill_dir")

  # Try to get description from SKILL.md
  skill_md="$skill_dir/SKILL.md"
  description=""
  if [ -f "$skill_md" ]; then
    description=$(awk '/^---$/{if(n==1)exit; n=1;next} n==1 && /^description:/{print substr($0,14); exit}' "$skill_md" 2>/dev/null || echo "")
    # Remove quotes and trim
    description="${description%\"}"
    description="${description#\"}"
  fi

  [ -z "$description" ] && description="See SKILL.md for details"

  # Truncate description if too long
  if [ ${#description} -gt 60 ]; then
    description="${description:0:60}…"
  fi

  # Use tab as delimiter instead of pipe
  skills_list="$skills_list$skill_name\t$description\n"
done < <(find "$SKILLS_DIR" -mindepth 1 -maxdepth 1 -type d -not -name ".*" -print0 2>/dev/null)

[ -z "$skills_list" ] && {
  printf 'No skills found in %s\nPress any key to close...' "$SKILLS_DIR"
  read -r -n 1 -s
  exit 0
}

# Use fzf with multi-selection
selection=$(echo -e "$skills_list" | fzf \
  --prompt="Skills > " \
  --height=80% \
  --border \
  --multi \
  --delimiter=$'\t' \
  --with-nth=1 \
  --preview="echo {2}" \
  --preview-window=down:3:wrap \
  --header="[TAB] multi-select | [ENTER] confirm" \
  --bind='enter:accept')

[ -z "$selection" ] && exit 0

# Extract skill names from selection and format each with ** **
formatted_skills=""
while IFS=$'\t' read -r name _; do
  # Remove fzf selection marker (> ) if present
  clean_name="${name#\> }"
  [ -n "$clean_name" ] && formatted_skills="$formatted_skills**$clean_name**,"
done <<< "$selection"

# Remove trailing comma
formatted_skills="${formatted_skills%,}"

# Type the result into the parent pane
zellij action write-chars --pane-id "$PARENT_ID" "Use skills: $formatted_skills"
