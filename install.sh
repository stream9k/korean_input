#!/usr/bin/env sh
# Linux Korean Input Method (fcitx5-hangul / ibus-hangul / kime) Auto-Detect Installer
# Supports 18 distro families (incl. Alpine Linux / BusyBox / musl) with automatic KO/EN output & Noto CJK fonts.
# Usage (no git / chmod / sudo / bash / curl required):
#   sh -c 'U=https://raw.githubusercontent.com/stream9k/korean_input/main/install.sh; if command -v curl >/dev/null 2>&1; then curl -fsSL "$U"; else wget -qO- "$U"; fi | sh'
#   or legacy: curl -fsSL https://raw.githubusercontent.com/stream9k/korean_input/main/install.sh | sudo bash
#   or local:  sh install.sh [--lang=ko|--lang=en] [--ibus|--fcitx5|--kime|--ime=ibus|fcitx5|kime] [--imperative] [--gdm-fonts] [-y|--yes]

if [ -n "${BASH_VERSION:-}" ]; then
  case ":${SHELLOPTS:-}:" in *:posix:*) set +o posix ;; esac
fi

if [ -z "${BASH_VERSION:-}" ] || [ "$(id -u)" -ne 0 ]; then
  _bs_tmp=""
  _bs_cleanup() {
    [ -n "${_bs_tmp:-}" ] && rm -f "$_bs_tmp" 2>/dev/null || true
  }
  trap _bs_cleanup EXIT INT TERM

  if [ ! -t 0 ] && [ ! -f "$0" ]; then
    cat >/dev/null 2>&1 || true
  fi

  _bs_lang_override=""
  for _bs_arg in "$@"; do
    case "$_bs_arg" in
      --lang=ko) _bs_lang_override="ko" ;;
      --lang=en) _bs_lang_override="en" ;;
    esac
  done
  _bs_is_ko=false
  if [ "$_bs_lang_override" = "ko" ]; then
    _bs_is_ko=true
  elif [ "$_bs_lang_override" != "en" ]; then
    case "${LC_ALL:-${LANG:-}}" in
      ko*) _bs_is_ko=true ;;
    esac
    if [ "$_bs_is_ko" = "true" ] && [ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]; then
      if [ "${TERM:-}" = "linux" ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
        _bs_is_ko=false
      elif command -v fc-list >/dev/null 2>&1 && ! fc-list :lang=ko family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; then
        _bs_is_ko=false
      fi
    fi
  fi
  if [ "$_bs_is_ko" = "false" ]; then
    case "${LC_ALL:-}:${LANG:-}:${LC_MESSAGES:-}:${LANGUAGE:-}:${_bs_lang_override}" in
      ko*|*:ko*|*:en)
        if [ -n "${LC_ALL:-}" ]; then
          LANG="${LANG:-$LC_ALL}"
          export LANG
          unset LC_ALL
        fi
        unset LANGUAGE
        LC_MESSAGES=C
        export LC_MESSAGES
        ;;
    esac
  fi
  _bs_use_emoji=true
  if [ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]; then
    if [ "${TERM:-}" = "linux" ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
      _bs_use_emoji=false
    elif command -v fc-list >/dev/null 2>&1; then
      if ! fc-list ':charset=1f50d' family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; then
        _bs_use_emoji=false
      fi
    elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
      _bs_use_emoji=false
    fi
  fi
  if [ "$_bs_use_emoji" = "true" ]; then
    _bs_err_ico="❌"
    _bs_key_ico="🔑"
  else
    _bs_err_ico="[ERR]"
    _bs_key_ico="[KEY]"
  fi

  _bs_fetch() {
    if command -v curl >/dev/null 2>&1; then
      curl -fsSL "$1" -o "$2"
    elif command -v wget >/dev/null 2>&1; then
      wget -qO "$2" "$1"
    else
      if [ "$_bs_is_ko" = "true" ]; then
        printf '%s curl 또는 wget 이 필요합니다.\n' "$_bs_err_ico" >&2
      else
        printf '%s curl or wget is required.\n' "$_bs_err_ico" >&2
      fi
      return 1
    fi
  }

  _bs_sq() {
    printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"
  }

  _bs_tty=""
  if ( : </dev/tty ) 2>/dev/null; then
    _bs_tty="/dev/tty"
  fi

  _bs_run_with_tty() {
    if [ -n "$_bs_tty" ]; then
      "$@" <"$_bs_tty"
    else
      "$@"
    fi
  }

  _bs_target_shell="bash"
  _bs_target_script=""
  if [ -z "${BASH_VERSION:-}" ] && ! command -v bash >/dev/null 2>&1; then
    if command -v apk >/dev/null 2>&1; then
      _bs_target_shell="sh"
      _bs_tmp=$(mktemp /tmp/korean_input_alpine.XXXXXX)
      _bs_fetch "https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/alpine/alpine-desktop.sh" "$_bs_tmp" || exit 1
      chmod +x "$_bs_tmp" 2>/dev/null || true
      _bs_target_script="$_bs_tmp"
    else
      if [ "$_bs_is_ko" = "true" ]; then
        printf '%s bash 가 설치되어 있지 않습니다. bash를 설치한 뒤 다시 실행하세요.\n' "$_bs_err_ico" >&2
      else
        printf '%s bash is not installed. Please install bash and run again.\n' "$_bs_err_ico" >&2
      fi
      exit 1
    fi
  elif [ -f "$0" ] && [ -r "$0" ] && grep -q 'SCRIPT_VERSION=' "$0" 2>/dev/null; then
    _bs_target_script="$0"
  else
    _bs_tmp=$(mktemp /tmp/korean_input_install.XXXXXX)
    _bs_fetch "https://raw.githubusercontent.com/stream9k/korean_input/main/install.sh" "$_bs_tmp" || exit 1
    chmod +x "$_bs_tmp" 2>/dev/null || true
    _bs_target_script="$_bs_tmp"
  fi

  _bs_rc=0
  if [ "$(id -u)" -eq 0 ]; then
    _bs_run_with_tty "$_bs_target_shell" "$_bs_target_script" "$@" || _bs_rc=$?
    exit "$_bs_rc"
  fi

  _bs_orig_user="${SUDO_USER:-${DOAS_USER:-${USER:-$(id -un 2>/dev/null || true)}}}"
  _bs_elevate() {
    _be_tool="$1"
    _be_sh="$2"
    _be_script="$3"
    shift 3
    set -- env \
      "SUDO_USER=$_bs_orig_user" \
      ${DISPLAY:+"DISPLAY=$DISPLAY"} \
      ${WAYLAND_DISPLAY:+"WAYLAND_DISPLAY=$WAYLAND_DISPLAY"} \
      ${XDG_CURRENT_DESKTOP:+"XDG_CURRENT_DESKTOP=$XDG_CURRENT_DESKTOP"} \
      ${XDG_SESSION_TYPE:+"XDG_SESSION_TYPE=$XDG_SESSION_TYPE"} \
      ${LANG:+"LANG=$LANG"} \
      ${LC_ALL:+"LC_ALL=$LC_ALL"} \
      ${TERM:+"TERM=$TERM"} \
      ${SSH_CONNECTION:+"SSH_CONNECTION=$SSH_CONNECTION"} \
      ${SSH_TTY:+"SSH_TTY=$SSH_TTY"} \
      "$_be_sh" "$_be_script" "$@"
    _bs_run_with_tty "$_be_tool" "$@"
  }

  _bs_has_doas=false
  if command -v doas >/dev/null 2>&1; then
    if grep -rqE '^[[:space:]]*permit([[:space:]]|$)' /etc/doas.conf /etc/doas.d 2>/dev/null; then
      _bs_has_doas=true
    elif [ -e /etc/doas.conf ] && [ ! -r /etc/doas.conf ]; then
      _bs_has_doas=true
    fi
  fi

  if command -v sudo >/dev/null 2>&1; then
    _bs_elevate sudo "$_bs_target_shell" "$_bs_target_script" "$@" || _bs_rc=$?
  elif [ "$_bs_has_doas" = "true" ]; then
    _bs_elevate doas "$_bs_target_shell" "$_bs_target_script" "$@" || _bs_rc=$?
  elif command -v su >/dev/null 2>&1; then
    _bs_cmd=""
    for _bs_v in SUDO_USER DISPLAY WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE LANG LC_ALL TERM SSH_CONNECTION SSH_TTY; do
      eval "_bs_val=\${$_bs_v:-}"
      [ "$_bs_v" = "SUDO_USER" ] && _bs_val="$_bs_orig_user"
      [ -n "$_bs_val" ] && _bs_cmd="${_bs_cmd}${_bs_v}=$(_bs_sq "$_bs_val") "
    done
    _bs_cmd="${_bs_cmd}$(_bs_sq "$_bs_target_shell") $(_bs_sq "$_bs_target_script")"
    for _bs_a in "$@"; do
      _bs_cmd="${_bs_cmd} $(_bs_sq "$_bs_a")"
    done
    if [ "$_bs_is_ko" = "true" ]; then
      printf '%s root 비밀번호를 입력해 주세요 (su root)...\n' "$_bs_key_ico" >&2
    else
      printf '%s Please enter root password (su root)...\n' "$_bs_key_ico" >&2
    fi
    _bs_run_with_tty su -c "$_bs_cmd" root || _bs_rc=$?
  else
    if [ "$_bs_is_ko" = "true" ]; then
      printf '%s root 권한 상승 도구(sudo / doas / su)를 찾지 못했습니다. root 셸에서 다시 실행하세요.\n' "$_bs_err_ico" >&2
    else
      printf '%s No privilege elevation tool (sudo / doas / su) found. Please re-run from a root shell.\n' "$_bs_err_ico" >&2
    fi
    _bs_rc=1
  fi
  exit "$_bs_rc"
fi

set -euo pipefail

SCRIPT_VERSION="2.0.5"
LOG_FILE="/var/log/install-hangul-auto.log"
LOG_ENABLED=false
AUTO_YES=false
GUIX_IMPERATIVE=false
GUIX_GDM_FONTS_ONLY=false
CLI_IME=""
RECOMMENDED_IME=""
IS_ANTIX="false"
GNOME_IBUS_RECOMMENDED="false"
GNOME_KIMPANEL_STATUS=""
SELECTED_IME=""
CAN_USE_FCITX5="false"
CAN_USE_IBUS="false"
CAN_USE_KIME="false"

LOCALE_IS_KO=false
if [[ "${LC_ALL:-${LANG:-}}" == ko* ]]; then
  LOCALE_IS_KO=true
fi
LANG_OVERRIDE=""
for arg in "$@"; do
  case "$arg" in
    --lang=ko) LANG_OVERRIDE="ko" ;;
    --lang=en) LANG_OVERRIDE="en" ;;
  esac
done

if [[ "$LANG_OVERRIDE" == "ko" ]]; then
  IS_KO=true
  GUIDE_IS_KO=true
elif [[ "$LANG_OVERRIDE" == "en" ]]; then
  IS_KO=false
  GUIDE_IS_KO=false
else
  GUIDE_IS_KO="$LOCALE_IS_KO"
  IS_KO="$LOCALE_IS_KO"
  if [[ "$IS_KO" == "true" && -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]]; then
    if [[ "${TERM:-}" == "linux" && -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
      IS_KO=false
    elif command -v fc-list >/dev/null 2>&1 && ! fc-list :lang=ko family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; then
      IS_KO=false
    fi
  fi
fi

FORCE_C_MESSAGES=false
if [[ "$IS_KO" == "false" ]] && {
  [[ "$LOCALE_IS_KO" == "true" || "$LANG_OVERRIDE" == "en" || "${LC_MESSAGES:-}" == ko* || "${LANGUAGE:-}" == ko* || "${LC_ALL:-}" == "C" || "${LC_ALL:-}" == "POSIX" || "${LC_MESSAGES:-}" == "C" || "${LC_MESSAGES:-}" == "POSIX" ]] ||
  { [[ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]] && command -v fc-list >/dev/null 2>&1 && ! fc-list :lang=ko family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; }
}; then
  FORCE_C_MESSAGES=true
  if [[ -n "${LC_ALL:-}" ]]; then
    export LANG="${LANG:-$LC_ALL}"
    unset LC_ALL
  fi
  unset LANGUAGE
  export LC_MESSAGES=C
fi

USE_EMOJI=true
if [[ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]]; then
  if [[ "${TERM:-}" == "linux" && -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    USE_EMOJI=false
  elif command -v fc-list >/dev/null 2>&1; then
    if ! fc-list ':charset=1f50d' family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; then
      USE_EMOJI=false
    fi
  elif [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
    USE_EMOJI=false
  fi
fi

if [[ "$USE_EMOJI" == "true" ]]; then
  ICO_INFO="ℹ️ "
  ICO_OK="✅"
  ICO_WARN="⚠️ "
  ICO_ERR="❌"
  ICO_SEARCH="🔍"
  ICO_PKG="📦"
  ICO_CFG="⚙️ "
  ICO_SWITCH="🔄"
  ICO_STOP="🛑"
  ICO_DONE="🎉"
  ICO_KEY="⌨️ "
  ICO_TIP="💡"
  ICO_LOG="📝"
  ICO_MON="🖥️ "
  ICO_ARROW="👉"
  ICO_PIN="📌"
  ICO_BULLET="•"
else
  ICO_INFO="[INFO]"
  ICO_OK="[OK]"
  ICO_WARN="[WARN]"
  ICO_ERR="[ERR]"
  ICO_SEARCH="[CHECK]"
  ICO_PKG="[PKG]"
  ICO_CFG="[CFG]"
  ICO_SWITCH="[IME]"
  ICO_STOP="[CANCEL]"
  ICO_DONE="[DONE]"
  ICO_KEY="[KEY]"
  ICO_TIP="[TIP]"
  ICO_LOG="[LOG]"
  ICO_MON="[KDE]"
  ICO_ARROW="->"
  ICO_PIN="[NOTE]"
  ICO_BULLET="-"
fi

for arg in "$@"; do
  case "$arg" in
    --ibus|--ime=ibus) CLI_IME="ibus" ;;
    --fcitx5|--ime=fcitx5) CLI_IME="fcitx5" ;;
    --kime|--ime=kime) CLI_IME="kime" ;;
    --ime=*)
      echo "${ICO_ERR} $( [[ "$IS_KO" == "true" ]] && echo "지원하지 않는 --ime 값입니다: ${arg#--ime=} (ibus, fcitx5 또는 kime만 지원)" || echo "Unsupported --ime value: ${arg#--ime=} (use ibus, fcitx5, or kime)" )" >&2
      exit 1
      ;;
    -y|--yes) AUTO_YES=true ;;
    --imperative) GUIX_IMPERATIVE=true ;;
    --gdm-fonts) GUIX_GDM_FONTS_ONLY=true ;;
  esac
done

msg() {
  if [[ "$IS_KO" == "true" ]]; then
    echo "$1"
  else
    echo "$2"
  fi
}

log() {
  local line="[$(date '+%F %T')] $*"
  if [[ "$LOG_ENABLED" == "true" ]]; then
    echo "$line" | tee -a "$LOG_FILE"
  else
    echo "$line"
  fi
}
err() {
  local line="[$(date '+%F %T')] ${ICO_ERR} $*"
  if [[ "$LOG_ENABLED" == "true" ]]; then
    echo "$line" | tee -a "$LOG_FILE" >&2
  else
    echo "$line" >&2
  fi
  exit 1
}
warn() { log "${ICO_WARN} $*"; }
ok()   { log "${ICO_OK} $*"; }
info() { log "${ICO_INFO} $*"; }

require_root() {
  if [[ $EUID -ne 0 ]]; then
    err "$(msg "root 권한이 필요합니다. 'sudo bash $0' 또는 '... | sudo bash'로 실행하세요." "Root privileges required. Run with 'sudo bash $0' or '... | sudo bash'.")"
  fi
}

