#!/usr/bin/env sh
# Alpine Linux / Chimera / Nura Alpine Desktop (Xfce / GNOME / KDE / MATE / Sway / LXQt) - 한글 입력기(fcitx5-hangul) 자동 설치
# 실행 (일반 사용자 + doas): wget -qO- https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/alpine/alpine-desktop.sh | doas sh
# 실행 (이미 su root 상태):  wget -qO- https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/alpine/alpine-desktop.sh | sh

set -eu

SCRIPT_VERSION="2.0.4"
LOG_FILE="/var/log/install-hangul-alpine-desktop.log"

LOG_ENABLED=false
AUTO_YES=false
GNOME_KIMPANEL_STATUS=""
LANG_OVERRIDE=""
for _pf_arg in "$@"; do
  case "$_pf_arg" in
    -y|--yes) AUTO_YES=true ;;
    --lang=ko) LANG_OVERRIDE="ko" ;;
    --lang=en) LANG_OVERRIDE="en" ;;
  esac
done

LOCALE_IS_KO=false
case "${LC_ALL:-${LANG:-}}" in
  ko*) LOCALE_IS_KO=true ;;
esac

if [ "$LANG_OVERRIDE" = "ko" ]; then
  IS_KO=true
  GUIDE_IS_KO=true
elif [ "$LANG_OVERRIDE" = "en" ]; then
  IS_KO=false
  GUIDE_IS_KO=false
else
  GUIDE_IS_KO="$LOCALE_IS_KO"
  IS_KO="$LOCALE_IS_KO"
  if [ "$IS_KO" = "true" ] && [ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]; then
    if [ "${TERM:-}" = "linux" ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
      IS_KO=false
    elif command -v fc-list >/dev/null 2>&1 && ! fc-list :lang=ko family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; then
      IS_KO=false
    fi
  fi
fi

if [ "$IS_KO" = "false" ]; then
  case "${LC_ALL:-}:${LANG:-}:${LC_MESSAGES:-}:${LANGUAGE:-}:$LANG_OVERRIDE" in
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

USE_EMOJI=true
if [ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]; then
  if [ "${TERM:-}" = "linux" ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    USE_EMOJI=false
  elif command -v fc-list >/dev/null 2>&1; then
    if ! fc-list ':charset=1f50d' family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}'; then
      USE_EMOJI=false
    fi
  elif [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    USE_EMOJI=false
  fi
fi

if [ "$USE_EMOJI" = "true" ]; then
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

msg() {
  if [ "$IS_KO" = "true" ]; then
    printf '%s\n' "$1"
  else
    printf '%s\n' "${2:-$1}"
  fi
}

log() {
  _pf_line="[$(date '+%F %T')] $*"
  if [ "$LOG_ENABLED" = "true" ]; then
    echo "$_pf_line" | tee -a "$LOG_FILE"
  else
    echo "$_pf_line"
  fi
}
err() {
  _pf_line="[$(date '+%F %T')] ${ICO_ERR} $*"
  if [ "$LOG_ENABLED" = "true" ]; then
    echo "$_pf_line" | tee -a "$LOG_FILE" >&2
  else
    echo "$_pf_line" >&2
  fi
  exit 1
}
warn() { log "${ICO_WARN} $*"; }
ok() { log "${ICO_OK} $*"; }
info() { log "${ICO_INFO} $*"; }

detect_os_pretty() {
  if [ -f /etc/os-release ]; then
    (
      . /etc/os-release
      echo "${PRETTY_NAME:-${NAME:-Unknown Linux}}"
    )
  else
    echo "Unknown Linux"
  fi
}

run_as_user_sh() {
  _rau_u="$1"
  _rau_cmd="$2"
  _rau_home=$(awk -F: -v u="$_rau_u" '$1==u {print $6}' /etc/passwd 2>/dev/null || echo "")
  [ -z "$_rau_home" ] && command -v getent >/dev/null 2>&1 && _rau_home=$(getent passwd "$_rau_u" 2>/dev/null | cut -d: -f6 || echo "")
  _rau_uid=$(id -u "$_rau_u" 2>/dev/null || echo "")
  if command -v runuser >/dev/null 2>&1; then
    if [ -n "$_rau_uid" ] && [ -S "/run/user/$_rau_uid/bus" ]; then
      runuser -u "$_rau_u" -- env "HOME=${_rau_home:-/tmp}" "USER=$_rau_u" "LOGNAME=$_rau_u" \
        "XDG_RUNTIME_DIR=/run/user/$_rau_uid" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$_rau_uid/bus" \
        /bin/sh -c "$_rau_cmd" </dev/null
    elif [ -n "$_rau_uid" ] && [ -d "/run/user/$_rau_uid" ]; then
      runuser -u "$_rau_u" -- env "HOME=${_rau_home:-/tmp}" "USER=$_rau_u" "LOGNAME=$_rau_u" \
        "XDG_RUNTIME_DIR=/run/user/$_rau_uid" /bin/sh -c "$_rau_cmd" </dev/null
    else
      runuser -u "$_rau_u" -- env "HOME=${_rau_home:-/tmp}" "USER=$_rau_u" "LOGNAME=$_rau_u" \
        /bin/sh -c "$_rau_cmd" </dev/null
    fi
  else
    _rau_pre=""
    [ -n "$_rau_uid" ] && [ -d "/run/user/$_rau_uid" ] && _rau_pre="export XDG_RUNTIME_DIR='/run/user/$_rau_uid'; "
    [ -n "$_rau_uid" ] && [ -S "/run/user/$_rau_uid/bus" ] && _rau_pre="${_rau_pre}export DBUS_SESSION_BUS_ADDRESS='unix:path=/run/user/$_rau_uid/bus'; "
    su -s /bin/sh -c "${_rau_pre}${_rau_cmd}" "$_rau_u" </dev/null
  fi
}

run_user_gsettings() {
  _rug_u="$1"
  _rug_uid="$2"
  _rug_home="$3"
  shift 3
  command -v gsettings >/dev/null 2>&1 || return 1
  _rug_sub="${1:-}"
  if [ -z "$_rug_uid" ] || [ ! -S "/run/user/$_rug_uid/bus" ]; then
    if [ "$_rug_sub" = "set" ] || [ "$_rug_sub" = "reset" ]; then
      if command -v dbus-run-session >/dev/null 2>&1; then
        set -- dbus-run-session -- gsettings "$@"
      else
        set -- gsettings "$@"
      fi
    else
      set -- gsettings "$@"
    fi
  else
    set -- gsettings "$@"
  fi
  if [ -n "$_rug_uid" ] && [ -S "/run/user/$_rug_uid/bus" ]; then
    set -- "XDG_RUNTIME_DIR=/run/user/$_rug_uid" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$_rug_uid/bus" "$@"
  elif [ -n "$_rug_uid" ] && [ -d "/run/user/$_rug_uid" ]; then
    set -- "XDG_RUNTIME_DIR=/run/user/$_rug_uid" "$@"
  fi
  set -- env "HOME=${_rug_home:-/tmp}" "USER=$_rug_u" "LOGNAME=$_rug_u" "$@"
  if command -v runuser >/dev/null 2>&1; then
    runuser -u "$_rug_u" -- "$@" </dev/null
  elif command -v sudo >/dev/null 2>&1; then
    sudo -u "$_rug_u" "$@" </dev/null
  else
    _rug_q=""
    for _rug_arg in "$@"; do
      _rug_esc=$(printf '%s' "$_rug_arg" | sed "s/'/'\\\\''/g")
      _rug_q="${_rug_q} '${_rug_esc}'"
    done
    su -s /bin/sh -c "$_rug_q" "$_rug_u" </dev/null
  fi
}

_proc_matches_uid() {
  _pm_uid="$1"
  _pm_proc="$2"
  _pm_len=$(printf '%s' "$_pm_proc" | wc -c)
  for _pm_dir in /proc/[0-9]*; do
    [ -r "$_pm_dir/status" ] || continue
    _pm_puid=$(awk '/^Uid:/ {print $2; exit}' "$_pm_dir/status" 2>/dev/null || true)
    [ "$_pm_puid" = "$_pm_uid" ] || continue
    _pm_pid="${_pm_dir#/proc/}"
    if [ "$_pm_len" -gt 15 ]; then
      _pm_cmd=$(tr '\0' ' ' < "$_pm_dir/cmdline" 2>/dev/null || true)
      if printf '%s\n' "$_pm_cmd" | grep -qE "(^|/)${_pm_proc}([[:space:]]|$)"; then
        echo "$_pm_pid"
      fi
    else
      _pm_name=$(awk '/^Name:/ {print $2; exit}' "$_pm_dir/status" 2>/dev/null || true)
      [ "$_pm_name" = "$_pm_proc" ] && echo "$_pm_pid"
    fi
  done
}

proc_running() {
  _pr_uid="$1"
  _pr_proc="$2"
  if command -v pgrep >/dev/null 2>&1 && pgrep -V >/dev/null 2>&1; then
    _pr_len=$(printf '%s' "$_pr_proc" | wc -c)
    if [ "$_pr_len" -gt 15 ]; then
      pgrep -u "$_pr_uid" -f "(^|/)${_pr_proc}([[:space:]]|$)" >/dev/null 2>&1
    else
      pgrep -u "$_pr_uid" -x "$_pr_proc" >/dev/null 2>&1
    fi
  else
    [ -n "$(_proc_matches_uid "$_pr_uid" "$_pr_proc")" ]
  fi
}

proc_kill() {
  _pk_uid="$1"
  _pk_proc="$2"
  _pk_sig="${3:-}"
  if command -v pkill >/dev/null 2>&1 && pkill -V >/dev/null 2>&1; then
    _pk_len=$(printf '%s' "$_pk_proc" | wc -c)
    if [ "$_pk_len" -gt 15 ]; then
      if [ -n "$_pk_sig" ]; then
        pkill "$_pk_sig" -u "$_pk_uid" -f "(^|/)${_pk_proc}([[:space:]]|$)" 2>/dev/null || true
      else
        pkill -u "$_pk_uid" -f "(^|/)${_pk_proc}([[:space:]]|$)" 2>/dev/null || true
      fi
    else
      if [ -n "$_pk_sig" ]; then
        pkill "$_pk_sig" -u "$_pk_uid" -x "$_pk_proc" 2>/dev/null || true
      else
        pkill -u "$_pk_uid" -x "$_pk_proc" 2>/dev/null || true
      fi
    fi
  else
    for _pk_pid in $(_proc_matches_uid "$_pk_uid" "$_pk_proc"); do
      if [ -n "$_pk_sig" ]; then
        kill "$_pk_sig" "$_pk_pid" 2>/dev/null || true
      else
        kill "$_pk_pid" 2>/dev/null || true
      fi
    done
  fi
}

detect_desktop() {
  _pf_u="$1"
  _pf_d="${XDG_CURRENT_DESKTOP:-}"
  [ -n "$_pf_d" ] && { echo "$_pf_d"; return; }
  _pf_uid=$(id -u "$_pf_u" 2>/dev/null || echo "")
  if [ -n "$_pf_uid" ] && [ -S "/run/user/$_pf_uid/bus" ] && command -v systemctl >/dev/null 2>&1; then
    _pf_env=$(run_as_user_sh "$_pf_u" 'systemctl --user show-environment 2>/dev/null' || true)
    _pf_d=$(printf '%s\n' "$_pf_env" | sed -n 's/^XDG_CURRENT_DESKTOP=//p' | head -n 1 || true)
    [ -n "$_pf_d" ] && { echo "$_pf_d"; return; }
    _pf_d=$(printf '%s\n' "$_pf_env" | sed -n 's/^DESKTOP_SESSION=//p' | head -n 1 || true)
    [ -n "$_pf_d" ] && { echo "$_pf_d"; return; }
  fi
  if command -v loginctl >/dev/null 2>&1; then
    for _pf_sid in $(loginctl list-sessions --no-legend 2>/dev/null | awk -v u="$_pf_u" '$3==u {print $1}' || true); do
      _pf_d=$(loginctl show-session "$_pf_sid" -p Desktop --value 2>/dev/null || true)
      [ -n "$_pf_d" ] && { echo "$_pf_d"; return; }
    done
  fi
  _pf_d=$(run_as_user_sh "$_pf_u" 'printf "%s\n" "${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-}}"' 2>/dev/null | head -n 1 || true)
  [ -n "$_pf_d" ] && { echo "$_pf_d"; return; }
  if [ -n "$_pf_uid" ]; then
    if proc_running "$_pf_uid" "plasmashell"; then echo "KDE"; return; fi
    if proc_running "$_pf_uid" "gnome-shell"; then echo "GNOME"; return; fi
    if proc_running "$_pf_uid" "xfce4-session"; then echo "XFCE"; return; fi
    if proc_running "$_pf_uid" "mate-session"; then echo "MATE"; return; fi
    if proc_running "$_pf_uid" "lxqt-session"; then echo "LXQt"; return; fi
    for _pf_wm in openbox bspwm i3 sway Hyprland icewm fluxbox jwm; do
      if proc_running "$_pf_uid" "$_pf_wm"; then
        echo "$_pf_wm"; return
      fi
    done
  fi
  echo "unknown"
}

detect_session_type() {
  _pf_u="$1"
  _pf_uid="$2"
  _pf_st="${XDG_SESSION_TYPE:-}"
  if [ -n "$_pf_st" ] && [ "$_pf_st" != "unspecified" ] && [ "$_pf_st" != "tty" ]; then
    echo "$_pf_st"; return
  fi
  if command -v loginctl >/dev/null 2>&1; then
    for _pf_sid in $(loginctl list-sessions --no-legend 2>/dev/null | awk -v u="$_pf_u" '$3==u {print $1}' || true); do
      _pf_st=$(loginctl show-session "$_pf_sid" -p Type --value 2>/dev/null || true)
      if [ "$_pf_st" = "wayland" ] || [ "$_pf_st" = "x11" ] || [ "$_pf_st" = "mir" ]; then
        echo "$_pf_st"; return
      fi
    done
  fi
  if ls "/run/user/$_pf_uid"/wayland-* >/dev/null 2>&1 || [ -n "${WAYLAND_DISPLAY:-}" ]; then
    echo "wayland"; return
  fi
  if [ -n "$_pf_uid" ] && { proc_running "$_pf_uid" "kwin_wayland" || proc_running "$_pf_uid" "sway" || proc_running "$_pf_uid" "Hyprland"; }; then
    echo "wayland"; return
  fi
  if [ -n "${DISPLAY:-}" ] || ls /tmp/.X11-unix/X* >/dev/null 2>&1; then
    echo "x11"; return
  fi
  echo "unknown"
}

detect_existing_ime() {
  _pf_uid="$1"
  _pf_desk="${2:-}"
  _pf_gnome=false
  case "$_pf_desk" in
    *[Gg][Nn][Oo][Mm][Ee]*) _pf_gnome=true ;;
  esac
  _pf_found=""
  _pf_sep=""
  for _pf_im in fcitx5 fcitx ibus-daemon kime; do
    _pf_running=false
    if proc_running "$_pf_uid" "$_pf_im"; then
      _pf_running=true
    fi
    if command -v "$_pf_im" >/dev/null 2>&1 || [ "$_pf_running" = "true" ]; then
      if [ "$_pf_im" = "ibus-daemon" ] && [ "$_pf_running" = "true" ] && [ "$_pf_gnome" = "true" ]; then
        if proc_running "$_pf_uid" "ibus-engine-hangul"; then
          _pf_st=$(msg "실행 중 · GNOME 기본 내장, ibus-hangul 활성" "running - GNOME built-in, ibus-hangul active")
        else
          _pf_st=$(msg "실행 중 · GNOME 기본 내장" "running - GNOME built-in")
        fi
        _pf_found="${_pf_found}${_pf_sep}${_pf_im} ($_pf_st)"
      elif [ "$_pf_running" = "true" ]; then
        _pf_st=$(msg "실행 중" "running")
        _pf_found="${_pf_found}${_pf_sep}${_pf_im} ($_pf_st)"
      else
        _pf_st=$(msg "설치됨" "installed")
        _pf_found="${_pf_found}${_pf_sep}${_pf_im} ($_pf_st)"
      fi
      _pf_sep=", "
    fi
  done
  if [ -z "$_pf_found" ]; then
    msg "감지된 입력기 없음" "none detected"
  else
    echo "$_pf_found"
  fi
}

has_conflicting_ime() {
  _hc_target="$1"
  _hc_existing="$2"
  case "$_hc_target" in
    fcitx5)
      case "$_hc_existing" in
        *ibus-daemon*|*kime*|*"fcitx ("*) return 0 ;;
      esac
      ;;
    ibus)
      case "$_hc_existing" in
        *fcitx5*|*"fcitx ("*|*kime*) return 0 ;;
      esac
      ;;
    kime)
      case "$_hc_existing" in
        *fcitx5*|*"fcitx ("*|*ibus-daemon*) return 0 ;;
      esac
      ;;
  esac
  return 1
}

