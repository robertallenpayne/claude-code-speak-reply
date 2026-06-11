# claude-code-speak-reply

Read [Claude Code](https://claude.com/claude-code)'s replies aloud on macOS — automatically, in your system voice, the moment Claude finishes answering. Only the prose Claude writes to *you* is spoken; bash commands and file edits are skipped.

It's a single Claude Code **Stop hook**. No browser, no API key, no extension — just the built-in macOS `say` command and `jq`.

## Why

If you retain better by reading along while you listen, you've probably been copying long replies into a file and running `say -f` by hand. This does that for you, every turn, automatically. Existing voice extensions tend to want an OpenAI key and a browser session pointed at a local port; this is ~50 lines of shell that lean on tools your Mac already has.

## What it does

- Speaks the **final** message of each turn, in your system voice.
- **Skips tool calls** — bash commands and file edits live in separate transcript blocks and are never read aloud.
- **Light markdown cleanup** so it reads naturally (no "asterisk asterisk", no spoken URLs, no code blocks).
- **Interrupts itself** — a new reply stops the previous one, so audio never piles up.
- **Self-capping log** of what was spoken, for easy troubleshooting.

## Requirements

- macOS (for the `say` command)
- [`jq`](https://jqlang.github.io/jq/) — `brew install jq`
- Claude Code

## Install

### The quick way

```
git clone https://github.com/robertallenpayne/claude-code-speak-reply.git
cd claude-code-speak-reply
./install.sh
```

`install.sh` copies the script into `~/.claude/hooks/` and prints the hook block to add to your settings.

### By hand

1. Copy `speak-reply.sh` to `~/.claude/hooks/speak-reply.sh` and make it executable (`chmod +x`).
2. Add a `Stop` hook to `~/.claude/settings.json`. If you already have a `"Stop"` array, add this object **alongside** your existing entries — don't replace them:

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          { "type": "command", "command": "bash ~/.claude/hooks/speak-reply.sh" }
        ]
      }
    ]
  }
}
```

3. Open `/hooks` in Claude Code once (or restart it) so the new hook loads.

> If `~` doesn't expand for you, use the full path, e.g. `bash /Users/you/.claude/hooks/speak-reply.sh`.

## Speaking your prompts, too

This handles the *output* half. For the *input* half — talking to Claude instead of typing — you don't need anything extra: macOS **Dictation** (System Settings → Keyboard → Dictation) types straight into the Claude Code input box. Free, on-device, no key.

## Configuration

Four knobs at the top of `speak-reply.sh`:

| Knob | Default | Meaning |
|---|---|---|
| `RATE` | `225` | Words per minute. |
| `MIN_CHARS` | `15` | Replies shorter than this aren't spoken (mutes "Done." style acks). |
| `VOICE` | `""` | Empty = your system default voice. Set a name like `"Samantha"`. List voices with `say -v ?`. |
| `DELAY` | `2` | Seconds to wait before reading the transcript. See below. |

## Design note: why the 2-second delay

When the Stop hook fires, Claude's **final** message hasn't always finished being written to the session transcript yet. Read it too eagerly and you get the *previous* block — you'll hear the second-to-last paragraph, or last turn's reply, instead of the real ending.

So the hook waits `DELAY` seconds (doing the waiting off-thread, so your turn never stalls), then reads. Two seconds is comfortably enough in practice. If you ever hear the wrong message, increase `DELAY`. The log (below) records exactly what was spoken, so it's easy to confirm.

## Troubleshooting

Each spoken reply appends one line to `~/.claude/hooks/speak-reply.log`:

```
2026-06-11 14:52:12 | 1355 chars | It's wired and live. Here's the nice part: this very reply is...
```

Timestamp, length, and the first 80 characters so you can tell which message it was. The file trims itself to the last 200 entries, so it stays a few kilobytes forever.

## Known limitation

It reads the last assistant message. In the rare case where Claude writes a long explanation, runs one more tool, then closes with a one-liner, you'll only hear the one-liner — the rest is still on screen.

## Uninstall

- Remove the `Stop` hook entry from `~/.claude/settings.json`.
- Delete `~/.claude/hooks/speak-reply.sh` and `~/.claude/hooks/speak-reply.log`.

## License

MIT © 2026 Rob Payne