detect_user() {
  local u="${SUDO_USER:-}"
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  u="${DOAS_USER:-}"
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  u=$(logname 2>/dev/null || true)
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  u=$(who 2>/dev/null | awk '{print $1}' | head -n1 || true)
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  if [[ "$PWD" == /home/* ]]; then
    u=$(printf '%s' "$PWD" | awk -F/ 'NF>=3 && $2=="home" {print $3}')
    if [[ -n "$u" && "$u" != "root" ]] && awk -F: -v u="$u" '$1==u && $3>=1000 && $3<65534 {found=1} END{exit !found}' /etc/passwd 2>/dev/null; then
      echo "$u"
      return
    fi
  fi
  if id -u deck >/dev/null 2>&1; then
    echo "deck"
    return
  fi
  u=$(awk -F: '$3>=1000 && $3<65534 && $1!="nobody" && $7 !~ /(nologin|false)$/ {print $1; exit}' /etc/passwd 2>/dev/null || true)
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  err "$(msg "대상 데스크톱 사용자를 자동으로 찾지 못했습니다. 'sudo -E SUDO_USER=<사용자명> bash $0' (또는 root 셸에서 'SUDO_USER=<사용자명> bash $0')로 실행하세요." "Could not detect target desktop user. Run with 'sudo -E SUDO_USER=<username> bash $0' (or 'SUDO_USER=<username> bash $0' as root).")"
}

run_as_user_sh() {
  local _u="$1" _cmd="$2" _home _uid _pre=""
  _home=$(getent passwd "$_u" 2>/dev/null | cut -d: -f6 || awk -F: -v u="$_u" '$1==u {print $6}' /etc/passwd)
  _uid=$(id -u "$_u" 2>/dev/null || echo "")
  if command -v runuser >/dev/null 2>&1; then
    local -a _envs=("HOME=${_home:-/tmp}" "USER=$_u" "LOGNAME=$_u")
    if [[ -n "$_uid" && -d "/run/user/$_uid" ]]; then
      _envs+=("XDG_RUNTIME_DIR=/run/user/$_uid")
      [[ -S "/run/user/$_uid/bus" ]] && _envs+=("DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$_uid/bus")
    fi
    runuser -u "$_u" -- env "${_envs[@]}" /bin/sh -c "$_cmd" </dev/null
  else
    [[ -n "$_uid" && -d "/run/user/$_uid" ]] && _pre="export XDG_RUNTIME_DIR='/run/user/$_uid'; "
    [[ -n "$_uid" && -S "/run/user/$_uid/bus" ]] && _pre="${_pre}export DBUS_SESSION_BUS_ADDRESS='unix:path=/run/user/$_uid/bus'; "
    su -s /bin/sh -c "${_pre}${_cmd}" "$_u" </dev/null
  fi
}

detect_user_dbus_bus() {
  local _uid="$1"
  if [[ -n "$_uid" && -S "/run/user/$_uid/bus" ]]; then
    echo "unix:path=/run/user/$_uid/bus"
    return 0
  fi
  [[ -n "$_uid" ]] || return 1
  local _p _val
  for _p in /proc/[0-9]*/environ; do
    [[ -r "$_p" ]] || continue
    [[ "$(stat -c %u "$_p" 2>/dev/null || true)" == "$_uid" ]] || continue
    _val=$(tr '\0' '\n' < "$_p" 2>/dev/null | sed -n 's/^DBUS_SESSION_BUS_ADDRESS=//p' | head -n1 || true)
    if [[ -n "$_val" ]]; then
      echo "$_val"
      return 0
    fi
  done
  return 1
}

run_user_gsettings() {
  local _u="$1" _uid="$2" _home="$3"
  shift 3
  local _gs="gsettings"
  if ! command -v gsettings >/dev/null 2>&1; then
    if [[ -x "$_home/.guix-profile/bin/gsettings" ]]; then
      _gs="$_home/.guix-profile/bin/gsettings"
    else
      return 1
    fi
  fi
  local -a _envs=("HOME=${_home:-/tmp}" "USER=$_u" "LOGNAME=$_u")
  if [[ -n "$_uid" && -d "/run/user/$_uid" ]]; then
    _envs+=("XDG_RUNTIME_DIR=/run/user/$_uid")
  fi
  local _bus
  _bus=$(detect_user_dbus_bus "$_uid" || true)
  [[ -n "$_bus" ]] && _envs+=("DBUS_SESSION_BUS_ADDRESS=$_bus")
  if [[ -d "$_home/.guix-profile/share" ]]; then
    _envs+=("XDG_DATA_DIRS=$_home/.guix-profile/share:/run/current-system/profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}")
  fi
  if [[ -d "$_home/.guix-profile/lib/gio/modules" ]]; then
    _envs+=("GIO_EXTRA_MODULES=$_home/.guix-profile/lib/gio/modules:/run/current-system/profile/lib/gio/modules")
  fi
  local -a _cmd=("$_gs" "$@")
  if [[ -z "$_bus" ]] && [[ "${1:-}" == "set" || "${1:-}" == "reset" ]] && command -v dbus-run-session >/dev/null 2>&1; then
    _cmd=(dbus-run-session -- "$_gs" "$@")
  fi
  if command -v runuser >/dev/null 2>&1; then
    runuser -u "$_u" -- env "${_envs[@]}" "${_cmd[@]}" </dev/null
  elif command -v sudo >/dev/null 2>&1; then
    sudo -u "$_u" env "${_envs[@]}" "${_cmd[@]}" </dev/null
  else
    local _q_cmd="" _item _esc
    for _item in "${_envs[@]}" "${_cmd[@]}"; do
      _esc=$(printf '%s' "$_item" | sed "s/'/'\\\\''/g")
      _q_cmd="${_q_cmd:+${_q_cmd} }'${_esc}'"
    done
    su -s /bin/sh -c "env $_q_cmd" "$_u" </dev/null
  fi
}

_proc_matches_uid() {
  local _uid="$1" _proc="$2" _pdir _pid _puid _pname _pcmd
  for _pdir in /proc/[0-9]*; do
    [[ -r "$_pdir/status" ]] || continue
    _puid=$(awk '/^Uid:/ {print $2; exit}' "$_pdir/status" 2>/dev/null || true)
    [[ "$_puid" == "$_uid" ]] || continue
    _pid="${_pdir#/proc/}"
    if [[ ${#_proc} -gt 15 ]]; then
      _pcmd=$(tr '\0' ' ' < "$_pdir/cmdline" 2>/dev/null || true)
      if printf '%s\n' "$_pcmd" | grep -qE "(^|/)${_proc}([[:space:]]|$)"; then
        echo "$_pid"
      fi
    else
      _pname=$(awk '/^Name:/ {print $2; exit}' "$_pdir/status" 2>/dev/null || true)
      [[ "$_pname" == "$_proc" ]] && echo "$_pid"
    fi
  done
}

proc_running() {
  local _uid="$1" _proc="$2"
  if command -v pgrep >/dev/null 2>&1 && pgrep -V >/dev/null 2>&1; then
    if [[ ${#_proc} -gt 15 ]]; then
      pgrep -u "$_uid" -f "(^|/)${_proc}([[:space:]]|$)" >/dev/null 2>&1
    else
      pgrep -u "$_uid" -x "$_proc" >/dev/null 2>&1
    fi
  else
    [[ -n "$(_proc_matches_uid "$_uid" "$_proc")" ]]
  fi
}

proc_kill() {
  local _uid="$1" _proc="$2" _sig="${3:-}"
  if command -v pkill >/dev/null 2>&1 && pkill -V >/dev/null 2>&1; then
    if [[ ${#_proc} -gt 15 ]]; then
      pkill ${_sig:+"$_sig"} -u "$_uid" -f "(^|/)${_proc}([[:space:]]|$)" 2>/dev/null || true
    else
      pkill ${_sig:+"$_sig"} -u "$_uid" -x "$_proc" 2>/dev/null || true
    fi
  else
    local _pid
    for _pid in $(_proc_matches_uid "$_uid" "$_proc"); do
      kill ${_sig:+"$_sig"} "$_pid" 2>/dev/null || true
    done
  fi
}

detect_desktop() {
  local user="$1" uid d ds="" env_out sid wm
  d="${XDG_CURRENT_DESKTOP:-}"
  [[ -n "$d" ]] && { echo "$d"; return; }
  uid=$(id -u "$user" 2>/dev/null || echo "")
  if [[ -n "$uid" && -S "/run/user/$uid/bus" ]] && command -v systemctl >/dev/null 2>&1; then
    env_out=$(run_as_user_sh "$user" 'systemctl --user show-environment 2>/dev/null' || true)
    d=$(printf '%s\n' "$env_out" | sed -n 's/^XDG_CURRENT_DESKTOP=//p' | head -n 1 || true)
    [[ -n "$d" ]] && { echo "$d"; return; }
    ds=$(printf '%s\n' "$env_out" | sed -n 's/^DESKTOP_SESSION=//p' | head -n 1 || true)
    if [[ -n "$ds" && ! "$ds" =~ ^(lightdm-xsession|default|xinitrc|xsession)$ ]]; then
      echo "$ds"; return
    fi
  fi
  if command -v loginctl >/dev/null 2>&1; then
    for sid in $(loginctl list-sessions --no-legend 2>/dev/null | awk -v u="$user" '$3==u {print $1}' || true); do
      d=$(loginctl show-session "$sid" -p Desktop --value 2>/dev/null || true)
      [[ -n "$d" ]] && { echo "$d"; return; }
    done
  fi
  d=$(run_as_user_sh "$user" 'printf "%s\n" "${XDG_CURRENT_DESKTOP:-}"' 2>/dev/null | head -n 1 || true)
  [[ -n "$d" ]] && { echo "$d"; return; }
  if [[ -n "$uid" ]]; then
    if proc_running "$uid" "plasmashell"; then echo "KDE"; return; fi
    if proc_running "$uid" "gnome-shell"; then echo "GNOME"; return; fi
    if proc_running "$uid" "xfce4-session"; then echo "XFCE"; return; fi
    if proc_running "$uid" "mate-session"; then echo "MATE"; return; fi
    if proc_running "$uid" "lxqt-session"; then echo "LXQt"; return; fi
    for wm in openbox bspwm i3 sway Hyprland icewm fluxbox jwm; do
      if proc_running "$uid" "$wm"; then
        echo "$wm"; return
      fi
    done
  fi
  [[ -n "$ds" ]] && { echo "$ds"; return; }
  d=$(run_as_user_sh "$user" 'printf "%s\n" "${DESKTOP_SESSION:-}"' 2>/dev/null | head -n 1 || true)
  [[ -n "$d" ]] && { echo "$d"; return; }
  echo "unknown"
}

detect_session_type() {
  local user="${1:-}"
  local uid="${2:-}"
  local st="${XDG_SESSION_TYPE:-}"
  if [[ -n "$st" && "$st" != "unspecified" && "$st" != "tty" ]]; then
    echo "$st"
    return
  fi
  if [[ -n "$user" ]] && command -v loginctl >/dev/null 2>&1; then
    local sid
    for sid in $(loginctl list-sessions --no-legend 2>/dev/null | awk -v u="$user" '$3==u {print $1}' || true); do
      st=$(loginctl show-session "$sid" -p Type --value 2>/dev/null || true)
      if [[ "$st" == "wayland" || "$st" == "x11" || "$st" == "mir" ]]; then
        echo "$st"
        return
      fi
    done
  fi
  if { [[ -n "$uid" ]] && ls "/run/user/$uid"/wayland-* >/dev/null 2>&1; } || [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    echo "wayland"
    return
  fi
  if [[ -n "$uid" ]] && { proc_running "$uid" "kwin_wayland" || proc_running "$uid" "sway" || proc_running "$uid" "Hyprland"; }; then
    echo "wayland"
    return
  fi
  if [[ -n "${DISPLAY:-}" ]] || ls /tmp/.X11-unix/X* >/dev/null 2>&1; then
    echo "x11"
    return
  fi
  echo "unknown"
}

is_gnome_shell_desktop() {
  local d="${1,,}"
  [[ "$d" == *"gnome"* && "$d" != *"budgie"* && "$d" != *"flashback"* && "$d" != *"cinnamon"* && "$d" != *"mate"* && "$d" != *"cosmic"* ]]
}

detect_existing_ime() {
  local uid="$1"
  local desktop="${2:-}"
  local is_gnome=false
  [[ "${desktop,,}" == *"gnome"* ]] && is_gnome=true
  local found=()
  local im status is_running
  for im in fcitx5 fcitx ibus-daemon kime; do
    is_running=false
    if proc_running "$uid" "$im"; then
      is_running=true
    fi
    if command -v "$im" >/dev/null 2>&1 || [[ "$is_running" == "true" ]]; then
      if [[ "$im" == "ibus-daemon" && "$is_running" == "true" && "$is_gnome" == "true" ]]; then
        if proc_running "$uid" "ibus-engine-hangul"; then
          status=$(msg "실행 중 · GNOME 기본 내장, ibus-hangul 활성" "running - GNOME built-in, ibus-hangul active")
        else
          status=$(msg "실행 중 · GNOME 기본 내장" "running - GNOME built-in")
        fi
      elif [[ "$is_running" == "true" ]]; then
        status=$(msg "실행 중" "running")
      else
        status=$(msg "설치됨" "installed")
      fi
      found+=("$im ($status)")
    fi
  done
  if [[ ${#found[@]} -eq 0 ]]; then
    msg "감지된 입력기 없음" "none detected"
  else
    local out="" item
    for item in "${found[@]}"; do
      out="${out:+$out, }$item"
    done
    echo "$out"
  fi
}

has_conflicting_ime() {
  local target_ime="$1"
  local existing_ime="$2"
  case "$target_ime" in
    fcitx5)
      [[ "$existing_ime" == *"ibus-daemon"* || "$existing_ime" == *"kime"* || "$existing_ime" == *"fcitx ("* ]] && return 0
      ;;
    ibus)
      [[ "$existing_ime" == *"fcitx5"* || "$existing_ime" == *"fcitx ("* || "$existing_ime" == *"kime"* ]] && return 0
      ;;
    kime)
      [[ "$existing_ime" == *"fcitx5"* || "$existing_ime" == *"fcitx ("* || "$existing_ime" == *"ibus-daemon"* ]] && return 0
      ;;
  esac
  return 1
}

will_configure_kde() {
  local target_home="$1"
  local desktop="$2"
  if [[ "$desktop" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]] || \
     [[ "${XDG_CURRENT_DESKTOP:-}" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
    echo "true"
  elif [[ -z "$desktop" || "$desktop" == "unknown" ]] && {
       command -v plasmashell >/dev/null 2>&1 || \
       command -v kwin_wayland >/dev/null 2>&1 || \
       command -v kwriteconfig6 >/dev/null 2>&1 || \
       command -v kwriteconfig5 >/dev/null 2>&1 || \
       [[ -f "$target_home/.config/kwinrc" ]]; }; then
    echo "true"
  else
    echo "false"
  fi
}

detect_mandriva_pkg_mgr() {
  if command -v dnf >/dev/null 2>&1; then
    echo "dnf"
  elif command -v urpmi >/dev/null 2>&1; then
    echo "urpmi"
  elif command -v apt-get >/dev/null 2>&1; then
    echo "apt-get"
  else
    err "$(msg "지원되는 패키지 관리자(dnf / urpmi / apt-get)를 찾지 못했습니다." "No supported package manager found (dnf / urpmi / apt-get).")"
  fi
}

is_readable_tty_fd() {
  local _fd="$1" _k="" _v="" _flags=""
  [[ -t "$_fd" ]] || return 1
  if [[ -r "/proc/self/fdinfo/$_fd" ]]; then
    while read -r _k _v _; do
      if [[ "$_k" == "flags:" ]]; then
        _flags="$_v"
        break
      fi
    done < "/proc/self/fdinfo/$_fd"
    [[ -n "$_flags" && "$_flags" =~ ^[0-7]+$ ]] || return 1
    if (( (8#$_flags & 3) == 0 || (8#$_flags & 3) == 2 )); then
      return 0
    fi
    return 1
  fi
  return 1
}

resolve_confirm_tty() {
  _CONFIRM_TTY_MODE=""
  if ( : </dev/tty ) 2>/dev/null; then
    _CONFIRM_TTY_MODE="devtty"
    return 0
  fi
  if [[ -t 0 ]]; then
    _CONFIRM_TTY_MODE="fd0"
    return 0
  fi
  if is_readable_tty_fd 1; then
    _CONFIRM_TTY_MODE="fd1"
    return 0
  fi
  if is_readable_tty_fd 2; then
    _CONFIRM_TTY_MODE="fd2"
    return 0
  fi
  local _t1="" _t2="" _tpath=""
  if [[ -t 1 ]]; then
    exec 9<&1
    _t1=$(readlink /proc/self/fd/9 2>/dev/null || tty <&9 2>/dev/null || true)
    exec 9<&-
    [[ "$_t1" == /* && -c "$_t1" ]] || _t1=""
  fi
  if [[ -t 2 ]]; then
    exec 9<&2
    _t2=$(readlink /proc/self/fd/9 2>/dev/null || tty <&9 2>/dev/null || true)
    exec 9<&-
    [[ "$_t2" == /* && -c "$_t2" ]] || _t2=""
  fi
  if [[ -n "$_t1" && "$_t1" == "$_t2" ]]; then
    _tpath="$_t1"
  elif [[ ! -r /proc/self/fdinfo/1 && -n "$_t1" ]]; then
    _tpath="$_t1"
  elif [[ ! -r /proc/self/fdinfo/2 && -n "$_t2" ]]; then
    _tpath="$_t2"
  fi
  if [[ -n "$_tpath" ]] && ( : <"$_tpath" ) 2>/dev/null; then
    _CONFIRM_TTY_MODE="path:$_tpath"
    return 0
  fi
  return 1
}

print_preflight_summary_and_confirm() {
  local pretty_name="$1"
  local family="$2"
  local target_user="$3"
  local target_uid="$4"
  local target_home="$5"
  local desktop="$6"
  local session_type="$7"
  local existing_ime="$8"
  local mandriva_pkg_mgr="${9:-}"

  while true; do
    local fcitx5_note=""
    if [[ -f "$target_home/.config/fcitx5/profile" || -f "$target_home/.config/fcitx5/config" ]]; then
      fcitx5_note=$(msg " (기존 파일 덮어쓰기)" " (will overwrite existing)")
    else
      fcitx5_note=$(msg " (신규 생성)" " (new)")
    fi

    local ime_display=""
    local alt_imes=()
    if [[ "$SELECTED_IME" == "ibus" ]]; then
      if [[ "$RECOMMENDED_IME" == "ibus" ]]; then
        if [[ "$family" == "rhel-family" ]]; then
          if [[ "$CAN_USE_KIME" == "true" ]]; then
            ime_display=$(msg "ibus-hangul (RHEL 계열 권장 / kime 변경 가능)" "ibus-hangul (recommended for RHEL / switchable to kime)")
          else
            ime_display=$(msg "ibus-hangul (RHEL 계열 권장)" "ibus-hangul (recommended for RHEL)")
          fi
        elif [[ "$family" == "solus" ]]; then
          ime_display=$(msg "ibus-hangul (Solus 권장 — 공식 저장소 표준)" "ibus-hangul (recommended for Solus — official repo standard)")
        elif [[ "$family" == "guix" ]]; then
          ime_display=$(msg "ibus-hangul (Guix 권장 — guix pull 없이 즉시 설치 / fcitx5 변경 가능)" "ibus-hangul (recommended for Guix — installs without guix pull / switchable to fcitx5)")
        elif [[ "$IS_ANTIX" == "true" ]]; then
          ime_display=$(msg "ibus-hangul (antiX 권장 / fcitx5·kime 변경 가능)" "ibus-hangul (recommended for antiX / switchable to fcitx5/kime)")
        elif [[ "$GNOME_IBUS_RECOMMENDED" == "true" ]]; then
          [[ "$CAN_USE_FCITX5" == "true" ]] && alt_imes+=("fcitx5")
          [[ "$CAN_USE_KIME" == "true" ]] && alt_imes+=("kime")
          if [[ ${#alt_imes[@]} -gt 0 ]]; then
            local alt_joined
            alt_joined=$(IFS=/; echo "${alt_imes[*]}")
            ime_display=$(msg "ibus-hangul (GNOME 내장 ibus-daemon 감지 → 권장 / ${alt_joined} 변경 가능)" "ibus-hangul (GNOME built-in ibus-daemon detected — recommended / switchable to ${alt_joined})")
          else
            ime_display=$(msg "ibus-hangul (GNOME 내장 ibus-daemon 감지 → 권장)" "ibus-hangul (GNOME built-in ibus-daemon detected — recommended)")
          fi
        else
          ime_display=$(msg "ibus-hangul (권장)" "ibus-hangul (recommended)")
        fi
      else
        ime_display=$(msg "ibus-hangul (사용자 선택 / 기본 권장: fcitx5-hangul)" "ibus-hangul (user selected / recommended: fcitx5-hangul)")
      fi
    elif [[ "$SELECTED_IME" == "kime" ]]; then
      if [[ "$RECOMMENDED_IME" == "ibus" ]]; then
        ime_display=$(msg "kime (사용자 선택 / 기본 권장: ibus-hangul)" "kime (user selected / recommended: ibus-hangul)")
      else
        ime_display=$(msg "kime (사용자 선택 / 기본 권장: fcitx5-hangul)" "kime (user selected / recommended: fcitx5-hangul)")
      fi
    else
      if [[ "$RECOMMENDED_IME" == "fcitx5" ]]; then
        [[ "$CAN_USE_IBUS" == "true" ]] && alt_imes+=("ibus")
        [[ "$CAN_USE_KIME" == "true" ]] && alt_imes+=("kime")
        if [[ ${#alt_imes[@]} -gt 0 ]]; then
          local alt_joined
          alt_joined=$(IFS=/; echo "${alt_imes[*]}")
          ime_display=$(msg "fcitx5-hangul (이 환경 권장 / ${alt_joined} 변경 가능)" "fcitx5-hangul (recommended / switchable to ${alt_joined})")
        else
          ime_display=$(msg "fcitx5-hangul (권장)" "fcitx5-hangul (recommended)")
        fi
      else
        ime_display=$(msg "fcitx5-hangul (사용자 선택 / 기본 권장: ibus-hangul)" "fcitx5-hangul (user selected / recommended: ibus-hangul)")
      fi
    fi

    local kde_will_cfg="false"
    local cutefish_wl_cfg
    cutefish_wl_cfg=$(is_cutefish_wayland "$session_type" "$desktop")
    local pkg_summary=""
    local cfg_summary=""
    local extra_warn=""

    if [[ "$SELECTED_IME" == "kime" ]]; then
      local kime_script_name
      kime_script_name=$(resolve_kime_script_name "$family")
      case "$family" in
        debian-family)
          pkg_summary=$(msg \
            "   - 계열 전용 kime 스크립트 실행: scripts/kime/${kime_script_name}\n   - 최신 Riey/kime 릴리스에서 OS 호환 .deb 자동 탐지·다운로드 후 apt-get install" \
            "   - Execute family kime script: scripts/kime/${kime_script_name}\n   - Auto-detect & download matching Riey/kime .deb release and install via apt-get")
          ;;
        arch-family)
          pkg_summary=$(msg \
            "   - 계열 전용 kime 스크립트 실행: scripts/kime/${kime_script_name}\n   - Arch AUR(kime-bin / kime-git / kime) 빌드 및 설치 (미설치 시)" \
            "   - Execute family kime script: scripts/kime/${kime_script_name}\n   - Build and install kime from Arch AUR (if not already installed)")
          ;;
        fedora)
          pkg_summary=$(msg \
            "   - 계열 전용 kime 스크립트 실행: scripts/kime/${kime_script_name}\n   - Fedora COPR(toroidalfox/kime) 활성화 및 dnf install kime" \
            "   - Execute family kime script: scripts/kime/${kime_script_name}\n   - Enable Fedora COPR (toroidalfox/kime) and install kime via dnf")
          ;;
        rhel-family)
          pkg_summary=$(msg \
            "   - 계열 전용 kime 스크립트 실행: scripts/kime/${kime_script_name}\n   - CRB 저장소 활성화, 빌드 의존성 설치 후 Riey/kime 최신 릴리스 소스 빌드·설치" \
            "   - Execute family kime script: scripts/kime/${kime_script_name}\n   - Enable CRB repo, install build dependencies, and build Riey/kime from source")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: RHEL 계열은 kime 공식 패키지가 없어 소스를 직접 컴파일합니다 (수 분 소요)." \
            " ${ICO_WARN} Note: EL distros build kime from source (may take several minutes).")
          ;;
        opensuse)
          pkg_summary=$(msg \
            "   - 계열 전용 kime 스크립트 실행: scripts/kime/${kime_script_name}\n   - zypper install kime (+ google-noto-sans-cjk-fonts 사용 가능 시)" \
            "   - Execute family kime script: scripts/kime/${kime_script_name}\n   - zypper install kime (+ google-noto-sans-cjk-fonts if available)")
          ;;
      esac
      cfg_summary=$(msg \
        "   - 기존 충돌 입력기(fcitx5/ibus) 자동 비활성화 및 kime 환경변수 설정(environment.d, /etc/environment 등)\n   - $target_home/.config/kime/config.yaml 생성(미존재 시), 자동시작 및 첫 로그인 1회 안내 등록\n   - 상세 설치 로그는 /var/log/install-kime-${kime_script_name%.sh}.log 에 별도 기록" \
        "   - Auto-disable conflicting IMEs (fcitx5/ibus) and configure kime env vars (environment.d, /etc/environment, etc.)\n   - Create $target_home/.config/kime/config.yaml (if missing), autostart & one-shot first-login guide\n   - Detailed install log written to /var/log/install-kime-${kime_script_name%.sh}.log")
      local kime_compat_msg
      kime_compat_msg=$(msg \
        " ${ICO_WARN} 주의: kime는 Wayland 네이티브 입력 프로토콜이나 최신 Qt6(Plasma 6 등) 지원이 불완전할 수 있습니다. (모든 앱 호환이 필요하면 fcitx5 권장)" \
        " ${ICO_WARN} Note: kime has incomplete support for native Wayland text-input and Qt6 (e.g., Plasma 6). For full compatibility, fcitx5 is recommended.")
      if [[ -n "$extra_warn" ]]; then
        extra_warn+="\n$kime_compat_msg"
      else
        extra_warn="$kime_compat_msg"
      fi
      if has_conflicting_ime "kime" "$existing_ime"; then
        local ime_conflict_msg
        ime_conflict_msg=$(msg \
          " ${ICO_WARN} 참고: 기존 입력기($existing_ime)가 감지되었습니다. 기존 입력기 설정(자동시작·서비스·환경변수)을 자동으로 비활성화합니다." \
          " ${ICO_WARN} Note: Existing IME ($existing_ime) detected. Conflicting IME settings (autostart, user services, environment variables) will be automatically disabled.")
        extra_warn+="\n$ime_conflict_msg"
      fi
      if [[ "$cutefish_wl_cfg" == "true" ]]; then
        cfg_summary+="\n"$(msg \
          "   - Cutefish Wayland 입력기 자동 전환: $target_home/.config/cutefish/compositor.conf ([InputMethod] inputMethod=kime.desktop) 및 중복 autostart/im-config 정리" \
          "   - Cutefish Wayland input method: $target_home/.config/cutefish/compositor.conf ([InputMethod] inputMethod=kime.desktop) & duplicate autostart/im-config cleanup")
      fi
      if is_gnome_shell_desktop "$desktop"; then
        case "$family" in
          debian-family|fedora|rhel-family)
            pkg_summary+="\n"$(msg \
              "   - GNOME 상단바 트레이 확장(저장소 제공 시): gnome-shell-extension-appindicator" \
              "   - GNOME top-bar tray extension (if available in repo): gnome-shell-extension-appindicator")
            cfg_summary+="\n"$(msg \
              "   - GNOME Shell AppIndicator 확장 활성화(gsettings) 및 kime 아이콘 흰색 설정(indicator.icon_color: White)" \
              "   - Enable GNOME Shell AppIndicator extension (gsettings) & set white kime tray icon (indicator.icon_color: White)")
            ;;
          *)
            cfg_summary+="\n"$(msg \
              "   - GNOME Shell AppIndicator 확장 확인(설치 시 자동 활성화) 및 kime 아이콘 흰색 설정(indicator.icon_color: White)" \
              "   - Check GNOME Shell AppIndicator extension (auto-enable if installed) & set white kime tray icon (indicator.icon_color: White)")
            ;;
        esac
      fi
    elif [[ "$SELECTED_IME" == "ibus" ]]; then
      case "$family" in
        debian-family)
          pkg_summary=$(msg \
            "   - apt-get update && apt-get install: ibus, ibus-hangul, im-config, fonts-noto-cjk (+ ibus-gtk/gtk3/gtk4/ibus-wayland 사용 가능 시)" \
            "   - apt-get update && apt-get install: ibus, ibus-hangul, im-config, fonts-noto-cjk (+ ibus-gtk/gtk3/gtk4/ibus-wayland if available)")
          cfg_summary=$(msg \
            "   - im-config -n ibus 적용 및 ibus write-cache\n   - GNOME/ibus 입력 소스('hangul') 및 preload-engines 등록(gsettings), fcitx5 사용자 서비스 비활성화\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xsessionrc, /etc/environment (비-GNOME/non-systemd)\n   - 비-GNOME/WM 자동시작 및 첫 로그인 1회 안내 등록" \
            "   - Run im-config -n ibus and ibus write-cache\n   - Configure GNOME/ibus input sources ('hangul') & preload-engines (gsettings), disable fcitx5 user service\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xsessionrc, /etc/environment (non-GNOME/non-systemd)\n   - Non-GNOME/WM autostart and one-shot first-login guide")
          ;;
        vanilla)
          pkg_summary="   - abroot pkg add: ibus, ibus-hangul, im-config, fonts-noto-cjk"
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME 입력 소스('hangul') 및 preload-engines 등록(gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xsessionrc\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME input sources ('hangul') & preload-engines (gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xsessionrc\n   - One-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: 불변 OS(ABRoot)이므로 설치 완료 후 반드시 재부팅이 필요합니다." \
            " ${ICO_WARN} Note: Immutable OS (ABRoot) - a system reboot will be required after installation.")
          ;;
        arch-family)
          pkg_summary=$(msg \
            "   - pacman -Syu --needed: ibus, ibus-hangul, noto-fonts-cjk (미설치 시 부분 업그레이드 방지를 위해 전체 업그레이드 포함)" \
            "   - pacman -Syu --needed: ibus, ibus-hangul, noto-fonts-cjk (if missing; includes full upgrade to prevent Arch partial upgrades)")
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings), fcitx5 사용자 서비스 비활성화\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings), disable fcitx5 user service\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          ;;
        steamos)
          pkg_summary=$(msg \
            "   - steamos-readonly 임시 해제 → pacman-key init/populate →\n     pacman -Sy --needed: ibus, ibus-hangul, noto-fonts-cjk\n   - 설치 후 steamos-readonly 다시 활성화" \
            "   - Temporarily run steamos-readonly disable → pacman-key init/populate →\n     pacman -Sy --needed: ibus, ibus-hangul, noto-fonts-cjk\n   - Re-enable steamos-readonly after completion")
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: SteamOS 루트 파일시스템 읽기 전용 상태를 일시 해제했다가 복구합니다." \
            " ${ICO_WARN} Note: SteamOS read-only rootfs will be temporarily unlocked and restored.")
          ;;
        fedora)
          pkg_summary=$(msg \
            "   - dnf install: ibus, ibus-hangul, ibus-setup, google-noto-sans-cjk-ttc-fonts (또는 google-noto-cjk-fonts)" \
            "   - dnf install: ibus, ibus-hangul, ibus-setup, google-noto-sans-cjk-ttc-fonts (or google-noto-cjk-fonts)")
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - alternatives --set xinputrc (ibus.conf 있는 경우), ibus 서비스 활성화 / fcitx5 비활성화\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile(또는 ~/.profile)\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - alternatives --set xinputrc (if ibus.conf exists), enable ibus / disable fcitx5 user service\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile (or ~/.profile)\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          ;;
        fedora-atomic)
          pkg_summary="   - rpm-ostree install --idempotent --allow-inactive: ibus, ibus-hangul, ibus-setup, google-noto-sans-cjk-ttc-fonts"
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings), fcitx5 사용자 서비스 비활성화\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile(또는 ~/.profile)\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings), disable fcitx5 user service\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile (or ~/.profile)\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: 불변 OS(rpm-ostree)이므로 설치 완료 후 반드시 재부팅이 필요합니다." \
            " ${ICO_WARN} Note: Immutable OS (rpm-ostree) - a system reboot will be required after installation.")
          ;;
        opensuse|opensuse-transactional)
          if [[ "$family" == "opensuse-transactional" ]]; then
            pkg_summary="   - zypper refresh && transactional-update pkg install: ibus, ibus-hangul, google-noto-sans-cjk-fonts"
            extra_warn=$(msg \
              " ${ICO_WARN} 참고: Transactional OS이므로 설치 완료 후 반드시 재부팅이 필요합니다." \
              " ${ICO_WARN} Note: Transactional OS - a system reboot will be required after installation.")
          else
            pkg_summary="   - zypper install: ibus, ibus-hangul, google-noto-sans-cjk-fonts"
          fi
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - alternatives --set xinputrc (ibus.conf 있는 경우), ibus 서비스 활성화 / fcitx5 비활성화\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile(또는 ~/.profile)\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - alternatives --set xinputrc (if ibus.conf exists), enable ibus / disable fcitx5 user service\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile (or ~/.profile)\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          ;;
        rhel-family)
          pkg_summary=$(msg \
            "   - dnf install: ibus-hangul, ibus-setup, google-noto-sans-cjk-ttc-fonts (또는 google-noto-cjk-fonts)" \
            "   - dnf install: ibus-hangul, ibus-setup, google-noto-sans-cjk-ttc-fonts (or google-noto-cjk-fonts)")
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME 입력 소스('hangul') 및 preload-engines 등록(gsettings), ibus-daemon 재시작\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile(또는 ~/.profile)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME input sources ('hangul') & preload-engines (gsettings), restart ibus-daemon\n   - $target_home/.config/environment.d/ibus.conf, ~/.bash_profile (or ~/.profile)\n   - One-shot first-login guide")
          ;;
        void)
          pkg_summary="   - xbps-install -Sy: ibus, ibus-hangul, noto-fonts-cjk"
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          ;;
        alpine)
          pkg_summary=$(msg \
            "   - apk update && apk add: ibus, ibus-hangul, font-noto-cjk (+ 사용 가능한 ibus-gtk3/gtk4)" \
            "   - apk update && apk add: ibus, ibus-hangul, font-noto-cjk (+ available ibus-gtk3/gtk4)")
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - /etc/environment, $target_home/.config/environment.d/ibus.conf, $target_home/.profile, $target_home/.xprofile\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;) 및 Sway/WM 설정\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - /etc/environment, $target_home/.config/environment.d/ibus.conf, $target_home/.profile, $target_home/.xprofile\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;) & Sway/WM config\n   - One-shot first-login guide")
          ;;
        solus)
          pkg_summary="   - eopkg update-repo && eopkg install -y: ibus, ibus-hangul, font-noto-cjk"
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - $target_home/.config/environment.d/ibus.conf, /etc/environment\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - $target_home/.config/environment.d/ibus.conf, /etc/environment\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: Solus 첫 설치 시 eopkg safety switch로 핵심 패키지(system.base) 업그레이드 및 font-noto-cjk 다운로드가 함께 진행되어 수 분 이상 걸릴 수 있습니다." \
            " ${ICO_WARN} Note: On a fresh Solus install, eopkg's safety switch upgrades core packages (system.base) alongside font-noto-cjk, which may take several minutes.")
          ;;
        gentoo)
          pkg_summary=$(msg \
            "   - (트리 미동기화 시 emerge-webrsync) emerge --noreplace: app-i18n/ibus, app-i18n/ibus-hangul" \
            "   - (emerge-webrsync if tree missing) emerge --noreplace: app-i18n/ibus, app-i18n/ibus-hangul")
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - 비-GNOME 데스크톱 시 $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings)\n   - $target_home/.config/environment.d/ibus.conf, $target_home/.xprofile\n   - Non-GNOME desktop: $target_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;)\n   - One-shot first-login guide")
          ;;
        guix)
          pkg_summary="   - su - $target_user: guix install ibus ibus-hangul font-google-noto-sans-cjk glib:bin dconf"
          cfg_summary=$(msg \
            "   - ibus write-cache, GNOME/ibus 입력 소스 등록(gsettings/dconf)\n   - ~/.bash_profile 및 ~/.profile 세션별(GNOME·KDE Wayland / Sway / X11 DE·WM) 동적 환경변수·자동실행 추가\n   - Xfce/MATE/Plasma X11용 $target_home/.config/autostart/ibus-daemon.desktop, Sway/KDE Plasma Wayland 자동 설정\n   - 첫 로그인 1회 안내 등록" \
            "   - ibus write-cache, configure GNOME/ibus input sources (gsettings/dconf)\n   - Append session-aware env & X11 WM autostart (GNOME/KDE Wayland, Sway, X11 DE/WM) to ~/.bash_profile & ~/.profile\n   - $target_home/.config/autostart/ibus-daemon.desktop (Xfce/MATE/Plasma X11), Sway & KDE Plasma Wayland config\n   - One-shot first-login guide")
          ;;
      esac

      if has_conflicting_ime "ibus" "$existing_ime"; then
        local ime_conflict_msg
        ime_conflict_msg=$(msg \
          " ${ICO_WARN} 참고: 기존 입력기($existing_ime)가 감지되었습니다. 기존 입력기가 새 입력기와 충돌할 수 있으므로 기존 입력기 설정(자동시작·서비스·환경변수)을 자동으로 비활성화하겠습니다." \
          " ${ICO_WARN} Note: Existing IME ($existing_ime) detected. Since existing IMEs may conflict with the new input method, conflicting IME settings (autostart, user services, and environment variables) will be automatically disabled.")
        if [[ -n "$extra_warn" ]]; then
          extra_warn+="\n$ime_conflict_msg"
        else
          extra_warn="$ime_conflict_msg"
        fi
      fi
      if [[ "$desktop" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] && "$session_type" == "wayland" ]]; then
        local kde_ibus_warn
        kde_ibus_warn=$(msg \
          " ${ICO_WARN} 참고: KDE Plasma Wayland 환경에서는 IBus보다 Fcitx 5가 더 안정적으로 권장됩니다." \
          " ${ICO_WARN} Note: On KDE Plasma Wayland, Fcitx 5 is generally recommended over IBus.")
        if [[ -n "$extra_warn" ]]; then
          extra_warn+="\n$kde_ibus_warn"
        else
          extra_warn="$kde_ibus_warn"
        fi
      fi
      if [[ "$cutefish_wl_cfg" == "true" ]]; then
        cfg_summary+="\n"$(msg \
          "   - Cutefish Wayland 입력기 자동 전환: $target_home/.config/cutefish/compositor.conf ([InputMethod] inputMethod=org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop), im-config -n none 및 중복 autostart 정리" \
          "   - Cutefish Wayland input method: $target_home/.config/cutefish/compositor.conf ([InputMethod] inputMethod=org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop), im-config -n none & duplicate autostart cleanup")
      fi
      local ibus_kde_will ibus_kde6_wl
      ibus_kde_will=$(will_configure_kde "$target_home" "$desktop")
      ibus_kde6_wl=$(is_kde6_wayland "$ibus_kde_will" "$session_type" "$desktop")
      if [[ "$ibus_kde6_wl" == "true" ]]; then
        cfg_summary+="\n"$(msg \
          "   - KDE Plasma 6 Wayland 안전 모드: $target_home/.config/kwinrc 가상 키보드(IBus Wayland) 자동 설정, 안전 환경변수(QT_IM_MODULES=\"wayland;ibus\", XMODIFIERS=@im=ibus), im-config -n none(Debian) 및 중복 ibus-daemon 자동시작 방지" \
          "   - KDE Plasma 6 Wayland safe mode: auto-configure $target_home/.config/kwinrc Virtual Keyboard (IBus Wayland), safe env (QT_IM_MODULES=\"wayland;ibus\", XMODIFIERS=@im=ibus), im-config -n none (Debian), and prevent duplicate ibus-daemon autostart")
      fi
    else
      kde_will_cfg=$(will_configure_kde "$target_home" "$desktop")
      local kde6_wl_cfg
      kde6_wl_cfg=$(is_kde6_wayland "$kde_will_cfg" "$session_type" "$desktop")
      case "$family" in
        debian-family)
          pkg_summary=$(msg \
            "   - apt-get update 실행 후 레거시 fcitx(4.x) 제거 및 autoremove --purge\n   - apt-get install: fcitx5, fcitx5-hangul, fcitx5-config-qt,\n     fcitx5-frontend-gtk3/gtk4/qt5/qt6, fonts-noto-cjk" \
            "   - apt-get update, purge legacy fcitx(4.x) + autoremove --purge\n   - apt-get install: fcitx5, fcitx5-hangul, fcitx5-config-qt,\n     fcitx5-frontend-gtk3/gtk4/qt5/qt6, fonts-noto-cjk")
          cfg_summary=$(msg \
            "   - im-config -n fcitx5 적용 및 데스크톱 단축키 충돌 해제(gsettings)\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xsessionrc\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - Run im-config -n fcitx5 and clear desktop input-source shortcut conflicts (gsettings)\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xsessionrc\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: 기존 fcitx 4.x 패키지 및 미사용 의존성(autoremove)이 제거됩니다." \
            " ${ICO_WARN} Note: Legacy fcitx 4.x packages and unused dependencies (autoremove) will be removed.")
          ;;
        arch-family)
          pkg_summary=$(msg \
            "   - pacman -Syu --needed: fcitx5-im, fcitx5-hangul, fcitx5-configtool,\n     fcitx5-gtk, fcitx5-qt, noto-fonts-cjk (미설치 시 부분 업그레이드 방지를 위해 전체 업그레이드 포함)" \
            "   - pacman -Syu --needed: fcitx5-im, fcitx5-hangul, fcitx5-configtool,\n     fcitx5-gtk, fcitx5-qt, noto-fonts-cjk (if missing; includes full upgrade to prevent Arch partial upgrades)")
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop, systemctl --user enable fcitx5\n   - 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop, systemctl --user enable fcitx5\n   - One-shot first-login guide")
          ;;
        steamos)
          pkg_summary=$(msg \
            "   - steamos-readonly 임시 해제 → pacman-key init/populate →\n     pacman -Sy --needed: fcitx5-im, fcitx5-hangul, fcitx5-configtool, fcitx5-gtk, fcitx5-qt, noto-fonts-cjk\n   - 설치 후 steamos-readonly 다시 활성화" \
            "   - Temporarily run steamos-readonly disable → pacman-key init/populate →\n     pacman -Sy --needed: fcitx5-im, fcitx5-hangul, fcitx5-configtool, fcitx5-gtk, fcitx5-qt, noto-fonts-cjk\n   - Re-enable steamos-readonly after completion")
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: SteamOS 루트 파일시스템 읽기 전용 상태를 일시 해제했다가 복구합니다." \
            " ${ICO_WARN} Note: SteamOS read-only rootfs will be temporarily unlocked and restored.")
          ;;
        fedora)
          pkg_summary=$(msg \
            "   - dnf install: fcitx5, fcitx5-hangul, fcitx5-configtool, fcitx5-gtk, fcitx5-qt,\n     fcitx5-autostart, google-noto-sans-cjk-ttc-fonts (또는 google-noto-cjk-fonts)" \
            "   - dnf install: fcitx5, fcitx5-hangul, fcitx5-configtool, fcitx5-gtk, fcitx5-qt,\n     fcitx5-autostart, google-noto-sans-cjk-ttc-fonts (or google-noto-cjk-fonts)")
          cfg_summary=$(msg \
            "   - alternatives --set xinputrc, /etc/X11/xinit/xinput.d/fcitx5.conf 수정, ibus 사용자 서비스 비활성화\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, ~/.bash_profile(또는 ~/.profile)\n   - 첫 로그인 1회 안내 등록" \
            "   - alternatives --set xinputrc, patch /etc/X11/xinit/xinput.d/fcitx5.conf, disable ibus user service\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, ~/.bash_profile (or ~/.profile)\n   - One-shot first-login guide")
          ;;
        fedora-atomic)
          pkg_summary=$(msg \
            "   - rpm-ostree install --idempotent --allow-inactive:\n     fcitx5, fcitx5-hangul, fcitx5-gtk, fcitx5-qt, fcitx5-configtool, fcitx5-autostart, google-noto-sans-cjk-ttc-fonts" \
            "   - rpm-ostree install --idempotent --allow-inactive:\n     fcitx5, fcitx5-hangul, fcitx5-gtk, fcitx5-qt, fcitx5-configtool, fcitx5-autostart, google-noto-sans-cjk-ttc-fonts")
          cfg_summary=$(msg \
            "   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf and one-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: 불변 OS(rpm-ostree)이므로 설치 완료 후 반드시 재부팅이 필요합니다." \
            " ${ICO_WARN} Note: Immutable OS (rpm-ostree) - a system reboot will be required after installation.")
          ;;
        vanilla)
          pkg_summary=$(msg \
            "   - abroot pkg add: fcitx5, fcitx5-hangul, fcitx5-config-qt,\n     fcitx5-frontend-gtk3/gtk4/qt5/qt6, fonts-noto-cjk" \
            "   - abroot pkg add: fcitx5, fcitx5-hangul, fcitx5-config-qt,\n     fcitx5-frontend-gtk3/gtk4/qt5/qt6, fonts-noto-cjk")
          cfg_summary=$(msg \
            "   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, $target_home/.config/autostart/fcitx5.desktop\n   - 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, $target_home/.config/autostart/fcitx5.desktop\n   - One-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: 불변 OS(ABRoot)이므로 설치 완료 후 반드시 재부팅이 필요합니다." \
            " ${ICO_WARN} Note: Immutable OS (ABRoot) - a system reboot will be required after installation.")
          ;;
        opensuse-transactional)
          pkg_summary=$(msg \
            "   - transactional-update pkg install: fcitx5, fcitx5-hangul, fcitx5-configtool\n     (+ 사용 가능한 fcitx5-gtk3/gtk4, fcitx5-qt5/qt6, google-noto-sans-cjk-fonts)" \
            "   - transactional-update pkg install: fcitx5, fcitx5-hangul, fcitx5-configtool\n     (+ available fcitx5-gtk3/gtk4, fcitx5-qt5/qt6, google-noto-sans-cjk-fonts)")
          cfg_summary=$(msg \
            "   - alternatives --set xinputrc, /etc/X11/xinit/xinput.d/fcitx5.conf 수정, ibus 사용자 서비스 비활성화\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, ~/.profile (또는 ~/.bash_profile, INPUT_METHOD=fcitx 포함)\n   - $target_home/.config/autostart/org.fcitx.Fcitx5.desktop (비-KDE6-Wayland) 및 첫 로그인 1회 안내 등록" \
            "   - alternatives --set xinputrc, patch /etc/X11/xinit/xinput.d/fcitx5.conf, disable ibus user service\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, ~/.profile (or ~/.bash_profile, incl. INPUT_METHOD=fcitx)\n   - $target_home/.config/autostart/org.fcitx.Fcitx5.desktop (non-KDE6-Wayland) and one-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: Transactional OS이므로 설치 완료 후 반드시 재부팅이 필요합니다." \
            " ${ICO_WARN} Note: Transactional OS - a system reboot will be required after installation.")
          ;;
        opensuse)
          pkg_summary=$(msg \
            "   - zypper install: fcitx5, fcitx5-hangul, fcitx5-configtool\n     (+ 사용 가능한 fcitx5-gtk3/gtk4, fcitx5-qt5/qt6, google-noto-sans-cjk-fonts)" \
            "   - zypper install: fcitx5, fcitx5-hangul, fcitx5-configtool\n     (+ available fcitx5-gtk3/gtk4, fcitx5-qt5/qt6, google-noto-sans-cjk-fonts)")
          cfg_summary=$(msg \
            "   - alternatives --set xinputrc, /etc/X11/xinit/xinput.d/fcitx5.conf 수정, ibus 사용자 서비스 비활성화\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, ~/.profile (또는 ~/.bash_profile, INPUT_METHOD=fcitx 포함)\n   - $target_home/.config/autostart/org.fcitx.Fcitx5.desktop (비-KDE6-Wayland) 및 첫 로그인 1회 안내 등록" \
            "   - alternatives --set xinputrc, patch /etc/X11/xinit/xinput.d/fcitx5.conf, disable ibus user service\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, ~/.profile (or ~/.bash_profile, incl. INPUT_METHOD=fcitx)\n   - $target_home/.config/autostart/org.fcitx.Fcitx5.desktop (non-KDE6-Wayland) and one-shot first-login guide")
          ;;
        void)
          pkg_summary="   - xbps-install -Sy: fcitx5, fcitx5-hangul, fcitx5-gtk+3, fcitx5-gtk4, fcitx5-qt5, fcitx5-qt6, fcitx5-configtool, noto-fonts-cjk"
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          ;;
        alpine)
          pkg_summary=$(msg \
            "   - apk update && apk add: fcitx5, fcitx5-hangul, fcitx5-configtool, font-noto-cjk\n     (+ 사용 가능한 fcitx5-gtk/gtk3/gtk4, fcitx5-qt/qt5/qt6)" \
            "   - apk update && apk add: fcitx5, fcitx5-hangul, fcitx5-configtool, font-noto-cjk\n     (+ available fcitx5-gtk/gtk3/gtk4, fcitx5-qt/qt5/qt6)")
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.profile, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop, Sway/WM 및 KDE 가상 키보드(해당 시), 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.profile, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop, Sway/WM & KDE Virtual Keyboard (if applicable), one-shot guide")
          ;;
        solus)
          pkg_summary="   - eopkg install -y: fcitx5, fcitx5-hangul, fcitx5-gtk, fcitx5-qt5, fcitx5-configtool"
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          ;;
        gentoo)
          pkg_summary=$(msg \
            "   - (트리 미동기화 시 emerge-webrsync) emerge --noreplace: app-i18n/fcitx:5, fcitx-hangul:5, fcitx-gtk:5, fcitx-qt:5, fcitx-configtool:5" \
            "   - (emerge-webrsync if tree missing) emerge --noreplace: app-i18n/fcitx:5, fcitx-hangul:5, fcitx-gtk:5, fcitx-qt:5, fcitx-configtool:5")
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          ;;
        mandriva-family)
          if [[ "$mandriva_pkg_mgr" == "apt-get" ]]; then
            pkg_summary="   - apt-get update && apt-get install -y: fcitx5, fcitx5-hangul, fcitx5-configtool"
          elif [[ "$mandriva_pkg_mgr" == "urpmi" ]]; then
            pkg_summary="   - urpmi.update -a && urpmi --auto: fcitx5, fcitx5-hangul, fcitx5-gtk, fcitx5-qt, fcitx5-configtool"
          else
            pkg_summary="   - dnf install -y: fcitx5, fcitx5-hangul, fcitx5-gtk, fcitx5-qt, fcitx5-configtool"
          fi
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          ;;
        alt)
          pkg_summary="   - apt-get update && apt-get install -y: fcitx5, fcitx5-hangul, fcitx5-gtk, fcitx5-qt, fcitx5-configtool"
          cfg_summary=$(msg \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - $target_home/.config/environment.d/fcitx5.conf, /etc/environment, $target_home/.xprofile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          ;;
        guix)
          pkg_summary=$(msg \
            "   - su - $target_user: (fcitx5-hangul 미존재 시 guix pull 후) guix install fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool font-google-noto-sans-cjk" \
            "   - su - $target_user: (if fcitx5-hangul is missing: guix pull, then) guix install fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool font-google-noto-sans-cjk")
          cfg_summary=$(msg \
            "   - ~/.bash_profile 및 ~/.profile GUIX_PROFILE/etc/profile 소싱·세션별(GNOME·KDE Wayland / Sway / X11 DE·WM) 동적 환경변수·자동실행 추가\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}, Sway/KDE Plasma Wayland 자동 설정\n   - $target_home/.config/autostart/fcitx5.desktop 및 첫 로그인 1회 안내 등록" \
            "   - Append GUIX_PROFILE/etc/profile sourcing & session-aware env/autostart (GNOME/KDE Wayland, Sway, X11 DE/WM) to ~/.bash_profile & ~/.profile\n   - $target_home/.config/fcitx5/{profile,config}${fcitx5_note}, Sway & KDE Plasma Wayland config\n   - $target_home/.config/autostart/fcitx5.desktop and one-shot first-login guide")
          extra_warn=$(msg \
            " ${ICO_WARN} 참고: 현재 Guix 채널에 fcitx5-hangul이 없으면 'guix pull'을 먼저 자동 실행합니다 (수 분 소요)." \
            " ${ICO_WARN} Note: If fcitx5-hangul is missing from the current Guix channel, 'guix pull' will run automatically first (may take several minutes).")
          ;;
      esac

      if [[ "$kde_will_cfg" == "true" ]]; then
        cfg_summary+="\n"$(msg \
          "   - KDE Plasma 가상 키보드 설정: $target_home/.config/kwinrc ([Wayland] InputMethod)" \
          "   - KDE Plasma Virtual Keyboard: $target_home/.config/kwinrc ([Wayland] InputMethod)")
      fi
      if [[ "$kde6_wl_cfg" == "true" ]]; then
        cfg_summary+="\n"$(msg \
          "   - KDE Plasma 6 Wayland 안전 환경변수: $target_home/.config/environment.d/fcitx5.conf (QT_IM_MODULES=\"wayland;fcitx\", XMODIFIERS=@im=fcitx — 전역 QT_IM_MODULE/GTK_IM_MODULE 미설정)" \
          "   - KDE Plasma 6 Wayland safe env: $target_home/.config/environment.d/fcitx5.conf (QT_IM_MODULES=\"wayland;fcitx\", XMODIFIERS=@im=fcitx — avoids global QT_IM_MODULE/GTK_IM_MODULE)")
      elif [[ "$cutefish_wl_cfg" == "true" ]]; then
        cfg_summary+="\n"$(msg \
          "   - Cutefish Wayland 안전 모드: $target_home/.config/cutefish/compositor.conf ([InputMethod] inputMethod=org.fcitx.Fcitx5.desktop) 설정, 중복 autostart/im-config 방지(im-config -n none) 및 XMODIFIERS=@im=fcitx만 적용" \
          "   - Cutefish Wayland safe mode: set $target_home/.config/cutefish/compositor.conf ([InputMethod] inputMethod=org.fcitx.Fcitx5.desktop), skip conflicting autostart/im-config (im-config -n none), and set XMODIFIERS=@im=fcitx only")
      fi
      if is_gnome_shell_desktop "$desktop"; then
        case "$family" in
          debian-family|fedora|fedora-atomic|vanilla)
            pkg_summary+="\n"$(msg \
              "   - GNOME 상단바 확장(저장소 제공 시): gnome-shell-extension-kimpanel" \
              "   - GNOME top-bar extension (if available in repo): gnome-shell-extension-kimpanel")
            cfg_summary+="\n"$(msg \
              "   - GNOME Shell 확장 활성화(gsettings): org.gnome.shell enabled-extensions에 'kimpanel@kde.org' 추가" \
              "   - Enable GNOME Shell extension (gsettings): add 'kimpanel@kde.org' to org.gnome.shell enabled-extensions")
            ;;
          *)
            cfg_summary+="\n"$(msg \
              "   - GNOME Shell 확장 확인: 'kimpanel@kde.org' 설치되어 있으면 자동 활성화 (미설치 시 수동 설치 안내)" \
              "   - Check GNOME Shell extension: auto-enable 'kimpanel@kde.org' if installed (otherwise show manual tip)")
            ;;
        esac
      fi

      if [[ -f "$target_home/.config/fcitx5/profile" || -f "$target_home/.config/fcitx5/config" ]]; then
        local ow_msg
        ow_msg=$(msg \
          " ${ICO_WARN} 참고: 기존 Fcitx5 설정 파일($target_home/.config/fcitx5/profile, config)이 덮어써집니다." \
          " ${ICO_WARN} Note: Existing Fcitx5 config ($target_home/.config/fcitx5/profile, config) will be overwritten.")
        if [[ -n "$extra_warn" ]]; then
          extra_warn+="\n$ow_msg"
        else
          extra_warn="$ow_msg"
        fi
      fi

      if has_conflicting_ime "fcitx5" "$existing_ime"; then
        local ime_conflict_msg
        ime_conflict_msg=$(msg \
          " ${ICO_WARN} 참고: 기존 입력기($existing_ime)가 감지되었습니다. 기존 입력기가 새 입력기와 충돌할 수 있으므로 기존 입력기 설정(자동시작·서비스·환경변수)을 자동으로 비활성화하겠습니다." \
          " ${ICO_WARN} Note: Existing IME ($existing_ime) detected. Since existing IMEs may conflict with the new input method, conflicting IME settings (autostart, user services, and environment variables) will be automatically disabled.")
        if [[ -n "$extra_warn" ]]; then
          extra_warn+="\n$ime_conflict_msg"
        else
          extra_warn="$ime_conflict_msg"
        fi
        if [[ "${desktop,,}" == *"gnome"* && "$existing_ime" == *"ibus-daemon"* ]]; then
          local gnome_ibus_note
          gnome_ibus_note=$(msg \
            " ${ICO_INFO} GNOME 안내: ibus-daemon 자체는 GNOME Shell 기본 기능(이모지·화상키보드·Wayland 입력) 유지를 위해 종료·차단하지 않으며, ibus-hangul 입력 소스·엔진·환경변수·단축키 충돌만 비활성화합니다." \
            " ${ICO_INFO} GNOME Note: ibus-daemon itself is kept running for GNOME Shell stability (emoji, OSK, Wayland input); only the ibus-hangul input source, engine, environment variables, and shortcut conflicts will be disabled.")
          extra_warn+="\n$gnome_ibus_note"
          if [[ "$CAN_USE_IBUS" == "true" ]]; then
            local gnome_ibus_tip
            gnome_ibus_tip=$(msg \
              " ${ICO_TIP} GNOME 경량 대안: 기본 내장 ibus-daemon을 그대로 활용해 Qt 의존성 없이 가볍게 설치하려면 아래 확인 프롬프트에서 'ibus'를 입력하세요." \
              " ${ICO_TIP} GNOME Lightweight Option: To reuse GNOME's built-in ibus-daemon without extra Qt dependencies, type 'ibus' at the prompt below.")
            extra_warn+="\n$gnome_ibus_tip"
          fi
        fi
      fi
    fi

    if [[ "${desktop,,}" == *"fluxbox"* || -d "$target_home/.fluxbox" ]]; then
      cfg_summary+="\n"$(msg \
        "   - Fluxbox 창 제목줄·메뉴 한글 깨짐(□□□) 방지: $target_home/.fluxbox/overlay 한글 폰트 자동 등록" \
        "   - Fluxbox titlebar/menu tofu-box prevention: auto-register Korean font in $target_home/.fluxbox/overlay")
      local fluxbox_rofi_note
      fluxbox_rofi_note=$(msg \
        " ${ICO_INFO} Fluxbox 안내: Rofi 기반 시작 메뉴(MX Appfinder)는 런처 자체 한계로 한글 직접 조합이 지원되지 않습니다 (영문 검색 및 터미널·파이어폭스 등 일반 앱은 정상 작동)." \
        " ${ICO_INFO} Fluxbox Note: Rofi-based start menus (e.g. MX Appfinder) do not support direct CJK IME composition due to upstream Rofi limitations (English search and normal apps like terminal/Firefox work fine).")
      if [[ -n "$extra_warn" ]]; then
        extra_warn+="\n$fluxbox_rofi_note"
      else
        extra_warn="$fluxbox_rofi_note"
      fi
    fi

    echo
    echo "============================================================"
    echo " $(msg "${ICO_SEARCH} 설치 전 시스템 조사 및 변경 예정 내역" "${ICO_SEARCH} Pre-flight System Inspection & Planned Changes")"
    echo "============================================================"
    echo " ${ICO_BULLET} $(msg "감지된 OS     " "Detected OS   ") : $pretty_name ($family)"
    echo " ${ICO_BULLET} $(msg "선택된 입력기 " "Selected IME  ") : $ime_display"
    echo " ${ICO_BULLET} $(msg "대상 사용자   " "Target User   ") : $target_user (UID=$target_uid, HOME=$target_home)"
    echo " ${ICO_BULLET} $(msg "데스크톱/세션 " "Desktop/Session") : $desktop / $session_type"
    echo " ${ICO_BULLET} $(msg "기존 입력기   " "Existing IME  ") : $existing_ime"
    echo "------------------------------------------------------------"
    echo " $(msg "${ICO_PKG} 패키지 변경 예정:" "${ICO_PKG} Package Changes:")"
    printf "%b\n" "$pkg_summary"
    echo " $(msg "${ICO_CFG} 설정·파일 변경 예정:" "${ICO_CFG} Config & File Changes:")"
    printf "%b\n" "$cfg_summary"
    echo " ${ICO_BULLET} $(msg "설치 로그 파일" "Install Log   ") : $LOG_FILE"
    if [[ -n "$extra_warn" ]]; then
      echo "------------------------------------------------------------"
      printf "%b\n" "$extra_warn"
    fi
    echo "============================================================"
    echo " $(msg "${ICO_WARN} 경고: 계속 진행하면 위 패키지와 시스템/사용자 설정이 실제로 변경됩니다." "${ICO_WARN} Warning: Proceeding will install/modify system packages and configuration files listed above.")"

    if [[ "$AUTO_YES" == "true" ]]; then
      echo " $(msg "${ICO_INFO} --yes (-y) 옵션이 지정되어 확인 절차를 건너뛰고 진행합니다." "${ICO_INFO} --yes (-y) flag detected; proceeding without interactive prompt.")"
      echo
      return 0
    fi

    local _CONFIRM_TTY_MODE=""
    if ! resolve_confirm_tty; then
      echo " $(msg "${ICO_ERR} 대화형 터미널(/dev/tty)이 없어 사용자 확인을 받을 수 없습니다." "${ICO_ERR} No interactive terminal (/dev/tty) available for confirmation.")" >&2
      echo "    $(msg "대화형 터미널에서 실행하거나, 파이프 실행 시 '| sudo bash -s -- --yes' (로컬 실행 시 '--yes' / '-y') 옵션을 전달하세요." "Run in an interactive terminal, or pass '| sudo bash -s -- --yes' when piped (or '--yes' / '-y' locally).")" >&2
      exit 1
    fi

    local prompt_text
    local switch_opts=()
    [[ "$CAN_USE_FCITX5" == "true" && "$SELECTED_IME" != "fcitx5" ]] && switch_opts+=("fcitx5")
    [[ "$CAN_USE_IBUS" == "true" && "$SELECTED_IME" != "ibus" ]] && switch_opts+=("ibus")
    [[ "$CAN_USE_KIME" == "true" && "$SELECTED_IME" != "kime" ]] && switch_opts+=("kime")
    if [[ ${#switch_opts[@]} -gt 0 ]]; then
      local opts_str="y/N" opt_item
      for opt_item in "${switch_opts[@]}"; do
        opts_str+="/$opt_item"
      done
      if [[ "$SELECTED_IME" == "$RECOMMENDED_IME" ]]; then
        prompt_text=$(msg "이대로 설치를 진행하시겠습니까? [${opts_str}] (권장: y): " "Proceed with installation? [${opts_str}] (recommended: y): ")
      else
        prompt_text=$(msg "이대로 설치를 진행하시겠습니까? [${opts_str}] (현재: ${SELECTED_IME}): " "Proceed with installation? [${opts_str}] (current: ${SELECTED_IME}): ")
      fi
    else
      prompt_text=$(msg "이대로 설치를 진행하시겠습니까? [y/N]: " "Proceed with installation? [y/N]: ")
    fi

    local reply=""
    case "$_CONFIRM_TTY_MODE" in
      devtty)
        if [[ -t 1 ]]; then
          printf " %s" "$prompt_text"
        elif ( : >/dev/tty ) 2>/dev/null; then
          printf " %s" "$prompt_text" >/dev/tty
        else
          printf " %s" "$prompt_text" >&2
        fi
        IFS= read -r reply </dev/tty || reply=""
        ;;
      fd0)
        printf " %s" "$prompt_text"
        IFS= read -r reply || reply=""
        ;;
      fd1)
        printf " %s" "$prompt_text"
        IFS= read -r reply <&1 || reply=""
        ;;
      fd2)
        printf " %s" "$prompt_text" >&2
        IFS= read -r reply <&2 || reply=""
        ;;
      path:*)
        local _tty_path="${_CONFIRM_TTY_MODE#path:}"
        if [[ -t 1 ]]; then
          printf " %s" "$prompt_text"
        elif [[ -t 2 ]]; then
          printf " %s" "$prompt_text" >&2
        else
          printf " %s" "$prompt_text" >"$_tty_path"
        fi
        IFS= read -r reply <"$_tty_path" || reply=""
        ;;
    esac
    case "$reply" in
      y|Y|yes|YES)
        echo
        return 0
        ;;
      ibus|IBUS)
        if [[ "$CAN_USE_IBUS" == "true" && "$SELECTED_IME" != "ibus" ]]; then
          SELECTED_IME="ibus"
          if [[ "$RECOMMENDED_IME" == "ibus" ]]; then
            echo " $(msg "${ICO_SWITCH} 입력기를 ibus-hangul(권장)로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to ibus-hangul (recommended). Please review the updated plan below.")"
          else
            echo " $(msg "${ICO_SWITCH} 입력기를 ibus-hangul로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to ibus-hangul. Please review the updated plan below.")"
          fi
          continue
        fi
        echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
        exit 0
        ;;
      fcitx|fcitx5|FCITX|FCITX5)
        if [[ "$CAN_USE_FCITX5" == "true" && "$SELECTED_IME" != "fcitx5" ]]; then
          SELECTED_IME="fcitx5"
          if [[ "$RECOMMENDED_IME" == "fcitx5" ]]; then
            echo " $(msg "${ICO_SWITCH} 입력기를 fcitx5-hangul(권장)로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to fcitx5-hangul (recommended). Please review the updated plan below.")"
          else
            echo " $(msg "${ICO_SWITCH} 입력기를 fcitx5-hangul로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to fcitx5-hangul. Please review the updated plan below.")"
          fi
          continue
        fi
        echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
        exit 0
        ;;
      kime|KIME)
        if [[ "$CAN_USE_KIME" == "true" && "$SELECTED_IME" != "kime" ]]; then
          SELECTED_IME="kime"
          echo " $(msg "${ICO_SWITCH} 입력기를 kime으로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to kime. Please review the updated plan below.")"
          continue
        fi
        echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
        exit 0
        ;;
      *)
        echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
        exit 0
        ;;
    esac
  done
}

detect_family() {
  local os_id=""
  local os_like=""
  if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    os_id="${ID:-}"
    os_like="${ID_LIKE:-}"
  fi

  if command -v steamos-readonly >/dev/null 2>&1 || [[ "$os_id" == "steamos" ]]; then
    echo "steamos"; return
  fi
  if command -v rpm-ostree >/dev/null 2>&1; then
    echo "fedora-atomic"; return
  fi
  if command -v abroot >/dev/null 2>&1; then
    echo "vanilla"; return
  fi
  if command -v transactional-update >/dev/null 2>&1; then
    echo "opensuse-transactional"; return
  fi
  if [[ "$os_id" == "nixos" ]]; then
    echo "nixos"; return
  fi
  if command -v guix >/dev/null 2>&1 || [[ "$os_id" == "guix" ]]; then
    echo "guix"; return
  fi
  if [[ "$os_id" == "lordos" ]] || \
     command -v lord-server >/dev/null 2>&1 || \
     command -v lord-sessiond >/dev/null 2>&1 || \
     [[ -f /lib/systemd/system/lordos.service || -f /usr/lib/systemd/system/lordos.service ]]; then
    echo "lordos"; return
  fi
  case "$os_id" in
    rhel|almalinux|rocky|centos|oreon)
      echo "rhel-family"; return ;;
    kaos)
      echo "kaos"; return ;;
    altlinux)
      echo "alt"; return ;;
    pclinuxos|magos|pclone)
      echo "mandriva-family"; return ;;
  esac
  if [[ -f /etc/altlinux-release ]]; then
    echo "alt"; return
  fi
  if command -v pacman >/dev/null 2>&1; then
    echo "arch-family"; return
  fi
  if command -v apt-get >/dev/null 2>&1; then
    echo "debian-family"; return
  fi
  if command -v dnf >/dev/null 2>&1; then
    case "$os_id" in
      mageia|openmandriva*)
        echo "mandriva-family"; return ;;
      *)
        echo "fedora"; return ;;
    esac
  fi
  if command -v zypper >/dev/null 2>&1; then
    echo "opensuse"; return
  fi
  if command -v xbps-install >/dev/null 2>&1; then
    echo "void"; return
  fi
  if command -v apk >/dev/null 2>&1; then
    echo "alpine"; return
  fi
  if command -v eopkg >/dev/null 2>&1; then
    echo "solus"; return
  fi
  if command -v emerge >/dev/null 2>&1; then
    echo "gentoo"; return
  fi
  if command -v urpmi >/dev/null 2>&1; then
    echo "mandriva-family"; return
  fi

  err "$(msg "지원되는 리눅스 배포판/패키지 관리자를 감지하지 못했습니다 (ID=$os_id, ID_LIKE=$os_like)." "Unsupported Linux distro/package manager (ID=$os_id, ID_LIKE=$os_like).")"
}

family_supports_ibus() {
  case "$1" in
    rhel-family|debian-family|arch-family|fedora|fedora-atomic|opensuse|opensuse-transactional|vanilla|steamos|void|alpine|solus|gentoo|nixos|guix)
      return 0 ;;
    *)
      return 1 ;;
  esac
}

resolve_kime_script_name() {
  case "$1" in
    debian-family)      echo "kime-debian.sh" ;;
    arch-family)        echo "kime-arch.sh" ;;
    fedora|rhel-family) echo "kime-fedora.sh" ;;
    opensuse)           echo "kime-opensuse.sh" ;;
    *)                  echo "" ;;
  esac
}

family_supports_kime() {
  [[ -n "$(resolve_kime_script_name "$1")" ]]
}

run_kime_script() {
  local family="$1"
  local kime_script_name
  kime_script_name=$(resolve_kime_script_name "$family")
  if [[ -z "$kime_script_name" ]]; then
    err "$(msg "감지된 패밀리($family)는 kime 자동 설치를 지원하지 않습니다." "Automatic kime installation is not supported for detected family ($family).")"
  fi

  local script_dir="" local_script=""
  if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || true)"
    if [[ -n "$script_dir" && -f "$script_dir/scripts/kime/$kime_script_name" ]]; then
      local_script="$script_dir/scripts/kime/$kime_script_name"
    fi
  fi

  if [[ -n "$local_script" ]]; then
    log "$(msg "로컬 kime 전용 스크립트 실행: $local_script" "Executing local kime script: $local_script")"
    bash "$local_script" --yes
    return $?
  fi

  local raw_base="${KOREAN_INPUT_RAW_BASE:-https://raw.githubusercontent.com/stream9k/korean_input/main}"
  local remote_url="${raw_base}/scripts/kime/${kime_script_name}"
  local tmp_script
  tmp_script=$(mktemp "/tmp/${kime_script_name}.XXXXXX")
  log "$(msg "kime 계열별 전용 스크립트 다운로드 및 실행: $remote_url" "Downloading and executing family kime script: $remote_url")"
  if command -v curl >/dev/null 2>&1; then
    if ! curl -fsSL "$remote_url" -o "$tmp_script"; then
      rm -f "$tmp_script"
      err "$(msg "kime 스크립트 다운로드 실패: $remote_url" "Failed to download kime script: $remote_url")"
    fi
  elif command -v wget >/dev/null 2>&1; then
    if ! wget -qO "$tmp_script" "$remote_url"; then
      rm -f "$tmp_script"
      err "$(msg "kime 스크립트 다운로드 실패: $remote_url" "Failed to download kime script: $remote_url")"
    fi
  else
    rm -f "$tmp_script"
    err "$(msg "원격 kime 스크립트를 받으려면 curl 또는 wget이 필요합니다." "curl or wget is required to download the remote kime script.")"
  fi
  local rc=0
  bash "$tmp_script" --yes || rc=$?
  rm -f "$tmp_script"
  return "$rc"
}

write_fcitx5_user_config() {
  local target_home="$1"
  local uid="$2"
  local gid="$3"
  local user
  user=$(id -nu "$uid" 2>/dev/null || echo "")

  # 실행 중인 fcitx5가 종료 시 메모리의 기존 프로필로 덮어쓰는 현상 방지 (Omarchy 등 기본 탑재 환경 대응)
  local stopped_svcs=()
  if [[ -n "$user" && -S "/run/user/$uid/bus" ]] && command -v systemctl >/dev/null 2>&1 && command -v sudo >/dev/null 2>&1; then
    local bus="unix:path=/run/user/$uid/bus"
    local svc
    while IFS= read -r svc; do
      if [[ -n "$svc" ]]; then
        sudo -u "$user" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
          systemctl --user stop "$svc" 2>/dev/null || true
        stopped_svcs+=("$svc")
      fi
    done < <(sudo -u "$user" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
      systemctl --user list-units --type=service --state=running --no-legend '*fcitx5*' 2>/dev/null | awk '{print $1}' || true)
  fi

  if command -v pkill >/dev/null 2>&1; then
    pkill -u "$uid" -x fcitx5 2>/dev/null || true
  elif [[ -n "$user" ]] && command -v killall >/dev/null 2>&1; then
    killall -u "$user" fcitx5 2>/dev/null || true
  fi

  if command -v pgrep >/dev/null 2>&1; then
    local wait_i=0
    while pgrep -u "$uid" -x fcitx5 >/dev/null 2>&1 && [[ $wait_i -lt 20 ]]; do
      sleep 0.1 2>/dev/null || sleep 1
      wait_i=$((wait_i + 1))
    done
    if pgrep -u "$uid" -x fcitx5 >/dev/null 2>&1; then
      pkill -9 -u "$uid" -x fcitx5 2>/dev/null || true
      sleep 0.2 2>/dev/null || sleep 1
    fi
  else
    sleep 1
  fi

  local fcitx5_dir="$target_home/.config/fcitx5"
  mkdir -p "$fcitx5_dir"

  cat > "$fcitx5_dir/profile" <<'EOF'
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=keyboard-us
[Groups/0/Items/0]
Name=keyboard-us
Layout=
[Groups/0/Items/1]
Name=hangul
Layout=
[GroupOrder]
0=Default
EOF

  cat > "$fcitx5_dir/config" <<'EOF'
[Hotkey]
EnumerateWithTriggerKeys=True
SkipFirst=False
[Hotkey/TriggerKeys]
0=Hangul
1=Control+space
EOF

  chown -R "$uid:$gid" "$fcitx5_dir"

  if [[ ${#stopped_svcs[@]} -gt 0 && -n "$user" && -S "/run/user/$uid/bus" ]]; then
    local bus="unix:path=/run/user/$uid/bus"
    local svc
    for svc in "${stopped_svcs[@]}"; do
      sudo -u "$user" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
        systemctl --user start "$svc" 2>/dev/null || true
    done
  fi

  ok "$(msg "Fcitx5 프로필 및 한/영 전환 핫키 설정 완료" "Configured Fcitx5 profile and Hangul toggle hotkeys")"
}

ensure_wm_config_snippet() {
  local target_home="$1" uid="$2" gid="$3" desktop="$4"
  local wm_name="$5" cfg_rel="$6" default_src="$7" guard_re="$8" snippet="$9" make_exec="${10:-false}" before_re="${11:-}" allow_create="${12:-true}"

  local cfg_path="$target_home/$cfg_rel"
  local cfg_dir
  cfg_dir="$(dirname "$cfg_path")"
  if [[ -n "$wm_name" && "${desktop,,}" != *"$wm_name"* && ! -f "$cfg_path" ]]; then
    return 1
  fi
  if [[ "$allow_create" == "false" && ! -f "$cfg_path" && ( -z "$default_src" || ! -f "$default_src" ) ]]; then
    return 1
  fi

  mkdir -p "$cfg_dir"
  if [[ ! -f "$cfg_path" ]]; then
    if [[ -n "$default_src" && -f "$default_src" ]]; then
      cp "$default_src" "$cfg_path"
    else
      if [[ "$make_exec" == "true" ]]; then
        printf '#!/bin/sh\n' > "$cfg_path"
      else
        touch "$cfg_path"
      fi
    fi
  fi

  if ! grep -qE "$guard_re" "$cfg_path" 2>/dev/null; then
    if [[ -n "$before_re" ]]; then
      _WM_SNIPPET="$snippet" awk -v re="$before_re" '
        !inserted && $0 ~ re { print ""; print ENVIRON["_WM_SNIPPET"]; print ""; inserted=1 }
        { print }
        END { if (!inserted) { print ""; print ENVIRON["_WM_SNIPPET"] } }
      ' "$cfg_path" > "${cfg_path}.tmp" && mv "${cfg_path}.tmp" "$cfg_path"
    else
      printf '\n%s\n' "$snippet" >> "$cfg_path"
    fi
    [[ "$make_exec" == "true" ]] && chmod +x "$cfg_path"
    chown -R "$uid:$gid" "$cfg_dir"
    return 0
  fi

  [[ "$make_exec" == "true" ]] && chmod +x "$cfg_path"
  chown -R "$uid:$gid" "$cfg_dir"
  return 1
}

configure_fluxbox_cjk_font() {
  local target_home="$1" uid="$2" gid="$3" desktop="${4:-}"
  if [[ "${desktop,,}" != *"fluxbox"* && ! -d "$target_home/.fluxbox" ]]; then
    return 0
  fi

  local fb_font=""
  if command -v fc-list >/dev/null 2>&1 && fc-list : family 2>/dev/null | grep -qx 'Noto Sans CJK KR'; then
    fb_font="Noto Sans CJK KR"
  elif command -v fc-match >/dev/null 2>&1; then
    fb_font=$(fc-match -f '%{family}\n' ':lang=ko' 2>/dev/null | head -n 1 | cut -d',' -f1 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  fi
  [[ -z "$fb_font" ]] && fb_font="Noto Sans CJK KR"

  local overlay="$target_home/.fluxbox/overlay"
  mkdir -p "$target_home/.fluxbox"
  if ! grep -q '^! korean_input: fluxbox CJK font' "$overlay" 2>/dev/null; then
    if [[ -s "$overlay" ]] && [[ -n "$(tail -c 1 "$overlay" 2>/dev/null | tr -d '\n')" ]]; then
      printf '\n' >> "$overlay"
    fi
    cat >> "$overlay" <<EOF
! korean_input: fluxbox CJK font
window.font: ${fb_font}-10
menu.title.font: ${fb_font}-10:bold
menu.frame.font: ${fb_font}-10
toolbar.font: ${fb_font}-10
toolbar.clock.font: ${fb_font}-10
toolbar.workspace.font: ${fb_font}-10
toolbar.iconbar.focused.font: ${fb_font}-10:bold
toolbar.iconbar.unfocused.font: ${fb_font}-10
EOF
    chown "$uid:$gid" "$target_home/.fluxbox" "$overlay" 2>/dev/null || true
    ok "$(msg "Fluxbox 창 제목줄·메뉴 한글 폰트 설정 완료 (~/.fluxbox/overlay: $fb_font)" "Configured Korean font in Fluxbox overlay (~/.fluxbox/overlay: $fb_font)")"
  fi

  if [[ -f "$target_home/.fluxbox/init" ]] && ! grep -q '^session\.styleOverlay:' "$target_home/.fluxbox/init" 2>/dev/null; then
    if [[ -s "$target_home/.fluxbox/init" ]] && [[ -n "$(tail -c 1 "$target_home/.fluxbox/init" 2>/dev/null | tr -d '\n')" ]]; then
      printf '\n' >> "$target_home/.fluxbox/init"
    fi
    printf 'session.styleOverlay: ~/.fluxbox/overlay\n' >> "$target_home/.fluxbox/init"
    chown "$uid:$gid" "$target_home/.fluxbox/init" 2>/dev/null || true
  fi
}

write_openbox_autostart_ime() {
  local target_home="$1" uid="$2" gid="$3" desktop="${4:-}" ime="${5:-fcitx5}"
  local cmd="fcitx5 -d" proc="fcitx5" label="Fcitx5"
  if [[ "$ime" == "ibus" ]]; then
    cmd="ibus-daemon -drxR"
    proc="ibus-daemon"
    label="IBus"
  fi

  local guard_re="^[[:space:]]*(exec(-once)?[[:space:]]*(=[[:space:]]*)?(--no-startup-id[[:space:]]+)?|(/usr(/local)?/bin/)?)${proc}([[:space:]]|$)"
  local sh_snippet="# Korean input method (${proc})
if command -v ${proc} >/dev/null 2>&1 && ! pgrep -x ${proc} >/dev/null 2>&1; then
  ${cmd} &
fi"

  if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "openbox" ".config/openbox/autostart" "/etc/xdg/openbox/autostart" "$guard_re" "$sh_snippet" "false"; then
    ok "$(msg "Openbox autostart에 ${label} 자동시작 등록 완료" "Registered ${label} in Openbox autostart")"
  fi
  if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "bspwm" ".config/bspwm/bspwmrc" "/usr/share/doc/bspwm/examples/bspwmrc" "$guard_re" "$sh_snippet" "true"; then
    ok "$(msg "bspwmrc에 ${label} 자동시작 등록 완료" "Registered ${label} in bspwmrc")"
  fi
  if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "sway" ".config/sway/config" "/etc/sway/config" "$guard_re" "# Korean input method (${proc})
exec ${cmd}" "false"; then
    ok "$(msg "Sway config에 ${label} 자동시작 등록 완료" "Registered ${label} in Sway config")"
  fi
  if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "i3" ".config/i3/config" "/etc/i3/config" "$guard_re" "# Korean input method (${proc})
exec --no-startup-id ${cmd}" "false"; then
    ok "$(msg "i3 config에 ${label} 자동시작 등록 완료" "Registered ${label} in i3 config")"
  fi
  if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "hyprland" ".config/hypr/hyprland.conf" "" "$guard_re" "# Korean input method (${proc})
exec-once = ${cmd}" "false"; then
    ok "$(msg "Hyprland config에 ${label} 자동시작 등록 완료" "Registered ${label} in Hyprland config")"
  fi
  local has_ds=false
  if [[ -d "$target_home/.desktop-session" || -f /etc/desktop-session/startup || -x /usr/local/bin/desktop-session ]]; then
    has_ds=true
    if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "" ".desktop-session/startup" "/etc/desktop-session/startup" "$guard_re" "$sh_snippet" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true"; then
      ok "$(msg "desktop-session startup에 ${label} 자동시작 등록 완료" "Registered ${label} in desktop-session startup")"
    fi
  fi
  if [[ "$has_ds" != "true" || -f "$target_home/.icewm/startup" ]]; then
    if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "icewm" ".icewm/startup" "/etc/X11/icewm/startup" "$guard_re" "$sh_snippet" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true"; then
      ok "$(msg "IceWM startup에 ${label} 자동시작 등록 완료" "Registered ${label} in IceWM startup")"
    fi
  fi
  if [[ "$has_ds" != "true" || -f "$target_home/.fluxbox/startup" ]]; then
    if ensure_wm_config_snippet "$target_home" "$uid" "$gid" "$desktop" "fluxbox" ".fluxbox/startup" "/etc/X11/fluxbox/fluxbox-startup" "$guard_re" "$sh_snippet" "true" '^[ \t]*exec[ \t]+.*fluxbox([ \t]|$)' "false"; then
      ok "$(msg "Fluxbox startup에 ${label} 자동시작 등록 완료" "Registered ${label} in Fluxbox startup")"
    fi
  fi
  configure_fluxbox_cjk_font "$target_home" "$uid" "$gid" "$desktop"
}

write_autostart_fcitx5() {
  local target_home="$1"
  local uid="$2"
  local gid="$3"
  local desktop="${4:-${DESKTOP:-}}"
  local cutefish_wayland="${5:-${CUTEFISH_WAYLAND:-false}}"
  local adir="$target_home/.config/autostart"
  local adisabled="$target_home/.config/autostart-disabled"
  if [[ "$cutefish_wayland" == "true" ]]; then
    local cf_user
    cf_user=$(id -nu "$uid" 2>/dev/null || echo "")
    if [[ -f "$adir/fcitx5.desktop" ]]; then
      mkdir -p "$adisabled"
      mv -f "$adir/fcitx5.desktop" "$adisabled/fcitx5.desktop"
      chown "$uid:$gid" "$adisabled" "$adisabled/fcitx5.desktop" 2>/dev/null || true
    fi
    local sys_desk
    for sys_desk in org.fcitx.Fcitx5.desktop fcitx5.desktop fcitx5-autostart.desktop; do
      if [[ -f "/etc/xdg/autostart/$sys_desk" ]]; then
        mkdir -p "$adir"
        cat > "$adir/$sys_desk" <<'EOF'
[Desktop Entry]
Type=Application
Name=Disabled Duplicate Fcitx5 Autostart
Hidden=true
X-GNOME-Autostart-enabled=false
EOF
        chown "$uid:$gid" "$adir" "$adir/$sys_desk" 2>/dev/null || true
      fi
    done
    if [[ -n "$cf_user" ]] && command -v systemctl >/dev/null 2>&1; then
      run_as_user_sh "$cf_user" 'systemctl --user disable fcitx5 2>/dev/null || true; systemctl --user daemon-reload 2>/dev/null || true' || true
    fi
    ok "$(msg "Cutefish Wayland 감지: cutefish-compositor가 fcitx5를 직접 관리하므로 별도 autostart 등록을 생략하고 중복 자동시작을 정리했습니다" "Cutefish Wayland detected: skipped standalone autostart and cleaned duplicate entries (fcitx5 is managed by cutefish-compositor)")"
    return 0
  fi
  mkdir -p "$adir"
  cat > "$adir/fcitx5.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Fcitx 5
Exec=fcitx5 -d
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
  chown -R "$uid:$gid" "$adir"
  ok "$(msg "Fcitx5 자동시작 등록 완료" "Registered Fcitx5 autostart entry")"
  write_openbox_autostart_ime "$target_home" "$uid" "$gid" "$desktop" "fcitx5"
}

configure_kde_virtual_keyboard() {
  local target_home="$1"
  local uid="$2"
  local gid="$3"
  local user="$4"
  local desktop="$5"
  local ime="${6:-fcitx5}"

  local is_kde=false
  if [[ "$desktop" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]] || \
     [[ "${XDG_CURRENT_DESKTOP:-}" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
    is_kde=true
  elif [[ -z "$desktop" || "$desktop" == "unknown" ]] && {
       command -v plasmashell >/dev/null 2>&1 || \
       command -v kwin_wayland >/dev/null 2>&1 || \
       command -v kwriteconfig6 >/dev/null 2>&1 || \
       command -v kwriteconfig5 >/dev/null 2>&1 || \
       [[ -f "$target_home/.config/kwinrc" ]]; }; then
    is_kde=true
  fi

  if [[ "$is_kde" != "true" ]]; then
    return 0
  fi

  local im_desktop="" im_label="Fcitx 5"
  if [[ "$ime" == "ibus" ]]; then
    im_label="IBus Wayland"
    local _cand
    for _cand in \
      "$target_home/.guix-profile/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop" \
      "/usr/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop" \
      "/usr/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk4.desktop"; do
      if [[ -f "$_cand" ]]; then
        im_desktop="$_cand"
        break
      fi
    done
    [[ -z "$im_desktop" ]] && im_desktop="/usr/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop"
  else
    if [[ -f "$target_home/.guix-profile/share/applications/fcitx5-wayland-launcher.desktop" ]]; then
      im_desktop="$target_home/.guix-profile/share/applications/fcitx5-wayland-launcher.desktop"
    elif [[ -f "$target_home/.guix-profile/share/applications/org.fcitx.Fcitx5.desktop" ]]; then
      im_desktop="$target_home/.guix-profile/share/applications/org.fcitx.Fcitx5.desktop"
    elif [[ -f /usr/share/applications/fcitx5-wayland-launcher.desktop ]]; then
      im_desktop="/usr/share/applications/fcitx5-wayland-launcher.desktop"
    elif [[ -f /usr/share/applications/org.fcitx.Fcitx5.desktop ]]; then
      im_desktop="/usr/share/applications/org.fcitx.Fcitx5.desktop"
    else
      im_desktop="/usr/share/applications/org.fcitx.Fcitx5.desktop"
    fi
  fi

  local config_dir="$target_home/.config"
  local kwinrc="$config_dir/kwinrc"
  mkdir -p "$config_dir"

  if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file "$kwinrc" --group Wayland --key InputMethod "$im_desktop" 2>/dev/null || true
  elif command -v kwriteconfig5 >/dev/null 2>&1; then
    kwriteconfig5 --file "$kwinrc" --group Wayland --key InputMethod "$im_desktop" 2>/dev/null || true
  elif [[ -f "$kwinrc" ]]; then
    awk -v im="$im_desktop" '
      BEGIN { in_wayland=0; found_wayland=0; updated=0 }
      /^\[Wayland\]$/ { in_wayland=1; found_wayland=1; print; next }
      /^\[/ {
        if (in_wayland && !updated) { print "InputMethod=" im; updated=1 }
        in_wayland=0; print; next
      }
      in_wayland && /^InputMethod(\[\$e\])?=/ {
        if (!updated) { print "InputMethod=" im; updated=1 }
        next
      }
      { print }
      END {
        if (in_wayland && !updated) { print "InputMethod=" im }
        else if (!found_wayland) { print ""; print "[Wayland]"; print "InputMethod=" im }
      }
    ' "$kwinrc" > "${kwinrc}.tmp" && mv "${kwinrc}.tmp" "$kwinrc"
  else
    printf '[Wayland]\nInputMethod=%s\n' "$im_desktop" > "$kwinrc"
  fi

  chown "$uid:$gid" "$config_dir" "$kwinrc" 2>/dev/null || true

  # 실행 중인 KDE 세션이 있으면 KWin 설정 즉시 리로드 시도
  if [[ -n "$user" && -S "/run/user/$uid/bus" ]] && command -v sudo >/dev/null 2>&1; then
    local qdbus_cmd=""
    if command -v qdbus6 >/dev/null 2>&1; then
      qdbus_cmd="qdbus6"
    elif command -v qdbus >/dev/null 2>&1; then
      qdbus_cmd="qdbus"
    fi
    if [[ -n "$qdbus_cmd" ]]; then
      sudo -u "$user" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" \
        "$qdbus_cmd" org.kde.KWin /KWin reconfigure 2>/dev/null || true
    fi
  fi

  ok "$(msg "KDE Plasma 가상 키보드($im_label) 자동 설정 완료 ($im_desktop)" "Auto-configured KDE Plasma Virtual Keyboard to $im_label ($im_desktop)")"
}

configure_guix_multi_de_session() {
  local ime="$1"
  local target_home="$2"
  local uid="$3"
  local gid="$4"

  local prof
  for prof in "$target_home/.bash_profile" "$target_home/.profile"; do
    if [[ -f "$prof" ]]; then
      awk '
        /^# >>> korean_input guix-env >>>$/ { in_blk=1; next }
        /^# <<< korean_input guix-env <<</ { in_blk=0; next }
        in_blk { next }
        $0 == "case \":${IBUS_COMPONENT_PATH:-}:\" in" { in_icp=1; next }
        in_icp { if ($0 == "esac") in_icp=0; next }
        $0 == "# Guix user profile" || $0 == "# ibus environment variables" || $0 == "# fcitx environment variables" { next }
        $0 == "export GUIX_PROFILE=\"$HOME/.guix-profile\"" { next }
        $0 == "[ -f \"$GUIX_PROFILE/etc/profile\" ] && . \"$GUIX_PROFILE/etc/profile\"" { next }
        $0 ~ /^export (GTK|QT)_IM_MODULE=(ibus|fcitx)$/ { next }
        $0 ~ /^export XMODIFIERS=@im=(ibus|fcitx)$/ { next }
        { print }
      ' "$prof" > "${prof}.tmp" && mv "${prof}.tmp" "$prof"
      if [[ -s "$prof" ]] && [[ -n "$(tail -c 1 "$prof" 2>/dev/null | tr -d '\n')" ]]; then
        printf '\n' >> "$prof"
      fi
    fi

    if [[ "$ime" == "ibus" ]]; then
      cat >> "$prof" <<'EOF'
# >>> korean_input guix-env >>>
export GUIX_PROFILE="$HOME/.guix-profile"
[ -f "$GUIX_PROFILE/etc/profile" ] && . "$GUIX_PROFILE/etc/profile"
case ":${IBUS_COMPONENT_PATH:-}:" in
  *":$HOME/.guix-profile/share/ibus/component:"*) ;;
  *) export IBUS_COMPONENT_PATH="$HOME/.guix-profile/share/ibus/component${IBUS_COMPONENT_PATH:+:$IBUS_COMPONENT_PATH}" ;;
esac
export XMODIFIERS=@im=ibus
if [ "${XDG_SESSION_TYPE:-}" = "wayland" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
  case "${XDG_CURRENT_DESKTOP:-}${DESKTOP_SESSION:-}" in
    *[Gg][Nn][Oo][Mm][Ee]*|*[Kk][Dd][Ee]*|*[Pp][Ll][Aa][Ss][Mm][Aa]*)
      export QT_IM_MODULES="wayland;ibus"
      unset QT_IM_MODULE GTK_IM_MODULE
      ;;
    *)
      export GTK_IM_MODULE=ibus
      export QT_IM_MODULE=ibus
      export QT_IM_MODULES="wayland;ibus"
      ;;
  esac
else
  export GTK_IM_MODULE=ibus
  export QT_IM_MODULE=ibus
fi
if [ -n "${DISPLAY:-}" ] && [ "${XDG_SESSION_TYPE:-}" != "wayland" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  case "${XDG_CURRENT_DESKTOP:-}${DESKTOP_SESSION:-}" in
    *[Gg][Nn][Oo][Mm][Ee]*) ;;
    *)
      if command -v ibus-daemon >/dev/null 2>&1 && ! pgrep -u "$(id -u)" -x ibus-daemon >/dev/null 2>&1; then
        ibus-daemon -drxR >/dev/null 2>&1 &
      fi
      ;;
  esac
fi
# <<< korean_input guix-env <<<
EOF
    else
      cat >> "$prof" <<'EOF'
# >>> korean_input guix-env >>>
export GUIX_PROFILE="$HOME/.guix-profile"
[ -f "$GUIX_PROFILE/etc/profile" ] && . "$GUIX_PROFILE/etc/profile"
export XMODIFIERS=@im=fcitx
if [ "${XDG_SESSION_TYPE:-}" = "wayland" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; then
  case "${XDG_CURRENT_DESKTOP:-}${DESKTOP_SESSION:-}" in
    *[Gg][Nn][Oo][Mm][Ee]*|*[Kk][Dd][Ee]*|*[Pp][Ll][Aa][Ss][Mm][Aa]*)
      export QT_IM_MODULES="wayland;fcitx"
      unset QT_IM_MODULE GTK_IM_MODULE
      ;;
    *)
      export GTK_IM_MODULE=fcitx
      export QT_IM_MODULE=fcitx
      export QT_IM_MODULES="wayland;fcitx"
      ;;
  esac
else
  export GTK_IM_MODULE=fcitx
  export QT_IM_MODULE=fcitx
fi
if [ -n "${DISPLAY:-}" ] && [ "${XDG_SESSION_TYPE:-}" != "wayland" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
  case "${XDG_CURRENT_DESKTOP:-}${DESKTOP_SESSION:-}" in
    *[Gg][Nn][Oo][Mm][Ee]*) ;;
    *)
      if command -v fcitx5 >/dev/null 2>&1 && ! pgrep -u "$(id -u)" -x fcitx5 >/dev/null 2>&1; then
        fcitx5 -d >/dev/null 2>&1 &
      fi
      ;;
  esac
fi
# <<< korean_input guix-env <<<
EOF
    fi
    chown "$uid:$gid" "$prof" 2>/dev/null || true
  done

  if command -v sway >/dev/null 2>&1 || [[ -x /run/current-system/profile/bin/sway || -x "$target_home/.guix-profile/bin/sway" || -f "$target_home/.config/sway/config" ]]; then
    local sway_cfg="$target_home/.config/sway/config"
    local default_sway_cfg=""
    if [[ -f /run/current-system/profile/etc/sway/config ]]; then
      default_sway_cfg="/run/current-system/profile/etc/sway/config"
    elif [[ -f /etc/sway/config ]]; then
      default_sway_cfg="/etc/sway/config"
    fi
    if [[ -f "$sway_cfg" || -n "$default_sway_cfg" ]]; then
      mkdir -p "$target_home/.config/sway"
      [[ ! -f "$sway_cfg" && -n "$default_sway_cfg" ]] && cp "$default_sway_cfg" "$sway_cfg"
      if [[ "$ime" == "ibus" ]]; then
        if ! grep -qE '^[[:space:]]*exec(_always)?[[:space:]]+.*(ibus-daemon|ibus[[:space:]]+start)' "$sway_cfg" 2>/dev/null; then
          cat >> "$sway_cfg" <<'EOF'

# Korean input method (ibus)
exec sh -c 'ibus start --type wayland 2>/dev/null || ibus-daemon -drxR'
EOF
        fi
      else
        if ! grep -qE '^[[:space:]]*exec(_always)?[[:space:]]+.*fcitx5' "$sway_cfg" 2>/dev/null; then
          cat >> "$sway_cfg" <<'EOF'

# Korean input method (fcitx5)
exec fcitx5 -d
EOF
        fi
      fi
      chown -R "$uid:$gid" "$target_home/.config/sway" 2>/dev/null || true
    fi
  fi

  if command -v kwin_wayland >/dev/null 2>&1 || [[ -x /run/current-system/profile/bin/kwin_wayland || -x /run/current-system/profile/bin/plasmashell || -f "$target_home/.config/kwinrc" ]]; then
    local kwin_im_desktop="" cand
    if [[ "$ime" == "ibus" ]]; then
      for cand in \
        "$target_home/.guix-profile/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop" \
        "/run/current-system/profile/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop" \
        "/usr/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop"; do
        if [[ -f "$cand" ]]; then
          kwin_im_desktop="$cand"
          break
        fi
      done
    else
      for cand in \
        "$target_home/.guix-profile/share/applications/fcitx5-wayland-launcher.desktop" \
        "$target_home/.guix-profile/share/applications/org.fcitx.Fcitx5.desktop" \
        "/run/current-system/profile/share/applications/fcitx5-wayland-launcher.desktop" \
        "/run/current-system/profile/share/applications/org.fcitx.Fcitx5.desktop"; do
        if [[ -f "$cand" ]]; then
          kwin_im_desktop="$cand"
          break
        fi
      done
    fi
    if [[ -n "$kwin_im_desktop" ]]; then
      local kwinrc="$target_home/.config/kwinrc"
      mkdir -p "$target_home/.config"
      if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file "$kwinrc" --group Wayland --key InputMethod "$kwin_im_desktop" 2>/dev/null || true
      elif [[ -x /run/current-system/profile/bin/kwriteconfig6 ]]; then
        /run/current-system/profile/bin/kwriteconfig6 --file "$kwinrc" --group Wayland --key InputMethod "$kwin_im_desktop" 2>/dev/null || true
      elif command -v kwriteconfig5 >/dev/null 2>&1; then
        kwriteconfig5 --file "$kwinrc" --group Wayland --key InputMethod "$kwin_im_desktop" 2>/dev/null || true
      elif [[ -f "$kwinrc" ]]; then
        awk -v im="$kwin_im_desktop" '
          BEGIN { in_wayland=0; found_wayland=0; updated=0 }
          /^\[Wayland\]$/ { in_wayland=1; found_wayland=1; print; next }
          /^\[/ {
            if (in_wayland && !updated) { print "InputMethod=" im; updated=1 }
            in_wayland=0; print; next
          }
          in_wayland && /^InputMethod(\[\$e\])?=/ {
            if (!updated) { print "InputMethod=" im; updated=1 }
            next
          }
          { print }
          END {
            if (in_wayland && !updated) { print "InputMethod=" im }
            else if (!found_wayland) { print ""; print "[Wayland]"; print "InputMethod=" im }
          }
        ' "$kwinrc" > "${kwinrc}.tmp" && mv "${kwinrc}.tmp" "$kwinrc"
      else
        printf '[Wayland]\nInputMethod=%s\n' "$kwin_im_desktop" > "$kwinrc"
      fi
      chown "$uid:$gid" "$target_home/.config" "$kwinrc" 2>/dev/null || true
    fi
  fi
}

apply_guix_gdm_korean_fonts() {
  local _target_home="${1:-${TARGET_HOME:-}}"
  if [[ ! -f /etc/config.scm ]]; then
    warn "$(msg "/etc/config.scm 파일을 찾을 수 없어 로그인 화면(GDM) 한글 폰트 자동 적용을 건너뜁니다." "/etc/config.scm not found; skipping automatic GDM Korean font setup.")"
    return 0
  fi

  if [[ -d /run/current-system/profile/share/fonts ]] && \
     find /run/current-system/profile/share/fonts -iname '*noto*cjk*' 2>/dev/null | grep -q .; then
    ok "$(msg "로그인 화면(GDM) 시스템 프로필에 Noto CJK 한글 폰트가 이미 설치되어 있습니다." "Noto CJK Korean fonts are already present in the system profile for GDM.")"
    return 0
  fi

  local wrapper="/etc/korean-fonts-config.scm"
  info "$(msg "원본 /etc/config.scm 은 수정하지 않고 상속 래퍼($wrapper)를 생성합니다..." "Creating inheritance wrapper ($wrapper) without modifying /etc/config.scm...")"
  cat > "$wrapper" <<'EOF'
;; Generated by korean_input installer (inherits /etc/config.scm without modifying it)
(use-modules (gnu)
             (gnu packages))

(define base-os (load "/etc/config.scm"))

(operating-system
  (inherit base-os)
  (packages
    (cons (specification->package "font-google-noto-sans-cjk")
          (operating-system-packages base-os))))
EOF

  local _guix_bin="guix" _is_pulled_guix="false"
  if [[ -n "$_target_home" && -x "$_target_home/.config/guix/current/bin/guix" ]]; then
    _guix_bin="$_target_home/.config/guix/current/bin/guix"
    _is_pulled_guix="true"
  elif [[ -x "/root/.config/guix/current/bin/guix" ]]; then
    _guix_bin="/root/.config/guix/current/bin/guix"
    _is_pulled_guix="true"
  elif [[ -x "/run/current-system/profile/bin/guix" ]]; then
    _guix_bin="/run/current-system/profile/bin/guix"
  fi
  local -a _reconf_env=()
  [[ "${FORCE_C_MESSAGES:-false}" == "true" ]] && _reconf_env=("LC_MESSAGES=C")

  local _sys_commit=""
  _sys_commit=$(LC_ALL=C "$_guix_bin" system describe 2>/dev/null | awk '
    /^[[:space:]]*guix:[[:space:]]*$/ { in_guix=1; next }
    in_guix && /^[[:space:]]*commit:[[:space:]]*/ { print $2; exit }
    in_guix && /^[[:space:]]*[^[:space:]]+:[[:space:]]*$/ { in_guix=0 }
  ' || true)
  [[ "$_sys_commit" =~ ^[0-9a-f]{40}$ ]] || _sys_commit=""

  local _reconf_ok="false"
  if [[ "$_is_pulled_guix" != "true" && -n "$_sys_commit" ]]; then
    log "$(msg "현재 시스템 커밋(${_sys_commit:0:7})에 맞춰 guix time-machine으로 $wrapper 재구성 중 (수 분 소요될 수 있음)..." "Reconfiguring $wrapper pinned to current system commit (${_sys_commit:0:7}) via guix time-machine (may take a few minutes)...")"
    if env ${_reconf_env[@]+"${_reconf_env[@]}"} "$_guix_bin" time-machine --commit="$_sys_commit" -- system reconfigure "$wrapper"; then
      _reconf_ok="true"
    fi
  else
    log "$(msg "guix system reconfigure $wrapper 실행 중 (수 분 소요될 수 있음)..." "Running guix system reconfigure $wrapper (may take a few minutes)...")"
    if env ${_reconf_env[@]+"${_reconf_env[@]}"} "$_guix_bin" system reconfigure "$wrapper"; then
      _reconf_ok="true"
    elif [[ -n "$_sys_commit" ]]; then
      warn "$(msg "채널 커밋 불일치 등으로 기본 reconfigure가 실패하여 현재 시스템 커밋(${_sys_commit:0:7})으로 guix time-machine 재시도 중..." "Default reconfigure failed; retrying pinned to current system commit (${_sys_commit:0:7}) via guix time-machine...")"
      if env ${_reconf_env[@]+"${_reconf_env[@]}"} "$_guix_bin" time-machine --commit="$_sys_commit" -- system reconfigure "$wrapper"; then
        _reconf_ok="true"
      fi
    fi
  fi

  if [[ "$_reconf_ok" == "true" ]]; then
    ok "$(msg "로그인 화면(GDM) 한글 폰트 시스템 적용 완료! 재부팅 후 GDM 로그인 화면에도 한글이 정상 표시됩니다." "GDM login screen Korean fonts applied! Korean text on GDM will render properly after reboot.")"
    info "$(msg "참고: 원본 /etc/config.scm 은 그대로 보존되었으며, 추후 시스템 설정을 변경할 때는 $wrapper 도 함께 참고하세요." "Note: /etc/config.scm was left untouched. Keep $wrapper in mind for future system reconfigurations.")"
  else
    warn "$(msg "guix system reconfigure $wrapper 실행에 실패했습니다. 원본 /etc/config.scm 은 변경되지 않았습니다." "guix system reconfigure $wrapper failed. Original /etc/config.scm was left untouched.")"
    info "$(msg "커스텀 채널을 사용 중이라면 'sudo guix pull && sudo guix system reconfigure $wrapper'를 실행해 보세요." "If you use custom channels, try running 'sudo guix pull && sudo guix system reconfigure $wrapper'.")"
  fi
  return 0
}

print_guix_system_config_guide() {
  local selected_ime="${1:-ibus}"
  local pkg_list env_pairs
  if [[ "$selected_ime" == "fcitx5" ]]; then
    pkg_list="'(\"fcitx5\" \"fcitx5-hangul\" \"fcitx5-gtk\" \"fcitx5-qt\" \"fcitx5-configtool\" \"font-google-noto-sans-cjk\")"
    env_pairs="'((\"XMODIFIERS\" . \"@im=fcitx\") (\"GTK_IM_MODULE\" . \"fcitx\") (\"QT_IM_MODULE\" . \"fcitx\"))"
  else
    pkg_list="'(\"ibus\" \"ibus-hangul\" \"font-google-noto-sans-cjk\" \"glib:bin\" \"dconf\")"
    env_pairs="'((\"XMODIFIERS\" . \"@im=ibus\") (\"GTK_IM_MODULE\" . \"ibus\") (\"QT_IM_MODULE\" . \"ibus\"))"
  fi

  echo
  echo "============================================================"
  if [[ "$IS_KO" == "true" ]]; then
    echo " ${ICO_INFO} Guix System (/etc/config.scm) 수동 편집 가이드 (Before → After)"
    echo " (/etc/environment를 직접 수정하지 않고 /etc/config.scm에 선언적으로 추가)"
    echo
    echo " [1] 파일 열기: sudo nano /etc/config.scm"
    echo
    echo " [2] 기존 파일(Before) 형태 예시:"
    echo "   (use-modules (gnu))"
    echo "   (operating-system ..."
    echo "     (packages (append (list ...) %base-packages))"
    echo "     (services (append (list (service gnome-desktop-service-type) ...) %desktop-services)))"
    echo
    echo " [3] 수정 후(After) — 아래 3군데(◀ 추가)만 정확한 위치에 넣으세요:"
    echo "   (use-modules (gnu)"
    echo "                (gnu services)   ;; ◀ 추가"
    echo "                (gnu packages))  ;; ◀ 추가"
    echo
    echo "   ;; 주의: (specifications->packages ...)는 (list ...) 바깥, %base-packages 앞에 넣기!"
    echo "   (packages"
    echo "     (append"
    echo "       (list ...)"
    echo "       (specifications->packages ${pkg_list})  ;; ◀ 추가"
    echo "       %base-packages))"
    echo "   ;; (만약 기존이 (packages %base-packages) 라면: (packages (append (specifications->packages ${pkg_list}) %base-packages)))"
    echo
    echo "   ;; 주의: (simple-service ...)는 (list ...) 안쪽에 넣기!"
    echo "   (services"
    echo "     (append"
    echo "       (list"
    echo "         ..."
    echo "         (simple-service 'korean-ime-session-env session-environment-service-type  ;; ◀ 추가"
    echo "                         ${env_pairs}))"
    echo "       %desktop-services))"
    echo
    echo " [4] 저장 후 적용: sudo guix system reconfigure /etc/config.scm"
    echo " [5] 재부팅(또는 재로그인) 후 한글 입력 확인"
    echo "     (참고: GNOME/KDE Wayland에서 Qt6 네이티브 입력 우선 시 GTK_IM_MODULE/QT_IM_MODULE 대신 QT_IM_MODULES=\"wayland;${selected_ime}\" 사용 가능)"
    echo " 상세 예시: https://github.com/stream9k/korean_input/blob/main/scripts/guix/guix-declarative.scm"
  else
    echo " ${ICO_INFO} Guix System (/etc/config.scm) Manual Guide (Before → After)"
    echo " (Declarative setup in /etc/config.scm without manually editing /etc/environment)"
    echo
    echo " [1] Open file: sudo nano /etc/config.scm"
    echo
    echo " [2] Typical existing structure (Before):"
    echo "   (use-modules (gnu))"
    echo "   (operating-system ..."
    echo "     (packages (append (list ...) %base-packages))"
    echo "     (services (append (list (service gnome-desktop-service-type) ...) %desktop-services)))"
    echo
    echo " [3] Updated structure (After) — add ONLY the 3 parts marked ';; <-- ADD':"
    echo "   (use-modules (gnu)"
    echo "                (gnu services)   ;; <-- ADD"
    echo "                (gnu packages))  ;; <-- ADD"
    echo
    echo "   ;; NOTE: Put (specifications->packages ...) OUTSIDE (list ...), right before %base-packages!"
    echo "   (packages"
    echo "     (append"
    echo "       (list ...)"
    echo "       (specifications->packages ${pkg_list})  ;; <-- ADD"
    echo "       %base-packages))"
    echo "   ;; (If your file simply has (packages %base-packages), use: (packages (append (specifications->packages ${pkg_list}) %base-packages)))"
    echo
    echo "   ;; NOTE: Put (simple-service ...) INSIDE (list ...)!"
    echo "   (services"
    echo "     (append"
    echo "       (list"
    echo "         ..."
    echo "         (simple-service 'korean-ime-session-env session-environment-service-type  ;; <-- ADD"
    echo "                         ${env_pairs}))"
    echo "       %desktop-services))"
    echo
    echo " [4] Save & apply: sudo guix system reconfigure /etc/config.scm"
    echo " [5] Reboot (or re-login) and test Korean input"
    echo "     (Tip: On GNOME/KDE Wayland, you can replace GTK_IM_MODULE/QT_IM_MODULE with QT_IM_MODULES=\"wayland;${selected_ime}\" for native Qt6 input)"
    echo " Full example: https://github.com/stream9k/korean_input/blob/main/scripts/guix/guix-declarative.scm"
  fi
  echo "============================================================"
}

run_guix_home_declarative_install() {
  local target_user="$1"
  local target_home="$2"
  local target_uid="$3"
  local target_gid="$4"
  local desktop="$5"
  local session_type="$6"
  local selected_ime="$7"
  local pretty_name="$8"

  local home_scm="$target_home/home.scm"
  if [[ -e "$home_scm" ]]; then
    echo
    echo "============================================================"
    if [[ "$IS_KO" == "true" ]]; then
      echo " ${ICO_WARN} 기존 $home_scm 파일이 이미 존재하므로 안전을 위해 덮어쓰지 않고 중단했습니다."
      echo " 아래 블록을 기존 $home_scm 파일에 병합한 뒤 적용하세요:"
      echo
      echo " 1) (use-modules ...) 에 추가: (gnu home services) (gnu packages)"
      echo " 2) (packages ...) 안에 추가:"
      if [[ "$selected_ime" == "fcitx5" ]]; then
        echo "    \"fcitx5\" \"fcitx5-hangul\" \"fcitx5-gtk\" \"fcitx5-qt\" \"fcitx5-configtool\" \"font-google-noto-sans-cjk\""
      else
        echo "    \"ibus\" \"ibus-hangul\" \"font-google-noto-sans-cjk\" \"glib:bin\" \"dconf\""
      fi
      echo " 3) (services (list ...)) 안에 추가:"
      echo "    (simple-service 'korean-ime-env home-environment-variables-service-type"
      if [[ "$selected_ime" == "fcitx5" ]]; then
        echo "      '((\"XMODIFIERS\" . \"@im=fcitx\") (\"GTK_IM_MODULE\" . \"fcitx\") (\"QT_IM_MODULE\" . \"fcitx\")))"
      else
        echo "      '((\"IBUS_COMPONENT_PATH\" . \"\$HOME/.guix-home/profile/share/ibus/component:/run/current-system/profile/share/ibus/component\")"
        echo "        (\"XMODIFIERS\" . \"@im=ibus\") (\"GTK_IM_MODULE\" . \"ibus\") (\"QT_IM_MODULE\" . \"ibus\")))"
      fi
      echo " 4) 적용: guix home reconfigure ~/home.scm"
      echo " ${ICO_TIP} 또는 이 스크립트 재실행 후 '2'번(명령형 즉시 설치)이나 '3'번(/etc/config.scm 가이드)을 선택할 수 있습니다."
    else
      echo " ${ICO_WARN} Existing $home_scm detected. Aborting without overwriting your file."
      echo " Merge these blocks into your existing $home_scm and apply:"
      echo
      echo " 1) Add to (use-modules ...): (gnu home services) (gnu packages)"
      echo " 2) Add inside (packages ...):"
      if [[ "$selected_ime" == "fcitx5" ]]; then
        echo "    \"fcitx5\" \"fcitx5-hangul\" \"fcitx5-gtk\" \"fcitx5-qt\" \"fcitx5-configtool\" \"font-google-noto-sans-cjk\""
      else
        echo "    \"ibus\" \"ibus-hangul\" \"font-google-noto-sans-cjk\" \"glib:bin\" \"dconf\""
      fi
      echo " 3) Add inside (services (list ...)):"
      echo "    (simple-service 'korean-ime-env home-environment-variables-service-type"
      if [[ "$selected_ime" == "fcitx5" ]]; then
        echo "      '((\"XMODIFIERS\" . \"@im=fcitx\") (\"GTK_IM_MODULE\" . \"fcitx\") (\"QT_IM_MODULE\" . \"fcitx\")))"
      else
        echo "      '((\"IBUS_COMPONENT_PATH\" . \"\$HOME/.guix-home/profile/share/ibus/component:/run/current-system/profile/share/ibus/component\")"
        echo "        (\"XMODIFIERS\" . \"@im=ibus\") (\"GTK_IM_MODULE\" . \"ibus\") (\"QT_IM_MODULE\" . \"ibus\")))"
      fi
      echo " 4) Apply: guix home reconfigure ~/home.scm"
      echo " ${ICO_TIP} Or re-run this script and choose '2' (Imperative fallback) or '3' (/etc/config.scm guide)."
    fi
    echo "============================================================"
    exit 0
  fi

  mkdir -p "$(dirname "$LOG_FILE")"
  LOG_ENABLED=true
  log "$(msg "=== Guix Home 선언적 한글 입력기 설치 시작 (v$SCRIPT_VERSION) ===" "=== Starting Guix Home Declarative Korean IME Setup (v$SCRIPT_VERSION) ===")"
  info "$(msg "감지된 OS: $pretty_name | 입력기: $selected_ime" "Detected OS: $pretty_name | IME: $selected_ime")"
  info "$(msg "대상 사용자: $target_user (UID=$target_uid, HOME=$target_home)" "Target user: $target_user (UID=$target_uid, HOME=$target_home)")"
  info "$(msg "감지된 데스크톱/세션: $desktop / $session_type" "Detected desktop/session: $desktop / $session_type")"

  local _guix_env_prefix=""
  if [[ "${FORCE_C_MESSAGES:-false}" == "true" ]]; then
    _guix_env_prefix="unset LC_ALL LANGUAGE; export LC_MESSAGES=C; "
  fi
  local _guix_find='GUIX_BIN=guix; [ -x "$HOME/.config/guix/current/bin/guix" ] && GUIX_BIN="$HOME/.config/guix/current/bin/guix"; '

  if [[ "$selected_ime" == "fcitx5" ]]; then
    if ! su -s /bin/sh - "$target_user" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" show fcitx5-hangul >/dev/null 2>&1"; then
      log "$(msg "[1/4] 현재 Guix 채널에 fcitx5-hangul이 없어 'guix pull'로 채널을 업데이트합니다 (수 분 소요될 수 있음)..." "[1/4] fcitx5-hangul not found in current Guix channel; running 'guix pull' first (may take several minutes)...")"
      su -s /bin/sh - "$target_user" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" pull"
    fi
  fi

  log "$(msg "[2/4] $home_scm 선언 파일 생성 중..." "[2/4] Generating declarative $home_scm...")"
  local is_wayland_safe=false
  if [[ "$session_type" == "wayland" ]] && [[ "$desktop" =~ [Gg][Nn][Oo][Mm][Ee]|[Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
    is_wayland_safe=true
  fi

  if [[ "$selected_ime" == "fcitx5" ]]; then
    if [[ "$is_wayland_safe" == "true" ]]; then
      cat > "$home_scm" <<'EOF'
;; Generated by korean_input installer (Guix Home declarative setup - fcitx5)
(use-modules (gnu home)
             (gnu services)
             (gnu home services)
             (gnu packages))

(home-environment
  (packages
    (specifications->packages
      '("fcitx5"
        "fcitx5-hangul"
        "fcitx5-gtk"
        "fcitx5-qt"
        "fcitx5-configtool"
        "font-google-noto-sans-cjk")))
  (services
    (list
      (simple-service 'korean-ime-env
                      home-environment-variables-service-type
                      '(("XMODIFIERS"    . "@im=fcitx")
                        ("QT_IM_MODULES" . "wayland;fcitx"))))))
EOF
    else
      cat > "$home_scm" <<'EOF'
;; Generated by korean_input installer (Guix Home declarative setup - fcitx5)
(use-modules (gnu home)
             (gnu services)
             (gnu home services)
             (gnu packages))

(home-environment
  (packages
    (specifications->packages
      '("fcitx5"
        "fcitx5-hangul"
        "fcitx5-gtk"
        "fcitx5-qt"
        "fcitx5-configtool"
        "font-google-noto-sans-cjk")))
  (services
    (list
      (simple-service 'korean-ime-env
                      home-environment-variables-service-type
                      '(("XMODIFIERS"    . "@im=fcitx")
                        ("GTK_IM_MODULE" . "fcitx")
                        ("QT_IM_MODULE"  . "fcitx"))))))
EOF
    fi
  else
    if [[ "$is_wayland_safe" == "true" ]]; then
      cat > "$home_scm" <<'EOF'
;; Generated by korean_input installer (Guix Home declarative setup - ibus)
(use-modules (gnu home)
             (gnu services)
             (gnu home services)
             (gnu packages))

(home-environment
  (packages
    (specifications->packages
      '("ibus"
        "ibus-hangul"
        "font-google-noto-sans-cjk"
        "glib:bin"
        "dconf")))
  (services
    (list
      (simple-service 'korean-ime-env
                      home-environment-variables-service-type
                      '(("IBUS_COMPONENT_PATH" . "$HOME/.guix-home/profile/share/ibus/component:/run/current-system/profile/share/ibus/component")
                        ("XMODIFIERS"          . "@im=ibus")
                        ("QT_IM_MODULES"       . "wayland;ibus"))))))
EOF
    else
      cat > "$home_scm" <<'EOF'
;; Generated by korean_input installer (Guix Home declarative setup - ibus)
(use-modules (gnu home)
             (gnu services)
             (gnu home services)
             (gnu packages))

(home-environment
  (packages
    (specifications->packages
      '("ibus"
        "ibus-hangul"
        "font-google-noto-sans-cjk"
        "glib:bin"
        "dconf")))
  (services
    (list
      (simple-service 'korean-ime-env
                      home-environment-variables-service-type
                      '(("IBUS_COMPONENT_PATH" . "$HOME/.guix-home/profile/share/ibus/component:/run/current-system/profile/share/ibus/component")
                        ("XMODIFIERS"          . "@im=ibus")
                        ("GTK_IM_MODULE"       . "ibus")
                        ("QT_IM_MODULE"        . "ibus"))))))
EOF
    fi
  fi
  chown "$target_uid:$target_gid" "$home_scm"
  ok "$(msg "$home_scm 생성 완료" "Created $home_scm")"

  log "$(msg "[3/4] 사용자 권한으로 'guix home reconfigure ~/home.scm' 실행 중..." "[3/4] Running 'guix home reconfigure ~/home.scm' as $target_user...")"
  su -s /bin/sh - "$target_user" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" home reconfigure \"$home_scm\""
  ok "$(msg "guix home reconfigure 완료" "guix home reconfigure completed")"

  log "$(msg "[4/4] 입력기 초기화 및 세션/자동시작 후처리..." "[4/4] Initializing IME and session/autostart...")"
  disable_conflicting_imes "$selected_ime" "$target_user" "$target_home" "$target_uid" "$target_gid" "$desktop"

  if [[ "$selected_ime" == "ibus" ]]; then
    local _ghp="$target_home/.guix-home/profile"
    local -a _gh_env=(
      "PATH=$_ghp/bin:/run/current-system/profile/bin:$PATH"
      "XDG_DATA_DIRS=$_ghp/share:/run/current-system/profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
      "GIO_EXTRA_MODULES=$_ghp/lib/gio/modules:/run/current-system/profile/lib/gio/modules"
      "IBUS_COMPONENT_PATH=$_ghp/share/ibus/component:/run/current-system/profile/share/ibus/component"
    )
    local _gh_sh="export PATH=\"\$HOME/.guix-home/profile/bin:/run/current-system/profile/bin:\$PATH\" XDG_DATA_DIRS=\"\$HOME/.guix-home/profile/share:/run/current-system/profile/share:\${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" GIO_EXTRA_MODULES=\"\$HOME/.guix-home/profile/lib/gio/modules:/run/current-system/profile/lib/gio/modules\" IBUS_COMPONENT_PATH=\"\$HOME/.guix-home/profile/share/ibus/component:/run/current-system/profile/share/ibus/component\"; "
    local _bus _xrd=""
    _bus=$(detect_user_dbus_bus "$target_uid" || true)
    [[ -d "/run/user/$target_uid" ]] && _xrd="XDG_RUNTIME_DIR=/run/user/$target_uid"

    local _sources="[('ibus', 'hangul')]"
    local _preload="['hangul']"
    local _triggers="['<Super>space']"
    local _hkeys="Hangul,Control+space"
    if [[ -n "$_bus" ]] && command -v sudo >/dev/null 2>&1; then
      _set_gh_gs() {
        local _sc="$1" _ky="$2" _gv="$3" _dp="$4" _dv="$5"
        sudo -u "$target_user" env ${_xrd:+"$_xrd"} DBUS_SESSION_BUS_ADDRESS="$_bus" "${_gh_env[@]}" \
          gsettings set "$_sc" "$_ky" "$_gv" 2>/dev/null || \
        sudo -u "$target_user" env ${_xrd:+"$_xrd"} DBUS_SESSION_BUS_ADDRESS="$_bus" "${_gh_env[@]}" \
          dconf write "$_dp" "$_dv" 2>/dev/null || true
      }
      _set_gh_gs org.gnome.desktop.input-sources sources "$_sources" /org/gnome/desktop/input-sources/sources "$_sources"
      _set_gh_gs org.freedesktop.ibus.general preload-engines "$_preload" /org/freedesktop/ibus/general/preload-engines "$_preload"
      _set_gh_gs org.freedesktop.ibus.general engines-order "$_preload" /org/freedesktop/ibus/general/engines-order "$_preload"
      _set_gh_gs org.freedesktop.ibus.general.hotkey triggers "$_triggers" /org/freedesktop/ibus/general/hotkey/triggers "$_triggers"
      _set_gh_gs org.freedesktop.ibus.engine.hangul switch-keys "$_hkeys" /org/freedesktop/ibus/engine/hangul/switch-keys "'$_hkeys'"
      _set_gh_gs org.freedesktop.ibus.engine.hangul initial-input-mode 'latin' /org/freedesktop/ibus/engine/hangul/initial-input-mode "'latin'"
      sudo -u "$target_user" env ${_xrd:+"$_xrd"} DBUS_SESSION_BUS_ADDRESS="$_bus" "${_gh_env[@]}" ibus write-cache 2>/dev/null || true
      if proc_running "$target_uid" "ibus-daemon"; then
        sudo -u "$target_user" env ${_xrd:+"$_xrd"} DBUS_SESSION_BUS_ADDRESS="$_bus" "${_gh_env[@]}" ibus restart 2>/dev/null || true
        sleep 1
        sudo -u "$target_user" env ${_xrd:+"$_xrd"} DBUS_SESSION_BUS_ADDRESS="$_bus" "${_gh_env[@]}" ibus engine hangul 2>/dev/null || true
      fi
    else
      _set_gh_fb() {
        local _sc="$1" _ky="$2" _gv="$3" _dp="$4" _dv="$5"
        local _dc_esc
        _dc_esc=$(printf '%s' "$_dv" | sed "s/'/'\\\\''/g")
        run_as_user_sh "$target_user" "${_gh_sh}if command -v gsettings >/dev/null 2>&1 && gsettings set '$_sc' '$_ky' \"$_gv\" 2>/dev/null; then :; elif command -v dbus-run-session >/dev/null 2>&1; then dbus-run-session -- dconf write '$_dp' '$_dc_esc'; else dconf write '$_dp' '$_dc_esc'; fi" 2>/dev/null || true
      }
      _set_gh_fb org.gnome.desktop.input-sources sources "$_sources" /org/gnome/desktop/input-sources/sources "$_sources"
      _set_gh_fb org.freedesktop.ibus.general preload-engines "$_preload" /org/freedesktop/ibus/general/preload-engines "$_preload"
      _set_gh_fb org.freedesktop.ibus.general engines-order "$_preload" /org/freedesktop/ibus/general/engines-order "$_preload"
      _set_gh_fb org.freedesktop.ibus.general.hotkey triggers "$_triggers" /org/freedesktop/ibus/general/hotkey/triggers "$_triggers"
      _set_gh_fb org.freedesktop.ibus.engine.hangul switch-keys "$_hkeys" /org/freedesktop/ibus/engine/hangul/switch-keys "'$_hkeys'"
      _set_gh_fb org.freedesktop.ibus.engine.hangul initial-input-mode 'latin' /org/freedesktop/ibus/engine/hangul/initial-input-mode "'latin'"
      run_as_user_sh "$target_user" "${_gh_sh}ibus write-cache" 2>/dev/null || true
    fi

    if [[ ! "${desktop,,}" == *"gnome"* ]]; then
      local _adir="$target_home/.config/autostart"
      mkdir -p "$_adir"
      cat > "$_adir/ibus-daemon.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=IBus Daemon
Exec=sh -c '[ "${XDG_SESSION_TYPE:-}" != "wayland" ] && exec ibus-daemon -drxR'
NotShowIn=GNOME;
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
      chown -R "$target_uid:$target_gid" "$_adir"
    fi
  else
    write_fcitx5_user_config "$target_home" "$target_uid" "$target_gid"
    write_autostart_fcitx5 "$target_home" "$target_uid" "$target_gid"
    configure_kde_virtual_keyboard "$target_home" "$target_uid" "$target_gid" "$target_user" "$desktop"
    if [[ -f "$target_home/.config/sway/config" ]] && ! grep -qE '^[[:space:]]*exec(_always)?[[:space:]]+.*fcitx5' "$target_home/.config/sway/config" 2>/dev/null; then
      printf '\n# Korean input method (fcitx5)\nexec fcitx5 -d\n' >> "$target_home/.config/sway/config"
      chown "$target_uid:$target_gid" "$target_home/.config/sway/config" 2>/dev/null || true
    fi
  fi

  register_first_login_guide "$target_home" "$target_uid" "$target_gid" "$GUIDE_IS_KO" "$selected_ime" "$desktop"
  apply_guix_gdm_korean_fonts "$target_home"

  echo
  echo "============================================================"
  if [[ "$IS_KO" == "true" ]]; then
    echo " ${ICO_DONE} Guix 선언적 완전 자동 설치 완료! ($pretty_name / $selected_ime)"
    echo " ${ICO_CFG} 사용자 설정: $home_scm | 로그인 화면(GDM) 설정: /etc/korean-fonts-config.scm (/etc/config.scm 원본 보존)"
    echo " ${ICO_ARROW} 재부팅(또는 재로그인)하면 로그인 화면 한글 폰트와 입력기가 모두 적용됩니다."
    echo " ${ICO_TIP} 이후 사용자 설정 재적용: guix home reconfigure ~/home.scm"
    if [[ "${desktop,,}" == *"fluxbox"* || -d "$target_home/.fluxbox" ]]; then
      echo " ${ICO_INFO} Fluxbox 안내: Rofi 기반 시작 메뉴(MX Appfinder)는 런처 자체 한계로 한글 직접 조합이 지원되지 않습니다 (영문 검색 및 일반 앱 내 한글 입력은 정상 작동)."
    fi
    echo " ${ICO_LOG} 로그: $LOG_FILE"
  else
    echo " ${ICO_DONE} Guix declarative full auto-install complete! ($pretty_name / $selected_ime)"
    echo " ${ICO_CFG} User config: $home_scm | GDM config: /etc/korean-fonts-config.scm (/etc/config.scm preserved)"
    echo " ${ICO_ARROW} Reboot (or re-login) to activate both GDM Korean fonts and your Korean IME."
    echo " ${ICO_TIP} To re-apply user config later: guix home reconfigure ~/home.scm"
    if [[ "${desktop,,}" == *"fluxbox"* || -d "$target_home/.fluxbox" ]]; then
      echo " ${ICO_INFO} Fluxbox Note: Rofi-based start menus (MX Appfinder) do not support direct CJK composition (English search and normal apps work fine)."
    fi
    echo " ${ICO_LOG} Log: $LOG_FILE"
  fi
  echo "============================================================"
  exit 0
}

register_first_login_guide() {
  local target_home="$1"
  local target_uid="$2"
  local target_gid="$3"
  local is_ko="$4"
  local selected_ime="$5"
  local desktop="$6"

  local autostart_dir="$target_home/.config/autostart"
  local bin_dir="$target_home/.local/bin"
  local guide_bin="$bin_dir/hangul-first-login-guide.sh"
  local desktop_file="$autostart_dir/hangul-first-login-guide.desktop"

  mkdir -p "$autostart_dir" "$bin_dir"

  local title msg
  if [[ "$is_ko" == "true" ]]; then
    title="리눅스 한글 입력기 안내"
    msg="${ICO_DONE} 리눅스 한글 입력기 설정이 완료되었습니다!\n\n"
    if [[ "$selected_ime" != "ibus" && "$desktop" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
      msg+="${ICO_MON} KDE Plasma 가상 키보드(Fcitx 5) 자동 설정됨 (미적용 시: 시스템 설정 → 입력 장치 → 가상 키보드에서 확인)\n"
    fi
    if [[ "$selected_ime" == "ibus" ]]; then
      msg+="${ICO_KEY} 전환 단축키: Ctrl+Space 또는 한/영 키\n"
      msg+="${ICO_CFG} 설정: ibus-setup (GNOME: 설정 → 키보드 → 입력 소스)\n"
    else
      if [[ "${GNOME_KIMPANEL_STATUS:-}" == "enabled" ]]; then
        msg+="${ICO_MON} GNOME 상단바 한/영 아이콘용 확장(Input Method Panel / kimpanel@kde.org) 자동 활성화됨 (미표시 시 확장 앱 확인)\n"
      elif [[ "${GNOME_KIMPANEL_STATUS:-}" == "not-available" ]]; then
        msg+="${ICO_TIP} GNOME 상단바 한/영 아이콘 표시: 확장 관리자(Extension Manager) 또는 extensions.gnome.org 에서 'Input Method Panel' (kimpanel) 설치 권장\n"
      fi
      msg+="${ICO_KEY} 전환 단축키: 한/영 키, Ctrl+Space\n"
      msg+="${ICO_TIP} 영문 키보드 사용 시: fcitx5-configtool 에서 오른쪽 Alt(Alt_R) 등록 가능\n"
      msg+="   (Firefox 메뉴와 Alt키 충돌 시: 설정→키보드→키바인딩→키보드옵션에서 '오른쪽 ALT를 한/영키로 만들기' 체크)\n"
      msg+="${ICO_CFG} 설정: fcitx5-configtool | 진단: fcitx5-diagnose\n"
    fi
    if [[ "${desktop,,}" == *"fluxbox"* || -d "$target_home/.fluxbox" ]]; then
      msg+="${ICO_INFO} Fluxbox 안내: Rofi 기반 시작 메뉴(MX Appfinder)는 런처 한계로 한글 직접 조합 미지원 (영문 검색 및 일반 앱 내 한글 입력은 정상 작동)\n"
    fi
    msg+="${ICO_LOG} 로그: $LOG_FILE\n"
    msg+="${ICO_SEARCH} 미작동 시: 설치 페이지(https://stream9k.github.io/korean_input/)의 3단계(설치 후 검증) 참고\n\n"
    msg+="(${ICO_TIP} 이 안내창은 재부팅 후 1회만 표시되며 자동으로 삭제됩니다.)"
  else
    title="Linux Korean Input Guide"
    msg="${ICO_DONE} Korean Input Method setup complete!\n\n"
    if [[ "$selected_ime" != "ibus" && "$desktop" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
      msg+="${ICO_MON} KDE Plasma Virtual Keyboard (Fcitx 5) auto-configured (if inactive, check System Settings -> Input Devices -> Virtual Keyboard)\n"
    fi
    if [[ "$selected_ime" == "ibus" ]]; then
      msg+="${ICO_KEY} Toggle: Ctrl+Space or Hangul key\n"
      msg+="${ICO_CFG} Config: ibus-setup (GNOME: Settings -> Keyboard -> Input Sources)\n"
    else
      if [[ "${GNOME_KIMPANEL_STATUS:-}" == "enabled" ]]; then
        msg+="${ICO_MON} GNOME top-bar extension (Input Method Panel / kimpanel@kde.org) auto-enabled (if missing, check the Extensions app)\n"
      elif [[ "${GNOME_KIMPANEL_STATUS:-}" == "not-available" ]]; then
        msg+="${ICO_TIP} GNOME top-bar IME indicator: install 'Input Method Panel' (kimpanel) via Extension Manager or extensions.gnome.org\n"
      fi
      msg+="${ICO_KEY} Toggle keys: Hangul key, Ctrl+Space\n"
      msg+="${ICO_TIP} US Keyboard tip: You can bind Right Alt (Alt_R) in fcitx5-configtool\n"
      msg+="${ICO_CFG} Config: fcitx5-configtool | Diagnose: fcitx5-diagnose\n"
    fi
    if [[ "${desktop,,}" == *"fluxbox"* || -d "$target_home/.fluxbox" ]]; then
      msg+="${ICO_INFO} Fluxbox Note: Rofi-based start menus (MX Appfinder) do not support direct CJK composition (English search and normal apps work fine)\n"
    fi
    msg+="${ICO_LOG} Log: $LOG_FILE\n"
    msg+="${ICO_SEARCH} Troubleshooting: Refer to Step 3 (Post-Install Verification) at https://stream9k.github.io/korean_input/\n\n"
    msg+="(${ICO_TIP} This notification is shown only once upon reboot and self-deletes.)"
  fi

  cat > "$guide_bin" <<EOF
#!/bin/sh
# One-shot first-login welcome notification (self-deleting)
sleep 2

TITLE="$title"
MSG=\$(printf "%b" "$msg")

if command -v kdialog >/dev/null 2>&1; then
  kdialog --title "\$TITLE" --msgbox "\$MSG" 2>/dev/null
elif command -v zenity >/dev/null 2>&1; then
  zenity --info --title="\$TITLE" --text="\$MSG" --width=480 2>/dev/null
elif command -v notify-send >/dev/null 2>&1; then
  notify-send -u critical -t 20000 "\$TITLE" "\$MSG" 2>/dev/null
fi

# Self-delete
rm -f "$desktop_file"
rm -f "$guide_bin"
EOF

  chmod +x "$guide_bin"

  cat > "$desktop_file" <<EOF
[Desktop Entry]
Type=Application
Name=Hangul First Login Guide
Exec=$guide_bin
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
EOF

  chown -R "$target_uid:$target_gid" "$autostart_dir" "$bin_dir"

  local guide_guard='hangul-first-login-guide\.sh'
  local sh_guide='# One-shot Korean input first-login guide
if [ -x "$HOME/.local/bin/hangul-first-login-guide.sh" ]; then
  "$HOME/.local/bin/hangul-first-login-guide.sh" &
fi'
  local exec_guide='sh -c '\''[ -x "$HOME/.local/bin/hangul-first-login-guide.sh" ] && "$HOME/.local/bin/hangul-first-login-guide.sh"'\'''

  ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "openbox" ".config/openbox/autostart" "/etc/xdg/openbox/autostart" "$guide_guard" "$sh_guide" "false" || true
  ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "bspwm" ".config/bspwm/bspwmrc" "/usr/share/doc/bspwm/examples/bspwmrc" "$guide_guard" "$sh_guide" "true" || true
  ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "sway" ".config/sway/config" "/etc/sway/config" "$guide_guard" "# One-shot Korean input first-login guide
exec ${exec_guide}" "false" || true
  ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "i3" ".config/i3/config" "/etc/i3/config" "$guide_guard" "# One-shot Korean input first-login guide
exec --no-startup-id ${exec_guide}" "false" || true
  ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "hyprland" ".config/hypr/hyprland.conf" "" "$guide_guard" "# One-shot Korean input first-login guide
exec-once = ${exec_guide}" "false" || true
  local has_ds_g=false
  if [[ -d "$target_home/.desktop-session" || -f /etc/desktop-session/startup || -x /usr/local/bin/desktop-session ]]; then
    has_ds_g=true
    ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "" ".desktop-session/startup" "/etc/desktop-session/startup" "$guide_guard" "$sh_guide" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true" || true
  fi
  if [[ "$has_ds_g" != "true" || -f "$target_home/.icewm/startup" ]]; then
    ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "icewm" ".icewm/startup" "/etc/X11/icewm/startup" "$guide_guard" "$sh_guide" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true" || true
  fi
  if [[ "$has_ds_g" != "true" || -f "$target_home/.fluxbox/startup" ]]; then
    ensure_wm_config_snippet "$target_home" "$target_uid" "$target_gid" "$desktop" "fluxbox" ".fluxbox/startup" "/etc/X11/fluxbox/fluxbox-startup" "$guide_guard" "$sh_guide" "true" '^[ \t]*exec[ \t]+.*fluxbox([ \t]|$)' "false" || true
  fi

  ok "$(msg "재부팅 후 1회성 안내 팝업 등록 완료 (다음 로그인 시 1회 표시 후 자폭)" "Registered one-shot first-login welcome notification (self-deletes after display)")"
}

is_kde6_wayland() {
  local kde_will="$1"
  local session_type="$2"
  local desktop="${3:-${DESKTOP:-}}"
  if [[ -n "$desktop" && "$desktop" != "unknown" ]] && ! [[ "$desktop" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
    echo "false"
    return
  fi
  if [[ "$kde_will" == "true" && "$session_type" != "x11" ]] && command -v kwriteconfig6 >/dev/null 2>&1; then
    echo "true"
  else
    echo "false"
  fi
}

is_cutefish_wayland() {
  local session_type="$1"
  local desktop="${2:-${DESKTOP:-}}"
  if [[ "$session_type" != "wayland" ]]; then
    echo "false"
    return
  fi
  if [[ "${desktop,,}" == *"cutefish"* ]] || [[ "${XDG_CURRENT_DESKTOP:-}" =~ [Cc][Uu][Tt][Ee][Ff][Ii][Ss][Hh] ]]; then
    echo "true"
  elif [[ -z "$desktop" || "$desktop" == "unknown" ]] && command -v cutefish-compositor >/dev/null 2>&1; then
    echo "true"
  else
    echo "false"
  fi
}

configure_cutefish_input_method() {
  local target_ime="$1"
  local target_home="$2"
  local uid="$3"
  local gid="$4"
  local user="$5"
  local session_type="${6:-${SESSION_TYPE:-}}"
  local desktop="${7:-${DESKTOP:-}}"

  if [[ "$(is_cutefish_wayland "$session_type" "$desktop")" != "true" ]]; then
    return 0
  fi

  local cf_desktop=""
  case "$target_ime" in
    fcitx5)
      if [[ -f /usr/share/applications/org.fcitx.Fcitx5.desktop ]]; then
        cf_desktop="org.fcitx.Fcitx5.desktop"
      elif [[ -f /usr/share/applications/fcitx5-wayland-launcher.desktop ]]; then
        cf_desktop="fcitx5-wayland-launcher.desktop"
      else
        cf_desktop="org.fcitx.Fcitx5.desktop"
      fi
      ;;
    ibus)
      cf_desktop="org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop"
      ;;
    kime)
      cf_desktop="kime.desktop"
      ;;
    *)
      return 0
      ;;
  esac

  local cf_dir="$target_home/.config/cutefish"
  local cf_conf="$cf_dir/compositor.conf"
  mkdir -p "$cf_dir"
  if [[ -f "$cf_conf" ]]; then
    awk -v im="$cf_desktop" '
      BEGIN { in_im=0; found_im=0; updated=0 }
      /^\[InputMethod\]$/ { in_im=1; found_im=1; print; next }
      /^\[/ {
        if (in_im && !updated) { print "inputMethod=" im; updated=1 }
        in_im=0; print; next
      }
      in_im && /^inputMethod=/ {
        if (!updated) { print "inputMethod=" im; updated=1 }
        next
      }
      { print }
      END {
        if (in_im && !updated) { print "inputMethod=" im }
        else if (!found_im) { print ""; print "[InputMethod]"; print "inputMethod=" im }
      }
    ' "$cf_conf" > "${cf_conf}.tmp" && mv "${cf_conf}.tmp" "$cf_conf"
  else
    printf '[InputMethod]\ninputMethod=%s\n' "$cf_desktop" > "$cf_conf"
  fi
  chown -R "$uid:$gid" "$cf_dir" 2>/dev/null || true

  if [[ -n "$user" && -S "/run/user/$uid/bus" ]]; then
    if command -v busctl >/dev/null 2>&1; then
      run_as_user_sh "$user" "busctl --user call org.cutefish.InputMethod1 /org/cutefish/InputMethod1 org.cutefish.InputMethod1 setInputMethod s '$cf_desktop' >/dev/null 2>&1 || true" || true
    elif command -v gdbus >/dev/null 2>&1; then
      run_as_user_sh "$user" "gdbus call --session --dest org.cutefish.InputMethod1 --object-path /org/cutefish/InputMethod1 --method org.cutefish.InputMethod1.setInputMethod '$cf_desktop' >/dev/null 2>&1 || true" || true
    fi
  fi

  ok "$(msg "Cutefish Wayland 컴포지터 입력기 설정 완료 ($cf_desktop)" "Configured Cutefish Wayland compositor input method ($cf_desktop)")"
}

configure_gnome_kimpanel_extension() {
  local family="$1"
  local target_user="$2"
  local target_uid="$3"
  local target_home="$4"
  local desktop="${5:-${DESKTOP:-}}"

  is_gnome_shell_desktop "$desktop" || return 0

  local ext_uuid="kimpanel@kde.org"
  local ext_installed="false"
  if [[ -d "/usr/share/gnome-shell/extensions/$ext_uuid" || -d "$target_home/.local/share/gnome-shell/extensions/$ext_uuid" ]]; then
    ext_installed="true"
  fi

  if [[ "$ext_installed" != "true" ]]; then
    case "$family" in
      debian-family)
        if command -v apt-cache >/dev/null 2>&1 && apt-cache show gnome-shell-extension-kimpanel >/dev/null 2>&1; then
          DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends gnome-shell-extension-kimpanel 2>/dev/null || true
          [[ -d "/usr/share/gnome-shell/extensions/$ext_uuid" ]] && ext_installed="true"
        fi
        ;;
      fedora)
        if command -v dnf >/dev/null 2>&1 && dnf -q info gnome-shell-extension-kimpanel >/dev/null 2>&1; then
          dnf install -y -q gnome-shell-extension-kimpanel 2>/dev/null || true
          [[ -d "/usr/share/gnome-shell/extensions/$ext_uuid" ]] && ext_installed="true"
        fi
        ;;
      fedora-atomic)
        if command -v rpm-ostree >/dev/null 2>&1; then
          if rpm-ostree install --idempotent --allow-inactive gnome-shell-extension-kimpanel >/dev/null 2>&1; then
            ext_installed="true"
          fi
        fi
        ;;
      vanilla)
        if command -v abroot >/dev/null 2>&1; then
          if abroot pkg add gnome-shell-extension-kimpanel >/dev/null 2>&1; then
            ext_installed="true"
          fi
        fi
        ;;
    esac
  fi

  if [[ "$ext_installed" == "true" ]]; then
    local cur_en="" new_en="" cur_dis="" new_dis=""
    cur_en=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.gnome.shell enabled-extensions 2>/dev/null || true)
    cur_en=$(printf '%s' "$cur_en" | tr -d '\r\n')
    if [[ -n "$cur_en" ]]; then
      if [[ "$cur_en" != *"'$ext_uuid'"* ]]; then
        if [[ "$cur_en" == "@as []" || "$cur_en" == "[]" ]]; then
          new_en="['$ext_uuid']"
        elif [[ "$cur_en" == *"["*"]" ]]; then
          new_en="${cur_en%]}, '$ext_uuid']"
        fi
        if [[ -n "$new_en" ]]; then
          run_user_gsettings "$target_user" "$target_uid" "$target_home" set org.gnome.shell enabled-extensions "$new_en" 2>/dev/null || true
        fi
      fi
    fi

    cur_dis=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.gnome.shell disabled-extensions 2>/dev/null || true)
    cur_dis=$(printf '%s' "$cur_dis" | tr -d '\r\n')
    if [[ "$cur_dis" == *"'$ext_uuid'"* ]]; then
      new_dis=$(printf '%s\n' "$cur_dis" | sed -E \
        -e "s/,[[:space:]]*'kimpanel@kde\\.org'//g" \
        -e "s/'kimpanel@kde\\.org'[[:space:]]*,[[:space:]]*//g" \
        -e "s/'kimpanel@kde\\.org'//g")
      [[ -z "$new_dis" || "$new_dis" == "[]" || "$new_dis" == "@as []" ]] && new_dis="[]"
      run_user_gsettings "$target_user" "$target_uid" "$target_home" set org.gnome.shell disabled-extensions "$new_dis" 2>/dev/null || true
    fi

    if command -v gnome-extensions >/dev/null 2>&1; then
      run_as_user_sh "$target_user" "gnome-extensions enable '$ext_uuid' >/dev/null 2>&1 || true" 2>/dev/null || true
    fi

    GNOME_KIMPANEL_STATUS="enabled"
    ok "$(msg "GNOME 상단바 확장(Input Method Panel / kimpanel@kde.org) 설치 및 활성화 완료" "GNOME top-bar extension (Input Method Panel / kimpanel@kde.org) installed & enabled")"
  else
    GNOME_KIMPANEL_STATUS="not-available"
    info "$(msg "GNOME 안내: 공식 저장소에 gnome-shell-extension-kimpanel이 없어 건너뛰었습니다 (상단바 한/영 아이콘 표시를 원하면 확장 관리자에서 'Input Method Panel' 설치 권장)" "GNOME Note: gnome-shell-extension-kimpanel is not in official repos (to show top-bar IME indicator, install 'Input Method Panel' via Extension Manager)")"
  fi
}

write_env_etc_and_envd() {
  local target_home="$1"
  local uid="$2"
  local gid="$3"
  local kde6_wayland="${4:-false}"
  local x11_profile="${5:-}"
  local allow_pending_desktop="${6:-false}"
  local include_input_method="${7:-false}"
  local cutefish_wayland="${8:-${CUTEFISH_WAYLAND:-false}}"

  local use_kde6_wl="false"
  if [[ "$kde6_wayland" == "true" ]]; then
    if [[ "$allow_pending_desktop" == "true" ]] || \
       [[ -f /usr/share/applications/fcitx5-wayland-launcher.desktop || -f /usr/share/applications/org.fcitx.Fcitx5.desktop ]]; then
      use_kde6_wl="true"
    fi
  fi

  local env_file="$target_home/.config/environment.d/fcitx5.conf"
  mkdir -p "$(dirname "$env_file")"

  if [[ "$use_kde6_wl" == "true" || "$cutefish_wayland" == "true" ]]; then
    if [[ "$use_kde6_wl" == "true" ]]; then
      cat > "$env_file" <<'EOF'
# KDE Plasma 6 Wayland: use KWin Virtual Keyboard (text-input-v3)
# Avoid forcing global QT_IM_MODULE/GTK_IM_MODULE on Plasma 6 Wayland
QT_IM_MODULES="wayland;fcitx"
XMODIFIERS=@im=fcitx
EOF
    else
      cat > "$env_file" <<'EOF'
# Cutefish Wayland: cutefish-compositor manages fcitx5 natively (zwp_input_method_v2)
# Avoid forcing global QT_IM_MODULE/GTK_IM_MODULE on Cutefish Wayland
XMODIFIERS=@im=fcitx
EOF
    fi
    chown -R "$uid:$gid" "$(dirname "$env_file")"

    if [[ -f /etc/environment && -w /etc/environment ]]; then
      if grep -qE '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?fcitx['\''"]?|INPUT_METHOD=['\''"]?fcitx5?['\''"]?)[[:space:]]*(#.*)?$' /etc/environment 2>/dev/null; then
        grep -Ev '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?fcitx['\''"]?|INPUT_METHOD=['\''"]?fcitx5?['\''"]?)[[:space:]]*(#.*)?$' /etc/environment > /etc/environment.tmp || true
        cat /etc/environment.tmp > /etc/environment
        rm -f /etc/environment.tmp
      fi
    fi
    if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
      if ! grep -qE '^[[:space:]]*XMODIFIERS=['\''"]?@im=fcitx['\''"]?' /etc/environment 2>/dev/null; then
        if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
          printf '\n' >> /etc/environment
        fi
        cat >> /etc/environment <<'EOF'

# fcitx5 environment variables (XWayland)
XMODIFIERS=@im=fcitx
EOF
      fi
    fi

    if [[ -n "$x11_profile" ]]; then
      append_profile_env "$x11_profile" "$uid" "$gid" "fcitx"
    fi
  else
    cat > "$env_file" <<'EOF'
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
EOF
    if [[ "$include_input_method" == "true" ]]; then
      echo "INPUT_METHOD=fcitx" >> "$env_file"
    fi
    chown -R "$uid:$gid" "$(dirname "$env_file")"

    if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
      if ! grep -q "GTK_IM_MODULE=fcitx" /etc/environment 2>/dev/null; then
        if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
          printf '\n' >> /etc/environment
        fi
        cat >> /etc/environment <<'EOF'

# fcitx5 environment variables
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
EOF
      fi
      if [[ "$include_input_method" == "true" ]] && ! grep -qE '^[[:space:]]*INPUT_METHOD=['\''"]?fcitx5?['\''"]?[[:space:]]*(#.*)?$' /etc/environment 2>/dev/null; then
        if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
          printf '\n' >> /etc/environment
        fi
        echo "INPUT_METHOD=fcitx" >> /etc/environment
      fi
    fi
  fi
}

append_profile_env() {
  local file="$1"
  local uid="$2"
  local gid="$3"
  local im="$4"
  local include_input_method="${5:-false}"
  if ! grep -q "GTK_IM_MODULE=$im" "$file" 2>/dev/null; then
    if [[ -s "$file" ]] && [[ -n "$(tail -c 1 "$file" 2>/dev/null | tr -d '\n')" ]]; then
      printf '\n' >> "$file"
    fi
    cat >> "$file" <<EOF

# $im environment variables
export GTK_IM_MODULE=$im
export QT_IM_MODULE=$im
export XMODIFIERS=@im=$im
EOF
    if [[ "$include_input_method" == "true" ]] && ! grep -qE "^[[:space:]]*(export[[:space:]]+)?INPUT_METHOD=['\"]?${im}5?['\"]?[[:space:]]*(#.*)?$" "$file" 2>/dev/null; then
      echo "export INPUT_METHOD=$im" >> "$file"
    fi
  elif [[ "$include_input_method" == "true" ]] && ! grep -qE "^[[:space:]]*(export[[:space:]]+)?INPUT_METHOD=['\"]?${im}5?['\"]?[[:space:]]*(#.*)?$" "$file" 2>/dev/null; then
    if [[ -s "$file" ]] && [[ -n "$(tail -c 1 "$file" 2>/dev/null | tr -d '\n')" ]]; then
      printf '\n' >> "$file"
    fi
    echo "export INPUT_METHOD=$im" >> "$file"
  fi
  chown "$uid:$gid" "$file"
}

clear_desktop_shortcut_conflicts() {
  local user="$1"
  local uid="$2"
  local desktop="$3"
  local cmds=()

  case "$desktop" in
    *CINNAMON*|*cinnamon*)
      cmds=(
        "org.cinnamon.desktop.keybindings.wm switch-input-source []"
        "org.cinnamon.desktop.keybindings.wm switch-input-source-backward []"
        "org.gnome.desktop.wm.keybindings switch-input-source []"
        "org.gnome.desktop.wm.keybindings switch-input-source-backward []"
      )
      ;;
    *GNOME*|*gnome*|*UNITY*|*unity*|*PANTHEON*|*pantheon*|*BUDGIE*|*budgie*|*COSMIC*|*cosmic*)
      cmds=(
        "org.gnome.desktop.wm.keybindings switch-input-source []"
        "org.gnome.desktop.wm.keybindings switch-input-source-backward []"
      )
      ;;
    *XFCE*|*xfce*)
      if command -v xfconf-query >/dev/null 2>&1; then
        local _xf_prop
        for _xf_prop in '/commands/custom/<Super>space' '/commands/custom/<Shift><Super>space'; do
          if [[ -S "/run/user/$uid/bus" ]] && command -v sudo >/dev/null 2>&1; then
            local _xf_bus="unix:path=/run/user/$uid/bus"
            if sudo -u "$user" DBUS_SESSION_BUS_ADDRESS="$_xf_bus" xfconf-query -c xfce4-keyboard-shortcuts -p "$_xf_prop" >/dev/null 2>&1; then
              sudo -u "$user" DBUS_SESSION_BUS_ADDRESS="$_xf_bus" xfconf-query -c xfce4-keyboard-shortcuts -p "$_xf_prop" -r >/dev/null 2>&1 || true
            fi
          else
            run_as_user_sh "$user" "if xfconf-query -c xfce4-keyboard-shortcuts -p '$_xf_prop' >/dev/null 2>&1; then xfconf-query -c xfce4-keyboard-shortcuts -p '$_xf_prop' -r >/dev/null 2>&1 || true; fi" 2>/dev/null || true
          fi
        done
      fi
      ok "$(msg "데스크톱 단축키 충돌 해제 완료 ($desktop)" "Cleared desktop shortcut conflicts ($desktop)")"
      return
      ;;
    *MATE*|*mate*)
      cmds=(
        "org.mate.Marco.global-keybindings switch-input-source ''"
        "org.mate.Marco.global-keybindings switch-input-source-backward ''"
        "org.gnome.desktop.wm.keybindings switch-input-source []"
        "org.gnome.desktop.wm.keybindings switch-input-source-backward []"
      )
      ;;
    *KDE*|*kde*|*PLASMA*|*plasma*)
      cmds=()
      ;;
    *)
      cmds=(
        "org.gnome.desktop.wm.keybindings switch-input-source []"
        "org.gnome.desktop.wm.keybindings switch-input-source-backward []"
      )
      ;;
  esac

  if [[ ${#cmds[@]} -eq 0 ]]; then
    return
  fi

  if [[ -S "/run/user/$uid/bus" ]] && command -v sudo >/dev/null 2>&1; then
    local bus="unix:path=/run/user/$uid/bus"
    for c in "${cmds[@]}"; do
      sudo -u "$user" DBUS_SESSION_BUS_ADDRESS="$bus" gsettings set $c 2>/dev/null || true
    done
  else
    for c in "${cmds[@]}"; do
      run_as_user_sh "$user" "gsettings set $c 2>/dev/null || true"
    done
  fi
  ok "$(msg "데스크톱 단축키 충돌 해제 완료 ($desktop)" "Cleared desktop shortcut conflicts ($desktop)")"
}

steamos_cleanup() {
  if command -v steamos-readonly >/dev/null 2>&1; then
    steamos-readonly enable 2>/dev/null || true
  fi
}

disable_conflicting_imes() {
  local target_ime="$1"
  local target_user="$2"
  local target_home="$3"
  local target_uid="$4"
  local target_gid="$5"
  local desktop="$6"
  local changed=false
  local autostart_changed=false
  local is_gnome=false
  [[ "${desktop,,}" == *"gnome"* ]] && is_gnome=true

  local autostart_dir="$target_home/.config/autostart"
  local autostart_disabled_dir="$target_home/.config/autostart-disabled"
  local env_dir="$target_home/.config/environment.d"
  local env_disabled_dir="$target_home/.config/environment.d-disabled"
  local target_desktops=() svcs=() procs=() desktops=() env_confs=()
  local im_re="" kwin_re="" cmd_re=""

  case "$target_ime" in
    fcitx5)
      target_desktops=(org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5.desktop fcitx5-autostart.desktop)
      svcs=(ibus kime kime-daemon fcitx)
      procs=(fcitx kime kime-daemon kime-indicator kime-wayland kime-xim)
      [[ "$is_gnome" != "true" ]] && procs+=(ibus-daemon)
      desktops=(ibus.desktop ibus-daemon.desktop kime.desktop fcitx.desktop fcitx-autostart.desktop)
      [[ "$is_gnome" != "true" ]] && desktops+=(ibus-autostart.desktop)
      env_confs=(ibus.conf kime.conf fcitx.conf)
      im_re="(ibus|kime)"
      kwin_re="(ibus|kime)"
      cmd_re="(kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart|fcitx)"
      [[ "$is_gnome" != "true" ]] && cmd_re="(ibus-daemon|kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart|fcitx)"
      ;;
    ibus)
      target_desktops=(ibus.desktop ibus-daemon.desktop ibus-autostart.desktop org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop)
      svcs=(fcitx5 fcitx kime kime-daemon)
      procs=(fcitx5 fcitx5-wayland-launcher fcitx kime kime-daemon kime-indicator kime-wayland kime-xim)
      desktops=(fcitx5.desktop org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5-autostart.desktop fcitx.desktop fcitx-autostart.desktop kime.desktop)
      env_confs=(fcitx5.conf fcitx.conf kime.conf)
      im_re="(fcitx5|fcitx|kime)"
      kwin_re="(fcitx|kime)"
      cmd_re="(fcitx5|fcitx5-wayland-launcher|fcitx|kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart)"
      ;;
    kime)
      target_desktops=(kime.desktop)
      svcs=(fcitx5 fcitx ibus)
      procs=(fcitx5 fcitx5-wayland-launcher fcitx)
      [[ "$is_gnome" != "true" ]] && procs+=(ibus-daemon)
      desktops=(fcitx5.desktop org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5-autostart.desktop fcitx.desktop fcitx-autostart.desktop ibus.desktop ibus-daemon.desktop)
      [[ "$is_gnome" != "true" ]] && desktops+=(ibus-autostart.desktop)
      env_confs=(fcitx5.conf fcitx.conf ibus.conf)
      im_re="(fcitx5|fcitx|ibus)"
      kwin_re="(fcitx|ibus)"
      cmd_re="(fcitx5|fcitx5-wayland-launcher|fcitx)"
      [[ "$is_gnome" != "true" ]] && cmd_re="(ibus-daemon|fcitx5|fcitx5-wayland-launcher|fcitx)"
      ;;
    *)
      return 0
      ;;
  esac

  # 0. 대상 입력기의 이전 Hidden=true 마스크 및 구버전 .disabled 파일 정리
  local td
  for td in "${target_desktops[@]}"; do
    if [[ -f "$autostart_dir/$td" ]] && grep -q '^Hidden=true$' "$autostart_dir/$td" 2>/dev/null; then
      rm -f "$autostart_dir/$td"
      autostart_changed=true
    fi
    if [[ -f "$autostart_dir/${td}.disabled" ]]; then
      mkdir -p "$autostart_disabled_dir"
      mv -f "$autostart_dir/${td}.disabled" "$autostart_disabled_dir/$td"
      chown "$target_uid:$target_gid" "$autostart_disabled_dir" "$autostart_disabled_dir/$td" 2>/dev/null || true
      autostart_changed=true
      changed=true
    fi
  done

  # 1. 충돌 systemd 사용자 서비스 중지 및 비활성화
  local svc
  if command -v systemctl >/dev/null 2>&1; then
    if [[ -S "/run/user/$target_uid/bus" ]] && command -v sudo >/dev/null 2>&1; then
      local bus="unix:path=/run/user/$target_uid/bus"
      for svc in "${svcs[@]}"; do
        if sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
             systemctl --user is-enabled "$svc" >/dev/null 2>&1 || \
           sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
             systemctl --user is-active "$svc" >/dev/null 2>&1; then
          sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
            systemctl --user disable --now "$svc" 2>/dev/null || true
          changed=true
        fi
      done
    else
      for svc in "${svcs[@]}"; do
        if run_as_user_sh "$target_user" "systemctl --user is-enabled $svc >/dev/null 2>&1" 2>/dev/null; then
          run_as_user_sh "$target_user" "systemctl --user disable $svc 2>/dev/null || true" || true
          changed=true
        fi
      done
    fi
  fi

  # 2. 실행 중인 충돌 입력기 프로세스 종료
  local p
  for p in "${procs[@]}"; do
    if proc_running "$target_uid" "$p"; then
      proc_kill "$target_uid" "$p"
      changed=true
    fi
  done

  # 3. XDG autostart 비활성화 (시스템 파일은 Hidden=true 마스킹, 사용자 파일은 autostart-disabled로 격리)
  local desk
  for desk in "${desktops[@]}"; do
    if [[ -f "$autostart_dir/${desk}.disabled" ]]; then
      mkdir -p "$autostart_disabled_dir"
      mv -f "$autostart_dir/${desk}.disabled" "$autostart_disabled_dir/$desk"
      chown "$target_uid:$target_gid" "$autostart_disabled_dir" "$autostart_disabled_dir/$desk" 2>/dev/null || true
      autostart_changed=true
      changed=true
    fi
    if [[ -f "/etc/xdg/autostart/$desk" ]]; then
      if [[ ! -f "$autostart_dir/$desk" ]] || ! grep -q '^Hidden=true$' "$autostart_dir/$desk" 2>/dev/null; then
        mkdir -p "$autostart_dir"
        cat > "$autostart_dir/$desk" <<'EOF'
[Desktop Entry]
Type=Application
Name=Disabled IME
Hidden=true
X-GNOME-Autostart-enabled=false
EOF
        chown "$target_uid:$target_gid" "$autostart_dir" "$autostart_dir/$desk" 2>/dev/null || true
        autostart_changed=true
        changed=true
      fi
    elif [[ -f "$autostart_dir/$desk" ]]; then
      mkdir -p "$autostart_disabled_dir"
      mv -f "$autostart_dir/$desk" "$autostart_disabled_dir/$desk"
      chown "$target_uid:$target_gid" "$autostart_disabled_dir" "$autostart_disabled_dir/$desk" 2>/dev/null || true
      autostart_changed=true
      changed=true
    fi
  done
  if [[ "$autostart_changed" == "true" ]] && command -v systemctl >/dev/null 2>&1 && [[ -S "/run/user/$target_uid/bus" ]]; then
    run_as_user_sh "$target_user" 'systemctl --user daemon-reload 2>/dev/null || true' || true
  fi

  # 4. environment.d 충돌 파일 비활성화 (environment.d-disabled로 격리 및 구버전 .disabled 이관)
  local econf
  for econf in "${env_confs[@]}"; do
    if [[ -f "$env_dir/${econf}.disabled" ]]; then
      mkdir -p "$env_disabled_dir"
      mv -f "$env_dir/${econf}.disabled" "$env_disabled_dir/$econf"
      chown "$target_uid:$target_gid" "$env_disabled_dir" "$env_disabled_dir/$econf" 2>/dev/null || true
      changed=true
    fi
    if [[ -f "$env_dir/$econf" ]]; then
      mkdir -p "$env_disabled_dir"
      mv -f "$env_dir/$econf" "$env_disabled_dir/$econf"
      chown "$target_uid:$target_gid" "$env_disabled_dir" "$env_disabled_dir/$econf" 2>/dev/null || true
      changed=true
    fi
  done

  # 5. /etc/environment 및 사용자 셸/세션 프로필에서 충돌 IM 환경변수·단독 실행 줄 정리
  if [[ -f "$target_home/.xim" ]] && grep -q '^# korean_input: managed xim' "$target_home/.xim" 2>/dev/null && \
     ! grep -qE "^# korean_input: managed xim \(${target_ime}\)\$" "$target_home/.xim" 2>/dev/null; then
    rm -f "$target_home/.xim"
    changed=true
  fi
  local env_line_re="^[[:space:]]*(export[[:space:]]+)?((GTK|QT|SDL|GLFW)_IM_MODULE=['\"]?${im_re}['\"]?|INPUT_METHOD=['\"]?${im_re}['\"]?|QT_IM_MODULES=('[^']*${im_re}[^']*'|\"[^\"]*${im_re}[^\"]*\"|[^[:space:]'\";]*${im_re}[^[:space:]'\";]*)|XMODIFIERS=['\"]?@im=${im_re}['\"]?)[[:space:]]*(#.*)?$"
  local etc_env_line_re="^[[:space:]]*(export[[:space:]]+)?((GTK|QT|SDL|GLFW)_IM_MODULE=['\"]?${im_re}['\"]?|INPUT_METHOD=['\"]?${im_re}['\"]?|QT_IM_MODULES=('[^']*${im_re}[^']*'|\"[^\"]*${im_re}[^\"]*\"|[^[:space:]'\"]*${im_re}[^[:space:]'\"]*)|XMODIFIERS=['\"]?@im=${im_re}['\"]?)[[:space:]]*(#.*)?$"
  local cmd_line_re="^[[:space:]]*((/usr(/local)?/bin/)?${cmd_re})([[:space:]]+(-[A-Za-z0-9_=-]+|>/dev/null|2>/dev/null|2>&1|&>/dev/null))*([[:space:]]*&)?[[:space:]]*(#.*)?$"
  local ef
  for ef in /etc/environment "$target_home/.xsessionrc" "$target_home/.xprofile" "$target_home/.bash_profile" "$target_home/.zprofile" "$target_home/.profile" "$target_home/.xim" "$target_home/.config/openbox/autostart" "$target_home/.desktop-session/startup" "$target_home/.icewm/startup" "$target_home/.fluxbox/startup"; do
    if [[ -f "$ef" && -w "$ef" ]]; then
      if [[ "$ef" == "/etc/environment" ]]; then
        [[ "${FAMILY:-}" == "guix" || -L "$ef" ]] && continue
        if grep -qE "$etc_env_line_re" "$ef" 2>/dev/null; then
          grep -Ev "$etc_env_line_re" "$ef" > "${ef}.tmp" || true
          cat "${ef}.tmp" > "$ef"
          rm -f "${ef}.tmp"
          changed=true
        fi
      elif grep -qE "$env_line_re" "$ef" 2>/dev/null || grep -qE "$cmd_line_re" "$ef" 2>/dev/null; then
        local chk_sh="sh" orig_valid=false
        if [[ "$ef" == */.bash_profile ]] && command -v bash >/dev/null 2>&1; then
          chk_sh="bash"
        elif [[ "$ef" == */.zprofile ]] && command -v zsh >/dev/null 2>&1; then
          chk_sh="zsh"
        fi
        "$chk_sh" -n "$ef" >/dev/null 2>&1 && orig_valid=true
        if awk -v im_re="$im_re" -v cmd_re="$cmd_re" '
          BEGIN {
            env_re = "^[ \t]*(export[ \t]+)?((GTK|QT|SDL|GLFW)_IM_MODULE=[\047\"]?" im_re "[\047\"]?|INPUT_METHOD=[\047\"]?" im_re "[\047\"]?|QT_IM_MODULES=(\047[^\047]*" im_re "[^\047]*\047|\"[^\"]*" im_re "[^\"]*\"|[^ \t\047\";]*" im_re "[^ \t\047\";]*)|XMODIFIERS=[\047\"]?@im=" im_re "[\047\"]?)[ \t]*(#.*)?$"
            cmd_re_full = "^[ \t]*((/usr(/local)?/bin/)?" cmd_re ")([ \t]+(-[A-Za-z0-9_=-]+|>/dev/null|2>/dev/null|2>&1|&>/dev/null))*([ \t]*&)?[ \t]*(#.*)?$"
            mark = "^[ \t]*:[ \t]*#[ \t]*korean_input: disabled conflicting IME([ \t]+env)?[ \t]*$"
            prev = 0
          }
          ($0 ~ env_re) || ($0 ~ cmd_re_full) {
            if (!prev) {
              match($0, /^[ \t]*/)
              print substr($0, 1, RLENGTH) ": # korean_input: disabled conflicting IME"
              prev = 1
            }
            next
          }
          $0 ~ mark {
            if (!prev) { print; prev = 1 }
            next
          }
          { prev = 0; print }
        ' "$ef" > "${ef}.tmp"; then
          if [[ "$orig_valid" == "true" ]] && ! "$chk_sh" -n "${ef}.tmp" >/dev/null 2>&1; then
            rm -f "${ef}.tmp"
            warn "$(msg "셸 구문 검증 실패로 $ef 자동 수정을 건너뜁니다 (수동 확인 필요)" "Skipped auto-editing $ef due to shell syntax check failure (please review manually)")"
          else
            cat "${ef}.tmp" > "$ef"
            rm -f "${ef}.tmp"
            chown "$target_uid:$target_gid" "$ef" 2>/dev/null || true
            changed=true
          fi
        else
          rm -f "${ef}.tmp"
        fi
      fi
    fi
  done

  # 6. KDE Plasma kwinrc 충돌 InputMethod 정리
  local kwinrc="$target_home/.config/kwinrc"
  if [[ -f "$kwinrc" ]] && grep -qE '^InputMethod(\[\$e\])?=.*'"${kwin_re}" "$kwinrc" 2>/dev/null; then
    if command -v kwriteconfig6 >/dev/null 2>&1; then
      kwriteconfig6 --file "$kwinrc" --group Wayland --key InputMethod --delete 2>/dev/null || true
    elif command -v kwriteconfig5 >/dev/null 2>&1; then
      kwriteconfig5 --file "$kwinrc" --group Wayland --key InputMethod --delete 2>/dev/null || true
    else
      awk '
        BEGIN { in_wayland=0 }
        /^\[Wayland\]$/ { in_wayland=1; print; next }
        /^\[/ { in_wayland=0; print; next }
        in_wayland && /^InputMethod(\[\$e\])?=/ { next }
        { print }
      ' "$kwinrc" > "${kwinrc}.tmp" && cat "${kwinrc}.tmp" > "$kwinrc" && rm -f "${kwinrc}.tmp"
    fi
    chown "$target_uid:$target_gid" "$kwinrc" 2>/dev/null || true
    if [[ -S "/run/user/$target_uid/bus" ]] && command -v sudo >/dev/null 2>&1; then
      local qdbus_cmd=""
      if command -v qdbus6 >/dev/null 2>&1; then qdbus_cmd="qdbus6"
      elif command -v qdbus >/dev/null 2>&1; then qdbus_cmd="qdbus"
      fi
      if [[ -n "$qdbus_cmd" ]]; then
        sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$target_uid/bus" \
          "$qdbus_cmd" org.kde.KWin /KWin reconfigure 2>/dev/null || true
      fi
    fi
    changed=true
  fi

  # 7. ibus D-Bus 자동 활성화(on-demand 실행) 차단 / 복원 (GNOME은 ibus를 직접 사용하므로 제외)
  #    프로세스를 죽여도 앱이 ibus를 호출하면 D-Bus가 ibus-daemon을 다시 띄우기 때문에 사용자 수준에서 가림
  local dbus_dir="$target_home/.local/share/dbus-1/services"
  local dbus_svc
  local ibus_dbus_svcs=(org.freedesktop.IBus.service org.freedesktop.portal.IBus.service)
  if [[ "$target_ime" == "ibus" ]]; then
    for dbus_svc in "${ibus_dbus_svcs[@]}"; do
      if [[ -f "$dbus_dir/$dbus_svc" ]] && grep -q '^# korean_input: disabled' "$dbus_dir/$dbus_svc" 2>/dev/null; then
        rm -f "$dbus_dir/$dbus_svc"
        changed=true
      fi
    done
  elif [[ "$is_gnome" != "true" ]]; then
    mkdir -p "$dbus_dir"
    for dbus_svc in "${ibus_dbus_svcs[@]}"; do
      if [[ ! -f "$dbus_dir/$dbus_svc" ]]; then
        local dbus_name="${dbus_svc%.service}"
        cat > "$dbus_dir/$dbus_svc" <<EOF
# korean_input: disabled (다른 한글 입력기와 충돌 방지 / prevent conflict with the selected IME)
[D-BUS Service]
Name=$dbus_name
Exec=/bin/false
EOF
        changed=true
      fi
    done
    chown -R "$target_uid:$target_gid" "$target_home/.local/share/dbus-1" 2>/dev/null || true
  fi

  # 8. 남아있는 보조 프로세스(ibus 엔진/UI 등) 정리 후, 충돌 프로세스가 끝까지 살아있으면 강제 종료
  if [[ "$target_ime" != "ibus" ]]; then
    if [[ "$is_gnome" != "true" ]]; then
      for p in ibus-engine-hangul ibus-engine-simple ibus-ui-gtk3 ibus-x11 ibus-portal ibus-extension-gtk3 ibus-dconf ibus-memconf; do
        proc_kill "$target_uid" "$p"
      done
    else
      if command -v gsettings >/dev/null 2>&1; then
        local cur_sources new_sources
        cur_sources=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.gnome.desktop.input-sources sources 2>/dev/null || true)
        if printf '%s\n' "$cur_sources" | grep -qE "\('ibus',[[:space:]]*'hangul'\)"; then
          new_sources=$(printf '%s\n' "$cur_sources" | sed -E \
            -e "s/,[[:space:]]*\('ibus',[[:space:]]*'hangul'\)//g" \
            -e "s/\('ibus',[[:space:]]*'hangul'\)[[:space:]]*,[[:space:]]*//g" \
            -e "s/\('ibus',[[:space:]]*'hangul'\)//g")
          printf '%s\n' "$new_sources" | grep -q "'" || new_sources="[('xkb', 'us')]"
          run_user_gsettings "$target_user" "$target_uid" "$target_home" set org.gnome.desktop.input-sources sources "$new_sources" 2>/dev/null || true
          changed=true
        fi

        local cur_preload new_preload
        cur_preload=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.freedesktop.ibus.general preload-engines 2>/dev/null || true)
        if printf '%s\n' "$cur_preload" | grep -q "'hangul'"; then
          new_preload=$(printf '%s\n' "$cur_preload" | sed -E \
            -e "s/,[[:space:]]*'hangul'//g" \
            -e "s/'hangul'[[:space:]]*,[[:space:]]*//g" \
            -e "s/'hangul'//g")
          printf '%s\n' "$new_preload" | grep -q "'" || new_preload="[]"
          run_user_gsettings "$target_user" "$target_uid" "$target_home" set org.freedesktop.ibus.general preload-engines "$new_preload" 2>/dev/null || true
          changed=true
        fi

        local cur_triggers
        cur_triggers=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.freedesktop.ibus.general.hotkey triggers 2>/dev/null || true)
        if printf '%s\n' "$cur_triggers" | grep -qE "(Hangul|space)"; then
          run_user_gsettings "$target_user" "$target_uid" "$target_home" set org.freedesktop.ibus.general.hotkey triggers "[]" 2>/dev/null || true
          changed=true
        fi

        local cur_gtk_im
        cur_gtk_im=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.gnome.desktop.interface gtk-im-module 2>/dev/null || true)
        if [[ "$cur_gtk_im" == "'ibus'" ]]; then
          run_user_gsettings "$target_user" "$target_uid" "$target_home" reset org.gnome.desktop.interface gtk-im-module 2>/dev/null || true
          changed=true
        fi

        local kb_key cur_kb
        for kb_key in switch-input-source switch-input-source-backward; do
          cur_kb=$(run_user_gsettings "$target_user" "$target_uid" "$target_home" get org.gnome.desktop.wm.keybindings "$kb_key" 2>/dev/null || true)
          if [[ -n "$cur_kb" && "$cur_kb" != "@as []" && "$cur_kb" != "[]" ]]; then
            run_user_gsettings "$target_user" "$target_uid" "$target_home" set org.gnome.desktop.wm.keybindings "$kb_key" "[]" 2>/dev/null || true
            changed=true
          fi
        done
      fi

      if proc_running "$target_uid" "ibus-engine-hangul"; then
        proc_kill "$target_uid" "ibus-engine-hangul"
        changed=true
      fi
    fi
  fi
  sleep 1
  local survivors=()
  for p in "${procs[@]}"; do
    if proc_running "$target_uid" "$p"; then
      proc_kill "$target_uid" "$p" "-9"
      survivors+=("$p")
    fi
  done
  if [[ "$target_ime" != "ibus" && "$is_gnome" == "true" ]] && proc_running "$target_uid" "ibus-engine-hangul"; then
    proc_kill "$target_uid" "ibus-engine-hangul" "-9"
    survivors+=("ibus-engine-hangul")
  fi
  if [[ ${#survivors[@]} -gt 0 ]]; then
    warn "$(msg "종료되지 않아 강제 종료한 입력기 프로세스: ${survivors[*]}" "Force-killed IME processes that did not exit: ${survivors[*]}")"
    changed=true
  fi

  if [[ "$target_ime" != "ibus" && "$is_gnome" == "true" ]] && { proc_running "$target_uid" "ibus-daemon" || command -v ibus-daemon >/dev/null 2>&1; }; then
    info "$(msg "GNOME 환경에서는 셸 안정성을 위해 ibus-daemon은 유지하고, ibus-hangul 입력 소스·엔진·환경변수·단축키 충돌만 비활성화했습니다." "On GNOME, ibus-daemon is kept running for shell stability; only the ibus-hangul input source, engine, environment variables, and shortcut conflicts were disabled.")"
  fi

  if [[ "$changed" == "true" ]]; then
    ok "$(msg "기존 충돌 입력기 설정 자동 비활성화 완료 (대상: $target_ime)" "Automatically disabled conflicting IME settings (target: $target_ime)")"
  fi
}

configure_ibus_user_session() {
  local family="$1"
  local target_user="$2"
  local target_home="$3"
  local target_uid="$4"
  local target_gid="$5"
  local desktop="$6"
  local session_type="${7:-${SESSION_TYPE:-}}"
  local cutefish_wl kde_will kde6_wl use_kde6_wl="false"
  cutefish_wl=$(is_cutefish_wayland "$session_type" "$desktop")
  kde_will=$(will_configure_kde "$target_home" "$desktop")
  kde6_wl=$(is_kde6_wayland "$kde_will" "$session_type" "$desktop")
  if [[ "$kde6_wl" == "true" ]]; then
    if [[ -f /usr/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop || -f /usr/share/applications/org.freedesktop.IBus.Panel.Wayland.Gtk4.desktop ]] || \
       [[ "$family" == "fedora-atomic" || "$family" == "opensuse-transactional" || "$family" == "vanilla" ]]; then
      use_kde6_wl="true"
    fi
  fi

  disable_conflicting_imes "ibus" "$target_user" "$target_home" "$target_uid" "$target_gid" "$desktop"
  log "$(msg "[2/3] 입력 소스 및 ibus 엔진 캐시 등록 (Hangul)..." "[2/3] Registering Hangul input source and refreshing ibus cache...")"
  ibus write-cache --system 2>/dev/null || true
  local sources="[('ibus', 'hangul')]"
  local preload="['hangul']"
  local triggers="['<Super>space']"
  local hangul_switch_keys="Hangul,Control+space"
  local -a ibus_extra_env=()
  local ibus_sh_prefix=""
  if [[ "$family" == "guix" ]]; then
    local _gp="$target_home/.guix-profile"
    ibus_extra_env=(
      "PATH=$_gp/bin:/run/current-system/profile/bin:$PATH"
      "XDG_DATA_DIRS=$_gp/share:/run/current-system/profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
      "GIO_EXTRA_MODULES=$_gp/lib/gio/modules:/run/current-system/profile/lib/gio/modules"
      "IBUS_COMPONENT_PATH=$_gp/share/ibus/component:/run/current-system/profile/share/ibus/component"
    )
    ibus_sh_prefix="export PATH=\"\$HOME/.guix-profile/bin:/run/current-system/profile/bin:\$PATH\" XDG_DATA_DIRS=\"\$HOME/.guix-profile/share:/run/current-system/profile/share:\${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" GIO_EXTRA_MODULES=\"\$HOME/.guix-profile/lib/gio/modules:/run/current-system/profile/lib/gio/modules\" IBUS_COMPONENT_PATH=\"\$HOME/.guix-profile/share/ibus/component:/run/current-system/profile/share/ibus/component\"; "
  fi
  local bus
  bus=$(detect_user_dbus_bus "$target_uid" || true)
  if [[ -n "$bus" ]] && command -v sudo >/dev/null 2>&1; then
    local _ibus_xrd=""
    [[ -d "/run/user/$target_uid" ]] && _ibus_xrd="XDG_RUNTIME_DIR=/run/user/$target_uid"
    _set_gs_dconf_sudo() {
      local _schema="$1" _key="$2" _gs_val="$3" _dc_path="$4" _dc_val="$5"
      sudo -u "$target_user" env ${_ibus_xrd:+"$_ibus_xrd"} DBUS_SESSION_BUS_ADDRESS="$bus" ${ibus_extra_env[@]+"${ibus_extra_env[@]}"} \
        gsettings set "$_schema" "$_key" "$_gs_val" 2>/dev/null || \
      sudo -u "$target_user" env ${_ibus_xrd:+"$_ibus_xrd"} DBUS_SESSION_BUS_ADDRESS="$bus" ${ibus_extra_env[@]+"${ibus_extra_env[@]}"} \
        dconf write "$_dc_path" "$_dc_val" 2>/dev/null || true
    }
    _set_gs_dconf_sudo org.gnome.desktop.input-sources sources "$sources" /org/gnome/desktop/input-sources/sources "$sources"
    _set_gs_dconf_sudo org.freedesktop.ibus.general preload-engines "$preload" /org/freedesktop/ibus/general/preload-engines "$preload"
    _set_gs_dconf_sudo org.freedesktop.ibus.general engines-order "$preload" /org/freedesktop/ibus/general/engines-order "$preload"
    _set_gs_dconf_sudo org.freedesktop.ibus.general.hotkey triggers "$triggers" /org/freedesktop/ibus/general/hotkey/triggers "$triggers"
    _set_gs_dconf_sudo org.freedesktop.ibus.engine.hangul switch-keys "$hangul_switch_keys" /org/freedesktop/ibus/engine/hangul/switch-keys "'$hangul_switch_keys'"
    _set_gs_dconf_sudo org.freedesktop.ibus.engine.hangul initial-input-mode 'latin' /org/freedesktop/ibus/engine/hangul/initial-input-mode "'latin'"
    sudo -u "$target_user" env ${_ibus_xrd:+"$_ibus_xrd"} DBUS_SESSION_BUS_ADDRESS="$bus" ${ibus_extra_env[@]+"${ibus_extra_env[@]}"} \
      ibus write-cache 2>/dev/null || true
    if command -v systemctl >/dev/null 2>&1 && [[ -S "/run/user/$target_uid/bus" ]]; then
      sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="$bus" \
        systemctl --user disable fcitx5 2>/dev/null || true
    fi
    if [[ "$use_kde6_wl" != "true" ]] && proc_running "$target_uid" "ibus-daemon"; then
      sudo -u "$target_user" env ${_ibus_xrd:+"$_ibus_xrd"} DBUS_SESSION_BUS_ADDRESS="$bus" ${ibus_extra_env[@]+"${ibus_extra_env[@]}"} \
        ibus restart 2>/dev/null || true
      sleep 1
      sudo -u "$target_user" env ${_ibus_xrd:+"$_ibus_xrd"} DBUS_SESSION_BUS_ADDRESS="$bus" ${ibus_extra_env[@]+"${ibus_extra_env[@]}"} \
        ibus engine hangul 2>/dev/null || true
    fi
  else
    _set_gs_dconf_fallback() {
      local _schema="$1" _key="$2" _gs_val="$3" _dc_path="$4" _dc_val="$5"
      if ! run_user_gsettings "$target_user" "$target_uid" "$target_home" set "$_schema" "$_key" "$_gs_val" 2>/dev/null; then
        local _dc_esc
        _dc_esc=$(printf '%s' "$_dc_val" | sed "s/'/'\\\\''/g")
        run_as_user_sh "$target_user" "${ibus_sh_prefix}if command -v dbus-run-session >/dev/null 2>&1; then dbus-run-session -- dconf write '$_dc_path' '$_dc_esc'; else dconf write '$_dc_path' '$_dc_esc'; fi" 2>/dev/null || true
      fi
    }
    _set_gs_dconf_fallback org.gnome.desktop.input-sources sources "$sources" /org/gnome/desktop/input-sources/sources "$sources"
    _set_gs_dconf_fallback org.freedesktop.ibus.general preload-engines "$preload" /org/freedesktop/ibus/general/preload-engines "$preload"
    _set_gs_dconf_fallback org.freedesktop.ibus.general engines-order "$preload" /org/freedesktop/ibus/general/engines-order "$preload"
    _set_gs_dconf_fallback org.freedesktop.ibus.general.hotkey triggers "$triggers" /org/freedesktop/ibus/general/hotkey/triggers "$triggers"
    _set_gs_dconf_fallback org.freedesktop.ibus.engine.hangul switch-keys "$hangul_switch_keys" /org/freedesktop/ibus/engine/hangul/switch-keys "'$hangul_switch_keys'"
    _set_gs_dconf_fallback org.freedesktop.ibus.engine.hangul initial-input-mode 'latin' /org/freedesktop/ibus/engine/hangul/initial-input-mode "'latin'"
    run_as_user_sh "$target_user" "${ibus_sh_prefix}ibus write-cache" 2>/dev/null || true
    run_as_user_sh "$target_user" "systemctl --user disable fcitx5 2>/dev/null || true" || true
    if [[ "$use_kde6_wl" != "true" ]] && proc_running "$target_uid" "ibus-daemon"; then
      run_as_user_sh "$target_user" "${ibus_sh_prefix}ibus restart 2>/dev/null || true" || true
      sleep 1
      run_as_user_sh "$target_user" "${ibus_sh_prefix}ibus engine hangul 2>/dev/null || true" || true
    fi
  fi

  log "$(msg "[3/3] ibus 프레임워크 및 환경변수 설정..." "[3/3] Configuring ibus framework and environment variables...")"
  if [[ "$family" != "guix" ]]; then
    local ibus_env="$target_home/.config/environment.d/ibus.conf"
    mkdir -p "$(dirname "$ibus_env")"
    if [[ "$cutefish_wl" == "true" ]]; then
      cat > "$ibus_env" <<'EOF'
# Cutefish Wayland: cutefish-compositor manages IBus Wayland natively (zwp_input_method_v2)
# Avoid forcing global QT_IM_MODULE/GTK_IM_MODULE on Cutefish Wayland
XMODIFIERS=@im=ibus
EOF
      if [[ -f /etc/environment && -w /etc/environment ]]; then
        if grep -qE '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?ibus['\''"]?|INPUT_METHOD=['\''"]?ibus['\''"]?)[[:space:]]*(#.*)?$' /etc/environment 2>/dev/null; then
          grep -Ev '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?ibus['\''"]?|INPUT_METHOD=['\''"]?ibus['\''"]?)[[:space:]]*(#.*)?$' /etc/environment > /etc/environment.tmp || true
          cat /etc/environment.tmp > /etc/environment
          rm -f /etc/environment.tmp
        fi
      fi
      if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
        if ! grep -qE '^[[:space:]]*XMODIFIERS=['\''"]?@im=ibus['\''"]?' /etc/environment 2>/dev/null; then
          if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
            printf '\n' >> /etc/environment
          fi
          cat >> /etc/environment <<'EOF'

# ibus environment variables (XWayland)
XMODIFIERS=@im=ibus
EOF
        fi
      fi
    elif [[ "$use_kde6_wl" == "true" ]]; then
      cat > "$ibus_env" <<'EOF'
# KDE Plasma 6 Wayland: use KWin Virtual Keyboard (IBus Wayland / text-input-v3)
# Avoid forcing global QT_IM_MODULE/GTK_IM_MODULE on Plasma 6 Wayland
QT_IM_MODULES="wayland;ibus"
XMODIFIERS=@im=ibus
EOF
      if [[ -f /etc/environment && -w /etc/environment ]]; then
        if grep -qE '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?ibus['\''"]?|INPUT_METHOD=['\''"]?ibus['\''"]?)[[:space:]]*(#.*)?$' /etc/environment 2>/dev/null; then
          grep -Ev '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?ibus['\''"]?|INPUT_METHOD=['\''"]?ibus['\''"]?)[[:space:]]*(#.*)?$' /etc/environment > /etc/environment.tmp || true
          cat /etc/environment.tmp > /etc/environment
          rm -f /etc/environment.tmp
        fi
      fi
      if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
        if ! grep -qE '^[[:space:]]*XMODIFIERS=['\''"]?@im=ibus['\''"]?' /etc/environment 2>/dev/null; then
          if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
            printf '\n' >> /etc/environment
          fi
          cat >> /etc/environment <<'EOF'

# ibus environment variables (XWayland)
XMODIFIERS=@im=ibus
EOF
        fi
      fi
    elif [[ "${desktop,,}" == *"gnome"* && "$session_type" == "wayland" ]]; then
      cat > "$ibus_env" <<'EOF'
# GNOME / KDE Plasma Wayland safe env: let Qt6 use native text-input-v3 (fixes Konsole)
QT_IM_MODULES="wayland;ibus"
XMODIFIERS=@im=ibus
EOF
    else
      cat > "$ibus_env" <<'EOF'
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
XMODIFIERS=@im=ibus
EOF
      if [[ "$family" == "opensuse" || "$family" == "opensuse-transactional" ]]; then
        echo "INPUT_METHOD=ibus" >> "$ibus_env"
      fi
      if [[ ! "${desktop,,}" == *"gnome"* || ! -d /run/systemd/system ]]; then
        if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
          if ! grep -q "GTK_IM_MODULE=ibus" /etc/environment 2>/dev/null; then
            if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
              printf '\n' >> /etc/environment
            fi
            cat >> /etc/environment <<'EOF'

# ibus 환경변수
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
XMODIFIERS=@im=ibus
EOF
          fi
        fi
      fi
    fi
    chown -R "$target_uid:$target_gid" "$(dirname "$ibus_env")"
  fi

  case "$family" in
    debian-family|vanilla)
      if [[ "$family" == "debian-family" ]] && command -v im-config >/dev/null 2>&1; then
        if [[ "$cutefish_wl" == "true" || "$use_kde6_wl" == "true" ]]; then
          run_as_user_sh "$target_user" "im-config -n none" 2>/dev/null || true
        else
          run_as_user_sh "$target_user" "im-config -n ibus" 2>/dev/null || warn "$(msg "im-config -n ibus 실패 (필요시 수동 실행)" "im-config -n ibus failed (run manually if needed)")"
        fi
      fi
      append_profile_env "$target_home/.xsessionrc" "$target_uid" "$target_gid" "ibus"
      ;;
    fedora|opensuse|opensuse-transactional)
      if [[ "$use_kde6_wl" == "true" ]]; then
        if [[ -S "/run/user/$target_uid/bus" ]] && command -v systemctl >/dev/null 2>&1; then
          sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$target_uid/bus" \
            systemctl --user disable ibus 2>/dev/null || true
        else
          run_as_user_sh "$target_user" "systemctl --user disable ibus 2>/dev/null || true" || true
        fi
      else
        if [[ -f /etc/X11/xinit/xinput.d/ibus.conf ]] && command -v alternatives >/dev/null 2>&1; then
          alternatives --set xinputrc /etc/X11/xinit/xinput.d/ibus.conf 2>/dev/null || true
        fi
        if [[ -S "/run/user/$target_uid/bus" ]] && command -v systemctl >/dev/null 2>&1; then
          sudo -u "$target_user" XDG_RUNTIME_DIR="/run/user/$target_uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$target_uid/bus" \
            systemctl --user enable ibus 2>/dev/null || true
        else
          run_as_user_sh "$target_user" "systemctl --user enable ibus 2>/dev/null || true" || true
        fi
        local ibus_prof="$target_home/.bash_profile" ibus_include_im="false"
        if [[ "$family" == "opensuse" || "$family" == "opensuse-transactional" ]]; then
          ibus_prof="$target_home/.profile"
          [[ ! -f "$ibus_prof" && -f "$target_home/.bash_profile" ]] && ibus_prof="$target_home/.bash_profile"
          ibus_include_im="true"
        else
          [[ -f "$target_home/.profile" && ! -f "$ibus_prof" ]] && ibus_prof="$target_home/.profile"
        fi
        append_profile_env "$ibus_prof" "$target_uid" "$target_gid" "ibus" "$ibus_include_im"
      fi
      ;;
    rhel-family|fedora-atomic)
      if [[ "$use_kde6_wl" != "true" ]]; then
        local ibus_prof="$target_home/.bash_profile"
        [[ -f "$target_home/.profile" && ! -f "$ibus_prof" ]] && ibus_prof="$target_home/.profile"
        append_profile_env "$ibus_prof" "$target_uid" "$target_gid" "ibus"
      fi
      ;;
    arch-family|steamos|void|gentoo)
      if [[ "$use_kde6_wl" != "true" ]]; then
        append_profile_env "$target_home/.xprofile" "$target_uid" "$target_gid" "ibus"
      fi
      ;;
    alpine)
      if [[ "$use_kde6_wl" != "true" ]]; then
        if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
          if ! grep -q "GTK_IM_MODULE=ibus" /etc/environment 2>/dev/null; then
            if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
              printf '\n' >> /etc/environment
            fi
            cat >> /etc/environment <<'EOF'

