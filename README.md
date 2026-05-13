# Custom Claude Code Status Line - The Terrarium

A custom status line script for [Claude Code](https://claude.ai/code) that adds a mood to your Claude Code status line based on context usage and project state - no tokens used, it's just a shell script. Built for use inside an [Obsidian](https://obsidian.md) vault managed with Claude Code - but with a few tweaks the idea can be easily adapted to any dev project.

![Screenshot](assets/screenshot-3.png)
![Screenshot](assets/screenshot-5.png)
![Screenshot](assets/screenshot-4.png)
![Screenshot](assets/screenshot-2.png)
![Screenshot](assets/screenshot-1.png)

## The Idea

I wanted to do something fun with the Claude Code status line. Most status bars just show numbers. This one shows a mood: an ASCII face, a quip, and a small terrarium where symbols reflect your project's state.

The script reads context window usage and a few signals from the vault - git status, notes that need attention - and picks a matching face + quip. Low context = happy Claude. 90% full at 2am with 600 uncommitted files = Claude is not happy.

## What It Looks Like

A fresh session with a clean repo:

```
(•‿•) I could do this all day
_-,~._-~._~-,._~-._-,.~_-._-~_,~-._~-._-,.~_-~._-
```

A late-night session at 76% context with 94 uncommitted files and a full brain dump:

```
(°_°) I can feel myself getting dumber
_♣-♣.✿~♣△_o♣✿~△♣_o✿△♣~✿o△♣.✿△~♣△o✿~♣△
```

In a real terminal: line 1 is colored red (context ≥ 80%), the weeds are red, flowers are red - everything looks like what it is.

Line 1: An ASCII face + a context-aware quip, colored green/yellow/red based on context usage.
Line 2: The terrarium - a randomized grass field with colored symbols representing vault health.

## Terrarium Legend

| Symbol | Name | What it tracks |
|--------|------|----------------|
| `♣` | Weeds | Uncommitted git changes |
| `✿` | Flowers | Brain dump items (a quick-capture markdown file) |
| `△` | Mountains | Weighted open tasks in `TASKS.md` - score based on priority |
| `o` | Eggs | Notes tagged `#inbox` - recently created notes that haven't been sorted or properly reviewed |

Each symbol type appears 0-6 times depending on severity, and is independently colored:
- **Green** - all good, low count
- **Yellow** - moderate, worth attention
- **Red** - high count, needs action

The grass is dimmed green ASCII characters (`_-.,~;':`) randomly generated each refresh, so the terrarium looks different every time.

## Mood System

Claude's face and quip are picked from a dynamic pool based on multiple signals:

- **Context usage** - the primary mood driver, split into 11 percentage tiers. The line 1 color follows a simpler 3-level scale: green below 50%, yellow 50-79%, red 80%+.
- **Time of day** - 7 buckets: `late_night` (1-5h), `early_morning` (5-9h), `morning` (9-12h), `lunch` (12-14h), `afternoon` (14-18h), `evening` (18-22h), `night` (22-1h)
- **Day of week** - Friday wind-down vibes, Monday fresh starts, weekend surprise
- **Git dirty count** - the more uncommitted files, the more Claude nags
- **Brain dump size** - a full capture inbox triggers triage suggestions
- **Weighted task score** - open tasks in `TASKS.md` scored by priority (⏫=8, 🔼=6, none=4, 🔽=2, ⏬=1)
- **Inbox tag count** - vault organization health

Each quip has a matching ASCII face.

### Multi-Variable Combos

The script also has **combos** that react to 2-3 signals at once. A late-night session with a messy repo gets a different quip than just "it's late" or just "git is messy". Tone scales with context usage - lighter at low %, more dramatic at high %.

With all combos active, there are hundreds of possible outputs.

## Make It Yours

The whole point is to make your Claude feel like *your* Claude:

- **Swap signals**: Don't use Obsidian? Replace brain dump/tag counts with whatever matters in your project - test coverage, open PRs, Docker container count, whatever
- **Add symbols**: Define a new count, classify it into mood tiers, pick a symbol, assign positions in the terrarium
- **Change thresholds**: Each indicator has its own severity scale - adjust to match your workflow
- **Add quips**: Each context tier has a base pool + conditional combos. Add your own `LINES+=("FACE|quip")` entries
- **Change grass**: The `GRASS_CHARS` array controls the terrarium texture - add or remove characters to taste (WARNING: avoid backticks, they break bash)

## Thresholds

### Git - Uncommited files (♣ weeds)
This vault uses git as a backup mechanism, not for code collaboration. Uncommitted files accumulate naturally as notes are edited throughout the day - that's normal and fine. The weeds are there as a gentle reminder, not an alarm. They only become a real signal at high counts, when it's been a while since the last commit.

| Level      | Files   | Color  | Symbols |
| ---------- | ------- | ------ | ------- |
| clean      | 0-5     |        | 0       |
| some       | 6-30    | green  | 2       |
| messy      | 31-100  | yellow | 3       |
| chaos      | 101-400 | red    | 4       |
| apocalypse | 401+    | red    | 6       |

### Brain Dump - lines of content in brain dump (✿ flowers)
| Level       | Items | Color  | Symbols |
| ----------- | ----- | ------ | ------- |
| empty       | 0     |        | 0       |
| light       | 1-5   | green  | 2       |
| some        | 6-15  | yellow | 3       |
| full        | 16-30 | red    | 4       |
| overflowing | 31+   | red    | 6       |

### Tasks - weighted score from `TASKS.md` (△ mountains)
This is a backlog, so high scores are expected and fine. The weighting is intentional: urgent tasks push the score up fast, while low-priority and someday items barely move it. The mountains only get alarming when important things are piling up - not just because the backlog is long.

Scoring: ⏫ = 8 · 🔼 = 6 · (none) = 4 · 🔽 = 2 · ⏬ = 1

| Level  | Score   | Color  | Symbols |
| ------ | ------- | ------ | ------- |
| done   | 0       |        | 0       |
| light  | 1-50    | green  | 2       |
| some   | 51-100  | yellow | 3       |
| busy   | 101-150 | red    | 4       |
| buried | 151+    | red    | 6       |

### Inbox - notes tagged `#inbox` (o eggs)
| Level       | Notes | Color  | Symbols |
| ----------- | ----- | ------ | ------- |
| empty       | 0     |        | 0       |
| light       | 1-5   | green  | 2       |
| some        | 6-10  | yellow | 3       |
| full        | 11-15 | red    | 4       |
| overflowing | 16+   | red    | 6       |

## Setup

1. Place `statusline.sh` somewhere accessible (e.g. `.claude/statusline.sh` in your project)
2. Add to your Claude Code project settings (`.claude/settings.local.json`):

```json
{
  "statusLine": {
    "type": "command",
    "command": ".claude/statusline.sh"
  }
}
```

3. The script expects `jq` to be installed for JSON parsing.
4. Edit the four variables at the top of the script to match your setup:

```bash
USER_NAME="Sam"                        # Your name - used in quips
VAULT_PATH=~/Documents/MyVault         # Path to your project/vault root
BRAIN_DUMP_FILE="Brain Dump.md"        # Quick-capture file to track (relative to VAULT_PATH)
EXCLUDE_DIRS="\.trash|\.claude|templates"  # Dirs to exclude from tag counts (grep -E pattern)
```

## Dependencies

- `jq` - used for JSON parsing. Install via your package manager (`apt install jq`, `brew install jq`, etc.)
- `git` - queried for uncommitted file counts
- [Claude Code](https://claude.ai/code)

## Platform Compatibility

**Linux**: Made and tested in Arch Linux (Omarchy).
**macOS**: Should work, but needs testing.
**Windows**: Not supported. Requires bash and POSIX tools. But WSL should work ?
