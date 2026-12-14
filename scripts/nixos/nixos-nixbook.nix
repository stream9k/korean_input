# NixOS Nixbook (NixOS 기반 · Cinnamon) - 한글 입력기 설정 (configuration.nix)
# 이 파일은 실행 스크립트가 아닙니다. 아래 중 원하는 입력기(택 1)를 /etc/nixos/configuration.nix 에 병합하세요.
# ⚠️ 주의: 반드시 configuration.nix 파일 맨 마지막 닫는 중괄호 '}' 안쪽(위쪽)에 붙여넣으세요.
# 참고(Nixbook): /etc/nixbook/ 아래 파일은 자동 업데이트 시 덮어쓰이므로 반드시 /etc/nixos/configuration.nix 에 병합하세요.

{ config, pkgs, ... }:

{
  # 1. 입력기 선택 (아래 3가지 중 1개만 활성화하세요)
  # 참고: i18n.inputMethod가 필요한 환경변수를 자동 관리하므로 GTK_IM_MODULE/QT_IM_MODULE을 수동 지정하지 마세요.

  # [방법 1] fcitx5 (fcitx5-hangul, 권장)
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      # waylandFrontend = true; # Wayland 세션 사용 시 주석 해제
      addons = with pkgs; [ fcitx5-hangul ];  # 한국어
      # addons = with pkgs; [ fcitx5-hangul fcitx5-mozc fcitx5-chinese-addons ]; # 다국어
    };
  };

  # [방법 2] ibus (ibus-hangul, GNOME 권장) — 사용 시 위 fcitx5 블록을 지우고 주석 해제
  # ⚠️ 주의: KDE Plasma 6 Wayland에서는 전역 QT_IM_MODULE/GTK_IM_MODULE과 IBus Wayland 가상 키보드가
  # 충돌하여 Konsole 등 터미널에서 동작하지 않을 수 있습니다. (ibus-setup에서는 'Korean - Hangul' 선택 필요)
  # i18n.inputMethod = {
  #   enable = true;
  #   type = "ibus";
  #   ibus.engines = with pkgs.ibus-engines; [ hangul ];
  # };

  # [방법 3] kime (Rust 기반 한국어 전용 입력기) — 사용 시 위 fcitx5 블록을 지우고 주석 해제
  # ⚠️ 주의: kime는 Wayland 네이티브 입력 프로토콜이나 최신 Qt6(Plasma 6 등) 지원이
  # 불완전해서 그쪽 창들(터미널·시작 메뉴 등)에는 입력기가 붙지 않는 증상이 자주 발생합니다.
  # i18n.inputMethod = {
  #   enable = true;
  #   type = "kime";
  # };

  # 2. 사용자별 Fcitx5 설정 (Home Manager 사용 시 — home.nix)
  # i18n.inputMethod = {
  #   enable = true;
  #   type = "fcitx5";
  #   fcitx5 = {
  #     addons = with pkgs; [ fcitx5-hangul ];
  #     settings = {
  #       inputMethod = {
  #         "Groups/0" = {
  #           Name = "Default";
  #           "Default Layout" = "us";
  #           DefaultIM = "hangul";
  #         };
  #         "Groups/0/Items/0".Name = "keyboard-us";
  #         "Groups/0/Items/1".Name = "hangul";
  #         GroupOrder."0" = "Default";
  #       };
  #     };
  #   };
  # };

  # 3. 폰트 (한글 렌더링)
  # ⚠️ 주의: 같은 파일 위쪽에 이미 fonts.packages = ... 줄이 있다면 중복 정의 에러가 나므로, 기존 리스트 안에 noto-fonts-cjk-sans 만 추가하세요.
  fonts.packages = with pkgs; [ noto-fonts-cjk-sans noto-fonts-color-emoji ];
}

# ─── 적용 방법 ───
# 1. 위 내용을 /etc/nixos/configuration.nix 의 마지막 '}' 안쪽(위쪽)에 병합
# 2. sudo nixos-rebuild switch
# 3. 재부팅 또는 재로그인
# 4. (fcitx5) 재로그인 후 fcitx5-configtool 로 Hangul 추가 (Nixbook 기본 Cinnamon 환경)
