# SPDX-License-Identifier: GPL-3.0-or-later
# Shared start-up of every Lucent shell script. The caller has set `self` to its
# own resolved path and LUCENT_SHARE_DIR to the data directory.
# shellcheck shell=bash

LUCENT_BIN_DIR=${self:?}
LUCENT_BIN_DIR=${LUCENT_BIN_DIR%/*}
LUCENT_CONF_DIR=${LUCENT_DIR:-${XDG_CONFIG_HOME:-${HOME:-}/.config}/lucent}

# Site settings written at install time: KEY='value' lines. The environment wins.
load_site() {
  local key value
  while IFS='=' read -r key value; do
    [[ $key == LUCENT_* ]] || continue
    value=${value#\'}
    value=${value%\'}
    [ -n "${!key+set}" ] || printf -v "$key" '%s' "${value//"'\\''"/"'"}"
  done <"$LUCENT_SHARE_DIR/lucent.env"
}
if [ -r "$LUCENT_SHARE_DIR/lucent.env" ]; then load_site; fi

# Tools come from PATH. Applications started for the user get the original one
# back, see user_environment.
export LUCENT_USER_PATH=${LUCENT_USER_PATH:-${PATH:-/usr/local/bin:/usr/bin:/bin}}
case ":${PATH:-}:" in
  *":$LUCENT_BIN_DIR:"*) ;;
  *) PATH="$LUCENT_BIN_DIR:${LUCENT_TOOLS_PATH:+$LUCENT_TOOLS_PATH:}${PATH:-/usr/local/bin:/usr/bin:/bin}" ;;
esac
export PATH

# Drop Lucent's own variables before starting an application of the user.
user_environment() {
  local name
  PATH=$LUCENT_USER_PATH
  for name in $(compgen -e LUCENT_) QS_ICON_THEME; do unset "$name"; done
}

# es or en.
interface_language() {
  local lang=""
  { read -r lang <"$LUCENT_CONF_DIR/lang"; } 2>/dev/null || true
  lang=${lang//[[:space:]]/}
  lang=${lang,,}
  if [ "$lang" != es ] && [ "$lang" != en ]; then
    lang=${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}
    lang=${lang,,}
    lang=${lang:0:2}
  fi
  if [ "$lang" = es ]; then echo es; else echo en; fi
}

# tx SPANISH ENGLISH: the text in the interface language.
tx() { if [ "$(interface_language)" = es ]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }

# shell_ipc TARGET FUNCTION [ARGS]: call the running shell. It is looked up by
# path first; after an update the running one still has the old path, so its
# service is asked next. LUCENT_QS_PID pins one instance.
shell_ipc() {
  local pid=${LUCENT_QS_PID:-}
  if [ -z "$pid" ]; then
    quickshell ipc --path "$LUCENT_SHARE_DIR/shell" call "$@" 2>/dev/null && return 0
    pid=$(systemctl --user show -p MainPID --value lucent-shell.service 2>/dev/null || true)
  fi
  [[ $pid =~ ^[0-9]+$ ]] && [ "$pid" -gt 0 ] || return 1
  quickshell ipc --pid "$pid" call "$@" 2>/dev/null
}

swaylock_running() { pgrep -u "$(id -u)" -x 'swaylock|\.swaylock-wrapp' >/dev/null 2>&1; }

session_locked() {
  systemctl --user -q is-active lucent-lockscreen.service 2>/dev/null || swaylock_running
}

# Screen captures and full-screen effects take turns through this lock.
SCREEN_LOCK="${XDG_RUNTIME_DIR:-/tmp}/lucent-screen.lock"

# Keep effects away while the session is being locked.
hold_effects() {
  exec 8>"$SCREEN_LOCK" || true
  flock -n -s 8 || true
  trap 'flock -s -w 1 8 || true' EXIT
}
