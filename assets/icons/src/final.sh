#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# 512 px masters and every shipped size: final.sh [icon...]  (no arguments: all 24)
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
BUILD=${BUILD:-$HERE/build}
if [ $# -eq 0 ]; then
  mapfile -t all < <(python3 -c 'import sys; sys.path.insert(0, sys.argv[1]); sys.dont_write_bytecode = True; import render; print("\n".join(render.ICONS))' "$HERE")
  set -- "${all[@]}"
fi
"$HERE/batch.sh" "$BUILD" -512 512 "${SAMPLES:-48}" "$@"
python3 -B "$HERE/assemble.py" "$BUILD"
