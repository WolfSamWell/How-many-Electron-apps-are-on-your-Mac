#!/usr/bin/env bash
set -euo pipefail

scan_dirs=("/Applications" "$HOME/Applications")
scan_dirs+=("$@")

tmp=$(mktemp)
sorted_tmp=$(mktemp)
cleanup(){ rm -f "$tmp" "$sorted_tmp"; }
trap cleanup EXIT

add_app() {
  local app="$1"
  [[ -d "$app" ]] || return
  printf "%s\n" "$app" >>"$tmp"
}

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

# Spotlight
if command -v mdfind >/dev/null; then
  while IFS= read -r app; do add_app "$app"; done < <(
    mdfind 'kMDItemCFBundleIdentifier == "com.electron*" || kMDItemCFBundleIdentifier == "com.github.electron*" || kMDItemCFBundleExecutable == "Electron"'
  )
fi

# 文件特征
for dir in "${scan_dirs[@]}"; do
  [[ -d "$dir" ]] || continue
  while IFS= read -r app; do
    is_electron_app "$app" && add_app "$app"
  done < <(find "$dir" -maxdepth 2 -name "*.app" -prune 2>/dev/null)
done

sort -u "$tmp" > "$sorted_tmp"
count=$(wc -l < "$sorted_tmp" | tr -d ' ')
printf "检测到 %s 个 Electron 应用：\n" "$count"
printf "Detected %s Electron apps:\n" "$count"   # 新增英文行
cat "$sorted_tmp"
