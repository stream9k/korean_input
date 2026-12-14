;; Guix System Guix 선언적 설정 (home.scm / config.scm · 기본 권장) - 한글 입력기 선언적 설정 가이드
;; ⚠️ 이 파일은 실행 스크립트가 아닙니다.
;; 아래 [방법 A] 또는 [방법 B] 중 하나만 골라 해당 파일에 적용하세요.
;;   • [방법 A] /etc/config.scm 수정 (가장 쉬움 · 기본 Guix System 추천 · GDM 한글 폰트 포함)
;;   • [방법 B] ~/home.scm 새로 만들기 또는 수정 (Guix Home 사용자용)

;; ══════════════════════════════════════════════════════════════
;; [방법 A] 대상 파일: /etc/config.scm  (기본 Guix System 추천)
;; ══════════════════════════════════════════════════════════════
;; 1단계: 편집기로 시스템 설정 파일을 엽니다.
;;   sudo nano /etc/config.scm
;;
;; 2단계: 파일 맨 위 (use-modules ...) 안에 아래 두 모듈이 있는지 확인하고, 없으면 추가합니다.
;;   (gnu services)
;;   (gnu packages)
;;
;; 3단계: (operating-system ...) 안의 (packages ...) 블록을 찾아 %base-packages 앞쪽에 추가합니다.
;;   (packages
;;     (append
;;       (specifications->packages
;;         '("fcitx5"
;;           "fcitx5-hangul"
;;           "fcitx5-gtk"
;;           "fcitx5-qt"
;;           "fcitx5-configtool"
;;           "font-google-noto-sans-cjk"))
;;       ;; (IBus 사용 시 위 목록 대신 아래 목록 사용)
;;       ;; (specifications->packages '("ibus" "ibus-hangul" "font-google-noto-sans-cjk" "glib:bin" "dconf"))
;;       %base-packages))
;;
;; 4단계: (operating-system ...) 안의 (services ...) 블록을 찾아 %desktop-services 앞쪽에 추가합니다.
;;   (services
;;     (append
;;       (list
;;         (simple-service 'korean-ime-session-env
;;                         session-environment-service-type
;;                         '(("XMODIFIERS"    . "@im=fcitx")
;;                           ("GTK_IM_MODULE" . "fcitx")
;;                           ("QT_IM_MODULE"  . "fcitx")))
;;         ;; 참고: GNOME / KDE Plasma Wayland에서 Qt6(Konsole 등) 네이티브 입력을 우선하려면
;;         ;; 위 GTK_IM_MODULE / QT_IM_MODULE 대신 아래 조합을 사용하세요:
;;         ;; '(("XMODIFIERS"    . "@im=fcitx")
;;         ;;   ("QT_IM_MODULES" . "wayland;fcitx"))
;;         )
;;       %desktop-services))
;;
;; 5단계: 저장 후 아래 명령을 실행하고 재부팅(또는 재로그인)합니다.
;;   sudo guix system reconfigure /etc/config.scm
;;   (이후 fcitx5-configtool 에서 Hangul 입력기 확인)

;; ══════════════════════════════════════════════════════════════
;; [방법 B] 대상 파일: ~/home.scm  (Guix Home 사용자용)
;; ══════════════════════════════════════════════════════════════
;; 경우 1) ~/home.scm 파일이 아직 없을 때:
;;   이 파일 전체를 ~/home.scm 으로 저장한 뒤 아래 명령을 바로 실행하세요:
;;     curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/guix/guix-declarative.scm -o ~/home.scm
;;     guix home reconfigure ~/home.scm
;;
;; 경우 2) ~/home.scm 파일이 이미 있을 때:
;;   1) 파일 맨 위 (use-modules ...) 에 (gnu home services) 와 (gnu packages) 를 추가
;;   2) 기존 (packages ...) 안에 아래 패키지 6개를 추가
;;   3) 기존 (services ...) 리스트 안에 아래 (simple-service 'korean-ime-env ...) 블록을 복사해 붙여넣기
;;   4) 저장 후 적용: guix home reconfigure ~/home.scm (이후 재로그인)

(use-modules (gnu home)
             (gnu services)
             (gnu home services)
             (gnu packages))

(home-environment
  ;; [기존 ~/home.scm 병합 시] 아래 패키지 목록을 (packages ...) 안에 추가하세요:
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

  ;; [기존 ~/home.scm 병합 시] 아래 (simple-service ...) 블록을 (services (list ...)) 안에 붙여넣으세요:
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

;; ─── 대안 (선언적 재구성이 어렵거나 즉시 테스트가 필요할 때) ───
;; 선언적 설정이 바로 적용되지 않거나 임시로 즉시 한글 입력을 켜고 싶다면,
;; 명령형 즉시 설치 스크립트(guix install + ~/.bash_profile)를 대안으로 사용할 수 있습니다:
;;   curl -sL https://raw.githubusercontent.com/stream9k/korean_input/main/scripts/guix/guix-desktop.sh | sudo bash
;;   또는 만능 스크립트: install.sh --imperative
