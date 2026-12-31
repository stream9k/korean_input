const GITHUB_REPO = "stream9k/korean_input";

// ──────────────────────────────────────────────────────────────
// 데이터: 배포판별 에디션/스크립트 매핑
// ──────────────────────────────────────────────────────────────
const DISTRO_DATA = {
  mint: {
    name: "Linux Mint",
    base: "Ubuntu LTS / Debian (LMDE)",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      cinnamon: { label: "Cinnamon (기본)", status: "verified" },
      xfce: { label: "Xfce", status: "verified" },
      mate: { label: "MATE", status: "verified" },
      edge: { label: "Edge (신규 하드웨어 커널)", status: "beta" }
    },
    defaultEdition: "cinnamon"
  },
  lmde: {
    name: "LMDE (Linux Mint Debian Edition)",
    base: "Debian",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      cinnamon: { label: "Cinnamon (단일 에디션)", status: "verified" }
    },
    defaultEdition: "cinnamon"
  },
  ubuntu: {
    name: "Ubuntu",
    base: "Debian",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      gnome: { label: "GNOME (기본)", status: "verified" },
      kde: { label: "Kubuntu (KDE Plasma)", status: "verified" },
      xfce: { label: "Xubuntu (Xfce)", status: "verified" },
      mate: { label: "Ubuntu MATE", status: "verified" },
      budgie: { label: "Ubuntu Budgie", status: "beta" },
      cinnamon: { label: "Ubuntu Cinnamon", status: "beta" },
      lxqt: { label: "Lubuntu (LXQt)", status: "beta" },
      studio: { label: "Ubuntu Studio", status: "beta" },
      sway: { label: "Ubuntu Sway", status: "beta" },
      unity: { label: "Ubuntu Unity", status: "beta" }
    },
    defaultEdition: "gnome"
  },
  debian: {
    name: "Debian",
    base: "Debian",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      gnome: { label: "GNOME (기본)", status: "verified" },
      kde: { label: "KDE Plasma", status: "verified" },
      xfce: { label: "Xfce", status: "verified" },
      mate: { label: "MATE", status: "verified" },
      cinnamon: { label: "Cinnamon", status: "beta" },
      lxqt: { label: "LXQt", status: "beta" }
    },
    defaultEdition: "gnome"
  },
  fedora: {
    name: "Fedora Linux",
    base: "Independent (RHEL 업스트림)",
    pkgMgr: "dnf",
    imConfig: "alternatives + imsettings",
    editions: {
      kde: { label: "KDE Plasma (기본 권장)", status: "verified" },
      gnome: { label: "GNOME (Workstation)", status: "verified" },
      xfce: { label: "Xfce Spin", status: "beta" },
      mate: { label: "MATE Spin", status: "beta" },
      cinnamon: { label: "Cinnamon Spin", status: "beta" },
      lxqt: { label: "LXQt Spin", status: "beta" },
      i3: { label: "i3 Spin", status: "experimental" },
      sway: { label: "Sway Spin", status: "experimental" },
      nobara: { label: "Nobara Linux", status: "verified" },
      ultramarine: { label: "Ultramarine Linux", status: "verified" },
      rakuos: { label: "RakuOS", status: "beta" },
      qubes: { label: "Qubes OS (Fedora TemplateVM)", status: "beta" },
      capivaraos: { label: "CapivaraOS", status: "beta" },
      ludora: { label: "Ludora", status: "beta" }
    },
    defaultEdition: "kde"
  },
  arch: {
    name: "Arch Linux",
    base: "Independent (Rolling)",
    pkgMgr: "pacman",
    imConfig: "수동 (환경변수 + autostart)",
    editions: {
      base: { label: "베이스 (직접 구성)", status: "verified" },
      endeavour: { label: "EndeavourOS (사전 구성)", status: "verified" },
      manjaro: { label: "Manjaro (별도 항목 참조)", status: "beta" },
      garuda: { label: "Garuda Linux (별도 항목 참조)", status: "beta" },
      cachyos: { label: "CachyOS", status: "beta" },
      omarchy: { label: "Omarchy", status: "beta" },
      artix: { label: "Artix Linux", status: "beta" },
      biglinux: { label: "BigLinux", status: "beta" },
      pearos: { label: "pearOS", status: "beta" },
      bluestar: { label: "Bluestar Linux", status: "beta" },
      ml4w: { label: "ML4W (Hyprland)", status: "beta" },
      archcraft: { label: "Archcraft", status: "beta" },
      tromjaro: { label: "TROMjaro", status: "beta" },
      blendos: { label: "blendOS", status: "experimental" },
      prismlinux: { label: "PrismLinux", status: "beta" },
      kiro: { label: "Kiro", status: "beta" },
      stratos: { label: "StratOS", status: "beta" },
      ezarcher: { label: "Ezarcher", status: "beta" }
    },
    defaultEdition: "base"
  },
  manjaro: {
    name: "Manjaro Linux",
    base: "Arch (Rolling, Held-back)",
    pkgMgr: "pacman",
    imConfig: "수동 (Manjaro Settings Manager 연동)",
    editions: {
      kde: { label: "KDE Plasma (기본)", status: "verified" },
      gnome: { label: "GNOME", status: "verified" },
      xfce: { label: "Xfce", status: "verified" },
      cinnamon: { label: "Cinnamon", status: "beta" },
      mate: { label: "MATE", status: "beta" },
      i3: { label: "i3WM", status: "experimental" },
      sway: { label: "Sway", status: "experimental" }
    },
    defaultEdition: "kde"
  },
  opensuse: {
    name: "openSUSE",
    base: "Independent (SLE 업스트림)",
    pkgMgr: "zypper",
    imConfig: "YaST / alternatives",
    editions: {
      tumbleweed_kde: { label: "Tumbleweed KDE Plasma", status: "verified" },
      tumbleweed_gnome: { label: "Tumbleweed GNOME", status: "verified" },
      leap_kde: { label: "Leap 15.5+ KDE Plasma", status: "verified" },
      leap_gnome: { label: "Leap 15.5+ GNOME", status: "verified" },
      microos: { label: "MicroOS (Transactional)", status: "experimental" },
      slowroll: { label: "Slowroll", status: "beta" },
      aeon: { label: "Aeon (불변 GNOME)", status: "beta" }
    },
    defaultEdition: "tumbleweed_kde"
  },
  pop: {
    name: "Pop!_OS",
    base: "Ubuntu LTS",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      gnome: { label: "GNOME (COSMIC 곧 전환)", status: "verified" },
      nvidia: { label: "NVIDIA ISO (동일)", status: "verified" }
    },
    defaultEdition: "gnome"
  },
  elementary: {
    name: "elementary OS",
    base: "Ubuntu LTS",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      pantheon: { label: "Pantheon (단일)", status: "verified" }
    },
    defaultEdition: "pantheon"
  },
  zorin: {
    name: "Zorin OS",
    base: "Ubuntu LTS",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      core: { label: "Core (GNOME)", status: "verified" },
      pro: { label: "Pro (레이아웃 선택 가능)", status: "verified" },
      lite: { label: "Lite (Xfce)", status: "verified" },
      education: { label: "Education", status: "beta" }
    },
    defaultEdition: "core"
  },
  "kde-neon": {
    name: "KDE Neon",
    base: "Ubuntu LTS",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      user: { label: "User Edition (기본)", status: "verified" },
      testing: { label: "Testing", status: "beta" },
      unstable: { label: "Unstable", status: "experimental" }
    },
    defaultEdition: "user"
  },
  endeavour: {
    name: "EndeavourOS",
    base: "Arch (Rolling, 온라인 인스톨러)",
    pkgMgr: "pacman",
    imConfig: "수동",
    editions: {
      kde: { label: "KDE Plasma (온라인 선택)", status: "verified" },
      gnome: { label: "GNOME", status: "verified" },
      xfce: { label: "Xfce", status: "verified" },
      i3wm: { label: "i3WM", status: "beta" },
      sway: { label: "Sway", status: "beta" },
      bspwm: { label: "BSPWM", status: "experimental" }
    },
    defaultEdition: "kde"
  },
  garuda: {
    name: "Garuda Linux",
    base: "Arch (Rolling, 사전 구성 많음)",
    pkgMgr: "pacman",
    imConfig: "Garuda Assistant 연동",
    editions: {
      kde: { label: "KDE Plasma 'Dragonized' (기본)", status: "verified" },
      gnome: { label: "GNOME", status: "verified" },
      xfce: { label: "Xfce", status: "verified" },
      wayfire: { label: "Wayfire", status: "beta" },
      hyprland: { label: "Hyprland", status: "beta" },
      qtile: { label: "Qtile", status: "experimental" }
    },
    defaultEdition: "kde"
  },
  nixos: {
    name: "NixOS",
    base: "Independent (함수형, 설정 파일 기반)",
    pkgMgr: "nix (configuration.nix / flake)",
    imConfig: "configuration.nix 에서 선언적 설정",
    editions: {
      gnome: { label: "GNOME (configuration.nix)", status: "verified" },
      kde: { label: "KDE Plasma", status: "verified" },
      hyprland: { label: "Hyprland", status: "beta" },
      sway: { label: "Sway", status: "beta" },
      minimal: { label: "Minimal (서버/헤드리스)", status: "experimental" },
      glf: { label: "GLF OS (NixOS 기반 게이밍)", status: "beta" },
      nixbook: { label: "Nixbook (NixOS 기반 · Cinnamon)", status: "beta" }
    },
    defaultEdition: "gnome"
  },
  mx: {
    name: "MX Linux / antiX / Devuan",
    base: "Debian (Non-systemd / SysVinit 지원)",
    pkgMgr: "apt",
    imConfig: "im-config + /etc/environment + ~/.xsessionrc",
    editions: {
      xfce: { label: "MX Linux Xfce (기본)", status: "verified" },
      kde: { label: "MX Linux KDE", status: "verified" },
      fluxbox: {
        label: "MX Linux Fluxbox",
        status: "beta",
        notice: {
          ko: "<strong>💡 MX Fluxbox 안내:</strong> 기본 시작 버튼 메뉴(<code>mxfb-appfinder</code>)는 <strong>Rofi</strong> 기반으로 런처 구조상 IBus·Fcitx5·XIM 등 CJK 입력기 조합을 지원하지 않습니다(터미널·파이어폭스 등 일반 앱은 정상 작동). 시작 메뉴 검색창에서도 한글을 입력하려면 시작 버튼 런처를 GTK3 기반 <code>xfce4-appfinder</code>로 변경하세요. 또한 창 제목줄 한글 깨짐(박스 표시) 방지를 위해 <code>~/.fluxbox/overlay</code> 한글 폰트 설정을 자동 적용합니다.",
          en: "<strong>💡 MX Fluxbox Notice:</strong> The default start menu (<code>mxfb-appfinder</code>) is built on <strong>Rofi</strong>, which does not support CJK IME composition (IBus/Fcitx5/XIM) due to upstream Rofi limitations (normal apps like terminal/Firefox work fine). To type Korean in the launcher search bar, switch the start button launcher to GTK3-based <code>xfce4-appfinder</code>. This script also auto-configures Korean fonts in <code>~/.fluxbox/overlay</code> to prevent tofu boxes in Fluxbox window titlebars."
        }
      },
      antix: {
        label: "antiX",
        status: "beta",
        notice: {
          ko: "<strong>💡 antiX 안내:</strong> antiX는 non-systemd 경량 WM(<code>desktop-session</code>) 특성상 세션 D-Bus 의존성이 적은 <strong><code>ibus-hangul</code></strong>을 기본 권장합니다. 이 스크립트는 <code>ibus-hangul</code>과 GTK2/GTK3 모듈(<code>ibus-gtk</code>·<code>ibus-gtk3</code>), <code>/etc/environment</code>, <code>~/.desktop-session/startup</code> 자동시작을 함께 설정합니다.",
          en: "<strong>💡 antiX Notice:</strong> Due to antiX's non-systemd lightweight WM architecture (<code>desktop-session</code>), <strong><code>ibus-hangul</code></strong> is recommended by default for reliable startup without systemd user D-Bus. This script configures <code>ibus-hangul</code>, GTK2/GTK3 modules (<code>ibus-gtk</code>/<code>ibus-gtk3</code>), <code>/etc/environment</code>, and <code>~/.desktop-session/startup</code> autostart."
        }
      },
      devuan: { label: "Devuan / Peppermint", status: "beta" },
      expirion: { label: "Expirion Linux", status: "beta" },
      lcos: { label: "LCOS", status: "beta" },
      superlite: { label: "Super Lite", status: "beta" }
    },
    defaultEdition: "xfce"
  },
  kali: {
    name: "Kali Linux / Parrot OS / 보안 데비안",
    base: "Debian Testing / Stable",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      xfce: { label: "Kali Linux Xfce (기본)", status: "verified" },
      gnome: { label: "Kali Linux GNOME", status: "verified" },
      kde: { label: "Kali Linux KDE", status: "verified" },
      parrot: { label: "Parrot OS", status: "beta" },
      kodachi: { label: "Linux Kodachi", status: "beta" },
      gnoppix: { label: "Gnoppix", status: "beta" },
      osintvm: { label: "OSINT VM", status: "beta" },
      nethydra: { label: "NetHydra", status: "beta" }
    },
    defaultEdition: "xfce"
  },
  "ubuntu-derivatives": {
    name: "Ubuntu / Debian 주요 파생",
    base: "Ubuntu / Debian",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      tuxedo: { label: "TUXEDO OS", status: "verified" },
      q4os: {
        label: "Q4OS",
        status: "beta",
        notice: {
          ko: "<strong>💡 Q4OS 안내:</strong> Q4OS 기본 에디션(<strong>Trinity / TDE</strong>)은 자체 내장 입력기(<code>kxkb</code>)로 한글 입력이 바로 작동합니다. TDE 환경 특성상(<code>kxkb</code> 충돌, Qt3 호환성, XEmbed 트레이) 외부 입력기(<code>fcitx5</code>·<code>ibus</code>·<code>kime</code>) 스크립트를 적용하면 정상 동작하지 않거나 트레이가 보이지 않을 수 있습니다. <strong>Trinity(TDE) 사용자는 별도 스크립트 없이 자체 <code>kxkb</code> 사용을 권장</strong>하며, <strong>Plasma(KDE)</strong> 에디션에서만 스크립트를 사용하세요.",
          en: "<strong>💡 Q4OS Notice:</strong> The default Q4OS edition (<strong>Trinity / TDE</strong>) already works out of the box with its built-in <code>kxkb</code> switcher. Due to TDE's architecture (<code>kxkb</code> conflict, Qt3 compatibility, XEmbed tray), external IME scripts (<code>fcitx5</code>, <code>ibus</code>, <code>kime</code>) may not work properly or hide the tray icon. <strong>Trinity (TDE) users are recommended to keep the built-in <code>kxkb</code></strong>; use this script only on the <strong>Plasma (KDE)</strong> edition."
        }
      },
      lite: { label: "Linux Lite", status: "beta" },
      deepin: { label: "deepin", status: "beta" },
      pikaos: { label: "PikaOS", status: "beta" },
      anduinos: { label: "AnduinOS", status: "beta" },
      pureos: { label: "PureOS", status: "beta" },
      slimbook: { label: "Slimbook OS", status: "beta" },
      emmabuntus: { label: "Emmabuntüs", status: "beta" },
      siduction: { label: "siduction", status: "beta" },
      solydxk: { label: "SolydXK", status: "beta" },
      raspios: { label: "Raspberry Pi OS", status: "beta" },
      dietpi: { label: "DietPi (Desktop)", status: "experimental" },
      makulu: { label: "MakuluLinux", status: "beta" },
      cuerdos: { label: "CuerdOS", status: "beta" }
    },
    defaultEdition: "tuxedo"
  },
  bazzite: {
    name: "Bazzite / Aurora / Fedora Atomic",
    base: "Fedora Atomic (rpm-ostree 불변 OS)",
    pkgMgr: "rpm-ostree",
    imConfig: "environment.d + rpm-ostree layering",
    editions: {
      "bazzite-kde": { label: "Bazzite KDE / Deck", status: "beta" },
      "bazzite-gnome": { label: "Bazzite GNOME", status: "beta" },
      aurora: { label: "Aurora KDE", status: "beta" },
      silverblue: { label: "Fedora Silverblue", status: "beta" },
      kinoite: { label: "Fedora Kinoite", status: "beta" },
      butrelinux: { label: "butrelinux (Bluefin 기반)", status: "beta" },
      margine: { label: "Margine (Bluefin 기반)", status: "beta" }
    },
    defaultEdition: "bazzite-kde"
  },
  steamos: {
    name: "SteamOS 3.x",
    base: "Arch (Immutable)",
    pkgMgr: "pacman (steamos-readonly 해제)",
    imConfig: "/etc/environment + autostart",
    editions: {
      holo: { label: "SteamOS 3 / Deck Desktop Mode", status: "experimental" }
    },
    defaultEdition: "holo"
  },
  rhel: {
    name: "AlmaLinux / Rocky / RHEL / CentOS / Oreon",
    base: "Enterprise Linux (RHEL 계열)",
    pkgMgr: "dnf",
    imConfig: "ibus-hangul + gsettings",
    editions: {
      almalinux: { label: "AlmaLinux", status: "beta" },
      rocky: { label: "Rocky Linux", status: "beta" },
      rhel: { label: "Red Hat Enterprise Linux (RHEL)", status: "beta" },
      centos: { label: "CentOS Stream", status: "beta" },
      oreon: { label: "Oreon Linux (Alma 기반 데스크톱)", status: "beta" }
    },
    defaultEdition: "almalinux"
  },
  void: {
    name: "Void Linux / AgarimOS / 파생",
    base: "Independent (runit)",
    pkgMgr: "xbps-install",
    imConfig: "/etc/environment + ~/.xprofile",
    editions: {
      glibc: { label: "Void Linux (glibc)", status: "beta" },
      musl: { label: "Void Linux (musl)", status: "experimental" },
      agarimos: { label: "AgarimOS", status: "beta" },
      lazylinux: { label: "LazyLinux", status: "beta" },
      nekovoid: { label: "Neko-Void", status: "beta" },
      d77void: { label: "d77void", status: "beta" }
    },
    defaultEdition: "glibc"
  },
  alpine: {
    name: "Alpine Linux / Chimera / Nura",
    base: "Independent (apk 기반)",
    pkgMgr: "apk",
    imConfig: "/etc/environment + ~/.profile + ~/.xprofile",
    editions: {
      desktop: { label: "Alpine Desktop (Xfce / GNOME / KDE / MATE / Sway / LXQt)", status: "experimental" },
      chimera: { label: "Chimera Linux (FreeBSD userland + apk)", status: "experimental" },
      nura: { label: "Nura Linux (Alpine 기반)", status: "experimental" }
    },
    defaultEdition: "desktop"
  },
  solus: {
    name: "Solus",
    base: "Independent",
    pkgMgr: "eopkg",
    imConfig: "/etc/environment + environment.d",
    editions: {
      budgie: { label: "Solus Budgie (기본)", status: "beta" },
      gnome: { label: "Solus GNOME", status: "beta" },
      kde: { label: "Solus KDE Plasma", status: "beta" },
      xfce: { label: "Solus Xfce", status: "beta" }
    },
    defaultEdition: "budgie"
  },
  gentoo: {
    name: "Gentoo / Calculate / CalamaroOS",
    base: "Independent (Portage 기반)",
    pkgMgr: "emerge (Portage)",
    imConfig: "/etc/environment + ~/.xprofile",
    editions: {
      openrc: { label: "Gentoo OpenRC", status: "experimental" },
      systemd: { label: "Gentoo systemd", status: "experimental" },
      calculate: { label: "Calculate Linux", status: "beta" },
      calamaroos: { label: "CalamaroOS", status: "experimental" }
    },
    defaultEdition: "systemd"
  },
  mageia: {
    name: "Mageia / OpenMandriva / PCLinuxOS",
    base: "Mandriva 계열",
    pkgMgr: "dnf / urpmi / apt-get",
    imConfig: "/etc/environment + ~/.xprofile",
    editions: {
      mageia: { label: "Mageia", status: "beta" },
      openmandriva: { label: "OpenMandriva Lx", status: "beta" },
      pclinuxos: { label: "PCLinuxOS", status: "beta" },
      magos: { label: "MagOS", status: "experimental" }
    },
    defaultEdition: "mageia"
  },
  vanilla: {
    name: "Vanilla OS",
    base: "Debian (ABRoot 불변 OS)",
    pkgMgr: "abroot",
    imConfig: "environment.d + autostart",
    editions: {
      gnome: { label: "Vanilla OS 2 Orchid (GNOME)", status: "experimental" }
    },
    defaultEdition: "gnome"
  },
  alt: {
    name: "ALT Linux",
    base: "Independent (Sisyphus / apt-rpm)",
    pkgMgr: "apt-get (apt-rpm)",
    imConfig: "/etc/environment + ~/.xprofile",
    editions: {
      workstation: { label: "ALT Workstation / Regular", status: "beta" }
    },
    defaultEdition: "workstation"
  },
  guix: {
    name: "Guix System (선언형으로 적용)",
    base: "Independent (GNU 함수형)",
    pkgMgr: "guix",
    imConfig: "home.scm / config.scm (대안: ~/.bash_profile)",
    editions: {
      declarative: {
        label: "Guix 선언적 설정 (home.scm / config.scm · 기본 권장)",
        status: "beta",
        notice: {
          ko: "💡 <strong>Guix 정석(선언적 방식)</strong>을 기본으로 권장합니다. <code>reconfigure</code>가 어렵거나 작동하지 않을 때는 옆의 <strong>명령형 즉시 설치 (guix install)</strong> 에디션을 대안으로 사용하세요.",
          en: "💡 <strong>Declarative setup</strong> is recommended by default on GNU Guix. If <code>reconfigure</code> fails or you need an instant setup, switch to the <strong>Imperative Instant Install (guix install)</strong> edition as a fallback."
        }
      },
      desktop: {
        label: "명령형 즉시 설치 (guix install · 대안)",
        status: "experimental",
        notice: {
          ko: "⚡ <strong>인스턴트 대안(명령형)</strong>: 선언적 설정이 잘 안 되거나 즉시 테스트할 때 <code>guix install</code>과 <code>~/.bash_profile</code>로 바로 적용합니다(<code>/etc/environment</code> 미수정). 장기 관리는 <strong>Guix 선언적 설정</strong> 에디션을 권장합니다.",
          en: "⚡ <strong>Instant Fallback (Imperative)</strong>: Installs immediately via <code>guix install</code> and <code>~/.bash_profile</code> (without touching <code>/etc/environment</code>). For declarative management, use the <strong>Guix Declarative Config</strong> edition."
        }
      }
    },
    defaultEdition: "declarative"
  },
  sparky: {
    name: "SparkyLinux",
    base: "Debian (Testing / Stable)",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      lxqt: { label: "LXQt (기본 에디션)", status: "verified" },
      xfce: { label: "Xfce", status: "verified" },
      kde: { label: "KDE Plasma", status: "verified" }
    },
    defaultEdition: "lxqt"
  },
  bodhi: {
    name: "Bodhi Linux",
    base: "Ubuntu LTS",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      moksha: { label: "Standard (Moksha Desktop)", status: "verified" },
      hwe: { label: "HWE (최신 하드웨어)", status: "verified" }
    },
    defaultEdition: "moksha"
  },
  peppermint: {
    name: "Peppermint OS",
    base: "Debian / Devuan",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      xfce: { label: "Xfce (기본)", status: "verified" },
      devuan: { label: "Devuan 베이스 (SysVinit)", status: "beta" }
    },
    defaultEdition: "xfce"
  },
  voyager: {
    name: "Voyager Live",
    base: "Ubuntu / Debian",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      gnome: { label: "GNOME (기본)", status: "verified" },
      xfce: { label: "Xfce", status: "verified" }
    },
    defaultEdition: "gnome"
  },
  mabox: {
    name: "Mabox Linux",
    base: "Manjaro / Arch (Rolling)",
    pkgMgr: "pacman",
    imConfig: "수동 (environment.d + autostart)",
    editions: {
      openbox: { label: "Openbox (경량 WM)", status: "verified" }
    },
    defaultEdition: "openbox"
  },
  bunsenlabs: {
    name: "BunsenLabs Linux",
    base: "Debian Stable (Boron)",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      openbox: { label: "Openbox (CrunchBang 후속)", status: "verified" }
    },
    defaultEdition: "openbox"
  },
  "generic-debian": {
    name: "기타 Debian / Ubuntu 파생 (Generic Debian/Ubuntu)",
    base: "Debian / Ubuntu 기반 모든 파생 OS (Simple OS, Sparky, Peppermint 등)",
    pkgMgr: "apt",
    imConfig: "im-config",
    editions: {
      gnome: { label: "GNOME / COSMIC / Pantheon", status: "verified" },
      xfce: { label: "Xfce / MATE / Cinnamon / Openbox / 기타", status: "verified" },
      kde: { label: "KDE Plasma", status: "verified" }
    },
    defaultEdition: "gnome"
  },
  "generic-arch": {
    name: "기타 Arch Linux 파생 (Generic Arch)",
    base: "Arch Linux 기반 모든 파생 OS (Mabox, ArcoLinux, BlackArch 등)",
    pkgMgr: "pacman",
    imConfig: "수동 (environment.d + autostart)",
    editions: {
      kde: { label: "KDE Plasma", status: "verified" },
      gnome: { label: "GNOME", status: "verified" },
      wm: { label: "Xfce / Openbox / i3 / 기타 WM", status: "verified" }
    },
    defaultEdition: "kde"
  },
  "generic-fedora": {
    name: "기타 Fedora / RPM 파생 (Generic Fedora/RPM)",
    base: "Fedora 및 RPM 기반 모든 파생 OS",
    pkgMgr: "dnf",
    imConfig: "alternatives + xinputrc",
    editions: {
      workstation: { label: "GNOME / Workstation", status: "verified" },
      kde: { label: "KDE Plasma Spin", status: "verified" },
      spin: { label: "Xfce / Cinnamon / MATE / 기타 Spin", status: "verified" }
    },
    defaultEdition: "workstation"
  },
  "generic-opensuse": {
    name: "기타 openSUSE 파생 (Generic openSUSE)",
    base: "openSUSE 기반 모든 파생 OS (Regata OS, GeckoLinux 등)",
    pkgMgr: "zypper",
    imConfig: "alternatives + xinputrc",
    editions: {
      kde: { label: "KDE Plasma (기본)", status: "verified" },
      gnome: { label: "GNOME", status: "verified" }
    },
    defaultEdition: "kde"
  },
  fcitx5: {
    name: "fcitx5-hangul (표준 범용 한글 입력기)",
    base: "크로스 배포판 표준 한글 입력기",
    pkgMgr: "apt / dnf / pacman / zypper",
    imConfig: "im-config (Debian) / alternatives / environment.d + autostart",
    editions: {
      debian: { label: "Debian / Ubuntu / Mint (apt)", status: "verified" },
      fedora: { label: "Fedora (dnf)", status: "verified" },
      arch: { label: "Arch / Manjaro / Endeavour (pacman)", status: "verified" },
      opensuse: { label: "openSUSE (zypper)", status: "verified" }
    },
    defaultEdition: "debian"
  },
  ibus: {
    name: "ibus-hangul (GNOME 친화 대안 입력기)",
    base: "GNOME 네이티브 통합 / 대안 입력기",
    pkgMgr: "apt / dnf / pacman / zypper / apk",
    imConfig: "im-config (Debian) / gsettings + environment.d",
    editions: {
      debian: { label: "Debian / Ubuntu / Mint (apt)", status: "verified" },
      fedora: { label: "Fedora / RHEL / Rocky / Alma (dnf)", status: "verified" },
      arch: { label: "Arch / Manjaro / Endeavour (pacman)", status: "beta" },
      opensuse: { label: "openSUSE (zypper)", status: "beta" },
      alpine: { label: "Alpine Linux / Chimera (apk · sh)", status: "experimental" }
    },
    defaultEdition: "debian"
  },
  kime: {
    name: "kime (Rust 기반 경량 입력기)",
    base: "Wayland 네이티브 대안 입력기",
    pkgMgr: "AUR / COPR / zypper / .deb / 소스 빌드(EL)",
    imConfig: "im-config (Debian) / environment.d + autostart",
    editions: {
      debian: { label: "Debian / Ubuntu / Mint (.deb)", status: "beta" },
      fedora: { label: "Fedora (COPR) / RHEL·Rocky·Alma (소스 빌드)", status: "beta" },
      arch: { label: "Arch / Manjaro / Endeavour (AUR)", status: "beta" },
      opensuse: { label: "openSUSE (zypper)", status: "beta" }
    },
    defaultEdition: "debian"
  }
};