# ibus environment variables
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
XMODIFIERS=@im=ibus
EOF
          fi
        fi
        append_profile_env "$target_home/.profile" "$target_uid" "$target_gid" "ibus"
        append_profile_env "$target_home/.xprofile" "$target_uid" "$target_gid" "ibus"
      fi
      ;;
    solus)
      if [[ "$use_kde6_wl" != "true" ]]; then
        if [[ -w /etc/environment || ( ! -e /etc/environment && -w /etc ) ]]; then
          if ! grep -q "GTK_IM_MODULE=ibus" /etc/environment 2>/dev/null; then
            if [[ -s /etc/environment ]] && [[ -n "$(tail -c 1 /etc/environment 2>/dev/null | tr -d '\n')" ]]; then
              printf '\n' >> /etc/environment
            fi
            cat >> /etc/environment <<'EOF'

# ibus environment variables
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
XMODIFIERS=@im=ibus
EOF
          fi
        fi
      fi
      ;;
    guix)
      configure_guix_multi_de_session "ibus" "$target_home" "$target_uid" "$target_gid"
      ;;
  esac

  if [[ "$cutefish_wl" == "true" ]]; then
    local adir="$target_home/.config/autostart"
    local adisabled="$target_home/.config/autostart-disabled"
    local ib_desk
    for ib_desk in ibus-daemon.desktop ibus.desktop ibus-autostart.desktop; do
      if [[ -f "/etc/xdg/autostart/$ib_desk" ]]; then
        mkdir -p "$adir"
        cat > "$adir/$ib_desk" <<'EOF'
