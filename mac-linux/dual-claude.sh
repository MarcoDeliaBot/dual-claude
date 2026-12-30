#!/usr/bin/env bash
# Dual Claude for macOS and Linux: a second (third, ...) Claude desktop app with
# its own account, and the shared board. Experimental: see the README.
#
#   ./dual-claude.sh add 2 ["Claude Work"]   set up account 2 with its launcher
#   ./dual-claude.sh open 2                  open it
#   ./dual-claude.sh list                    show the accounts
#   ./dual-claude.sh remove 2 [--data]       remove the launcher (and its data)
#   ./dual-claude.sh board on [folder]       shared board, also for other AIs
#   ./dual-claude.sh board off               turn it off; the notes stay
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
base="$HOME/ClaudeProfiles"
marker='# made by dual-claude'

die() { echo "$*" >&2; exit 1; }
is_mac() { [ "$(uname -s)" = Darwin ]; }
check_number() { [[ "${1:-}" =~ ^[2-9]$ ]] || die 'Give a number from 2 to 9. Number 1 is your main Claude app.'; }
name_of() { if [ -f "$base/claude-$1.name" ]; then cat "$base/claude-$1.name"; else echo "Claude $1"; fi; }

mac_app() {
  local a
  for a in "${CLAUDE_APP:-}" /Applications/Claude.app "$HOME/Applications/Claude.app"; do
    if [ -n "$a" ] && [ -d "$a" ]; then echo "$a"; return; fi
  done
  die 'Claude.app was not found in Applications.'
}
linux_app() {
  local a
  for a in "${CLAUDE_APP:-}" claude-desktop /usr/bin/claude-desktop /opt/Claude/claude-desktop; do
    if [ -n "$a" ] && command -v "$a" >/dev/null 2>&1; then command -v "$a"; return; fi
  done
  die 'claude-desktop was not found. Install the Claude desktop app first.'
}

open_profile() {
  check_number "${1:-}"
  local dir="$base/claude-$1" name app
  [ -d "$dir" ] || die "Claude $1 is not set up. Run: $0 add $1"
  name="$(name_of "$1")"
  if is_mac; then
    app="$(mac_app)"
    # -n: a new instance next to the one that is open.
    open -n -a "$app" --env "DUAL_CLAUDE_PROFILE=$name" --args "--user-data-dir=$dir"
  else
    app="$(linux_app)"
    DUAL_CLAUDE_PROFILE="$name" nohup "$app" "--user-data-dir=$dir" >/dev/null 2>&1 &
  fi
}

launcher_of() {
  if is_mac; then echo "$HOME/Applications/$(name_of "$1").app"
  else echo "${XDG_DATA_HOME:-$HOME/.local/share}/applications/dual-claude-$1.desktop"; fi
}