// ──────────────────────────────────────────────────────────────
// 에디션별 스크립트 ID 매핑
// ──────────────────────────────────────────────────────────────
function getScriptId(distroKey, editionKey) {
  const map = {
    mint: {
      cinnamon: "mint-cinnamon",
      xfce: "mint-xfce",
      mate: "mint-mate",
      edge: "mint-edge"
    },
    ubuntu: {
      gnome: "ubuntu-gnome",
      kde: "ubuntu-kde",
      xfce: "ubuntu-xfce",
      mate: "ubuntu-mate",
      budgie: "ubuntu-budgie",
      cinnamon: "ubuntu-cinnamon",
      lxqt: "ubuntu-lxqt",
      studio: "ubuntu-studio",
      sway: "ubuntu-sway",
      unity: "ubuntu-unity"
    },
    debian: {
      gnome: "debian-gnome",
      kde: "debian-kde",
      xfce: "debian-xfce",
      mate: "debian-mate",
      cinnamon: "debian-cinnamon",
      lxqt: "debian-lxqt"
    },
    lmde: { cinnamon: "lmde-cinnamon" },
    fedora: {
      kde: "fedora-kde",
      gnome: "fedora-gnome",
      xfce: "fedora-xfce",
      mate: "fedora-mate",
      cinnamon: "fedora-cinnamon",
      lxqt: "fedora-lxqt",
      i3: "fedora-i3",
      sway: "fedora-sway",
      nobara: "fedora-nobara",
      ultramarine: "fedora-ultramarine",
      rakuos: "fedora-rakuos",
      qubes: "fedora-qubes",
      capivaraos: "fedora-capivaraos",
      ludora: "fedora-ludora"
    },
    arch: {
      base: "arch-base",
      endeavour: "arch-endeavour",
      manjaro: "arch-manjaro",
      garuda: "arch-garuda",
      cachyos: "arch-cachyos",
      omarchy: "arch-omarchy",
      artix: "arch-artix",
      biglinux: "arch-biglinux",
      pearos: "arch-pearos",
      bluestar: "arch-bluestar",
      ml4w: "arch-ml4w",
      archcraft: "arch-archcraft",
      tromjaro: "arch-tromjaro",
      blendos: "arch-blendos",
      prismlinux: "arch-prismlinux",
      kiro: "arch-kiro",
      stratos: "arch-stratos",
      ezarcher: "arch-ezarcher"
    },
    manjaro: {
      kde: "manjaro-kde",
      gnome: "manjaro-gnome",
      xfce: "manjaro-xfce",
      cinnamon: "manjaro-cinnamon",
      mate: "manjaro-mate",
      i3: "manjaro-i3",
      sway: "manjaro-sway"
    },
    opensuse: {
      tumbleweed_kde: "opensuse-tumbleweed-kde",
      tumbleweed_gnome: "opensuse-tumbleweed-gnome",
      leap_kde: "opensuse-leap-kde",
      leap_gnome: "opensuse-leap-gnome",
      microos: "opensuse-microos",
      slowroll: "opensuse-slowroll",
      aeon: "opensuse-aeon"
    },
    pop: { gnome: "pop-gnome", nvidia: "pop-nvidia" },
    elementary: { pantheon: "elementary-pantheon" },
    zorin: { core: "zorin-core", pro: "zorin-pro", lite: "zorin-lite", education: "zorin-education" },
    "kde-neon": { user: "kde-neon-user", testing: "kde-neon-testing", unstable: "kde-neon-unstable" },
    endeavour: {
      kde: "endeavour-kde",
      gnome: "endeavour-gnome",
      xfce: "endeavour-xfce",
      i3wm: "endeavour-i3wm",
      sway: "endeavour-sway",
      bspwm: "endeavour-bspwm"
    },
    garuda: {
      kde: "garuda-kde",
      gnome: "garuda-gnome",
      xfce: "garuda-xfce",
      wayfire: "garuda-wayfire",
      hyprland: "garuda-hyprland",
      qtile: "garuda-qtile"
    },
    nixos: {
      gnome: "nixos-gnome",
      kde: "nixos-kde",
      hyprland: "nixos-hyprland",
      sway: "nixos-sway",
      minimal: "nixos-minimal",
      glf: "nixos-glf",
      nixbook: "nixos-nixbook"
    },
    mx: {
      xfce: "mx-xfce",
      kde: "mx-kde",
      fluxbox: "mx-fluxbox",
      antix: "antix",
      devuan: "devuan",
      expirion: "expirion",
      lcos: "lcos",
      superlite: "superlite"
    },
    kali: {
      xfce: "kali-xfce",
      gnome: "kali-gnome",
      kde: "kali-kde",
      parrot: "parrot",
      kodachi: "kodachi",
      gnoppix: "gnoppix",
      osintvm: "osintvm",
      nethydra: "nethydra"
    },
    "ubuntu-derivatives": {
      tuxedo: "tuxedo-os",
      q4os: "q4os",
      lite: "linux-lite",
      deepin: "deepin",
      pikaos: "pikaos",
      anduinos: "anduinos",
      pureos: "pureos",
      slimbook: "slimbook-os",
      emmabuntus: "emmabuntus",
      siduction: "siduction",
      solydxk: "solydxk",
      raspios: "raspios",
      dietpi: "dietpi",
      makulu: "makulu",
      cuerdos: "cuerdos"
    },
    bazzite: {
      "bazzite-kde": "bazzite-kde",
      "bazzite-gnome": "bazzite-gnome",
      aurora: "aurora",
      silverblue: "fedora-silverblue",
      kinoite: "fedora-kinoite",
      butrelinux: "butrelinux",
      margine: "margine"
    },
    steamos: { holo: "steamos-holo" },
    rhel: {
      almalinux: "almalinux",
      rocky: "rocky-linux",
      rhel: "rhel",
      centos: "centos-stream",
      oreon: "oreon"
    },
    void: {
      glibc: "void-glibc",
      musl: "void-musl",
      agarimos: "agarimos",
      lazylinux: "lazylinux",
      nekovoid: "nekovoid",
      d77void: "d77void"
    },
    alpine: {
      desktop: "alpine-desktop",
      chimera: "chimera-linux",
      nura: "nura-linux"
    },
    solus: {
      budgie: "solus-budgie",
      gnome: "solus-gnome",
      kde: "solus-kde",
      xfce: "solus-xfce"
    },
    gentoo: {
      openrc: "gentoo-openrc",
      systemd: "gentoo-systemd",
      calculate: "calculate-linux",
      calamaroos: "calamaroos"
    },
    mageia: {
      mageia: "mageia",
      openmandriva: "openmandriva",
      pclinuxos: "pclinuxos",
      magos: "magos"
    },
    vanilla: { gnome: "vanilla-gnome" },
    alt: { workstation: "alt-workstation" },
    guix: { desktop: "guix-desktop", declarative: "guix-declarative" },
    sparky: {
      lxqt: "sparky-lxqt",
      xfce: "sparky-xfce",
      kde: "sparky-kde"
    },
    bodhi: {
      moksha: "bodhi-moksha",
      hwe: "bodhi-hwe"
    },
    peppermint: {
      xfce: "peppermint-xfce",
      devuan: "peppermint-devuan"
    },
    voyager: {
      gnome: "voyager-gnome",
      xfce: "voyager-xfce"
    },
    mabox: { openbox: "mabox-openbox" },
    bunsenlabs: { openbox: "bunsenlabs-openbox" },
    "generic-debian": {
      gnome: "generic-debian-gnome",
      xfce: "generic-debian-xfce",
      kde: "generic-debian-kde"
    },
    "generic-arch": {
      kde: "generic-arch-kde",
      gnome: "generic-arch-gnome",
      wm: "generic-arch-wm"
    },
    "generic-fedora": {
      workstation: "generic-fedora-workstation",
      kde: "generic-fedora-kde",
      spin: "generic-fedora-spin"
    },
    "generic-opensuse": {
      kde: "generic-opensuse-kde",
      gnome: "generic-opensuse-gnome"
    },
    fcitx5: {
      debian: "fcitx5-debian",
      fedora: "fcitx5-fedora",
      arch: "fcitx5-arch",
      opensuse: "fcitx5-opensuse"
    },
    ibus: {
      debian: "ibus-debian",
      fedora: "ibus-fedora",
      arch: "ibus-arch",
      opensuse: "ibus-opensuse",
      alpine: "ibus-alpine"
    },
    kime: {
      debian: "kime-debian",
      fedora: "kime-fedora",
      arch: "kime-arch",
      opensuse: "kime-opensuse"
    }
  };
  return map[distroKey]?.[editionKey] || `${distroKey}-${editionKey}`;
}

