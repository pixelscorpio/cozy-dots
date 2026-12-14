# Noctalia Rice Setup (Starship + Cursor recolor) for MangoWM

A small, copyable setup that makes:

- **Starship** follow your **Noctalia** theme colors (via Noctalia's Starship template/palette)
- Your **cursor** recolor to match Noctalia's current accent (recolors a copy of `Dusky-B` into `Noctalia-Dusky`)
- Your **MangoWM** cursor settings point to the recolored cursor theme (`Noctalia-Dusky`)

This repo is meant for a fresh install: clone it, run one script, done.

## What's included

- `setup.sh` – installs configs/scripts and applies Noctalia templates
- `config/starship.toml` – Starship config using `palette = "noctalia"`
- `config/noctalia/` – cursor recolor scripts + local Noctalia template files
- `assets/icons/Dusky-B/` – base cursor theme used as the recolor source

## Fresh install usage

```bash
git clone <YOUR_REPO_URL> noctalia-rice-setup
cd noctalia-rice-setup
chmod +x setup.sh
./setup.sh
```

Then open a new terminal (or restart your shell) to see Starship.

## Requirements

Install these first (package names vary by distro):

- `noctalia`
- `starship`
- `python3`
- `gsettings` (usually from GLib / gsettings-desktop-schemas package)
- A Nerd Font (for the icons in the prompt)

Optional (depending on your setup):

- `fish` (script auto-adds Starship init to `~/.config/fish/config.fish`)
- MangoWM (`~/.config/mango/config.conf` will be created/updated by the script)

## What the script does

- Installs `~/.config/starship.toml`
- Adds Starship init to `~/.config/fish/config.fish` (if missing)
- Installs cursor recolor scripts to `~/.config/noctalia/scripts/`
- Installs a local Noctalia template (`cursor-noctalia`) to `~/.local/state/noctalia/community-templates/cursor-noctalia/`
- Copies `assets/icons/Dusky-B` to `~/.local/share/icons/Dusky-B`
- Enables Noctalia template IDs `starship` and `cursor-noctalia` in `~/.local/state/noctalia/settings.toml`
- Runs `noctalia msg templates-apply` (if `noctalia` is available)
- Sets MangoWM cursor config in `~/.config/mango/config.conf`:
  - `cursor_theme=Noctalia-Dusky`
  - `cursor_size=24`

## Notes / troubleshooting

- **Starship not themed yet?** Run:
  ```bash
  noctalia msg templates-apply
  ```
  Then open a new prompt.

- **MangoWM still using old cursor after install**  
  Reload your MangoWM config/session. The script writes:
  - `~/.config/mango/config.conf` -> `cursor_theme=Noctalia-Dusky`
  - `~/.config/mango/config.conf` -> `cursor_size=24`

- **Base cursor theme missing**  
  The recolor script needs `~/.local/share/icons/Dusky-B`. This repo includes it under `assets/icons/Dusky-B`.

## Customize

- Change cursor size by editing `NOCTALIA_CURSOR_SIZE` in `~/.config/noctalia/scripts/apply-cursor.sh` (default: `24`)
- Change base/target cursor names in the same script:
  - `NOCTALIA_CURSOR_BASE_THEME` (default `Dusky-B`)
  - `NOCTALIA_CURSOR_THEME_NAME` (default `Noctalia-Dusky`)


![My Arch Rice](img.png)
