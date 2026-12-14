// ──────────────────────────────────────────────────────────────
// UI 로직
// ──────────────────────────────────────────────────────────────
const distroSelect = document.getElementById("distroSelect");
const editionSelect = document.getElementById("editionSelect");
const editionTags = document.getElementById("editionTags");
const scriptCard = document.getElementById("scriptCard");
const verifyCard = document.getElementById("verifyCard");
const scriptTitle = document.getElementById("scriptTitle");
const scriptContent = document.querySelector("#scriptContent code");
const downloadBtn = document.getElementById("downloadBtn");
const badgesEl = document.getElementById("badges");
const scriptInfo = document.getElementById("scriptInfo");
const onelinerLabel = document.getElementById("onelinerLabel");
const oneliner = document.getElementById("oneliner");
const supportMatrix = document.getElementById("supportMatrix");
const toast = document.getElementById("toast");

let currentDistro = null;
let currentEdition = null;
let currentLang = "ko";
const FORCE_IME_KEYS = new Set(["fcitx5", "ibus", "kime"]);

const I18N = {
  ko: {
    pageTitle: "리눅스 한글 입력기 자동 설치 스크립트 생성기",
    metaDescription: "리눅스 배포판별 한글 입력기(fcitx5-hangul, ibus-hangul, kime)와 Noto CJK 한글 폰트를 한 줄 명령어로 자동 설치하는 스크립트 생성기입니다.",
    heroTitle: "한글 입력기 자동 설치 스크립트",
    shortUrlTitle: "단축 주소",
    heroTitleTooltip: "초기 화면으로 돌아가기",
    step0Title: "⚡ 0단계: 배포판 선택 없이 한 줄 자동 설치 (권장)",
    step0Desc: "<code>git</code> 설치도, 실행 권한(<code>chmod +x</code>) 변경도 필요 없습니다. 터미널에 아래 명령어 한 줄만 붙여넣으면 사용 중인 배포판(Garuda, Arch, Mint, Ubuntu, Fedora 등)을 자동 감지해 설치합니다. <strong style=\"color:var(--success);\">대부분 0단계 스크립트로 한방에 설치가 끝나며, 설치가 완료되면 1단계로 가실 필요가 없습니다.</strong>",
    btnCopyAutoOneliner: "📋 원라인 복사",
    btnDownloadAuto: "⬇️ 만능 install.sh 다운로드",
    step0Hint: "💡 <code>curl</code>·<code>sudo</code>·<code>bash</code>가 기본 설치되지 않은 <strong>Alpine Linux</strong> 등에서도 자동으로 <code>wget</code>·<code>doas</code>/<code>su</code>·<code>sh</code> 경로를 선택해 동작합니다. (<code>bash</code>·<code>fish</code>·<code>zsh</code>·<code>ash</code>·<code>dash</code> 모든 셸 호환)<br>💡 파일로 직접 받으신 경우 권한 변경(<code>chmod +x</code>) 없이 <code>sh ~/Downloads/install.sh</code> 로 바로 실행할 수 있습니다.<br>💡 IBus를 선호하시는 경우 실행 확인 단계에서 <code>ibus</code>를 입력하거나 <code>--ibus</code> 옵션(<code>... | sh -s -- --ibus</code>)을 전달하세요. (기존 <code>curl ... | sudo bash</code> 방식도 계속 지원)",
    screenshotAlt: "Guix Linux-libre (GNOME)에서 한 줄 스크립트로 ibus 한글 입력기 설치를 완료한 실행 화면 스크린샷",
    step1Kicker: "배포판/에디션 선택형 : 배포판과 에디션을 선택하면 맞춤 스크립트를 생성해 드립니다",
    step1Title: "📋 1단계: 배포판 선택",
    searchLabel: "배포판·데스크톱 빠른 검색",
    searchPlaceholder: "배포판 또는 데스크톱 검색 (예: garuda, 가루다, mint, 민트, bazzite, kde...)",
    btnSearch: "🔍 검색",
    clearSearchBtn: "✕ 초기화",
    distroLabel: "배포판",
    distroPlaceholder: "-- 배포판 선택 --",
    editionLabel: "에디션 / 데스크톱",
    editionPlaceholderFirst: "-- 먼저 배포판 선택 --",
    editionPlaceholder: "-- 에디션 선택 --",
    step2Title: "📄 2단계: 설치 방법 선택 (방법 A 또는 방법 B 중 하나만 실행하세요)",
    step2Intro: "아래 <strong>방법 A</strong>(원라인 명령어로 터미널에서 즉시 실행)와 <strong>방법 B</strong>(파일로 다운로드하거나 복사해서 실행) 중 <strong>편한 방식 하나만 선택</strong>하여 실행하세요. (둘 다 하실 필요가 없습니다!)",
    methodATitle: "⚡ 방법 A: 터미널 한 줄 실행 (가장 추천 — 다운로드 불필요)",
    methodADesc: "터미널(Ctrl+Alt+T)을 열고 아래 명령어를 복사해 붙여넣으면 즉시 설치됩니다.",
    orDivider: "또는 (OR)",
    methodBTitle: "💾 방법 B: 스크립트 파일 직접 다운로드 / 코드 검토",
    methodBDesc: "스크립트 코드를 직접 검토하거나, 다운로드 폴더에서 파일로 직접 실행할 때 사용합니다.",
    btnCopyScript: "📋 복사",
    btnCopyOneliner: "📋 원라인 명령어 복사",
    downloadLabel: (ext) => `⬇️ 다운로드 (.${ext})`,
    step3Title: "✅ 3단계: 설치 후 검증",
    verifyCode: {
      fcitx5: `# 1. fcitx5 상세 진단 (재로그인 후 실행)\nfcitx5-diagnose\n\n# 2. 환경변수 확인 (fcitx 가 출력되어야 함)\nenv | grep -i im_module\n\n# 3. 프로세스 확인\npgrep -af fcitx5\n\n# 4. 설정 확인\ncat ~/.config/fcitx5/profile\ncat ~/.config/fcitx5/config\n\n# 5. 강제 재시작\nfcitx5 -r`,
      ibus: `# 1. ibus 데몬 프로세스 확인\npgrep -af ibus-daemon\n\n# 2. 환경변수 확인 (ibus 가 출력되어야 함)\nenv | grep -i im_module\n\n# 3. GNOME 입력 소스 한글 등록 확인\ngsettings get org.gnome.desktop.input-sources sources\n\n# 4. ibus 한글 엔진 등록 확인\nibus list-engine | grep hangul\n\n# 5. ibus 설정 창 열기 (단축키 및 세부 설정)\nibus-setup`,
      kime: `# 1. kime 시스템 상태 진단\nkime-check\n\n# 2. kime 프로세스 확인\npgrep -af kime\n\n# 3. 환경변수 확인\nenv | grep -i im_module\n\n# 4. kime 설정 파일 확인\ncat ~/.config/kime/config.yaml`
    },
    altKeyTipTitle: "💡 오른쪽 Alt 키 누를 때 Firefox 메뉴바(풀다운)와 한/영 전환이 동시에 작동하는 경우:",
    altKeyTipBody: "일부 노트북이나 키보드에서 오른쪽 Alt 키가 브라우저 메뉴 단축키(Alt)와 한/영 전환을 동시에 호출할 수 있습니다.<br><strong>해결 방법:</strong> 설정 → 키보드 → 키바인딩 (또는 레이아웃) → <strong>키보드 옵션 설정</strong> 체크 → <strong>한국어 한/영키 한자키</strong> → <strong>오른쪽 ALT키를 한/영키로 만들기</strong> 체크 후 적용하세요.",
    step4Title: "📚 지원 현황 확인 후 선택 / 입력기 강제 선택",
    forceImeOptgroup: "── ⌨️ 입력기 강제 선택 (배포판 무관 범용/대안 입력기) ──",
    optgroupPopular: "── 200위권 인기 데스크톱 ──",
    optgroupGeneric: "── 기타 / 기반 배포판 직접 선택 (Generic Base) ──",
    defaultScriptTitle: "스크립트 제목",
    forceImeSectionTitle: "⌨️ 입력기 강제 선택 (배포판 무관 범용/대안 입력기)",
    forceImeSectionDesc: "배포판별 기본 입력기 대신 원하는 한글 입력기를 직접 지정해 설치할 수 있습니다.",
    forceImeTag: "입력기 강제 선택",
    legendImeBadge: "입력기 강제 선택 ⌨️",
    legendImeDesc: "배포판 무관 범용/대안 입력기",
    stickyNavAria: "페이지 탐색 및 언어 설정",
    stickyHomeDefault: "처음 화면",
    stickyHomeReset: "← 처음 화면 (선택 해제)",
    stickyHomeTooltip: "선택을 해제하고 초기 화면으로 돌아가기",
    stickyClearAria: "선택 해제 및 초기 화면으로 돌아가기",
    stickyClearTitle: "선택 해제",
    inlineResetBtn: "↺ 선택 해제 · 처음 화면",
    floatingHomeText: "처음 화면",
    floatingHomeTitle: "선택을 해제하고 초기 화면으로 돌아가기",
    backToTopText: "맨 위로",
    backToTopTitle: "맨 위로 이동",
    aiBtnIdle: "AI도우미",
    aiBtnLoading: "로딩 중...",
    aiBtnOpen: "AI도우미 닫기",
    aiLoadError: "AI도우미를 불러오지 못했습니다",
    toastResetHome: "선택을 해제하고 초기 화면으로 돌아왔습니다",
    footerNote: "이 프로젝트들의 패키지 구성·설정 순서·예외 처리 로직을 참고해 템플릿을 만들었습니다.",
    thProject: "프로젝트",
    thPurpose: "용도",
    thLicense: "라이선스",
    thSource: "출처",
    footerMeta: "MIT License · 커뮤니티 기여 환영",
    refDescs: [
      "Linux Mint Cinnamon fcitx5 완전 마이그레이션 (가장 완성도 높음)",
      "LMDE 7 / 데비안 계열 fcitx5 설치 스크립트 모음",
      "Fedora 42 KDE Plasma fcitx5 설정 가이드 + install-fcitx5.sh",
      "크로스 디스트로 치트시트 + kime 대안 소개",
      "fcitx5-hangul 공식 설정 문서 (환경변수, 프로필, 핫키)",
      "Fedora 공식 패키지 목록 및 alternatives 설정 방식",
      "omarchy-setup-input-hangul - D-Bus로 fcitx5 엔진 동적 추가 방식"
    ],
    badges: { verified: "검증됨 ✅", beta: "베타 ⚠️", experimental: "실험적 🧪", unknown: "알 수 없음 ⚠️" },
    infoLabels: { distro: "배포판", base: "베이스", pkgMgr: "패키지 관리자", imConfig: "입력기 설정", edition: "에디션", scriptId: "스크립트 ID" },
    nixOnelinerLabel: "NixOS 적용 방법 (/etc/nixos/configuration.nix 병합):",
    nixOnelinerBody: (rawUrl, file) => `# 1. 설정 파일 다운로드 또는 위 내용을 복사해 /etc/nixos/configuration.nix 에 병합\ncurl -sL ${rawUrl} -o ${file}\n\n# 2. 시스템 재빌드 및 적용\nsudo nixos-rebuild switch`,
    nixHint: "💡 <code>.nix</code> 파일은 실행 스크립트가 아니며 <code>/etc/nixos/configuration.nix</code> 에 병합해 적용합니다.",
    scmOnelinerLabel: "Guix 선언적 적용 방법 (home.scm / /etc/config.scm 병합):",
    scmOnelinerBody: (rawUrl, file) => `# 1. 설정 파일 다운로드 또는 위 내용을 복사해 ~/home.scm (또는 /etc/config.scm)에 병합\ncurl -sL ${rawUrl} -o ${file}\n\n# 2. Guix Home 또는 System 재구성\nguix home reconfigure ~/home.scm   # 또는: sudo guix system reconfigure /etc/config.scm`,
    scmHint: "💡 <code>.scm</code> 파일은 실행 스크립트가 아니며 <code>home.scm</code> 또는 <code>/etc/config.scm</code>에 병합해 적용합니다. (미작동·즉시 테스트 시 <strong>명령형 즉시 설치</strong> 에디션 또는 <code>install.sh --imperative</code> 대안 사용)",
    shOnelinerLabel: "원라인 설치 명령어 (git·chmod 불필요):",
    shHint: (shellCmd, file) => `💡 파일로 다운로드했다면 <code>chmod +x</code> 없이 <code>sudo ${shellCmd} ~/Downloads/${file}</code> 로 바로 실행하세요.`,
    alpineHint: (rawUrl, file, allowIbusSwitch) => `💡 이미 <code>su root</code>로 root 셸(<code>#</code>)에 들어온 상태라면 <code>doas</code> 없이 <code>wget -qO- ${rawUrl} | sh</code> 로 바로 실행하세요.<br>💡 파일로 다운로드했다면 <code>doas sh ~/Downloads/${file}</code> (root 셸에서는 <code>sh ~/Downloads/${file}</code>)로 실행하세요.${allowIbusSwitch ? `<br>💡 IBus를 원하시면 확인 프롬프트에서 <code>ibus</code>를 입력하거나 <code>... | doas sh -s -- --ibus</code> 옵션을 전달하세요.` : ""}`,
    matrixSummary: (v, b, e) => `검증: ${v} · 베타: ${b} · 실험적: ${e}`,
    matrixBadgeTitle: "클릭해서 바로 선택",
    searchNeedQuery: "검색어를 입력해 주세요",
    searchNoMatch: (q) => `'${q}'에 일치하는 배포판/에디션이 없습니다. 상단 0단계 만능 install.sh 를 사용하거나 다른 키워드로 검색해 보세요.`,
    searchNoMatchToast: "검색 결과가 없습니다",
    searchCountTop: (n) => `검색 결과 ${n}개 중 상위 30개 표시 (클릭하면 바로 스크립트 생성)`,
    searchCountAll: (n) => `검색 결과 ${n}개 (클릭하면 바로 스크립트 생성)`,
    toastSelected: (d, e) => `${d} · ${e} 선택됨`,
    toastAutoCopied: "만능 자동 설치 명령어가 복사되었습니다",
    toastOnelinerCopied: "원라인 명령어가 복사되었습니다",
    toastScriptCopied: "스크립트가 클립보드에 복사되었습니다",
    toastCopyFail: "복사 실패",
    toastAutoDownloaded: "install.sh 다운로드 완료 (sh ~/Downloads/install.sh 로 실행)",
    toastAutoRequested: "install.sh 다운로드 요청됨 (sh ~/Downloads/install.sh 로 실행)",
    toastScriptDownloaded: (f) => `${f} 다운로드 완료`
  },
  en: {
    pageTitle: "Linux Korean Input Method Auto-Installer Generator",
    metaDescription: "Generate one-line Linux Korean input method (fcitx5-hangul, ibus-hangul, kime) and Noto CJK font installation scripts for 200 distros and desktop editions.",
    heroTitle: "Linux Korean Input Method Installer",
    shortUrlTitle: "Short URL",
    heroTitleTooltip: "Reset to home",
    step0Title: "⚡ Step 0: One-Line Auto-Detect Installer (Recommended)",
    step0Desc: "No <code>git</code> required, no <code>chmod +x</code> needed. Paste this single command into your terminal to auto-detect your distro (Garuda, Arch, Mint, Ubuntu, Fedora, etc.) and install Korean input + Noto CJK fonts. <strong style=\"color:var(--success);\">For most users, this Step 0 script finishes everything in one shot — if it succeeds, you do not need to proceed to Step 1.</strong>",
    btnCopyAutoOneliner: "📋 Copy One-Liner",
    btnDownloadAuto: "⬇️ Download install.sh",
    step0Hint: "💡 Works out of the box even on minimal distros without <code>curl</code>/<code>sudo</code>/<code>bash</code> (e.g. <strong>Alpine Linux</strong>) by auto-selecting <code>wget</code>, <code>doas</code>/<code>su</code>, and <code>sh</code>. (Compatible with <code>bash</code>, <code>fish</code>, <code>zsh</code>, <code>ash</code>, <code>dash</code>.)<br>💡 If you downloaded the file manually, run <code>sh ~/Downloads/install.sh</code> directly without <code>chmod +x</code>.<br>💡 Prefer IBus? Type <code>ibus</code> at the confirmation prompt or pass <code>--ibus</code> (<code>... | sh -s -- --ibus</code>). (Legacy <code>curl ... | sudo bash</code> also remains supported.)",
    screenshotAlt: "Screenshot of Korean IME (ibus-hangul) installed via the one-line script on Guix Linux-libre (GNOME)",
    step1Kicker: "Distro / Edition Selection : Select your Linux distribution and edition to generate a tailored setup script",
    step1Title: "📋 Step 1: Select Distribution",
    searchLabel: "Quick Search (Distro / Desktop)",
    searchPlaceholder: "Search distro or desktop (e.g. garuda, mint, bazzite, kde, 가루다...)",
    btnSearch: "🔍 Search",
    clearSearchBtn: "✕ Clear",
    distroLabel: "Distribution",
    distroPlaceholder: "-- Select Distribution --",
    editionLabel: "Edition / Desktop",
    editionPlaceholderFirst: "-- Select Distribution First --",
    editionPlaceholder: "-- Select Edition --",
    step2Title: "📄 Step 2: Choose Installation Method (Choose Option A OR Option B)",
    step2Intro: "Choose <strong>Option A</strong> (One-liner directly in terminal) or <strong>Option B</strong> (Download/copy script file) — <strong>execute only one of them</strong>.",
    methodATitle: "⚡ Option A: Terminal One-Liner (Recommended — No Download Needed)",
    methodADesc: "Open terminal (Ctrl+Alt+T) and paste this single command to install immediately.",
    orDivider: "OR",
    methodBTitle: "💾 Option B: Run Downloaded Script File / Inspect Code",
    methodBDesc: "Use this if you prefer inspecting the shell code or running the script from a downloaded file.",
    btnCopyScript: "📋 Copy",
    btnCopyOneliner: "📋 Copy One-Liner",
    downloadLabel: (ext) => `⬇️ Download (.${ext})`,
    step3Title: "✅ Step 3: Post-Install Verification",
    verifyCode: {
      fcitx5: `# 1. fcitx5 diagnostics (run after re-login)\nfcitx5-diagnose\n\n# 2. Check environment variables (should show fcitx)\nenv | grep -i im_module\n\n# 3. Check running process\npgrep -af fcitx5\n\n# 4. Inspect config files\ncat ~/.config/fcitx5/profile\ncat ~/.config/fcitx5/config\n\n# 5. Force restart\nfcitx5 -r`,
      ibus: `# 1. Check ibus daemon process\npgrep -af ibus-daemon\n\n# 2. Check environment variables (should show ibus)\nenv | grep -i im_module\n\n# 3. Check GNOME input sources\ngsettings get org.gnome.desktop.input-sources sources\n\n# 4. Check ibus Hangul engine\nibus list-engine | grep hangul\n\n# 5. Open ibus setup dialog\nibus-setup`,
      kime: `# 1. Run kime system diagnostics\nkime-check\n\n# 2. Check kime process\npgrep -af kime\n\n# 3. Check environment variables\nenv | grep -i im_module\n\n# 4. Inspect kime config file\ncat ~/.config/kime/config.yaml`
    },
    altKeyTipTitle: "💡 Right Alt Conflict (Firefox menu dropdown & Korean toggle both triggering):",
    altKeyTipBody: "On some laptops or US keyboards, Right Alt triggers the browser menu bar while toggling Korean.<br><strong>Fix:</strong> Settings → Keyboard → Keybindings (or Layout) → <strong>Keyboard Options</strong> → <strong>Korean Hangul/Hanja keys</strong> → check <strong>Make Right Alt a Hangul key</strong> → Apply.",
    step4Title: "📚 Select by Support Status / Force Input Method",
    forceImeOptgroup: "── ⌨️ Force Input Method (Universal / Alternative IMEs) ──",
    optgroupPopular: "── Top 200 Popular Desktops ──",
    optgroupGeneric: "── Other / Generic Base Distros ──",
    defaultScriptTitle: "Script Title",
    forceImeSectionTitle: "⌨️ Force Input Method (Distro-Independent Universal / Alternative IMEs)",
    forceImeSectionDesc: "Directly install a specific Korean input method instead of the distro default.",
    forceImeTag: "Force IME",
    legendImeBadge: "Force IME ⌨️",
    legendImeDesc: "Distro-independent universal / alternative IME",
    stickyNavAria: "Page navigation and language settings",
    stickyHomeDefault: "Home",
    stickyHomeReset: "← Home (Reset)",
    stickyHomeTooltip: "Clear selection and return to home",
    stickyClearAria: "Clear selection and return to home",
    stickyClearTitle: "Clear selection",
    inlineResetBtn: "↺ Clear · Home",
    floatingHomeText: "Home",
    floatingHomeTitle: "Clear selection and return to home",
    backToTopText: "Top",
    backToTopTitle: "Scroll to top",
    aiBtnIdle: "AI Assistant",
    aiBtnLoading: "Loading...",
    aiBtnOpen: "Close AI Assistant",
    aiLoadError: "Failed to load AI Assistant",
    toastResetHome: "Selection cleared — returned to home",
    footerNote: "Templates were created by referencing package setups, configuration order, and edge-case handling from these projects.",
    thProject: "Project",
    thPurpose: "Purpose",
    thLicense: "License",
    thSource: "Source",
    footerMeta: "MIT License · Community Contributions Welcome",
    refDescs: [
      "Complete Linux Mint Cinnamon fcitx5 migration (most thorough reference)",
      "LMDE 7 / Debian-family fcitx5 installation script collection",
      "Fedora 42 KDE Plasma fcitx5 setup guide + install-fcitx5.sh",
      "Cross-distro cheatsheet + kime alternative overview",
      "Official fcitx5-hangul configuration docs (env vars, profile, hotkeys)",
      "Official Fedora package list and alternatives configuration guide",
      "omarchy-setup-input-hangul — dynamic fcitx5 engine registration via D-Bus"
    ],
    badges: { verified: "Verified ✅", beta: "Beta ⚠️", experimental: "Experimental 🧪", unknown: "Unknown ⚠️" },
    infoLabels: { distro: "Distro", base: "Base", pkgMgr: "Package Manager", imConfig: "IM Config", edition: "Edition", scriptId: "Script ID" },
    nixOnelinerLabel: "NixOS Setup (Merge into /etc/nixos/configuration.nix):",
    nixOnelinerBody: (rawUrl, file) => `# 1. Download snippet or copy above into /etc/nixos/configuration.nix\ncurl -sL ${rawUrl} -o ${file}\n\n# 2. Rebuild and switch\nsudo nixos-rebuild switch`,
    nixHint: "💡 <code>.nix</code> is declarative configuration, not a shell script. Merge it into <code>/etc/nixos/configuration.nix</code>.",
    scmOnelinerLabel: "Guix Declarative Setup (Merge into home.scm / /etc/config.scm):",
    scmOnelinerBody: (rawUrl, file) => `# 1. Download snippet or copy above into ~/home.scm (or /etc/config.scm)\ncurl -sL ${rawUrl} -o ${file}\n\n# 2. Reconfigure Guix Home or System\nguix home reconfigure ~/home.scm   # or: sudo guix system reconfigure /etc/config.scm`,
    scmHint: "💡 <code>.scm</code> is declarative configuration, not a shell script. Merge it into <code>home.scm</code> or <code>/etc/config.scm</code>. (If needed as an instant fallback, use the <strong>Imperative Instant Install</strong> edition or <code>install.sh --imperative</code>.)",
    shOnelinerLabel: "One-Line Install Command (No git / chmod needed):",
    shHint: (shellCmd, file) => `💡 If downloaded locally, run <code>sudo ${shellCmd} ~/Downloads/${file}</code> without <code>chmod +x</code>.`,
    alpineHint: (rawUrl, file, allowIbusSwitch) => `💡 If you are already in a <code>su root</code> shell (<code>#</code>), run without <code>doas</code>: <code>wget -qO- ${rawUrl} | sh</code>.<br>💡 If downloaded locally, run <code>doas sh ~/Downloads/${file}</code> (or <code>sh ~/Downloads/${file}</code> as root).${allowIbusSwitch ? `<br>💡 Prefer IBus? Type <code>ibus</code> at the confirmation prompt or pass <code>... | doas sh -s -- --ibus</code>.` : ""}`,
    matrixSummary: (v, b, e) => `Verified: ${v} · Beta: ${b} · Experimental: ${e}`,
    matrixBadgeTitle: "Click to select this edition",
    searchNeedQuery: "Please enter a search keyword",
    searchNoMatch: (q) => `No distributions or editions matched '${q}'. Try the Step 0 universal install.sh above or another keyword.`,
    searchNoMatchToast: "No matching results",
    searchCountTop: (n) => `Showing top 30 of ${n} matches (click to generate script)`,
    searchCountAll: (n) => `${n} match(es) found (click to generate script)`,
    toastSelected: (d, e) => `Selected ${d} · ${e}`,
    toastAutoCopied: "Auto-detect one-liner copied to clipboard",
    toastOnelinerCopied: "One-liner command copied to clipboard",
    toastScriptCopied: "Script copied to clipboard",
    toastCopyFail: "Copy failed",
    toastAutoDownloaded: "Downloaded install.sh (run: sh ~/Downloads/install.sh)",
    toastAutoRequested: "Download started for install.sh (run: sh ~/Downloads/install.sh)",
    toastScriptDownloaded: (f) => `Downloaded ${f}`
  }
};