[Desktop Entry]
Type=Application
Name=Disabled Duplicate IBus Autostart
Hidden=true
X-GNOME-Autostart-enabled=false
EOF
        chown "$target_uid:$target_gid" "$adir" "$adir/$ib_desk" 2>/dev/null || true
      elif [[ -f "$adir/$ib_desk" ]]; then
        mkdir -p "$adisabled"
        mv -f "$adir/$ib_desk" "$adisabled/$ib_desk"
        chown "$target_uid:$target_gid" "$adisabled" "$adisabled/$ib_desk" 2>/dev/null || true
      fi
    done
    if command -v systemctl >/dev/null 2>&1; then
      run_as_user_sh "$target_user" 'systemctl --user disable ibus 2>/dev/null || true; systemctl --user daemon-reload 2>/dev/null || true' || true
    fi
    configure_cutefish_input_method "ibus" "$target_home" "$target_uid" "$target_gid" "$target_user" "$session_type" "$desktop"
  elif [[ "$use_kde6_wl" == "true" ]]; then
    local adir="$target_home/.config/autostart"
    local ib_desk
    mkdir -p "$adir"
    for ib_desk in ibus.desktop ibus-autostart.desktop; do
      if [[ -f "/etc/xdg/autostart/$ib_desk" ]]; then
        cat > "$adir/$ib_desk" <<'EOF'
