#!/bin/bash
# claude-code-speak-reply — read Claude Code's replies aloud with macOS `say`.
#
# A Claude Code "Stop" hook. When Claude finishes a turn this reads the hook
# JSON on stdin, waits a beat for the final assistant message to flush to the
# transcript, pulls its text, lightly de-markdowns it, and speaks it. Tool
# calls (bash/edits) live in separate transcript blocks and are never spoken.
#
# Requirements: macOS (`say`) and `jq`.   License: MIT.
# https://github.com/robertallenpayne/claude-code-speak-reply
#
# --- Tweak these ---
RATE=225        # words per minute
MIN_CHARS=15    # skip trivially short replies (e.g. "Done.")
VOICE=""        # "" = system default voice. e.g. VOICE="Samantha" (list: say -v ?)
DELAY=2         # seconds to let the final message reach disk before reading
# -------------------

input=$(cat)
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0

# Everything below runs detached (so the turn never waits on us) and after a
# short delay (so the final assistant message is on disk before we read it).
(
  sleep "$DELAY"

  # Text of the LAST assistant message that contains prose (skips tool-only
  # messages; joins multiple text blocks within that message).
  reply=$(jq -rs '
    [ .[] | select(.type=="assistant") | .message.content // []
            | select(any(.[]; .type=="text")) ]
    | (last // [])
    | [ .[] | select(.type=="text") | .text ] | join("\n")
  ' "$transcript" 2>/dev/null)
  [ -n "$reply" ] || exit 0

  # Light de-markdown so it reads naturally, not "asterisk asterisk".
  spoken=$(printf '%s' "$reply" | sed -E \
    -e '/^[[:space:]]*```/,/^[[:space:]]*```/d' \
    -e 's/\[\^[^]]+\]//g' \
    -e 's/\[([^]]+)\]\([^)]+\)/\1/g' \
    -e 's/`([^`]*)`/\1/g' \
    -e 's/`//g' \
    -e 's/\*+//g' \
    -e 's/^#+[[:space:]]*//' \
    -e 's/^>[[:space:]]*//' \
    -e 's/^[[:space:]]*[-+][[:space:]]+//' \
    -e 's/^[[:space:]]*-{3,}[[:space:]]*$//' \
    -e 's/\|/, /g')
  [ "${#spoken}" -ge "$MIN_CHARS" ] || exit 0

  # Diagnostic log — one line per reply, self-capped so it never grows unbounded.
  LOG="$HOME/.claude/hooks/speak-reply.log"
  printf '%s | %4s chars | %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${#spoken}" \
    "$(printf '%s' "$spoken" | tr '\n' ' ' | cut -c1-80)" >> "$LOG" 2>/dev/null
  tail -n 200 "$LOG" > "$LOG.$$" 2>/dev/null && mv "$LOG.$$" "$LOG" 2>/dev/null

  # Interrupt any reply still being read, then speak this one.
  killall say 2>/dev/null
  if [ -n "$VOICE" ]; then
    say -r "$RATE" -v "$VOICE" "$spoken"
  else
    say -r "$RATE" "$spoken"
  fi
) </dev/null >/dev/null 2>&1 &
disown 2>/dev/null
exit 0
