#!/usr/bin/env bash
# ============================================================================
# experimental/lordos-hangul-test.sh
#
# LordOS 환경에서 XKB evdev 한영키/한자키(108->HNGL, 105->HJCV) 패치와
# 내장 한글 입력기(ime.c) / fcitx5(디시 글 방식) 동작 여부를 실험하기 위한
# 독립 테스트 및 롤백 스크립트입니다.
#
# 주의: 기존 install.sh 및 공식 지원 스크립트와는 별도의 실험용 도구입니다.
# ============================================================================

set -euo pipefail

MODE=""
SYSTEM_EVDEV=false
INTERACTIVE_SYSTEM_ASK=true

# ----------------------------------------------------------------------------
# 사용자 / 권한 헬퍼
# ----------------------------------------------------------------------------
detect_target_user() {
  if [[ -n "${SUDO_USER:-}" && "${SUDO_USER}" != "root" ]]; then
    TARGET_USER="$SUDO_USER"
  else
    TARGET_USER="$(id -un)"
  fi

  TARGET_HOME="$(getent passwd "$TARGET_USER" 2>/dev/null | cut -d: -f6 || true)"
  if [[ -z "$TARGET_HOME" ]]; then
    if [[ "$TARGET_USER" == "root" ]]; then
      TARGET_HOME="/root"
    else
      TARGET_HOME="${HOME:-/home/$TARGET_USER}"
    fi
  fi

  TARGET_UID="$(id -u "$TARGET_USER")"
  TARGET_GID="$(id -g "$TARGET_USER")"
}

run_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  else
    if ! command -v sudo >/dev/null 2>&1; then
      echo "❌ sudo 명령어를 찾을 수 없습니다. root 권한으로 실행하거나 sudo를 설치하세요." >&2
      exit 1
    fi
    sudo "$@"
  fi
}

fix_owner() {
  local p
  if [[ "$(id -u)" -eq 0 ]]; then
    for p in "$@"; do
      [[ -e "$p" ]] && chown -R "${TARGET_UID}:${TARGET_GID}" "$p" 2>/dev/null || true
    done
  fi
}

run_as_target() {
  if [[ "$(id -u)" -eq 0 && "$TARGET_USER" != "root" ]]; then
    if command -v sudo >/dev/null 2>&1; then
      sudo -u "$TARGET_USER" HOME="$TARGET_HOME" "$@"
    else
      su -s /bin/bash "$TARGET_USER" -c "$(printf '%q ' "$@")"
    fi
  else
    "$@"
  fi
}

usage() {
  cat <<'EOF'
사용법:
  bash experimental/lordos-hangul-test.sh [옵션]

옵션:
  --mode=MODE       실행 모드 지정:
                      builtin  (또는 1) : LordOS 내장 한글 IME + XKB evdev 키코드 패치
                      fcitx5   (또는 2) : 디시 글 방식 fcitx5 + XKB evdev 실험 (전역 환경변수 미수정)
                      evdev    (또는 3) : XKB evdev 키코드 패치만 단독 적용
                      rollback (또는 4) : 실험 변경 사항 모두 원상복구
                      diag     (또는 5) : 현재 LordOS / XKB / IME 환경 진단 출력
  --mode MODE       --mode=MODE 와 동일
  --system-evdev    ~/.config/xkb/keycodes/evdev 외에 /usr/share/X11/xkb/keycodes/evdev 도
                    백업 후 직접 패치 (lord-server가 사용자 HOME의 xkb를 읽지 않을 때 대비)
  -h, --help        도움말 출력

예시:
  curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/experimental/lordos-hangul-test.sh | bash
  curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/experimental/lordos-hangul-test.sh | bash -s -- --mode=builtin --system-evdev
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --mode=*)
        MODE="${1#--mode=}"
        INTERACTIVE_SYSTEM_ASK=false
        ;;
      --mode)
        if [[ $# -lt 2 ]]; then
          echo "❌ --mode 옵션에 값이 필요합니다." >&2
          exit 1
        fi
        MODE="$2"
        INTERACTIVE_SYSTEM_ASK=false
        shift
        ;;
      --system-evdev)
        SYSTEM_EVDEV=true
        INTERACTIVE_SYSTEM_ASK=false
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "❌ 알 수 없는 옵션: $1" >&2
        usage
        exit 1
        ;;
    esac
    shift
  done
}

