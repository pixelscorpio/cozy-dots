#!/usr/bin/env bash
set -euo pipefail

# Noctalia + Starship + Cursor recolor setup (fresh-install friendly)
# Usage:
#   chmod +x setup.sh
#   ./setup.sh

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ASSETS="$SCRIPT_DIR/assets"
REPO_CONFIG="$SCRIPT_DIR/config"

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship.toml"
NOCTALIA_SETTINGS="$XDG_STATE_HOME/noctalia/settings.toml"

log() { printf '[setup] %s\n' "$*"; }
warn() { printf '[setup][warn] %s\n' "$*" >&2; }

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    warn "Missing command: $1"
    return 1
  fi
  return 0
}

backup_if_exists() {
  local path="$1"
  if [ -e "$path" ] || [ -L "$path" ]; then
    local bak="${path}.bak.$(date +%Y%m%d-%H%M%S)"
    cp -a "$path" "$bak"
    log "Backed up $path -> $bak"
  fi
}

ensure_dir() {
  mkdir -p "$1"
}

copy_tree() {
  local src="$1" dst="$2"
  if [ ! -e "$src" ]; then
    warn "Missing source: $src"
    return 1
  fi
  ensure_dir "$(dirname "$dst")"
  rm -rf "$dst"
  cp -a "$src" "$dst"
  log "Installed $dst"
}

# --- preflight ---
if [ ! -d "$REPO_CONFIG" ] || [ ! -d "$REPO_ASSETS" ]; then
  echo "This script must be run from inside the cloned repo (missing ./config or ./assets)." >&2
  exit 1
fi

need_cmd python3 || {
  echo "python3 is required (used for recoloring cursor + updating settings)." >&2
  exit 1
}

# Optional but recommended
need_cmd gsettings || warn "gsettings not found (GTK cursor theme may not auto-apply)."
need_cmd noctalia || warn "noctalia not found (template apply will be skipped)."
need_cmd starship || warn "starship not found (install it for the prompt)."

# --- install files ---
ensure_dir "$XDG_CONFIG_HOME"
ensure_dir "$XDG_CONFIG_HOME/fish"
ensure_dir "$XDG_CONFIG_HOME/noctalia/scripts"
ensure_dir "$XDG_CONFIG_HOME/noctalia/templates"
ensure_dir "$XDG_DATA_HOME/icons"
ensure_dir "$XDG_STATE_HOME/noctalia/community-templates/cursor-noctalia"
ensure_dir "$XDG_CACHE_HOME/noctalia"

# Starship config
backup_if_exists "$STARSHIP_CONFIG"
cp -a "$REPO_CONFIG/starship.toml" "$STARSHIP_CONFIG"
log "Installed $STARSHIP_CONFIG"

# Fish init (merge-friendly: only add block if missing)
FISH_CONFIG="$XDG_CONFIG_HOME/fish/config.fish"
ensure_dir "$(dirname "$FISH_CONFIG")"
touch "$FISH_CONFIG"
if ! grep -q 'starship init fish | source' "$FISH_CONFIG"; then
  cat >> "$FISH_CONFIG" <<'FISH'

# Added by noctalia-rice-setup
if type -q starship
    starship init fish | source
end
FISH
  log "Added Starship init to $FISH_CONFIG"
else
  log "Starship init already present in $FISH_CONFIG"
fi

# Noctalia scripts for cursor recolor
install -m 0755 "$REPO_CONFIG/noctalia/scripts/recolor_xcursor.py" "$XDG_CONFIG_HOME/noctalia/scripts/recolor_xcursor.py"
install -m 0755 "$REPO_CONFIG/noctalia/scripts/apply-cursor.sh" "$XDG_CONFIG_HOME/noctalia/scripts/apply-cursor.sh"
log "Installed Noctalia cursor scripts"

# Local Noctalia community template (cursor-noctalia)
install -m 0644 "$REPO_CONFIG/noctalia/community-templates/cursor-noctalia/template.toml" \
  "$XDG_STATE_HOME/noctalia/community-templates/cursor-noctalia/template.toml"