function getTemplateFamily(distroKey) {
  const families = {
    mint: "debian-family",
    ubuntu: "debian-family",
    debian: "debian-family",
    lmde: "debian-family",
    pop: "debian-family",
    elementary: "debian-family",
    zorin: "debian-family",
    "kde-neon": "debian-family",
    mx: "debian-family",
    kali: "debian-family",
    "ubuntu-derivatives": "debian-family",
    fedora: "fedora",
    arch: "arch-family",
    manjaro: "arch-family",
    endeavour: "arch-family",
    garuda: "arch-family",
    opensuse: "opensuse",
    nixos: "nixos",
    bazzite: "fedora-atomic",
    steamos: "steamos",
    rhel: "rhel-family",
    void: "void",
    alpine: "alpine",
    solus: "solus",
    gentoo: "gentoo",
    mageia: "mandriva-family",
    vanilla: "vanilla",
    alt: "alt",
    guix: "guix",
    sparky: "debian-family",
    bodhi: "debian-family",
    peppermint: "debian-family",
    voyager: "debian-family",
    mabox: "arch-family",
    bunsenlabs: "debian-family",
    "generic-debian": "debian-family",
    "generic-arch": "arch-family",
    "generic-fedora": "fedora",
    "generic-opensuse": "opensuse",
    fcitx5: "fcitx5",
    ibus: "ibus",
    kime: "kime"
  };
  return families[distroKey] || "debian-family";
}

