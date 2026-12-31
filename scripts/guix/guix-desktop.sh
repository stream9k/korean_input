#!/usr/bin/env bash
# Guix System (선언형으로 적용) 명령형 즉시 설치 (guix install · 대안) - 한글 입력기(fcitx5-hangul) 자동 설치
# 실행: curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/guix/guix-desktop.sh | sudo bash

set -euo pipefail

SCRIPT_VERSION="2.0.5"
LOG_FILE="/var/log/install-hangul-guix-desktop.log"

LOG_ENABLED=false
AUTO_YES=false
GNOME_KIMPANEL_STATUS=""
for _arg in "$@"; do
  case "$_arg" in
    -y|--yes) AUTO_YES=true ;;
  esac
done

log() {
  local _line="[$(date '+%F %T')] $*"
  if [[ "$LOG_ENABLED" == "true" ]]; then
    echo "$_line" | tee -a "$LOG_FILE"
  else
    echo "$_line"
  fi
}
err() {
  local _line="[$(date '+%F %T')] ❌ $*"
  if [[ "$LOG_ENABLED" == "true" ]]; then
    echo "$_line" | tee -a "$LOG_FILE" >&2
  else
    echo "$_line" >&2
  fi
  exit 1
}
warn() { log "⚠️  $*"; }
ok() { log "✅ $*"; }
info() { log "ℹ️  $*"; }

