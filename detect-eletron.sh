#!/usr/bin/env bash
set -euo pipefail

scan_dirs=("/Applications" "$HOME/Applications")
scan_dirs+=("$@")

is_electron_app() {
  local app="$1"
  [[ -d "$app/Contents/Frameworks/Electron Framework.framework" ]] && return 0
  [[ -f "$app/Contents/Resources/electron.asar" ]] && return 0
  [[ -f "$app/Contents/Resources/default_app.asar" ]] && return 0
  local bid
  bid=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$app/Contents/Info.plist" 2>/dev/null || true)
  [[ $bid == com.github.electron* ]] && return 0
  return 1
}

declare -a found
for dir in "${scan_dirs[@]}"; do
  [[ -d "$dir" ]] || continue
  while IFS= read -r app; do
    if is_electron_app "$app"; then
      found+=("$app")
    fi
  done < <(find "$dir" -maxdepth 2 -name "*.app" -prune 2>/dev/null)
done

printf "检测到 %d 个 Electron 应用：\n" "${#found[@]}"
printf "%s\n" "${found[@]}"