// ──────────────────────────────────────────────────────────────
// 201위~552위 배포판 검색 가이드 & 파생 매핑 데이터베이스
// ──────────────────────────────────────────────────────────────
const DISTRO_FALLBACK_MAP = {
  simpleos: {
    name: "Simple OS",
    badge: "552위 · Debian 기반",
    base: "Debian (Calamares + Openbox)",
    targetDistro: "generic-debian",
    targetEdition: "xfce",
    hint: "Debian 기반의 미니멀 데스크톱입니다. Debian/Ubuntu 범용 스크립트(apt)로 100% 호환됩니다."
  },
  lxle: {
    name: "LXLE",
    badge: "Ubuntu 파생",
    base: "Ubuntu LTS (LXDE)",
    targetDistro: "generic-debian",
    targetEdition: "xfce",
    hint: "Ubuntu LTS 기반 경량 OS입니다. Debian/Ubuntu 범용 스크립트로 호환됩니다."
  },
  arcolinux: {
    name: "ArcoLinux",
    badge: "Arch 파생",
    base: "Arch Linux (Rolling)",
    targetDistro: "arch",
    targetEdition: "base",
    hint: "Arch Linux 기반 학습용 배포판입니다. Arch Linux 스크립트와 100% 호환됩니다."
  },
  blackarch: {
    name: "BlackArch",
    badge: "Arch 파생",
    base: "Arch Linux (Security)",
    targetDistro: "arch",
    targetEdition: "base",
    hint: "Arch Linux 기반 보안 침투 테스트 OS입니다. Arch Linux 스크립트와 100% 호환됩니다."
  },
  regata: {
    name: "Regata OS",
    badge: "openSUSE 파생",
    base: "openSUSE (Gaming)",
    targetDistro: "opensuse",
    targetEdition: "tumbleweed_kde",
    hint: "openSUSE 기반 게이밍 배포판입니다. openSUSE 스크립트로 100% 호환됩니다."
  },
  geckolinux: {
    name: "GeckoLinux",
    badge: "openSUSE 파생",
    base: "openSUSE Leap / Tumbleweed",
    targetDistro: "opensuse",
    targetEdition: "leap_kde",
    hint: "openSUSE 기반 데스크톱 배포판입니다. openSUSE 스크립트로 호환됩니다."
  },
  trisquel: {
    name: "Trisquel",
    badge: "Ubuntu 파생",
    base: "Ubuntu (자유 소프트웨어)",
    targetDistro: "generic-debian",
    targetEdition: "gnome",
    hint: "완전 자유 소프트웨어 Ubuntu 파생입니다. Debian/Ubuntu 범용 스크립트로 호환됩니다."
  },
  elive: {
    name: "Elive",
    badge: "Debian 파생",
    base: "Debian (Enlightenment)",
    targetDistro: "generic-debian",
    targetEdition: "xfce",
    hint: "Debian 기반의 감각적인 경량 OS입니다. Debian/Ubuntu 범용 스크립트로 호환됩니다."
  },
  feren: {
    name: "Feren OS",
    badge: "Ubuntu 파생",
    base: "Ubuntu LTS (KDE Plasma)",
    targetDistro: "generic-debian",
    targetEdition: "kde",
    hint: "Ubuntu 기반 Plasma 데스크톱 OS입니다. Debian/Ubuntu KDE 스크립트로 호환됩니다."
  },
  tails: {
    name: "Tails (The Amnesic Incognito Live System)",
    badge: "특수 보안 OS",
    unsupported: true,
    reason: "Tails는 매 부팅 시 RAM에서 실행되고 세션이 초기화되는 보안 익명 OS로, 영구 입력기 설치가 권장되지 않습니다."
  },
  tinycore: {
    name: "Tiny Core Linux",
    badge: "독립 초경량",
    unsupported: true,
    reason: "독자 .tcz 패키지 구조 및 초경량 라이브러리로 인해 Fcitx5 바이너리가 지원되지 않습니다."
  },
  puppy: {
    name: "Puppy Linux / EasyOS",
    badge: "독립 초경량",
    unsupported: true,
    reason: "독자 .pet 패키지 관리자 구조로 인해 Fcitx5 한글 입력기 바이너리가 공식 지원되지 않습니다."
  },
  slackware: {
    name: "Slackware / Salix / PorteuX / Slackel",
    badge: "독립 배포판",
    unsupported: true,
    reason: "Slackware 계열은 사용자가 직접 SlackBuilds(sbopkg)로 Fcitx5 및 의존 라이브러리를 소스 컴파일해야 합니다."
  },
  freebsd: {
    name: "FreeBSD / GhostBSD / NomadBSD",
    badge: "비리눅스 (BSD)",
    unsupported: true,
    reason: "리눅스가 아닌 BSD 유닉스 운영체제입니다. 터미널에서 'sudo pkg install fcitx5 fcitx5-hangul'로 설치를 권장합니다."
  },
  openbsd: {
    name: "OpenBSD / NetBSD",
    badge: "비리눅스 (BSD)",
    unsupported: true,
    reason: "리눅스가 아닌 독립 BSD 운영체제입니다."
  },
  haiku: {
    name: "Haiku OS",
    badge: "독립 OS (BeOS 후속)",
    unsupported: true,
    reason: "리눅스가 아닌 독립 오픈소스 운영체제로 Fcitx5가 호환되지 않습니다."
  },
  reactos: {
    name: "ReactOS",
    badge: "독립 OS (Windows NT 호환)",
    unsupported: true,
    reason: "윈도우 NT 호환을 목표로 하는 독립 운영체제로 리눅스 입력기를 사용할 수 없습니다."
  },
  openwrt: {
    name: "OpenWrt / IPFire",
    badge: "네트워크 전용 OS",
    unsupported: true,
    reason: "네트워크 라우터/임베디드 전용 운영체제로 GUI 데스크톱 환경이 없습니다."
  },
  pfsense: {
    name: "pfSense / OPNsense",
    badge: "방화벽 전용 OS",
    unsupported: true,
    reason: "방화벽/네트워크 게이트웨이 전용 운영체제로 GUI 데스크톱 환경이 없습니다."
  },
  truenas: {
    name: "TrueNAS / unRAID",
    badge: "스토리지 (NAS) 전용 OS",
    unsupported: true,
    reason: "네트워크 연결 스토리지(NAS) 전용 운영체제입니다."
  },
  crux: {
    name: "CRUX / Lunar Linux",
    badge: "소스 빌드 독립 OS",
    unsupported: true,
    reason: "BSD 스타일의 소스 컴파일 전용 독립 리눅스로 Fcitx5 자동 패키징이 지원되지 않습니다."
  },
  "4mlinux": {
    name: "4MLinux",
    badge: "독립 미니멀 OS",
    unsupported: true,
    reason: "독자 바이너리 패키지 구조로 Fcitx5 한글 엔진이 제공되지 않습니다."
  },
  kaos: {
    name: "KaOS",
    badge: "독립 배포판 (KDE/Qt 전용)",
    unsupported: true,
    reason: "KaOS 공식 저장소 및 KCP에 fcitx5-hangul·ibus-hangul 패키지가 제공되지 않아 자동 설치가 지원되지 않습니다. 한글 글꼴은 'sudo pacman -S noto-fonts'로 설치할 수 있으며, 한글 입력은 fcitx5-hangul 소스 빌드 또는 KDE 키보드 레이아웃 수동 구성이 필요합니다."
  }
};

