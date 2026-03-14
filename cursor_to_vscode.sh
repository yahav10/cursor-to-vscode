#!/bin/bash
# ============================================================
#  cursor_to_vscode.sh
#  Migrate your Cursor IDE setup to Visual Studio Code (macOS)
#
#  What this script does:
#    1. Copies your settings.json  (strips Cursor-only keys)
#    2. Copies your keybindings.json
#    3. Copies your code snippets
#    4. Re-installs all your Cursor extensions into VS Code
#
#  Requirements:
#    • Cursor installed + launched at least once
#    • VS Code  installed + launched at least once
#    • Both CLIs in PATH (see instructions below if missing)
#
#  Usage:
#    bash cursor_to_vscode.sh
# ============================================================

# ── Colours & formatting ──────────────────────────────────
BOLD='\033[1m'
DIM='\033[2m'
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
RESET='\033[0m'

# ── Counters ──────────────────────────────────────────────
STEPS_TOTAL=4
STEP=0
OK=0
WARN=0
FAIL=0
EXT_INSTALLED=0
EXT_FAILED=0
EXT_TOTAL=0

# ── Helpers ───────────────────────────────────────────────
header() {
  echo ""
  echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════╗${RESET}"
  echo -e "${BOLD}${CYAN}║     Cursor → VS Code Migration  •  macOS         ║${RESET}"
  echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════╝${RESET}"
  echo ""
}

step() {
  STEP=$((STEP + 1))
  echo -e "${BOLD}${WHITE}[${STEP}/${STEPS_TOTAL}] $1${RESET}"
}

ok()   { echo -e "      ${GREEN}✔  $1${RESET}";  OK=$((OK + 1)); }
warn() { echo -e "      ${YELLOW}⚠  $1${RESET}"; WARN=$((WARN + 1)); }
fail() { echo -e "      ${RED}✘  $1${RESET}";   FAIL=$((FAIL + 1)); }
info() { echo -e "      ${DIM}→  $1${RESET}"; }