function tLabel(str) {
  if (currentLang !== "en" || typeof str !== "string") return str;
  return str
    .replaceAll("(기본 권장)", "(Recommended Default)")
    .replaceAll("(기본 에디션)", "(Default Edition)")
    .replaceAll("(기본)", "(Default)")
    .replaceAll("(단일 에디션)", "(Single Edition)")
    .replaceAll("(단일)", "(Single)")
    .replaceAll("(직접 구성)", "(Manual Setup)")
    .replaceAll("(사전 구성 많음)", "(Rich Pre-config)")
    .replaceAll("(사전 구성)", "(Pre-configured)")
    .replaceAll("(별도 항목 참조)", "(See dedicated entry)")
    .replaceAll("(온라인 선택)", "(Online Installer)")
    .replaceAll("(온라인 인스톨러)", "(Online Installer)")
    .replaceAll("(신규 하드웨어 커널)", "(HWE Kernel)")
    .replaceAll("(최신 하드웨어)", "(Latest Hardware)")
    .replaceAll("(COSMIC 곧 전환)", "(COSMIC upcoming)")
    .replaceAll("(동일)", "(Same as GNOME)")
    .replaceAll("(레이아웃 선택 가능)", "(Layout options)")
    .replaceAll("(서버/헤드리스)", "(Server/Headless)")
    .replaceAll("(경량 WM)", "(Lightweight WM)")
    .replaceAll("(CrunchBang 후속)", "(CrunchBang Successor)")
    .replaceAll("(불변 GNOME)", "(Immutable GNOME)")
    .replaceAll("(불변 Debian)", "(Immutable Debian)")
    .replaceAll("(rpm-ostree 불변 OS)", "(rpm-ostree Immutable OS)")
    .replaceAll("(ABRoot 불변 OS)", "(ABRoot Immutable OS)")
    .replaceAll("(불변 OS)", "(Immutable OS)")
    .replaceAll("(NixOS 기반 · Cinnamon)", "(NixOS-based · Cinnamon)")
    .replaceAll("(NixOS 기반 게이밍)", "(NixOS-based Gaming)")
    .replaceAll("(함수형, 설정 파일 기반)", "(Functional, Declarative)")
    .replaceAll("(GNU 함수형)", "(GNU Functional)")
    .replaceAll("Guix 선언적 설정 (home.scm / config.scm · 기본 권장)", "Guix Declarative Config (home.scm / config.scm · Recommended Default)")
    .replaceAll("명령형 즉시 설치 (guix install · 대안/스크린샷 참조)", "Imperative Instant Install (guix install · Fallback / See screenshot)")
    .replaceAll("(대안: ~/.bash_profile)", "(Fallback: ~/.bash_profile)")
    .replaceAll("(스크린샷 참조)", "(See screenshot)")
    .replaceAll("(소스 기반)", "(Source-based)")
    .replaceAll("(Portage 기반)", "(Portage-based)")
    .replaceAll("(KDE/Qt 전용)", "(KDE/Qt only)")
    .replaceAll("(Non-systemd / SysVinit 지원)", "(Non-systemd / SysVinit supported)")
    .replaceAll("(Non-systemd 포함)", "(incl. Non-systemd)")
    .replaceAll("(Bluefin 기반)", "(Bluefin-based)")
    .replaceAll("(Alma 기반 데스크톱)", "(Alma-based Desktop)")
    .replaceAll("(Alpine 기반)", "(Alpine-based)")
    .replaceAll("(apk 기반)", "(apk-based)")
    .replaceAll("(Rust 기반 대안 입력기)", "(Rust Alternative IME)")
    .replaceAll("kime (Rust 기반 경량 입력기 — Wayland/Qt6 일부 미지원)", "kime (Lightweight Rust IME — partial Wayland/Qt6 support)")
    .replaceAll("fcitx5-hangul (표준 범용 한글 입력기)", "fcitx5-hangul (Standard Universal IME)")
    .replaceAll("크로스 배포판 표준 한글 입력기", "Cross-distro Standard Korean IME")
    .replaceAll("ibus-hangul (GNOME 친화 대안 입력기)", "ibus-hangul (GNOME-friendly Alternative IME)")
    .replaceAll("GNOME 네이티브 통합 / 대안 입력기", "GNOME-native Integration / Alternative IME")
    .replaceAll("kime (Rust 기반 경량 입력기)", "kime (Lightweight Rust IME)")
    .replaceAll("Wayland 네이티브 대안 입력기", "Wayland-native Alternative IME")
    .replaceAll("(steamos-readonly 해제)", "(steamos-readonly disabled)")
    .replaceAll("소스 빌드(EL)", "Source Build (EL)")
    .replaceAll("(소스 빌드)", "(Source Build)")
    .replaceAll("Ubuntu/Debian 주요 파생", "Ubuntu/Debian Derivatives")
    .replaceAll("Ubuntu / Debian 주요 파생", "Ubuntu / Debian Derivatives")
    .replaceAll("보안 데비안", "Security Debian")
    .replaceAll("온라인 인스톨러", "Online Installer")
    .replaceAll("사전 구성 많음", "Rich Pre-config")
    .replaceAll("기반 모든 파생 OS", "based Derivative OSes")
    .replaceAll("기반 모든 파생", "based Derivatives")
    .replaceAll("모든 파생", "All Derivatives")
    .replaceAll("기타 Debian / Ubuntu 파생", "Other Debian / Ubuntu Derivatives")
    .replaceAll("기타 Arch Linux 파생", "Other Arch Linux Derivatives")
    .replaceAll("기타 Fedora / RPM 파생", "Other Fedora / RPM Derivatives")
    .replaceAll("기타 openSUSE 파생", "Other openSUSE Derivatives")
    .replaceAll("기타 Debian / Ubuntu 계열", "Other Debian / Ubuntu Family")
    .replaceAll("기타 Arch Linux 계열", "Other Arch Linux Family")
    .replaceAll("기타 Fedora / RPM 계열", "Other Fedora / RPM Family")
    .replaceAll("기타 openSUSE 계열", "Other openSUSE Family")
    .replaceAll("기타 WM", "Other WM")
    .replaceAll("기타 Spin", "Other Spins")
    .replaceAll("/ 기타", "/ Other")
    .replaceAll("기타 ", "Other ")
    .replaceAll("및 RPM ", "& RPM ")
    .replaceAll("파생", "Derivatives")
    .replaceAll("기반", "based")
    .replaceAll("베이스", "Base")
    .replaceAll("계열", "Family")
    .replaceAll("업스트림", "Upstream")
    .replaceAll("수동", "Manual")
    .replaceAll("환경변수", "env vars")
    .replaceAll("에서 선언적 설정", "declarative config")
    .replaceAll("연동", "integration")
    .replaceAll("해제", "unlock")
    .replaceAll("등", "etc.");
}