normalize_mode() {
  case "$1" in
    1|builtin) echo "builtin" ;;
    2|fcitx5)  echo "fcitx5" ;;
    3|evdev)   echo "evdev" ;;
    4|rollback) echo "rollback" ;;
    5|diag)    echo "diag" ;;
    *)
      echo ""
      ;;
  esac
}

# ----------------------------------------------------------------------------
# XKB evdev 패치 로직
# ----------------------------------------------------------------------------
patch_evdev_file() {
  local src="$1"
  local dst="$2"
  local tmp
  tmp="$(mktemp)"

  awk '
    BEGIN {
      in_evdev = 0
      patched_evdev = 0
      seen_hngl = 0
      seen_hjcv = 0
    }
    {
      # CRLF 방어
      sub(/\r$/, "")
    }
    /^[[:space:]]*(default[[:space:]]+)?xkb_keycodes[[:space:]]+"evdev"[[:space:]]*\{/ {
      in_evdev = 1
      print
      next
    }
    in_evdev && /^[[:space:]]*<RALT>[[:space:]]*=[[:space:]]*108;/ {
      print "    // <RALT> = 108; // disabled by lordos-hangul-test"
      next
    }
    in_evdev && /^[[:space:]]*<RCTL>[[:space:]]*=[[:space:]]*105;/ {
      print "    // <RCTL> = 105; // disabled by lordos-hangul-test"
      next
    }
    in_evdev && /^[[:space:]]*<HNGL>[[:space:]]*=/ {
      print "    <HNGL> = 108; // remapped from RALT by lordos-hangul-test"
      seen_hngl = 1
      next
    }
    in_evdev && /^[[:space:]]*<HJCV>[[:space:]]*=/ {
      print "    <HJCV> = 105; // remapped from RCTL by lordos-hangul-test"
      seen_hjcv = 1
      next
    }
    in_evdev && /^[[:space:]]*\};/ {
      if (!patched_evdev) {
        if (!seen_hngl) {
          print "    <HNGL> = 108; // added from RALT by lordos-hangul-test"
          seen_hngl = 1
        }
        if (!seen_hjcv) {
          print "    <HJCV> = 105; // added from RCTL by lordos-hangul-test"
          seen_hjcv = 1
        }
        patched_evdev = 1
      }
      in_evdev = 0
      print
      next
    }
    {
      print
    }
  ' "$src" > "$tmp"

  if [[ "$dst" == /usr/* || "$dst" == /etc/* || "$dst" == /lib/* ]]; then
    run_root install -m 644 "$tmp" "$dst"
  else
    mkdir -p "$(dirname "$dst")"
    cp -f "$tmp" "$dst"
    chmod 644 "$dst"
    fix_owner "$(dirname "$dst")" "$dst"
  fi
  rm -f "$tmp"

  echo "   ↳ 패치 결과 ($dst):"
  grep -nE '<(RALT|RCTL|HNGL|HJCV)>' "$dst" | sed 's/^/      /' || true
}

apply_xkb_evdev() {
  local sys_evdev="/usr/share/X11/xkb/keycodes/evdev"
  local sys_bak="/usr/share/X11/xkb/keycodes/evdev.lordos-test.bak"
  local user_evdev="$TARGET_HOME/.config/xkb/keycodes/evdev"

  if [[ ! -f "$sys_evdev" ]]; then
    echo "❌ $sys_evdev 파일이 존재하지 않습니다. (xkb-data 패키지가 필요합니다)" >&2
    exit 1
  fi

  local src_evdev="$sys_evdev"
  if [[ -f "$sys_bak" ]]; then
    src_evdev="$sys_bak"
  fi

  echo "🔧 1) 사용자 XKB evdev 패치 적용: $user_evdev"
  mkdir -p "$TARGET_HOME/.config/xkb/keycodes"
  fix_owner "$TARGET_HOME/.config" "$TARGET_HOME/.config/xkb"
  patch_evdev_file "$src_evdev" "$user_evdev"
  fix_owner "$TARGET_HOME/.config/xkb"

  if [[ "$SYSTEM_EVDEV" == "true" ]]; then
    echo "🔧 2) 시스템 XKB evdev 패치 적용: $sys_evdev"
    if [[ ! -f "$sys_bak" ]]; then
      run_root cp -a "$sys_evdev" "$sys_bak"
      echo "   ↳ 원본 백업 완료: $sys_bak"
    else
      echo "   ↳ 기존 백업 사용: $sys_bak"
    fi
    patch_evdev_file "$sys_bak" "$sys_evdev"
  else
    echo "ℹ️  시스템 파일($sys_evdev)은 건드리지 않았습니다."
    echo "   만약 lord-server가 ~/.config/xkb 를 읽지 않는다면 --system-evdev 옵션으로 다시 실행해 보세요."
  fi
}

# ----------------------------------------------------------------------------
# 진단 모드 (diag)
# ----------------------------------------------------------------------------
run_diag() {
  echo "============================================================"
  echo " LordOS 한글 / XKB / IME 환경 진단"
  echo "============================================================"
  echo "• 대상 사용자: $TARGET_USER (uid=$TARGET_UID, home=$TARGET_HOME)"
  if [[ -r /etc/os-release ]]; then
    echo "• OS 정보:"
    grep -E '^(NAME|ID|VERSION_ID|PRETTY_NAME)=' /etc/os-release | sed 's/^/   /' || true
  fi

  echo ""
  echo "• lord-server / lord-sessiond 프로세스:"
  ps -eo user,pid,args | grep -E '[l]ord-server|[l]ord-sessiond' | sed 's/^/   /' || echo "   (실행 중인 프로세스 없음)"

  echo ""
  echo "• 현재 세션 환경변수:"
  for v in XDG_SESSION_TYPE WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP GTK_IM_MODULE QT_IM_MODULE XMODIFIERS XKB_DEFAULT_LAYOUT XKB_DEFAULT_OPTIONS; do
    printf "   %-20s = %s\n" "$v" "${!v-<unset>}"
  done

  echo ""
  echo "• /usr/share/X11/xkb/keycodes/evdev 상태:"
  if [[ -f /usr/share/X11/xkb/keycodes/evdev ]]; then
    grep -nE '<(RALT|RCTL|HNGL|HJCV)>' /usr/share/X11/xkb/keycodes/evdev | sed 's/^/   /' || echo "   (매칭 라인 없음)"
  else
    echo "   (파일 없음)"
  fi
  if [[ -f /usr/share/X11/xkb/keycodes/evdev.lordos-test.bak ]]; then
    echo "   [백업 존재] /usr/share/X11/xkb/keycodes/evdev.lordos-test.bak"
  fi

  echo ""
  echo "• $TARGET_HOME/.config/xkb/keycodes/evdev 상태:"
  if [[ -f "$TARGET_HOME/.config/xkb/keycodes/evdev" ]]; then
    grep -nE '<(RALT|RCTL|HNGL|HJCV)>' "$TARGET_HOME/.config/xkb/keycodes/evdev" | sed 's/^/   /' || echo "   (매칭 라인 없음)"
  else
    echo "   (파일 없음)"
  fi

  echo ""
  echo "• $TARGET_HOME/.config/lordos/settings.json (keyboards / keyboardIndex):"
  local sjson="$TARGET_HOME/.config/lordos/settings.json"
  if [[ -f "$sjson" ]]; then
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$sjson" <<'PYEOF'
import json, sys
try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        d = json.load(f)
    print("   keyboards     =", json.dumps(d.get("keyboards"), ensure_ascii=False))
    print("   keyboardIndex =", json.dumps(d.get("keyboardIndex"), ensure_ascii=False))
except Exception as e:
    print("   JSON 파싱 오류:", e)
PYEOF
    else
      grep -nE '"keyboard' "$sjson" | sed 's/^/   /' || echo "   (키보드 항목 없음)"
    fi
  else
    echo "   (settings.json 파일 없음)"
  fi

  echo ""
  echo "• fcitx5 설치 및 실행 상태:"
  if command -v fcitx5 >/dev/null 2>&1; then
    echo "   fcitx5 경로: $(command -v fcitx5)"
    dpkg -l 'fcitx5*' 2>/dev/null | awk '/^ii/{print "   " $2 " (" $3 ")"}' || true
    pgrep -af '[f]citx5' | sed 's/^/   실행 중: /' || echo "   실행 중인 fcitx5 없음"
  else
    echo "   fcitx5 미설치"
  fi
  echo "============================================================"
}

# ----------------------------------------------------------------------------
# 모드 1: LordOS 내장 한글 IME + XKB evdev 키코드 패치
# ----------------------------------------------------------------------------
update_lordos_settings_hangul() {
  local cfg_dir="$TARGET_HOME/.config/lordos"
  local sjson="$cfg_dir/settings.json"
  local sbak="$cfg_dir/settings.json.lordos-test.bak"

  mkdir -p "$cfg_dir"
  fix_owner "$TARGET_HOME/.config" "$cfg_dir"

  if [[ -f "$sjson" && ! -f "$sbak" ]]; then
    cp -a "$sjson" "$sbak"
    echo "💾 기존 settings.json 백업 완료: $sbak"
  fi

  if command -v python3 >/dev/null 2>&1; then
    python3 - "$sjson" <<'PYEOF'
import json, os, sys

path = sys.argv[1]
data = {}
if os.path.exists(path):
    with open(path, "r", encoding="utf-8") as f:
        raw = f.read().strip()
        if raw:
            data = json.loads(raw)

kbs = data.get("keyboards")
if not isinstance(kbs, list) or len(kbs) == 0:
    kbs = [
        {"layout": "us", "variant": ""},
        {"layout": "us", "variant": "", "ime": "hangul"},
    ]
else:
    has_hangul = any(isinstance(x, dict) and x.get("ime") == "hangul" for x in kbs)
    if not has_hangul:
        kbs.append({"layout": "us", "variant": "", "ime": "hangul"})

data["keyboards"] = kbs
if "keyboardIndex" not in data:
    data["keyboardIndex"] = 0

with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
print("   ↳ python3로 settings.json 업데이트 완료:", json.dumps(kbs, ensure_ascii=False))
PYEOF
  elif command -v jq >/dev/null 2>&1; then
    local tmp
    tmp="$(mktemp)"
    if [[ -f "$sjson" ]]; then
      jq '
        .keyboards = (
          if (.keyboards | type) == "array" and (.keyboards | length) > 0 then
            if any(.keyboards[]; .ime == "hangul") then .keyboards
            else .keyboards + [{"layout":"us","variant":"","ime":"hangul"}]
            end
          else
            [{"layout":"us","variant":""},{"layout":"us","variant":"","ime":"hangul"}]
          end
        )
        | .keyboardIndex = (.keyboardIndex // 0)
      ' "$sjson" > "$tmp"
    else
      cat <<'EOF' > "$tmp"
{
  "keyboards": [
    { "layout": "us", "variant": "" },
    { "layout": "us", "variant": "", "ime": "hangul" }
  ],
  "keyboardIndex": 0
}
EOF
    fi
    mv -f "$tmp" "$sjson"
    echo "   ↳ jq로 settings.json 업데이트 완료"
  else
    echo "⚠️  python3 와 jq가 모두 없어 settings.json을 자동 수정하지 못했습니다."
    echo "   아래 내용을 $sjson 의 최상위 JSON 객체에 직접 추가하세요:"
    echo '   "keyboards": [{"layout":"us","variant":""},{"layout":"us","variant":"","ime":"hangul"}], "keyboardIndex": 0'
  fi

  fix_owner "$cfg_dir"
}

mode_builtin() {
  echo "============================================================"
  echo " [모드 1] LordOS 내장 한글 IME + XKB evdev 키코드 패치"
  echo "============================================================"

  if ! dpkg -s fonts-noto-cjk >/dev/null 2>&1; then
    echo "📦 fonts-noto-cjk 설치 중..."
    run_root apt-get update
    run_root apt-get install -y fonts-noto-cjk
  else
    echo "✅ fonts-noto-cjk 이미 설치되어 있습니다."
  fi

  echo "🔧 LordOS settings.json에 내장 hangul 키보드 추가 중..."
  update_lordos_settings_hangul

  apply_xkb_evdev

  cat <<'EOF'

============================================================
 ✅ [모드 1] 적용 완료! 재로그인(또는 재부팅) 후 아래 순서대로 테스트하세요:
============================================================
 1) 상단 메뉴 바에 키보드 표시(US / 한)가 나타나는지 확인
 2) 오른쪽 Alt(한영키)를 눌렀을 때 키보드 상태/한글 전환 반응 확인
    (참고: LordOS 기본 소스에서는 Alt_R / Hangul 키가 전환 단축키로 매핑되어
     있지 않아 무반응일 수 있습니다 — 키코드 패치 영향 확인용)
 3) LordOS 내장 키보드 전환 단축키 테스트:
      • Ctrl + Alt + Space
      • Meta(❖) + Alt + Space
 4) 상단 바의 키보드 아이콘(US ↔ 한)을 마우스로 클릭해 '한'으로 바꾼 뒤:
      • LordOS 기본 앱(터미널, 메모 등)에서 한글 자모 조합이 되는지 확인
      • GTK3 / GTK4 / Qt6 리눅스 앱에서 한글 입력이 되는지 확인

 * 만약 재로그인 후에도 XKB 키코드가 안 바뀐 것 같다면:
   --system-evdev 옵션을 붙여 다시 실행한 뒤 재부팅해서 비교해보세요.
============================================================
EOF
}

# ----------------------------------------------------------------------------
# 모드 2: 디시 글 방식 fcitx5 + XKB evdev 실험
# ----------------------------------------------------------------------------
write_fcitx5_configs() {
  local fdir="$TARGET_HOME/.config/fcitx5"
  local fprofile="$fdir/profile"
  local fconfig="$fdir/config"

  mkdir -p "$fdir"
  fix_owner "$TARGET_HOME/.config" "$fdir"

  if [[ -f "$fprofile" && ! -f "${fprofile}.lordos-test.bak" ]]; then
    cp -a "$fprofile" "${fprofile}.lordos-test.bak"
    echo "💾 기존 fcitx5 profile 백업: ${fprofile}.lordos-test.bak"
  fi
  if [[ -f "$fconfig" && ! -f "${fconfig}.lordos-test.bak" ]]; then
    cp -a "$fconfig" "${fconfig}.lordos-test.bak"
    echo "💾 기존 fcitx5 config 백업: ${fconfig}.lordos-test.bak"
  fi

  cat <<'EOF' > "$fprofile"
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=hangul

[Groups/0/Items/0]
Name=keyboard-us
Layout=

[Groups/0/Items/1]
Name=hangul
Layout=

[GroupOrder]
0=Default
EOF

  cat <<'EOF' > "$fconfig"
[Hotkey]
EnumerateWithTriggerKeys=True
EnumerateForwardKeys=
EnumerateBackwardKeys=
EnumerateSkipFirst=False

[Hotkey/TriggerKeys]
0=Hangul
1=Alt_R
2=Control+space
3=Shift+space

[Behavior]
ActiveByDefault=False
ShareInputState=No
PreeditEnabledByDefault=True
ShowInputMethodInformation=True
showInputMethodInformationWhenFocusIn=False
CompactInputMethodInformation=True
ShowFirstInputMethodInformation=True
DefaultPageSize=5
OverrideXkbOption=False
CustomXkbOption=
EOF

  fix_owner "$fdir"
  echo "✅ fcitx5 profile / config 생성 완료 ($fdir)"
}

mode_fcitx5() {
  echo "============================================================"
  echo " [모드 2] 디시 글 방식 fcitx5 + XKB evdev 실험"
  echo " (전역 환경변수 /etc/environment, environment.d 는 건드리지 않음)"
  echo "============================================================"

  local pkgs=(
    fcitx5
    fcitx5-hangul
    fcitx5-configtool
    fcitx5-frontend-gtk3
    fcitx5-frontend-gtk4
    fcitx5-frontend-qt5
    fcitx5-frontend-qt6
    fonts-noto-cjk
  )
  echo "📦 fcitx5 및 프론트엔드/한글 폰트 설치 중..."
  run_root apt-get update
  if ! run_root apt-get install -y "${pkgs[@]}"; then
    echo "⚠️  일부 패키지 일괄 설치 실패 — 가용 패키지만 개별 확인하여 설치합니다."
    local p
    for p in "${pkgs[@]}"; do
      if apt-cache show "$p" >/dev/null 2>&1; then
        run_root apt-get install -y "$p" || true
      else
        echo "   (저장소에 없음: $p)"
      fi
    done
  fi

  apply_xkb_evdev
  write_fcitx5_configs

  echo ""
  echo "🚀 현재 세션에서 fcitx5 백그라운드 시작 시도 중..."
  if [[ -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]; then
    run_as_target pkill -x fcitx5 2>/dev/null || true
    run_as_target fcitx5 -dr >/dev/null 2>&1 &
    sleep 1
    if pgrep -u "$TARGET_UID" -x fcitx5 >/dev/null 2>&1; then
      echo "✅ fcitx5 실행 확인됨 (pid: $(pgrep -u "$TARGET_UID" -x fcitx5 | tr '\n' ' '))"
    else
      echo "⚠️  fcitx5가 바로 종료되었거나 시작되지 않았습니다. 터미널에서 직접 'fcitx5 -dr' 실행 로그를 확인해보세요."
    fi
  else
    echo "ℹ️  디스플레이 세션 변수가 없어 자동 실행은 건너뛰었습니다. 세션 안에서 'fcitx5 -dr'을 실행하세요."
  fi

  cat <<'EOF'

============================================================
 ✅ [모드 2] fcitx5 실험 준비 완료! 아래 A / B 두 가지 방식으로 비교 테스트하세요:
============================================================
 먼저 fcitx5 데몬이 떠 있는지 확인하고, 안 떠 있으면 직접 실행하세요:
   fcitx5 -dr

 [테스트 A] 디시 글 방식 그대로 (환경변수 없이 실행):
   fcitx5-configtool   # 설정창이 열리고 keyboard-us + hangul 확인
   gedit               # 또는 firefox, mousepad 등 일반 앱 실행 후 한영키/Ctrl+Space 테스트

 [테스트 B] 환경변수를 강제로 줘서 D-Bus 우회 접속되는지 비교:
   GTK_IM_MODULE=fcitx QT_IM_MODULE=fcitx XMODIFIERS=@im=fcitx gedit
   GTK_IM_MODULE=fcitx QT_IM_MODULE=fcitx XMODIFIERS=@im=fcitx mousepad

 참고:
   lord-server가 input-method-v2 프로토콜을 제공하지 않기 때문에
   테스트 A는 무반응이고 테스트 B(일부 비샌드박스 GTK/Qt 앱)만 될 가능성이 높습니다.
   두 방식의 실제 동작 차이를 확인한 뒤, 롤백하려면 --mode=rollback 을 실행하세요.
============================================================
EOF
}

# ----------------------------------------------------------------------------
# 모드 3: XKB evdev 키코드 패치만 단독 적용
# ----------------------------------------------------------------------------
mode_evdev_only() {
  echo "============================================================"
  echo " [모드 3] XKB evdev 키코드 패치만 단독 적용"
  echo "============================================================"
  apply_xkb_evdev
  echo ""
  echo "✅ XKB evdev 패치만 적용 완료되었습니다. 재로그인 후 키 인식을 확인하세요."
}

# ----------------------------------------------------------------------------
# 모드 4: 롤백
# ----------------------------------------------------------------------------
mode_rollback() {
  echo "============================================================"
  echo " [모드 4] LordOS 한글 실험 변경 사항 원상복구"
  echo "============================================================"

  local user_evdev="$TARGET_HOME/.config/xkb/keycodes/evdev"
  if [[ -f "$user_evdev" ]]; then
    rm -f "$user_evdev"
    echo "🗑️  삭제: $user_evdev"
    rmdir "$TARGET_HOME/.config/xkb/keycodes" 2>/dev/null || true
    rmdir "$TARGET_HOME/.config/xkb" 2>/dev/null || true
  fi

  local sys_evdev="/usr/share/X11/xkb/keycodes/evdev"
  local sys_bak="/usr/share/X11/xkb/keycodes/evdev.lordos-test.bak"
  if [[ -f "$sys_bak" ]]; then
    run_root mv -f "$sys_bak" "$sys_evdev"
    echo "♻️  원복: $sys_evdev"
  fi

  local sjson="$TARGET_HOME/.config/lordos/settings.json"
  local sbak="$TARGET_HOME/.config/lordos/settings.json.lordos-test.bak"
  if [[ -f "$sbak" ]]; then
    mv -f "$sbak" "$sjson"
    fix_owner "$sjson"
    echo "♻️  원복: $sjson"
  fi

  local fdir="$TARGET_HOME/.config/fcitx5"
  local f
  for f in profile config; do
    if [[ -f "$fdir/${f}.lordos-test.bak" ]]; then
      mv -f "$fdir/${f}.lordos-test.bak" "$fdir/$f"
      fix_owner "$fdir/$f"
      echo "♻️  원복: $fdir/$f"
    fi
  done

  if pgrep -u "$TARGET_UID" -x fcitx5 >/dev/null 2>&1; then
    run_as_target pkill -x fcitx5 2>/dev/null || true
    echo "🛑 실행 중인 fcitx5 프로세스 종료"
  fi

  echo ""
  echo "✅ 롤백 완료! (apt로 설치한 fcitx5 / fonts-noto-cjk 패키지는 남겨두었습니다.)"
  echo "   세션에 완전히 반영하려면 재로그인하세요."
}

# ----------------------------------------------------------------------------
# 대화형 메뉴
# ----------------------------------------------------------------------------
interactive_menu() {
  if [[ ! -r /dev/tty ]]; then
    echo "ℹ️  대화형 입력(/dev/tty)을 사용할 수 없습니다. --mode 옵션을 지정하세요."
    usage
    exit 1
  fi

  echo "============================================================"
  echo " LordOS 한글 입력 & XKB evdev 키코드 실험 스크립트"
  echo " (대상 사용자: $TARGET_USER)"
  echo "============================================================"
  echo "  1) [내장 IME + XKB 패치] LordOS settings.json에 hangul 추가 + evdev 패치"
  echo "  2) [fcitx5 + XKB 패치]   디시 글 방식 fcitx5 실험 (전역 환경변수 미수정)"
  echo "  3) [XKB 패치만]          evdev 키코드 패치만 적용 (108->HNGL, 105->HJCV)"
  echo "  4) [원상복구 (Rollback)] 백업 파일로 모두 되돌리기"
  echo "  5) [환경 진단 (Diag)]    현재 프로세스, 환경변수, evdev, settings.json 확인"
  echo "  q) 종료"
  echo "------------------------------------------------------------"
  printf "선택 [1-5, q]: " > /dev/tty
  local choice=""
  IFS= read -r choice < /dev/tty || exit 1

  case "$choice" in
    q|Q)
      echo "종료합니다."
      exit 0
      ;;
    *)
      MODE="$(normalize_mode "$choice")"
      if [[ -z "$MODE" ]]; then
        echo "❌ 잘못된 선택입니다: $choice"
        exit 1
      fi
      ;;
  esac

  if [[ "$INTERACTIVE_SYSTEM_ASK" == "true" && ( "$MODE" == "builtin" || "$MODE" == "fcitx5" || "$MODE" == "evdev" ) ]]; then
    printf "/usr/share/X11/xkb/keycodes/evdev 시스템 파일도 함께 백업 후 패치할까요? [y/N]: " > /dev/tty
    local ans=""
    IFS= read -r ans < /dev/tty || ans="n"
    case "$ans" in
      y|Y|yes|YES)
        SYSTEM_EVDEV=true
        ;;
    esac
  fi
}

# ----------------------------------------------------------------------------
# 메인
# ----------------------------------------------------------------------------
main() {
  detect_target_user
  parse_args "$@"

  if [[ -n "$MODE" ]]; then
    MODE="$(normalize_mode "$MODE")"
    if [[ -z "$MODE" ]]; then
      echo "❌ 지원하지 않는 --mode 값입니다." >&2
      usage
      exit 1
    fi
  else
    interactive_menu
  fi

  case "$MODE" in
    builtin)  mode_builtin ;;
    fcitx5)   mode_fcitx5 ;;
    evdev)    mode_evdev_only ;;
    rollback) mode_rollback ;;
    diag)     run_diag ;;
  esac
}

main "$@"