[Desktop Entry]
Type=Application
Name=Disabled Duplicate IBus Autostart
Hidden=true
X-GNOME-Autostart-enabled=false
EOF
        chown "$target_uid:$target_gid" "$adir" "$adir/$ib_desk" 2>/dev/null || true
      fi
    done
    cat > "$adir/ibus-daemon.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=IBus Daemon
Exec=sh -c '[ "${XDG_SESSION_TYPE:-}" != "wayland" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && exec ibus-daemon -drxR'
NotShowIn=GNOME;
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
    chown -R "$target_uid:$target_gid" "$adir"
    if command -v systemctl >/dev/null 2>&1; then
      run_as_user_sh "$target_user" 'systemctl --user disable ibus 2>/dev/null || true; systemctl --user daemon-reload 2>/dev/null || true' || true
    fi
    configure_kde_virtual_keyboard "$target_home" "$target_uid" "$target_gid" "$target_user" "$desktop" "ibus"
    ok "$(msg "KDE Plasma 6 Wayland 안전 모드 적용 (KWin IBus Wayland 사용, 전역 GTK/QT_IM_MODULE 미설정)" "Applied KDE Plasma 6 Wayland safe mode (KWin IBus Wayland, no global GTK/QT_IM_MODULE)")"
  elif [[ "$family" == "guix" ]] || [[ ! "${desktop,,}" == *"gnome"* ]]; then
    local adir="$target_home/.config/autostart"
    mkdir -p "$adir"
    if [[ "$family" == "guix" ]]; then
      cat > "$adir/ibus-daemon.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=IBus Daemon
