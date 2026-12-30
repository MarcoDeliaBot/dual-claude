#!/usr/bin/env bash
# Runs mac-linux/dual-claude.sh against a stand-in for the Claude app.
set -uo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
export HOME="$(mktemp -d)/Jos é"; mkdir -p "$HOME"
log="$HOME/starts.txt"; export FAKE_LOG="$log"
failed=0
check() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; failed=1; fi; }
wait_for() { for _ in $(seq 60); do eval "$1" && return 0; sleep 0.5; done; return 1; }
if [ "$(uname -s)" = Darwin ]; then
  export CLAUDE_APP="$HOME/Applications/Claude.app"; mkdir -p "$CLAUDE_APP/Contents/MacOS" "$CLAUDE_APP/Contents/Resources"
  cat > "$HOME/f.c" <<C
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
int main(int c, char **v) { FILE *f = fopen("$log", "a"); for (int i = 1; i < c; i++) fprintf(f, "%s|", v[i]); fprintf(f, "%s\n", getenv("DUAL_CLAUDE_PROFILE") ? getenv("DUAL_CLAUDE_PROFILE") : ""); fclose(f); sleep(60); return 0; }
C
  cc -o "$CLAUDE_APP/Contents/MacOS/Claude" "$HOME/f.c"; touch "$CLAUDE_APP/Contents/Resources/x.icns"
  printf '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleExecutable</key><string>Claude</string><key>CFBundleIdentifier</key><string>test.claude</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>' > "$CLAUDE_APP/Contents/Info.plist"
  codesign -s - --force "$CLAUDE_APP" 2>/dev/null
  launcher="$HOME/Applications/Claude Work.app"
else
  export CLAUDE_APP="$HOME/claude-desktop"
  printf '#!/usr/bin/env bash\nprintf "%%s|" "$@" >> "$FAKE_LOG"; echo "$DUAL_CLAUDE_PROFILE" >> "$FAKE_LOG"; exec -a "claude $*" sleep 60\n' > "$CLAUDE_APP"; chmod +x "$CLAUDE_APP"
  launcher="$HOME/.local/share/applications/dual-claude-2.desktop"
fi
run() { bash "$repo/mac-linux/dual-claude.sh" "$@"; }
check 'number 1 is refused' '! run add 1 2>/dev/null'
check 'a bad name is refused' '! run add 2 "a/b" 2>/dev/null'
run add 2 'Claude Work'; run add 3
check 'launcher made' '[ -e "$launcher" ]'
check 'both are listed' '[ "$(run list | wc -l)" -eq 2 ]'
run open 2; run open 3
check 'account 2 starts with its own data and name' 'wait_for "grep -qF -- \"--user-data-dir=$HOME/ClaudeProfiles/claude-2|Claude Work\" \"$log\""'
check 'account 3 next to it' 'wait_for "grep -qF -- \"--user-data-dir=$HOME/ClaudeProfiles/claude-3|Claude 3\" \"$log\""'
check 'an open account keeps its data' 'wait_for "run list | grep -q open"; ! run remove 2 --data 2>/dev/null && [ -d "$HOME/ClaudeProfiles/claude-2" ]'
run board on
skill="$HOME/.claude/skills/dual-claude-board/SKILL.md"
check 'board skill' '[ -d "$HOME/ClaudeProfiles/board/todo" ] && grep -qF "$HOME/ClaudeProfiles/board" "$skill" && ! grep -q "{{" "$skill" && cmp -s "$skill" "$HOME/.agents/skills/dual-claude-board/SKILL.md"'
check 'board README has no header' 'head -3 "$HOME/ClaudeProfiles/board/README.md" | grep -q "^# Shared board"'
echo x > "$HOME/ClaudeProfiles/board/todo/n.md"
run board off
check 'board off, notes stay' '[ ! -e "$skill" ] && [ -f "$HOME/ClaudeProfiles/board/todo/n.md" ]'
pkill -f -- '--user-data-dir=.*ClaudeProfiles/claude-' ; sleep 1
run remove 2 --data; run remove 3
check 'removed' '[ ! -e "$launcher" ] && [ ! -d "$HOME/ClaudeProfiles/claude-2" ] && [ -d "$HOME/ClaudeProfiles/claude-3" ] && [ -z "$(run list)" ]'
[ "$failed" = 0 ] && echo 'All passed'
exit "$failed"