function detectInitialLang() {
  try {
    const qp = new URLSearchParams(location.search).get("lang");
    if (qp === "en" || qp === "ko") return qp;
  } catch {}
  const defLang = document.documentElement.dataset.defaultLang;
  if (defLang === "en" || defLang === "ko") return defLang;
  try {
    const saved = localStorage.getItem("hangul_installer_lang");
    if (saved === "en" || saved === "ko") return saved;
  } catch {}
  const navLangs = Array.isArray(navigator.languages) && navigator.languages.length
    ? navigator.languages
    : [navigator.language || "ko"];
  return String(navLangs[0] || "ko").toLowerCase().startsWith("ko") ? "ko" : "en";
}

function applyTranslations() {
  const t = I18N[currentLang];
  document.documentElement.lang = currentLang;
  document.title = t.pageTitle;
  const metaDesc = document.getElementById("metaDescription");
  if (metaDesc && t.metaDescription) metaDesc.setAttribute("content", t.metaDescription);

  document.getElementById("btnLangKo").classList.toggle("active", currentLang === "ko");
  document.getElementById("btnLangEn").classList.toggle("active", currentLang === "en");
  const shortUrlLink = document.getElementById("shortUrlLink");
  if (shortUrlLink) shortUrlLink.title = t.shortUrlTitle;

  const heroTitleEl = document.getElementById("heroTitle");
  heroTitleEl.textContent = t.heroTitle;
  heroTitleEl.title = t.heroTitleTooltip;
  document.getElementById("step0Title").textContent = t.step0Title;
  document.getElementById("step0Desc").innerHTML = t.step0Desc;
  document.getElementById("btnCopyAutoOneliner").textContent = t.btnCopyAutoOneliner;
  document.getElementById("btnDownloadAuto").textContent = t.btnDownloadAuto;
  document.getElementById("step0Hint").innerHTML = t.step0Hint;
  const screenshotImg = document.getElementById("screenshotImg");
  if (screenshotImg && t.screenshotAlt) screenshotImg.alt = t.screenshotAlt;

  const step1Kicker = document.getElementById("step1Kicker");
  if (step1Kicker) step1Kicker.textContent = t.step1Kicker;
  const step1HeadingMain = document.getElementById("step1HeadingMain");
  if (step1HeadingMain) step1HeadingMain.textContent = t.step1Title;
  document.getElementById("searchLabel").textContent = t.searchLabel;
  document.getElementById("distroSearchInput").placeholder = t.searchPlaceholder;
  document.getElementById("btnSearch").textContent = t.btnSearch;
  document.getElementById("clearSearchBtn").textContent = t.clearSearchBtn;
  document.getElementById("distroLabel").textContent = t.distroLabel;
  document.getElementById("distroPlaceholderOpt").textContent = t.distroPlaceholder;
  document.getElementById("editionLabel").textContent = t.editionLabel;
  const hintEl = document.getElementById("editionHintText");
  if (hintEl) hintEl.textContent = currentLang === "en" ? "Click your desktop environment" : "원하시는 데스크톱을 클릭하세요";

  const optgroupPopular = document.getElementById("optgroupPopular");
  if (optgroupPopular) optgroupPopular.label = t.optgroupPopular;
  const optgroupGeneric = document.getElementById("optgroupGeneric");
  if (optgroupGeneric) optgroupGeneric.label = t.optgroupGeneric;
  const optgroupForceIme = document.getElementById("optgroupForceIme");
  if (optgroupForceIme) optgroupForceIme.label = t.forceImeOptgroup;

  Array.from(distroSelect.options).forEach(opt => {
    if (!opt.value) return;
    if (!opt.dataset.koLabel) opt.dataset.koLabel = opt.textContent;
    opt.textContent = currentLang === "en" ? tLabel(opt.dataset.koLabel) : opt.dataset.koLabel;
  });

  document.getElementById("step2Title").textContent = t.step2Title;
  document.getElementById("step2Intro").innerHTML = t.step2Intro;
  document.getElementById("methodATitle").textContent = t.methodATitle;
  document.getElementById("methodADesc").textContent = t.methodADesc;
  document.getElementById("orDivider").textContent = t.orDivider;
  document.getElementById("methodBTitle").textContent = t.methodBTitle;
  document.getElementById("methodBDesc").textContent = t.methodBDesc;
  document.getElementById("btnCopyScript").textContent = t.btnCopyScript;
  document.getElementById("btnCopyOneliner").textContent = t.btnCopyOneliner;
  document.getElementById("step3Title").textContent = t.step3Title;
  const verifyBlock = document.getElementById("verifyCodeBlock");
  if (verifyBlock) {
    const dKey = currentDistro && distroSelect ? distroSelect.value : "";
    const imType = resolveImType(dKey, currentEdition);
    verifyBlock.textContent = t.verifyCode[imType] || t.verifyCode.fcitx5;
  }
  const tipTitle = document.getElementById("altKeyTipTitle");
  if (tipTitle) tipTitle.textContent = t.altKeyTipTitle;
  const tipBody = document.getElementById("altKeyTipBody");
  if (tipBody) tipBody.innerHTML = t.altKeyTipBody;
  document.getElementById("step4Title").textContent = t.step4Title;
  const legTitle = document.getElementById("legendTitle");
  if (legTitle) legTitle.textContent = currentLang === "en" ? "Status Legend:" : "색상 / 상태 구분:";
  const legVBadge = document.getElementById("legendVerifiedBadge");
  if (legVBadge) legVBadge.textContent = t.badges.verified;
  const legV = document.getElementById("legendVerifiedDesc");
  if (legV) legV.textContent = currentLang === "en" ? "Most stable & recommended" : "가장 안정적인 권장 환경";
  const legBBadge = document.getElementById("legendBetaBadge");
  if (legBBadge) legBBadge.textContent = t.badges.beta;
  const legB = document.getElementById("legendBetaDesc");
  if (legB) legB.textContent = currentLang === "en" ? "Standard reliable" : "표준 신뢰 단계";
  const legEBadge = document.getElementById("legendExpBadge");
  if (legEBadge) legEBadge.textContent = t.badges.experimental;
  const legE = document.getElementById("legendExpDesc");
  if (legE) legE.textContent = currentLang === "en" ? "Manual setup / special" : "수동 설정/특수 환경";
  const legImeBadge = document.getElementById("legendImeBadge");
  if (legImeBadge) legImeBadge.textContent = t.legendImeBadge;
  const legImeDesc = document.getElementById("legendImeDesc");
  if (legImeDesc) legImeDesc.textContent = t.legendImeDesc;

  const topNavBar = document.getElementById("topNavBar");
  if (topNavBar) topNavBar.setAttribute("aria-label", t.stickyNavAria);
  const stickyHomeLink = document.getElementById("stickyHomeLink");
  if (stickyHomeLink) stickyHomeLink.title = t.stickyHomeTooltip;
  const btnStickyClear = document.getElementById("btnStickyClear");
  if (btnStickyClear) {
    btnStickyClear.setAttribute("aria-label", t.stickyClearAria);
    btnStickyClear.title = t.stickyClearTitle;
  }
  const inlineResetBtn = document.getElementById("inlineResetBtn");
  if (inlineResetBtn) inlineResetBtn.textContent = t.inlineResetBtn;
  const floatingHomeBtn = document.getElementById("floatingHomeBtn");
  if (floatingHomeBtn) floatingHomeBtn.title = t.floatingHomeTitle;
  const floatingHomeText = document.getElementById("floatingHomeText");
  if (floatingHomeText) floatingHomeText.textContent = t.floatingHomeText;
  const backToTopBtn = document.getElementById("backToTopBtn");
  if (backToTopBtn) {
    backToTopBtn.title = t.backToTopTitle;
    backToTopBtn.setAttribute("aria-label", t.backToTopTitle);
  }
  const backToTopText = document.getElementById("backToTopText");
  if (backToTopText) backToTopText.textContent = t.backToTopText;

  document.getElementById("footerNote").textContent = t.footerNote;
  document.getElementById("thProject").textContent = t.thProject;
  document.getElementById("thPurpose").textContent = t.thPurpose;
  document.getElementById("thLicense").textContent = t.thLicense;
  document.getElementById("thSource").textContent = t.thSource;
  document.getElementById("footerMeta").textContent = t.footerMeta;
  if (Array.isArray(t.refDescs)) {
    document.querySelectorAll("[data-ref-desc]").forEach(el => {
      const idx = Number(el.dataset.refDesc);
      if (Number.isInteger(idx) && t.refDescs[idx]) el.textContent = t.refDescs[idx];
    });
  }

  if (!distroSelect.value) {
    editionSelect.innerHTML = `<option id="editionPlaceholderOpt" value="">${t.editionPlaceholderFirst}</option>`;
    if (scriptTitle) scriptTitle.textContent = t.defaultScriptTitle;
    if (downloadBtn) downloadBtn.textContent = t.downloadLabel("sh");
    if (onelinerLabel) onelinerLabel.textContent = t.shOnelinerLabel;
  } else if (currentDistro) {
    const savedEd = currentEdition;
    editionSelect.innerHTML = `<option id="editionPlaceholderOpt" value="">${t.editionPlaceholder}</option>`;
    Object.entries(currentDistro.editions).forEach(([edKey, ed]) => {
      const opt = document.createElement("option");
      opt.value = edKey;
      opt.textContent = tLabel(ed.label);
      editionSelect.appendChild(opt);
    });
    if (savedEd) editionSelect.value = savedEd;
    editionTags.querySelectorAll(".edition-tag").forEach(tag => {
      const ed = currentDistro.editions[tag.dataset.edition];
      if (ed) {
        tag.textContent = tLabel(ed.label) + (ed.status === "experimental" ? " 🧪" : "");
      }
    });
    if (currentEdition) generateScript();
  }

  if (document.getElementById("distroSearchInput").value.trim()) {
    runDistroSearch(false);
  }
  renderSupportMatrix();
  updateSelectionUi();
  if (typeof updateAiLauncherUi === "function") updateAiLauncherUi();
}