detect_os_pretty() {
  if [[ -f /etc/os-release ]]; then
    (
      # shellcheck disable=SC1091
      . /etc/os-release
      echo "${PRETTY_NAME:-${NAME:-Guix System}}"
    )
  else
    echo "Guix System"
  fi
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

run_user_gsettings() {
  local _u="$1" _uid="$2" _home="$3"
  shift 3
  local _gs=""
  if [[ -x "$_home/.guix-profile/bin/gsettings" ]]; then
    _gs="$_home/.guix-profile/bin/gsettings"
  elif command -v gsettings >/dev/null 2>&1; then
    _gs="gsettings"
  else
    return 1
  fi
  local -a _envs=("HOME=${_home:-/tmp}" "USER=$_u" "LOGNAME=$_u")
  if [[ -n "$_uid" && -d "/run/user/$_uid" ]]; then
    _envs+=("XDG_RUNTIME_DIR=/run/user/$_uid")
    [[ -S "/run/user/$_uid/bus" ]] && _envs+=("DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$_uid/bus")
  fi
  if [[ -d "$_home/.guix-profile/share" ]]; then
    _envs+=("XDG_DATA_DIRS=$_home/.guix-profile/share:/run/current-system/profile/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}")
  fi
  if [[ -d "$_home/.guix-profile/lib/gio/modules" ]]; then
    _envs+=("GIO_EXTRA_MODULES=$_home/.guix-profile/lib/gio/modules:/run/current-system/profile/lib/gio/modules")
  fi
  local -a _cmd=("$_gs" "$@")
  if [[ -z "$_uid" || ! -S "/run/user/$_uid/bus" ]] && [[ "${1:-}" == "set" || "${1:-}" == "reset" ]] && command -v dbus-run-session >/dev/null 2>&1; then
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

proc_running() {
  local _uid="$1" _proc="$2"
  command -v pgrep >/dev/null 2>&1 || return 1
  if [[ ${#_proc} -gt 15 ]]; then
    pgrep -u "$_uid" -f "(^|/)${_proc}([[:space:]]|$)" >/dev/null 2>&1
  else
    pgrep -u "$_uid" -x "$_proc" >/dev/null 2>&1
  fi
}

proc_kill() {
  local _uid="$1" _proc="$2" _sig="${3:-}"
  command -v pkill >/dev/null 2>&1 || return 0
  if [[ ${#_proc} -gt 15 ]]; then
    pkill ${_sig:+"$_sig"} -u "$_uid" -f "(^|/)${_proc}([[:space:]]|$)" 2>/dev/null || true
  else
    pkill ${_sig:+"$_sig"} -u "$_uid" -x "$_proc" 2>/dev/null || true
  fi
}

detect_desktop() {
  local _u="$1" _uid _d _ds="" _sid _wm
  _d="${XDG_CURRENT_DESKTOP:-}"
  [[ -n "$_d" ]] && { echo "$_d"; return; }
  _uid=$(id -u "$_u" 2>/dev/null || echo "")
  if command -v loginctl >/dev/null 2>&1; then
    for _sid in $(loginctl list-sessions --no-legend 2>/dev/null | awk -v u="$_u" '$3==u {print $1}' || true); do
      _d=$(loginctl show-session "$_sid" -p Desktop --value 2>/dev/null || true)
      [[ -n "$_d" ]] && { echo "$_d"; return; }
    done
  fi
  _d=$(run_as_user_sh "$_u" 'printf "%s\n" "${XDG_CURRENT_DESKTOP:-}"' 2>/dev/null | head -n 1 || true)
  [[ -n "$_d" ]] && { echo "$_d"; return; }
  if [[ -n "$_uid" ]] && command -v pgrep >/dev/null 2>&1; then
    for _wm in openbox bspwm i3 sway Hyprland icewm fluxbox jwm; do
      if pgrep -u "$_uid" -x "$_wm" >/dev/null 2>&1; then
        echo "$_wm"; return
      fi
    done
  fi
  _ds=$(run_as_user_sh "$_u" 'printf "%s\n" "${DESKTOP_SESSION:-}"' 2>/dev/null | head -n 1 || true)
  if [[ -n "$_ds" && ! "$_ds" =~ ^(lightdm-xsession|default|xinitrc|xsession)$ ]]; then
    echo "$_ds"; return
  fi
  echo "unknown"
}

detect_session_type() {
  local _u="$1"
  local _uid="$2"
  local _st="${XDG_SESSION_TYPE:-}"
  if [[ -n "$_st" && "$_st" != "unspecified" && "$_st" != "tty" ]]; then
    echo "$_st"; return
  fi
  if command -v loginctl >/dev/null 2>&1; then
    local _sid
    for _sid in $(loginctl list-sessions --no-legend 2>/dev/null | awk -v u="$_u" '$3==u {print $1}' || true); do
      _st=$(loginctl show-session "$_sid" -p Type --value 2>/dev/null || true)
      if [[ "$_st" == "wayland" || "$_st" == "x11" || "$_st" == "mir" ]]; then
        echo "$_st"; return
      fi
    done
  fi
  if ls "/run/user/$_uid"/wayland-* >/dev/null 2>&1 || [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    echo "wayland"; return
  fi
  if [[ -n "${DISPLAY:-}" ]]; then
    echo "x11"; return
  fi
  echo "unknown"
}

detect_existing_ime() {
  local _uid="$1"
  local _desktop="${2:-}"
  local _is_gnome=false
  [[ "${_desktop,,}" == *"gnome"* ]] && _is_gnome=true
  local _found=() _im _running
  for _im in fcitx5 fcitx ibus-daemon kime; do
    _running=false
    if command -v pgrep >/dev/null 2>&1 && pgrep -u "$_uid" -x "$_im" >/dev/null 2>&1; then
      _running=true
    fi
    if command -v "$_im" >/dev/null 2>&1 || [[ "$_running" == "true" ]]; then
      if [[ "$_im" == "ibus-daemon" && "$_running" == "true" && "$_is_gnome" == "true" ]]; then
        if proc_running "$_uid" "ibus-engine-hangul"; then
          _found+=("$_im (실행 중 · GNOME 기본 내장, ibus-hangul 활성)")
        else
          _found+=("$_im (실행 중 · GNOME 기본 내장)")
        fi
      elif [[ "$_running" == "true" ]]; then
        _found+=("$_im (실행 중)")
      else
        _found+=("$_im (설치됨)")
      fi
    fi
  done
  if [[ ${#_found[@]} -eq 0 ]]; then
    echo "감지된 입력기 없음"
  else
    local _out="" _item
    for _item in "${_found[@]}"; do
      _out="${_out:+$_out, }$_item"
    done
    echo "$_out"
  fi
}

has_conflicting_ime() {
  local _hc_target="$1"
  local _hc_existing="$2"
  case "$_hc_target" in
    fcitx5)
      [[ "$_hc_existing" == *"ibus-daemon"* || "$_hc_existing" == *"kime"* || "$_hc_existing" == *"fcitx ("* ]] && return 0
      ;;
    ibus)
      [[ "$_hc_existing" == *"fcitx5"* || "$_hc_existing" == *"fcitx ("* || "$_hc_existing" == *"kime"* ]] && return 0
      ;;
    kime)
      [[ "$_hc_existing" == *"fcitx5"* || "$_hc_existing" == *"fcitx ("* || "$_hc_existing" == *"ibus-daemon"* ]] && return 0
      ;;
  esac
  return 1
}

append_conflict_ime_warn() {
  local _target_ime="$1"
  local _existing_ime="$2"
  local _base="${3:-}"
  local _desktop="${4:-}"
  local _w=""
  if has_conflicting_ime "$_target_ime" "$_existing_ime"; then
    _w=" ⚠️  참고: 기존 입력기(${_existing_ime})가 감지되었습니다. 기존 입력기가 새 입력기와 충돌할 수 있으므로 기존 입력기 설정(자동시작·환경변수)을 자동으로 비활성화하겠습니다."
    if [[ "$_target_ime" != "ibus" && "${_desktop,,}" == *"gnome"* && "$_existing_ime" == *"ibus-daemon"* ]]; then
      _w="${_w}\n ℹ️  GNOME 안내: ibus-daemon 자체는 GNOME Shell 기본 기능(이모지·화상키보드·Wayland 입력) 유지를 위해 종료·차단하지 않으며, ibus-hangul 입력 소스·엔진·환경변수·단축키 충돌만 비활성화합니다."
      if [[ "$_target_ime" == "fcitx5" ]]; then
        _w="${_w}\n 💡 GNOME 경량 대안: 기본 내장 ibus-daemon을 그대로 활용해 Qt 의존성 없이 가볍게 설치하려면 'install.sh --ibus'를 사용할 수 있습니다."
      fi
    fi
  fi
  if [[ -n "$_base" && -n "$_w" ]]; then
    printf '%s\n%s' "$_base" "$_w"
  elif [[ -n "$_base" ]]; then
    printf '%s' "$_base"
  else
    printf '%s' "$_w"
  fi
}

disable_conflicting_imes_guix() {
  local _target_ime="$1"
  local _user="$2"
  local _home="$3"
  local _uid="$4"
  local _desktop="$5"
  local _gid
  _gid=$(id -g "$_user" 2>/dev/null || echo "$_uid")
  local _changed=false
  local _is_gnome=false
  [[ "${_desktop,,}" == *"gnome"* ]] && _is_gnome=true

  local _autostart_dir="$_home/.config/autostart"
  local _autostart_disabled_dir="$_home/.config/autostart-disabled"
  local _target_desktops=(org.fcitx.Fcitx5.desktop fcitx5-wayland-launcher.desktop fcitx5.desktop fcitx5-autostart.desktop)
  local _procs=(fcitx kime kime-daemon kime-indicator kime-wayland kime-xim)
  [[ "$_is_gnome" != "true" ]] && _procs+=(ibus-daemon)
  local _desktops=(ibus.desktop ibus-daemon.desktop kime.desktop fcitx.desktop fcitx-autostart.desktop)
  [[ "$_is_gnome" != "true" ]] && _desktops+=(ibus-autostart.desktop)
  local _im_re="(ibus|kime)"
  local _kwin_re="(ibus|kime)"
  local _cmd_re="(kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart|fcitx)"
  [[ "$_is_gnome" != "true" ]] && _cmd_re="(ibus-daemon|kime|kime-daemon|kime-wayland|kime-xim|kime-xdg-autostart|fcitx)"

  local _td
  for _td in "${_target_desktops[@]}"; do
    if [[ -f "$_autostart_dir/$_td" ]] && grep -q '^Hidden=true$' "$_autostart_dir/$_td" 2>/dev/null; then
      rm -f "$_autostart_dir/$_td"
    fi
    if [[ -f "$_autostart_dir/${_td}.disabled" ]]; then
      mkdir -p "$_autostart_disabled_dir"
      mv -f "$_autostart_dir/${_td}.disabled" "$_autostart_disabled_dir/$_td"
      chown "$_uid:$_gid" "$_autostart_disabled_dir" "$_autostart_disabled_dir/$_td" 2>/dev/null || true
      _changed=true
    fi
  done

  local _p
  for _p in "${_procs[@]}"; do
    if proc_running "$_uid" "$_p"; then
      proc_kill "$_uid" "$_p"
      _changed=true
    fi
  done

  local _desk
  for _desk in "${_desktops[@]}"; do
    if [[ -f "$_autostart_dir/${_desk}.disabled" ]]; then
      mkdir -p "$_autostart_disabled_dir"
      mv -f "$_autostart_dir/${_desk}.disabled" "$_autostart_disabled_dir/$_desk"
      chown "$_uid:$_gid" "$_autostart_disabled_dir" "$_autostart_disabled_dir/$_desk" 2>/dev/null || true
      _changed=true
    elif [[ -f "$_autostart_dir/$_desk" ]]; then
      mkdir -p "$_autostart_disabled_dir"
      mv -f "$_autostart_dir/$_desk" "$_autostart_disabled_dir/$_desk"
      chown "$_uid:$_gid" "$_autostart_disabled_dir" "$_autostart_disabled_dir/$_desk" 2>/dev/null || true
      _changed=true
    fi
  done

  local _env_line_re="^[[:space:]]*(export[[:space:]]+)?((GTK|QT|SDL|GLFW)_IM_MODULE=['\"]?${_im_re}['\"]?|INPUT_METHOD=['\"]?${_im_re}['\"]?|QT_IM_MODULES=('[^']*${_im_re}[^']*'|\"[^\"]*${_im_re}[^\"]*\"|[^[:space:]'\";]*${_im_re}[^[:space:]'\";]*)|XMODIFIERS=['\"]?@im=${_im_re}['\"]?)[[:space:]]*(#.*)?$"
  local _cmd_line_re="^[[:space:]]*((/usr(/local)?/bin/)?${_cmd_re})([[:space:]]+(-[A-Za-z0-9_=-]+|>/dev/null|2>/dev/null|2>&1|&>/dev/null))*([[:space:]]*&)?[[:space:]]*(#.*)?$"
  local _ef
  for _ef in "$_home/.bash_profile" "$_home/.profile" "$_home/.xprofile" "$_home/.zprofile"; do
    if [[ -f "$_ef" && -w "$_ef" ]] && { grep -qE "$_env_line_re" "$_ef" 2>/dev/null || grep -qE "$_cmd_line_re" "$_ef" 2>/dev/null; }; then
      local _chk_sh="sh" _orig_valid=false
      if [[ "$_ef" == */.bash_profile ]] && command -v bash >/dev/null 2>&1; then
        _chk_sh="bash"
      elif [[ "$_ef" == */.zprofile ]] && command -v zsh >/dev/null 2>&1; then
        _chk_sh="zsh"
      fi
      "$_chk_sh" -n "$_ef" >/dev/null 2>&1 && _orig_valid=true
      if awk -v im_re="$_im_re" -v cmd_re="$_cmd_re" '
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
      ' "$_ef" > "${_ef}.tmp"; then
        if [[ "$_orig_valid" == "true" ]] && ! "$_chk_sh" -n "${_ef}.tmp" >/dev/null 2>&1; then
          rm -f "${_ef}.tmp"
          warn "셸 구문 검증 실패로 $_ef 자동 수정을 건너뜁니다 (수동 확인 필요)"
        else
          cat "${_ef}.tmp" > "$_ef"
          rm -f "${_ef}.tmp"
          chown "$_uid:$_gid" "$_ef" 2>/dev/null || true
          _changed=true
        fi
      else
        rm -f "${_ef}.tmp"
      fi
    fi
  done

  local _kwinrc="$_home/.config/kwinrc"
  if [[ -f "$_kwinrc" ]] && grep -qE '^InputMethod(\[\$e\])?=.*'"${_kwin_re}" "$_kwinrc" 2>/dev/null; then
    awk '
      BEGIN { in_wayland=0 }
      /^\[Wayland\]$/ { in_wayland=1; print; next }
      /^\[/ { in_wayland=0; print; next }
      in_wayland && /^InputMethod(\[\$e\])?=/ { next }
      { print }
    ' "$_kwinrc" > "${_kwinrc}.tmp" && cat "${_kwinrc}.tmp" > "$_kwinrc" && rm -f "${_kwinrc}.tmp"
    chown "$_uid:$_gid" "$_kwinrc" 2>/dev/null || true
    _changed=true
  fi

  local _dbus_dir="$_home/.local/share/dbus-1/services"
  local _dbus_svc _dbus_name
  if [[ "$_is_gnome" != "true" ]]; then
    mkdir -p "$_dbus_dir"
    for _dbus_svc in org.freedesktop.IBus.service org.freedesktop.portal.IBus.service; do
      if [[ ! -f "$_dbus_dir/$_dbus_svc" ]]; then
        _dbus_name="${_dbus_svc%.service}"
        cat > "$_dbus_dir/$_dbus_svc" <<EOF
# korean_input: disabled (다른 한글 입력기와 충돌 방지 / prevent conflict with the selected IME)
[D-BUS Service]
Name=$_dbus_name
Exec=/bin/false
EOF
        _changed=true
      fi
    done
    chown -R "$_uid:$_gid" "$_home/.local/share/dbus-1" 2>/dev/null || true
  fi

  local _hp
  if [[ "$_is_gnome" != "true" ]]; then
    for _hp in ibus-engine-hangul ibus-engine-simple ibus-ui-gtk3 ibus-x11 ibus-portal ibus-extension-gtk3 ibus-dconf ibus-memconf; do
      proc_kill "$_uid" "$_hp"
    done
  else
    if [[ -x "$_home/.guix-profile/bin/gsettings" ]] || command -v gsettings >/dev/null 2>&1; then
      local _cur_sources _new_sources
      _cur_sources=$(run_user_gsettings "$_user" "$_uid" "$_home" get org.gnome.desktop.input-sources sources 2>/dev/null || true)
      if printf '%s\n' "$_cur_sources" | grep -qE "\('ibus',[[:space:]]*'hangul'\)"; then
        _new_sources=$(printf '%s\n' "$_cur_sources" | sed -E \
          -e "s/,[[:space:]]*\('ibus',[[:space:]]*'hangul'\)//g" \
          -e "s/\('ibus',[[:space:]]*'hangul'\)[[:space:]]*,[[:space:]]*//g" \
          -e "s/\('ibus',[[:space:]]*'hangul'\)//g")
        printf '%s\n' "$_new_sources" | grep -q "'" || _new_sources="[('xkb', 'us')]"
        run_user_gsettings "$_user" "$_uid" "$_home" set org.gnome.desktop.input-sources sources "$_new_sources" 2>/dev/null || true
        _changed=true
      fi

      local _cur_preload _new_preload
      _cur_preload=$(run_user_gsettings "$_user" "$_uid" "$_home" get org.freedesktop.ibus.general preload-engines 2>/dev/null || true)
      if printf '%s\n' "$_cur_preload" | grep -q "'hangul'"; then
        _new_preload=$(printf '%s\n' "$_cur_preload" | sed -E \
          -e "s/,[[:space:]]*'hangul'//g" \
          -e "s/'hangul'[[:space:]]*,[[:space:]]*//g" \
          -e "s/'hangul'//g")
        printf '%s\n' "$_new_preload" | grep -q "'" || _new_preload="[]"
        run_user_gsettings "$_user" "$_uid" "$_home" set org.freedesktop.ibus.general preload-engines "$_new_preload" 2>/dev/null || true
        _changed=true
      fi

      local _cur_triggers
      _cur_triggers=$(run_user_gsettings "$_user" "$_uid" "$_home" get org.freedesktop.ibus.general.hotkey triggers 2>/dev/null || true)
      if printf '%s\n' "$_cur_triggers" | grep -qE "(Hangul|space)"; then
        run_user_gsettings "$_user" "$_uid" "$_home" set org.freedesktop.ibus.general.hotkey triggers "[]" 2>/dev/null || true
        _changed=true
      fi

      local _cur_gtk_im
      _cur_gtk_im=$(run_user_gsettings "$_user" "$_uid" "$_home" get org.gnome.desktop.interface gtk-im-module 2>/dev/null || true)
      if [[ "$_cur_gtk_im" == "'ibus'" ]]; then
        run_user_gsettings "$_user" "$_uid" "$_home" reset org.gnome.desktop.interface gtk-im-module 2>/dev/null || true
        _changed=true
      fi

      local _kb_key _cur_kb
      for _kb_key in switch-input-source switch-input-source-backward; do
        _cur_kb=$(run_user_gsettings "$_user" "$_uid" "$_home" get org.gnome.desktop.wm.keybindings "$_kb_key" 2>/dev/null || true)
        if [[ -n "$_cur_kb" && "$_cur_kb" != "@as []" && "$_cur_kb" != "[]" ]]; then
          run_user_gsettings "$_user" "$_uid" "$_home" set org.gnome.desktop.wm.keybindings "$_kb_key" "[]" 2>/dev/null || true
          _changed=true
        fi
      done
    fi

    if proc_running "$_uid" "ibus-engine-hangul"; then
      proc_kill "$_uid" "ibus-engine-hangul"
      _changed=true
    fi
  fi

  sleep 1
  local _survivors=()
  for _hp in "${_procs[@]}"; do
    if proc_running "$_uid" "$_hp"; then
      proc_kill "$_uid" "$_hp" "-9"
      _survivors+=("$_hp")
    fi
  done
  if [[ "$_is_gnome" == "true" ]] && proc_running "$_uid" "ibus-engine-hangul"; then
    proc_kill "$_uid" "ibus-engine-hangul" "-9"
    _survivors+=("ibus-engine-hangul")
  fi
  if [[ ${#_survivors[@]} -gt 0 ]]; then
    warn "종료되지 않아 강제 종료한 입력기 프로세스: ${_survivors[*]}"
    _changed=true
  fi

  if [[ "$_is_gnome" == "true" ]] && { proc_running "$_uid" "ibus-daemon" || command -v ibus-daemon >/dev/null 2>&1; }; then
    info "GNOME 환경에서는 셸 안정성을 위해 ibus-daemon은 유지하고, ibus-hangul 입력 소스·엔진·환경변수·단축키 충돌만 비활성화했습니다."
  fi

  if [[ "$_changed" == "true" ]]; then
    ok "기존 충돌 입력기 설정 자동 비활성화 완료 (대상: $_target_ime)"
  fi
}

fcitx5_overwrite_note() {
  if [[ -f "$1/.config/fcitx5/profile" || -f "$1/.config/fcitx5/config" ]]; then
    echo " (기존 파일 덮어쓰기)"
  else
    echo " (신규 생성)"
  fi
}

append_fcitx5_overwrite_warn() {
  local _home="$1"
  local _base="${2:-}"
  local _w=""
  if [[ -f "$_home/.config/fcitx5/profile" || -f "$_home/.config/fcitx5/config" ]]; then
    _w=" ⚠️  참고: 기존 Fcitx5 설정 파일($_home/.config/fcitx5/profile, config)이 덮어써집니다."
  fi
  if [[ -n "$_base" && -n "$_w" ]]; then
    printf '%s\n%s' "$_base" "$_w"
  elif [[ -n "$_base" ]]; then
    printf '%s' "$_base"
  else
    printf '%s' "$_w"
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

confirm_before_changes() {
  local _title="$1"
  local _os_name="$2"
  local _user="$3"
  local _uid="$4"
  local _home="$5"
  local _desktop="$6"
  local _session="$7"
  local _existing_ime="$8"
  local _pkg_summary="$9"
  local _cfg_summary="${10}"
  local _extra_warn="${11:-}"

  echo
  echo "============================================================"
  echo " 🔍 설치 전 시스템 조사 및 변경 예정 내역"
  echo "============================================================"
  echo " • 대상 스크립트  : $_title (v$SCRIPT_VERSION)"
  echo " • 감지된 OS      : $_os_name"
  echo " • 대상 사용자    : $_user (UID=$_uid, HOME=$_home)"
  echo " • 데스크톱/세션  : $_desktop / $_session"
  echo " • 기존 입력기    : $_existing_ime"
  echo "------------------------------------------------------------"
  echo " 📦 패키지 변경 예정:"
  printf "%b\n" "$_pkg_summary"
  echo " ⚙️  설정·파일 변경 예정:"
  printf "%b\n" "$_cfg_summary"
  echo " • 설치 로그 파일 : $LOG_FILE"
  if [[ -n "$_extra_warn" ]]; then
    echo "------------------------------------------------------------"
    printf "%b\n" "$_extra_warn"
  fi
  echo "============================================================"
  echo " ⚠️  경고: 계속 진행하면 위 패키지와 시스템/사용자 설정이 실제로 변경됩니다."

  if [[ "$AUTO_YES" == "true" ]]; then
    echo " ℹ️  --yes (-y) 옵션이 지정되어 확인 절차를 건너뛰고 진행합니다."
    echo
    return 0
  fi

  local _CONFIRM_TTY_MODE=""
  if ! resolve_confirm_tty; then
    echo " ❌ 대화형 터미널(/dev/tty)이 없어 사용자 확인을 받을 수 없습니다." >&2
    echo "    대화형 터미널에서 실행하거나, 파이프 실행 시 '| sudo bash -s -- --yes' (로컬 실행 시 '--yes' / '-y') 옵션을 전달하세요." >&2
    exit 1
  fi

  local _reply=""
  local _prompt=" 이대로 설치를 진행하시겠습니까? [y/N]: "
  case "$_CONFIRM_TTY_MODE" in
    devtty)
      if [[ -t 1 ]]; then
        printf "%s" "$_prompt"
      elif ( : >/dev/tty ) 2>/dev/null; then
        printf "%s" "$_prompt" >/dev/tty
      else
        printf "%s" "$_prompt" >&2
      fi
      IFS= read -r _reply </dev/tty || _reply=""
      ;;
    fd0)
      printf "%s" "$_prompt"
      IFS= read -r _reply || _reply=""
      ;;
    fd1)
      printf "%s" "$_prompt"
      IFS= read -r _reply <&1 || _reply=""
      ;;
    fd2)
      printf "%s" "$_prompt" >&2
      IFS= read -r _reply <&2 || _reply=""
      ;;
    path:*)
      local _tty_path="${_CONFIRM_TTY_MODE#path:}"
      if [[ -t 1 ]]; then
        printf "%s" "$_prompt"
      elif [[ -t 2 ]]; then
        printf "%s" "$_prompt" >&2
      else
        printf "%s" "$_prompt" >"$_tty_path"
      fi
      IFS= read -r _reply <"$_tty_path" || _reply=""
      ;;
  esac
  case "$_reply" in
    y|Y|yes|YES)
      echo
      return 0
      ;;
    *)
      echo " 🛑 설치를 취소했습니다. 시스템에 아무런 변경도 적용되지 않았습니다."
      exit 0
      ;;
  esac
}

require_root() { [[ $EUID -eq 0 ]] || err "root 권한 필요: sudo bash $0"; }

detect_user() {
  local u="${SUDO_USER:-}"
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  u=$(logname 2>/dev/null || true)
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  u=$(who | awk '{print $1}' | head -1)
  [[ -n "$u" && "$u" != "root" ]] && { echo "$u"; return; }
  err "대상 사용자 탐지 실패"
}

main() {
  require_root

  local USER TARGET_HOME TARGET_UID TARGET_GID OS_NAME DESKTOP SESSION_TYPE EXISTING_IME _ow_note
  USER=$(detect_user)
  TARGET_HOME=$(getent passwd "$USER" | cut -d: -f6)
  TARGET_UID=$(id -u "$USER")
  TARGET_GID=$(id -g "$USER")
  OS_NAME=$(detect_os_pretty)
  DESKTOP=$(detect_desktop "$USER")
  SESSION_TYPE=$(detect_session_type "$USER" "$TARGET_UID")
  EXISTING_IME=$(detect_existing_ime "$TARGET_UID" "$DESKTOP")
  _ow_note=$(fcitx5_overwrite_note "$TARGET_HOME")

  local _pkg_summary="   - su - $USER: (fcitx5-hangul 미존재 시 guix pull 후) guix install fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool font-google-noto-sans-cjk"
  local _cfg_summary="   - ~/.bash_profile 및 ~/.profile GUIX_PROFILE/etc/profile 소싱·세션별(GNOME·KDE Wayland / Sway / X11 DE·WM) 동적 환경변수·자동실행 추가\n   - $TARGET_HOME/.config/fcitx5/{profile,config}$_ow_note, Sway/KDE Plasma Wayland 자동 설정\n   - $TARGET_HOME/.config/autostart/fcitx5.desktop"
  local _extra_warn=" ⚠️  참고: 현재 Guix 채널에 fcitx5-hangul이 없으면 'guix pull'을 먼저 자동 실행합니다 (수 분 소요)."
  _extra_warn=$(append_fcitx5_overwrite_warn "$TARGET_HOME" "$_extra_warn")
  _extra_warn=$(append_conflict_ime_warn "fcitx5" "$EXISTING_IME" "$_extra_warn" "$DESKTOP")
  if [[ "${DESKTOP,,}" == *"fluxbox"* || -d "$TARGET_HOME/.fluxbox" ]]; then
    local _fb_rofi_warn=" ℹ️  Fluxbox 안내: Rofi 기반 시작 메뉴(MX Appfinder)는 런처 자체 한계로 한글 직접 조합이 지원되지 않습니다 (영문 검색 및 터미널·파이어폭스 등 일반 앱은 정상 작동)."
    _extra_warn="${_extra_warn:+${_extra_warn}\n}${_fb_rofi_warn}"
  fi

  confirm_before_changes \
    "Guix System (선언형으로 적용) 명령형 즉시 설치 (guix install · 대안)" \
    "$OS_NAME" "$USER" "$TARGET_UID" "$TARGET_HOME" \
    "$DESKTOP" "$SESSION_TYPE" "$EXISTING_IME" \
    "$_pkg_summary" "$_cfg_summary" "$_extra_warn"

  mkdir -p "$(dirname "$LOG_FILE")"
  LOG_ENABLED=true
  log "=== Guix System (선언형으로 적용) 명령형 즉시 설치 (guix install · 대안) 한글 입력기 설치 (v$SCRIPT_VERSION) ==="
  info "감지된 OS: $OS_NAME"
  info "사용자: $USER (UID=$TARGET_UID, HOME=$TARGET_HOME)"
  info "데스크톱/세션: $DESKTOP / $SESSION_TYPE | 기존 입력기: $EXISTING_IME"

  # 1. 사용자 Guix 프로필에 패키지 설치
  local _guix_env_prefix=""
  if [[ -z "${SSH_CONNECTION:-}${SSH_TTY:-}" ]]; then
    if [[ "${TERM:-}" == "linux" && -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]] || \
       ( command -v fc-list >/dev/null 2>&1 && ! fc-list :lang=ko family 2>/dev/null | awk 'NR==1{f=1} END{exit !f}' ); then
      case "${LC_ALL:-}:${LANG:-}:${LC_MESSAGES:-}:${LANGUAGE:-}" in
        ko*|*:ko*) _guix_env_prefix="unset LC_ALL LANGUAGE; export LC_MESSAGES=C; " ;;
      esac
    fi
  fi
  local _guix_find='GUIX_BIN=guix; [ -x "$HOME/.config/guix/current/bin/guix" ] && GUIX_BIN="$HOME/.config/guix/current/bin/guix"; '
  if ! su -s /bin/sh - "$USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" show fcitx5-hangul >/dev/null 2>&1"; then
    log "[1/4] 현재 Guix 채널에 fcitx5-hangul이 없어 'guix pull'로 채널을 업데이트합니다 (수 분 소요될 수 있음)..."
    su -s /bin/sh - "$USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" pull"
  fi
  log "[1/4] fcitx5 패키지 설치 (guix install)..."
  su -s /bin/sh - "$USER" -c "${_guix_env_prefix}${_guix_find}\"\$GUIX_BIN\" install fcitx5 fcitx5-hangul fcitx5-gtk fcitx5-qt fcitx5-configtool font-google-noto-sans-cjk"
  ok "패키지 설치 완료"
  disable_conflicting_imes_guix "fcitx5" "$USER" "$TARGET_HOME" "$TARGET_UID" "$DESKTOP"

  # 2. 환경변수 및 다중 DE/WM 세션 설정 (~/.bash_profile, ~/.profile, Sway, KDE Wayland)
  log "[2/4] 환경변수 및 세션 설정..."
  local _prof
  for _prof in "$TARGET_HOME/.bash_profile" "$TARGET_HOME/.profile"; do
    if [[ -f "$_prof" ]]; then
      awk '
        /^# >>> korean_input guix-env >>>$/ { in_blk=1; next }
        /^# <<< korean_input guix-env <<</ { in_blk=0; next }
        in_blk { next }
        $0 == "# Guix user profile" || $0 == "# fcitx5 환경변수 (Guix)" || $0 == "# fcitx environment variables" { next }
        $0 == "export GUIX_PROFILE=\"$HOME/.guix-profile\"" { next }
        $0 == "[ -f \"$GUIX_PROFILE/etc/profile\" ] && . \"$GUIX_PROFILE/etc/profile\"" { next }
        $0 ~ /^export (GTK|QT)_IM_MODULE=(ibus|fcitx)$/ { next }
        $0 ~ /^export XMODIFIERS=@im=(ibus|fcitx)$/ { next }
        { print }
      ' "$_prof" > "${_prof}.tmp" && mv "${_prof}.tmp" "$_prof"
      if [[ -s "$_prof" ]] && [[ -n "$(tail -c 1 "$_prof" 2>/dev/null | tr -d '\n')" ]]; then
        printf '\n' >> "$_prof"
      fi
    fi

    cat >> "$_prof" <<'EOF'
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
    chown "$TARGET_UID:$TARGET_GID" "$_prof" 2>/dev/null || true
  done

  if command -v sway >/dev/null 2>&1 || [[ -x /run/current-system/profile/bin/sway || -x "$TARGET_HOME/.guix-profile/bin/sway" || -f "$TARGET_HOME/.config/sway/config" ]]; then
    local _sway_cfg="$TARGET_HOME/.config/sway/config"
    local _default_sway_cfg=""
    if [[ -f /run/current-system/profile/etc/sway/config ]]; then
      _default_sway_cfg="/run/current-system/profile/etc/sway/config"
    elif [[ -f /etc/sway/config ]]; then
      _default_sway_cfg="/etc/sway/config"
    fi
    if [[ -f "$_sway_cfg" || -n "$_default_sway_cfg" ]]; then
      mkdir -p "$TARGET_HOME/.config/sway"
      [[ ! -f "$_sway_cfg" && -n "$_default_sway_cfg" ]] && cp "$_default_sway_cfg" "$_sway_cfg"
      if ! grep -qE '^[[:space:]]*exec(_always)?[[:space:]]+.*fcitx5' "$_sway_cfg" 2>/dev/null; then
        cat >> "$_sway_cfg" <<'EOF'

# Korean input method (fcitx5)
exec fcitx5 -d
EOF
      fi
      chown -R "$TARGET_UID:$TARGET_GID" "$TARGET_HOME/.config/sway" 2>/dev/null || true
    fi
  fi

  if command -v kwin_wayland >/dev/null 2>&1 || [[ -x /run/current-system/profile/bin/kwin_wayland || -x /run/current-system/profile/bin/plasmashell || -f "$TARGET_HOME/.config/kwinrc" ]]; then
    local _kwin_im_desktop="" _cand
    for _cand in \
      "$TARGET_HOME/.guix-profile/share/applications/fcitx5-wayland-launcher.desktop" \
      "$TARGET_HOME/.guix-profile/share/applications/org.fcitx.Fcitx5.desktop" \
      "/run/current-system/profile/share/applications/fcitx5-wayland-launcher.desktop" \
      "/run/current-system/profile/share/applications/org.fcitx.Fcitx5.desktop"; do
      if [[ -f "$_cand" ]]; then
        _kwin_im_desktop="$_cand"
        break
      fi
    done
    if [[ -n "$_kwin_im_desktop" ]]; then
      local _kwinrc="$TARGET_HOME/.config/kwinrc"
      mkdir -p "$TARGET_HOME/.config"
      if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file "$_kwinrc" --group Wayland --key InputMethod "$_kwin_im_desktop" 2>/dev/null || true
      elif [[ -x /run/current-system/profile/bin/kwriteconfig6 ]]; then
        /run/current-system/profile/bin/kwriteconfig6 --file "$_kwinrc" --group Wayland --key InputMethod "$_kwin_im_desktop" 2>/dev/null || true
      elif command -v kwriteconfig5 >/dev/null 2>&1; then
        kwriteconfig5 --file "$_kwinrc" --group Wayland --key InputMethod "$_kwin_im_desktop" 2>/dev/null || true
      elif [[ -f "$_kwinrc" ]]; then
        awk -v im="$_kwin_im_desktop" '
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
        ' "$_kwinrc" > "${_kwinrc}.tmp" && mv "${_kwinrc}.tmp" "$_kwinrc"
      else
        printf '[Wayland]\nInputMethod=%s\n' "$_kwin_im_desktop" > "$_kwinrc"
      fi
      chown "$TARGET_UID:$TARGET_GID" "$TARGET_HOME/.config" "$_kwinrc" 2>/dev/null || true
    fi
  fi
  ok "환경변수 및 세션 설정 완료"

  # 3. Fcitx5 설정
  log "[3/4] Fcitx5 프로필·핫키 구성..."
  # 실행 중인 fcitx5가 종료 시 기존 프로필로 덮어쓰는 현상 방지
  local _fcitx5_uid
  _fcitx5_uid=$(id -u "$USER" 2>/dev/null || echo "")
  if [[ -n "$_fcitx5_uid" ]] && command -v pkill >/dev/null 2>&1; then
    pkill -u "$_fcitx5_uid" -x fcitx5 2>/dev/null || true
  elif command -v killall >/dev/null 2>&1; then
    killall -u "$USER" fcitx5 2>/dev/null || true
  fi
  if [[ -n "$_fcitx5_uid" ]] && command -v pgrep >/dev/null 2>&1; then
    local _wi=0
    while pgrep -u "$_fcitx5_uid" -x fcitx5 >/dev/null 2>&1 && [[ $_wi -lt 20 ]]; do
      sleep 0.1 2>/dev/null || sleep 1
      _wi=$((_wi + 1))
    done
    if pgrep -u "$_fcitx5_uid" -x fcitx5 >/dev/null 2>&1; then
      pkill -9 -u "$_fcitx5_uid" -x fcitx5 2>/dev/null || true
      sleep 0.2 2>/dev/null || sleep 1
    fi
  else
    sleep 1
  fi
  local FCITX5_DIR="$TARGET_HOME/.config/fcitx5"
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

  # 4. 자동시작
  log "[4/4] 자동시작 등록..."
  local ADIR="$TARGET_HOME/.config/autostart"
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
  ok "자동시작 등록 완료"

  if [[ -f /etc/config.scm && "$AUTO_YES" != "true" ]] &&      { [[ ! -d /run/current-system/profile/share/fonts ]] || ! find /run/current-system/profile/share/fonts -iname '*noto*cjk*' 2>/dev/null | grep -q .; }; then
    local _CONFIRM_TTY_MODE=""
    if resolve_confirm_tty; then
      echo
      local _gdm_prompt=" 로그인 화면(GDM) 한글 폰트도 지금 자동 적용할까요? (/etc/config.scm 원본 보존 · 수 분 소요) [y/N]: "
      local _gdm_reply=""
      case "$_CONFIRM_TTY_MODE" in
        devtty)
          if [[ -t 1 ]]; then printf "%s" "$_gdm_prompt"
          elif ( : >/dev/tty ) 2>/dev/null; then printf "%s" "$_gdm_prompt" >/dev/tty
          else printf "%s" "$_gdm_prompt" >&2; fi
          IFS= read -r _gdm_reply </dev/tty || _gdm_reply=""
          ;;
        fd0)
          printf "%s" "$_gdm_prompt"
          IFS= read -r _gdm_reply || _gdm_reply=""
          ;;
        fd1)
          printf "%s" "$_gdm_prompt"
          IFS= read -r _gdm_reply <&1 || _gdm_reply=""
          ;;
        fd2)
          printf "%s" "$_gdm_prompt" >&2
          IFS= read -r _gdm_reply <&2 || _gdm_reply=""
          ;;
        path:*)
          local _gdm_tty_path="${_CONFIRM_TTY_MODE#path:}"
          if [[ -t 1 ]]; then printf "%s" "$_gdm_prompt"
          elif [[ -t 2 ]]; then printf "%s" "$_gdm_prompt" >&2
          else printf "%s" "$_gdm_prompt" >"$_gdm_tty_path"; fi
          IFS= read -r _gdm_reply <"$_gdm_tty_path" || _gdm_reply=""
          ;;
      esac
      case "$_gdm_reply" in
        y|Y|yes|YES)
          echo
          cat > /etc/korean-fonts-config.scm <<'EOF'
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
          local _sys_guix_bin="guix" _is_pulled_guix="false"
          if [[ -n "${TARGET_HOME:-}" && -x "$TARGET_HOME/.config/guix/current/bin/guix" ]]; then
            _sys_guix_bin="$TARGET_HOME/.config/guix/current/bin/guix"
            _is_pulled_guix="true"
          elif [[ -x "/root/.config/guix/current/bin/guix" ]]; then
            _sys_guix_bin="/root/.config/guix/current/bin/guix"
            _is_pulled_guix="true"
          elif [[ -x "/run/current-system/profile/bin/guix" ]]; then
            _sys_guix_bin="/run/current-system/profile/bin/guix"
          fi
          local -a _reconf_env=()
          [[ -n "$_guix_env_prefix" ]] && _reconf_env=("LC_MESSAGES=C")
          local _sys_commit=""
          _sys_commit=$(LC_ALL=C "$_sys_guix_bin" system describe 2>/dev/null | awk '
            /^[[:space:]]*guix:[[:space:]]*$/ { in_guix=1; next }
            in_guix && /^[[:space:]]*commit:[[:space:]]*/ { print $2; exit }
            in_guix && /^[[:space:]]*[^[:space:]]+:[[:space:]]*$/ { in_guix=0 }
          ' || true)
          [[ "$_sys_commit" =~ ^[0-9a-f]{40}$ ]] || _sys_commit=""
          local _reconf_ok="false"
          if [[ "$_is_pulled_guix" != "true" && -n "$_sys_commit" ]]; then
            log "현재 시스템 커밋(${_sys_commit:0:7})에 맞춰 guix time-machine으로 /etc/korean-fonts-config.scm 재구성 중 (수 분 소요될 수 있음)..."
            if env ${_reconf_env[@]+"${_reconf_env[@]}"} "$_sys_guix_bin" time-machine --commit="$_sys_commit" -- system reconfigure /etc/korean-fonts-config.scm; then
              _reconf_ok="true"
            fi
          else
            log "guix system reconfigure /etc/korean-fonts-config.scm 실행 중 (수 분 소요될 수 있음)..."
            if env ${_reconf_env[@]+"${_reconf_env[@]}"} "$_sys_guix_bin" system reconfigure /etc/korean-fonts-config.scm; then
              _reconf_ok="true"
            elif [[ -n "$_sys_commit" ]]; then
              warn "기본 reconfigure가 실패하여 현재 시스템 커밋(${_sys_commit:0:7})으로 guix time-machine 재시도 중..."
              if env ${_reconf_env[@]+"${_reconf_env[@]}"} "$_sys_guix_bin" time-machine --commit="$_sys_commit" -- system reconfigure /etc/korean-fonts-config.scm; then
                _reconf_ok="true"
              fi
            fi
          fi
          if [[ "$_reconf_ok" == "true" ]]; then
            ok "로그인 화면(GDM) 한글 폰트 시스템 적용 완료! (/etc/config.scm 원본 보존)"
          else
            warn "guix system reconfigure /etc/korean-fonts-config.scm 실행에 실패했습니다. 원본 /etc/config.scm 은 변경되지 않았습니다."
          fi
          ;;
        *)
          info "로그인 화면(GDM) 폰트 적용을 건너뛰었습니다. 필요 시 'install.sh --gdm-fonts'로 언제든 적용할 수 있습니다."
          ;;
      esac
    fi
  fi

  echo
  echo "============================================================"
  echo " 🎉 Guix System 설치 완료! 재로그인 필요"
  echo " ℹ️  선언적 설정(Guix Home / config.scm) 예시: https://github.com/stream9k/korean_input/blob/main/scripts/guix/guix-declarative.scm"
  echo " 📌 로그인 화면(GDM) 한글 폰트: 만능 스크립트 'install.sh --gdm-fonts' (또는 /etc/korean-fonts-config.scm)로 자동 적용 가능"
  echo " 전환: 한/영 키, 오른쪽 Alt(Alt_R), Ctrl+Space"
  echo " 🔍 미작동 시: 설치 페이지(https://stream9k.github.io/korean_input/)의 3단계(설치 후 검증)를 참고하세요."
  echo "============================================================"
}
main "$@"
