#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Fails when a tree carries traces that must not be published: home directory
# paths, personal mail domains, secret key blocks or attribution footers. A local,
# git-ignored .local-hygiene-patterns file may add one pattern per line.
set -euo pipefail

dir="${1:?usage: hygiene.sh DIR}"

patterns=(
  -e '/home/[a-z]'
  -e '/Users/[A-Za-z]'
  -e '@(gmail|hotmail|outlook|yahoo|live|icloud|proton|protonmail)\.[a-z]'
  -e 'PRIVATE [K]EY'
  -e 'Co-[Aa]uthored-[Bb]y'
  -e 'AI-[Gg]enerated'
  -e '[Gg]enerated (with|by) (an )?A[I]'
)
if [ -f "$dir/.local-hygiene-patterns" ]; then
  while IFS= read -r line; do
    [ -z "$line" ] || patterns+=(-e "$line")
  done < "$dir/.local-hygiene-patterns"
fi

found=0
grep -rniIE "${patterns[@]}" --exclude-dir=.git --exclude=.git --exclude-dir=build --exclude-dir=result \
  --exclude=.local-hygiene-patterns "$dir" || found=$?
case "$found" in
  0) echo "hygiene: traces found" >&2; exit 1 ;;
  1) exit 0 ;;
  *) echo "hygiene: grep failed" >&2; exit "$found" ;;
esac