spinner() {
  local pid=$1 msg=$2
  local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
  local i=0
  while kill -0 "$pid" 2>/dev/null; do
    printf "\r      ${CYAN}%s${RESET}  %s" "${spin:$i:1}" "$msg"
    i=$(( (i+1) % ${#spin} ))
    sleep 0.08
  done
  printf "\r"
}

# ── Header ────────────────────────────────────────────────
header

# ════════════════════════════════════════════════════════════
#  PRE-FLIGHT CHECKS
# ════════════════════════════════════════════════════════════
echo -e "${BOLD}Checking prerequisites...${RESET}"
echo ""

VSCODE_USER="$HOME/Library/Application Support/Code/User"
CURSOR_USER=""

for candidate in \
  "$HOME/Library/Application Support/Cursor/User" \
  "$HOME/.cursor/User"
do
  if [ -d "$candidate" ]; then
    CURSOR_USER="$candidate"
    break
  fi
done

if [ -z "$CURSOR_USER" ]; then
  fail "Cursor config not found. Launch Cursor at least once, then re-run."
  echo ""
  exit 1
fi
ok "Cursor config  →  $CURSOR_USER"

if [ ! -d "$VSCODE_USER" ]; then
  fail "VS Code config not found. Launch VS Code at least once, then re-run."
  echo ""
  exit 1
fi
ok "VS Code config →  $VSCODE_USER"
echo ""

# ════════════════════════════════════════════════════════════
#  STEP 1 — SETTINGS
# ════════════════════════════════════════════════════════════
step "Copying settings.json"

CURSOR_SETTINGS="$CURSOR_USER/settings.json"
VSCODE_SETTINGS="$VSCODE_USER/settings.json"

if [ ! -f "$CURSOR_SETTINGS" ]; then
  warn "No settings.json in Cursor — skipping."
else
  if [ -f "$VSCODE_SETTINGS" ]; then
    cp "$VSCODE_SETTINGS" "$VSCODE_SETTINGS.bak"
    info "Existing VS Code settings backed up → settings.json.bak"
  fi

  (sleep 0.5) & spinner $! "Processing settings..."   # visual pause for UX

  python3 - "$CURSOR_SETTINGS" "$VSCODE_SETTINGS" <<'PYEOF'
import json, sys, shutil

src, dst = sys.argv[1], sys.argv[2]

try:
    with open(src, encoding="utf-8") as f:
        settings = json.load(f)
except json.JSONDecodeError as e:
    print(f"WARN:JSON parse error ({e}). Copying file as-is — you may want to fix it later.")
    shutil.copy(src, dst)
    sys.exit(0)

CURSOR_PREFIXES = ("cursor.", "aipopup.", "cursorprediction.", "cursorSonnet.")
removed = [k for k in list(settings) if k.startswith(CURSOR_PREFIXES)]
for k in removed:
    del settings[k]

with open(dst, "w", encoding="utf-8") as f:
    json.dump(settings, f, indent=2)

print(f"OK:{len(removed)} Cursor-specific key(s) removed")
for k in removed:
    print(f"REMOVED:{k}")
PYEOF

  # Read python output and pretty-print
  RESULT=$(python3 - "$CURSOR_SETTINGS" "$VSCODE_SETTINGS" 2>&1 <<'PYEOF'
import json, sys, shutil

src, dst = sys.argv[1], sys.argv[2]

try:
    with open(src, encoding="utf-8") as f:
        settings = json.load(f)
except json.JSONDecodeError as e:
    print(f"WARN:JSON parse error ({e}). Copying as-is.")
    shutil.copy(src, dst)
    sys.exit(0)

CURSOR_PREFIXES = ("cursor.", "aipopup.", "cursorprediction.", "cursorSonnet.")
removed = [k for k in list(settings) if k.startswith(CURSOR_PREFIXES)]
for k in removed:
    del settings[k]

with open(dst, "w", encoding="utf-8") as f:
    json.dump(settings, f, indent=2)

print(f"OK:{len(removed)}")
for k in removed:
    print(f"REMOVED:{k}")
PYEOF
)

  while IFS= read -r line; do
    case "$line" in
      OK:*)
        COUNT="${line#OK:}"
        ok "settings.json copied (${COUNT} Cursor-specific key(s) stripped)"
        ;;
      WARN:*)
        warn "${line#WARN:}"
        ;;
      REMOVED:*)
        info "Removed key: ${line#REMOVED:}"
        ;;
    esac
  done <<< "$RESULT"
fi
echo ""

# ════════════════════════════════════════════════════════════
#  STEP 2 — KEYBINDINGS
# ════════════════════════════════════════════════════════════
step "Copying keybindings.json"

CURSOR_KB="$CURSOR_USER/keybindings.json"
VSCODE_KB="$VSCODE_USER/keybindings.json"

if [ ! -f "$CURSOR_KB" ]; then
  warn "No keybindings.json in Cursor — skipping."
else
  if [ -f "$VSCODE_KB" ]; then
    cp "$VSCODE_KB" "$VSCODE_KB.bak"
    info "Existing VS Code keybindings backed up → keybindings.json.bak"
  fi
  cp "$CURSOR_KB" "$VSCODE_KB"
  ok "keybindings.json copied"
fi
echo ""

# ════════════════════════════════════════════════════════════
#  STEP 3 — SNIPPETS
# ════════════════════════════════════════════════════════════
step "Copying code snippets"

CURSOR_SNIP="$CURSOR_USER/snippets"
VSCODE_SNIP="$VSCODE_USER/snippets"

if [ ! -d "$CURSOR_SNIP" ] || [ -z "$(ls -A "$CURSOR_SNIP" 2>/dev/null)" ]; then
  warn "No snippets found in Cursor — skipping."
