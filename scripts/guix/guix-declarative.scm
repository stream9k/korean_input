;; Guix System (스크린샷 참조) Guix 선언적 설정 (home.scm / config.scm · 기본 권장) - 한글 입력기 선언적 설정 예시
;; 이 파일은 실행 스크립트가 아닙니다.
;; GNU Guix의 선언적 방식(Guix Home의 home.scm 또는 Guix System의 /etc/config.scm)에
;; 맞게 필요한 블록을 병합해 사용하세요. (/etc/environment를 직접 편집하지 않는 정석 방식)

;; ══════════════════════════════════════════════════════════════
;; [방법 1] Guix Home (home.scm, 권장)
;; ══════════════════════════════════════════════════════════════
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
  ;; IBus를 선호할 경우 위 목록 대신 아래 패키지를 사용할 수 있습니다:
  ;; '("ibus" "ibus-hangul" "font-google-noto-sans-cjk" "glib:bin" "dconf")

  (services
    (list
      ;; X11 및 범용 데스크톱용 입력기 환경변수
      (simple-service 'korean-ime-env
                      home-environment-variables-service-type
                      '(("XMODIFIERS"    . "@im=fcitx")
                        ("GTK_IM_MODULE" . "fcitx")
                        ("QT_IM_MODULE"  . "fcitx")))
      ;; 참고: GNOME / KDE Plasma Wayland에서 Qt6(Konsole 등) 네이티브 입력을 우선하려면
      ;; 위 GTK_IM_MODULE / QT_IM_MODULE 대신 아래 조합을 사용하세요:
      ;; '(("XMODIFIERS"    . "@im=fcitx")
      ;;   ("QT_IM_MODULES" . "wayland;fcitx"))
      )))

;; ══════════════════════════════════════════════════════════════
;; [방법 2] Guix System (/etc/config.scm, 시스템 전역 / GDM 한글 폰트)
;; ══════════════════════════════════════════════════════════════
;; 로그인 화면(GDM)에서 한글이 네모(□)로 깨지는 것을 막거나 시스템 전역 환경변수를
;; 선언하려면 /etc/config.scm 의 (operating-system ...) 안에 아래 내용을 병합하세요:
;;
;; (use-modules (gnu)
;;              (gnu services))
;;
;; (operating-system
;;   ...
;;   (packages
;;     (append
;;       (map specification->package '("font-google-noto-sans-cjk"))
;;       %base-packages))
;;   (services
;;     (append
;;       (list
;;         ;; 시스템 전역 세션 환경변수 (Guix가 /etc/environment를 선언적으로 생성)
;;         (simple-service 'korean-ime-session-env
;;                         session-environment-service-type
;;                         '(("XMODIFIERS"    . "@im=fcitx")
;;                           ("GTK_IM_MODULE" . "fcitx")
;;                           ("QT_IM_MODULE"  . "fcitx"))))
;;       %desktop-services)))

;; ─── 적용 방법 ───
;; 1. Guix Home:   guix home reconfigure ~/home.scm
;; 2. Guix System: sudo guix system reconfigure /etc/config.scm
;; 3. 재로그인(또는 재부팅) 후 fcitx5-configtool 에서 Hangul 입력기 확인

;; ─── 대안 (선언적 재구성이 어렵거나 즉시 테스트가 필요할 때) ───
;; 선언적 설정이 바로 적용되지 않거나 임시로 즉시 한글 입력을 켜고 싶다면,
;; 명령형 즉시 설치 스크립트(guix install + ~/.bash_profile)를 대안으로 사용할 수 있습니다:
;;   curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/guix/guix-desktop.sh | sudo bash
;;   또는 만능 스크립트: install.sh --imperative