Exec=sh -c '[ "${XDG_SESSION_TYPE:-}" != "wayland" ] && exec ibus-daemon -drxR'
NotShowIn=GNOME;
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
    else
      cat > "$adir/ibus-daemon.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=IBus Daemon
Exec=ibus-daemon -drxR
NotShowIn=GNOME;
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
    fi
    chown -R "$target_uid:$target_gid" "$adir"
    ok "$(msg "비-GNOME 데스크톱용 ibus-daemon 자동시작 등록 (NotShowIn=GNOME;)" "Registered ibus-daemon autostart for non-GNOME (NotShowIn=GNOME;)")"
    if [[ "$family" != "guix" ]]; then
      write_openbox_autostart_ime "$target_home" "$target_uid" "$target_gid" "$desktop" "ibus"
    fi
  fi
}

alpine_install_apk_pkgs() {
  local ime_kind="$1"
  apk update
  local core_pkg="fcitx5"
  [[ "$ime_kind" == "ibus" ]] && core_pkg="ibus"
  if ! apk search -x "$core_pkg" 2>/dev/null | grep -q .; then
    err "$(msg \
      "Alpine 'community' 저장소에서 ${core_pkg} 패키지를 찾지 못했습니다. /etc/apk/repositories 에서 community 저장소 주석을 해제한 뒤 다시 실행하세요." \
      "Could not find ${core_pkg} in Alpine repositories. Enable the 'community' repository in /etc/apk/repositories and retry.")"
  fi
  local -a pkgs=()
  local cand
  if [[ "$ime_kind" == "ibus" ]]; then
    pkgs=(ibus ibus-hangul)
    for cand in ibus-gtk3 ibus-gtk4 ibus-qt; do
      if apk search -x "$cand" 2>/dev/null | grep -q .; then
        pkgs+=("$cand")
      fi
    done
  else
    pkgs=(fcitx5 fcitx5-hangul fcitx5-configtool)
    for cand in fcitx5-gtk fcitx5-gtk2 fcitx5-gtk3 fcitx5-gtk4 fcitx5-qt fcitx5-qt-qt5 fcitx5-qt-qt6; do
      if apk search -x "$cand" 2>/dev/null | grep -q .; then
        pkgs+=("$cand")
      fi
    done
  fi
  for cand in font-noto-cjk fonts-noto-cjk-ttf fonts-noto-cjk; do
    if apk search -x "$cand" 2>/dev/null | grep -q .; then
      pkgs+=("$cand")
      break
    fi
  done
  apk add "${pkgs[@]}"
}