const KOREAN_ALIASES = {
  "심플": "simpleos",
  "스파키": "sparky",
  "보디": "bodhi",
  "페퍼민트": "peppermint",
  "보이저": "voyager",
  "마복스": "mabox",
  "번센": "bunsenlabs",
  "테일즈": "tails",
  "퍼피": "puppy",
  "슬랙웨어": "slackware",
  "프리bsd": "freebsd",
  "하이쿠": "haiku",
  "리액트": "reactos",
  "아르코": "arcolinux",
  "블랙아치": "blackarch",
  "레가타": "regata",
  "게코": "geckolinux",
  "트리스켈": "trisquel",
  "엘라이브": "elive",
  "페렌": "feren",
  "가루다": "garuda",
  "민트": "mint",
  "우분투": "ubuntu",
  "쿠분투": "kubuntu kde",
  "주분투": "xubuntu xfce",
  "루분투": "lubuntu lxqt",
  "페도라": "fedora",
  "노바라": "nobara",
  "바자이트": "bazzite",
  "오로라": "aurora",
  "실버블루": "silverblue",
  "키노이트": "kinoite",
  "아치": "arch",
  "만자로": "manjaro",
  "엔데버": "endeavour",
  "캐치": "cachyos",
  "오마키": "omarchy",
  "아트릭스": "artix",
  "데비안": "debian",
  "칼리": "kali",
  "패럿": "parrot",
  "라즈베리": "raspios raspberry",
  "오픈수세": "opensuse",
  "수세": "opensuse",
  "알마": "almalinux",
  "록키": "rocky",
  "센트": "centos",
  "레드햇": "rhel",
  "보이드": "void",
  "알파인": "alpine",
  "솔루스": "solus",
  "젠투": "gentoo",
  "마게이아": "mageia",
  "카오스": "kaos",
  "바닐라": "vanilla",
  "닉스": "nixos",
  "닉스북": "nixos nixbook",
  "스팀": "steamos",
  "덱": "steamos deck",
  "턱시도": "tuxedo",
  "딥인": "deepin",
  "구익스": "guix",
  "에프시틱스": "fcitx5",
  "에프씨틱스": "fcitx5",
  "아이버스": "ibus",
  "아이부스": "ibus",
  "키메": "kime"
};

if (typeof module !== "undefined" && module.exports) {
  module.exports = {
    GITHUB_REPO,
    DISTRO_DATA,
    getScriptId,
    getTemplateFamily,
    DISTRO_FALLBACK_MAP,
    KOREAN_ALIASES
  };
}
