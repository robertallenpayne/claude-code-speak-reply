#!/bin/bash
# Installs speak-reply.sh into ~/.claude/hooks/ and prints the Stop-hook block
# to add to ~/.claude/settings.json.
set -e

HOOKS="$HOME/.claude/hooks"
SRC="$(cd "$(dirname "$0")" && pwd)/speak-reply.sh"

mkdir -p "$HOOKS"
cp "$SRC" "$HOOKS/speak-reply.sh"
chmod +x "$HOOKS/speak-reply.sh"
echo "✓ Installed $HOOKS/speak-reply.sh"
echo

command -v jq  >/dev/null || echo "⚠  jq not found — install it with:  brew install jq"
command -v say >/dev/null || echo "⚠  'say' not found — this tool needs macOS."

cat <<'JSON'
Add this Stop hook to ~/.claude/settings.json.
If you already have a "Stop" array, drop this object alongside your existing entries:

  "Stop": [
    {
      "hooks": [
        { "type": "command", "command": "bash ~/.claude/hooks/speak-reply.sh" }
      ]
    }
  ]

JSON
echo "Then open /hooks in Claude Code once (or restart it) to load the hook."