add_profile() {
  check_number "${1:-}"
  local n="$1" name="${2:-Claude $1}" launcher
  [[ "$name" =~ ^[^/\\\"\'\`\$%:]+$ ]] || die 'The name contains a character that is not allowed.'
  if is_mac; then mac_app >/dev/null; else linux_app >/dev/null; fi
  mkdir -p "$base/claude-$n" "$base/app"
  # A new name replaces the launcher with the old one.
  if [ -f "$base/claude-$n.name" ] && [ "$(name_of "$n")" != "$name" ]; then remove_launcher "$n"; fi
  printf '%s' "$name" > "$base/claude-$n.name"
  [ "$here" = "$base/app" ] || cp "$here/dual-claude.sh" "$base/app/"
  launcher="$(launcher_of "$n")"
  mkdir -p "$(dirname "$launcher")"
  if is_mac; then
    rm -rf "$launcher"
    mkdir -p "$launcher/Contents/MacOS" "$launcher/Contents/Resources"
    cat > "$launcher/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>run</string>
<key>CFBundleIdentifier</key><string>io.github.marcodeliabot.dual-claude.$n</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleIconFile</key><string>icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
    printf '#!/bin/bash\n%s\nexec /bin/bash "%s" open %s\n' "$marker" "$base/app/dual-claude.sh" "$n" > "$launcher/Contents/MacOS/run"
    chmod +x "$launcher/Contents/MacOS/run"
    local icon
    icon="$(find "$(mac_app)/Contents/Resources" -maxdepth 1 -name '*.icns' 2>/dev/null | head -1 || true)"
    if [ -n "$icon" ]; then cp "$icon" "$launcher/Contents/Resources/icon.icns"; fi
  else
    cat > "$launcher" <<DESKTOP
[Desktop Entry]
$marker
Type=Application
Name=$name
Comment=Claude desktop, account $n
Exec=/usr/bin/env bash "$base/app/dual-claude.sh" open $n
Icon=claude-desktop
Terminal=false
Categories=Utility;
DESKTOP
  fi
  echo "Done: $name ($launcher)"
  echo "Data folder: $base/claude-$n"
  echo 'First sign-in: quit the other Claude windows first, so that the browser gives the sign-in back to this one.'
}

remove_launcher() {
  local l; l="$(launcher_of "$1")"
  # Only a launcher made here.
  if is_mac; then if grep -qs "$marker" "$l/Contents/MacOS/run"; then rm -rf "$l"; fi
  elif grep -qs "$marker" "$l"; then rm -f "$l"; fi
}

# The app keeps this lock while it is open. The search leaves the home folder
# out: with accented letters in it, pgrep can miss it.
running() { [ -L "$base/claude-$1/SingletonLock" ] || pgrep -f "ClaudeProfiles/claude-$1( |\$)" >/dev/null 2>&1; }

remove_profile() {
  check_number "${1:-}"
  if [ "${2:-}" = --data ]; then
    command -v pgrep >/dev/null || die 'pgrep is missing, so an open account cannot be recognised. Nothing was deleted.'
    if running "$1"; then die "Close $(name_of "$1") first."; fi
  fi
  remove_launcher "$1"
  if [ "${2:-}" = --data ]; then rm -rf "$base/claude-$1"; else echo "The data stays in $base/claude-$1"; fi
  rm -f "$base/claude-$1.name"
  echo "Removed: Claude $1"
}

list_profiles() {
  local n
  for n in 2 3 4 5 6 7 8 9; do
    if [ -f "$base/claude-$n.name" ]; then echo "$n  $(name_of "$n")$(if running "$n"; then echo '  (open)'; fi)"; fi
  done
}

board() {
  local dir="${2:-$base/board}" file text d pc=''
  case "${1:-}" in
    on)
      [ -z "${2:-}" ] || mkdir -p "$dir"
      dir="$(mkdir -p "$dir" && cd "$dir" && pwd)"
      mkdir -p "$dir/todo" "$dir/taken" "$dir/done"
      file="$here/../board/SKILL.md"
      [ -f "$file" ] || die 'board/SKILL.md was not found: run this from the downloaded folder.'
      if [ -n "${2:-}" ]; then
        pc="- **Other PCs may use this board too.** Add the name of the PC to yours, for example \`Claude 1 on LAPTOP\`."$'\n'
      fi
      text="$(cat "$file"; printf x)"; text="${text%x}"
      text="${text//'{{BOARD}}'/$dir}"
      text="${text//'{{PC}}'/$pc}"
      for d in "$HOME/.claude/skills/dual-claude-board" "$HOME/.agents/skills/dual-claude-board"; do
        mkdir -p "$d"; printf '%s' "$text" > "$d/SKILL.md"
      done
      printf '%s' "$text" | awk 'f; /^---$/ && ++c == 2 { f = 1 }' > "$dir/README.md"
      echo "Board: $dir"
      echo 'Claude Code, and other AIs that read ~/.agents/skills, can use it now. What an AI reads goes to the company that runs it.' ;;
    off)
      rm -rf "$HOME/.claude/skills/dual-claude-board" "$HOME/.agents/skills/dual-claude-board"
      echo 'Board off. The notes stay where they are.' ;;
    *) die "Use: $0 board on [folder]   or   $0 board off" ;;
  esac
}

case "${1:-}" in
  add) shift; add_profile "$@" ;;
  open) shift; open_profile "$@" ;;
  remove) shift; remove_profile "$@" ;;
  list) list_profiles ;;
  board) shift; board "$@" ;;
  *) sed -n '2,12s/^# \{0,1\}//p' "${BASH_SOURCE[0]}" ;;
esac
