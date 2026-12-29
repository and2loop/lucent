#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Render icons three at a time: batch.sh OUT_DIR SUFFIX SIZE SAMPLES icon...
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:?} SUFFIX=${2?} SIZE=${3:?} SAMPLES=${4:?}
shift 4
export HERE OUT SUFFIX SIZE SAMPLES BLENDER=${BLENDER:-blender}
mkdir -p "$OUT"
one() {
  "$BLENDER" -b --factory-startup -t 4 --python-exit-code 1 --python "$HERE/render.py" -- \
    "$1" "$OUT/$1$SUFFIX.png" "$SIZE" "$SAMPLES" >"$OUT/$1.log" 2>&1 || { echo "failed: $1"; return 1; }
  echo "done: $1"
}
export -f one
printf '%s\n' "$@" | xargs -P 3 -I{} bash -c 'one {}'
