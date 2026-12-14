;; Guix System (선언형으로 적용) Guix 선언적 설정 (home.scm / config.scm · 기본 권장) - 한글 입력기 선언적 설정 가이드
;; ⚠️ 이 파일은 실행 스크립트가 아닙니다.
;; 아래 [방법 1] 또는 [방법 2] 중 하나만 선택해 적용하세요.
;;   • [방법 1] Guix Home (~/home.scm) — 가장 간단 (/etc/config.scm 안 건드리고 이 파일 그대로 저장 후 적용)
;;   • [방법 2] Guix System (/etc/config.scm) — 시스템 전역 + 로그인 화면(GDM) 한글 폰트 포함 (아래 Before→After 참고)

;; ══════════════════════════════════════════════════════════════
;; [방법 1] Guix Home (~/home.scm) — 가장 간단 · 바로 실행 가능
;; ══════════════════════════════════════════════════════════════
;; 경우 A) ~/home.scm 이 아직 없을 때: 이 파일 전체를 그대로 ~/home.scm 으로 저장한 뒤 실행하세요:
;;   curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/guix/guix-declarative.scm -o ~/home.scm
;;   guix home reconfigure ~/home.scm
;;   (또는 install.sh 실행 후 메뉴에서 '1'번 선택 시 자동 생성·실행됩니다)
;;
;; 경우 B) ~/home.scm 이 이미 있을 때:
;;   1) (use-modules ...) 에 (gnu home services) 와 (gnu packages) 추가
;;   2) (packages ...) 안에 아래 6개 패키지 추가
;;   3) (services (list ...)) 안에 아래 (simple-service 'korean-ime-env ...) 블록 복사
;;   4) 적용: guix home reconfigure ~/home.scm (이후 재로그인)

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
  ;; IBus를 선호할 경우 위 목록 대신 아래 5개 패키지 사용:
  ;; '("ibus" "ibus-hangul" "font-google-noto-sans-cjk" "glib:bin" "dconf")

  (services
    (list
      ;; fcitx5 환경변수 (X11 및 범용 데스크톱)
      (simple-service 'korean-ime-env
                      home-environment-variables-service-type
                      '(("XMODIFIERS"    . "@im=fcitx")
                        ("GTK_IM_MODULE" . "fcitx")
                        ("QT_IM_MODULE"  . "fcitx")))
      ;; 참고1: GNOME / KDE Plasma Wayland에서 Qt6(Konsole 등) 네이티브 입력을 우선하려면
      ;;        위 GTK_IM_MODULE / QT_IM_MODULE 대신 '(("XMODIFIERS" . "@im=fcitx") ("QT_IM_MODULES" . "wayland;fcitx")) 사용
      ;; 참고2: IBus 사용 시 반드시 IBUS_COMPONENT_PATH 포함:
      ;;        '(("IBUS_COMPONENT_PATH" . "$HOME/.guix-home/profile/share/ibus/component:/run/current-system/profile/share/ibus/component")
      ;;          ("XMODIFIERS"          . "@im=ibus")
      ;;          ("GTK_IM_MODULE"       . "ibus")
      ;;          ("QT_IM_MODULE"        . "ibus"))
      )))

;; ══════════════════════════════════════════════════════════════
;; [방법 2] Guix System (/etc/config.scm) — Before → After 비교
;; ══════════════════════════════════════════════════════════════
;; 1) 파일 열기: sudo nano /etc/config.scm
;;
;; 2) 기존 파일(Before)의 전형적인 형태:
;;   (use-modules (gnu))
;;   (operating-system ...
;;     (packages (append (list ...) %base-packages))
;;     (services (append (list (service gnome-desktop-service-type) ...) %desktop-services)))
;;
;; 3) 수정 후(After) — 아래 ';; ◀ 추가' 표시된 3군데만 정확한 위치에 넣으세요!
;;   (use-modules (gnu)
;;                (gnu services)   ;; ◀ 추가
;;                (gnu packages))  ;; ◀ 추가
;;
;;   ;; ⚠️ 주의: (specifications->packages ...)는 반드시 (list ...) 바깥, %base-packages 앞에 넣으세요!
;;   ;;          ((list ...) 안에 넣으면 리스트가 중첩되어 에러가 납니다)
;;   (packages
;;     (append
;;       (list ...)
;;       (specifications->packages  ;; ◀ 추가
;;         '("fcitx5" "fcitx5-hangul" "fcitx5-gtk" "fcitx5-qt" "fcitx5-configtool" "font-google-noto-sans-cjk"))
;;       %base-packages))
;;   ;; (참고: 기존 파일이 단순형 (packages %base-packages) 라면 → (packages (append (specifications->packages '(...)) %base-packages)) )
;;
;;   ;; ⚠️ 주의: (simple-service ...)는 반드시 (list ...) 안쪽에 넣으세요!
;;   (services
;;     (append
;;       (list
;;         ...
;;         (simple-service 'korean-ime-session-env  ;; ◀ 추가
;;                         session-environment-service-type
;;                         '(("XMODIFIERS"    . "@im=fcitx")
;;                           ("GTK_IM_MODULE" . "fcitx")
;;                           ("QT_IM_MODULE"  . "fcitx"))))
;;       %desktop-services))
;;   ;; (참고: 기존 파일이 단순형 (services %desktop-services) 라면 → (services (append (list (simple-service ...)) %desktop-services)) )
;;
;; 4) 저장 후 적용:
;;   sudo guix system reconfigure /etc/config.scm
;;   (재부팅 또는 재로그인 후 fcitx5-configtool 에서 Hangul 입력기 확인)

;; ─── 대안 (선언적 재구성이 어렵거나 즉시 테스트가 필요할 때) ───
;; install.sh 실행 후 메뉴에서 '2'번(명령형 즉시 설치)을 선택하거나 아래 스크립트를 사용하세요:
;;   curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/guix/guix-desktop.sh | sudo bash