append_conflict_ime_warn() {
  _cw_target="$1"
  _cw_existing="$2"
  _cw_base="${3:-}"
  _cw_desk="${4:-}"
  _cw_w=""
  if has_conflicting_ime "$_cw_target" "$_cw_existing"; then
    _cw_w=$(msg       " ${ICO_WARN} 참고: 기존 입력기(${_cw_existing})가 감지되었습니다. 기존 입력기가 새 입력기와 충돌할 수 있으므로 기존 입력기 설정(자동시작·서비스·환경변수)을 자동으로 비활성화하겠습니다."       " ${ICO_WARN} Note: Existing IME (${_cw_existing}) detected. Conflicting IME settings (autostart, user services, environment variables) will be automatically disabled.")
    if [ "$_cw_target" != "ibus" ]; then
      case "$_cw_desk" in
        *[Gg][Nn][Oo][Mm][Ee]*)
          case "$_cw_existing" in
            *ibus-daemon*)
              _cw_gn=$(msg                 " ${ICO_INFO} GNOME 안내: ibus-daemon 자체는 GNOME Shell 기본 기능(이모지·화상키보드·Wayland 입력) 유지를 위해 종료·차단하지 않으며, ibus-hangul 입력 소스·엔진·환경변수·단축키 충돌만 비활성화합니다."                 " ${ICO_INFO} GNOME Note: ibus-daemon itself is kept running for GNOME Shell stability (emoji, OSK, Wayland input); only the ibus-hangul input source, engine, environment variables, and shortcut conflicts will be disabled.")
              _cw_w="${_cw_w}\n${_cw_gn}"
              if [ "$_cw_target" = "fcitx5" ]; then
                _cw_gt=$(msg                   " ${ICO_TIP} GNOME 경량 대안: 기본 내장 ibus-daemon을 그대로 활용해 Qt 의존성 없이 가볍게 설치하려면 아래 확인 프롬프트에서 'ibus'를 입력하세요."                   " ${ICO_TIP} GNOME Lightweight Option: To reuse GNOME's built-in ibus-daemon without extra Qt dependencies, type 'ibus' at the prompt below.")
                _cw_w="${_cw_w}\n${_cw_gt}"
              fi
              ;;
          esac
          ;;
      esac
    fi
  fi
  if [ -n "$_cw_base" ] && [ -n "$_cw_w" ]; then
    printf '%s\n%s' "$_cw_base" "$_cw_w"
  elif [ -n "$_cw_base" ]; then
    printf '%s' "$_cw_base"
  else
    printf '%s' "$_cw_w"
  fi
}

disable_conflicting_imes() {
  _dc_target="$1"
  _dc_user="$2"
  _dc_home="$3"
  _dc_uid="$4"
  _dc_desk="$5"
  _dc_gid=$(id -g "$_dc_user" 2>/dev/null || echo "$_dc_uid")
  _dc_changed=false
  _dc_autostart_changed=false
  _dc_gnome=false
  case "$_dc_desk" in
    *[Gg][Nn][Oo][Mm][Ee]*) _dc_gnome=true ;;
  esac

  _dc_adir="$_dc_home/.config/autostart"
  _dc_adir_dis="$_dc_home/.config/autostart-disabled"
  _dc_edir="$_dc_home/.config/environment.d"
  _dc_edir_dis="$_dc_home/.config/environment.d-disabled"
  _dc_tdesks=""
  _dc_svcs=""
  _dc_procs=""
  _dc_desks=""
  _dc_econfs=""
  _dc_im_re=""
  _dc_kwin_re=""
  _dc_cmd_re=""

  case "$_dc_target" in
    fcitx5)
      _dc_tdesks="org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5.desktop fcitx5-autostart.desktop"
      _dc_svcs="ibus kime kime-daemon fcitx"
      _dc_procs="fcitx kime kime-daemon kime-indicator kime-wayland kime-xim"
      [ "$_dc_gnome" != "true" ] && _dc_procs="$_dc_procs ibus-daemon"
      _dc_desks="ibus.desktop ibus-daemon.desktop kime.desktop fcitx.desktop fcitx-autostart.desktop"
      [ "$_dc_gnome" != "true" ] && _dc_desks="$_dc_desks ibus-autostart.desktop"
      _dc_econfs="ibus.conf kime.conf fcitx.conf"
      _dc_im_re="(ibus|kime)"
      _dc_kwin_re="(ibus|kime)"
      _dc_cmd_re="(kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart|fcitx)"
      [ "$_dc_gnome" != "true" ] && _dc_cmd_re="(ibus-daemon|kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart|fcitx)"
      ;;
    ibus)
      _dc_tdesks="ibus.desktop ibus-daemon.desktop ibus-autostart.desktop org.freedesktop.IBus.Panel.Wayland.Gtk3.desktop"
      _dc_svcs="fcitx5 fcitx kime kime-daemon"
      _dc_procs="fcitx5 fcitx5-wayland-launcher fcitx kime kime-daemon kime-indicator kime-wayland kime-xim"
      _dc_desks="fcitx5.desktop org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5-autostart.desktop fcitx.desktop fcitx-autostart.desktop kime.desktop"
      _dc_econfs="fcitx5.conf fcitx.conf kime.conf"
      _dc_im_re="(fcitx5|fcitx|kime)"
      _dc_kwin_re="(fcitx|kime)"
      _dc_cmd_re="(fcitx5|fcitx5-wayland-launcher|fcitx|kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart)"
      ;;
    kime)
      _dc_tdesks="kime.desktop"
      _dc_svcs="fcitx5 fcitx ibus"
      _dc_procs="fcitx5 fcitx5-wayland-launcher fcitx"
      [ "$_dc_gnome" != "true" ] && _dc_procs="$_dc_procs ibus-daemon"
      _dc_desks="fcitx5.desktop org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5-autostart.desktop fcitx.desktop fcitx-autostart.desktop ibus.desktop ibus-daemon.desktop"
      [ "$_dc_gnome" != "true" ] && _dc_desks="$_dc_desks ibus-autostart.desktop"
      _dc_econfs="fcitx5.conf fcitx.conf ibus.conf"
      _dc_im_re="(fcitx5|fcitx|ibus)"
      _dc_kwin_re="(fcitx|ibus)"
      _dc_cmd_re="(fcitx5|fcitx5-wayland-launcher|fcitx)"
      [ "$_dc_gnome" != "true" ] && _dc_cmd_re="(ibus-daemon|fcitx5|fcitx5-wayland-launcher|fcitx)"
      ;;
    *)
      return 0
      ;;
  esac

  for _dc_td in $_dc_tdesks; do
    if [ -f "$_dc_adir/$_dc_td" ] && grep -q '^Hidden=true$' "$_dc_adir/$_dc_td" 2>/dev/null; then
      rm -f "$_dc_adir/$_dc_td"
      _dc_autostart_changed=true
    fi
    if [ -f "$_dc_adir/${_dc_td}.disabled" ]; then
      mkdir -p "$_dc_adir_dis"
      mv -f "$_dc_adir/${_dc_td}.disabled" "$_dc_adir_dis/$_dc_td"
      chown "$_dc_uid:$_dc_gid" "$_dc_adir_dis" "$_dc_adir_dis/$_dc_td" 2>/dev/null || true
      _dc_autostart_changed=true
      _dc_changed=true
    fi
  done

  if command -v systemctl >/dev/null 2>&1; then
    for _dc_s in $_dc_svcs; do
      if [ -S "/run/user/$_dc_uid/bus" ] && command -v sudo >/dev/null 2>&1; then
        _dc_bus="unix:path=/run/user/$_dc_uid/bus"
        if sudo -u "$_dc_user" XDG_RUNTIME_DIR="/run/user/$_dc_uid" DBUS_SESSION_BUS_ADDRESS="$_dc_bus" \
             systemctl --user is-enabled "$_dc_s" >/dev/null 2>&1 || \
           sudo -u "$_dc_user" XDG_RUNTIME_DIR="/run/user/$_dc_uid" DBUS_SESSION_BUS_ADDRESS="$_dc_bus" \
             systemctl --user is-active "$_dc_s" >/dev/null 2>&1; then
          sudo -u "$_dc_user" XDG_RUNTIME_DIR="/run/user/$_dc_uid" DBUS_SESSION_BUS_ADDRESS="$_dc_bus" \
            systemctl --user disable --now "$_dc_s" 2>/dev/null || true
          _dc_changed=true
        fi
      else
        if run_as_user_sh "$_dc_user" "systemctl --user is-enabled $_dc_s >/dev/null 2>&1" 2>/dev/null; then
          run_as_user_sh "$_dc_user" "systemctl --user disable $_dc_s 2>/dev/null || true" || true
          _dc_changed=true
        fi
      fi
    done
  fi

  for _dc_p in $_dc_procs; do
    if proc_running "$_dc_uid" "$_dc_p"; then
      proc_kill "$_dc_uid" "$_dc_p"
      _dc_changed=true
    fi
  done

  for _dc_d in $_dc_desks; do
    if [ -f "$_dc_adir/${_dc_d}.disabled" ]; then
      mkdir -p "$_dc_adir_dis"
      mv -f "$_dc_adir/${_dc_d}.disabled" "$_dc_adir_dis/$_dc_d"
      chown "$_dc_uid:$_dc_gid" "$_dc_adir_dis" "$_dc_adir_dis/$_dc_d" 2>/dev/null || true
      _dc_autostart_changed=true
      _dc_changed=true
    fi
    if [ -f "/etc/xdg/autostart/$_dc_d" ]; then
      if [ ! -f "$_dc_adir/$_dc_d" ] || ! grep -q '^Hidden=true$' "$_dc_adir/$_dc_d" 2>/dev/null; then
        mkdir -p "$_dc_adir"
        cat > "$_dc_adir/$_dc_d" <<'EOF'