else
  mkdir -p "$VSCODE_SNIP"
  cp -r "$CURSOR_SNIP"/. "$VSCODE_SNIP/"
  COUNT=$(ls "$CURSOR_SNIP" | wc -l | tr -d ' ')
  ok "${COUNT} snippet file(s) copied"
fi
echo ""

# ════════════════════════════════════════════════════════════
#  STEP 4 — EXTENSIONS
# ════════════════════════════════════════════════════════════
step "Re-installing extensions into VS Code"
echo ""

CURSOR_CLI_OK=false
VSCODE_CLI_OK=false

command -v cursor &>/dev/null && CURSOR_CLI_OK=true
command -v code   &>/dev/null && VSCODE_CLI_OK=true

if ! $CURSOR_CLI_OK; then
  warn "'cursor' CLI not in PATH — extensions skipped."
  info "Fix: Open Cursor → Cmd+Shift+P → 'Install cursor command in PATH' → re-run script."
elif ! $VSCODE_CLI_OK; then
  warn "'code' CLI not in PATH — extensions skipped."
  info "Fix: Open VS Code → Cmd+Shift+P → 'Install code command in PATH' → re-run script."
else
  EXTENSIONS=$(cursor --list-extensions 2>/dev/null)
  EXT_TOTAL=$(echo "$EXTENSIONS" | grep -c '[^[:space:]]' || true)
  info "Found ${EXT_TOTAL} extension(s) in Cursor."
  echo ""

  while IFS= read -r ext; do
    [ -z "$ext" ] && continue
    printf "      ${DIM}%-55s${RESET}" "$ext"
    if code --install-extension "$ext" --force &>/dev/null; then
      echo -e " ${GREEN}✔ installed${RESET}"
      EXT_INSTALLED=$((EXT_INSTALLED + 1))
    else
      echo -e " ${RED}✘ failed${RESET}"
      EXT_FAILED=$((EXT_FAILED + 1))
    fi
  done <<< "$EXTENSIONS"
fi
echo ""

# ════════════════════════════════════════════════════════════
#  SUMMARY
# ════════════════════════════════════════════════════════════
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║                   Summary                        ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════╝${RESET}"
echo ""

echo -e "  ${BOLD}Config files${RESET}"
echo -e "    ${GREEN}✔ Successes  ${RESET}  $OK"
[ "$WARN" -gt 0 ] && echo -e "    ${YELLOW}⚠ Warnings   ${RESET}  $WARN"
[ "$FAIL" -gt 0 ] && echo -e "    ${RED}✘ Failures   ${RESET}  $FAIL"

if [ "$EXT_TOTAL" -gt 0 ]; then
  echo ""
  echo -e "  ${BOLD}Extensions${RESET}"
  echo -e "    ${GREEN}✔ Installed  ${RESET}  ${EXT_INSTALLED} / ${EXT_TOTAL}"
  [ "$EXT_FAILED" -gt 0 ] && echo -e "    ${RED}✘ Failed     ${RESET}  ${EXT_FAILED} / ${EXT_TOTAL} (install manually from the VS Code marketplace)"
fi

echo ""
if [ "$FAIL" -eq 0 ] && [ "$EXT_FAILED" -eq 0 ]; then
  echo -e "  ${BOLD}${GREEN}Migration complete!${RESET} Open VS Code and enjoy your familiar setup."
else
  echo -e "  ${BOLD}${YELLOW}Migration finished with some issues.${RESET} Review the warnings above."
fi

echo ""
echo -e "  ${DIM}Backups of any overwritten VS Code files are saved as *.bak${RESET}"
echo -e "  ${DIM}in: $VSCODE_USER${RESET}"
echo ""
echo -e "  ${DIM}Note: Cursor-specific AI features won't carry over.${RESET}"
echo -e "  ${DIM}Consider: GitHub Copilot or Continue.dev as alternatives.${RESET}"
echo ""
