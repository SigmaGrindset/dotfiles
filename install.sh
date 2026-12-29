#!/usr/bin/env bash
# Symlinks the configs in this repo to the paths the apps expect (macOS).
# Safe to rerun.
#
# Usage: ./install.sh

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# Add new configs here, as "file in this repo|path the app expects".
links=(
  "glazewm/macos.yaml|$HOME/.glzr/glazewm/config.yaml"
  "t3code/settings.json|$HOME/.t3/userdata/settings.json"
  "t3code/themes|$HOME/.t3/userdata/themes"  # whole folder: T3 rejects symlinked theme files
  # "vscode/settings.json|$HOME/Library/Application Support/Code/User/settings.json"
)

for link in "${links[@]}"; do
  source="$repo/${link%%|*}"
  target="${link#*|}"
  backup=""

  if [[ ! -e "$source" ]]; then
    echo "Missing in repo: $source" >&2
    exit 1
  fi

  if [[ -L "$target" && "$(readlink "$target")" == "$source" ]]; then
    echo "ok      $target"
    continue
  fi

  # -L also catches broken symlinks, which -e reports as missing.
  if [[ -e "$target" || -L "$target" ]]; then
    # Never overwrite an earlier backup.
    backup="$target.bak"
    if [[ -e "$backup" || -L "$backup" ]]; then
      backup="$target.$(date +%Y%m%d-%H%M%S).bak"
    fi
    mv "$target" "$backup"
    echo "backup  $backup"
  fi

  mkdir -p "$(dirname "$target")"

  if ! ln -s "$source" "$target"; then
    # Put the original back, so the app is never left without a config.
    if [[ -n "$backup" ]]; then mv "$backup" "$target"; fi
    echo "Could not link $target" >&2
    exit 1
  fi

  echo "linked  $target -> $source"
done