function setLang(lang, persist = true) {
  currentLang = lang === "en" ? "en" : "ko";
  if (persist) {
    try { localStorage.setItem("hangul_installer_lang", currentLang); } catch {}
    try {
      const url = new URL(window.location.href);
      if (url.searchParams.has("lang")) {
        url.searchParams.set("lang", currentLang);
        window.history.replaceState(null, "", url.pathname + url.search + url.hash);
      }
    } catch {}
  }
  applyTranslations();
}

let toastTimer = null;
function showToast(msg, type = "success") {
  toast.textContent = msg;
  toast.className = `toast ${type} show`;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toast.classList.remove("show"), 3000);
}

function onDistroChange() {
  const t = I18N[currentLang];
  const key = distroSelect.value;
  distroSelect.classList.toggle("ime-selected", FORCE_IME_KEYS.has(key));
  const editionSection = document.getElementById("editionSection");
  editionSelect.innerHTML = `<option id="editionPlaceholderOpt" value="">${t.editionPlaceholder}</option>`;
  editionTags.innerHTML = "";
  editionTags.style.display = "none";
  scriptCard.style.display = "none";
  verifyCard.style.display = "none";

  if (!key) {
    if (editionSection) editionSection.style.display = "none";
    editionSelect.disabled = true;
    editionSelect.innerHTML = `<option id="editionPlaceholderOpt" value="">${t.editionPlaceholderFirst}</option>`;
    currentDistro = null;
    currentEdition = null;
    clearUrlHash();
    updateSelectionUi();
    return;
  }

  currentDistro = DISTRO_DATA[key];
  editionSelect.disabled = false;
  if (editionSection) editionSection.style.display = "block";

  // 셀렉트 옵션 채우기
  Object.entries(currentDistro.editions).forEach(([edKey, ed]) => {
    const opt = document.createElement("option");
    opt.value = edKey;
    opt.textContent = tLabel(ed.label);
    editionSelect.appendChild(opt);
  });

  // 태그 버튼도 생성
  Object.entries(currentDistro.editions).forEach(([edKey, ed]) => {
    const tag = document.createElement("button");
    tag.type = "button";
    tag.className = "edition-tag" + (edKey === currentDistro.defaultEdition ? " selected" : "");
    tag.textContent = tLabel(ed.label) + (ed.status === "experimental" ? " 🧪" : "");
    tag.dataset.edition = edKey;
    tag.onclick = () => selectEditionTag(edKey);
    if (ed.status === "experimental") {
      tag.classList.add("experimental");
      tag.title = currentLang === "en" ? "Experimental (Manual setup may be needed)" : "실험적 (수동 추가 설정이 필요할 수 있습니다)";
    }
    editionTags.appendChild(tag);
  });
  editionTags.style.display = "flex";

  // 기본 에디션 자동 선택
  selectEdition(currentDistro.defaultEdition);
}