[Desktop Entry]
Type=Application
Name=Disabled IME
Hidden=true
X-GNOME-Autostart-enabled=false
EOF
        chown "$_dc_uid:$_dc_gid" "$_dc_adir" "$_dc_adir/$_dc_d" 2>/dev/null || true
        _dc_autostart_changed=true
        _dc_changed=true
      fi
    elif [ -f "$_dc_adir/$_dc_d" ]; then
      mkdir -p "$_dc_adir_dis"
      mv -f "$_dc_adir/$_dc_d" "$_dc_adir_dis/$_dc_d"
      chown "$_dc_uid:$_dc_gid" "$_dc_adir_dis" "$_dc_adir_dis/$_dc_d" 2>/dev/null || true
      _dc_autostart_changed=true
      _dc_changed=true
    fi
  done
  if [ "$_dc_autostart_changed" = "true" ] && command -v systemctl >/dev/null 2>&1 && [ -S "/run/user/$_dc_uid/bus" ]; then
    run_as_user_sh "$_dc_user" 'systemctl --user daemon-reload 2>/dev/null || true' || true
  fi

  for _dc_ec in $_dc_econfs; do
    if [ -f "$_dc_edir/${_dc_ec}.disabled" ]; then
      mkdir -p "$_dc_edir_dis"
      mv -f "$_dc_edir/${_dc_ec}.disabled" "$_dc_edir_dis/$_dc_ec"
      chown "$_dc_uid:$_dc_gid" "$_dc_edir_dis" "$_dc_edir_dis/$_dc_ec" 2>/dev/null || true
      _dc_changed=true
    fi
    if [ -f "$_dc_edir/$_dc_ec" ]; then
      mkdir -p "$_dc_edir_dis"
      mv -f "$_dc_edir/$_dc_ec" "$_dc_edir_dis/$_dc_ec"
      chown "$_dc_uid:$_dc_gid" "$_dc_edir_dis" "$_dc_edir_dis/$_dc_ec" 2>/dev/null || true
      _dc_changed=true
    fi
  done

  if [ -f "$_dc_home/.xim" ] && grep -q '^# korean_input: managed xim' "$_dc_home/.xim" 2>/dev/null && \
     ! grep -qE "^# korean_input: managed xim \(${_dc_target}\)$" "$_dc_home/.xim" 2>/dev/null; then
    rm -f "$_dc_home/.xim"
    _dc_changed=true
  fi

  _dc_env_re="^[[:space:]]*(export[[:space:]]+)?((GTK|QT|SDL|GLFW)_IM_MODULE=['\"]?${_dc_im_re}['\"]?|INPUT_METHOD=['\"]?${_dc_im_re}['\"]?|QT_IM_MODULES=('[^']*${_dc_im_re}[^']*'|\"[^\"]*${_dc_im_re}[^\"]*\"|[^[:space:]'\";]*${_dc_im_re}[^[:space:]'\";]*)|XMODIFIERS=['\"]?@im=${_dc_im_re}['\"]?)[[:space:]]*(#.*)?$"
  _dc_etc_env_re="^[[:space:]]*(export[[:space:]]+)?((GTK|QT|SDL|GLFW)_IM_MODULE=['\"]?${_dc_im_re}['\"]?|INPUT_METHOD=['\"]?${_dc_im_re}['\"]?|QT_IM_MODULES=('[^']*${_dc_im_re}[^']*'|\"[^\"]*${_dc_im_re}[^\"]*\"|[^[:space:]'\"]*${_dc_im_re}[^[:space:]'\"]*)|XMODIFIERS=['\"]?@im=${_dc_im_re}['\"]?)[[:space:]]*(#.*)?$"
  _dc_cmd_re_grep="^[[:space:]]*((/usr(/local)?/bin/)?${_dc_cmd_re})([[:space:]]+(-[A-Za-z0-9_=-]+|>/dev/null|2>/dev/null|2>&1|&>/dev/null))*([[:space:]]*&)?[[:space:]]*(#.*)?$"
  for _dc_ef in /etc/environment "$_dc_home/.xsessionrc" "$_dc_home/.xprofile" "$_dc_home/.bash_profile" "$_dc_home/.zprofile" "$_dc_home/.profile" "$_dc_home/.xim" "$_dc_home/.config/openbox/autostart" "$_dc_home/.desktop-session/startup" "$_dc_home/.icewm/startup" "$_dc_home/.fluxbox/startup"; do
    if [ -f "$_dc_ef" ] && [ -w "$_dc_ef" ]; then
      if [ "$_dc_ef" = "/etc/environment" ]; then
        if grep -qE "$_dc_etc_env_re" "$_dc_ef" 2>/dev/null; then
          grep -Ev "$_dc_etc_env_re" "$_dc_ef" > "${_dc_ef}.tmp" || true
          cat "${_dc_ef}.tmp" > "$_dc_ef"
          rm -f "${_dc_ef}.tmp"
          _dc_changed=true
        fi
      elif grep -qE "$_dc_env_re" "$_dc_ef" 2>/dev/null || grep -qE "$_dc_cmd_re_grep" "$_dc_ef" 2>/dev/null; then
        _dc_chk="sh"
        _dc_valid=false
        case "$_dc_ef" in
          */.bash_profile) command -v bash >/dev/null 2>&1 && _dc_chk="bash" ;;
          */.zprofile) command -v zsh >/dev/null 2>&1 && _dc_chk="zsh" ;;
        esac
        "$_dc_chk" -n "$_dc_ef" >/dev/null 2>&1 && _dc_valid=true
        if awk -v im_re="$_dc_im_re" -v cmd_re="$_dc_cmd_re" '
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
        ' "$_dc_ef" > "${_dc_ef}.tmp"; then
          if [ "$_dc_valid" = "true" ] && ! "$_dc_chk" -n "${_dc_ef}.tmp" >/dev/null 2>&1; then
            rm -f "${_dc_ef}.tmp"
            warn "$(msg "셸 구문 검증 실패로 $_dc_ef 자동 수정을 건너뜁니다 (수동 확인 필요)" "Skipping auto-edit of $_dc_ef due to shell syntax check failure (manual check needed)")"
          else
            cat "${_dc_ef}.tmp" > "$_dc_ef"
            rm -f "${_dc_ef}.tmp"
            chown "$_dc_uid:$_dc_gid" "$_dc_ef" 2>/dev/null || true
            _dc_changed=true
          fi
        else
          rm -f "${_dc_ef}.tmp"
        fi
      fi
    fi
  done

  _dc_kwin="$_dc_home/.config/kwinrc"
  if [ -f "$_dc_kwin" ] && grep -qE '^InputMethod(\[\$e\])?=.*'"${_dc_kwin_re}" "$_dc_kwin" 2>/dev/null; then
    if command -v kwriteconfig6 >/dev/null 2>&1; then
      kwriteconfig6 --file "$_dc_kwin" --group Wayland --key InputMethod --delete 2>/dev/null || true
    elif command -v kwriteconfig5 >/dev/null 2>&1; then
      kwriteconfig5 --file "$_dc_kwin" --group Wayland --key InputMethod --delete 2>/dev/null || true
    else
      awk '
        BEGIN { in_wayland=0 }
        /^\[Wayland\]$/ { in_wayland=1; print; next }
        /^\[/ { in_wayland=0; print; next }
        in_wayland && /^InputMethod(\[\$e\])?=/ { next }
        { print }
      ' "$_dc_kwin" > "${_dc_kwin}.tmp" && cat "${_dc_kwin}.tmp" > "$_dc_kwin" && rm -f "${_dc_kwin}.tmp"
    fi
    chown "$_dc_uid:$_dc_gid" "$_dc_kwin" 2>/dev/null || true
    _dc_changed=true
  fi

  _dc_dbus_dir="$_dc_home/.local/share/dbus-1/services"
  if [ "$_dc_target" = "ibus" ]; then
    for _dc_ds in org.freedesktop.IBus.service org.freedesktop.portal.IBus.service; do
      if [ -f "$_dc_dbus_dir/$_dc_ds" ] && grep -q '^# korean_input: disabled' "$_dc_dbus_dir/$_dc_ds" 2>/dev/null; then
        rm -f "$_dc_dbus_dir/$_dc_ds"
        _dc_changed=true
      fi
    done
  elif [ "$_dc_gnome" != "true" ]; then
    mkdir -p "$_dc_dbus_dir"
    for _dc_ds in org.freedesktop.IBus.service org.freedesktop.portal.IBus.service; do
      if [ ! -f "$_dc_dbus_dir/$_dc_ds" ]; then
        _dc_dn="${_dc_ds%.service}"
        cat > "$_dc_dbus_dir/$_dc_ds" <<EOF
# korean_input: disabled (다른 한글 입력기와 충돌 방지 / prevent conflict with the selected IME)
[D-BUS Service]
Name=$_dc_dn
Exec=/bin/false
EOF
        _dc_changed=true
      fi
    done
    chown -R "$_dc_uid:$_dc_gid" "$_dc_home/.local/share/dbus-1" 2>/dev/null || true
  fi

  if [ "$_dc_target" != "ibus" ]; then
    if [ "$_dc_gnome" != "true" ]; then
      for _dc_hp in ibus-engine-hangul ibus-engine-simple ibus-ui-gtk3 ibus-x11 ibus-portal ibus-extension-gtk3 ibus-dconf ibus-memconf; do
        proc_kill "$_dc_uid" "$_dc_hp"
      done
    else
      if command -v gsettings >/dev/null 2>&1; then
        _dc_cur_src=$(run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" get org.gnome.desktop.input-sources sources 2>/dev/null || true)
        if printf '%s\n' "$_dc_cur_src" | grep -qE "\('ibus',[[:space:]]*'hangul'\)"; then
          _dc_new_src=$(printf '%s\n' "$_dc_cur_src" | sed -E \
            -e "s/,[[:space:]]*\('ibus',[[:space:]]*'hangul'\)//g" \
            -e "s/\('ibus',[[:space:]]*'hangul'\)[[:space:]]*,[[:space:]]*//g" \
            -e "s/\('ibus',[[:space:]]*'hangul'\)//g")
          printf '%s\n' "$_dc_new_src" | grep -q "'" || _dc_new_src="[('xkb', 'us')]"
          run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" set org.gnome.desktop.input-sources sources "$_dc_new_src" 2>/dev/null || true
          _dc_changed=true
        fi

        _dc_cur_pre=$(run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" get org.freedesktop.ibus.general preload-engines 2>/dev/null || true)
        if printf '%s\n' "$_dc_cur_pre" | grep -q "'hangul'"; then
          _dc_new_pre=$(printf '%s\n' "$_dc_cur_pre" | sed -E \
            -e "s/,[[:space:]]*'hangul'//g" \
            -e "s/'hangul'[[:space:]]*,[[:space:]]*//g" \
            -e "s/'hangul'//g")
          printf '%s\n' "$_dc_new_pre" | grep -q "'" || _dc_new_pre="[]"
          run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" set org.freedesktop.ibus.general preload-engines "$_dc_new_pre" 2>/dev/null || true
          _dc_changed=true
        fi

        _dc_cur_trig=$(run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" get org.freedesktop.ibus.general.hotkey triggers 2>/dev/null || true)
        if printf '%s\n' "$_dc_cur_trig" | grep -qE "(Hangul|space)"; then
          run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" set org.freedesktop.ibus.general.hotkey triggers "[]" 2>/dev/null || true
          _dc_changed=true
        fi

        _dc_cur_gtk=$(run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" get org.gnome.desktop.interface gtk-im-module 2>/dev/null || true)
        if [ "$_dc_cur_gtk" = "'ibus'" ]; then
          run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" reset org.gnome.desktop.interface gtk-im-module 2>/dev/null || true
          _dc_changed=true
        fi

        for _dc_kb in switch-input-source switch-input-source-backward; do
          _dc_cur_kb=$(run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" get org.gnome.desktop.wm.keybindings "$_dc_kb" 2>/dev/null || true)
          if [ -n "$_dc_cur_kb" ] && [ "$_dc_cur_kb" != "@as []" ] && [ "$_dc_cur_kb" != "[]" ]; then
            run_user_gsettings "$_dc_user" "$_dc_uid" "$_dc_home" set org.gnome.desktop.wm.keybindings "$_dc_kb" "[]" 2>/dev/null || true
            _dc_changed=true
          fi
        done
      fi

      if proc_running "$_dc_uid" "ibus-engine-hangul"; then
        proc_kill "$_dc_uid" "ibus-engine-hangul"
        _dc_changed=true
      fi
    fi
  fi
  sleep 1
  _dc_surv=""
  for _dc_hp in $_dc_procs; do
    if proc_running "$_dc_uid" "$_dc_hp"; then
      proc_kill "$_dc_uid" "$_dc_hp" "-9"
      _dc_surv="$_dc_surv $_dc_hp"
    fi
  done
  if [ "$_dc_target" != "ibus" ] && [ "$_dc_gnome" = "true" ] && proc_running "$_dc_uid" "ibus-engine-hangul"; then
    proc_kill "$_dc_uid" "ibus-engine-hangul" "-9"
    _dc_surv="$_dc_surv ibus-engine-hangul"
  fi
  if [ -n "$_dc_surv" ]; then
    warn "$(msg "종료되지 않아 강제 종료한 입력기 프로세스:$_dc_surv" "Force-killed unresponsive IME processes:$_dc_surv")"
    _dc_changed=true
  fi

  if [ "$_dc_target" != "ibus" ] && [ "$_dc_gnome" = "true" ]; then
    if proc_running "$_dc_uid" "ibus-daemon" || command -v ibus-daemon >/dev/null 2>&1; then
      info "$(msg "GNOME 환경에서는 셸 안정성을 위해 ibus-daemon은 유지하고, ibus-hangul 입력 소스·엔진·환경변수·단축키 충돌만 비활성화했습니다." "On GNOME, ibus-daemon is kept running for shell stability; only ibus-hangul input source, engine, env vars, and shortcut conflicts were disabled.")"
    fi
  fi

  if [ "$_dc_changed" = "true" ]; then
    ok "$(msg "기존 충돌 입력기 설정 자동 비활성화 완료 (대상: $_dc_target)" "Disabled conflicting IME settings (target: $_dc_target)")"
  fi
}

fcitx5_overwrite_note() {
  if [ -f "$1/.config/fcitx5/profile" ] || [ -f "$1/.config/fcitx5/config" ]; then
    msg " (기존 파일 덮어쓰기)" " (will overwrite existing)"
  else
    msg " (신규 생성)" " (new)"
  fi
}

is_readable_tty_fd() {
  _rt_fd="$1"
  _rt_k=""
  _rt_v=""
  _rt_flags=""
  [ -t "$_rt_fd" ] || return 1
  if [ -r "/proc/self/fdinfo/$_rt_fd" ]; then
    while read -r _rt_k _rt_v _; do
      if [ "$_rt_k" = "flags:" ]; then
        _rt_flags="$_rt_v"
        break
      fi
    done < "/proc/self/fdinfo/$_rt_fd"
    case "$_rt_flags" in
      *[!0-7]*|"") return 1 ;;
      *[0246]) return 0 ;;
    esac
  fi
  return 1
}

resolve_confirm_tty() {
  _CONFIRM_TTY_MODE=""
  if ( : </dev/tty ) 2>/dev/null; then
    _CONFIRM_TTY_MODE="devtty"
    return 0
  fi
  if [ -t 0 ]; then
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
  _rt_t1=""
  _rt_t2=""
  _rt_tpath=""
  if [ -t 1 ]; then
    exec 9<&1
    _rt_t1=$(readlink /proc/self/fd/9 2>/dev/null || tty <&9 2>/dev/null || true)
    exec 9<&-
    case "$_rt_t1" in
      /*) [ -c "$_rt_t1" ] || _rt_t1="" ;;
      *) _rt_t1="" ;;
    esac
  fi
  if [ -t 2 ]; then
    exec 9<&2
    _rt_t2=$(readlink /proc/self/fd/9 2>/dev/null || tty <&9 2>/dev/null || true)
    exec 9<&-
    case "$_rt_t2" in
      /*) [ -c "$_rt_t2" ] || _rt_t2="" ;;
      *) _rt_t2="" ;;
    esac
  fi
  if [ -n "$_rt_t1" ] && [ "$_rt_t1" = "$_rt_t2" ]; then
    _rt_tpath="$_rt_t1"
  elif [ ! -r /proc/self/fdinfo/1 ] && [ -n "$_rt_t1" ]; then
    _rt_tpath="$_rt_t1"
  elif [ ! -r /proc/self/fdinfo/2 ] && [ -n "$_rt_t2" ]; then
    _rt_tpath="$_rt_t2"
  fi
  if [ -n "$_rt_tpath" ] && ( : <"$_rt_tpath" ) 2>/dev/null; then
    _CONFIRM_TTY_MODE="path:$_rt_tpath"
    return 0
  fi
  return 1
}

confirm_before_changes() {
  _pf_title="$1"
  _pf_os="$2"
  _pf_user="$3"
  _pf_uid="$4"
  _pf_home="$5"
  _pf_desktop="$6"
  _pf_session="$7"
  _pf_ime="$8"
  _pf_pkg="$9"
  shift 9
  _pf_cfg="$1"
  _pf_warn="${2:-}"

  echo
  echo "============================================================"
  echo " $(msg "${ICO_SEARCH} 설치 전 시스템 조사 및 변경 예정 내역" "${ICO_SEARCH} Pre-flight System Inspection & Planned Changes")"
  echo "============================================================"
  echo " ${ICO_BULLET} $(msg "대상 스크립트 " "Target Script ") : $_pf_title (v$SCRIPT_VERSION)"
  echo " ${ICO_BULLET} $(msg "감지된 OS     " "Detected OS   ") : $_pf_os"
  echo " ${ICO_BULLET} $(msg "대상 사용자   " "Target User   ") : $_pf_user (UID=$_pf_uid, HOME=$_pf_home)"
  echo " ${ICO_BULLET} $(msg "데스크톱/세션 " "Desktop/Session") : $_pf_desktop / $_pf_session"
  echo " ${ICO_BULLET} $(msg "기존 입력기   " "Existing IME  ") : $_pf_ime"
  echo "------------------------------------------------------------"
  echo " $(msg "${ICO_PKG} 패키지 변경 예정:" "${ICO_PKG} Package Changes:")"
  printf "%b\n" "$_pf_pkg"
  echo " $(msg "${ICO_CFG} 설정·파일 변경 예정:" "${ICO_CFG} Config & File Changes:")"
  printf "%b\n" "$_pf_cfg"
  echo " ${ICO_BULLET} $(msg "설치 로그 파일" "Install Log   ") : $LOG_FILE"
  if [ -n "$_pf_warn" ]; then
    echo "------------------------------------------------------------"
    printf "%b\n" "$_pf_warn"
  fi
  echo "============================================================"
  echo " $(msg "${ICO_WARN} 경고: 계속 진행하면 위 패키지와 시스템/사용자 설정이 실제로 변경됩니다." "${ICO_WARN} Warning: Proceeding will install/modify system packages and configuration files listed above.")"

  if [ "$AUTO_YES" = "true" ]; then
    echo " $(msg "${ICO_INFO} --yes (-y) 옵션이 지정되어 확인 절차를 건너뛰고 진행합니다." "${ICO_INFO} --yes (-y) flag detected; proceeding without interactive prompt.")"
    echo
    return 0
  fi

  _CONFIRM_TTY_MODE=""
  if ! resolve_confirm_tty; then
    echo " $(msg "${ICO_ERR} 대화형 터미널(/dev/tty)이 없어 사용자 확인을 받을 수 없습니다." "${ICO_ERR} No interactive terminal (/dev/tty) available for confirmation.")" >&2
    echo "    $(msg "대화형 터미널에서 실행하거나, 파이프 실행 시 '| sudo sh -s -- --yes' (로컬 실행 시 '--yes' / '-y') 옵션을 전달하세요." "Run in an interactive terminal, or pass '| sudo sh -s -- --yes' when piped (or '--yes' / '-y' locally).")" >&2
    exit 1
  fi

  _pf_reply=""
  _pf_prompt=$(msg " 이대로 설치를 진행하시겠습니까? [y/N]: " " Proceed with installation? [y/N]: ")
  case "$_CONFIRM_TTY_MODE" in
    devtty)
      if [ -t 1 ]; then
        printf "%s" "$_pf_prompt"
      elif ( : >/dev/tty ) 2>/dev/null; then
        printf "%s" "$_pf_prompt" >/dev/tty
      else
        printf "%s" "$_pf_prompt" >&2
      fi
      IFS= read -r _pf_reply </dev/tty || _pf_reply=""
      ;;
    fd0)
      printf "%s" "$_pf_prompt"
      IFS= read -r _pf_reply || _pf_reply=""
      ;;
    fd1)
      printf "%s" "$_pf_prompt"
      IFS= read -r _pf_reply <&1 || _pf_reply=""
      ;;
    fd2)
      printf "%s" "$_pf_prompt" >&2
      IFS= read -r _pf_reply <&2 || _pf_reply=""
      ;;
    path:*)
      _pf_tty_path="${_CONFIRM_TTY_MODE#path:}"
      if [ -t 1 ]; then
        printf "%s" "$_pf_prompt"
      elif [ -t 2 ]; then
        printf "%s" "$_pf_prompt" >&2
      else
        printf "%s" "$_pf_prompt" >"$_pf_tty_path"
      fi
      IFS= read -r _pf_reply <"$_pf_tty_path" || _pf_reply=""
      ;;
  esac
  case "$_pf_reply" in
    y|Y|yes|YES)
      echo
      return 0
      ;;
    *)
      echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
      exit 0
      ;;
  esac
}

SELECTED_IME="fcitx5"
for _al_arg in "$@"; do
  case "$_al_arg" in
    --ibus|--ime=ibus) SELECTED_IME="ibus" ;;
    --fcitx5|--ime=fcitx5) SELECTED_IME="fcitx5" ;;
    --ime=*) err "$(msg "지원하지 않는 --ime 값입니다: ${_al_arg#--ime=} (fcitx5 또는 ibus만 지원)" "Unsupported --ime value: ${_al_arg#--ime=} (only fcitx5 or ibus is supported)")" ;;
  esac
done

require_root() { [ "$(id -u)" -eq 0 ] || err "$(msg "root 권한 필요: doas sh $0 (또는 su root 후 sh $0)" "Root privileges required: doas sh $0 (or su root then sh $0)")"; }

detect_user() {
  u="${SUDO_USER:-}"
  [ -n "$u" ] && [ "$u" != "root" ] && { echo "$u"; return; }
  u="${DOAS_USER:-}"
  [ -n "$u" ] && [ "$u" != "root" ] && { echo "$u"; return; }
  u=$(logname 2>/dev/null || true)
  [ -n "$u" ] && [ "$u" != "root" ] && { echo "$u"; return; }
  u=$(who 2>/dev/null | awk '{print $1}' | head -n 1 || true)
  [ -n "$u" ] && [ "$u" != "root" ] && { echo "$u"; return; }
  case "$PWD" in
    /home/*)
      u=$(printf '%s' "$PWD" | awk -F/ 'NF>=3 && $2=="home" {print $3}')
      if [ -n "$u" ] && [ "$u" != "root" ] && awk -F: -v u="$u" '$1==u && $3>=1000 && $3<65534 {found=1} END{exit !found}' /etc/passwd 2>/dev/null; then
        echo "$u"; return
      fi
      ;;
  esac
  u=$(awk -F: '$3>=1000 && $3<65534 && $1!="nobody" && $7 !~ /(nologin|false)$/ {print $1; exit}' /etc/passwd 2>/dev/null || true)
  [ -n "$u" ] && [ "$u" != "root" ] && { echo "$u"; return; }
  err "$(msg "대상 사용자 탐지 실패 (SUDO_USER=<사용자명> sh $0 로 실행하세요)" "Failed to detect target user (run with SUDO_USER=<username> sh $0)")"
}

alpine_is_kde() {
  _ak_home="$1"
  _ak_desk="${2:-}"
  case "$_ak_desk" in
    *[Kk][Dd][Ee]*|*[Pp][Ll][Aa][Ss][Mm][Aa]*) echo "true"; return ;;
  esac
  case "${XDG_CURRENT_DESKTOP:-}" in
    *[Kk][Dd][Ee]*|*[Pp][Ll][Aa][Ss][Mm][Aa]*) echo "true"; return ;;
  esac
  if [ -z "$_ak_desk" ] || [ "$_ak_desk" = "unknown" ]; then
    if command -v plasmashell >/dev/null 2>&1 ||        command -v kwin_wayland >/dev/null 2>&1 ||        command -v kwriteconfig6 >/dev/null 2>&1 ||        command -v kwriteconfig5 >/dev/null 2>&1 ||        [ -f "$_ak_home/.config/kwinrc" ]; then
      echo "true"; return
    fi
  fi
  echo "false"
}

alpine_is_kde6_wayland() {
  _ak_will="$1"
  _ak_st="$2"
  [ "$_ak_will" = "true" ] || { echo "false"; return; }
  [ "$_ak_st" = "wayland" ] || { echo "false"; return; }
  if command -v kwriteconfig6 >/dev/null 2>&1 || command -v qdbus6 >/dev/null 2>&1; then
    echo "true"; return
  fi
  if command -v plasmashell >/dev/null 2>&1 && plasmashell --version 2>/dev/null | grep -qE '(^|[[:space:]])6\.'; then
    echo "true"; return
  fi
  echo "false"
}

alpine_append_env_lines() {
  _ae_file="$1"
  _ae_uid="$2"
  _ae_gid="$3"
  _ae_im="$4"
  _ae_mode="${5:-full}"
  _ae_dir=$(dirname "$_ae_file")
  [ -d "$_ae_dir" ] || mkdir -p "$_ae_dir"
  if [ "$_ae_mode" = "xmodifiers" ]; then
    if ! grep -qE '^[[:space:]]*(export[[:space:]]+)?XMODIFIERS=' "$_ae_file" 2>/dev/null; then
      if [ -s "$_ae_file" ] && [ -n "$(tail -c 1 "$_ae_file" 2>/dev/null | tr -d '\n')" ]; then
        printf '\n' >> "$_ae_file"
      fi
      if [ "$_ae_file" = "/etc/environment" ]; then
        printf '\n# %s environment variables (XWayland)\nXMODIFIERS=@im=%s\n' "$_ae_im" "$_ae_im" >> "$_ae_file"
      else
        printf '\n# %s environment variables (XWayland)\nexport XMODIFIERS=@im=%s\n' "$_ae_im" "$_ae_im" >> "$_ae_file"
      fi
    fi
  else
    if ! grep -q "GTK_IM_MODULE=$_ae_im" "$_ae_file" 2>/dev/null; then
      if [ -s "$_ae_file" ] && [ -n "$(tail -c 1 "$_ae_file" 2>/dev/null | tr -d '\n')" ]; then
        printf '\n' >> "$_ae_file"
      fi
      if [ "$_ae_file" = "/etc/environment" ]; then
        printf '\n# %s 환경변수\nGTK_IM_MODULE=%s\nQT_IM_MODULE=%s\nXMODIFIERS=@im=%s\n' "$_ae_im" "$_ae_im" "$_ae_im" "$_ae_im" >> "$_ae_file"
      else
        printf '\n# %s 환경변수\nexport GTK_IM_MODULE=%s\nexport QT_IM_MODULE=%s\nexport XMODIFIERS=@im=%s\n' "$_ae_im" "$_ae_im" "$_ae_im" "$_ae_im" >> "$_ae_file"
      fi
    fi
  fi
  if [ "$_ae_file" != "/etc/environment" ]; then
    chown "$_ae_uid:$_ae_gid" "$_ae_file" 2>/dev/null || true
  fi
}

alpine_install_apk_pkgs() {
  _ai_ime="$1"
  apk update
  _ai_core="fcitx5"
  [ "$_ai_ime" = "ibus" ] && _ai_core="ibus"
  if ! apk search -x "$_ai_core" 2>/dev/null | grep -q .; then
    err "$(msg "Alpine 'community' 저장소에서 $_ai_core 패키지를 찾지 못했습니다. /etc/apk/repositories 에서 community 저장소 주석을 해제한 뒤 다시 실행하세요." "Package '$_ai_core' not found in Alpine 'community' repository. Uncomment the community repo in /etc/apk/repositories and try again.")"
  fi
  _ai_pkgs=""
  if [ "$_ai_ime" = "ibus" ]; then
    _ai_pkgs="ibus ibus-hangul"
    for _ai_cand in ibus-gtk3 ibus-gtk4 ibus-qt; do
      if apk search -x "$_ai_cand" 2>/dev/null | grep -q .; then
        _ai_pkgs="$_ai_pkgs $_ai_cand"
      fi
    done
  else
    _ai_pkgs="fcitx5 fcitx5-hangul fcitx5-configtool"
    for _ai_cand in fcitx5-gtk fcitx5-gtk2 fcitx5-gtk3 fcitx5-gtk4 fcitx5-qt fcitx5-qt-qt5 fcitx5-qt-qt6; do
      if apk search -x "$_ai_cand" 2>/dev/null | grep -q .; then
        _ai_pkgs="$_ai_pkgs $_ai_cand"
      fi
    done
  fi
  for _ai_cand in font-noto-cjk fonts-noto-cjk-ttf fonts-noto-cjk; do
    if apk search -x "$_ai_cand" 2>/dev/null | grep -q .; then
      _ai_pkgs="$_ai_pkgs $_ai_cand"
      break
    fi
  done
  # shellcheck disable=SC2086
  apk add $_ai_pkgs
}

alpine_clear_shortcut_conflicts() {
  _ac_u="$1"
  _ac_uid="$2"
  _ac_home="$3"
  _ac_desk="${4:-}"
  command -v gsettings >/dev/null 2>&1 || return 0
  case "$_ac_desk" in
    *[Cc][Ii][Nn][Nn][Aa][Mm][Oo][Nn]*)
      run_user_gsettings "$_ac_u" "$_ac_uid" "$_ac_home" set org.cinnamon.desktop.keybindings.wm switch-input-source "[]" 2>/dev/null || true
      run_user_gsettings "$_ac_u" "$_ac_uid" "$_ac_home" set org.cinnamon.desktop.keybindings.wm switch-input-source-backward "[]" 2>/dev/null || true
      run_user_gsettings "$_ac_u" "$_ac_uid" "$_ac_home" set org.gnome.desktop.wm.keybindings switch-input-source "[]" 2>/dev/null || true
      run_user_gsettings "$_ac_u" "$_ac_uid" "$_ac_home" set org.gnome.desktop.wm.keybindings switch-input-source-backward "[]" 2>/dev/null || true
      ok "$(msg "데스크톱 단축키 충돌 해제 완료 ($_ac_desk)" "Cleared desktop shortcut conflicts ($_ac_desk)")"
      ;;
    *[Gg][Nn][Oo][Mm][Ee]*|*[Bb][Uu][Dd][Gg][Ii][Ee]*|*[Uu][Nn][Ii][Tt][Yy]*|*[Pp][Aa][Nn][Tt][Hh][Ee][Oo][Nn]*|*[Cc][Oo][Ss][Mm][Ii][Cc]*)
      run_user_gsettings "$_ac_u" "$_ac_uid" "$_ac_home" set org.gnome.desktop.wm.keybindings switch-input-source "[]" 2>/dev/null || true
      run_user_gsettings "$_ac_u" "$_ac_uid" "$_ac_home" set org.gnome.desktop.wm.keybindings switch-input-source-backward "[]" 2>/dev/null || true
      ok "$(msg "데스크톱 단축키 충돌 해제 완료 ($_ac_desk)" "Cleared desktop shortcut conflicts ($_ac_desk)")"
      ;;
  esac
}

alpine_configure_kde_vk() {
  _kv_home="$1"
  _kv_uid="$2"
  _kv_gid="$3"
  _kv_user="$4"
  _kv_desk="${5:-}"
  _kv_is=$(alpine_is_kde "$_kv_home" "$_kv_desk")
  [ "$_kv_is" = "true" ] || return 0

  _kv_desk_file="/usr/share/applications/org.fcitx.Fcitx5.desktop"
  if [ -f /usr/share/applications/fcitx5-wayland-launcher.desktop ]; then
    _kv_desk_file="/usr/share/applications/fcitx5-wayland-launcher.desktop"
  fi
  _kv_kwinrc="$_kv_home/.config/kwinrc"
  mkdir -p "$_kv_home/.config"
  if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file "$_kv_kwinrc" --group Wayland --key InputMethod "$_kv_desk_file" 2>/dev/null || true
  elif command -v kwriteconfig5 >/dev/null 2>&1; then
    kwriteconfig5 --file "$_kv_kwinrc" --group Wayland --key InputMethod "$_kv_desk_file" 2>/dev/null || true
  elif [ -f "$_kv_kwinrc" ]; then
    awk -v im="$_kv_desk_file" '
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
    ' "$_kv_kwinrc" > "${_kv_kwinrc}.tmp" && mv "${_kv_kwinrc}.tmp" "$_kv_kwinrc"
  else
    printf '[Wayland]\nInputMethod=%s\n' "$_kv_desk_file" > "$_kv_kwinrc"
  fi
  chown "$_kv_uid:$_kv_gid" "$_kv_home/.config" "$_kv_kwinrc" 2>/dev/null || true

  if [ -S "/run/user/$_kv_uid/bus" ]; then
    _kv_qdbus=""
    if command -v qdbus6 >/dev/null 2>&1; then _kv_qdbus="qdbus6"
    elif command -v qdbus >/dev/null 2>&1; then _kv_qdbus="qdbus"
    fi
    if [ -n "$_kv_qdbus" ]; then
      run_as_user_sh "$_kv_user" "$_kv_qdbus org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true" || true
    fi
  fi
  ok "$(msg "KDE Plasma 가상 키보드(Fcitx 5) 자동 설정 완료 ($_kv_desk_file)" "Configured KDE Plasma Virtual Keyboard (Fcitx 5) ($_kv_desk_file)")"
}

alpine_register_wm_ime() {
  _wm_home="$1"
  _wm_uid="$2"
  _wm_gid="$3"
  _wm_desk="${4:-}"
  _wm_ime="${5:-fcitx5}"
  _wm_proc="fcitx5"
  _wm_cmd="fcitx5 -d"
  _wm_label="Fcitx5"
  if [ "$_wm_ime" = "ibus" ]; then
    _wm_proc="ibus-daemon"
    _wm_cmd="ibus-daemon -drxR"
    _wm_label="IBus"
  fi
  _wm_guard="^[[:space:]]*(exec(-once)?[[:space:]]*(=[[:space:]]*)?(--no-startup-id[[:space:]]+)?|(/usr(/local)?/bin/)?)${_wm_proc}([[:space:]]|$)"
  _wm_sh="# Korean input method (${_wm_proc})
if command -v ${_wm_proc} >/dev/null 2>&1 && ! pgrep -x ${_wm_proc} >/dev/null 2>&1; then
  ${_wm_cmd} &
fi"

  _ensure_wm_ime_sh() {
    _ew_wm="$1" _ew_rel="$2" _ew_src="$3" _ew_line="$4" _ew_exec="${5:-false}" _ew_before="${6:-}" _ew_allow="${7:-true}"
    _ew_p="$_wm_home/$_ew_rel"
    _ew_d=$(dirname "$_ew_p")
    _ew_dl=$(printf '%s' "$_wm_desk" | tr '[:upper:]' '[:lower:]')
    if [ -n "$_ew_wm" ]; then
      case "$_ew_dl" in
        *"$_ew_wm"*) ;;
        *) [ -f "$_ew_p" ] || return 1 ;;
      esac
    fi
    if [ "$_ew_allow" = "false" ] && [ ! -f "$_ew_p" ]; then
      [ -n "$_ew_src" ] && [ -f "$_ew_src" ] || return 1
    fi
    mkdir -p "$_ew_d"
    if [ ! -f "$_ew_p" ]; then
      if [ -n "$_ew_src" ] && [ -f "$_ew_src" ]; then
        cp "$_ew_src" "$_ew_p"
      elif [ "$_ew_exec" = "true" ]; then
        printf '#!/bin/sh\n' > "$_ew_p"
      else
        touch "$_ew_p"
      fi
    fi
    if ! grep -qE "$_wm_guard" "$_ew_p" 2>/dev/null; then
      if [ -n "$_ew_before" ]; then
        _WM_SNIPPET="$_ew_line" awk -v re="$_ew_before" '
          !inserted && $0 ~ re { print ""; print ENVIRON["_WM_SNIPPET"]; print ""; inserted=1 }
          { print }
          END { if (!inserted) { print ""; print ENVIRON["_WM_SNIPPET"] } }
        ' "$_ew_p" > "${_ew_p}.tmp" && mv "${_ew_p}.tmp" "$_ew_p"
      else
        printf '\n%s\n' "$_ew_line" >> "$_ew_p"
      fi
    fi
    [ "$_ew_exec" = "true" ] && chmod +x "$_ew_p"
    chown -R "$_wm_uid:$_wm_gid" "$_ew_d" 2>/dev/null || true
    return 0
  }

  _ensure_wm_ime_sh "openbox" ".config/openbox/autostart" "/etc/xdg/openbox/autostart" "$_wm_sh" "false" && ok "$(msg "Openbox autostart에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in Openbox autostart")" || true
  _ensure_wm_ime_sh "bspwm" ".config/bspwm/bspwmrc" "/usr/share/doc/bspwm/examples/bspwmrc" "$_wm_sh" "true" && ok "$(msg "bspwmrc에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in bspwmrc")" || true
  _ensure_wm_ime_sh "sway" ".config/sway/config" "/etc/sway/config" "# Korean input method (${_wm_proc})
exec ${_wm_cmd}" "false" && ok "$(msg "Sway config에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in Sway config")" || true
  _ensure_wm_ime_sh "i3" ".config/i3/config" "/etc/i3/config" "# Korean input method (${_wm_proc})
exec --no-startup-id ${_wm_cmd}" "false" && ok "$(msg "i3 config에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in i3 config")" || true
  _ensure_wm_ime_sh "hyprland" ".config/hypr/hyprland.conf" "" "# Korean input method (${_wm_proc})
exec-once = ${_wm_cmd}" "false" && ok "$(msg "Hyprland config에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in Hyprland config")" || true
  _ew_has_ds=false
  if [ -d "$_wm_home/.desktop-session" ] || [ -f /etc/desktop-session/startup ] || [ -x /usr/local/bin/desktop-session ]; then
    _ew_has_ds=true
    _ensure_wm_ime_sh "" ".desktop-session/startup" "/etc/desktop-session/startup" "$_wm_sh" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true" && ok "$(msg "desktop-session startup에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in desktop-session startup")" || true
  fi
  if [ "$_ew_has_ds" != "true" ] || [ -f "$_wm_home/.icewm/startup" ]; then
    _ensure_wm_ime_sh "icewm" ".icewm/startup" "/etc/X11/icewm/startup" "$_wm_sh" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true" && ok "$(msg "IceWM startup에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in IceWM startup")" || true
  fi
  if [ "$_ew_has_ds" != "true" ] || [ -f "$_wm_home/.fluxbox/startup" ]; then
    _ensure_wm_ime_sh "fluxbox" ".fluxbox/startup" "/etc/X11/fluxbox/fluxbox-startup" "$_wm_sh" "true" '^[ \t]*exec[ \t]+.*fluxbox([ \t]|$)' "false" && ok "$(msg "Fluxbox startup에 $_wm_label 자동시작 등록 완료" "Registered $_wm_label autostart in Fluxbox startup")" || true
  fi
  _fb_need=false
  case "$_wm_desk" in
    *[Ff][Ll][Uu][Xx][Bb][Oo][Xx]*) _fb_need=true ;;
  esac
  if [ "$_fb_need" = "true" ] || [ -d "$_wm_home/.fluxbox" ]; then
    _fb_font=""
    if command -v fc-list >/dev/null 2>&1 && fc-list : family 2>/dev/null | grep -qx 'Noto Sans CJK KR'; then
      _fb_font="Noto Sans CJK KR"
    elif command -v fc-match >/dev/null 2>&1; then
      _fb_font=$(fc-match -f '%{family}\n' ':lang=ko' 2>/dev/null | head -n 1 | cut -d',' -f1 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    fi
    [ -z "$_fb_font" ] && _fb_font="Noto Sans CJK KR"
    _fb_overlay="$_wm_home/.fluxbox/overlay"
    mkdir -p "$_wm_home/.fluxbox"
    if ! grep -q '^! korean_input: fluxbox CJK font' "$_fb_overlay" 2>/dev/null; then
      if [ -s "$_fb_overlay" ] && [ -n "$(tail -c 1 "$_fb_overlay" 2>/dev/null | tr -d '\n')" ]; then
        printf '\n' >> "$_fb_overlay"
      fi
      cat >> "$_fb_overlay" <<EOF
! korean_input: fluxbox CJK font
window.font: ${_fb_font}-10
menu.title.font: ${_fb_font}-10:bold
menu.frame.font: ${_fb_font}-10
toolbar.font: ${_fb_font}-10
toolbar.clock.font: ${_fb_font}-10
toolbar.workspace.font: ${_fb_font}-10
toolbar.iconbar.focused.font: ${_fb_font}-10:bold
toolbar.iconbar.unfocused.font: ${_fb_font}-10
EOF
      chown "$_wm_uid:$_wm_gid" "$_wm_home/.fluxbox" "$_fb_overlay" 2>/dev/null || true
      ok "$(msg "Fluxbox 창 제목줄·메뉴 한글 폰트 설정 완료 (~/.fluxbox/overlay: $_fb_font)" "Configured Korean font in Fluxbox overlay (~/.fluxbox/overlay: $_fb_font)")"
    fi
    if [ -f "$_wm_home/.fluxbox/init" ] && ! grep -q '^session\.styleOverlay:' "$_wm_home/.fluxbox/init" 2>/dev/null; then
      if [ -s "$_wm_home/.fluxbox/init" ] && [ -n "$(tail -c 1 "$_wm_home/.fluxbox/init" 2>/dev/null | tr -d '\n')" ]; then
        printf '\n' >> "$_wm_home/.fluxbox/init"
      fi
      printf 'session.styleOverlay: ~/.fluxbox/overlay\n' >> "$_wm_home/.fluxbox/init"
      chown "$_wm_uid:$_wm_gid" "$_wm_home/.fluxbox/init" 2>/dev/null || true
    fi
  fi
}

confirm_alpine_changes() {
  _ca_title="$1"
  _ca_os="$2"
  _ca_user="$3"
  _ca_uid="$4"
  _ca_home="$5"
  _ca_desktop="$6"
  _ca_session="$7"
  _ca_ime="$8"

  while true; do
    _ca_ow=$(fcitx5_overwrite_note "$_ca_home")
    _ca_ime_label=""
    _ca_pkg=""
    _ca_cfg=""
    _ca_warn=""
    if [ "$SELECTED_IME" = "ibus" ]; then
      LOG_FILE="/var/log/install-ibus-alpine-desktop.log"
      _ca_ime_label=$(msg "ibus-hangul (사용자 선택 · fcitx5 변경 가능)" "ibus-hangul (selected - switchable to fcitx5)")
      _ca_pkg=$(msg         "   - apk update && apk add: ibus, ibus-hangul, font-noto-cjk\n     (+ 사용 가능한 ibus-gtk3/gtk4/qt)"         "   - apk update && apk add: ibus, ibus-hangul, font-noto-cjk\n     (+ available ibus-gtk3/gtk4/qt)")
      _ca_cfg=$(msg         "   - ibus write-cache 및 GNOME/ibus 입력 소스('hangul')/preload-engines 등록(gsettings)\n   - /etc/environment, $_ca_home/.config/environment.d/ibus.conf, $_ca_home/.profile, $_ca_home/.xprofile\n   - 비-GNOME 데스크톱 시 $_ca_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;) 및 Sway/WM 설정\n   - 첫 로그인 1회 안내 등록"         "   - ibus write-cache and register GNOME/ibus input source ('hangul') / preload-engines (gsettings)\n   - /etc/environment, $_ca_home/.config/environment.d/ibus.conf, $_ca_home/.profile, $_ca_home/.xprofile\n   - Non-GNOME desktop: $_ca_home/.config/autostart/ibus-daemon.desktop (NotShowIn=GNOME;) & Sway/WM config\n   - One-shot first-login guide")
      _ca_warn=$(append_conflict_ime_warn "ibus" "$_ca_ime" "" "$_ca_desktop")
      _ca_kde=$(alpine_is_kde "$_ca_home" "$_ca_desktop")
      if [ "$_ca_kde" = "true" ] && [ "$_ca_session" = "wayland" ]; then
        _ca_kw=$(msg           " ${ICO_WARN} 참고: KDE Plasma Wayland 환경에서는 IBus보다 Fcitx 5가 더 안정적으로 권장됩니다."           " ${ICO_WARN} Note: On KDE Plasma Wayland, Fcitx 5 is generally recommended over IBus.")
        _ca_warn="${_ca_warn:+${_ca_warn}\n}${_ca_kw}"
      fi
    else
      LOG_FILE="/var/log/install-hangul-alpine-desktop.log"
      _ca_ime_label=$(msg "fcitx5-hangul (권장 · ibus 변경 가능)" "fcitx5-hangul (recommended - switchable to ibus)")
      _ca_pkg=$(msg         "   - apk update && apk add: fcitx5, fcitx5-hangul, fcitx5-configtool, font-noto-cjk\n     (+ 사용 가능한 fcitx5-gtk/gtk3/gtk4, fcitx5-qt/qt5/qt6)"         "   - apk update && apk add: fcitx5, fcitx5-hangul, fcitx5-configtool, font-noto-cjk\n     (+ available fcitx5-gtk/gtk3/gtk4, fcitx5-qt/qt5/qt6)")
      _ca_cfg=$(msg         "   - /etc/environment, $_ca_home/.config/environment.d/fcitx5.conf, $_ca_home/.profile, $_ca_home/.xprofile\n   - $_ca_home/.config/fcitx5/{profile,config}$_ca_ow\n   - $_ca_home/.config/autostart/fcitx5.desktop, Sway/WM 및 KDE 가상 키보드(해당 시), 첫 로그인 1회 안내 등록"         "   - /etc/environment, $_ca_home/.config/environment.d/fcitx5.conf, $_ca_home/.profile, $_ca_home/.xprofile\n   - $_ca_home/.config/fcitx5/{profile,config}$_ca_ow\n   - $_ca_home/.config/autostart/fcitx5.desktop, Sway/WM & KDE Virtual Keyboard (if applicable), one-shot guide")
      if [ -f "$_ca_home/.config/fcitx5/profile" ] || [ -f "$_ca_home/.config/fcitx5/config" ]; then
        _ca_warn=$(msg           " ${ICO_WARN} 참고: 기존 Fcitx5 설정 파일($_ca_home/.config/fcitx5/profile, config)이 덮어써집니다."           " ${ICO_WARN} Note: Existing Fcitx5 config ($_ca_home/.config/fcitx5/profile, config) will be overwritten.")
      fi
      _ca_warn=$(append_conflict_ime_warn "fcitx5" "$_ca_ime" "$_ca_warn" "$_ca_desktop")
    fi

    echo
    echo "============================================================"
    echo " $(msg "${ICO_SEARCH} 설치 전 시스템 조사 및 변경 예정 내역" "${ICO_SEARCH} Pre-flight System Inspection & Planned Changes")"
    echo "============================================================"
    echo " ${ICO_BULLET} $(msg "대상 스크립트 " "Target Script ") : $_ca_title (v$SCRIPT_VERSION)"
    echo " ${ICO_BULLET} $(msg "감지된 OS     " "Detected OS   ") : $_ca_os"
    echo " ${ICO_BULLET} $(msg "대상 사용자   " "Target User   ") : $_ca_user (UID=$_ca_uid, HOME=$_ca_home)"
    echo " ${ICO_BULLET} $(msg "데스크톱/세션 " "Desktop/Session") : $_ca_desktop / $_ca_session"
    echo " ${ICO_BULLET} $(msg "기존 입력기   " "Existing IME  ") : $_ca_ime"
    echo " ${ICO_BULLET} $(msg "설치할 입력기 " "Selected IME  ") : $_ca_ime_label"
    echo "------------------------------------------------------------"
    echo " $(msg "${ICO_PKG} 패키지 변경 예정:" "${ICO_PKG} Package Changes:")"
    printf "%b\n" "$_ca_pkg"
    echo " $(msg "${ICO_CFG} 설정·파일 변경 예정:" "${ICO_CFG} Config & File Changes:")"
    printf "%b\n" "$_ca_cfg"
    echo " ${ICO_BULLET} $(msg "설치 로그 파일" "Install Log   ") : $LOG_FILE"
    if [ -n "$_ca_warn" ]; then
      echo "------------------------------------------------------------"
      printf "%b\n" "$_ca_warn"
    fi
    echo "============================================================"
    echo " $(msg "${ICO_WARN} 경고: 계속 진행하면 위 패키지와 시스템/사용자 설정이 실제로 변경됩니다." "${ICO_WARN} Warning: Proceeding will install/modify system packages and configuration files listed above.")"

    if [ "$AUTO_YES" = "true" ]; then
      echo " $(msg "${ICO_INFO} --yes (-y) 옵션이 지정되어 확인 절차를 건너뛰고 진행합니다." "${ICO_INFO} --yes (-y) flag detected; proceeding without interactive prompt.")"
      echo
      return 0
    fi

    _CONFIRM_TTY_MODE=""
    if ! resolve_confirm_tty; then
      echo " $(msg "${ICO_ERR} 대화형 터미널(/dev/tty)이 없어 사용자 확인을 받을 수 없습니다." "${ICO_ERR} No interactive terminal (/dev/tty) available for confirmation.")" >&2
      echo "    $(msg "대화형 터미널에서 실행하거나, 파이프 실행 시 '| doas sh -s -- --yes' (root 셸: '| sh -s -- --yes') 옵션을 전달하세요." "Run in an interactive terminal, or pass '| doas sh -s -- --yes' when piped (root shell: '| sh -s -- --yes').")" >&2
      exit 1
    fi

    _ca_prompt=$(msg " 이대로 설치를 진행하시겠습니까? [y/N/ibus] (현재: fcitx5): " " Proceed with installation? [y/N/ibus] (current: fcitx5): ")
    [ "$SELECTED_IME" = "ibus" ] && _ca_prompt=$(msg " 이대로 설치를 진행하시겠습니까? [y/N/fcitx5] (현재: ibus): " " Proceed with installation? [y/N/fcitx5] (current: ibus): ")
    _ca_reply=""
    case "$_CONFIRM_TTY_MODE" in
      devtty)
        if [ -t 1 ]; then
          printf "%s" "$_ca_prompt"
        elif ( : >/dev/tty ) 2>/dev/null; then
          printf "%s" "$_ca_prompt" >/dev/tty
        else
          printf "%s" "$_ca_prompt" >&2
        fi
        IFS= read -r _ca_reply </dev/tty || _ca_reply=""
        ;;
      fd0)
        printf "%s" "$_ca_prompt"
        IFS= read -r _ca_reply || _ca_reply=""
        ;;
      fd1)
        printf "%s" "$_ca_prompt"
        IFS= read -r _ca_reply <&1 || _ca_reply=""
        ;;
      fd2)
        printf "%s" "$_ca_prompt" >&2
        IFS= read -r _ca_reply <&2 || _ca_reply=""
        ;;
      path:*)
        _ca_tpath="${_CONFIRM_TTY_MODE#path:}"
        if [ -t 1 ]; then
          printf "%s" "$_ca_prompt"
        elif [ -t 2 ]; then
          printf "%s" "$_ca_prompt" >&2
        else
          printf "%s" "$_ca_prompt" >"$_ca_tpath"
        fi
        IFS= read -r _ca_reply <"$_ca_tpath" || _ca_reply=""
        ;;
    esac

    case "$_ca_reply" in
      y|Y|yes|YES)
        echo
        return 0
        ;;
      ibus|IBUS)
        if [ "$SELECTED_IME" != "ibus" ]; then
          SELECTED_IME="ibus"
          echo " $(msg "${ICO_SWITCH} 입력기를 ibus-hangul로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to ibus-hangul. Please review the updated plan below.")"
          continue
        fi
        ;;
      fcitx5|FCITX5)
        if [ "$SELECTED_IME" != "fcitx5" ]; then
          SELECTED_IME="fcitx5"
          echo " $(msg "${ICO_SWITCH} 입력기를 fcitx5-hangul로 전환했습니다. 변경 예정 내역을 다시 확인하세요." "${ICO_SWITCH} Switched IME to fcitx5-hangul. Please review the updated plan below.")"
          continue
        fi
        ;;
      *)
        echo " $(msg "${ICO_STOP} 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다." "${ICO_STOP} Installation cancelled. No changes were made to your system.")"
        exit 0
        ;;
    esac
  done
}

main() {
  require_root

  USER=$(detect_user)
  TARGET_HOME=$(awk -F: -v u="$USER" '$1==u {print $6}' /etc/passwd 2>/dev/null || echo "")
  [ -z "$TARGET_HOME" ] && command -v getent >/dev/null 2>&1 && TARGET_HOME=$(getent passwd "$USER" 2>/dev/null | cut -d: -f6 || echo "")
  [ -n "$TARGET_HOME" ] || err "$(msg "사용자 홈 디렉터리를 찾지 못했습니다: $USER" "Failed to locate home directory for user: $USER")"
  TARGET_UID=$(id -u "$USER")
  TARGET_GID=$(id -g "$USER")
  OS_NAME=$(detect_os_pretty)
  DESKTOP=$(detect_desktop "$USER")
  SESSION_TYPE=$(detect_session_type "$USER" "$TARGET_UID")
  EXISTING_IME=$(detect_existing_ime "$TARGET_UID" "$DESKTOP")

  confirm_alpine_changes     "Alpine Linux / Chimera / Nura Alpine Desktop (Xfce / GNOME / KDE / MATE / Sway / LXQt)"     "$OS_NAME" "$USER" "$TARGET_UID" "$TARGET_HOME"     "$DESKTOP" "$SESSION_TYPE" "$EXISTING_IME"

  mkdir -p "$(dirname "$LOG_FILE")"
  LOG_ENABLED=true
  log "$(msg "=== Alpine Linux / Chimera / Nura Alpine Desktop (Xfce / GNOME / KDE / MATE / Sway / LXQt) 한글 입력기 설치 (v$SCRIPT_VERSION, IME=$SELECTED_IME) ===" "=== Alpine Linux / Chimera / Nura Alpine Desktop (Xfce / GNOME / KDE / MATE / Sway / LXQt) Korean IME Installer (v$SCRIPT_VERSION, IME=$SELECTED_IME) ===")"
  info "$(msg "감지된 OS: $OS_NAME" "Detected OS: $OS_NAME")"
  info "$(msg "사용자: $USER (UID=$TARGET_UID, HOME=$TARGET_HOME)" "User: $USER (UID=$TARGET_UID, HOME=$TARGET_HOME)")"
  info "$(msg "데스크톱/세션: $DESKTOP / $SESSION_TYPE | 기존 입력기: $EXISTING_IME" "Desktop/Session: $DESKTOP / $SESSION_TYPE | Existing IME: $EXISTING_IME")"

  _kde_will=$(alpine_is_kde "$TARGET_HOME" "$DESKTOP")
  _kde6_wl=$(alpine_is_kde6_wayland "$_kde_will" "$SESSION_TYPE")

  if [ "$SELECTED_IME" = "ibus" ]; then
    # 1. apk 패키지 설치 (ibus)
    log "$(msg "[1/3] ibus-hangul 및 한글 폰트 패키지 설치 (apk)..." "[1/3] Installing ibus-hangul and CJK font packages (apk)...")"
    alpine_install_apk_pkgs "ibus"
    ok "$(msg "패키지 설치 완료" "Package installation complete")"
    disable_conflicting_imes "ibus" "$USER" "$TARGET_HOME" "$TARGET_UID" "$DESKTOP"

    # 2. 입력 소스 및 엔진 등록
    log "$(msg "[2/3] 입력 소스 및 ibus 엔진 캐시 등록 (Hangul)..." "[2/3] Registering input source and ibus engine cache (Hangul)...")"
    ibus write-cache --system 2>/dev/null || true
    run_user_gsettings "$USER" "$TARGET_UID" "$TARGET_HOME" set org.gnome.desktop.input-sources sources "[('ibus', 'hangul')]" 2>/dev/null || true
    run_user_gsettings "$USER" "$TARGET_UID" "$TARGET_HOME" set org.freedesktop.ibus.general preload-engines "['hangul']" 2>/dev/null || true
    run_user_gsettings "$USER" "$TARGET_UID" "$TARGET_HOME" set org.freedesktop.ibus.general engines-order "['hangul']" 2>/dev/null || true
    run_user_gsettings "$USER" "$TARGET_UID" "$TARGET_HOME" set org.freedesktop.ibus.general.hotkey triggers "['<Super>space']" 2>/dev/null || true
    run_user_gsettings "$USER" "$TARGET_UID" "$TARGET_HOME" set org.freedesktop.ibus.engine.hangul switch-keys "Hangul,Control+space" 2>/dev/null || true
    run_user_gsettings "$USER" "$TARGET_UID" "$TARGET_HOME" set org.freedesktop.ibus.engine.hangul initial-input-mode 'latin' 2>/dev/null || true
    run_as_user_sh "$USER" "ibus write-cache 2>/dev/null || true" || true

    # 3. 환경변수 및 자동시작 설정
    log "$(msg "[3/3] ibus 환경변수 및 자동시작 설정..." "[3/3] Configuring ibus environment variables and autostart...")"
    _ib_env="$TARGET_HOME/.config/environment.d/ibus.conf"
    mkdir -p "$TARGET_HOME/.config/environment.d"
    printf 'GTK_IM_MODULE=ibus\nQT_IM_MODULE=ibus\nXMODIFIERS=@im=ibus\n' > "$_ib_env"
    chown -R "$TARGET_UID:$TARGET_GID" "$TARGET_HOME/.config/environment.d" 2>/dev/null || true
    alpine_append_env_lines "/etc/environment" "$TARGET_UID" "$TARGET_GID" "ibus" "full"
    alpine_append_env_lines "$TARGET_HOME/.profile" "$TARGET_UID" "$TARGET_GID" "ibus" "full"
    alpine_append_env_lines "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "ibus" "full"

    case "$DESKTOP" in
      *[Gg][Nn][Oo][Mm][Ee]*) ;;
      *)
        ADIR="$TARGET_HOME/.config/autostart"
        mkdir -p "$ADIR"
        cat > "$ADIR/ibus-daemon.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=IBus Daemon
Exec=ibus-daemon -drxR
NotShowIn=GNOME;
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
        chown -R "$TARGET_UID:$TARGET_GID" "$ADIR"
        ok "$(msg "비-GNOME 데스크톱용 ibus-daemon 자동시작 등록 (NotShowIn=GNOME;)" "Registered ibus-daemon autostart for non-GNOME desktop (NotShowIn=GNOME;)")"
        alpine_register_wm_ime "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "ibus"
        ;;
    esac
    if proc_running "$TARGET_UID" "ibus-daemon"; then
      run_as_user_sh "$USER" "ibus restart 2>/dev/null || true; sleep 1; ibus engine hangul 2>/dev/null || true" || true
    else
      case "$DESKTOP" in
        *[Gg][Nn][Oo][Mm][Ee]*) ;;
        *)
          if [ -S "/run/user/$TARGET_UID/bus" ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; }; then
            run_as_user_sh "$USER" "${DISPLAY:+export DISPLAY='$DISPLAY'; }${WAYLAND_DISPLAY:+export WAYLAND_DISPLAY='$WAYLAND_DISPLAY'; }ibus-daemon -drxR >/dev/null 2>&1 || true; sleep 1; ibus engine hangul >/dev/null 2>&1 || true" || true
          fi
          ;;
      esac
    fi
    ok "$(msg "ibus 환경변수 및 자동시작 설정 완료" "ibus environment variables and autostart configured")"
  else
    # 1. apk 패키지 설치 (fcitx5)
    log "$(msg "[1/4] fcitx5 패키지 설치 (apk)..." "[1/4] Installing fcitx5 packages (apk)...")"
    alpine_install_apk_pkgs "fcitx5"
    ok "$(msg "패키지 설치 완료" "Package installation complete")"
    disable_conflicting_imes "fcitx5" "$USER" "$TARGET_HOME" "$TARGET_UID" "$DESKTOP"
    alpine_clear_shortcut_conflicts "$USER" "$TARGET_UID" "$TARGET_HOME" "$DESKTOP"

    # 2. 환경변수 설정
    log "$(msg "[2/4] 환경변수 설정..." "[2/4] Configuring environment variables...")"
    _fc_env="$TARGET_HOME/.config/environment.d/fcitx5.conf"
    mkdir -p "$TARGET_HOME/.config/environment.d"
    if [ "$_kde6_wl" = "true" ]; then
      printf '# KDE Plasma 6 Wayland: use KWin Virtual Keyboard (text-input-v3)\nQT_IM_MODULES="wayland;fcitx"\nXMODIFIERS=@im=fcitx\n' > "$_fc_env"
      if [ -f /etc/environment ] && [ -w /etc/environment ]; then
        if grep -qE '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?fcitx['\''"]?|INPUT_METHOD=['\''"]?fcitx5?['\''"]?)[[:space:]]*(#.*)?$' /etc/environment 2>/dev/null; then
          grep -Ev '^[[:space:]]*((GTK|QT)_IM_MODULE=['\''"]?fcitx['\''"]?|INPUT_METHOD=['\''"]?fcitx5?['\''"]?)[[:space:]]*(#.*)?$' /etc/environment > /etc/environment.tmp || true
          cat /etc/environment.tmp > /etc/environment
          rm -f /etc/environment.tmp
        fi
      fi
      alpine_append_env_lines "/etc/environment" "$TARGET_UID" "$TARGET_GID" "fcitx" "xmodifiers"
      alpine_append_env_lines "$TARGET_HOME/.profile" "$TARGET_UID" "$TARGET_GID" "fcitx" "xmodifiers"
      alpine_append_env_lines "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx" "full"
    else
      printf 'GTK_IM_MODULE=fcitx\nQT_IM_MODULE=fcitx\nXMODIFIERS=@im=fcitx\n' > "$_fc_env"
      alpine_append_env_lines "/etc/environment" "$TARGET_UID" "$TARGET_GID" "fcitx" "full"
      alpine_append_env_lines "$TARGET_HOME/.profile" "$TARGET_UID" "$TARGET_GID" "fcitx" "full"
      alpine_append_env_lines "$TARGET_HOME/.xprofile" "$TARGET_UID" "$TARGET_GID" "fcitx" "full"
    fi
    chown -R "$TARGET_UID:$TARGET_GID" "$TARGET_HOME/.config/environment.d" 2>/dev/null || true
    ok "$(msg "환경변수 설정 완료" "Environment variables configured")"

    # 3. Fcitx5 설정
    log "$(msg "[3/4] Fcitx5 프로필·핫키 구성..." "[3/4] Configuring Fcitx5 profile and hotkeys...")"
    # 실행 중인 fcitx5가 종료 시 기존 프로필로 덮어쓰는 현상 방지
    proc_kill "$TARGET_UID" "fcitx5"
    sleep 1
    FCITX5_DIR="$TARGET_HOME/.config/fcitx5"
    mkdir -p "$FCITX5_DIR"
    cat > "$FCITX5_DIR/profile" <<'EOF'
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
    cat > "$FCITX5_DIR/config" <<'EOF'
[Hotkey]
EnumerateWithTriggerKeys=True
SkipFirst=False
[Hotkey/TriggerKeys]
0=Hangul
1=Control+space
EOF
    chown -R "$TARGET_UID:$TARGET_GID" "$FCITX5_DIR"

    # 4. 자동시작 및 DE/WM 연동
    log "$(msg "[4/4] 자동시작 및 데스크톱 연동 등록..." "[4/4] Registering autostart and desktop integration...")"
    if [ "$_kde6_wl" != "true" ]; then
      ADIR="$TARGET_HOME/.config/autostart"
      mkdir -p "$ADIR"
      cat > "$ADIR/fcitx5.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Fcitx 5
Exec=fcitx5 -d
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
      chown -R "$TARGET_UID:$TARGET_GID" "$ADIR"
      ok "$(msg "자동시작 등록 완료" "Autostart registered")"
    fi
    alpine_configure_kde_vk "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$USER" "$DESKTOP"
    alpine_register_wm_ime "$TARGET_HOME" "$TARGET_UID" "$TARGET_GID" "$DESKTOP" "fcitx5"
    if [ -S "/run/user/$TARGET_UID/bus" ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; } &&        command -v fcitx5 >/dev/null 2>&1 && ! proc_running "$TARGET_UID" "fcitx5"; then
      run_as_user_sh "$USER" "${DISPLAY:+export DISPLAY='$DISPLAY'; }${WAYLAND_DISPLAY:+export WAYLAND_DISPLAY='$WAYLAND_DISPLAY'; }fcitx5 -d >/dev/null 2>&1 || true" || true
    fi
  fi

  # 재부팅/재로그인 후 1회성 안내 팝업 자동시작 등록 (표시 후 자폭)
  GUIDE_DIR="$TARGET_HOME/.local/bin"
  GUIDE_BIN="$GUIDE_DIR/hangul-first-login-guide.sh"
  GUIDE_DESK="$TARGET_HOME/.config/autostart/hangul-first-login-guide.desktop"
  mkdir -p "$TARGET_HOME/.config/autostart" "$GUIDE_DIR"

  {
    printf '#!/bin/sh\n'
    printf 'LOG_PATH="%s"\n' "$LOG_FILE"
    printf 'ICO_DONE="%s"\nICO_KEY="%s"\nICO_TIP="%s"\nICO_CFG="%s"\nICO_LOG="%s"\nICO_SEARCH="%s"\nICO_MON="%s"\n'       "$ICO_DONE" "$ICO_KEY" "$ICO_TIP" "$ICO_CFG" "$ICO_LOG" "$ICO_SEARCH" "$ICO_MON"
    if [ "$SELECTED_IME" = "ibus" ]; then
      if [ "$GUIDE_IS_KO" = "true" ]; then
        cat <<'GUIDE_IBUS_EOF'
sleep 2
TITLE="리눅스 한글 입력기 안내"
MSG="$ICO_DONE Alpine Linux / Chimera / Nura 한글 입력기(ibus-hangul) 설정이 완료되었습니다!

$ICO_KEY 전환: Ctrl+Space 또는 한/영 키
$ICO_CFG 설정: ibus-setup (GNOME: 설정 → 키보드 → 입력 소스)
$ICO_LOG 로그: $LOG_PATH
$ICO_SEARCH 미작동 시: 설치 페이지(https://stream9k.github.io/korean_input/)의 3단계(설치 후 검증) 참고

($ICO_TIP 이 안내창은 재부팅 후 1회만 표시되며 자동으로 삭제됩니다.)"
GUIDE_IBUS_EOF
      else
        cat <<'GUIDE_IBUS_EN_EOF'
sleep 2
TITLE="Linux Korean Input Guide"
MSG="$ICO_DONE Alpine Linux / Chimera / Nura Korean Input Method (ibus-hangul) setup complete!

$ICO_KEY Toggle: Ctrl+Space or Hangul key
$ICO_CFG Config: ibus-setup (GNOME: Settings -> Keyboard -> Input Sources)
$ICO_LOG Log: $LOG_PATH
$ICO_SEARCH Troubleshooting: Refer to Step 3 (Post-Install Verification) at https://stream9k.github.io/korean_input/

($ICO_TIP This notification is shown only once upon reboot and self-deletes.)"
GUIDE_IBUS_EN_EOF
      fi
    else
      _al_kde_tip=""
      if [ "$GUIDE_IS_KO" = "true" ]; then
        [ "$_kde_will" = "true" ] && _al_kde_tip="$ICO_MON KDE Plasma 가상 키보드(Fcitx 5) 자동 설정됨 (미적용 시: 시스템 설정 → 입력 장치 → 가상 키보드 확인)"
        printf 'KDE_TIP="%s"\n' "$_al_kde_tip"
        cat <<'GUIDE_FCITX_EOF'
sleep 2
TITLE="리눅스 한글 입력기 안내"
MSG="$ICO_DONE Alpine Linux / Chimera / Nura 한글 입력기(fcitx5-hangul) 설정이 완료되었습니다!
"
if [ -n "$KDE_TIP" ]; then
  MSG="$MSG
$KDE_TIP
"
fi
MSG="$MSG
$ICO_KEY 전환: 한/영 키, 오른쪽 Alt(Alt_R), Ctrl+Space
$ICO_TIP 영문 키보드 사용 시: fcitx5-configtool 에서 오른쪽 Alt(Alt_R) 등록 가능
$ICO_CFG 설정: fcitx5-configtool | 진단: fcitx5-diagnose
$ICO_LOG 로그: $LOG_PATH
$ICO_SEARCH 미작동 시: 설치 페이지(https://stream9k.github.io/korean_input/)의 3단계(설치 후 검증) 참고

($ICO_TIP 이 안내창은 재부팅 후 1회만 표시되며 자동으로 삭제됩니다.)"
GUIDE_FCITX_EOF
      else
        [ "$_kde_will" = "true" ] && _al_kde_tip="$ICO_MON KDE Plasma Virtual Keyboard (Fcitx 5) auto-configured (if inactive, check System Settings -> Input Devices -> Virtual Keyboard)"
        printf 'KDE_TIP="%s"\n' "$_al_kde_tip"
        cat <<'GUIDE_FCITX_EN_EOF'
sleep 2
TITLE="Linux Korean Input Guide"
MSG="$ICO_DONE Alpine Linux / Chimera / Nura Korean Input Method (fcitx5-hangul) setup complete!
"
if [ -n "$KDE_TIP" ]; then
  MSG="$MSG
$KDE_TIP
"
fi
MSG="$MSG
$ICO_KEY Toggle keys: Hangul key, Right Alt (Alt_R), Ctrl+Space
$ICO_TIP US Keyboard tip: You can bind Right Alt (Alt_R) in fcitx5-configtool
$ICO_CFG Config: fcitx5-configtool | Diagnose: fcitx5-diagnose
$ICO_LOG Log: $LOG_PATH
$ICO_SEARCH Troubleshooting: Refer to Step 3 (Post-Install Verification) at https://stream9k.github.io/korean_input/

($ICO_TIP This notification is shown only once upon reboot and self-deletes.)"
GUIDE_FCITX_EN_EOF
      fi
    fi
    cat <<'GUIDE_TAIL_EOF'

if command -v kdialog >/dev/null 2>&1; then
  kdialog --title "$TITLE" --msgbox "$MSG" 2>/dev/null
elif command -v zenity >/dev/null 2>&1; then
  zenity --info --title="$TITLE" --text="$MSG" --width=480 2>/dev/null
elif command -v notify-send >/dev/null 2>&1; then
  notify-send -u critical -t 20000 "$TITLE" "$MSG" 2>/dev/null
fi
rm -f "$HOME/.config/autostart/hangul-first-login-guide.desktop"
rm -f "$0"
GUIDE_TAIL_EOF
  } > "$GUIDE_BIN"
  chmod +x "$GUIDE_BIN"

  cat > "$GUIDE_DESK" <<GUIDE_DSK_EOF
[Desktop Entry]
Type=Application
Name=Hangul First Login Guide
Exec=$GUIDE_BIN
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
GUIDE_DSK_EOF
  chown -R "$TARGET_UID:$TARGET_GID" "$TARGET_HOME/.config/autostart" "$GUIDE_DIR"

  _ensure_wm_guide_line() {
    local _wm="$1" _rel="$2" _src="$3" _line="$4" _exec="${5:-false}" _before_re="${6:-}" _allow_create="${7:-true}"
    local _p="$TARGET_HOME/$_rel"
    local _d _desk_lc
    _d="$(dirname "$_p")"
    _desk_lc=$(printf '%s' "${DESKTOP:-}" | tr '[:upper:]' '[:lower:]')
    if [ -n "$_wm" ]; then
      case "$_desk_lc" in
        *"$_wm"*) ;;
        *) [ -f "$_p" ] || return 0 ;;
      esac
    fi
    if [ "$_allow_create" = "false" ] && [ ! -f "$_p" ]; then
      if [ -z "$_src" ] || [ ! -f "$_src" ]; then
        return 0
      fi
    fi
    mkdir -p "$_d"
    if [ ! -f "$_p" ]; then
      if [ -n "$_src" ] && [ -f "$_src" ]; then
        cp "$_src" "$_p"
      else
        if [ "$_exec" = "true" ]; then
          printf '#!/bin/sh\n' > "$_p"
        else
          touch "$_p"
        fi
      fi
    fi
    if ! grep -q 'hangul-first-login-guide\.sh' "$_p" 2>/dev/null; then
      if [ -n "$_before_re" ]; then
        _WM_SNIPPET="$_line" awk -v re="$_before_re" '
          !inserted && $0 ~ re { print ""; print ENVIRON["_WM_SNIPPET"]; print ""; inserted=1 }
          { print }
          END { if (!inserted) { print ""; print ENVIRON["_WM_SNIPPET"] } }
        ' "$_p" > "${_p}.tmp" && mv "${_p}.tmp" "$_p"
      else
        printf '\n%s\n' "$_line" >> "$_p"
      fi
    fi
    [ "$_exec" = "true" ] && chmod +x "$_p"
    chown -R "$TARGET_UID:$TARGET_GID" "$_d"
  }
  local _sh_g='# One-shot Korean input first-login guide
if [ -x "$HOME/.local/bin/hangul-first-login-guide.sh" ]; then
  "$HOME/.local/bin/hangul-first-login-guide.sh" &
fi'
  local _ex_g='sh -c '\''[ -x "$HOME/.local/bin/hangul-first-login-guide.sh" ] && "$HOME/.local/bin/hangul-first-login-guide.sh"'\'''
  _ensure_wm_guide_line "openbox" ".config/openbox/autostart" "/etc/xdg/openbox/autostart" "$_sh_g" "false"
  _ensure_wm_guide_line "bspwm" ".config/bspwm/bspwmrc" "/usr/share/doc/bspwm/examples/bspwmrc" "$_sh_g" "true"
  _ensure_wm_guide_line "sway" ".config/sway/config" "/etc/sway/config" "# One-shot Korean input first-login guide
exec $_ex_g" "false"
  _ensure_wm_guide_line "i3" ".config/i3/config" "/etc/i3/config" "# One-shot Korean input first-login guide
exec --no-startup-id $_ex_g" "false"
  _ensure_wm_guide_line "hyprland" ".config/hypr/hyprland.conf" "" "# One-shot Korean input first-login guide
exec-once = $_ex_g" "false"
  local _has_ds=false
  if [ -d "$TARGET_HOME/.desktop-session" ] || [ -f /etc/desktop-session/startup ] || [ -x /usr/local/bin/desktop-session ]; then
    _has_ds=true
    _ensure_wm_guide_line "" ".desktop-session/startup" "/etc/desktop-session/startup" "$_sh_g" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true"
  fi
  if [ "$_has_ds" != "true" ] || [ -f "$TARGET_HOME/.icewm/startup" ]; then
    _ensure_wm_guide_line "icewm" ".icewm/startup" "/etc/X11/icewm/startup" "$_sh_g" "true" '^exit([ \t]+[0-9]+)?[ \t]*(#.*)?$' "true"
  fi
  if [ "$_has_ds" != "true" ] || [ -f "$TARGET_HOME/.fluxbox/startup" ]; then
    _ensure_wm_guide_line "fluxbox" ".fluxbox/startup" "/etc/X11/fluxbox/fluxbox-startup" "$_sh_g" "true" '^[ \t]*exec[ \t]+.*fluxbox([ \t]|$)' "false"
  fi

  echo
  echo "============================================================"
  if [ "$SELECTED_IME" = "ibus" ]; then
    echo " $(msg "${ICO_DONE} Alpine Linux / Chimera / Nura (ibus-hangul) 설치 완료! 재로그인 필요" "${ICO_DONE} Alpine Linux / Chimera / Nura (ibus-hangul) installed! Re-login required")"
    echo " $(msg "전환: Ctrl+Space 또는 한/영 키 | 설정: ibus-setup" "Toggle: Ctrl+Space or Hangul key | Config: ibus-setup")"
  else
    echo " $(msg "${ICO_DONE} Alpine Linux / Chimera / Nura (fcitx5-hangul) 설치 완료! 재로그인 필요" "${ICO_DONE} Alpine Linux / Chimera / Nura (fcitx5-hangul) installed! Re-login required")"
    if [ "$_kde_will" = "true" ]; then
      echo " $(msg "${ICO_MON} KDE Plasma 가상 키보드(Fcitx 5) 자동 설정됨" "${ICO_MON} KDE Plasma Virtual Keyboard (Fcitx 5) auto-configured")"
    fi
    echo " $(msg "전환: 한/영 키, 오른쪽 Alt(Alt_R), Ctrl+Space" "Toggle keys: Hangul key, Right Alt (Alt_R), Ctrl+Space")"
    echo " $(msg "설정: fcitx5-configtool | 진단: fcitx5-diagnose" "Config: fcitx5-configtool | Diagnose: fcitx5-diagnose")"
  fi
  echo " $(msg "${ICO_LOG} 로그: $LOG_FILE" "${ICO_LOG} Log: $LOG_FILE")"
  echo " $(msg "${ICO_SEARCH} 미작동 시: 설치 페이지(https://stream9k.github.io/korean_input/)의 3단계(설치 후 검증)를 참고하세요." "${ICO_SEARCH} Troubleshooting: Refer to Step 3 (Post-Install Verification) at https://stream9k.github.io/korean_input/")"
  echo "============================================================"
}
main "$@"
