#!/usr/bin/env bash
# Link these dotfiles into $HOME. Safe to re-run.
#
#   ./link.sh                   use the saved profile (default: personal)
#   ./link.sh --profile work    choose a profile (saved for next time)
#   ./link.sh --dry-run         show what would change, change nothing
#
# Anything already in the way is moved to ~/.dotfiles-backup/<timestamp>/,
# never deleted.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# prezto is a sibling repoweave member: <weave>/github/sorin-ionescu/prezto
PREZTO="${PREZTO_DIR:-$REPO/../../sorin-ionescu/prezto}"
CONF="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="$CONF/dotfiles/profile"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)-$$"
BACKED_UP=0
CHANGED=0
DRY=0
PROFILE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --profile) PROFILE="$2"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
[[ -z "$PROFILE" && -r "$STATE" ]] && PROFILE="$(cat "$STATE")"
PROFILE="${PROFILE:-personal}"
if [[ ! -d "$REPO/profiles/$PROFILE" ]]; then
  echo "no such profile: $PROFILE (have: $(ls "$REPO/profiles" | tr '\n' ' '))" >&2
  exit 2
fi

run() { if [[ $DRY -eq 1 ]]; then echo "  would: $*"; else "$@"; fi; }

# Move $1 out of the way into the backup dir, keeping its path under $HOME.
backup() {
  local dest="$BACKUP/${1#"$HOME"/}"
  echo "  backup: $1 -> $dest"
  BACKED_UP=1
  run mkdir -p "$(dirname "$dest")"
  run mv "$1" "$dest"
}

# link SOURCE TARGET: make TARGET a symlink to SOURCE.
link() {
  local src="$1" dst="$2"
  if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
    return 0                                   # already correct
  fi
  if [[ -L "$dst" && ( "$(readlink "$dst")" == "$REPO"/* || "$(readlink "$dst")" == "$PREZTO" ) ]]; then
    run rm "$dst"                              # our own old link: just replace
  elif [[ -e "$dst" || -L "$dst" ]]; then
    backup "$dst"
  fi
  echo "  link:   $dst -> $src"
  CHANGED=1
  run mkdir -p "$(dirname "$dst")"
  run ln -s "$src" "$dst"
}

# unlink TARGET: remove TARGET only if it's a symlink into this repo.
unlink_ours() {
  if [[ -L "$1" && "$(readlink "$1")" == "$REPO"/* ]]; then
    echo "  remove: $1"
    run rm "$1"
  fi
}

echo "dotfiles: $REPO (profile: $PROFILE)"
if [[ ! -e "$PREZTO/init.zsh" ]]; then
  echo "prezto not found at $PREZTO" >&2
  echo "  It's a member of project-machineprofile: run 'rwv update' in the weave," >&2
  echo "  or set PREZTO_DIR to a prezto checkout." >&2
  exit 1
fi
PREZTO="$(cd "$PREZTO" && pwd)"
echo "prezto:   $PREZTO"

# zsh
link "$REPO/zsh/zshenv-home" "$HOME/.zshenv"
for f in zshenv zprofile zshrc zpreztorc zlogin zlogout; do
  link "$REPO/zsh/$f" "$CONF/zsh/.$f"
done
link "$PREZTO" "$CONF/zsh/.zprezto"

# zsh ignores these once ZDOTDIR is set; move them aside so they don't confuse
for f in .zprofile .zshrc .zlogin .zlogout; do
  if [[ -e "$HOME/$f" && ! -L "$HOME/$f" ]]; then backup "$HOME/$f"; fi
done

# git (~/.gitconfig would be read too and override ours, so move it aside)
link "$REPO/git/config" "$CONF/git/config"
if [[ -e "$HOME/.gitconfig" || -L "$HOME/.gitconfig" ]]; then backup "$HOME/.gitconfig"; fi

# profile: link what it provides, remove links it doesn't
P="$REPO/profiles/$PROFILE"
if [[ -f "$P/gitconfig" ]]; then link "$P/gitconfig" "$CONF/git/profile.gitconfig"
else unlink_ours "$CONF/git/profile.gitconfig"; fi
if [[ -f "$P/zshrc" ]]; then link "$P/zshrc" "$CONF/zsh/profile.zsh"
else unlink_ours "$CONF/zsh/profile.zsh"; fi

# prezto reuses its completion dump for up to 20h, so after links change it
# would keep serving completions from the old setup. Drop it (and any stale
# lock) so the next shell rebuilds it.
if [[ $CHANGED -eq 1 ]]; then
  cache="${XDG_CACHE_HOME:-$HOME/.cache}/prezto"
  if [[ -e "$cache/zcompdump" || -e "$cache/zcompdump.zwc" || -d "$cache/zcompdump.zwc.lock" ]]; then
    echo "  clear:  $cache/zcompdump* (rebuilt by the next shell)"
    run rm -rf "$cache/zcompdump" "$cache/zcompdump.zwc" "$cache/zcompdump.zwc.lock"
  fi
fi

if [[ $DRY -eq 0 ]]; then
  mkdir -p "$(dirname "$STATE")"
  echo "$PROFILE" > "$STATE"
fi

echo "done. Open a new shell to pick up the changes."
[[ $BACKED_UP -eq 1 ]] && echo "Replaced files were saved in $BACKUP"
exit 0
