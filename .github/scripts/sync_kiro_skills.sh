#!/bin/sh
# Mirror skills/ into kiro/skills/, the copy the Kiro power ships.
#
# Kiro reads skills only from the power's own folder. The power lives in kiro/ because a root
# plugin.json would replace the Codex and Copilot CLI manifests. The release sync runs this script
# after it replaces skills/, so both trees change in the same commit.
#
# Usage: .github/scripts/sync_kiro_skills.sh [--check] [<repo dir>]
#   (no flag)  replace kiro/skills/ with the tracked files of skills/ and stage the result
#   --check    exit 1 if the staged files under kiro/skills/ differ from skills/,
#              in content, in the executable bit, or in the file list
set -eu

mode=sync
if [ "${1:-}" = "--check" ]; then
  mode=check
  shift
fi
cd "${1:-.}"

# "<mode> <blob> <path relative to the tree>" for every file in the index under $1.
index() {
  git ls-files -s -- "$1" | sed -E "s#^([0-9]+) ([0-9a-f]+) [0-9]+	$1/#\1 \2 #"
}

if [ "$mode" = check ]; then
  expected=$(index skills)
  actual=$(index kiro/skills)
  if [ "$expected" = "$actual" ]; then
    echo "OK   kiro/skills/ matches skills/"
    exit 0
  fi
  echo "FAIL kiro/skills/ differs from skills/ (- skills/, + kiro/skills/):"
  tmp=$(mktemp -d)
  : > "$tmp/expected"
  : > "$tmp/actual"
  [ -z "$expected" ] || printf '%s\n' "$expected" > "$tmp/expected"
  [ -z "$actual" ] || printf '%s\n' "$actual" > "$tmp/actual"
  diff "$tmp/expected" "$tmp/actual" | sed -n 's/^< /- /p; s/^> /+ /p'
  rm -rf "$tmp"
  echo "kiro/skills/ is generated. Run .github/scripts/sync_kiro_skills.sh and commit the result."
  exit 1
fi

# Copy only tracked files, so untracked clutter in skills/ never reaches the power.
# cp -p keeps the executable bit, which git records as mode 100755.
rm -rf kiro/skills
git ls-files -- skills | while IFS= read -r f; do
  mkdir -p "kiro/$(dirname "$f")"
  cp -p "$f" "kiro/$f"
done
git add -A -- kiro/skills
echo "OK   copied skills/ to kiro/skills/"