ensure_gentoo_portage_tree() {
  local gentoo_repo=""
  if command -v portageq >/dev/null 2>&1; then
    gentoo_repo=$(portageq get_repo_path / gentoo 2>/dev/null || true)
  fi
  if [[ ( -z "$gentoo_repo" || ! -d "$gentoo_repo/app-i18n" ) && ! -d /var/db/repos/gentoo/app-i18n && ! -d /usr/portage/app-i18n ]]; then
    if command -v emerge-webrsync >/dev/null 2>&1; then
      info "$(msg "Portage 트리가 비어 있어 emerge-webrsync로 초기 동기화를 진행합니다..." "Portage tree is missing; running emerge-webrsync for initial sync...")"
      emerge-webrsync
    elif command -v emerge >/dev/null 2>&1; then
      info "$(msg "Portage 트리가 비어 있어 emerge --sync로 초기 동기화를 진행합니다..." "Portage tree is missing; running emerge --sync for initial sync...")"
      emerge --sync
    fi
  fi
}

install_ibus_for_family() {
  local family="$1"
  case "$family" in
    debian-family)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (apt-get)..." "[1/3] Installing ibus-hangul + Korean fonts (apt-get)...")"
      export DEBIAN_FRONTEND=noninteractive
      apt-get update -qq
      local deb_pkgs=(ibus ibus-hangul im-config fonts-noto-cjk)
      local opt_pkg
      for opt_pkg in ibus-gtk ibus-gtk3 ibus-gtk4 ibus-wayland; do
        if apt-cache show "$opt_pkg" >/dev/null 2>&1; then
          deb_pkgs+=("$opt_pkg")
        fi
      done
      apt-get install -y -qq "${deb_pkgs[@]}"
      ;;
    vanilla)
      need_reboot=true
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 추가 (abroot)..." "[1/3] Adding ibus-hangul + Korean fonts (abroot)...")"
      abroot pkg add ibus ibus-hangul im-config fonts-noto-cjk
      ;;
    arch-family)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (pacman)..." "[1/3] Installing ibus-hangul + Korean fonts (pacman)...")"
      if pacman -T ibus ibus-hangul noto-fonts-cjk >/dev/null 2>&1; then
        ok "$(msg "필수 패키지가 이미 설치되어 있어 pacman 업그레이드를 건너뜁니다" "Required packages are already installed; skipping pacman upgrade")"
      else
        pacman -Syu --needed --noconfirm ibus ibus-hangul noto-fonts-cjk
      fi
      ;;
    steamos)
      trap steamos_cleanup EXIT
      log "$(msg "[1/3] SteamOS 읽기 전용 해제 및 ibus-hangul 설치..." "[1/3] Disabling steamos-readonly and installing ibus-hangul + Korean fonts...")"
      steamos-readonly disable
      pacman-key --init
      pacman-key --populate archlinux holo 2>/dev/null || pacman-key --populate
      # SteamOS Holo uses immutable A/B snapshot repos; avoid pacman -Syu
      pacman -Sy --needed --noconfirm ibus ibus-hangul noto-fonts-cjk
      steamos-readonly enable
      ;;
    fedora)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (dnf)..." "[1/3] Installing ibus-hangul + Korean fonts (dnf)...")"
      dnf install -y -q ibus ibus-hangul ibus-setup
      dnf install -y -q google-noto-sans-cjk-ttc-fonts 2>/dev/null || dnf install -y -q google-noto-cjk-fonts 2>/dev/null || true
      ;;
    fedora-atomic)
      need_reboot=true
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 레이어링 (rpm-ostree)..." "[1/3] Layering ibus-hangul + Korean fonts (rpm-ostree)...")"
      rpm-ostree install --idempotent --allow-inactive ibus ibus-hangul ibus-setup google-noto-sans-cjk-ttc-fonts
      ;;
    opensuse)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (zypper)..." "[1/3] Installing ibus-hangul + Korean fonts (zypper)...")"
      if ! zypper --non-interactive --gpg-auto-import-keys install -y ibus ibus-hangul; then
        warn "$(msg "zypper 설치 실패 — 미러 메타데이터 강제 갱신(refresh -f) 후 재시도합니다..." "zypper install failed — forcing repository metadata refresh (refresh -f) and retrying...")"
        zypper --non-interactive --gpg-auto-import-keys refresh -f || true
        zypper --non-interactive --gpg-auto-import-keys install -y ibus ibus-hangul
      fi
      zypper --non-interactive --gpg-auto-import-keys install -y google-noto-sans-cjk-fonts 2>/dev/null || true
      ;;
    opensuse-transactional)
      need_reboot=true
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (transactional-update)..." "[1/3] Installing ibus-hangul + Korean fonts (transactional-update)...")"
      zypper --non-interactive --gpg-auto-import-keys refresh || true
      transactional-update --non-interactive pkg install ibus ibus-hangul google-noto-sans-cjk-fonts
      ;;
    rhel-family)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (dnf)..." "[1/3] Installing ibus-hangul + Korean fonts (dnf)...")"
      dnf install -y -q ibus-hangul ibus-setup
      dnf install -y -q google-noto-sans-cjk-ttc-fonts 2>/dev/null || dnf install -y -q google-noto-cjk-fonts 2>/dev/null || true
      ;;
    void)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (xbps-install)..." "[1/3] Installing ibus-hangul + Korean fonts (xbps-install)...")"
      xbps-install -Sy ibus ibus-hangul noto-fonts-cjk
      ;;
    alpine)
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (apk)..." "[1/3] Installing ibus-hangul + Korean fonts (apk)...")"
      alpine_install_apk_pkgs "ibus"
      ;;
    solus)
      log "$(msg "[1/3] eopkg 저장소 갱신 및 ibus-hangul·한글 폰트 설치..." "[1/3] Updating eopkg repo and installing ibus-hangul + Korean fonts...")"
      eopkg update-repo
      eopkg install -y ibus ibus-hangul
      eopkg install -y font-noto-cjk 2>/dev/null || true
      ;;
    gentoo)
      log "$(msg "[1/3] ibus-hangul 패키지 설치 (emerge)..." "[1/3] Installing ibus-hangul (emerge)...")"
      ensure_gentoo_portage_tree
      emerge --noreplace app-i18n/ibus app-i18n/ibus-hangul
      ;;
    guix)
      local _guix_env_prefix=""
      if [[ "${FORCE_C_MESSAGES:-false}" == "true" ]]; then
        _guix_env_prefix="unset LC_ALL LANGUAGE; export LC_MESSAGES=C; "
      fi
      local _guix_find='GUIX_BIN=guix; [ -x "$HOME/.config/guix/current/bin/guix" ] && GUIX_BIN="$HOME/.config/guix/current/bin/guix"; '
      log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (guix install)..." "[1/3] Installing ibus-hangul + Korean fonts (guix install)...")"
      su -s /bin/sh - "$TARGET_USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" install ibus ibus-hangul font-google-noto-sans-cjk glib:bin dconf"
      su -s /bin/sh - "$TARGET_USER" -c "${_guix_env_prefix}command -v fc-cache >/dev/null 2>&1 && fc-cache -f >/dev/null 2>&1 || true" || true
      ;;
    *)
      err "$(msg "이 패밀리는 ibus 자동 설치를 지원하지 않습니다: $family" "Automatic ibus installation is not supported for family: $family")"
      ;;
  esac
  ok "$(msg "패키지 설치 완료" "Packages installed")"
}

main() {
  require_root

  local pretty_name="Unknown Linux"
  if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    pretty_name="${PRETTY_NAME:-${NAME:-Unknown Linux}}"
  fi

  local FAMILY
  FAMILY=$(detect_family)

  if [[ "$FAMILY" == "lordos" ]]; then
    echo
    echo "============================================================"
    if [[ "$IS_KO" == "true" ]]; then
      echo " ${ICO_INFO} LordOS는 자체 Wayland 컴포지터(lord-server)에 한글 입력기가 내장되어 있으며, 외부 입력기(fcitx5/ibus/kime)는 보안상 지원되지 않습니다."
      echo " ${ICO_ARROW} 별도 설치 없이 LordOS 설정(Settings → Language & Region / Keyboard)의 내장 한글 입력을 사용하세요. (한글 글꼴만 필요 시: sudo apt install fonts-noto-cjk)"
    else
      echo " ${ICO_INFO} LordOS includes a built-in Hangul IME in lord-server and intentionally does not support external IMEs (fcitx5/ibus/kime)."
      echo " ${ICO_ARROW} Use the built-in Korean input under LordOS Settings (Language & Region / Keyboard) instead. (Korean fonts only: sudo apt install fonts-noto-cjk)"
    fi
    echo "============================================================"
    exit 0
  fi

  if [[ "$FAMILY" == "kaos" ]]; then
    echo
    echo "============================================================"
    if [[ "$IS_KO" == "true" ]]; then
      echo " ${ICO_INFO} KaOS 공식 저장소 및 KCP에는 fcitx5-hangul / ibus-hangul 패키지가 제공되지 않아 자동 설치가 지원되지 않습니다."
      echo " ${ICO_ARROW} 한글 글꼴은 'sudo pacman -S noto-fonts'로 설치할 수 있으며, 한글 입력은 fcitx5-hangul 소스 빌드 또는 KDE 시스템 설정의 키보드 레이아웃을 이용하세요."
    else
      echo " ${ICO_INFO} KaOS official repositories and KCP do not ship fcitx5-hangul or ibus-hangul, so automatic IME installation is not supported."
      echo " ${ICO_ARROW} You can install Korean fonts with 'sudo pacman -S noto-fonts', and configure Korean input via building fcitx5-hangul from source or KDE keyboard layouts."
    fi
    echo "============================================================"
    exit 0
  fi

  if [[ "${ID:-}" =~ ^[Aa][Nn][Tt][Ii][Xx]$ || "${PRETTY_NAME:-}" == *antiX* || -f /etc/antix-version ]]; then
    IS_ANTIX="true"
  fi

  if [[ "$FAMILY" == "rhel-family" || "$FAMILY" == "solus" || "$FAMILY" == "guix" || "$IS_ANTIX" == "true" ]]; then
    RECOMMENDED_IME="ibus"
  else
    RECOMMENDED_IME="fcitx5"
  fi

  if [[ "$FAMILY" == "rhel-family" && "$CLI_IME" == "fcitx5" ]]; then
    err "$(msg "RHEL 계열 공식 저장소는 fcitx5를 기본 제공하지 않아 ibus-hangul 또는 kime을 사용하세요." "RHEL family official repositories do not ship fcitx5; use ibus-hangul or kime.")"
  fi
  if [[ "$FAMILY" == "solus" && "$CLI_IME" == "fcitx5" ]]; then
    err "$(msg "Solus 공식 저장소는 fcitx5-hangul 패키지를 제공하지 않아 ibus-hangul을 사용하세요." "Solus official repositories do not ship fcitx5-hangul; use ibus-hangul.")"
  fi
  if [[ "$CLI_IME" == "ibus" ]] && ! family_supports_ibus "$FAMILY"; then
    err "$(msg "감지된 패밀리($FAMILY)는 ibus 자동 설치를 지원하지 않습니다. 기본 fcitx5를 사용하세요." "Automatic ibus installation is not supported for detected family ($FAMILY). Use the default fcitx5.")"
  fi
  if [[ "$CLI_IME" == "kime" ]] && ! family_supports_kime "$FAMILY"; then
    err "$(msg "감지된 패밀리($FAMILY)는 kime 자동 설치를 지원하지 않습니다." "Automatic kime installation is not supported for detected family ($FAMILY).")"
  fi

  SELECTED_IME="${CLI_IME:-$RECOMMENDED_IME}"
  if [[ "$FAMILY" != "rhel-family" && "$FAMILY" != "solus" ]]; then
    CAN_USE_FCITX5="true"
  else
    CAN_USE_FCITX5="false"
  fi
  if family_supports_ibus "$FAMILY"; then
    CAN_USE_IBUS="true"
  else
    CAN_USE_IBUS="false"
  fi
  if family_supports_kime "$FAMILY"; then
    CAN_USE_KIME="true"
  else
    CAN_USE_KIME="false"
  fi

  if [[ "$FAMILY" == "nixos" ]]; then
    local _nix_user="" _nix_uid="" _nix_session _is_nixbook="false"
    _nix_user=$(detect_user 2>/dev/null || true)
    [[ -n "$_nix_user" ]] && _nix_uid=$(id -u "$_nix_user" 2>/dev/null || true)
    _nix_session=$(detect_session_type "$_nix_user" "$_nix_uid")
    if [[ -d /etc/nixbook ]] || grep -q '/etc/nixbook/' /etc/nixos/configuration.nix 2>/dev/null; then
      _is_nixbook="true"
    fi
    echo
    echo "============================================================"
    if [[ "$IS_KO" == "true" ]]; then
      echo " ${ICO_INFO} NixOS는 선언적 OS이므로 스크립트로 패키지를 직접 설치하지 않습니다."
      echo " /etc/nixos/configuration.nix 에 원하는 입력기 설정(택 1)을 병합하세요:"
      echo " ${ICO_WARN} 주의: 반드시 파일 맨 마지막 닫는 중괄호 '}' 안쪽(위쪽)에 붙여넣으세요."
      echo " ${ICO_WARN} 주의: 파일 위쪽에 이미 'fonts.packages = ...' 줄이 있다면 중복 정의 에러가 나므로, 기존 리스트 안에 noto-fonts-cjk-sans 만 추가하세요."
      if [[ "$_is_nixbook" == "true" ]]; then
        echo " ${ICO_PIN} Nixbook 감지됨: /etc/nixbook/ 아래 파일은 자동 업데이트로 덮어쓰이므로 /etc/nixos/configuration.nix 에 병합하세요."
      fi
      echo
      echo " [1] fcitx5 (fcitx5-hangul, 권장):"
      echo "   i18n.inputMethod.enable = true;"
      echo "   i18n.inputMethod.type = \"fcitx5\";"
      if [[ "$_nix_session" == "wayland" ]]; then
        echo "   i18n.inputMethod.fcitx5.waylandFrontend = true;"
      else
        echo "   # i18n.inputMethod.fcitx5.waylandFrontend = true; # Wayland 세션 사용 시 추가"
      fi
      echo "   i18n.inputMethod.fcitx5.addons = with pkgs; [ fcitx5-hangul ];"
      echo "   fonts.packages = with pkgs; [ noto-fonts-cjk-sans ];"
      echo
      echo " [2] ibus (ibus-hangul, GNOME 권장):"
      echo "   # ${ICO_WARN} 주의: KDE Plasma 6 Wayland에서는 전역 QT_IM_MODULE/GTK_IM_MODULE과"
      echo "   # IBus Wayland 가상 키보드가 충돌하여 터미널(Konsole) 등에서 안 될 수 있습니다."
      echo "   # 또한 ibus-setup에서 'Korean - Korean'(단순 키보드)이 아닌 'Korean - Hangul'을 사용하세요."
      echo "   i18n.inputMethod.enable = true;"
      echo "   i18n.inputMethod.type = \"ibus\";"
      echo "   i18n.inputMethod.ibus.engines = with pkgs.ibus-engines; [ hangul ];"
      echo "   fonts.packages = with pkgs; [ noto-fonts-cjk-sans ];"
      echo
      echo " [3] kime (Rust 기반 한국어 전용 입력기):"
      echo "   # ${ICO_WARN} 주의: kime는 Wayland 네이티브 입력 프로토콜이나 최신 Qt6(Plasma 6 등) 지원이"
      echo "   # 불완전해서 그쪽 창들(터미널·시작 메뉴 등)에는 입력기가 붙지 않는 증상이 자주 발생합니다."
      echo "   i18n.inputMethod.enable = true;"
      echo "   i18n.inputMethod.type = \"kime\";"
      echo "   fonts.packages = with pkgs; [ noto-fonts-cjk-sans ];"
      echo
      echo " 상세 예시: https://github.com/stream9k/korean_input/tree/main/scripts/nixos"
      echo " 적용: sudo nixos-rebuild switch (이후 재로그인/재부팅)"
    else
      echo " ${ICO_INFO} NixOS uses declarative configuration. Merge one IME block into /etc/nixos/configuration.nix:"
      echo " ${ICO_WARN} Note: Paste inside (above) the final closing brace '}' of configuration.nix."
      echo " ${ICO_WARN} Note: If 'fonts.packages = ...' already exists earlier in the file, add noto-fonts-cjk-sans to the existing list instead of duplicating it."
      if [[ "$_is_nixbook" == "true" ]]; then
        echo " ${ICO_PIN} Nixbook detected: files under /etc/nixbook/ are overwritten by auto-updates - merge into /etc/nixos/configuration.nix."
      fi
      echo
      echo " [1] fcitx5 (fcitx5-hangul, recommended):"
      echo "   i18n.inputMethod.enable = true;"
      echo "   i18n.inputMethod.type = \"fcitx5\";"
      if [[ "$_nix_session" == "wayland" ]]; then
        echo "   i18n.inputMethod.fcitx5.waylandFrontend = true;"
      else
        echo "   # i18n.inputMethod.fcitx5.waylandFrontend = true; # Enable if using Wayland"
      fi
      echo "   i18n.inputMethod.fcitx5.addons = with pkgs; [ fcitx5-hangul ];"
      echo "   fonts.packages = with pkgs; [ noto-fonts-cjk-sans ];"
      echo
      echo " [2] ibus (ibus-hangul, recommended for GNOME):"
      echo "   # ${ICO_WARN} Warning: On KDE Plasma 6 Wayland, global QT_IM_MODULE/GTK_IM_MODULE"
      echo "   # conflicts with IBus Wayland virtual keyboard (may fail in Konsole/terminals)."
      echo "   # Also use 'Korean - Hangul' (not 'Korean - Korean' layout) in ibus-setup."
      echo "   i18n.inputMethod.enable = true;"
      echo "   i18n.inputMethod.type = \"ibus\";"
      echo "   i18n.inputMethod.ibus.engines = with pkgs.ibus-engines; [ hangul ];"
      echo "   fonts.packages = with pkgs; [ noto-fonts-cjk-sans ];"
      echo
      echo " [3] kime (Rust-based Korean IME):"
      echo "   # ${ICO_WARN} Warning: kime has incomplete support for Wayland native input protocols"
      echo "   # and Qt6 (e.g., Plasma 6), so it often fails to attach in terminals or app launchers."
      echo "   i18n.inputMethod.enable = true;"
      echo "   i18n.inputMethod.type = \"kime\";"
      echo "   fonts.packages = with pkgs; [ noto-fonts-cjk-sans ];"
      echo
      echo " Examples: https://github.com/stream9k/korean_input/tree/main/scripts/nixos"
      echo " Apply: sudo nixos-rebuild switch (then re-login or reboot)"
    fi
    echo "============================================================"
    exit 0
  fi

  local TARGET_USER TARGET_HOME TARGET_UID TARGET_GID DESKTOP SESSION_TYPE EXISTING_IME MANDRIVA_PKG_MGR=""
  TARGET_USER=$(detect_user)
  TARGET_HOME=$(getent passwd "$TARGET_USER" 2>/dev/null | cut -d: -f6 || awk -F: -v u="$TARGET_USER" '$1==u {print $6}' /etc/passwd)
  [[ -n "$TARGET_HOME" && -d "$TARGET_HOME" ]] || err "$(msg "대상 사용자($TARGET_USER)의 홈 디렉터리를 찾을 수 없습니다." "Could not resolve home directory for target user ($TARGET_USER).")"
  TARGET_UID=$(id -u "$TARGET_USER")
  TARGET_GID=$(id -g "$TARGET_USER")
  DESKTOP=$(detect_desktop "$TARGET_USER")
  SESSION_TYPE=$(detect_session_type "$TARGET_USER" "$TARGET_UID")
  EXISTING_IME=$(detect_existing_ime "$TARGET_UID" "$DESKTOP")
  if [[ "$RECOMMENDED_IME" == "fcitx5" && "$CAN_USE_IBUS" == "true" ]] && \
     is_gnome_shell_desktop "$DESKTOP" && \
     proc_running "$TARGET_UID" "ibus-daemon" && \
     ! proc_running "$TARGET_UID" "fcitx5" && \
     ! proc_running "$TARGET_UID" "fcitx" && \
     ! proc_running "$TARGET_UID" "kime"; then
    RECOMMENDED_IME="ibus"
    GNOME_IBUS_RECOMMENDED="true"
  fi
  SELECTED_IME="${CLI_IME:-$RECOMMENDED_IME}"
  if [[ "$FAMILY" == "mandriva-family" ]]; then
    MANDRIVA_PKG_MGR=$(detect_mandriva_pkg_mgr)
  fi

  if [[ "$FAMILY" == "guix" && "$GUIX_GDM_FONTS_ONLY" == "true" ]]; then
    mkdir -p "$(dirname "$LOG_FILE")"
    LOG_ENABLED=true
    apply_guix_gdm_korean_fonts "${TARGET_HOME:-}"
    exit 0
  fi

  if [[ "$FAMILY" == "guix" && "$GUIX_IMPERATIVE" != "true" ]]; then
    echo
    echo "============================================================"
    if [[ "$IS_KO" == "true" ]]; then
      echo " ${ICO_INFO} GNU Guix System 감지 ($pretty_name / $DESKTOP / $SESSION_TYPE | 입력기: $SELECTED_IME)"
      echo " ------------------------------------------------------------"
      echo " 1) 선언적 완전 자동 설치 (권장 · ~/home.scm + GDM 로그인 화면 한글 폰트까지 자동 적용)"
      echo "    - /etc/config.scm 원본과 /etc/environment를 건드리지 않고 한 번에 끝냅니다."
      echo " 2) 명령형 빠른 설치 (대안 · guix install + ~/.bash_profile · 급할 때 빠르게 설치)"
      echo "    - 1번이 안 되거나 빠른 테스트가 필요할 때 사용 (/etc/environment 미수정)"
      echo " 3) /etc/config.scm 수동 편집 가이드만 보기 (Before/After 예시 · 시스템 변경 없음)"
      echo " N) 취소하고 나가기 (시스템 변경 없음)"
    else
      echo " ${ICO_INFO} GNU Guix System detected ($pretty_name / $DESKTOP / $SESSION_TYPE | IME: $SELECTED_IME)"
      echo " ------------------------------------------------------------"
      echo " 1) Declarative full auto-install (Recommended · ~/home.scm + GDM login Korean fonts)"
      echo "    - Leaves /etc/config.scm and /etc/environment untouched."
      echo " 2) Imperative quick install (Fallback · guix install + ~/.bash_profile)"
      echo "    - Use if #1 fails or when you want a fast setup without system reconfigure"
      echo " 3) View /etc/config.scm manual edit guide only (Before/After example · no changes)"
      echo " N) Cancel and exit (no changes)"
    fi
    echo "============================================================"

    if [[ "$AUTO_YES" == "true" ]]; then
      print_guix_system_config_guide "$SELECTED_IME"
      echo " $(msg "${ICO_INFO} 비대화형 모드(-y/--yes)에서는 선언적 안내만 출력하고 시스템을 변경하지 않습니다." "${ICO_INFO} Non-interactive mode (-y/--yes) prints declarative guide only without modifying the system.")"
      echo " $(msg "   명령형 빠른 설치: '--imperative --yes' | GDM 폰트만 적용: '--gdm-fonts'" "   Imperative quick fallback: '--imperative --yes' | GDM fonts only: '--gdm-fonts'")"
      exit 0
    fi

    local _CONFIRM_TTY_MODE=""
    if ! resolve_confirm_tty; then
      print_guix_system_config_guide "$SELECTED_IME"
      echo " $(msg "${ICO_INFO} 대화형 터미널이 없어 안내만 출력했습니다. 명령형 빠른 설치는 '--imperative --yes'를 전달하세요." "${ICO_INFO} No interactive terminal available; printed guide only. Pass '--imperative --yes' for imperative quick install.")"
      exit 0
    fi

    local _guix_prompt _guix_reply=""
    _guix_prompt=$(msg "선택 [1/2/3/N] (기본: 1): " "Choose [1/2/3/N] (default: 1): ")
    case "$_CONFIRM_TTY_MODE" in
      devtty)
        if [[ -t 1 ]]; then
          printf " %s" "$_guix_prompt"
        elif ( : >/dev/tty ) 2>/dev/null; then
          printf " %s" "$_guix_prompt" >/dev/tty
        else
          printf " %s" "$_guix_prompt" >&2
        fi
        IFS= read -r _guix_reply </dev/tty || _guix_reply=""
        ;;
      fd0)
        printf " %s" "$_guix_prompt"
        IFS= read -r _guix_reply || _guix_reply=""
        ;;
      fd1)
        printf " %s" "$_guix_prompt"
        IFS= read -r _guix_reply <&1 || _guix_reply=""
        ;;
      fd2)
        printf " %s" "$_guix_prompt" >&2
        IFS= read -r _guix_reply <&2 || _guix_reply=""
        ;;
      path:*)
        local _guix_tty_path="${_CONFIRM_TTY_MODE#path:}"
        if [[ -t 1 ]]; then
          printf " %s" "$_guix_prompt"
        elif [[ -t 2 ]]; then
          printf " %s" "$_guix_prompt" >&2
        else
          printf " %s" "$_guix_prompt" >"$_guix_tty_path"
        fi
        IFS= read -r _guix_reply <"$_guix_tty_path" || _guix_reply=""
        ;;
    esac

    case "$_guix_reply" in
      ""|1)
        echo
        run_guix_home_declarative_install "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "$SESSION_TYPE" "$SELECTED_IME" "$pretty_name"
        exit 0
        ;;
      2)
        echo
        echo " $(msg "${ICO_ARROW} 대안 모드: 명령형 빠른 설치(guix install + ~/.bash_profile) 절차로 진행합니다..." "${ICO_ARROW} Fallback mode: proceeding with imperative quick install (guix install + ~/.bash_profile)...")"
        ;;
      3)
        print_guix_system_config_guide "$SELECTED_IME"
        exit 0
        ;;
      *)
        echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
        exit 0
        ;;
    esac
  fi

  print_preflight_summary_and_confirm \
    "$pretty_name" "$FAMILY" "$TARGET_USER" "$TARGET_UID" "$TARGET_HOME" \
    "$DESKTOP" "$SESSION_TYPE" "$EXISTING_IME" "$MANDRIVA_PKG_MGR"

  mkdir -p "$(dirname "$LOG_FILE")"
  LOG_ENABLED=true
  log "$(msg "=== 리눅스 한글 입력기 자동 감지 설치 시작 (v$SCRIPT_VERSION) ===" "=== Starting Linux Korean Input Method Auto-Installer (v$SCRIPT_VERSION) ===")"
  info "$(msg "감지된 배포판: $pretty_name" "Detected distro: $pretty_name")"
  info "$(msg "선택된 설치 패밀리: $FAMILY | 입력기: $SELECTED_IME" "Selected family: $FAMILY | IME: $SELECTED_IME")"
  info "$(msg "대상 사용자: $TARGET_USER (UID=$TARGET_UID, HOME=$TARGET_HOME)" "Target user: $TARGET_USER (UID=$TARGET_UID, HOME=$TARGET_HOME)")"
  info "$(msg "감지된 데스크톱/세션: $DESKTOP / $SESSION_TYPE" "Detected desktop/session: $DESKTOP / $SESSION_TYPE")"
  info "$(msg "기존 입력기: $EXISTING_IME" "Existing IME: $EXISTING_IME")"

  local need_reboot=false

  if [[ "$SELECTED_IME" == "kime" ]]; then
    run_kime_script "$FAMILY"
    return $?
  elif [[ "$SELECTED_IME" == "ibus" ]]; then
    local IBUS_CUTEFISH_WL IBUS_KDE_WILL IBUS_KDE6_WL
    IBUS_CUTEFISH_WL=$(is_cutefish_wayland "$SESSION_TYPE" "$DESKTOP")
    IBUS_KDE_WILL=$(will_configure_kde "$TARGET_HOME" "$DESKTOP")
    IBUS_KDE6_WL=$(is_kde6_wayland "$IBUS_KDE_WILL" "$SESSION_TYPE" "$DESKTOP")
    install_ibus_for_family "$FAMILY"
    configure_ibus_user_session "$FAMILY" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "$SESSION_TYPE"
    if [[ "$need_reboot" != "true" && "$IBUS_CUTEFISH_WL" != "true" && "$IBUS_KDE6_WL" != "true" && ! "${DESKTOP,,}" == *"gnome"* && -S "/run/user/$TARGET_UID/bus" ]] && \
       [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]] && \
       { command -v ibus-daemon >/dev/null 2>&1 || [[ -x "$TARGET_HOME/.guix-profile/bin/ibus-daemon" ]]; } && ! proc_running "$TARGET_UID" "ibus-daemon"; then
      local -a _ibus_run_env=()
      local _ibus_run_sh=""
      if [[ "$FAMILY" == "guix" ]]; then
        _ibus_run_env=(
          "PATH=$TARGET_HOME/.guix-profile/bin:/run/current-system/profile/bin:$PATH"
          "IBUS_COMPONENT_PATH=$TARGET_HOME/.guix-profile/share/ibus/component:/run/current-system/profile/share/ibus/component"
        )
        _ibus_run_sh="export PATH=\"\$HOME/.guix-profile/bin:/run/current-system/profile/bin:\$PATH\" IBUS_COMPONENT_PATH=\"\$HOME/.guix-profile/share/ibus/component:/run/current-system/profile/share/ibus/component\"; "
      fi
      if command -v sudo >/dev/null 2>&1; then
        sudo -u "$TARGET_USER" env \
          XDG_RUNTIME_DIR="/run/user/$TARGET_UID" \
          DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" \
          ${_ibus_run_env[@]+"${_ibus_run_env[@]}"} \
          ${DISPLAY:+DISPLAY="$DISPLAY"} \
          ${WAYLAND_DISPLAY:+WAYLAND_DISPLAY="$WAYLAND_DISPLAY"} \
          ibus-daemon -drxR >/dev/null 2>&1 || true
        sleep 1
        sudo -u "$TARGET_USER" env \
          XDG_RUNTIME_DIR="/run/user/$TARGET_UID" \
          DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" \
          ${_ibus_run_env[@]+"${_ibus_run_env[@]}"} \
          ibus engine hangul >/dev/null 2>&1 || true
      else
        run_as_user_sh "$TARGET_USER" "${_ibus_run_sh}${DISPLAY:+export DISPLAY='$DISPLAY'; }${WAYLAND_DISPLAY:+export WAYLAND_DISPLAY='$WAYLAND_DISPLAY'; }ibus-daemon -drxR >/dev/null 2>&1 || true" || true
        sleep 1
        run_as_user_sh "$TARGET_USER" "${_ibus_run_sh}ibus engine hangul >/dev/null 2>&1 || true" || true
      fi
    fi
  else
  local KDE_WILL KDE6_WAYLAND CUTEFISH_WAYLAND
  KDE_WILL=$(will_configure_kde "$TARGET_HOME" "$DESKTOP")
  KDE6_WAYLAND=$(is_kde6_wayland "$KDE_WILL" "$SESSION_TYPE" "$DESKTOP")
  CUTEFISH_WAYLAND=$(is_cutefish_wayland "$SESSION_TYPE" "$DESKTOP")
  case "$FAMILY" in
    debian-family)
      log "$(msg "[1/5] 레거시 fcitx4 정리, fcitx5 및 한글 폰트 설치 (apt-get)..." "[1/5] Purging legacy fcitx4 and installing fcitx5 + Korean fonts (apt-get)...")"
      export DEBIAN_FRONTEND=noninteractive
      apt-get update -qq
      apt-get purge -y -qq fcitx fcitx-bin fcitx-data fcitx-hangul fcitx-config-gtk \
        fcitx-frontend-all fcitx-frontend-gtk2 fcitx-frontend-gtk3 fcitx-frontend-qt5 2>/dev/null || true
      apt-get autoremove --purge -y -qq
      apt-get install -y -qq \
        fcitx5 fcitx5-hangul fcitx5-config-qt \
        fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 \
        fcitx5-frontend-qt5 fcitx5-frontend-qt6 \
        im-config fonts-noto-cjk
      ok "$(msg "패키지 설치 완료" "Packages installed")"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      if [[ "$CUTEFISH_WAYLAND" == "true" ]]; then
        log "$(msg "[2/5] Cutefish Wayland 감지: im-config 중복 실행 방지 (im-config -n none)..." "[2/5] Cutefish Wayland detected: preventing duplicate launch via im-config -n none...")"
        run_as_user_sh "$TARGET_USER" "im-config -n none" 2>/dev/null || true
      else
        log "$(msg "[2/5] 입력 프레임워크 전환 (im-config)..." "[2/5] Switching input framework to fcitx5 (im-config)...")"
        run_as_user_sh "$TARGET_USER" "im-config -n fcitx5" 2>/dev/null || warn "$(msg "im-config 실패 (필요시 수동 실행)" "im-config failed (run manually if needed)")"
      fi

      log "$(msg "[3/5] Fcitx5 프로필·핫키 구성..." "[3/5] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[4/5] 단축키 충돌 해제 및 환경변수 설정..." "[4/5] Clearing shortcut conflicts and setting env vars...")"
      clear_desktop_shortcut_conflicts "$TARGET_USER" "$TARGET_UID" "$DESKTOP"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "" "false" "false" "$CUTEFISH_WAYLAND"
      append_profile_env "$TARGET_HOME/.xsessionrc" "$TARGET_UID" "$TARGET_GID" "fcitx"

      log "$(msg "[5/5] 자동시작 등록..." "[5/5] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "$CUTEFISH_WAYLAND"
      ;;

    arch-family)
      log "$(msg "[1/4] fcitx5 및 한글 폰트 패키지 설치 (pacman)..." "[1/4] Installing fcitx5 + Korean fonts (pacman)...")"
      if pacman -T fcitx5 fcitx5-hangul fcitx5-configtool fcitx5-gtk fcitx5-qt noto-fonts-cjk >/dev/null 2>&1; then
        ok "$(msg "필수 패키지가 이미 설치되어 있어 pacman 업그레이드를 건너뜁니다" "Required packages are already installed; skipping pacman upgrade")"
      else
        pacman -Syu --needed --noconfirm \
          fcitx5-im fcitx5-hangul fcitx5-configtool fcitx5-gtk fcitx5-qt noto-fonts-cjk
      fi
      ok "$(msg "패키지 설치 완료" "Packages installed")"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile" "false" "false" "$CUTEFISH_WAYLAND"

      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[4/4] 자동시작 및 systemd 서비스 등록..." "[4/4] Registering autostart and systemd user service...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "$CUTEFISH_WAYLAND"
      if [[ "$CUTEFISH_WAYLAND" != "true" ]]; then
        run_as_user_sh "$TARGET_USER" "XDG_RUNTIME_DIR=/run/user/$TARGET_UID systemctl --user enable fcitx5 2>/dev/null || true" || true
      fi
      ;;

    steamos)
      trap steamos_cleanup EXIT
      log "$(msg "[1/4] SteamOS 읽기 전용 해제 및 패키지 설치..." "[1/4] Disabling steamos-readonly and installing fcitx5 + Korean fonts...")"
      steamos-readonly disable
      pacman-key --init
      pacman-key --populate archlinux holo 2>/dev/null || pacman-key --populate
      # SteamOS Holo uses immutable A/B snapshot repos; avoid pacman -Syu
      pacman -Sy --needed --noconfirm fcitx5-im fcitx5-hangul fcitx5-configtool fcitx5-gtk fcitx5-qt noto-fonts-cjk
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"

      log "$(msg "[3/4] Fcitx5 설정 및 자동시작 등록..." "[3/4] Configuring Fcitx5 and autostart...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[4/4] SteamOS 읽기 전용 복구..." "[4/4] Re-enabling steamos-readonly...")"
      steamos-readonly enable
      ;;

    fedora)
      log "$(msg "[1/4] fcitx5 및 한글 폰트 패키지 설치 (dnf)..." "[1/4] Installing fcitx5 + Korean fonts (dnf)...")"
      dnf install -y -q fcitx5 fcitx5-hangul fcitx5-configtool fcitx5-gtk fcitx5-qt fcitx5-autostart
      dnf install -y -q google-noto-sans-cjk-ttc-fonts 2>/dev/null || dnf install -y -q google-noto-cjk-fonts 2>/dev/null || true
      ok "$(msg "패키지 설치 완료" "Packages installed")"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      log "$(msg "[2/4] 시스템 입력기 설정 및 ibus 비활성화..." "[2/4] Configuring alternatives and disabling ibus...")"
      alternatives --set xinputrc /etc/X11/xinit/xinput.d/fcitx5.conf 2>/dev/null || true
      sed -i 's/IMSETTINGS_IGNORE_SESSION=\*-wayland/#IMSETTINGS_IGNORE_SESSION=*-wayland/' /etc/X11/xinit/xinput.d/fcitx5.conf 2>/dev/null || true
      sed -i 's/XIM=fcitx5/XIM=fcitx/' /etc/X11/xinit/xinput.d/fcitx5.conf 2>/dev/null || true
      run_as_user_sh "$TARGET_USER" "XDG_RUNTIME_DIR=/run/user/$TARGET_UID systemctl --user disable ibus 2>/dev/null || true" || true

      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[4/4] 환경변수 설정..." "[4/4] Configuring environment variables...")"
      if [[ "$KDE6_WAYLAND" == "true" ]]; then
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"
      elif [[ "$CUTEFISH_WAYLAND" == "true" ]]; then
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "false" "$TARGET_HOME/.xprofile" "false" "false" "true"
        write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "true"
      else
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
        local profile_file="$TARGET_HOME/.bash_profile"
        [[ -f "$TARGET_HOME/.profile" && ! -f "$profile_file" ]] && profile_file="$TARGET_HOME/.profile"
        append_profile_env "$profile_file" "$TARGET_UID" "$TARGET_GID" "fcitx"
      fi
      ;;

    fedora-atomic)
      need_reboot=true
      log "$(msg "[1/3] fcitx5 및 한글 폰트 패키지 레이어링 (rpm-ostree)..." "[1/3] Layering fcitx5 + Korean fonts (rpm-ostree)...")"
      rpm-ostree install --idempotent --allow-inactive \
        fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool fcitx5-autostart \
        google-noto-sans-cjk-ttc-fonts
      ok "$(msg "패키지 레이어링 완료" "Package layering complete")"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      log "$(msg "[2/3] Fcitx5 프로필·핫키 구성..." "[2/3] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[3/3] 환경변수 설정..." "[3/3] Configuring environment variables...")"
      local env_file="$TARGET_HOME/.config/environment.d/fcitx5.conf"
      mkdir -p "$(dirname "$env_file")"
      if [[ "$KDE6_WAYLAND" == "true" ]]; then
        cat > "$env_file" <<'EOF'
