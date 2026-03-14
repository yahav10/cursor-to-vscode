# cursor-to-vscode

> One-command migration from [Cursor IDE](https://cursor.sh) to [Visual Studio Code](https://code.visualstudio.com) on macOS.

Cursor is a fantastic AI-powered editor, but if you're switching back to VS Code, recreating your entire setup by hand is a pain. This script automates the whole thing — settings, keybindings, snippets, and extensions — in under a minute.

---

## What it migrates

| Item | Details |
|---|---|
| **Settings** | Copies `settings.json` and automatically removes Cursor-specific keys so VS Code doesn't get confused |
| **Keybindings** | Copies `keybindings.json` as-is (fully compatible between the two editors) |
| **Snippets** | Copies all custom code snippet files |
| **Extensions** | Reads your full Cursor extension list and installs each one into VS Code via the `code` CLI |

Any existing VS Code config files are backed up as `.bak` before being overwritten, so you can always roll back.

> **Note:** Cursor-specific AI features (inline chat, Tab completion, etc.) are not part of VS Code and won't carry over. Consider [GitHub Copilot](https://github.com/features/copilot) or [Continue.dev](https://continue.dev) as alternatives.

---

## Requirements

- macOS
- [Cursor](https://cursor.sh) — installed and launched at least once
- [Visual Studio Code](https://code.visualstudio.com) — installed and launched at least once
- Python 3 — pre-installed on all modern Macs
- Both CLIs registered in your PATH (see [Setup](#setup) below)

---

## Setup

Before running the script, make sure both editor CLIs are available in your terminal.

**Register the Cursor CLI**
1. Open Cursor
2. Press `Cmd+Shift+P`
3. Type and select: `Install 'cursor' command in PATH`

**Register the VS Code CLI**
1. Open VS Code
2. Press `Cmd+Shift+P`
3. Type and select: `Install 'code' command in PATH`

You only need to do this once. You can verify it worked by running:

```bash
cursor --version
code --version
```

---

## Usage

**Option 1 — Run directly from the web (no download needed)**

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/YOUR_USERNAME/cursor-to-vscode/main/cursor_to_vscode.sh)
```

**Option 2 — Clone and run**

```bash
git clone https://github.com/YOUR_USERNAME/cursor-to-vscode.git
cd cursor-to-vscode
bash cursor_to_vscode.sh
```

**Option 3 — Download and run**

```bash
curl -O https://raw.githubusercontent.com/YOUR_USERNAME/cursor-to-vscode/main/cursor_to_vscode.sh
bash cursor_to_vscode.sh
```

---

## Example output

```
╔══════════════════════════════════════════════════╗
║     Cursor → VS Code Migration  •  macOS         ║
╚══════════════════════════════════════════════════╝

Checking prerequisites...

      ✔  Cursor config  →  /Users/you/Library/Application Support/Cursor/User
      ✔  VS Code config →  /Users/you/Library/Application Support/Code/User

[1/4] Copying settings.json
      →  Existing VS Code settings backed up → settings.json.bak
      ✔  settings.json copied (4 Cursor-specific key(s) stripped)

[2/4] Copying keybindings.json
      ✔  keybindings.json copied

[3/4] Copying code snippets
      ✔  3 snippet file(s) copied

[4/4] Re-installing extensions into VS Code

      →  Found 12 extension(s) in Cursor.

      esbenp.prettier-vscode                         ✔ installed
      dbaeumer.vscode-eslint                         ✔ installed
      eamodio.gitlens                                ✔ installed
      ...

╔══════════════════════════════════════════════════╗
║                   Summary                        ║
╚══════════════════════════════════════════════════╝

  Config files
    ✔ Successes    3
    ⚠ Warnings     1

  Extensions
    ✔ Installed    12 / 12

  Migration complete! Open VS Code and enjoy your familiar setup.

  Backups saved as *.bak in:
  /Users/you/Library/Application Support/Code/User
```

---

## How it handles edge cases

**Malformed `settings.json`** — If your Cursor settings file has a JSON syntax error (e.g. a trailing comma), the script detects this, copies the file as-is, and warns you. VS Code will still load it; you can fix the syntax error manually afterwards using the built-in JSON editor.

**Missing CLIs** — If `cursor` or `code` aren't in your PATH, the script skips the extension step and prints exact instructions for fixing it. Re-run the script afterwards — it's safe to run multiple times.

**Existing VS Code config** — Any files that would be overwritten are backed up with a `.bak` extension first. To restore them:

```bash
cp ~/Library/Application\ Support/Code/User/settings.json.bak \
   ~/Library/Application\ Support/Code/User/settings.json
```

---

## What is NOT migrated

- Cursor AI settings and API keys
- Cursor chat history
- VS Code profiles (these can be exported/imported manually via `File → Preferences → Profiles`)
- Workspace-specific `.vscode/` folders (these live inside your projects and don't need migration)

---

## Contributing

Pull requests are welcome. If the script doesn't work for your setup, please open an issue with:
- Your macOS version (`sw_vers`)
- Your Cursor version
- The full terminal output of the script

---

## License

MIT