install -m 0644 "$REPO_CONFIG/noctalia/community-templates/cursor-noctalia/cursor-palette.env" \
  "$XDG_STATE_HOME/noctalia/community-templates/cursor-noctalia/cursor-palette.env"
log "Installed local Noctalia template: cursor-noctalia"

# Base cursor theme (required for recolor source)
if [ -d "$REPO_ASSETS/icons/Dusky-B/cursors" ]; then
  copy_tree "$REPO_ASSETS/icons/Dusky-B" "$XDG_DATA_HOME/icons/Dusky-B"
else
  warn "Repo is missing assets/icons/Dusky-B. Cursor recolor cannot run until you add it."
fi

# --- enable templates in Noctalia settings.toml ---
python3 - "$NOCTALIA_SETTINGS" <<'PY'
import sys, pathlib, re
path = pathlib.Path(sys.argv[1])
path.parent.mkdir(parents=True, exist_ok=True)
if not path.exists():
    path.write_text("[theme]\n\n    [theme.templates]\n    community_ids = [\"starship\", \"cursor-noctalia\"]\n")

text = path.read_text()
needed = ["starship", "cursor-noctalia"]
m = re.search(r'(?ms)^(\s*)community_ids\s*=\s*\[(.*?)\]\s*$', text)
if m:
    indent, inner = m.group(1), m.group(2)
    items = re.findall(r'"([^"]+)"', inner)
    for n in needed:
        if n not in items:
            items.append(n)
    repl = indent + "community_ids = [ " + ", ".join(f'"{x}"' for x in items) + " ]"
    text = text[:m.start()] + repl + text[m.end():]
else:
    m2 = re.search(r'(?m)^\s*\[theme\.templates\]\s*$', text)
    if m2:
        text = text[:m2.end()] + '\n    community_ids = [ "starship", "cursor-noctalia" ]' + text[m2.end():]
    else:
        if not text.endswith('\n'):
            text += '\n'
        text += '\n[theme.templates]\ncommunity_ids = [ "starship", "cursor-noctalia" ]\n'
path.write_text(text)
print(f'[setup] Updated {path}')
PY

# --- apply templates now (if Noctalia is installed/running) ---
if command -v noctalia >/dev/null 2>&1; then
  log "Applying Noctalia templates..."
  if noctalia msg templates-apply >/dev/null 2>&1; then
    log "Noctalia templates applied."
  else
    warn "Could not apply templates now (Noctalia may not be running). Run: noctalia msg templates-apply"
  fi
else
  warn "Noctalia not installed/found. Install Noctalia, then run: noctalia msg templates-apply"
fi

# --- MangoWM cursor config ---
MANGO_CONF="$XDG_CONFIG_HOME/mango/config.conf"
python3 - "$MANGO_CONF" <<'PY'
import sys, pathlib

path = pathlib.Path(sys.argv[1])
path.parent.mkdir(parents=True, exist_ok=True)
lines = path.read_text().splitlines() if path.exists() else []

out = []
seen_theme = False
seen_size = False
for line in lines:
    if line.startswith('cursor_theme='):
        if not seen_theme:
            out.append('cursor_theme=Noctalia-Dusky')
            seen_theme = True
        # drop duplicates
        continue
    if line.startswith('cursor_size='):
        if not seen_size:
            out.append('cursor_size=24')
            seen_size = True
        # drop duplicates
        continue
    out.append(line)

if not seen_theme or not seen_size:
    if out and out[-1].strip() != '':
        out.append('')
    if not any(l.strip() == '# Cursor (managed by noctalia-rice-setup)' for l in out):
        out.append('# Cursor (managed by noctalia-rice-setup)')
    if not seen_theme:
        out.append('cursor_theme=Noctalia-Dusky')
    if not seen_size:
        out.append('cursor_size=24')

path.write_text('\n'.join(out) + '\n')
print(f'[setup] Updated {path}')
PY

log "Done."
log "Open a new terminal (or restart fish) to see Starship."
log "MangoWM: cursor_theme/cursor_size set in $MANGO_CONF (reload MangoWM config/session to apply)."
log "If Noctalia was not running, run: noctalia msg templates-apply"