# KDE Plasma 6 Wayland: use KWin Virtual Keyboard (text-input-v3)
# Avoid forcing global QT_IM_MODULE/GTK_IM_MODULE on Plasma 6 Wayland
QT_IM_MODULES="wayland;fcitx"
XMODIFIERS=@im=fcitx
EOF
        append_profile_env "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx"
      else
        cat > "$env_file" <<'EOF'
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
EOF
      fi
      chown -R "$TARGET_UID:$TARGET_GID" "$(dirname "$env_file")"
      ;;

    vanilla)
      need_reboot=true
      log "$(msg "[1/4] fcitx5 및 한글 폰트 패키지 추가 (abroot)..." "[1/4] Adding fcitx5 + Korean fonts (abroot)...")"
      abroot pkg add \
        fcitx5 fcitx5-hangul fcitx5-config-qt \
        fcitx5-frontend-gtk3 fcitx5-frontend-gtk4 \
        fcitx5-frontend-qt5 fcitx5-frontend-qt6 fonts-noto-cjk
      ok "$(msg "패키지 추가 완료" "Packages added")"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      log "$(msg "[2/4] Fcitx5 프로필·핫키 구성..." "[2/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[3/4] 환경변수 설정..." "[3/4] Configuring environment variables...")"
      local venv_file="$TARGET_HOME/.config/environment.d/fcitx5.conf"
      mkdir -p "$(dirname "$venv_file")"
      if [[ "$KDE6_WAYLAND" == "true" ]]; then
        cat > "$venv_file" <<'EOF'
# KDE Plasma 6 Wayland: use KWin Virtual Keyboard (text-input-v3)
# Avoid forcing global QT_IM_MODULE/GTK_IM_MODULE on Plasma 6 Wayland
QT_IM_MODULES="wayland;fcitx"
XMODIFIERS=@im=fcitx
EOF
        append_profile_env "$TARGET_HOME/.xsessionrc" "$TARGET_UID" "$TARGET_GID" "fcitx"
      else
        cat > "$venv_file" <<'EOF'
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
EOF
      fi
      chown -R "$TARGET_UID:$TARGET_GID" "$(dirname "$venv_file")"

      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      ;;

    opensuse|opensuse-transactional)
      log "$(msg "[1/4] fcitx5 및 한글 폰트 패키지 설치 ($FAMILY)..." "[1/4] Installing fcitx5 + Korean fonts ($FAMILY)...")"
      local suse_pkgs=(fcitx5 fcitx5-hangul fcitx5-configtool)
      local suse_opt
      if command -v zypper >/dev/null 2>&1; then
        zypper --non-interactive --gpg-auto-import-keys refresh || true
        for suse_opt in fcitx5-gtk3 fcitx5-gtk4 fcitx5-qt5 fcitx5-qt6 google-noto-sans-cjk-fonts; do
          if zypper --non-interactive --no-refresh se -x -t package "$suse_opt" >/dev/null 2>&1; then
            suse_pkgs+=("$suse_opt")
          fi
        done
      fi
      if [[ "$FAMILY" == "opensuse-transactional" ]]; then
        need_reboot=true
        transactional-update --non-interactive pkg install "${suse_pkgs[@]}"
      else
        if ! zypper --non-interactive --gpg-auto-import-keys install -y "${suse_pkgs[@]}"; then
          warn "$(msg "zypper 설치 실패 — 미러 메타데이터 강제 갱신(refresh -f) 후 재시도합니다..." "zypper install failed — forcing repository metadata refresh (refresh -f) and retrying...")"
          zypper --non-interactive --gpg-auto-import-keys refresh -f || true
          zypper --non-interactive --gpg-auto-import-keys install -y "${suse_pkgs[@]}"
        fi
      fi
      ok "$(msg "패키지 설치 완료" "Packages installed")"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"

      log "$(msg "[2/4] 시스템 입력기 등록 및 ibus 비활성화..." "[2/4] Configuring alternatives and disabling ibus...")"
      alternatives --set xinputrc /etc/X11/xinit/xinput.d/fcitx5.conf 2>/dev/null || true
      sed -i 's/IMSETTINGS_IGNORE_SESSION=\*-wayland/#IMSETTINGS_IGNORE_SESSION=*-wayland/' /etc/X11/xinit/xinput.d/fcitx5.conf 2>/dev/null || true
      sed -i 's/XIM=fcitx5/XIM=fcitx/' /etc/X11/xinit/xinput.d/fcitx5.conf 2>/dev/null || true
      run_as_user_sh "$TARGET_USER" "XDG_RUNTIME_DIR=/run/user/$TARGET_UID systemctl --user disable ibus 2>/dev/null || true" || true
      clear_desktop_shortcut_conflicts "$TARGET_USER" "$TARGET_UID" "$DESKTOP"

      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"

      log "$(msg "[4/4] 환경변수 및 자동시작 설정..." "[4/4] Configuring environment variables and autostart...")"
      local o_pending="false"
      [[ "$FAMILY" == "opensuse-transactional" ]] && o_pending="true"
      if [[ "$KDE6_WAYLAND" == "true" ]]; then
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile" "$o_pending" "false"
      elif [[ "$CUTEFISH_WAYLAND" == "true" ]]; then
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "false" "$TARGET_HOME/.xprofile" "$o_pending" "false" "true"
        write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "true"
      else
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "false" "" "$o_pending" "true"
        local oprofile="$TARGET_HOME/.profile"
        [[ ! -f "$oprofile" && -f "$TARGET_HOME/.bash_profile" ]] && oprofile="$TARGET_HOME/.bash_profile"
        append_profile_env "$oprofile" "$TARGET_UID" "$TARGET_GID" "fcitx" "true"
        local oadir="$TARGET_HOME/.config/autostart"
        mkdir -p "$oadir"
        cat > "$oadir/org.fcitx.Fcitx5.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Fcitx 5
Exec=fcitx5 -d
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
        chown -R "$TARGET_UID:$TARGET_GID" "$oadir"
        if command -v systemctl >/dev/null 2>&1 && [[ -S "/run/user/$TARGET_UID/bus" ]]; then
          run_as_user_sh "$TARGET_USER" 'systemctl --user daemon-reload 2>/dev/null || true' || true
        fi
        ok "$(msg "Fcitx5 자동시작 등록 완료 (org.fcitx.Fcitx5.desktop)" "Registered Fcitx5 autostart entry (org.fcitx.Fcitx5.desktop)")"
      fi
      ;;

    void)
      log "$(msg "[1/4] fcitx5 및 한글 폰트 패키지 설치 (xbps-install)..." "[1/4] Installing fcitx5 + Korean fonts (xbps-install)...")"
      xbps-install -Sy fcitx5 fcitx5-hangul fcitx5-gtk+3 fcitx5-gtk4 fcitx5-qt5 fcitx5-qt6 fcitx5-configtool noto-fonts-cjk
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"
      append_profile_env "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx"
      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      ;;

    alpine)
      log "$(msg "[1/4] fcitx5 및 한글 폰트 패키지 설치 (apk)..." "[1/4] Installing fcitx5 + Korean fonts (apk)...")"
      alpine_install_apk_pkgs "fcitx5"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      clear_desktop_shortcut_conflicts "$TARGET_USER" "$TARGET_UID" "$DESKTOP"
      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      if [[ "$KDE6_WAYLAND" == "true" ]]; then
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"
        if ! grep -qE '^[[:space:]]*(export[[:space:]]+)?XMODIFIERS=' "$TARGET_HOME/.profile" 2>/dev/null; then
          [[ -s "$TARGET_HOME/.profile" ]] && [[ -n "$(tail -c 1 "$TARGET_HOME/.profile" 2>/dev/null | tr -d '\n')" ]] && printf '\n' >> "$TARGET_HOME/.profile"
          printf '\n# fcitx5 environment variables (XWayland)\nexport XMODIFIERS=@im=fcitx\n' >> "$TARGET_HOME/.profile"
          chown "$TARGET_UID:$TARGET_GID" "$TARGET_HOME/.profile"
        fi
      else
        write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
        append_profile_env "$TARGET_HOME/.profile" "$TARGET_UID" "$TARGET_GID" "fcitx"
        append_profile_env "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx"
      fi
      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      ;;

    solus)
      err "$(msg "Solus 공식 저장소는 fcitx5-hangul 패키지를 제공하지 않아 ibus-hangul을 사용하세요." "Solus official repositories do not ship fcitx5-hangul; use ibus-hangul.")"
      ;;

    gentoo)
      log "$(msg "[1/4] fcitx5 패키지 설치 (emerge)..." "[1/4] Installing fcitx5 (emerge)...")"
      ensure_gentoo_portage_tree
      emerge --noreplace \
        app-i18n/fcitx:5 app-i18n/fcitx-hangul:5 \
        app-i18n/fcitx-gtk:5 app-i18n/fcitx-qt:5 app-i18n/fcitx-configtool:5
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"
      append_profile_env "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx"
      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      ;;

    mandriva-family)
      log "$(msg "[1/4] fcitx5 패키지 설치 (Mandriva 계열: $MANDRIVA_PKG_MGR)..." "[1/4] Installing fcitx5 (Mandriva family: $MANDRIVA_PKG_MGR)...")"
      case "$MANDRIVA_PKG_MGR" in
        dnf)
          dnf install -y fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool ;;
        urpmi)
          if command -v urpmi.update >/dev/null 2>&1; then
            urpmi.update -a || warn "$(msg "일부 urpmi 저장소 갱신 실패 (계속 진행)" "Some urpmi media updates failed (continuing)")"
          fi
          urpmi --auto fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool ;;
        apt-get)
          apt-get update && apt-get install -y fcitx5 fcitx5-hangul fcitx5-configtool ;;
      esac
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"
      append_profile_env "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx"
      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      ;;

    alt)
      log "$(msg "[1/4] fcitx5 패키지 설치 (ALT Linux apt-rpm)..." "[1/4] Installing fcitx5 (ALT Linux apt-rpm)...")"
      apt-get update
      apt-get install -y fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      write_env_etc_and_envd "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$KDE6_WAYLAND" "$TARGET_HOME/.xprofile"
      append_profile_env "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx"
      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      ;;

    guix)
      local _guix_env_prefix=""
      if [[ "${FORCE_C_MESSAGES:-false}" == "true" ]]; then
        _guix_env_prefix="unset LC_ALL LANGUAGE; export LC_MESSAGES=C; "
      fi
      local _guix_find='GUIX_BIN=guix; [ -x "$HOME/.config/guix/current/bin/guix" ] && GUIX_BIN="$HOME/.config/guix/current/bin/guix"; '
      if ! su -s /bin/sh - "$TARGET_USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" show fcitx5-hangul >/dev/null 2>&1"; then
        log "$(msg "[1/4] 현재 Guix 채널에 fcitx5-hangul이 없어 'guix pull'로 채널을 업데이트합니다 (수 분 소요될 수 있음)..." "[1/4] fcitx5-hangul not found in current Guix channel; running 'guix pull' to update channels (this may take several minutes)...")"
        su -s /bin/sh - "$TARGET_USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" pull"
      fi
      log "$(msg "[1/4] fcitx5 패키지 설치 (guix install)..." "[1/4] Installing fcitx5 + Korean fonts (guix install)...")"
      su -s /bin/sh - "$TARGET_USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" install fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool font-google-noto-sans-cjk"
      disable_conflicting_imes "fcitx5" "$TARGET_USER" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP"
      log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
      configure_guix_multi_de_session "fcitx" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
      write_fcitx5_user_config "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      log "$(msg "[4/4] 자동시작 등록..." "[4/4] Registering autostart...")"
      write_autostart_fcitx5 "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID"
      ;;

    *)
      err "$(msg "지원되지 않는 패밀리입니다: $FAMILY" "Unsupported family: $FAMILY")"
      ;;
  esac
  fi

  # KDE Plasma / Cutefish Wayland 컴포지터 입력기 자동 설정 (IBus 제외)
  if [[ "$SELECTED_IME" != "ibus" ]]; then
    configure_kde_virtual_keyboard "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$TARGET_USER" "$DESKTOP"
    configure_cutefish_input_method "fcitx5" "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$TARGET_USER" "$SESSION_TYPE" "$DESKTOP"
    if [[ "$SELECTED_IME" == "fcitx5" ]]; then
      configure_gnome_kimpanel_extension "$FAMILY" "$TARGET_USER" "$TARGET_UID" "$TARGET_HOME" "$DESKTOP"
    fi
    if [[ "$need_reboot" != "true" && "${CUTEFISH_WAYLAND:-false}" != "true" && -S "/run/user/$TARGET_UID/bus" ]] && \
       [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]] && \
       command -v fcitx5 >/dev/null 2>&1 && ! proc_running "$TARGET_UID" "fcitx5"; then
      if command -v sudo >/dev/null 2>&1; then
        sudo -u "$TARGET_USER" \
          XDG_RUNTIME_DIR="/run/user/$TARGET_UID" \
          DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" \
          ${DISPLAY:+DISPLAY="$DISPLAY"} \
          ${WAYLAND_DISPLAY:+WAYLAND_DISPLAY="$WAYLAND_DISPLAY"} \
          fcitx5 -d >/dev/null 2>&1 || true
      else
        run_as_user_sh "$TARGET_USER" "${DISPLAY:+export DISPLAY='$DISPLAY'; }${WAYLAND_DISPLAY:+export WAYLAND_DISPLAY='$WAYLAND_DISPLAY'; }fcitx5 -d >/dev/null 2>&1 || true" || true
      fi
    fi
  fi

  # 재부팅/재로그인 후 1회성 안내 팝업 자동시작 등록
  register_first_login_guide "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$GUIDE_IS_KO" "$SELECTED_IME" "$DESKTOP"

  echo
  echo "============================================================"
  if [[ "$IS_KO" == "true" ]]; then
    echo " ${ICO_DONE} 한글 입력기 및 한글 폰트 설치 완료! ($pretty_name / $FAMILY / $SELECTED_IME)"
    if [[ "$need_reboot" == "true" ]]; then
      echo " ${ICO_WARN} 불변 OS 감지: 변경 사항 적용을 위해 반드시 재부팅하세요 (systemctl reboot)."
    else
      echo " ${ICO_ARROW} 로그아웃 후 다시 로그인(또는 재부팅)하면 적용됩니다."
    fi
    if [[ "$SELECTED_IME" == "ibus" ]]; then
      echo " ${ICO_KEY} 전환: Ctrl+Space 또는 한/영 키 | 세부 설정: ibus-setup"
    else
      if [[ "$DESKTOP" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
        echo " ${ICO_MON} KDE Plasma 가상 키보드(Fcitx 5) 자동 설정 완료 (미적용 시: 시스템 설정 → 입력 장치 → 가상 키보드 확인)"
      fi
      if [[ "${GNOME_KIMPANEL_STATUS:-}" == "enabled" ]]; then
        echo " ${ICO_MON} GNOME 상단바 확장(Input Method Panel / kimpanel@kde.org) 자동 활성화 완료 (미표시 시 확장 앱 확인)"
      elif [[ "${GNOME_KIMPANEL_STATUS:-}" == "not-available" ]]; then
        echo " ${ICO_TIP} GNOME 상단바 한/영 아이콘 표시: 확장 관리자(Extension Manager) 또는 extensions.gnome.org 에서 'Input Method Panel' (kimpanel) 설치 권장"
      fi
      echo " ${ICO_KEY} 전환: 한/영 키, Ctrl+Space"
      echo " ${ICO_TIP} 영문 키보드 사용 시: fcitx5-configtool 에서 오른쪽 Alt(Alt_R)를 전환키로 추가할 수 있습니다."
      echo "    (Firefox 메뉴바와 충돌 시: 설정 → 키보드 → 키바인딩 → 키보드 옵션에서 '오른쪽 ALT를 한/영키로 만들기' 체크)"
      echo " ${ICO_CFG} 설정: fcitx5-configtool | 진단: fcitx5-diagnose"
    fi
    if [[ "$FAMILY" == "guix" ]]; then
      echo " ${ICO_PIN} 로그인 화면(GDM) 한글 폰트는 'install.sh --gdm-fonts'로 언제든 자동 적용할 수 있습니다."
      echo " ${ICO_INFO} 선언적 설정 예시(Guix Home / config.scm): https://github.com/stream9k/korean_input/blob/main/scripts/guix/guix-declarative.scm"
    fi
    if [[ "${DESKTOP,,}" == *"fluxbox"* || -d "$TARGET_HOME/.fluxbox" ]]; then
      echo " ${ICO_INFO} Fluxbox 안내: Rofi 기반 시작 메뉴(MX Appfinder)는 런처 자체 한계로 한글 직접 조합이 지원되지 않습니다 (영문 검색 및 일반 앱 내 한글 입력은 정상 작동)."
    fi
    echo " ${ICO_LOG} 로그: $LOG_FILE"
    echo " ${ICO_SEARCH} 미작동 시: 설치 페이지(https://stream9k.github.io/korean_input/)의 3단계(설치 후 검증)를 참고하세요."
  else
    echo " ${ICO_DONE} Korean Input Method & Noto CJK Fonts Installed! ($pretty_name / $FAMILY / $SELECTED_IME)"
    if [[ "$need_reboot" == "true" ]]; then
      echo " ${ICO_WARN} Immutable OS detected: REBOOT required to apply changes (systemctl reboot)."
    else
      echo " ${ICO_ARROW} Please log out and log back in (or reboot) to activate."
    fi
    if [[ "$SELECTED_IME" == "ibus" ]]; then
      echo " ${ICO_KEY} Toggle: Ctrl+Space or Hangul key | Config: ibus-setup"
    else
      if [[ "$DESKTOP" =~ [Kk][Dd][Ee]|[Pp][Ll][Aa][Ss][Mm][Aa] ]]; then
        echo " ${ICO_MON} KDE Plasma Virtual Keyboard (Fcitx 5) auto-configured (if inactive, check System Settings -> Input Devices -> Virtual Keyboard)"
      fi
      if [[ "${GNOME_KIMPANEL_STATUS:-}" == "enabled" ]]; then
        echo " ${ICO_MON} GNOME top-bar extension (Input Method Panel / kimpanel@kde.org) auto-enabled (if missing, check the Extensions app)"
      elif [[ "${GNOME_KIMPANEL_STATUS:-}" == "not-available" ]]; then
        echo " ${ICO_TIP} GNOME top-bar IME indicator: install 'Input Method Panel' (kimpanel) via Extension Manager or extensions.gnome.org"
      fi
      echo " ${ICO_KEY} Toggle keys: Hangul key, Ctrl+Space"
      echo " ${ICO_TIP} US Keyboard tip: You can bind Right Alt (Alt_R) in 'fcitx5-configtool' -> Global Options."
      echo " ${ICO_CFG} Config: fcitx5-configtool | Diagnose: fcitx5-diagnose"
    fi
    if [[ "$FAMILY" == "guix" ]]; then
      echo " ${ICO_PIN} For GDM login screen Korean fonts, you can run 'install.sh --gdm-fonts' anytime."
      echo " ${ICO_INFO} Declarative config example (Guix Home / config.scm): https://github.com/stream9k/korean_input/blob/main/scripts/guix/guix-declarative.scm"
    fi
    if [[ "${DESKTOP,,}" == *"fluxbox"* || -d "$TARGET_HOME/.fluxbox" ]]; then
      echo " ${ICO_INFO} Fluxbox Note: Rofi-based start menus (MX Appfinder) do not support direct CJK composition (English search and normal apps work fine)."
    fi
    echo " ${ICO_LOG} Log: $LOG_FILE"
    echo " ${ICO_SEARCH} Troubleshooting: If Korean input doesn't work, refer to Step 3 (Post-Install Verification) at https://stream9k.github.io/korean_input/"
  fi
  echo "============================================================"
}

main "$@"