function selectEditionTag(edKey) {
  editionSelect.value = edKey;
  selectEdition(edKey);
  scriptCard.scrollIntoView({ behavior: "smooth", block: "start" });
}

function selectEdition(edKey) {
  if (!currentDistro || !currentDistro.editions[edKey]) return;
  currentEdition = edKey;
  editionSelect.value = edKey;

  // 태그 업데이트
  editionTags.querySelectorAll(".edition-tag").forEach(t => {
    t.classList.toggle("selected", t.dataset.edition === edKey);
  });

  // 스크립트 생성
  generateScript();
  updateSelectionUi();
}

function resolveImType(distroKey, editionKey) {
  if (!distroKey) return "fcitx5";
  if (distroKey === "mx" && editionKey === "antix") return "ibus";
  if (distroKey === "kime") return "kime";
  const tf = typeof getTemplateFamily === "function" ? getTemplateFamily(distroKey) : "";
  if (tf === "rhel-family" || tf === "solus" || tf === "ibus" || distroKey === "ibus") return "ibus";
  return "fcitx5";
}

function generateScript() {
  if (!currentDistro || !currentEdition) return;
  const t = I18N[currentLang];
  const distroKey = distroSelect.value;
  const ed = currentDistro.editions[currentEdition];
  const scriptId = getScriptId(distroKey, currentEdition);
  const templateFamily = getTemplateFamily(distroKey);
  const templateFn = SCRIPT_TEMPLATES[templateFamily] || SCRIPT_TEMPLATES["debian-family"];
  const isGuixScm = distroKey === "guix" && currentEdition === "declarative";
  const ext = distroKey === "nixos" ? "nix" : isGuixScm ? "scm" : "sh";
  const scriptFileName = `${scriptId}.${ext}`;

  const params = {
    distroName: currentDistro.name,
    editionLabel: ed.label,
    scriptId: scriptId,
    distroKey: distroKey,
    editionKey: currentEdition
  };

  const script = templateFn(params);

  // UI 업데이트
  scriptTitle.textContent = `${tLabel(currentDistro.name)} ${tLabel(ed.label)} - ${scriptFileName}`;
  downloadBtn.textContent = t.downloadLabel(ext);
  scriptContent.className = (distroKey === "nixos" || isGuixScm) ? "language-none" : "language-bash";
  scriptContent.textContent = script;
  if (typeof Prism !== "undefined" && Prism.highlightAll) {
    Prism.highlightAll();
  }

  // 배지
  const badgeClassMap = {
    verified: "badge-verified",
    beta: "badge-beta",
    experimental: "badge-experimental"
  };
  const badgeCls = badgeClassMap[ed.status] || "badge-experimental";
  const badgeText = t.badges[ed.status] || t.badges.unknown;
  badgesEl.innerHTML = `<span class="badge ${badgeCls}">${badgeText}</span>`;

  // 배포판/에디션별 안내 문구
  const editionNoticeBox = document.getElementById("editionNoticeBox");
  if (editionNoticeBox) {
    const noticeText = ed.notice && (ed.notice[currentLang] || ed.notice.ko);
    if (noticeText) {
      editionNoticeBox.innerHTML = noticeText;
      editionNoticeBox.style.display = "block";
    } else {
      editionNoticeBox.innerHTML = "";
      editionNoticeBox.style.display = "none";
    }
  }

  // 정보 그리드
  scriptInfo.innerHTML = `
    <div class="info-item"><span class="info-label">${t.infoLabels.distro}</span><span class="info-value">${tLabel(currentDistro.name)}</span></div>
    <div class="info-item"><span class="info-label">${t.infoLabels.base}</span><span class="info-value">${tLabel(currentDistro.base)}</span></div>
    <div class="info-item"><span class="info-label">${t.infoLabels.pkgMgr}</span><span class="info-value">${tLabel(currentDistro.pkgMgr)}</span></div>
    <div class="info-item"><span class="info-label">${t.infoLabels.imConfig}</span><span class="info-value">${tLabel(currentDistro.imConfig)}</span></div>
    <div class="info-item"><span class="info-label">${t.infoLabels.edition}</span><span class="info-value">${tLabel(ed.label)}</span></div>
    <div class="info-item"><span class="info-label">${t.infoLabels.scriptId}</span><span class="info-value">${scriptId}</span></div>
  `;

  // 원라인 명령어 (GitHub Raw URL) 또는 NixOS 적용 안내
  const rawUrl = `https://raw.githubusercontent.com/${GITHUB_REPO}/main/scripts/${templateFamily}/${scriptFileName}`;
  const localRunHint = document.getElementById("localRunHint");
  if (distroKey === "nixos") {
    if (onelinerLabel) onelinerLabel.textContent = t.nixOnelinerLabel;
    oneliner.textContent = t.nixOnelinerBody(rawUrl, scriptFileName);
    localRunHint.innerHTML = t.nixHint;
  } else if (isGuixScm) {
    if (onelinerLabel) onelinerLabel.textContent = t.scmOnelinerLabel;
    oneliner.textContent = t.scmOnelinerBody(rawUrl, scriptFileName);
    localRunHint.innerHTML = t.scmHint;
  } else if (distroKey === "alpine" || (distroKey === "ibus" && currentEdition === "alpine")) {
    if (onelinerLabel) onelinerLabel.textContent = t.shOnelinerLabel;
    oneliner.textContent = `wget -qO- ${rawUrl} | doas sh`;
    localRunHint.innerHTML = t.alpineHint(rawUrl, scriptFileName, distroKey === "alpine");
  } else {
    const shellCmd = "bash";
    if (onelinerLabel) onelinerLabel.textContent = t.shOnelinerLabel;
    oneliner.textContent = `curl -sL ${rawUrl} | sudo ${shellCmd}`;
    localRunHint.innerHTML = t.shHint(shellCmd, scriptFileName);
  }

  // 3단계 검증 코드 맞춤형 업데이트
  const verifyBlock = document.getElementById("verifyCodeBlock");
  if (verifyBlock) {
    const imType = resolveImType(distroKey, currentEdition);
    verifyBlock.textContent = t.verifyCode[imType] || t.verifyCode.fcitx5;
  }

  scriptCard.style.display = "block";
  verifyCard.style.display = "block";
}

function fallbackCopyText(text) {
  const ta = document.createElement("textarea");
  ta.value = text;
  ta.setAttribute("readonly", "");
  ta.style.position = "fixed";
  ta.style.top = "-9999px";
  ta.style.left = "-9999px";
  document.body.appendChild(ta);
  ta.select();
  let ok = false;
  try {
    ok = document.execCommand("copy");
  } catch {
    ok = false;
  }
  document.body.removeChild(ta);
  return ok;
}

function copyTextToClipboard(text, successMsg, failMsg) {
  if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
    navigator.clipboard.writeText(text).then(() => {
      showToast(successMsg);
    }).catch(() => {
      if (fallbackCopyText(text)) showToast(successMsg);
      else showToast(failMsg, "error");
    });
  } else if (fallbackCopyText(text)) {
    showToast(successMsg);
  } else {
    showToast(failMsg, "error");
  }
}

function copyAutoOneliner() {
  const t = I18N[currentLang];
  const cmd = document.getElementById("autoOneliner").textContent;
  copyTextToClipboard(cmd, t.toastAutoCopied, t.toastCopyFail);
}

