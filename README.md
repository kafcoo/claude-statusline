# claude-statusline

🇨🇿 [Česky](#česky) · 🇬🇧 [English](#english)

```
Sonnet 5.5 | LifeOS | ctx ━━━━━━━━━━ 13% 132k/1.0M | 5h ━━━━┃━━━━━ 77% left ↻ 22:50 | week ━━━━━━┃━━━ 84% left ↻ Dec 21 | $0.65
```

---

## Česky

Jednoduchý stavový řádek pro Claude Code v terminálu. Ukazuje model, aktuální složku, zaplnění kontextu, 5hodinový a týdenní limit plánu (s časem resetu) a cenu session. Kontext a limity jsou jako malé lišty: oranžová je výplň, šedá dráha a modrá značka `┃` je „teď“ (kolik času z okna ještě zbývá). Jeden bash skript, ke spuštění stačí `python3`, žádné další závislosti.

Je to samostatná věc a nesouvisí s modem [limit-bar](https://github.com/kafcoo/claude-limit-bar). Nainstalovat můžeš jedno, druhé, nebo obojí.

### Instalace

1. Stáhni skript:

```bash
curl -fsSL https://raw.githubusercontent.com/kafcoo/claude-statusline/main/statusline.sh -o ~/.claude/statusline.sh
```

2. Přidej do `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline.sh"
  }
}
```

Pokud už `settings.json` máš, přidej jen blok `statusLine` k ostatním klíčům. Restartuj Claude Code.

### Poznámky

- Limity (`5h`, `week`) se zobrazí jen tehdy, když je Claude Code posílá. U účtů bez nich se vynechají.
- Cena se zobrazí, pokud ji Claude Code ve vstupu uvede.
- Skript nic nezapisuje na disk, jen čte vstup a vypisuje jeden řádek.

### Licence

MIT, viz [LICENSE](LICENSE).

---

## English

A simple status line for Claude Code in the terminal. It shows the model, current folder, context window usage, the 5-hour and weekly plan limits (with reset time) and the session cost. Context and limits are small bars: orange is the fill, grey the track, and the blue `┃` marker is "now" (how much of the window's time is left). One bash script; it only needs `python3`, no other dependencies.

It is independent of the [limit-bar](https://github.com/kafcoo/claude-limit-bar) mod. Install either, or both.

### Install

1. Download the script:

```bash
curl -fsSL https://raw.githubusercontent.com/kafcoo/claude-statusline/main/statusline.sh -o ~/.claude/statusline.sh
```

2. Add this to `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash ~/.claude/statusline.sh"
  }
}
```

If you already have a `settings.json`, add only the `statusLine` block next to your other keys. Restart Claude Code.

### Notes

- The limits (`5h`, `week`) are shown only when Claude Code provides them; they are left out for accounts without them.
- The cost is shown when Claude Code includes it in its input.
- The script writes nothing to disk; it reads the input and prints one line.

### License

MIT, see [LICENSE](LICENSE).