function triggerDownloadLink(href, filename, revokeAfterMs = 0) {
  const a = document.createElement("a");
  a.href = href;
  a.download = filename;
  a.style.display = "none";
  document.body.appendChild(a);
  a.click();
  a.remove();
  if (revokeAfterMs > 0) {
    setTimeout(() => URL.revokeObjectURL(href), revokeAfterMs);
  }
}

function downloadAutoInstaller() {
  const t = I18N[currentLang];
  const rawUrl = `https://raw.githubusercontent.com/${GITHUB_REPO}/main/install.sh`;
  fetch("install.sh").then(res => {
    if (!res.ok) throw new Error("fetch failed");
    return res.blob();
  }).then(blob => {
    const url = URL.createObjectURL(blob);
    triggerDownloadLink(url, "install.sh", 1500);
    showToast(t.toastAutoDownloaded);
  }).catch(() => {
    triggerDownloadLink(location.protocol === "file:" ? "install.sh" : rawUrl, "install.sh");
    showToast(t.toastAutoRequested);
  });
}

function copyOneliner() {
  const t = I18N[currentLang];
  copyTextToClipboard(oneliner.textContent, t.toastOnelinerCopied, t.toastCopyFail);
}

function copyScript() {
  const t = I18N[currentLang];
  copyTextToClipboard(scriptContent.textContent, t.toastScriptCopied, t.toastCopyFail);
}

const SORTED_KOREAN_ALIASES = Object.entries(KOREAN_ALIASES)
  .sort((a, b) => b[0].length - a[0].length);

function expandSearchQuery(raw) {
  let q = raw.trim().toLowerCase();
  for (const [ko, en] of SORTED_KOREAN_ALIASES) {
    if (q.includes(ko)) {
      q = q.split(ko).join(` ${en} `);
    }
  }
  return q.trim().split(/\s+/).filter(Boolean);
}

function runDistroSearch(autoSelectFirst = false) {
  const t = I18N[currentLang];
  const input = document.getElementById("distroSearchInput");
  const resultsEl = document.getElementById("searchResults");
  const clearBtn = document.getElementById("clearSearchBtn");
  const raw = input.value.trim();

  if (!raw) {
    resultsEl.style.display = "none";
    resultsEl.innerHTML = "";
    clearBtn.style.display = "none";
    if (autoSelectFirst) {
      showToast(t.searchNeedQuery, "error");
      input.focus();
    }
    return;
  }

  clearBtn.style.display = "inline-block";
  const terms = expandSearchQuery(raw);
  const fullQuery = terms.join(" ");
  const matches = [];

  for (const [distroKey, distro] of Object.entries(DISTRO_DATA)) {
    const dKeyLower = distroKey.toLowerCase();
    const dNameLower = distro.name.toLowerCase();
    const dBaseLower = distro.base.toLowerCase();
    const dPkgLower = distro.pkgMgr.toLowerCase();

    for (const [edKey, ed] of Object.entries(distro.editions)) {
      const scriptId = getScriptId(distroKey, edKey);
      const edKeyLower = edKey.toLowerCase();
      const edLabelLower = `${ed.label} ${tLabel(ed.label)}`.toLowerCase();
      const scriptLower = scriptId.toLowerCase();
      const haystack = [
        dKeyLower,
        dNameLower,
        dBaseLower,
        dPkgLower,
        edKeyLower,
        edLabelLower,
        scriptLower
      ].join(" ");

      if (terms.every(term => haystack.includes(term))) {
        let score = 0;
        if (dKeyLower === fullQuery || scriptLower === fullQuery) score += 1000;
        if (dNameLower === fullQuery || edKeyLower === fullQuery) score += 800;
        for (const term of terms) {
          const matchedDistroExact = dKeyLower === term || dNameLower === term;
          if (dKeyLower === term || scriptLower === term) score += 600;
          else if (dKeyLower.startsWith(term)) score += 500;
          else if (dKeyLower.includes(term)) score += 300;
          if (dNameLower.startsWith(term)) score += 250;
          else if (dNameLower.includes(term)) score += 150;
          if ((!matchedDistroExact || edKeyLower === term) && (edKeyLower.includes(term) || edLabelLower.includes(term))) score += 100;
          if (!matchedDistroExact && scriptLower.includes(term)) score += 80;
          if (dBaseLower.includes(term) || dPkgLower.includes(term)) score += 10;
        }
        if (edKey === distro.defaultEdition) score += 50;

        matches.push({
          distroKey,
          editionKey: edKey,
          distroName: distro.name,
          editionLabel: ed.label,
          scriptId,
          score
        });
      }
    }
  }
  matches.sort((a, b) => b.score - a.score);

  // 201위~552위 파생 & 미지원 배포판 검색
  const fallbackMatches = [];
  const unsupportedMatches = [];
  if (typeof DISTRO_FALLBACK_MAP === "object") {
    for (const [fbKey, fb] of Object.entries(DISTRO_FALLBACK_MAP)) {
      const fbKeyLower = fbKey.toLowerCase();
      const fbNameLower = (fb.name || "").toLowerCase();
      const fbBaseLower = (fb.base || "").toLowerCase();
      const fbHintLower = (fb.hint || "").toLowerCase();
      const fbHaystack = [fbKeyLower, fbNameLower, fb.badge || "", fbBaseLower, fbHintLower, fb.reason || ""].join(" ").toLowerCase();
      if (terms.every(term => fbHaystack.includes(term))) {
        if (fb.unsupported) {
          unsupportedMatches.push({ key: fbKey, ...fb });
        } else {
          let fbScore = 0;
          if (fbKeyLower === fullQuery || fbNameLower === fullQuery) fbScore += 1000;
          for (const term of terms) {
            if (fbKeyLower === term || fbNameLower === term) fbScore += 500;
            else if (fbKeyLower.startsWith(term) || fbNameLower.startsWith(term)) fbScore += 300;
            else if (fbKeyLower.includes(term) || fbNameLower.includes(term)) fbScore += 150;
            if (fbBaseLower.includes(term)) fbScore += 30;
            if (fbHintLower.includes(term)) fbScore += 10;
          }
          fallbackMatches.push({ key: fbKey, score: fbScore, ...fb });
        }
      }
    }
    fallbackMatches.sort((a, b) => b.score - a.score);
  }

  resultsEl.innerHTML = "";
  resultsEl.style.display = "block";

  const hasAnyMatch = matches.length > 0 || fallbackMatches.length > 0 || unsupportedMatches.length > 0;

  if (!hasAnyMatch) {
    const empty = document.createElement("div");
    empty.className = "search-meta";
    empty.textContent = t.searchNoMatch(raw);
    resultsEl.appendChild(empty);
  } else {
    // 1. 공식 지원 매칭 리스트
    if (matches.length > 0) {
      const meta = document.createElement("div");
      meta.className = "search-meta";
      const shown = matches.slice(0, 30);
      meta.textContent = matches.length > 30
        ? t.searchCountTop(matches.length)
        : t.searchCountAll(matches.length);
      resultsEl.appendChild(meta);

      const list = document.createElement("div");
      list.className = "search-list";
      for (const m of shown) {
        const btn = document.createElement("button");
        btn.type = "button";
        btn.className = "search-item";
        btn.onclick = () => pickDistroEdition(m.distroKey, m.editionKey);

        const mainSpan = document.createElement("span");
        mainSpan.textContent = `${tLabel(m.distroName)} · ${tLabel(m.editionLabel)}`;
        const subSpan = document.createElement("span");
        subSpan.className = "search-sub";
        subSpan.textContent = `(${m.scriptId})`;

        btn.appendChild(mainSpan);
        btn.appendChild(subSpan);
        list.appendChild(btn);
      }
      resultsEl.appendChild(list);
    }

    // 2. 201위~552위 파생 배포판 매핑 리스트
    if (fallbackMatches.length > 0) {
      const shownFb = fallbackMatches.slice(0, 8);
      const fbMeta = document.createElement("div");
      fbMeta.className = "search-meta";
      fbMeta.style.marginTop = matches.length > 0 ? "0.75rem" : "0";
      fbMeta.textContent = fallbackMatches.length > 8
        ? (currentLang === "en"
          ? `💡 Derivative Distro Guide (showing top 8 of ${fallbackMatches.length} matches): Click to apply base compatible script`
          : `💡 파생 배포판 매핑 가이드 (${fallbackMatches.length}개 중 상위 8개): 클릭하면 기반 호환 스크립트가 적용됩니다`)
        : (currentLang === "en"
          ? `💡 Derivative Distro Guide (${fallbackMatches.length} match): Click to apply base compatible script`
          : `💡 파생 배포판 매핑 가이드 (${fallbackMatches.length}개 발견): 클릭하면 기반 호환 스크립트가 적용됩니다`);
      resultsEl.appendChild(fbMeta);

      const fbList = document.createElement("div");
      fbList.className = "search-list";
      for (const fb of shownFb) {
        const btn = document.createElement("button");
        btn.type = "button";
        btn.className = "search-item fallback";
        btn.onclick = () => {
          pickDistroEdition(fb.targetDistro, fb.targetEdition);
          showToast(currentLang === "en"
            ? `💡 Applied compatible script for ${fb.name}`
            : `💡 ${fb.name} (${fb.badge}) 호환 스크립트가 적용되었습니다`);
        };

        const mainSpan = document.createElement("span");
        mainSpan.textContent = `💡 ${fb.name} (${fb.badge})`;
        const subSpan = document.createElement("span");
        subSpan.className = "search-sub";
        subSpan.textContent = `→ ${fb.base}`;

        btn.appendChild(mainSpan);
        btn.appendChild(subSpan);
        fbList.appendChild(btn);
      }
      resultsEl.appendChild(fbList);
    }

    // 3. 비리눅스 / 독립 OS 미지원 사유 안내
    if (unsupportedMatches.length > 0) {
      for (const u of unsupportedMatches) {
        const box = document.createElement("div");
        box.className = "search-unsupported";
        box.innerHTML = `<strong>⚠️ ${u.name} (${u.badge})</strong>: ${u.reason}`;
        resultsEl.appendChild(box);
      }
    }
  }

  // 4. 어떤 검색어든 목록에 없는 배포판을 위한 4대 기반 OS 빠른 선택 가이드
  const genericBox = document.createElement("div");
  genericBox.className = "search-generic-box";
  const genericTitle = document.createElement("div");
  genericTitle.className = "search-generic-title";
  genericTitle.textContent = currentLang === "en"
    ? "🌐 Unlisted or niche distro? Choose your base Linux family or run universal Step 0:"
    : "🌐 목록에 없는 배포판이신가요? 시스템의 기반 OS를 선택하거나 0단계 만능 스크립트를 사용하세요:";
  genericBox.appendChild(genericTitle);

  const genericList = document.createElement("div");
  genericList.className = "search-list";

  const genericItems = currentLang === "en"
    ? [
        { label: "Debian / Ubuntu Derivatives", distro: "generic-debian", ed: "gnome" },
        { label: "Arch Linux Derivatives", distro: "generic-arch", ed: "kde" },
        { label: "Fedora / RPM Derivatives", distro: "generic-fedora", ed: "workstation" },
        { label: "openSUSE Derivatives", distro: "generic-opensuse", ed: "kde" }
      ]
    : [
        { label: "Debian / Ubuntu 파생", distro: "generic-debian", ed: "gnome" },
        { label: "Arch Linux 파생", distro: "generic-arch", ed: "kde" },
        { label: "Fedora / RPM 파생", distro: "generic-fedora", ed: "workstation" },
        { label: "openSUSE 파생", distro: "generic-opensuse", ed: "kde" }
      ];

  for (const gi of genericItems) {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "search-item generic";
    btn.textContent = gi.label;
    btn.onclick = () => pickDistroEdition(gi.distro, gi.ed);
    genericList.appendChild(btn);
  }
  genericBox.appendChild(genericList);
  resultsEl.appendChild(genericBox);

  if (autoSelectFirst) {
    if (matches.length > 0) {
      const first = matches[0];
      pickDistroEdition(first.distroKey, first.editionKey);
      showToast(t.toastSelected(tLabel(first.distroName), tLabel(first.editionLabel)));
    } else if (fallbackMatches.length > 0) {
      const first = fallbackMatches[0];
      pickDistroEdition(first.targetDistro, first.targetEdition);
      showToast(currentLang === "en"
        ? `💡 Applied compatible script for ${first.name}`
        : `💡 ${first.name} 호환 스크립트가 적용되었습니다`);
    } else {
      showToast(t.searchNoMatchToast, "error");
    }
  }
}

function pickDistroEdition(distroKey, editionKey) {
  if (!DISTRO_DATA[distroKey]) return;
  distroSelect.value = distroKey;
  onDistroChange();
  if (editionKey && DISTRO_DATA[distroKey].editions[editionKey]) {
    selectEdition(editionKey);
  }
  scriptCard.scrollIntoView({ behavior: "smooth", block: "start" });
}

function clearDistroSearch() {
  const input = document.getElementById("distroSearchInput");
  const resultsEl = document.getElementById("searchResults");
  const clearBtn = document.getElementById("clearSearchBtn");
  input.value = "";
  resultsEl.innerHTML = "";
  resultsEl.style.display = "none";
  clearBtn.style.display = "none";
  input.focus();
}

function downloadScript() {
  if (!currentDistro || !currentEdition) return;
  const t = I18N[currentLang];
  const distroKey = distroSelect.value;
  const scriptId = getScriptId(distroKey, currentEdition);
  const isGuixScm = distroKey === "guix" && currentEdition === "declarative";
  const ext = distroKey === "nixos" ? "nix" : isGuixScm ? "scm" : "sh";
  const scriptFileName = `${scriptId}.${ext}`;
  const mime = (distroKey === "nixos" || isGuixScm) ? "text/plain" : "text/x-sh";
  const blob = new Blob([scriptContent.textContent], { type: mime });
  const url = URL.createObjectURL(blob);
  triggerDownloadLink(url, scriptFileName, 1500);
  showToast(t.toastScriptDownloaded(scriptFileName));
}

// ──────────────────────────────────────────────────────────────
// 지원 매트릭스 렌더링
// ──────────────────────────────────────────────────────────────
function renderSupportMatrix() {
  const openKeys = new Set();
  if (supportMatrix) {
    supportMatrix.querySelectorAll("details.matrix-item[open]").forEach(el => {
      if (el.dataset.distroKey) openKeys.add(el.dataset.distroKey);
    });
  }
  const t = I18N[currentLang];
  const entries = Object.entries(DISTRO_DATA);
  const distroEntries = entries.filter(([key]) => !FORCE_IME_KEYS.has(key));
  const imeEntries = entries.filter(([key]) => FORCE_IME_KEYS.has(key));

  const renderMatrixEntry = (key, d, isForceIme) => {
    const verified = Object.values(d.editions).filter(e => e.status === "verified").length;
    const beta = Object.values(d.editions).filter(e => e.status === "beta").length;
    const exp = Object.values(d.editions).filter(e => e.status === "experimental").length;
    const titleHtml = isForceIme
      ? `<span class="matrix-item-title-wrap"><span class="matrix-item-name">${tLabel(d.name)}</span><span class="badge badge-ime">${t.forceImeTag}</span></span>`
      : `<span>${tLabel(d.name)}</span>`;
    return `
      <details class="matrix-item${isForceIme ? " ime-override" : ""}" data-distro-key="${key}">
        <summary>
          ${titleHtml}
          <span style="font-size:0.8rem; color:var(--muted);">${tLabel(d.base)} · ${tLabel(d.pkgMgr)}</span>
        </summary>
        <div style="margin-top:0.5rem; display:flex; flex-wrap:wrap; gap:0.4rem;">
          ${Object.entries(d.editions).map(([ek, e]) => `
            <button type="button" class="badge ${({
              verified: "badge-verified",
              beta: "badge-beta",
              experimental: "badge-experimental"
            })[e.status] || "badge-experimental"}" style="font-size:0.7rem;" onclick="pickDistroEdition('${key}', '${ek}')" title="${t.matrixBadgeTitle}">${tLabel(e.label)}</button>
          `).join("")}
        </div>
        <div style="margin-top:0.5rem; font-size:0.75rem; color:var(--muted);">
          ${t.matrixSummary(verified, beta, exp)}
        </div>
      </details>
    `;
  };

  let html = distroEntries.map(([key, d]) => renderMatrixEntry(key, d, false)).join("");
  if (imeEntries.length > 0) {
    html += `
      <div class="matrix-ime-section">
        <div class="matrix-ime-header">
          <h3 class="matrix-ime-title">${t.forceImeSectionTitle}</h3>
          <p class="matrix-ime-desc">${t.forceImeSectionDesc}</p>
        </div>
        ${imeEntries.map(([key, d]) => renderMatrixEntry(key, d, true)).join("")}
      </div>
    `;
  }
  supportMatrix.innerHTML = html;
  if (openKeys.size > 0) {
    supportMatrix.querySelectorAll("details.matrix-item[data-distro-key]").forEach(el => {
      if (openKeys.has(el.dataset.distroKey)) el.open = true;
    });
  }
}

// ──────────────────────────────────────────────────────────────
// 홈 복귀 / URL 정리 / 스크롤 상태 보조
// ──────────────────────────────────────────────────────────────
function getCleanHomeUrl() {
  const path = location.protocol === "file:"
    ? location.pathname
    : (location.pathname.replace(/\/index\.html$/i, "/") || "/");
  return path + location.search;
}

function clearUrlHash() {
  const hasIndexHtml = location.protocol !== "file:" && /\/index\.html$/i.test(location.pathname);
  if (!location.hash && !hasIndexHtml) return;
  const cleanUrl = getCleanHomeUrl();
  if (window.history && window.history.replaceState) {
    try {
      window.history.replaceState(null, "", cleanUrl);
      return;
    } catch {}
  }
  window.location.href = cleanUrl;
}

function prefersReducedMotion() {
  return Boolean(window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches);
}

function scrollToTopClean() {
  window.scrollTo({ top: 0, behavior: prefersReducedMotion() ? "auto" : "smooth" });
  const heroTitle = document.getElementById("heroTitle");
  if (heroTitle && typeof heroTitle.focus === "function") {
    heroTitle.focus({ preventScroll: true });
  }
}

function updateSelectionUi() {
  const t = I18N[currentLang];
  const hasSelection = Boolean(currentDistro && distroSelect.value);
  const topNavBar = document.getElementById("topNavBar");
  const stickyHomeLink = document.getElementById("stickyHomeLink");
  const stickyHomeText = document.getElementById("stickyHomeText");
  const chip = document.getElementById("activeSelectionChip");
  const chipText = document.getElementById("activeSelectionText");
  const inlineResetBtn = document.getElementById("inlineResetBtn");
  const floatingHomeBtn = document.getElementById("floatingHomeBtn");

  if (topNavBar) topNavBar.classList.toggle("has-selection", hasSelection);
  if (stickyHomeLink) {
    stickyHomeLink.classList.toggle("is-active", hasSelection);
    stickyHomeLink.setAttribute("aria-label", hasSelection ? t.stickyHomeReset : t.stickyHomeDefault);
  }
  if (stickyHomeText) stickyHomeText.textContent = hasSelection ? t.stickyHomeReset : t.stickyHomeDefault;
  if (inlineResetBtn) inlineResetBtn.hidden = !hasSelection;
  if (floatingHomeBtn) floatingHomeBtn.hidden = !hasSelection;

  if (chip && chipText) {
    if (hasSelection) {
      const ed = currentEdition ? currentDistro.editions[currentEdition] : null;
      chipText.textContent = ed
        ? `${tLabel(currentDistro.name)} · ${tLabel(ed.label)}`
        : tLabel(currentDistro.name);
      chip.hidden = false;
    } else {
      chipText.textContent = "";
      chip.hidden = true;
    }
  }
}

function resetToHome({ updateUrl = true, scrollTop = true, showNotice = false } = {}) {
  const t = I18N[currentLang];
  if (distroSelect.value) {
    distroSelect.value = "";
  }
  onDistroChange();

  const searchInput = document.getElementById("distroSearchInput");
  const resultsEl = document.getElementById("searchResults");
  const clearBtn = document.getElementById("clearSearchBtn");
  if (searchInput) searchInput.value = "";
  if (resultsEl) {
    resultsEl.innerHTML = "";
    resultsEl.style.display = "none";
  }
  if (clearBtn) clearBtn.style.display = "none";

  if (supportMatrix) {
    supportMatrix.querySelectorAll("details.matrix-item[open]").forEach(el => {
      el.open = false;
    });
  }

  if (updateUrl) {
    clearUrlHash();
  }
  updateSelectionUi();

  if (scrollTop) {
    scrollToTopClean();
  }
  if (showNotice) {
    showToast(t.toastResetHome);
  }
}

function handleHomeResetClick(event) {
  if (event && (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey || event.button === 1)) {
    return;
  }
  if (event) event.preventDefault();

  const searchInput = document.getElementById("distroSearchInput");
  const hasSearch = Boolean(searchInput && searchInput.value.trim());
  const hasOpenMatrix = Boolean(supportMatrix && supportMatrix.querySelector("details.matrix-item[open]"));
  const hasIndexHtml = location.protocol !== "file:" && /\/index\.html$/i.test(location.pathname);

  if (currentDistro || distroSelect.value || location.hash || hasIndexHtml || hasSearch || hasOpenMatrix) {
    resetToHome({ updateUrl: true, scrollTop: true, showNotice: true });
  } else {
    scrollToTopClean();
  }
}

let isSyncingFromHash = false;
function syncFromHash() {
  if (isSyncingFromHash) return;
  isSyncingFromHash = true;
  try {
    if (!location.hash) {
      resetToHome({ updateUrl: false, scrollTop: false, showNotice: false });
      return;
    }
    const [distro, edition] = location.hash.slice(1).split("/");
    if (DISTRO_DATA[distro]) {
      if (distroSelect.value !== distro) {
        distroSelect.value = distro;
        onDistroChange();
      }
      if (edition && DISTRO_DATA[distro].editions[edition] && currentEdition !== edition) {
        origSelectEdition(edition);
        updateSelectionUi();
      }
    }
  } finally {
    isSyncingFromHash = false;
  }
}

function isPageReload() {
  try {
    if (window.performance && typeof performance.getEntriesByType === "function") {
      const navEntries = performance.getEntriesByType("navigation");
      if (navEntries && navEntries.length > 0 && navEntries[0].type) {
        return navEntries[0].type === "reload";
      }
    }
    if (window.performance && performance.navigation) {
      return performance.navigation.type === 1;
    }
  } catch {}
  return false;
}

// ──────────────────────────────────────────────────────────────
// 초기화
// ──────────────────────────────────────────────────────────────
const INITIAL_IS_RELOAD = isPageReload();
if (INITIAL_IS_RELOAD && location.hash && "scrollRestoration" in history) {
  try { history.scrollRestoration = "manual"; } catch {}
}

document.addEventListener("DOMContentLoaded", () => {
  setLang(detectInitialLang(), false);
  if (INITIAL_IS_RELOAD) {
    // F5 등 새로고침 시 선택된 해시(#distro/edition)를 제거하고 초기 주소로 복귀
    resetToHome({ updateUrl: true, scrollTop: false, showNotice: false });
    window.scrollTo(0, 0);
  } else if (location.hash) {
    // 직접 링크 접속 시 URL 해시로 프리셋 지원 (예: #mint/cinnamon)
    const [distro, edition] = location.hash.slice(1).split("/");
    if (DISTRO_DATA[distro]) {
      distroSelect.value = distro;
      onDistroChange();
      if (edition && DISTRO_DATA[distro].editions[edition]) {
        selectEdition(edition);
      }
    }
  }
  updateSelectionUi();

  const supportsScrollState = typeof CSS !== "undefined" && CSS.supports && CSS.supports("container-type", "scroll-state");
  if (!supportsScrollState && "IntersectionObserver" in window) {
    const sentinel = document.querySelector(".scroll-sentinel");
    const stickyBar = document.getElementById("topBarSticky");
    if (sentinel) {
      document.documentElement.classList.add("js-scroll-fallback");
      const observer = new IntersectionObserver(
        ([entry]) => {
          const scrolled = !entry.isIntersecting;
          document.documentElement.classList.toggle("is-scrolled", scrolled);
          if (stickyBar) stickyBar.classList.toggle("is-stuck", scrolled);
        },
        { root: null, threshold: 0 }
      );
      observer.observe(sentinel);
    }
  }

  const floatingActions = document.getElementById("floatingActions");
  if (floatingActions) {
    floatingActions.addEventListener("focusout", (e) => {
      if (!e.relatedTarget && window.scrollY <= 2) {
        const stickyHomeLink = document.getElementById("stickyHomeLink");
        if (stickyHomeLink) stickyHomeLink.focus({ preventScroll: true });
      }
    });
  }

  initAiLauncher();
});

// ──────────────────────────────────────────────────────────────
// AI도우미 플로팅 런처 (page-agent 지연 로드 + 토글/재오픈 지원)
// ──────────────────────────────────────────────────────────────
const PAGE_AGENT_SCRIPT_SRC =
  "https://cdn.jsdelivr.net/npm/page-agent@1.5.7/dist/iife/page-agent.demo.js";
const PAGE_AGENT_SCRIPT_ID = "page-agent-demo-script";

let aiIsLoading = false;
let aiIsOpen = false;
let aiSavedConfig = null;
let aiAttachedAgent = null;
let aiPollTimer = null;

function updateAiLauncherUi() {
  const btn = document.getElementById("ai-trigger-btn");
  if (!btn) return;
  const t = I18N[currentLang] || I18N.ko;

  btn.textContent = aiIsLoading
    ? t.aiBtnLoading
    : aiIsOpen
      ? t.aiBtnOpen
      : t.aiBtnIdle;
  btn.classList.toggle("is-open", aiIsOpen && !aiIsLoading);
  btn.setAttribute("aria-busy", String(aiIsLoading));
  btn.setAttribute("aria-expanded", String(aiIsOpen));
  if (aiIsLoading) {
    btn.setAttribute("aria-disabled", "true");
  } else {
    btn.removeAttribute("aria-disabled");
  }
}

function handleAiAgentDispose() {
  aiIsOpen = false;
  updateAiLauncherUi();
}

function detachAiDisposeListener() {
  if (aiAttachedAgent) {
    aiAttachedAgent.removeEventListener("dispose", handleAiAgentDispose);
    aiAttachedAgent = null;
  }
}

function attachAiDisposeListener(agent) {
  if (!agent || aiAttachedAgent === agent) return;
  detachAiDisposeListener();
  if (typeof agent.addEventListener === "function") {
    agent.addEventListener("dispose", handleAiAgentDispose);
    aiAttachedAgent = agent;
  }
}

function bindLoadedAiAgent() {
  const sync = () => {
    const agent = window.pageAgent;
    if (!agent || agent.disposed) return false;

    if (agent.config) {
      aiSavedConfig = agent.config;
    }
    attachAiDisposeListener(agent);
    aiIsLoading = false;
    aiIsOpen = true;
    updateAiLauncherUi();
    return true;
  };

  if (sync()) return;

  if (aiPollTimer !== null) {
    window.clearInterval(aiPollTimer);
  }

  let attempts = 0;
  aiPollTimer = window.setInterval(() => {
    attempts += 1;
    if (sync() || attempts >= 40) {
      if (aiPollTimer !== null) {
        window.clearInterval(aiPollTimer);
        aiPollTimer = null;
      }
      if (aiIsLoading) {
        aiIsLoading = false;
        updateAiLauncherUi();
      }
    }
  }, 50);
}

function loadAiDemoScript() {
  aiIsLoading = true;
  updateAiLauncherUi();

  const oldScript = document.getElementById(PAGE_AGENT_SCRIPT_ID);
  if (oldScript) {
    oldScript.remove();
  }

  const script = document.createElement("script");
  script.id = PAGE_AGENT_SCRIPT_ID;
  script.src = PAGE_AGENT_SCRIPT_SRC;
  script.crossOrigin = "anonymous";
  script.onload = () => {
    bindLoadedAiAgent();
  };
  script.onerror = () => {
    aiIsLoading = false;
    aiIsOpen = false;
    updateAiLauncherUi();
    const t = I18N[currentLang] || I18N.ko;
    showToast(t.aiLoadError, "error");
  };
  document.body.appendChild(script);
}

function handleAiToggleClick() {
  if (aiIsLoading) return;

  const agent = window.pageAgent;
  const isAlive =
    Boolean(agent) &&
    !agent.disposed &&
    Boolean(agent.panel && agent.panel.wrapper) &&
    document.body.contains(agent.panel.wrapper);

  // 1. 이미 열려 있으면 숨기기 (대화 상태 유지)
  if (aiIsOpen && isAlive) {
    agent.panel.hide();
    aiIsOpen = false;
    updateAiLauncherUi();
    return;
  }

  // 2. 살아 있지만 숨겨져 있으면 다시 표시
  if (isAlive) {
    attachAiDisposeListener(agent);
    agent.panel.show();
    aiIsOpen = true;
    updateAiLauncherUi();
    return;
  }

  // 3. 패널 X 버튼으로 dispose된 경우, 이미 로드된 PageAgent로 즉시 재생성
  if (typeof window.PageAgent === "function" && aiSavedConfig) {
    const nextAgent = new window.PageAgent(aiSavedConfig);
    window.pageAgent = nextAgent;
    attachAiDisposeListener(nextAgent);
    if (nextAgent.panel && typeof nextAgent.panel.show === "function") {
      nextAgent.panel.show();
    }
    aiIsOpen = true;
    updateAiLauncherUi();
    return;
  }

  // 4. 최초 실행: 데모 스크립트 동적 로드
  loadAiDemoScript();
}

function initAiLauncher() {
  const btn = document.getElementById("ai-trigger-btn");
  if (!btn) return;
  btn.addEventListener("click", handleAiToggleClick);
  updateAiLauncherUi();
  window.addEventListener("pagehide", () => {
    if (aiPollTimer !== null) {
      window.clearInterval(aiPollTimer);
      aiPollTimer = null;
    }
    detachAiDisposeListener();
  });
}

// 해시/히스토리 변경 감지 (뒤로 가기 / 앞으로 가기 / 수동 해시 삭제 시)
window.addEventListener("hashchange", syncFromHash);
window.addEventListener("popstate", syncFromHash);

// 해시 업데이트 함수 (replaceState 사용하여 hashchange 루프 방지)
function updateHash() {
  if (isSyncingFromHash) return;
  if (currentDistro && currentEdition) {
    const distroKey = distroSelect.value;
    const newHash = `#${distroKey}/${currentEdition}`;
    const targetUrl = getCleanHomeUrl() + newHash;
    if (location.hash !== newHash || (location.protocol !== "file:" && /\/index\.html$/i.test(location.pathname))) {
      if (window.history && window.history.replaceState) {
        window.history.replaceState(null, "", targetUrl);
      } else {
        location.hash = `${distroKey}/${currentEdition}`;
      }
    }
  }
}
// selectEdition에서 호출하도록 패치
const origSelectEdition = selectEdition;
selectEdition = function(edKey) {
  origSelectEdition(edKey);
  updateHash();
};
