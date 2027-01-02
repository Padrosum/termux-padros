#!/data/data/com.termux/files/usr/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Padros'un Termux'u: Luna renkleri, fish, gerçek ay evreli açılış, kısa komutlar.
#
#   bash termux-padros.sh           kur ya da eksikleri tamamla (tekrar çalıştırmak güvenli)
#   bash termux-padros.sh guncelle  son sürümü indir, her şeyi yükselt
#   bash termux-padros.sh durum     ne kurulu, ne eksik
#   bash termux-padros.sh isim AD   selamdaki adı değiştir
#   bash termux-padros.sh asya [yol|push]  ikinci beynini OpenCode ile aç / yerini değiştir / gönder
#   bash termux-padros.sh yedek gonder|al  notları ve ayarları şifreli olarak gizli GitHub deposuna koy / geri getir
#   bash termux-padros.sh geri      ilk kurulumdan önceki ayarlara dön
#
# Her adım kendi başınadır: biri takılırsa ötekiler sürer, sonda neyin eksik kaldığı yazılır.
# Claude Code isteğe bağlıdır: bash termux-padros.sh claude
# PADROS_DILSIZ=1 verilirse Rust, Ruby ve Python atlanır.
set -uo pipefail
umask 022   # bazı telefonlarda 077; dpkg-deb 700 izinli klasörden paket yapmaz

SURUM=2.14
# Yalnız sınamayı geçen etiketli sürümler burada yayımlanır (.github/workflows/termux.yml).
KENDI=https://github.com/Padrosum/termux-padros/releases/latest/download/termux-padros.sh
ANA_AYNA=https://packages-cf.termux.dev/apt/termux-main/
YEDEK="$HOME/.padros-yedek"
KOPYA="$HOME/.termux/termux-padros.sh"
GUNLUK="$HOME/.termux/padros-kurulum.log"
FETCH="$HOME/.config/fastfetch/config.jsonc"
FETCH_LOGO="$HOME/.config/fastfetch/padros-logo"   # .txt durgun hâli, .sh canlısı
MASAUSTU="$HOME/.config/padros/tmux.conf"
MENU="$HOME/.config/padros/menu.sh"
MASA="$HOME/.config/padros/masa.sh"
DUZEN="$HOME/.config/padros/duzen"
ISIM="$HOME/.config/padros/isim"   # yalnız bu cihazda durur
BEYIN="$HOME/.config/padros/beyin" # ikinci beyin: klasör yolu ya da GitHub deposu
MEHTAP="$HOME/.config/padros/mehtap-acildi"
YEDEK_DEPO=termux-yedek                        # GitHub hesabındaki gizli depo
YEDEK_YER="$HOME/.local/share/padros-yedek"    # onun buradaki kopyası; içinde yalnız şifreli dosya var
YEDEK_LISTE="$HOME/.config/padros/yedek-liste"
YEDEK_ALICI="$HOME/.config/padros/yedek-alici" # açık anahtar: şifreler, açamaz
DOSYALAR=(.termux/colors.properties .termux/termux.properties .termux/font.ttf
          .termux/shell .termux/termux-padros.sh .hushlogin
          .config/fish/conf.d/padros.fish .local/bin/gez)

TEMEL=(fish git gh fzf zoxide eza bat ripgrep fd neovim helix lazygit openssh gawk xz-utils curl termux-api fastfetch age tmux
       tor libandroid-execinfo)   # tor paketi bu kitaplığı istemeyi unutuyor, onsuz açılmaz
DILLER=(rust ruby python)
DOSYA_PAKETLERI=(yazi 7zip chafa file termux-tools)
KOMUTLAR=(yazi chafa file dosya doktor asya fish git gh fzf zoxide eza bat rg fd nvim hx lazygit ssh gawk curl ae gez guncelle rustc cargo ruby python paylas mehtap fastfetch tor age tmux izle ajan kopru)
[ "$(uname -m)" != aarch64 ] || KOMUTLAR+=(ajan-zeka)   # model yalnız arm64 için
case $(uname -m) in aarch64|x86_64) KOMUTLAR+=(opencode) ;; esac   # Termux'ta 32 bit paketi yok

FONT_URL=https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/JetBrainsMono.tar.xz
FONT_SHA=ef552a3e638f25125c6ad4c51176a6adcdce295ab1d2ffacf0db060caf8c1582
AE_SURUM=0.1.3
AE_URL=https://github.com/Padrosum/aether-paketler/releases/download/v$AE_SURUM
AE_SHA_aarch64=143b89a83d0a38a33182039dc0c9fe9d5b6e3de1e6f1e865c56524b2f6245567
AE_SHA_x86_64=a48a63f5bbecb597c2969848de38b8897bc9b0c128c31dc4385e808871172e17
AE_IKILI_aarch64=8d4cd13019e8b35ab6febcc4dc8bc7145b9e8a9a8b0c64928b4330fca222da1f
AE_IKILI_x86_64=1bacc0dd5217e2b8f1395b2aa9aedd33030b6cdcc86632d1fa337bd3e820489b
AE_DEPO=https://github.com/Padrosum/aether-paketler

de()    { printf '\e[38;2;197;164;255m•\e[0m %s\n' "$*"; }
tamam() { printf '  \e[38;2;143;227;180m✓\e[0m %s\n' "$*"; }
uyar()  { printf '\e[38;2;255;211;138m!\e[0m %s\n' "$*" >&2; }

SORUN=()
# adim AD KOMUT...: çıktıyı ekrana ve günlüğe yazar, hata olursa not edip sürer.
adim() {
  local ad=$1; shift
  de "$ad"; echo "=== $ad" >> "$GUNLUK"
  if "$@" 2>&1 </dev/null | tee -a "$GUNLUK"; then return 0; fi
  uyar "$ad: olmadı, sürdürüyorum."
  echo "!!! $ad başarısız" >> "$GUNLUK"
  SORUN+=("$ad"); return 1
}

# Aether renkleri uyguladıysa o dosya onundur; dokunursak "dışarıdan değişti" der.
aether_renkte() { [ -e "$HOME/.aether/applied" ]; }
yenile() {
  timeout 10 termux-reload-settings >/dev/null 2>&1
  rm -f "$HOME/.cache/padros/guncelleme"   # çubuktaki sayı yeniden hesaplansın
  [ ! -s "$MASAUSTU" ] || timeout 5 tmux -L padros source-file "$MASAUSTU" >/dev/null 2>&1 || true
}
calisir() { command -v "$1" >/dev/null 2>&1; }
# Dosya sembolik bağlantıysa hedefini ezmemek için önce bağlantıyı kaldır.
yaz() { mkdir -p "$(dirname "$HOME/$1")" && rm -f "$HOME/$1" && cat > "$HOME/$1"; }

# --- paketler

apt_() {
  DEBIAN_FRONTEND=noninteractive apt-get -y -o DPkg::Lock::Timeout=60 \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

# Android kurulumu yarıda öldürdüyse apt her seferinde "dpkg was interrupted" der.
onar() {
  dpkg --configure -a --force-confdef --force-confold
  apt_ -f install
}

# apt bazı indirme hatalarında da 0 döner; listeye gerçekten bakılır.
liste_saglam() { "$@" && [ -n "$(apt-cache policy fish 2>/dev/null | grep -E 'Candidate: [0-9]')" ]; }

# pkg aynanın yalnız açıldığına bakar. Eşitlemesi yarım kalmış ayna "File has unexpected size" verir.
listeler() {
  local l="$PREFIX/etc/apt/sources.list"
  liste_saglam pkg update && return 0
  uyar "Paket aynası sorunlu, başkası deneniyor."
  liste_saglam pkg --check-mirror update && return 0
  uyar "Termux'un ana adresi deneniyor."
  cp "$l" "$l.padros" 2>/dev/null
  echo "deb $ANA_AYNA stable main" > "$l"
  liste_saglam apt-get update && return 0
  [ -e "$l.padros" ] && mv "$l.padros" "$l"
  return 1
}

# Toplu kurulum olmazsa tek tek: bir paketin sorunu ötekileri götürmesin.
paket_kur() {
  local p kalan=()
  apt_ install "$@" && return 0
  apt_ -f install
  for p; do apt_ install "$p" || kalan+=("$p"); done
  [ ${#kalan[@]} = 0 ] && return 0
  echo "Kurulamayan: ${kalan[*]}"; return 1
}

diller() {
  local bos; bos=$(df -Pk "$PREFIX" | awk 'END{print int($4/1024)}')
  if ! calisir rustc && [ "$bos" -lt 2000 ]; then
    echo "Yer yetmiyor: $bos MB boş, yaklaşık 2000 MB gerekir."; return 1
  fi
  paket_kur "${DILLER[@]}"
}

# indir URL SHA HEDEF: yanına indirip doğrular, yarım dosya çalışanın yerine geçmez.
indir_dogrula() {
  curl -fsSL --retry 3 --connect-timeout 20 -o "$3.yeni" "$1" &&
    echo "$2  $3.yeni" | sha256sum -c --quiet && mv -f "$3.yeni" "$3" && return 0
  rm -f "$3.yeni"; echo "İnmedi ya da doğrulanamadı: $1"; return 1
}

ae_kur() {
  local m sha ikili d r=1; m=$(dpkg --print-architecture); sha=AE_SHA_$m ikili=AE_IKILI_$m
  if [ "$(ae -V 2>/dev/null)" != "ae $AE_SURUM" ] && ! ae_yeni; then
    [ -n "${!sha-}" ] || { echo "ae bu işlemci için derlenmedi: $m"; return 1; }
    d=$(mktemp -d)
    # Bazı telefonlarda apt sağlam .deb dosyasını okuyamıyor: apt, olmazsa dpkg, olmazsa yalın program.
    if indir_dogrula "$AE_URL/ae_$AE_SURUM-1_$m.deb" "${!sha}" "$d/ae.deb"; then
      apt_ install --reinstall "$d/ae.deb" && r=0
      [ $r = 0 ] || { echo "apt kuramadı, dpkg deneniyor."; dpkg-deb -I "$d/ae.deb"; dpkg -i "$d/ae.deb" && r=0; }
    fi
    if [ $r != 0 ]; then
      echo "Paket kurulamadı, program doğrudan konuyor."
      indir_dogrula "$AE_URL/ae-$m" "${!ikili}" "$d/ae" && install -m755 "$d/ae" "$PREFIX/bin/ae" && r=0
    fi
    rm -rf "$d"; [ $r = 0 ] || return 1
  fi
  ae -V || return 1
  # Başka bir depo seçildiyse ona dokunma.
  ae -Pg | grep '^depo=' >/dev/null || ae --depo "$AE_DEPO" --save || return 1
  ae -Sya
}
# Kurulu ae çalışıyor ve bu script'in bildiğinden yeniyse eskisini üstüne kurma.
ae_yeni() {
  local s; s=$(ae -V 2>/dev/null) || return 1
  dpkg --compare-versions "${s#ae }" gt "$AE_SURUM"
}

izle_kur() { ae -S aether/izle --needed --noconfirm; }
paylas_kur() { ae -S aether/paylas --needed --noconfirm; }

# Resmî Linux ikilisini Android bağlayıcısı açamaz. Claude kendi Alpine evini kullanır.
claude_kur() {
  local hedef="$HOME/.local/bin/claude" gecici
  case $(uname -m) in aarch64|x86_64) ;; *) uyar "Claude Code bu mimaride atlandı"; return 0 ;; esac
  if [ -e "$hedef" ] || [ -L "$hedef" ] || calisir claude; then
    if [ -L "$hedef" ] || [ ! -f "$hedef" ] || ! grep -qxF '# Padros Claude başlatıcısı' "$hedef" 2>/dev/null; then
      de "Mevcut claude kurulumuna dokunmadım"; return 0
    fi
  fi
  calisir proot-distro || paket_kur proot-distro || return 1
  proot-distro login padros-claude -- true >/dev/null 2>&1 ||
    proot-distro install alpine:3.23 --name padros-claude || return 1
  proot-distro login padros-claude -- sh -ec '
    unset ANDROID_ROOT
    apk info -e bash curl git libgcc libstdc++ ripgrep zstd >/dev/null ||
      apk add --no-cache bash curl git libgcc libstdc++ ripgrep zstd
    export PATH="$HOME/.local/bin:$PATH"
    cli="$HOME/.local/bin/claude"
    if [ -x "$cli" ]; then
      son=$(curl -fsSL --retry 2 https://downloads.claude.ai/claude-code-releases/latest)
      mevcut=$("$cli" --version) || mevcut=""
      if [ -n "$son" ] && [ "${mevcut%% *}" = "$son" ]; then echo "$mevcut"; exit 0; fi
    fi
    dosya=$(mktemp)
    trap "rm -f $dosya" EXIT
    curl -fsSL --retry 2 -o "$dosya" https://claude.ai/install.sh
    bash "$dosya" latest
    "$cli" --version
  ' || return 1
  mkdir -p "$HOME/.local/bin" || return 1
  gecici=$(mktemp "$hedef.XXXXXX") || return 1
  cat > "$gecici" <<'BASLAT' && chmod 755 "$gecici" && mv -f "$gecici" "$hedef"
#!/data/data/com.termux/files/usr/bin/bash
# Padros Claude başlatıcısı
# ANDROID_ROOT, PRoot altında Claude Code 2.1.347 ve sonrasını çökertiyor: github.com/anthropics/claude-code/issues/117449
exec proot-distro login padros-claude --work-dir "$PWD" -- env -u ANDROID_ROOT /root/.local/bin/claude "$@"
BASLAT
}

# Termux'un kendi paketi: Alpine ve PRoot istemez.
opencode_kur() {
  case $(dpkg --print-architecture) in aarch64|x86_64) ;; *) uyar "OpenCode bu mimaride yok"; return 0 ;; esac
  paket_kur opencode
}
claude_bizim() { grep -qxF '# Padros Claude başlatıcısı' "$HOME/.local/bin/claude" 2>/dev/null; }

kopru_kur() { ae -S aether/kopru --needed --noconfirm; }

# Termux:API'nin Türkçesi; arm64'te telefonda çalışan modelle düz cümle de anlar (63 MB, bir kez iner).
ajan_kur() {
  ae -S aether/ajan --needed --noconfirm || return 1
  [ "$(dpkg --print-architecture)" != aarch64 ] || ! calisir python || ae -S aether/ajan-zeka --needed --noconfirm
}

# Tema yalnız bir kez açılır: sonradan "mehtap kapat" diyenin seçimi korunur.
mehtap_kur() {
  ae -S aether/mehtap --needed --noconfirm || return 1
  [ -e "$MEHTAP" ] && return 0
  mkdir -p "$(dirname "$MEHTAP")"
  mehtap ac || echo "Kendi mehtap.lua dosyan var, ona dokunulmadı."
  : > "$MEHTAP"
}

gez_kur() {
  [ "$(dpkg --print-architecture)" = aarch64 ] || { echo "Hilal yalnız arm64 için derlendi."; return 1; }
  ae -S aether/hilal --needed --noconfirm && "$PREFIX/bin/gez" --surum || return 1
  # 2.5 ve öncesi buraya koyuyordu; PATH'te önde olduğu için paketi gölgeler. Paket açılmadan silinmez.
  rm -f "$HOME/.local/bin/gez"
}

font_kur() {
  [ -e "$YEDEK/font" ] && [ -s "$HOME/.termux/font.ttf" ] && return 0
  local d r; d=$(mktemp -d)
  indir_dogrula "$FONT_URL" "$FONT_SHA" "$d/f.tar.xz" &&
    tar xJf "$d/f.tar.xz" -C "$d" JetBrainsMonoNerdFontMono-Regular.ttf &&
    yaz .termux/font.ttf < "$d/JetBrainsMonoNerdFontMono-Regular.ttf" && touch "$YEDEK/font"; r=$?
  rm -rf "$d"; return $r
}

# --- ayarlar (internet gerekmez)

yedekle() {
  [ -e "$YEDEK/tamam" ] && return 0
  local d
  mkdir -p "$YEDEK" || return 1
  for d in "${DOSYALAR[@]}"; do
    if [ -e "$HOME/$d" ] || [ -L "$HOME/$d" ]; then
      mkdir -p "$YEDEK/$(dirname "$d")" && cp -P "$HOME/$d" "$YEDEK/$d" || return 1
    fi
  done
  touch "$YEDEK/tamam"
}

# Kişisel Yazi ayarlarından bağımsız bir profil.
yerel_komutlar() {
  local k
  for k in doktor dosya asya; do
    if [ -e "$PREFIX/bin/$k" ] && ! grep -qxF '# Padros Script' "$PREFIX/bin/$k"; then
      uyar "$k zaten var, üzerine yazmadım"; return 1
    fi
    printf '#!%s\n# Padros Script\nexec bash "$HOME/.termux/termux-padros.sh" %s "$@"\n' "$PREFIX/bin/bash" "$k" > "$PREFIX/bin/$k" &&
      chmod 755 "$PREFIX/bin/$k" || return 1
  done
  yaz .config/padros/yazi/keymap.toml <<'EOF'
[[mgr.prepend_keymap]]
on = "A"
run = "shell -- termux-open --chooser %h"
desc = "Android uygulamasıyla aç"
EOF
}

doktor() {
  local k rapor sorun=0 ayar="$HOME/.config/fish/conf.d/padros.fish"
  case "$*" in
    onar)
      de "Yarım paketleri tamamlıyorum ve bağımlılıkları onarıyorum"
      dpkg --configure -a --force-confdef --force-confold &&
        apt_ --no-remove -f install || return 1
      listeler && apt_ --no-remove --no-install-recommends install "${TEMEL[@]}" "${DOSYA_PAKETLERI[@]}" || return 1
      yerel_komutlar || return 1
      if ! fish -n "$ayar" >/dev/null 2>&1 || [ ! -s "$ayar" ]; then
        if [ -e "$ayar" ]; then
          local yedek
          yedek=$(mktemp "$ayar.XXXXXX.bak") && cp "$ayar" "$yedek" || return 1
          de "Eski fish ayarı: $yedek"
        fi
        fish_ayari || return 1
      fi
      [ "$(readlink "$HOME/.termux/shell")" = "$PREFIX/bin/fish" ] || chsh -s fish || return 1
      ;;
    "") ;;
    *) echo "Kullanım: doktor [onar]" >&2; return 2 ;;
  esac
  de "Paket bütünlüğü ve bağımlılıklar"
  if rapor=$(dpkg --audit 2>&1) && [ -z "$rapor" ]; then tamam "dpkg temiz"
  else uyar "dpkg: $rapor"; sorun=1; fi
  if rapor=$(apt-get -s check 2>&1); then tamam "Bağımlılıklar sağlam"
  else uyar "$rapor"; sorun=1; fi
  if fish -n "$ayar" && bash -n "$KOPYA" && [ -s "$HOME/.config/padros/yazi/keymap.toml" ]; then
    tamam "Fish, Padros Script ve dosya ayarları"
  else uyar "Yapılandırmayı kontrol et"; sorun=1; fi
  for k in 7z termux-open; do calisir "$k" || { uyar "$k eksik"; sorun=1; }; done
  durum || sorun=1
  if [ "$sorun" = 1 ]; then
    if [ $# = 0 ]; then uyar "Temel paketler ve ayarlar için: doktor onar"
    else uyar "Kalan eksikler için: guncelle"; fi
  fi
  return "$sorun"
}

ayarlar() {
  # Yedek alınamadıysa hiçbir ayarın üstüne yazma.
  yedekle || { echo "Yedek alınamadı, ayarlara dokunmadım."; return 1; }
  if [ -f "$0" ] && ! [ "$0" -ef "$KOPYA" ]; then yaz .termux/termux-padros.sh < "$0" || return 1; fi
  yaz .hushlogin </dev/null   # "Welcome to Termux" yazısını kapatır
  # Gerçek komut: fish kurulamasa da bash'te çalışır.
  printf '#!%s\nexec bash "$HOME/.termux/termux-padros.sh" guncelle\n' "$PREFIX/bin/bash" > "$PREFIX/bin/guncelle" &&
    chmod 755 "$PREFIX/bin/guncelle" || return 1
  yerel_komutlar || return 1
  aether_renkte || renkler || return 1
  tuslar && fish_ayari && fetch_ayari && masaustu_ayari
}

# Kendi yazdığımız dosyayı ilk satırından tanırız; kullanıcının ayarına dokunulmaz.
fetch_bizim() { head -1 "$FETCH" 2>/dev/null | grep 'termux-padros.sh yazdı' >/dev/null; }
fetch_ayari() {
  [ ! -e "$FETCH" ] && [ ! -L "$FETCH" ] || fetch_bizim || return 0
  yaz .config/fastfetch/config.jsonc <<'EOF' || return 1
// termux-padros.sh yazdı, kurulumda yenilenir. Kendin değiştireceksen bu satırı sil, bir daha dokunulmaz.
{
  "logo": {
    "type": "file-raw",
    "source": "~/.config/fastfetch/padros-logo.txt",
    "position": "top",
    "width": 36,
    "height": 10,
    "padding": { "top": 1, "left": 0 }
  },
  "display": {
    "separator": "",
    "color": { "keys": "38;2;197;164;255", "output": "38;2;226;220;255" },
    "key": { "width": 16, "paddingLeft": 2 },
    "size": { "binaryPrefix": "jedec", "ndigits": 1 },
    "percent": { "type": 3, "green": 60, "yellow": 85 },
    "bar": { "width": 8, "char": { "elapsed": "━", "total": "─" }, "border": { "left": "", "right": "" } }
  },
  "modules": [
    { "type": "custom", "key": "\uf120  Sistem", "format": "{#1;38;2;229;72;77}Padros Scripting" },
    { "type": "os", "key": "\uf17b  Android", "format": "{version-id}" },
    { "type": "host", "key": "\uf10b  Cihaz", "format": "{name}" },
    { "type": "cpu", "key": "\uf2db  İşlemci", "format": "{name}" },
    { "type": "memory", "key": "\uf233  Bellek", "format": "{percentage-bar} {used} / {total}" },
    { "type": "disk", "key": "\uf0a0  Depolama", "folders": "/storage/emulated", "format": "{size-percentage-bar} {size-used} / {size-total}" },
    { "type": "packages", "key": "\uf187  Paket", "format": "{all}" },
    { "type": "shell", "key": "\uf489  Kabuk", "format": "{pretty-name} {version}" },
    { "type": "uptime", "key": "\uf017  Açık", "format": "{days} gün {hours} sa {minutes} dk" },
    "break",
    { "type": "colors", "symbol": "circle", "paddingLeft": 2 }
  ]
}
EOF
  yaz .config/fastfetch/padros-logo.sh <<'EOF' || return 1
# termux-padros.sh yazdı; kurulumda yenilenir. Padros logosu (padros.svg'nin ölçüleriyle) ve fastfetch.
#   logo.sh durgun   son kareyi yazar      logo.sh   canlandırır, ardından bilgileri döker
kareler() {
  LC_ALL=C.UTF-8 gawk -v son="$1" -v en="$2" '
  function kare(x,y,  a,b) { a=x<14?14-x:x>50?x-50:0; b=y<14?14-y:y>50?y-50:0; return a*a+b*b<=196 }
  function yay(x,y,cx,rx,ry) { return x>=cx && ((x-cx)/rx)^2+((y-24.65)/ry)^2<=1 }
  function harf(x,y) {
    if (x>=22 && x<29 && y>=14 && y<=50) return 1
    if (x>=29 && x<=34.6 && y>19.8 && y<29.5 || yay(x,y,34.6,5.6,4.85)) return 0
    return x>=29 && x<=35.2 && y>=14 && y<=35.3 || yay(x,y,35.2,11.8,10.65)
  }
  function sinir(v) { return v<0?0:v>1?1:v }
  # Pikselin rengi "r;g;b", boşsa "".
  function renk(x,y,t,  k,p,i) {
    if (K[x,y]<0.5 || t<B[x,y]) return ""
    k=sinir((t-B[x,y])/0.10)                      # yeni beliren piksel parlak başlar
    p=P[x,y]*sinir((t-0.30-0.36*S[x,y])/0.04)     # P, sapın dibinden başlayıp yazılır
    i=exp(-((x+y*0.6-(t-0.66)/0.30*44+4)/2.6)^2)*0.75*(t<1)
    r=229+26*(1-k); g=72+150*(1-k); b=77+140*(1-k)
    r+=(14-r)*p; g+=(13-g)*p; b+=(12-b)*p
    return int(r+(255-r)*i) ";" int(g+(236-g)*i) ";" int(b+(226-b)*i)
  }
  function yazi(s,n,rgb) { return "\033[1;38;2;" rgb "m" substr(s,1,n) "\033[0m" }
  function ciz(t,  x,y,u,a,s,n) {
    for (y=0;y<N;y+=2) {
      s="  "
      for (x=0;x<N;x++) {
        u=renk(x,y,t); a=renk(x,y+1,t)
        if (u!="" && a!="") s=s "\033[38;2;" u ";48;2;" a "m▀"
        else if (u!="") s=s "\033[0;38;2;" u "m▀"
        else if (a!="") s=s "\033[0;38;2;" a "m▄"
        else s=s "\033[0m "
      }
      s=s "\033[0m   "; n=int((t-0.55)/0.35*22)
      if (en && en<38) n=0                        # dar ekranda yazı satırı taşırmasın
      if (y==N/2-2) s=s yazi("P A D R O S",n,"229;72;77")
      if (y==N/2) s=s yazi("Scripting",n-11,"226;220;255")
      if (y==N/2+2 && t>0.9 && !(en && en<38)) s=s "\033[38;2;111;106;150m" substr("───────────",1,(t-0.9)*110+0.5) "\033[0m"
      print s "\033[K"
    }
  }
  BEGIN {
    N=20; srand(7)
    for (y=0;y<N;y++) for (x=0;x<N;x++) {
      for (i=0;i<16;i++) { a=(x+(i%4+0.5)/4)*64/N; b=(y+(int(i/4)+0.5)/4)*64/N; K[x,y]+=kare(a,b)/16; P[x,y]+=harf(a,b)/16 }
      P[x,y]=sinir((P[x,y]-0.3)/0.4)                # az pikselde kenar bulanık kalmasın
      B[x,y]=(x+N-y)/(2*N)*0.22+rand()*0.10
      a=(x+0.5)*64/N; b=(y+0.5)*64/N
      S[x,y]=a<29 ? (50-b)/36*0.45 : 0.45+0.55*sinir(atan2(a-29,24.65-b)/3.1416)
    }
    if (son) ciz(1); else for (j=0;j<=40;j++) { ciz(j/40); printf "\036" }
  }'
}
[ "${1-}" = durgun ] && { kareler 1; exit; }
[ -t 1 ] || exec fastfetch "$@"
bilgi=$(fastfetch --logo none --pipe false 2>/dev/null)
trap 'printf "\e[0m\e[?25h"' EXIT; trap 'exit 130' INT
printf '\e[?25l\n'; ilk=1 bekle=0.03
while IFS= read -r -d $'\036' k; do
  [ $ilk = 1 ] || printf '\e[10A'
  ilk=0; printf '%s' "$k"
  # Bir tuşa basılınca kalanı beklemeden geçilir.
  if [ $bekle != 0 ] && read -rsn1 -t $bekle _ < /dev/tty; then bekle=0; fi
done < <(kareler '' "$(stty size < /dev/tty 2>/dev/null | cut -d' ' -f2)")
echo
while IFS= read -r k; do
  printf '%s\n' "$k"; [ $bekle = 0 ] || sleep 0.02
done <<<"$bilgi"
EOF
  fetch_logo
}
# gawk ilk kurulumda sonradan gelir; o zaman yeniden denenir.
fetch_logo() {
  ! fetch_bizim || ! calisir gawk || bash "$FETCH_LOGO.sh" durgun > "$FETCH_LOGO.txt"
}

# tmux masaüstü ve menü. Açılıp kapanması fish'teki masaustu işlevindedir.
masaustu_ayari() {
  yaz .config/padros/tmux.conf <<'EOF' || return 1
# termux-padros.sh yazdı; kurulumda yenilenir. Kendi eklerin: ~/.config/padros/tmux-ek.conf
# Kısayollar bilgisayardaki tmux ile aynıdır.
set -g default-terminal "tmux-256color"
set -ag terminal-overrides ",*:RGB"
set -g mouse on
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on
set -g history-limit 10000
set -g escape-time 10
set -g focus-events on
set -g set-clipboard on
setw -g mode-keys vi

set -g prefix C-Space
set -g prefix2 C-b
bind C-Space send-prefix
bind q source-file ~/.config/padros/tmux.conf \; display "Ayar yenilendi"
bind -T copy-mode-vi v send -X begin-selection
bind -T copy-mode-vi y send -X copy-selection-and-cancel
bind c new-window -c "#{pane_current_path}"
bind h split-window -v -c "#{pane_current_path}"
bind v split-window -h -c "#{pane_current_path}"
bind x kill-pane
bind k kill-window
bind r command-prompt -I "#W" "rename-window -- '%%'"
bind -n M-Enter split-window -v -c "#{pane_current_path}"
bind -n M-S-Enter split-window -h -c "#{pane_current_path}"
bind -n M-Escape kill-pane
bind -n C-M-Left select-pane -L
bind -n C-M-Right select-pane -R
bind -n C-M-Up select-pane -U
bind -n C-M-Down select-pane -D
bind -n M-Left select-window -t -1
bind -n M-Right select-window -t +1
# Alt+sayı o alana gider; alan yoksa yenisini açar.
bind -n M-1 select-window -t :1
bind -n M-2 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},2}}" "new-window" "select-window -t :2"
bind -n M-3 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},3}}" "new-window" "select-window -t :3"
bind -n M-4 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},4}}" "new-window" "select-window -t :4"
bind -n M-5 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},5}}" "new-window" "select-window -t :5"
bind -n M-6 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},6}}" "new-window" "select-window -t :6"
bind -n M-7 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},7}}" "new-window" "select-window -t :7"
bind -n M-8 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},8}}" "new-window" "select-window -t :8"
bind -n M-9 if -F "#{&&:#{==:#{session_name},padros},#{e|<:#{session_windows},9}}" "new-window" "select-window -t :9"

set -g @menu 'display-popup -E -w 96% -h 85% -b rounded -S "fg=#c5a4ff" -T "#[fg=#e5484d,bold] Padros " "bash ~/.config/padros/menu.sh tmux"'
bind -n M-m run -C "#{@menu}"
bind m run -C "#{@menu}"

set -g popup-style "bg=#100f21"
set -g menu-style "bg=#100f21,fg=#e2dcff"
# Açılır terminal: aynı tuş açar ve gizler, içindeki iş sürer.
set -g @acilir 'display-popup -E -w 96% -h 55% -y 0 -b rounded -S "fg=#8395fd" -T "#[fg=#8395fd,bold] Açılır " "bash ~/.config/padros/masa.sh acilir \"#{pane_current_path}\""'
bind -n M-t if -F "#{==:#{session_name},acilir}" { detach-client } { run -C "#{@acilir}" }
set -g @ayar 'display-popup -E -w 44 -h 16 -x R -y S -b rounded -S "fg=#c5a4ff" -T "#[fg=#c5a4ff,bold] Hızlı ayarlar " "bash ~/.config/padros/masa.sh ayar"'
bind -n M-s run -C "#{@ayar}"
set -g @alan 'display-menu -O -x W -y S -b rounded -S "fg=#c5a4ff" -H "bg=#c5a4ff,fg=#100f21" -T "#[align=centre,fg=#e5484d,bold] #I · #{=20:window_name} " "Alta böl" b { split-window -v -c "#{pane_current_path}" } "Yana böl" y { split-window -h -c "#{pane_current_path}" } "Bölmeyi büyüt / küçült" z { resize-pane -Z } "" "Yeniden adlandır" a { command-prompt -p "Yeni ad:" -I "#W" "rename-window -- \"%%%\"" } "Sola taşı" h { swap-window -d -t -1 } "Sağa taşı" l { swap-window -d -t +1 } "" "Bölmeyi kapat" x { kill-pane } "Alanı kapat" k { kill-window }'
bind -n M-a run -C "#{@alan}"
# Çubukta P menüyü, + yeni alanı, saat hızlı ayarları açar. Sayı o alana geçer; açık alanın sayısı alan menüsünü açar.
bind -n MouseDown1Status {
  if -F "#{==:#{mouse_status_range},menu}" { run -C "#{@menu}" } {
  if -F "#{==:#{mouse_status_range},yeni}" { new-window } {
  if -F "#{==:#{mouse_status_range},ayar}" { run -C "#{@ayar}" } {
  if -F -t = "#{window_active}" { run -C "#{@alan}" } { select-window -t = } } } }
}
# Hızlı ikinci dokunuş tmux için ayrı bir tuştur; o da aynı işi yapsın.
bind -n SecondClick1Status {
  if -F "#{==:#{mouse_status_range},menu}" { run -C "#{@menu}" } {
  if -F "#{==:#{mouse_status_range},yeni}" { new-window } {
  if -F "#{==:#{mouse_status_range},ayar}" { run -C "#{@ayar}" } {
  if -F -t = "#{window_active}" { run -C "#{@alan}" } { select-window -t = } } } }
}

set -g status-position bottom
set -g status-interval 30
set -g status-style "bg=#1c1a35,fg=#9a93c4"
set -g status-left-length 10
set -g status-left "#[range=user|menu]#[bg=#e5484d,fg=#0e0d0c,bold]  P  #[norange]#[default] "
set -g status-right-length 40
set -g status-right "#[range=user|yeni]#[fg=#8fe3b4,bold]  +  #[norange]#[nobold]#(bash ~/.config/padros/masa.sh cubuk)#{?#{e|<:#{session_windows},6},#(bash ~/.config/padros/masa.sh guncelleme),}#[range=user|ayar]#[fg=#e2dcff]%H:%M #[norange]"
# Android Termux'u kapatırsa düzen dosyadan geri gelir; çubuk da 30 saniyede bir kaydeder.
set-hook -g after-new-window 'run -b "bash ~/.config/padros/masa.sh kaydet"'
set-hook -g after-split-window 'run -b "bash ~/.config/padros/masa.sh kaydet"'
setw -g window-status-separator ""
# 45 sütunda altı alan sığsın: yalnız açık alanın adı yazılır, beşinci alandan sonra o da yazılmaz.
setw -g window-status-format " #I "
setw -g window-status-current-format " #I#{?#{e|<:#{session_windows},5}, #{=8:window_name},} "
setw -g window-status-current-style "bg=#c5a4ff,fg=#100f21,bold"
setw -g window-status-activity-style "fg=#ffd38a"
set -g pane-border-style "fg=#4a4570"
set -g pane-active-border-style "fg=#c5a4ff"
set -g message-style "bg=#c5a4ff,fg=#100f21"
set -g mode-style "bg=#4a4570,fg=#e2dcff"
source-file -q ~/.config/padros/tmux-ek.conf
EOF
  yaz .config/padros/masa.sh <<'EOF' || return 1
# termux-padros.sh yazdı; kurulumda yenilenir. tmux masaüstünün yardımcısı.
#   cubuk   durum çubuğunun değişen parçası (30 sn'de bir), düzeni de kaydeder
#   guncelleme  bekleyen paket sayısı
#   kaydet  alanları, bölmeleri, klasörleri ve açık programları dosyaya yazar
#   geri    onları yeniden kurar (masaüstü kapalıyken)
#   acilir  açılır terminalin içi        ayar   hızlı ayarlar paneli
set -uo pipefail
A="$HOME/.config/padros" C="$HOME/.cache/padros"
DUZEN="$A/duzen"
mkdir -p "$C"
T=$'\t'
KOS="exec fish -C 'set -l k \$PADROS_KOS; set -e PADROS_KOS; eval \$k'"
var() { command -v "$1" >/dev/null 2>&1; }
fq() { local s=${1//\\/\\\\}; printf "'%s'" "${s//\'/\\\'}"; }   # fish için tırnaklar

# --- düzen

# Yeniden açılması güvenli olan programlar; ötekilerin yerine düz kabuk gelir.
program() {
  local c a ad i
  for c in $(pgrep -P "$1"); do
    a=(); while IFS= read -r -d '' i; do a+=("$i"); done < "/proc/$c/cmdline" 2>/dev/null
    [ ${#a[@]} -gt 1 ] && [[ ${a[0]} == */linker64 ]] && a=("${a[@]:1}")
    [ ${#a[@]} -gt 1 ] && [[ ${a[0]##*/} == ruby ]] && a=("${a[@]:1}")
    [ ${#a[@]} -gt 0 ] || continue
    ad=${a[0]##*/}
    case $ad in nvim|hx|lazygit|htop|izle|yazi) ;; *) continue ;; esac
    printf '%s' "$ad"; for i in "${a[@]:1}"; do printf ' '; fq "$i"; done
    return
  done
}

kaydet() {
  local al secili oto ad duzen bsec pid yol k yeni="$DUZEN.$$"
  tmux list-panes -s -t =padros: -F "#{window_index}$T#{window_active}$T#{automatic-rename}$T#{window_layout}$T#{pane_active}$T#{pane_pid}${T}a#{window_name}$T#{pane_current_path}" 2>/dev/null |
    while IFS=$T read -r al secili oto duzen bsec pid ad yol; do
      k=$(program "$pid")
      [[ $k == *[$'\t\n']* ]] && k=
      printf '%s\n' "$al$T$secili$T$oto$T$duzen$T$bsec$T$ad${T}k$k$T$yol"
    done > "$yeni"
  if [ -s "$yeni" ] && ! cmp -s "$yeni" "$DUZEN"; then mv -f "$yeni" "$DUZEN"; else rm -f "$yeni"; fi
}

geri() {
  local t=(tmux -L padros -f "$A/tmux.conf") al secili oto duzen bsec ad k yol onceki= n=0 son_duzen= sat=24 sut=80 alan=1 e i=0 bolme=1
  [ -s "$DUZEN" ] || return 1
  read -r sat sut < <(stty size < /dev/tty 2>/dev/null) || true
  while IFS=$T read -r al secili oto duzen bsec ad k yol; do
    [ -n "$yol" ] || return 1
    [ -d "$yol" ] || yol=$HOME
    e=(); k=${k#k}; [ -z "$k" ] || e=(-e "PADROS_KOS=$k" "$KOS")
    if [ "$al" != "$onceki" ]; then
      [ $n = 0 ] || "${t[@]}" select-layout -t "=padros:$n" "$son_duzen" >/dev/null 2>&1
      onceki=$al n=$((n+1)) i=1
      if [ $n = 1 ]; then
        "${t[@]}" new-session -d -s padros -x "${sut:-80}" -y "$((${sat:-24} - 1))" -c "$yol" ${e[@]+"${e[@]}"} || return 1
        "${t[@]}" set-environment -t =padros -u PADROS_KOS   # yalnız ilk bölme içindi
      else
        "${t[@]}" new-window -d -t "=padros:$n" -c "$yol" ${e[@]+"${e[@]}"} || return 1
      fi
      [ "$oto" = 1 ] || "${t[@]}" rename-window -t "=padros:$n" -- "${ad#a}"
      [ "$secili" = 0 ] || alan=$n
    else
      i=$((i+1))
      "${t[@]}" split-window -d -t "=padros:$n.$((i-1))" -c "$yol" ${e[@]+"${e[@]}"} || return 1
      # Bir sonraki bölme de sığsın; asıl düzen alanın sonunda verilir.
      "${t[@]}" select-layout -t "=padros:$n" tiled >/dev/null
    fi
    [ "$bsec" = 0 ] || bolme="$bolme $n.$i"
    son_duzen=$duzen
  done < "$DUZEN"
  [ $n -gt 0 ] || return 1
  "${t[@]}" select-layout -t "=padros:$n" "$son_duzen" >/dev/null 2>&1
  for i in ${bolme#1}; do "${t[@]}" select-pane -t "=padros:$i"; done
  "${t[@]}" select-window -t "=padros:$alan"
}

# --- çubuk: her parça yalnız gerektiğinde görünür

yasi() { local d; d=$(stat -c %Y "$1" 2>/dev/null) || d=0; echo $(( $(date +%s) - d )); }

# Termux:API uygulaması yoksa komut sonsuza dek bekler: süre konur, cevap yoksa 10 dk sorulmaz.
pil() {
  local f="$C/pil" y=- s=0 c sure=60
  var termux-battery-status || return 0
  [ -s "$f" ] && read -r y s < "$f"
  [ "$y" = - ] && sure=600
  if [ ! -s "$f" ] || [ "$(yasi "$f")" -gt $sure ]; then
    c=$(timeout 6 termux-battery-status 2>/dev/null)
    y=$(sed -n 's/.*"percentage": *\([0-9]*\).*/\1/p' <<<"$c"); s=0
    grep -q '"status": *"CHARGING"' <<<"$c" && s=1
    y=${y:--}; echo "$y $s" > "$f"
  fi
  [ "$y" != - ] || return 0
  if [ "$s" = 1 ]; then printf '#[fg=#8fe3b4]\uf0e7%s ' "$y"
  elif [ "$y" -le 15 ]; then printf '#[fg=#ff7d9c,bold]\uf244%s#[nobold] ' "$y"
  elif [ "$y" -le 35 ]; then printf '#[fg=#ffd38a]\uf243%s ' "$y"; fi
}

odak() {
  local son
  read -r son 2>/dev/null < "$C/odak" || return 0
  [[ $son =~ ^[0-9]+$ ]] || return 0
  son=$(( (son - $(date +%s) + 59) / 60 ))
  [ $son -le 0 ] || printf '#[fg=#ffd38a]\uf017%sdk ' "$son"
}

# Günde bir paket listeleri yenilenir; sayı on dakikada bir hesaplanır.
guncelleme() {
  local f="$C/guncelleme" n
  var ae || return 0
  if [ "$(yasi "$C/liste")" -gt 86400 ]; then
    touch "$C/liste"; timeout 180 ae -Sy >/dev/null 2>&1 </dev/null; rm -f "$f"
  fi
  if [ ! -e "$f" ] || [ "$(yasi "$f")" -gt 600 ]; then
    timeout 30 ae -Quq 2>/dev/null </dev/null | grep -c . > "$f"
  fi
  read -r n < "$f"
  [ "${n:-0}" = 0 ] || printf '#[fg=#8395fd]\uf062%s ' "$n"
}

yer() {
  local mb; mb=$(df -Pk "$HOME" | awk 'END{print int($4/1024)}')
  [ "${mb:-9999}" -ge 5120 ] || printf '#[fg=#ff7d9c]\uf0a0%sG ' "$((mb / 1024))"
}

cubuk() { kaydet; odak; pil; yer; }

# --- açılır terminal: ayrı oturum, gizlenince içindeki iş sürer

acilir() {
  local s; s=$(tmux display -p '#{socket_path}')
  TMUX= tmux -S "$s" new-session -A -s acilir -c "${1:-$HOME}" \; set status off
}

# --- hızlı ayarlar

M=$'\e[38;2;197;164;255m' Y=$'\e[38;2;226;220;255m' G=$'\e[38;2;111;106;150m' YE=$'\e[38;2;143;227;180m' SA=$'\e[38;2;255;211;138m' S=$'\e[0m'
api() { timeout 5 "$@" 2>/dev/null </dev/null; }

ses_oku() {
  local c; c=$(api termux-volume | tr -d ' \n' | grep -o '{[^}]*"stream":"music"[^}]*}')
  ses=$(sed -n 's/.*"volume":\([0-9]*\).*/\1/p' <<<"$c"); ses_ust=$(sed -n 's/.*"max_volume":\([0-9]*\).*/\1/p' <<<"$c")
  [ -n "$ses" ] && [ "${ses_ust:-0}" -gt 0 ]
}

cubuk_ciz() { # değer üst
  local en=14 d i s=
  d=$(( $1 * en / $2 ))
  for ((i = 0; i < en; i++)); do [ $i -lt $d ] && s+="$M━" || s+=$'\e[38;2;74;69;112m─'; done
  printf '%s%s' "$s" "$S"
}

ayar_ciz() {
  local i ad simge deger
  printf '\e[H\n'
  for i in 0 1 2 3 4 5; do
    case $i in
      0) simge=$'\uf0eb' ad=Fener; [ "$fener" = 1 ] && deger="${SA}açık" || deger="${G}kapalı" ;;
      1) simge=$'\uf028' ad=Ses; deger="$(cubuk_ciz "$ses" "$ses_ust") $Y$ses$G/$ses_ust" ;;
      2) simge=$'\uf185' ad=Parlaklık; [ "$isik" = auto ] && deger="${YE}otomatik" || deger="$(cubuk_ciz "$isik" 10) $Y$((isik * 10))$G%" ;;
      3) simge=$'\uf0c2' ad=Yedek deger="${G}şifreli gönder" ;;
      4) simge=$'\uf021' ad=Güncelle deger="${G}her şeyi yenile" ;;
      5) simge=$'\uf00c' ad=Durum deger="${G}ne eksik, neden" ;;
    esac
    [ $api_var = 1 ] || [ $i -gt 2 ] || deger="${G}Termux:API ister"
    # Sütun açıkça verilir: Türkçe harfte printf bayt sayar.
    [ $i = $sec ] && printf '  %s▌ %s  %s\e[19G%s%s\e[K\n\e[K\n' "$M" "$simge" "$Y$ad" "$deger" "$S" ||
      printf '    %s%s  %s\e[19G%s%s\e[K\n\e[K\n' "$M" "$simge" "$G$ad" "$deger" "$S"
  done
  printf '  %s%s\e[K' "$G" "dokun ya da ↑↓ ←→ Enter · q çık$S"
}

# yön: -1 azalt, 1 artır, 0 dokunma/Enter
ayar_yap() {
  local yon=$1 komut=
  case $sec in
    0|1|2) [ $api_var = 1 ] || return 0 ;;
  esac
  case $sec in
    0) fener=$((1 - fener)); [ $fener = 1 ] && api termux-torch on || api termux-torch off; echo $fener > "$C/fener" ;;
    1) [ "$yon" != 0 ] || return 0
       ses=$((ses + yon)); [ $ses -ge 0 ] || ses=0; [ $ses -le "$ses_ust" ] || ses=$ses_ust; api termux-volume music "$ses" ;;
    2) if [ "$yon" = 0 ]; then [ "$isik" = auto ] && isik=5 || isik=auto
       else [ "$isik" != auto ] || isik=5; isik=$((isik + yon)); [ $isik -ge 1 ] || isik=1; [ $isik -le 10 ] || isik=10; fi
       [ "$isik" = auto ] && api termux-brightness auto || api termux-brightness $((isik * 255 / 10)); echo "$isik" > "$C/isik" ;;
    3) komut='yedek gonder' ;;
    4) komut=guncelle ;;
    5) komut=durum ;;
  esac
  [ -n "$komut" ] || return 0
  tmux new-window -e "PADROS_KOS=$komut" "$KOS"; exit 0
}

ayar() {
  local t r x y fener=0 isik=auto ses=0 ses_ust=1 api_var=0 sec=0
  read -r fener 2>/dev/null < "$C/fener" || fener=0
  read -r isik 2>/dev/null < "$C/isik" || isik=auto
  [[ $fener == [01] ]] || fener=0
  [[ $isik =~ ^([1-9]|10)$ ]] || isik=auto
  trap 'printf "\e[?1006l\e[?1000l\e[?25h\e[0m"; stty echo 2>/dev/null' EXIT
  stty -echo; printf '\e[?25l\e[?1000h\e[?1006h\e[2J\n  %sBakılıyor…%s' "$G" "$S"
  var termux-volume && ses_oku && api_var=1
  [ $api_var = 1 ] || sec=3
  printf '\e[2J'
  while ayar_ciz; IFS= read -rsn1 t; do
    if [ "$t" = $'\e' ]; then
      IFS= read -rsn1 -t 0.05 r || exit 0
      IFS= read -rsn1 -t 0.05 t || exit 0
      if [ "$t" = '<' ]; then
        t=; while IFS= read -rsn1 -t 0.2 r; do t+=$r; [[ $r == [Mm] ]] && break; done
        [[ $t =~ ^0\;([0-9]+)\;([0-9]+)M$ ]] || continue
        x=${BASH_REMATCH[1]} y=$(( (BASH_REMATCH[2] - 2) / 2 ))
        [ "${BASH_REMATCH[2]}" -ge 2 ] && [ $y -le 5 ] || continue
        sec=$y
        # Çubuğun solu azaltır, sağı artırır; adına dokunmak satırın asıl işini yapar.
        if [ $y = 1 ] || [ $y = 2 ]; then
          if [ "$x" -lt 19 ]; then ayar_yap 0; elif [ "$x" -lt 26 ]; then ayar_yap -1; else ayar_yap 1; fi
        else ayar_yap 0; fi
        continue
      fi
      case $t in A) t=k ;; B) t=j ;; C) t=l ;; D) t=h ;; esac
    fi
    case $t in
      k) [ $sec -gt 0 ] && sec=$((sec - 1)) ;;
      j) [ $sec -lt 5 ] && sec=$((sec + 1)) ;;
      h) [ $sec -gt 2 ] || ayar_yap -1 ;;
      l) [ $sec -gt 2 ] || ayar_yap 1 ;;
      ''|' ') ayar_yap 0 ;;
      q) exit 0 ;;
    esac
  done
}

case ${1-} in
  cubuk|guncelleme|kaydet|geri|ayar) "$1" ;;
  acilir) acilir "${2-}" ;;
esac
EOF
  printf 'set -g default-shell "%s"\n' "$PREFIX/bin/fish" >> "$MASAUSTU" || return 1
  yaz .config/padros/menu.sh <<'EOF'
# termux-padros.sh yazdı; kurulumda yenilenir. Program, komut, proje ve not arayan menü.
#   menu.sh sec    seçileni "tür<TAB>komut" olarak yazar      menu.sh tmux   seçileni yeni alanda açar
# Türler: kos (hemen çalışır), yaz (parametre ister, satıra yazılır).
set -uo pipefail
shopt -s nullglob
var() { command -v "$1" >/dev/null 2>&1; }
# Dosya adı fish komutuna girer: \ ve ' kaçırılır, başka karakterin tek tırnakta özel anlamı yoktur.
fq() { local s=${1//\\/\\\\}; printf "'%s'" "${s//\'/\\\'}"; }
s() { printf '%s\t%s\t\e[38;2;%sm%s  \e[38;2;226;220;255m%s\e[38;2;111;106;150m  %s\e[0m\n' "$1" "$2" "$3" "$4" "$5" "${6-}"; }
M='197;164;255' Y='143;227;180' S='255;211;138' K='229;72;77' G='111;106;150'

liste() {
  local a k ad d
  while IFS='|' read -r a k ad d; do var "$k" && s kos "$a" "$M" $'\uf120' "$ad" "$d"; done <<'L'
dosya|dosya|Dosyalar|Yazi dosya yöneticisi
doktor|doktor|Sistem doktoru|paket ve ayar denetimi
nvim|nvim|Neovim|düzenleyici
izle|izle|İzle|bellek, süreçler
lazygit|lazygit|Lazygit|git arayüzü
hx|hx|Helix|düzenleyici
ajan-zeka|ajan-zeka|Ajana söyle|cümleyle komut
opencode|opencode|OpenCode|proje klasöründe çalış
claude|claude|Claude Code|proje klasöründe çalış
asya|asya|Asya|ikinci beynin
L
  while IFS='|' read -r a k ad d; do s "$a" "$k" "$Y" $'\uf085' "$ad" "$d"; done <<'L'
kos|fastfetch|fastfetch|cihaz bilgisi
kos|yaz|yaz|bugünün notu
yaz|yaz |yaz …|hızlı not
yaz|gez |gez …|Tor üstünden gezin
yaz|ae -S |ae -S …|paket kur
kos|guncelle|guncelle|her şeyi yenile
kos|durum|durum|ne eksik, neden
kos|odak|odak|25 dakika
kos|cek|cek|GitHub deposu
yaz|paylas |paylas …|QR ile paylaş
yaz|kopru gonder |kopru gonder …|bilgisayara dosya
kos|kopru pano|kopru pano|panoyu bilgisayara
kos|kopru esles|kopru esles|bilgisayarla eşle
yaz|indir |indir …|paket / dosya
kos|yedek gonder|yedek gonder|şifreli yedek
kos|asya push|asya push|ikinci beyni gönder
kos|vpn|vpn|WireGuard
kos|padros|padros|komut listesi
L
  for d in ~/Projects/*/; do d=${d%/}; s kos "cd $(fq "$d")" "$S" $'\uf07b' "${d##*/}" proje; done
  for d in $(printf '%s\n' ~/notlar/*.md | grep -E '/[0-9-]+\.md$' | sort -r); do s kos "nvim $(fq "$d")" "$K" $'\uf15c' "$(basename "$d" .md)" not; done
  for d in ~/notlar/*.md; do [[ ${d##*/} =~ ^[0-9-]+\.md$ ]] || s kos "nvim $(fq "$d")" "$K" $'\uf15c' "$(basename "$d" .md)" not; done
  printf '%s\n' ~/.local/bin/* "$PREFIX"/bin/* | sed 's|.*/||' | grep -E '^[A-Za-z0-9._+-]+$' | sort -u |
    awk -v g="$G" '{printf "yaz\t%s \t\033[38;2;%sm\357\204\240  \033[38;2;154;147;196m%s\033[0m\n",$0,g,$0}'
}

sec() {
  liste | fzf --ansi --delimiter='\t' --with-nth=3 --accept-nth=1,2 --layout=reverse --info=inline-right \
    --tiebreak=begin,index --no-scrollbar --prompt='  ' --pointer='▌' --cycle \
    --color='bg:#100f21,gutter:#100f21,fg:#e2dcff,hl:#e5484d,bg+:#2a264c,fg+:#ffffff,hl+:#e5484d,prompt:#e5484d,pointer:#c5a4ff,info:#6f6a96,separator:#4a4570,query:#e2dcff'
}

case ${1-} in
  liste) liste ;;
  sec) sec ;;
  tmux)
    r=$(sec) || exit 0
    tur=${r%%$'\t'*} komut=${r#*$'\t'}
    if [ "$tur" = kos ]; then
      tmux new-window -t =padros: -c '#{pane_current_path}' -e "PADROS_KOS=$komut" "exec fish -C 'set -l k \$PADROS_KOS; set -e PADROS_KOS; eval \$k'"
      # Açılır terminalden seçildiyse o gizlenir; bu betik de onunla kapandığından en sonda.
      [ "$(tmux display -p '#{session_name}')" != acilir ] || tmux detach-client -s =acilir
    else
      # Satıra yazılır, Enter kullanıcıda. Açık alanda başka program varsa ona yazmamak için yeni alan açılır.
      [ "$(tmux display -p '#{pane_current_command}')" = fish ] || tmux new-window -c '#{pane_current_path}'
      tmux send-keys -l "$komut"
    fi ;;
esac
EOF
}

renkler() {
  yaz .termux/colors.properties <<'EOF'
background=#100f21
foreground=#e2dcff
cursor=#c5a4ff
color0=#1c1a35
color1=#ff7d9c
color2=#8fe3b4
color3=#ffd38a
color4=#8395fd
color5=#c5a4ff
color6=#7fd6f0
color7=#cfc8ee
color8=#6f6a96
color9=#ff9db4
color10=#aef0ca
color11=#ffe2ae
color12=#a5b2ff
color13=#dac4ff
color14=#a6e6f8
color15=#f6f3ff
EOF
}

tuslar() {
  yaz .termux/termux.properties <<'EOF'
# termux-padros.sh yazdı; tekrar kurulumda üzerine yazılır.
use-black-ui = true
terminal-cursor-style = bar
terminal-cursor-blink-rate = 600
terminal-transcript-rows = 10000
terminal-margin-horizontal = 6
bell-character = vibrate
# Yukarı kaydırınca ikinci tuş çıkar.
extra-keys = [[ \
  {key: ESC, popup: {macro: "CTRL d", display: "çık"}}, \
  {key: '/', popup: '~'}, \
  {key: '-', popup: '_'}, \
  {key: '|', popup: '&'}, \
  {key: UP, popup: PGUP}, \
  {key: BKSP, popup: {macro: "CTRL w", display: "kelime sil"}}, \
  {macro: "ALT m", display: "≡", popup: {macro: "ALT t", display: "▾"}} \
], [ \
  {key: TAB, popup: {macro: "CTRL r", display: "geçmiş"}}, \
  {key: CTRL, popup: {macro: "CTRL c", display: "dur"}}, \
  {key: ALT, popup: {macro: "CTRL l", display: "temizle"}}, \
  {key: LEFT, popup: HOME}, \
  {key: DOWN, popup: PGDN}, \
  {key: RIGHT, popup: END}, \
  {macro: "ALT ENTER", display: "◫", popup: {macro: "ALT ESC", display: "kapat"}} \
]]
# DeX ve fiziksel klavye
shortcut.create-session = ctrl + t
shortcut.previous-session = ctrl + 1
shortcut.next-session = ctrl + 2
EOF
}

fish_ayari() {
  yaz .config/fish/conf.d/padros.fish <<'EOF'
# termux-padros.sh yazdı; tekrar kurulumda üzerine yazılır.
# Kendi eklerini ~/.config/fish/config.fish içine koy, ona dokunulmaz.
status is-interactive; or exit

set -gx EDITOR nvim
set -gx VISUAL nvim
fish_add_path -gP ~/.local/bin
set -g fish_color_command c5a4ff
set -g fish_color_param e2dcff
set -g fish_color_quote 8fe3b4
set -g fish_color_error ff7d9c
set -g fish_color_comment 6f6a96
set -g fish_color_autosuggestion 6f6a96

# Bilgisayarla eşleştiysen köprü Termux'la birlikte açılır.
type -q kopru; and count ~/.config/kopru/esler/*.json >/dev/null; and kopru ac >/dev/null 2>&1 </dev/null &

type -q zoxide; and zoxide init fish --cmd cd | source
type -q eza; and alias ls='eza --icons --group-directories-first -1'

# Masaüstündeki kısaltmaların aynısı
abbr lg lazygit
abbr gd 'git diff'
abbr ga 'git add .'
abbr gc 'git commit -am'
abbr gl 'git log'
abbr gs 'git status'
abbr gst 'git stash'
abbr gsp 'git stash pop'
abbr gp 'git push'
abbr gpl 'git pull'
abbr gsw 'git switch'
abbr gsm 'git switch main'
abbr gb 'git branch'
abbr gbd 'git branch -d'
abbr gco 'git checkout'
abbr gsh 'git show'
abbr l ls
abbr ll 'ls -l'
abbr la 'ls -a'
abbr lla 'ls -la'

function fish_prompt
    set -l durum $status
    set_color c5a4ff; echo -n ' '
    set_color 8395fd; echo -n (prompt_pwd)
    set_color 6f6a96; echo -n (fish_git_prompt ' %s')
    if test $durum -eq 0
        set_color c5a4ff
    else
        set_color ff7d9c; echo -n " $durum"
    end
    echo -n ' ❯ '
    set_color normal
end

function p -d 'Projeye atla'
    set -l d (command ls ~/Projects 2>/dev/null | fzf --height 40% --reverse --query "$argv")
    and cd ~/Projects/$d
end

function cek -d 'GitHub depolarından birini indir'
    gh auth status >/dev/null 2>&1; or gh auth login; or return
    set -l d (gh repo list --limit 200 --json nameWithOwner -q '.[].nameWithOwner' | fzf --height 60% --reverse --query "$argv")
    or return
    set -l yer ~/Projects/(path basename $d)
    mkdir -p ~/Projects
    test -d $yer; or gh repo clone $d $yer; or return
    cd $yer
end

function yaz -d 'Hızlı not; metinsiz çalışırsa bugünün notunu açar'
    mkdir -p ~/notlar
    set -l f ~/notlar/(date +%Y-%m-%d).md
    if set -q argv[1]
        echo "- "(date +%H:%M)" $argv" >>$f
        and echo ' yazıldı'
    else
        nvim $f
    end
end

function odak -d 'Odak sayacı, dakika (varsayılan 25)'
    set -l dk 25
    set -q argv[1]; and set dk $argv[1]
    string match -qr '^[1-9][0-9]{0,2}$' -- $dk; or begin
        echo 'odak <1-999 dakika>'; return 2
    end
    # bash: Ctrl+C'de de uyku kilidi bırakılsın diye.
    bash -c 'trap "rm -f ~/.cache/padros/odak; termux-wake-unlock 2>/dev/null" EXIT; trap "exit 130" INT HUP
        termux-wake-lock 2>/dev/null
        son=$(( $(date +%s) + $1 * 60 ))
        mkdir -p ~/.cache/padros; echo $son > ~/.cache/padros/odak   # masaüstü çubuğu buradan okur
        while k=$(( son - $(date +%s) )); [ $k -gt 0 ]; do
            printf "\r   %02d:%02d " $((k/60)) $((k%60)); sleep 1
        done' odak $dk
    or return
    printf '\r   %s dakika doldu.\a\n' $dk
    # Termux:API uygulaması yoksa komut beklemede kalabilir, arkada dursun.
    type -q termux-notification; and termux-notification -t 'Odak bitti' -c "$dk dakika doldu$(__padros_ek)." --vibrate 400,200,400 >/dev/null 2>&1 &
end

function vpn -d 'WireGuard uygulamasını aç'
    am start -n com.wireguard.android/.activity.MainActivity >/dev/null
end

function indir -d 'Paket kur ya da linkteki dosyayı indir'
    if not set -q argv[1]
        echo 'indir <paket...>  ya da  indir <https://link>'; return 2
    end
    if string match -qr '^https?://' -- $argv[1]
        set -l yer ~/storage/downloads
        test -d $yer; or set yer ~
        for u in $argv
            curl -fL -# -OJ --output-dir $yer -- $u; or return
        end
        echo "İndi: $yer"
    else
        pkg install $argv
    end
end

function guncelle -d 'Paketleri ve bu kurulumu güncelle'
    command guncelle $argv
    set -l s $status
    test $s -eq 0; and exec fish
    return $s
end
function güncelle; guncelle; end

function durum -d 'Kurulum sağlam mı, ne eksik'
    bash ~/.termux/termux-padros.sh durum
end

function isim -d 'Selamdaki adı değiştir'
    bash ~/.termux/termux-padros.sh isim $argv
end

function fastfetch -d 'Cihaz bilgisi; Padros logosu canlanır'
    # Seçenek verilirse, çıktı başka yere giderse ya da ayar senin olursa düz fastfetch çalışır.
    if not set -q argv[1]; and isatty stdout; and head -1 ~/.config/fastfetch/config.jsonc 2>/dev/null | string match -q '*termux-padros.sh yazdı*'
        bash ~/.config/fastfetch/padros-logo.sh
    else
        command fastfetch $argv
    end
end

function menu -d 'Program, komut, proje ve notlarda ara'
    if set -q TMUX
        tmux run -C '#{@menu}'
        return
    end
    set -l r (bash ~/.config/padros/menu.sh sec | string collect); or return 0
    set -l p (string split -m1 \t -- $r)
    if test "$p[1]" = kos
        eval $p[2]
    else
        commandline -r -- $p[2] 2>/dev/null; or echo $p[2]
    end
end
bind \em 'menu; commandline -f repaint'

function masaustu -d 'tmux masaüstü: ac, kapat ya da şimdi gir'
    set -l kapali ~/.config/padros/masaustu-kapali
    switch "$argv"
        case ac aç
            rm -f $kapali; echo "Termux açılınca masaüstü gelir."
        case kapat
            touch $kapali; echo "Termux düz açılır. Şimdi girmek için: masaustu"
        case ''
            if set -q TMUX
                echo 'Zaten masaüstündesin. Çıkmak için: Ctrl+Boşluk, sonra d'; return 1
            end
            set -l t tmux -L padros -f ~/.config/padros/tmux.conf
            set -l d ~/.config/padros/duzen
            if test -s $d; and not command $t has-session -t =padros 2>/dev/null
                # Düzen kurulamazsa kenara konur, boş masaüstü açılır.
                bash ~/.config/padros/masa.sh geri 2>/dev/null
                or begin; mv -f $d $d.bozuk; command $t kill-session -t =padros 2>/dev/null; end
            end
            command $t new-session -A -s padros
            set -l s $status
            if test $s -eq 0; and not command $t has-session -t =padros 2>/dev/null
                # Bütün alanları kendin kapattın: gelecek sefer boş başlanır.
                rm -f $d; command $t kill-server 2>/dev/null
            end
            return $s
        case '*'
            echo 'masaustu [ac|kapat]'; return 2
    end
end

function yedek -d 'Notları ve ayarları şifreli yedekle ya da geri getir'
    bash ~/.termux/termux-padros.sh yedek $argv
end

function __padros_ek -d 'Adı ", Ad" biçiminde verir; ad yoksa boş'
    set -l ad
    test -r ~/.config/padros/isim; and read ad <~/.config/padros/isim
    test -n "$ad"; and echo ", $ad"
end

function __padros_satir -a en renk simge komut aciklama
    set -l kalan (math $en - 18)
    set_color 4a4570; echo -n ' │ '
    set_color $renk; echo -n "$simge "
    set_color e2dcff; echo -n (string pad -r -w 12 -- $komut)
    set_color 9a93c4; echo -n (string shorten -m $kalan -- $aciklama | string pad -r -w $kalan)
    set_color 4a4570; echo ' │'
end

function __padros_baslik -a en renk ad sol sag
    set_color 4a4570; echo -n " $sol─ "
    set_color -o $renk; echo -n $ad
    set_color normal; set_color 4a4570
    echo (string repeat -n (math $en - 5 - (string length -V -- $ad)) ─)$sag | string replace -r '^' ' '
end

function padros -d 'Komut listesi'
    set -l en (math min 46, $COLUMNS - 2)
    echo
    __padros_baslik $en c5a4ff ' P A D R O S' ╭ ╮
    __padros_satir $en c5a4ff \uf07b 'p [ad]' 'projeye atla'
    __padros_satir $en c5a4ff \uf09b 'cek [ad]' 'GitHub deposu'
    __padros_satir $en c5a4ff \uf14e 'cd [parça]' 'akıllı geçiş'
    __padros_satir $en c5a4ff \uf002 'menu  Alt+m' 'her şeyde ara'
    __padros_satir $en c5a4ff \uf108 masaustu 'ac, kapat'
    __padros_baslik $en ffd38a Günlük ├ ┤
    __padros_satir $en ffd38a \uf040 'yaz [metin]' 'hızlı not'
    __padros_satir $en ffd38a \uf017 'odak [dk]' 'odak sayacı'
    __padros_satir $en ffd38a \uf0ac 'gez [adres]' 'Tor üstünden gezin'
    __padros_satir $en ffd38a \uf1e0 'paylas <ad>' 'QR ile paylaş'
    __padros_satir $en ffd38a \uf075 'ajan [söz]' 'feneri aç, pil kaç'
    type -q opencode; and __padros_satir $en ffd38a \uf121 opencode 'yapay zekâyla kod'
    type -q claude; and __padros_satir $en ffd38a \uf121 claude 'Claude Code'
    __padros_satir $en ffd38a \uf02d 'asya [soru]' 'ikinci beynin'
    __padros_satir $en ffd38a \uf0c1 kopru 'bilgisayarla dosya, pano'
    __padros_satir $en ffd38a \uf132 vpn "WireGuard'ı aç"
    __padros_baslik $en 8fe3b4 Sistem ├ ┤
    __padros_satir $en 8fe3b4 \uf07b dosya 'Yazi, A ile Android'
    __padros_satir $en 8fe3b4 \uf0f1 doktor 'denetle, onar'
    __padros_satir $en 8fe3b4 \uf019 'indir <ad>' 'paket / dosya'
    __padros_satir $en 8fe3b4 \uf021 guncelle 'her şeyi yenile'
    __padros_satir $en 8fe3b4 \uf0c2 yedek 'şifreli, GitHub'
    __padros_satir $en 8fe3b4 \uf00c durum 'ne eksik, neden'
    __padros_satir $en 8fe3b4 \uf080 izle 'bellek, süreçler'
    __padros_satir $en 8fe3b4 \uf129 fastfetch 'cihaz bilgisi'
    __padros_baslik $en 8395fd Git ├ ┤
    __padros_satir $en 8395fd \uf126 'gs  gd' 'durum, fark'
    __padros_satir $en 8395fd \uf0ee 'gp  gpl' 'gönder, çek'
    __padros_satir $en 8395fd \uf120 lg 'lazygit'
    set_color 4a4570; echo " ╰"(string repeat -n (math $en - 2) ─)"╯"
    set_color normal
    echo
end

function fish_greeting
    set -l saat (date +%-H)
    set -l selam 'İyi geceler'
    test $saat -ge 5; and set selam Günaydın
    test $saat -ge 12; and set selam 'İyi günler'
    test $saat -ge 18; and set selam 'İyi akşamlar'
    test $saat -ge 23; and set selam 'İyi geceler'

    set -l aylar Ocak Şubat Mart Nisan Mayıs Haziran Temmuz Ağustos Eylül Ekim Kasım Aralık
    set -l gunler Pazartesi Salı Çarşamba Perşembe Cuma Cumartesi Pazar
    set -l tarih (date +%-d)" $aylar[$(date +%-m)] $gunler[$(date +%u)]"

    # Özel günler yalnız cihazda durur. Satır biçimi: AA-GG Mesaj
    set -l ozel ''
    test -r ~/.config/ozel-gunler; and set ozel (string replace -rf '^'(date +%m-%d)' +' '' < ~/.config/ozel-gunler)[1]

    set -l sozler \
        'Bütün insanlar doğaları gereği bilmek ister.|Aristoteles, Metafizik 980a' \
        'Varlık birçok anlamda söylenir.|Aristoteles, Metafizik 1003a' \
        'Tek bir kırlangıç bahar getirmez.|Aristoteles, Nikomakhos 1098a' \
        'Ruh bir bakıma bütün var olanlardır.|Aristoteles, Ruh Üzerine 431b' \
        'Zaman, önce ve sonraya göre devinimin sayısıdır.|Aristoteles, Fizik 219b' \
        'Kendini bil.|Delfi, Apollon tapınağı' \
        'İlim ilim bilmektir, ilim kendin bilmektir.|Yunus Emre' \
        'En hakiki mürşit ilimdir, fendir.|Atatürk, Samsun 1924'
    set -l soz (string split '|' -- (random choice $sozler))

    # Ay, bugünkü gerçek evresiyle çizilir (ortalama kavuşum ayı, sapma yarım günü bulabilir).
    set -l ek (__padros_ek)
    LC_ALL=C.UTF-8 gawk -v simdi=(date +%s) -v en=$COLUMNS -v selam="$selam$ek" \
        -v tarih="$tarih" -v ozel="$ozel" -v yer=(df -h ~ | awk 'END{print $4}') '
    function renk(r,g,b,k) { return sprintf("\033[%d;2;%d;%d;%dm", k, r, g, b) }
    function nokta(x,y,k,   u,v,w,c,t) {
        u=(x-7.5)/7.2; v=(y-7.5)/7.2
        if (u*u+v*v>1) return ((x*7+y*13)%41==3) ? renk(226,220,255,k) : renk(16,15,33,k)
        w=sqrt(1-v*v); c=cos(6.283185*f)
        if (f<0.5 ? u>c*w : u<-c*w) {
            t=((x*5+y*3)%11==0) ? 0.84 : 1
            return renk((222-y*2)*t,(204-y*3)*t,255*t,k)
        }
        return renk(38,35,68,k)
    }
    BEGIN {
        f=(simdi-947182440)/86400/29.530588853; f-=int(f)
        split("Yeni ay|Hilal, büyüyor|İlk dördün|Şişkin, büyüyor|Dolunay|Şişkin, küçülüyor|Son dördün|Hilal, küçülüyor",ad,"|")
        s[2]=renk(197,164,255,38) selam
        s[3]=renk(226,220,255,38) tarih
        s[4]=renk(131,149,253,38) ad[int(f*8+0.5)%8+1] sprintf(" %%%d", (1-cos(6.283185*f))*50+0.5)
        s[5]=renk(111,106,150,38) yer " boş yer"
        s[6]=renk(255,211,138,38) ozel
        s[7]=renk(111,106,150,38) "komutlar: padros"
        print ""
        for (y=0;y<16;y+=2) {
            a="  "
            if (en>=44) {
                for (x=0;x<16;x++) a=a nokta(x,y,38) nokta(x,y+1,48) "▀"
                a=a "\033[0m  "
            }
            if (en>=44 || s[y/2+1]!="") print a s[y/2+1] "\033[0m"
        }
    }'
    echo
    set_color e2dcff; echo $soz[1] | fold -s -w (math max 20, $COLUMNS - 4) | string replace -r '^' '  '
    set_color 6f6a96; echo "  $soz[2]"
    set_color normal
    echo
end

if set -q TMUX
    # Selam yalnız ilk alanda; bölünen pencerede ve yeni alanda yer kaplamasın.
    test "$(command tmux display -p -t "$TMUX_PANE" '#{session_name}.#{window_index}.#{pane_index}' 2>/dev/null)" = padros.1.1; or function fish_greeting; end
else if status is-login; and isatty stdin; and isatty stdout; and not set -q SSH_CONNECTION
    and type -q tmux; and test -s ~/.config/padros/tmux.conf; and not test -e ~/.config/padros/masaustu-kapali
    # İkinci Termux oturumu düz açılır; yoksa ikisi aynı ekranı gösterirdi.
    if test -z "$(command tmux -L padros list-clients 2>/dev/null)"
        # Bütün alanlar kapatıldıysa Termux da kapanır (fish açılış dosyasında exit kabuğu kapatmaz). tmux açılamazsa ya da ayrılırsan düz fish sürer.
        # Android arkadaki tmux'u öldürdüyse düzen dosyadan bir kez daha açılır.
        masaustu; or begin; test -s ~/.config/padros/duzen; and masaustu; end
        and not command tmux -L padros has-session -t =padros 2>/dev/null; and exec true
    end
end
EOF
}

# --- isim

isim_yaz() {
  local ad=${1//[[:cntrl:]\\]/}
  ad="${ad#"${ad%%[![:space:]]*}"}"; ad="${ad%"${ad##*[![:space:]]}"}"
  mkdir -p "$(dirname "$ISIM")" && printf '%s\n' "${ad:0:24}" > "$ISIM"
}

# Klavye /dev/tty'den okunur: "curl ... | bash" ile kurulurken de sorabilsin.
isim_sor() {
  local ad
  { : < /dev/tty; } 2>/dev/null || return 1
  printf '\e[38;2;197;164;255m•\e[0m Adın ne? (boş bırakırsan selamda ad olmaz) ' > /dev/tty
  IFS= read -r ad < /dev/tty || return 1
  isim_yaz "$ad"
}

isim() {
  if [ $# -gt 0 ]; then isim_yaz "$*"; else isim_sor; fi || { uyar "İsim kaydedilemedi."; return 1; }
  ad=$(cat "$ISIM"); de "${ad:+Merhaba $ad. }Selam bir sonraki açılışta değişir."
}

# --- asya: ikinci beyin. Bir git deposundaki notları çeker, OpenCode'u içinde açar.

BEYIN_YETKI=(-c credential.https://github.com.helper= -c credential.https://github.com.helper='!gh auth git-credential')

# Kimliksiz git her çekmede makine adını DNS'ten sorar; kötü ağda uzun süre bekler. Kullanıcının kimliği varsa o geçerlidir.
beyin_kimlik() { # ad eposta
  if git -C "${BEYIN_YER:-$HOME}" config user.email >/dev/null 2>&1; then
    unset GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
  else
    export GIT_AUTHOR_NAME=$1 GIT_AUTHOR_EMAIL=$2 GIT_COMMITTER_NAME=$1 GIT_COMMITTER_EMAIL=$2
  fi
}

beyin_yaz() {
  local y=${1//[[:cntrl:]]/}
  y="${y#"${y%%[![:space:]]*}"}"; y="${y%"${y##*[![:space:]]}"}"
  case $y in
    -*) uyar "Geçersiz yol: $y"; return 1 ;;
    '~'|'~/'*) y="$HOME${y#\~}" ;;
    ./*|../*|.|..) y=$(realpath -m -- "$y") ;;
  esac
  mkdir -p "$(dirname "$BEYIN")" && printf '%s\n' "$y" > "$BEYIN"
}

beyin_sor() {
  local y
  { : < /dev/tty; } 2>/dev/null || return 1
  { printf '\e[38;2;197;164;255m•\e[0m İkinci beyin yolu? Notlarının GitHub deposu (ad/depo) ya da telefondaki klasörü.\n'
    printf '  Yoksa boş bırak; sonra: asya yol\n  ❯ '; } > /dev/tty
  IFS= read -r y < /dev/tty || return 1
  beyin_yaz "$y"
}

# Kayıtlı yerin klasörünü BEYIN_YER'e koyar; depo henüz inmediyse indirir.
beyin_bul() {
  local y ad
  y=$(cat "$BEYIN" 2>/dev/null)
  if [ -z "$y" ]; then
    beyin_sor && y=$(cat "$BEYIN") && [ -n "$y" ] || { uyar "İkinci beyin yolu yok. Ayarla: asya yol ad/depo"; return 1; }
  fi
  case $y in
    /*) BEYIN_YER=$y; [ -d "$y" ] || { uyar "Klasör yok: $y. Değiştir: asya yol"; return 1; }; return 0 ;;
  esac
  ad=${y%/}; ad=${ad##*[/:]}; ad=${ad%.git}
  case $ad in ''|.|..) uyar "Depo adı anlaşılmadı: $y. Değiştir: asya yol"; return 1 ;; esac
  BEYIN_YER="$HOME/Projects/$ad"
  [ ! -e "$BEYIN_YER" ] || return 0
  de "İkinci beyin iniyor: $y"
  mkdir -p "$HOME/Projects" || return 1
  case $y in
    *:*) git "${BEYIN_YETKI[@]}" clone -- "$y" "$BEYIN_YER" ;;
    *) gh auth status >/dev/null 2>&1 || gh auth login || return 1
       gh repo clone "$y" "$BEYIN_YER" ;;
  esac || { uyar "İndirilemedi: $y. Yolu değiştir: asya yol"; return 1; }
}

# Yalnız ileri sarar: telefondaki değişikliğin üstüne yazmaz, kendiliğinden birleştirmez.
beyin_cek() {
  git -C "$BEYIN_YER" rev-parse -q --verify '@{u}' >/dev/null 2>&1 || { uyar "Uzak deposu yok, çekmeden açıyorum."; return 0; }
  if ! GIT_TERMINAL_PROMPT=0 timeout 60 git -C "$BEYIN_YER" "${BEYIN_YETKI[@]}" fetch -q; then
    uyar "GitHub'a ulaşılamadı; telefondaki son hâli açıyorum."
  elif ! git -C "$BEYIN_YER" merge -q --ff-only '@{u}' >/dev/null 2>&1; then
    uyar "Yeni notlar alınamadı: telefonda gönderilmemiş değişiklik var. Önce: asya push"
  else
    tamam "Notlar güncel: $(git -C "$BEYIN_YER" log -1 --format='%cd' --date=format:'%d.%m.%Y %H:%M')"
  fi
}

beyin_gonder() {
  local k
  git -C "$BEYIN_YER" rev-parse -q --verify '@{u}' >/dev/null 2>&1 || { uyar "$BEYIN_YER bir uzak depoya bağlı değil."; return 1; }
  if [ -e "$(git -C "$BEYIN_YER" rev-parse --absolute-git-dir)/MERGE_HEAD" ] && [ -n "$(git -C "$BEYIN_YER" diff --name-only --diff-filter=U)" ]; then
    uyar "Yarım kalmış bir birleştirme var. Çözdürmek için: asya"; return 1
  fi
  if ! git -C "$BEYIN_YER" config user.email >/dev/null; then
    k=$(gh api user -q '.login + " " + (.id|tostring)' 2>/dev/null)
    [ -n "$k" ] || k="termux-padros 0"
    beyin_kimlik "${k% *}" "${k#* }+${k% *}@users.noreply.github.com"
  fi
  git -C "$BEYIN_YER" add -A || return 1
  if ! git -C "$BEYIN_YER" diff --cached --quiet; then
    git -C "$BEYIN_YER" --no-pager diff --cached --stat
    git -C "$BEYIN_YER" commit -q -m "telefon: $(date '+%Y-%m-%d %H:%M')" || return 1
  fi
  git -C "$BEYIN_YER" "${BEYIN_YETKI[@]}" fetch -q || { uyar "GitHub'a ulaşılamadı. Değişiklikler telefonda duruyor; sonra yine: asya push"; return 1; }
  if ! git -C "$BEYIN_YER" merge -q --no-edit '@{u}' >/dev/null 2>&1; then
    k=$(git -C "$BEYIN_YER" diff --name-only --diff-filter=U)
    git -C "$BEYIN_YER" merge --abort 2>/dev/null
    uyar "Aynı yer iki cihazda da değişmiş: ${k:-birleştirilemedi}"
    echo "  Hiçbir şey kaybolmadı. Çözdürmek için: asya '@{u} dalını birleştir, çatışmaları iki tarafı da koruyarak çöz'"
    echo "  Sonra yine: asya push"
    return 1
  fi
  if [ "$(git -C "$BEYIN_YER" rev-list --count '@{u}..HEAD')" = 0 ]; then tamam "Gönderilecek değişiklik yok."; return 0; fi
  git -C "$BEYIN_YER" "${BEYIN_YETKI[@]}" -c push.default=upstream push -q || { uyar "Gönderilemedi. Değişiklikler telefonda duruyor."; return 1; }
  tamam "İkinci beyin gönderildi."
}

asya() {
  export PATH="$HOME/.local/bin:$PATH"
  beyin_kimlik termux-padros termux-padros@localhost
  case "${1-}" in
    yol)
      shift
      if [ $# -gt 0 ]; then beyin_yaz "$*"; else beyin_sor; fi || { uyar "Yol kaydedilemedi."; return 1; }
      de "İkinci beyin: $(cat "$BEYIN")"; return ;;
    push|gonder|gönder) beyin_bul && beyin_kimlik termux-padros termux-padros@localhost && beyin_gonder; return ;;
    yardim|yardım|-h|--help)
      echo "asya            notları GitHub'dan çeker, OpenCode'u ikinci beyninde açar"
      echo "asya <soru>     aynısı, soruyla başlar: asya turna ne durumda"
      echo "asya push       telefondaki değişiklikleri gönderir"
      echo "asya yol [yer]  ikinci beyin yolu: GitHub deposu (ad/depo) ya da klasör"
      return ;;
  esac
  calisir opencode || { uyar "OpenCode kurulu değil. Önce: guncelle"; return 1; }
  beyin_bul && beyin_cek && cd "$BEYIN_YER" || return 1
  local model=
  yaz .config/padros/asya.md <<'EOF' || return 1
Kullanıcı telefonda, Termux'ta. Burası onun ikinci beyni. Cevapları dar ekrana göre kısa tut. Notları doğrudan
düzenleyebilirsin; bilgisayardaki hook'lar ve python araçları burada yok, onları çalıştırmayı deneme. git push ve
pull yapma: kullanıcı değişiklikleri `asya push` ile gönderir.
EOF
  # Hesapsız OpenCode, verisi eğitimde kullanılabilen bir modele düşer; notlar için eğitmeyenini seç.
  # Liste: https://opencode.ai/docs/zen (Privacy)
  if ! grep -qsE '"model"[[:space:]]*:' "$HOME/.config/opencode/"opencode.json* &&
     timeout 15 opencode auth list 2>&1 </dev/null | grep 'No authenticated' >/dev/null; then
    model=',"model":"opencode/muse-ember-1.1-free"'
    uyar "Hesap bağlı değil: ücretsiz Muse Ember açılıyor. Yazışman 30 gün saklanır, eğitimde kullanılmaz."
    echo "  Başka ücretsiz modele geçersen notların eğitimde kullanılabilir."
  fi
  # --standalone: arka plan hizmeti bu ayarları görmez.
  export OPENCODE_CONFIG_CONTENT='{"instructions":["'"$HOME"'/.config/padros/asya.md"],"permissions":[{"action":"shell","resource":"*","effect":"ask"},{"action":"shell","resource":"git push *","effect":"deny"}]'"$model}"
  case "${1-}" in
    ''|-*) exec opencode --standalone "$@" ;;
    *) exec opencode --standalone --prompt "$*" ;;
  esac
}

# --- işler

durum() {
  local k y eksik=()
  echo
  de "termux-padros $SURUM · $(dpkg --print-architecture) · Android $(getprop ro.build.version.release 2>/dev/null || echo ?) · Termux ${TERMUX_VERSION:-?}"
  echo "  ayna: $(grep -m1 '^deb' "$PREFIX/etc/apt/sources.list" 2>/dev/null | awk '{print $2}')"
  echo "  boş yer: $(df -Ph "$PREFIX" | awk 'END{print $4}')"
  for k in "${KOMUTLAR[@]}"; do
    y=$(PATH="$HOME/.local/bin:$PATH" command -v "$k") || { eksik+=("$k"); continue; }
    # Var olması yetmez: açılmayan program da eksiktir.
    case $k in
      ae) "$y" -V ;; gez) "$y" --surum ;; ssh) "$y" -V ;; mehtap) "$y" -h ;; tmux) "$y" -V ;; guncelle|doktor|asya) [ -s "$KOPYA" ] ;; *) "$y" --version ;;
    esac </dev/null >/dev/null 2>&1 || eksik+=("$k (açılmıyor)")
  done
  [ -s "$HOME/.config/fish/conf.d/padros.fish" ] || eksik+=("fish ayarı")
  [ "$(readlink "$HOME/.termux/shell")" = "$PREFIX/bin/fish" ] || eksik+=("varsayılan kabuk fish değil")
  if [ ${#eksik[@]} = 0 ]; then tamam "${#KOMUTLAR[@]} komutun hepsi çalışıyor"; return 0; fi
  uyar "Eksik: $(printf '%s, ' "${eksik[@]}" | sed 's/, $//')"
  if [ -s "$GUNLUK" ]; then
    echo "  Takılan adımların son satırları ($GUNLUK):"
    # Hatayı süzmek asıl sebebi gizleyebilir; takılan adımın sonu olduğu gibi gösterilir.
    awk '/^=== /{n=0} {s[n++]=$0} /^!!! /{for(i=(n>13?n-13:0);i<n;i++) print "    " s[i]}' "$GUNLUK" | tr '\r' '\n' | tail -40
  fi
  return 1
}

kur() {
  mkdir -p "$HOME/.termux"; : > "$GUNLUK"
  echo "termux-padros $SURUM $(date '+%F %T')" >> "$GUNLUK"
  # Ekran kapanınca Android indirmeyi öldürmesin.
  timeout 5 termux-wake-lock >/dev/null 2>&1; trap 'timeout 5 termux-wake-unlock >/dev/null 2>&1' EXIT

  # Yalnız ilk kurulumda, uzun işler başlamadan sorulur.
  [ -e "$ISIM" ] || { isim_sor; [ -e "$BEYIN" ] || beyin_sor; }
  adim "Ayarlar ve komutlar" ayarlar
  adim "Yarım kalmış kurulum varsa onar" onar
  if adim "Paket listeleri" listeler; then
    # Yeni paketler eski kitaplıklarla açılmaz (CANNOT LINK EXECUTABLE); önce hepsi yükselir.
    if [ "${1-}" = guncelle ] && [ -t 0 ] && ae -V >/dev/null 2>&1; then
      de "Termux paketleri"; ae -SuN || SORUN+=("Termux paketleri")
    else
      adim "Termux paketleri" apt_ full-upgrade
    fi
    adim "Temel paketler" paket_kur "${TEMEL[@]}"
    adim "Yazi, arşiv ve görsel önizleme" apt_ --no-install-recommends install "${DOSYA_PAKETLERI[@]}"
  fi
  if adim "ae paket yardımcısı" ae_kur && [ "${1-}" = guncelle ] && [ -t 0 ]; then
    de "Kendi paketlerimiz"; ae -Sua || SORUN+=("Kendi paketlerimiz")
  fi
  adim "Hilal tarayıcısı (gez)" gez_kur
  ! calisir nvim || adim "mehtap (Neovim teması)" mehtap_kur
  adim "Font: JetBrainsMono Nerd Font" font_kur
  [ -n "${PADROS_DILSIZ-}" ] || adim "Rust, Ruby, Python (ilk seferde büyük indirme)" diller
  ! calisir ruby || adim "izle (sistem izleyici)" izle_kur
  ! calisir ruby || adim "paylas (QR ile dosya paylaşma)" paylas_kur
  adim "ajan (telefona Türkçe komut)" ajan_kur
  adim "kopru (bilgisayarla dosya ve pano)" kopru_kur
  adim "OpenCode" opencode_kur
  # Yeni kurulumda Claude gelmez; önceden kurulmuşsa güncel tutulur.
  ! claude_bizim || [ -n "${PADROS_CLAUDE_YOK-}" ] || adim "Claude Code (Alpine Linux)" claude_kur
  fetch_logo
  calisir fish && chsh -s fish
  yenile

  if durum && [ ${#SORUN[@]} = 0 ]; then
    de "Bitti. Termux'u kapatıp aç, sonra 'padros' yaz."
    de "Beğenmezsen: bash ~/.termux/termux-padros.sh geri"
    return 0
  fi
  [ ${#SORUN[@]} = 0 ] || uyar "Takılan adımlar: $(printf '%s; ' "${SORUN[@]}")"
  uyar "Kurulanlar kullanıma hazır. Eksikler için yeniden: guncelle"
  return 1
}

# Sınanmış son sürümü indirir. Özeti tutmayan, yarım ya da eldekinden eski dosya kurulmaz.
kendini_yenile() {
  local d sha yeni r=1; d=$(mktemp -d) || return 1
  if curl -fsSL --retry 3 --connect-timeout 20 -o "$d/sha" "$KENDI.sha256" && read -r sha _ < "$d/sha" &&
     indir_dogrula "$KENDI" "$sha" "$d/s" && bash -n "$d/s"; then
    yeni=$(sed -n 's/^SURUM=//p' "$d/s"); r=0
    if dpkg --compare-versions "${yeni:-0}" gt "$SURUM"; then
      yaz .termux/termux-padros.sh < "$d/s" || r=1
      [ $r = 1 ] || de "termux-padros $SURUM → $yeni"
    fi
  fi
  rm -rf "$d"; return $r
}

guncelle() {
  kendini_yenile || uyar "Yeni sürüm alınamadı, elimdekiyle sürüyorum."
  [ -s "$KOPYA" ] || yaz .termux/termux-padros.sh < "$0" || return 1
  exec bash "$KOPYA" kur guncelle
}

# --- yedek: gizli GitHub deposu. Her şey telefondan çıkmadan age ile şifrelenir.
# Göndermek parola istemez (açık anahtar yeter); geri getirmek ister. Parolayı unutanın yedeği açılmaz.

yedek_git() {
  git -C "$YEDEK_YER" -c user.name=termux-padros -c user.email=termux-padros@localhost \
    -c commit.gpgsign=false -c credential.helper= -c credential.helper='!gh auth git-credential' "$@"
}

# Depo her seferinde sorulur: sonradan herkese açılmışsa hiçbir şey gönderilmez.
yedek_depo() {
  local k gor
  for k in gh git age; do calisir $k || { uyar "$k kurulu değil. Önce: guncelle"; return 1; }; done
  gh auth status >/dev/null 2>&1 || gh auth login || return 1
  k=$(gh api user -q .login) && [ -n "$k" ] || { uyar "GitHub'a ulaşılamadı."; return 1; }
  if ! gor=$(gh repo view "$k/$YEDEK_DEPO" --json visibility -q .visibility 2>&1); then
    case $gor in *"Could not resolve to a Repository"*) ;; *) uyar "Depoya bakılamadı: $gor"; return 1 ;; esac
    [ "$1" = gonder ] || { uyar "$k/$YEDEK_DEPO yok; bu hesapta yedek bulunamadı."; return 1; }
    de "Gizli depo açılıyor: $k/$YEDEK_DEPO"
    gh repo create "$k/$YEDEK_DEPO" --private >/dev/null || return 1
    gor=$(gh repo view "$k/$YEDEK_DEPO" --json visibility -q .visibility) || return 1
  fi
  [ "$gor" = PRIVATE ] || { uyar "$k/$YEDEK_DEPO gizli değil ($gor). Durdum."; return 1; }
  if [ ! -d "$YEDEK_YER/.git" ]; then
    mkdir -p "$YEDEK_YER" && yedek_git init -q -b main || return 1
  fi
  yedek_git config remote.origin.url "https://github.com/$k/$YEDEK_DEPO.git"
  yedek_git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
  yedek_git fetch -q origin || { uyar "Depo okunamadı."; return 1; }
}

yedek_listesi() {
  [ -e "$YEDEK_LISTE" ] || yaz .config/padros/yedek-liste <<'EOF'
# yedek gonder bunları gönderir. Her satır ev klasörüne göre bir dosya ya da klasör; olmayan atlanır.
notlar
.config/padros/isim
.config/padros/beyin
.config/padros/yedek-liste
.config/ozel-gunler
.config/fish/config.fish
.config/fish/functions
.config/ae/ayar
.config/hilal
.config/fastfetch/config.jsonc
.local/share/cepnot
EOF
  local y
  while IFS= read -r y || [ -n "$y" ]; do
    y=${y%/}
    case $y in ''|'#'*) continue ;; esac
    case "/$y/" in //*|*/../*|*/./*) uyar "Listede ev klasörü dışına çıkan satır atlandı: $y"; continue ;; esac
    if [ -e "$HOME/$y" ]; then printf '%s\0' "$y"; fi
  done < "$YEDEK_LISTE"
}

yedek_gonder() {
  local d kimlik uzak ozet
  yedek_depo gonder || return 1
  uzak=$(yedek_git rev-parse -q --verify refs/remotes/origin/main)
  # Başka telefonun yedeğini görmeden üstüne yazma.
  if [ -n "$uzak" ] && { [ ! -s "$YEDEK_ALICI" ] || [ "$uzak" != "$(yedek_git rev-parse -q --verify HEAD)" ]; }; then
    uyar "Depoda bu telefonun görmediği bir yedek var. Önce: yedek al"; return 1
  fi
  d=$(mktemp -d) || return 1
  yedek_listesi > "$d/liste"
  # -h: ~/notlar ortak depoya bağlantıysa bağlantı değil dosyalar gitsin.
  tar -C "$HOME" -h --null --verbatim-files-from --sort=name --owner=0 --group=0 --numeric-owner -cf "$d/y.tar" -T "$d/liste" ||
    { rm -rf "$d"; uyar "Dosyalar toplanamadı."; return 1; }
  ozet=$(sha256sum < "$d/y.tar")
  if [ -n "$uzak" ] && [ "$ozet" = "$(cat "$YEDEK_YER/.git/padros-ozet" 2>/dev/null)" ]; then
    rm -rf "$d"; tamam "Son yedekten beri değişen yok."; return 0
  fi
  if [ -z "$uzak" ]; then
    de "Yedek parolası belirle. Unutursan yedek açılmaz, kurtarma yolu yoktur."
    echo "  Boş bırakırsan age bir parola üretip gösterir; onu bir yere yaz."
    kimlik=$(age-keygen 2>/dev/null) && [ -n "$kimlik" ] &&
      age -p -o "$d/anahtar.age" <<<"$kimlik" && mv "$d/anahtar.age" "$YEDEK_YER/anahtar.age" &&
      sed -n 's/^# public key: //p' <<<"$kimlik" | yaz .config/padros/yedek-alici && [ -s "$YEDEK_ALICI" ] ||
      { rm -rf "$d"; uyar "Anahtar oluşturulamadı."; return 1; }
  fi
  if ! gzip -n "$d/y.tar" || ! age -R "$YEDEK_ALICI" -o "$d/y.age" "$d/y.tar.gz"; then
    rm -rf "$d"; uyar "Şifrelenemedi, hiçbir şey gönderilmedi."; return 1
  fi
  if [ "$(stat -c %s "$d/y.age")" -gt 95000000 ]; then
    rm -rf "$d"; uyar "Yedek 95 MB'ı aşıyor, GitHub almaz. Listeyi küçült: $YEDEK_LISTE"; return 1
  fi
  mv "$d/y.age" "$YEDEK_YER/yedek.age"; rm -rf "$d"
  # Gönderilemezse commit geri alınır; yoksa sonraki deneme "görülmemiş yedek" der.
  if yedek_git add anahtar.age yedek.age && yedek_git commit -q -m yedek && yedek_git push -q origin HEAD:main; then
    printf '%s\n' "$ozet" > "$YEDEK_YER/.git/padros-ozet"
    tamam "Şifreli yedek gönderildi. Neyin gittiği: $YEDEK_LISTE"; return 0
  fi
  if [ -n "$uzak" ]; then yedek_git reset -q --soft "$uzak"; else yedek_git update-ref -d HEAD; fi
  uyar "Gönderilemedi."; return 1
}

yedek_al() {
  local d kimlik y eski n=0
  yedek_depo al || return 1
  yedek_git rev-parse -q --verify refs/remotes/origin/main >/dev/null || { uyar "Depo boş, yedek yok."; return 1; }
  yedek_git reset -q --hard origin/main || return 1
  de "Yedek parolası sorulacak."
  kimlik=$(age -d "$YEDEK_YER/anahtar.age") || { uyar "Açılamadı; dosyalarına dokunulmadı."; return 1; }
  d=$(mktemp -d) || return 1
  mkdir "$d/y"
  if ! age -d -i <(printf '%s\n' "$kimlik") -o "$d/y.tar.gz" "$YEDEK_YER/yedek.age" || ! tar -C "$d/y" -xzf "$d/y.tar.gz"; then
    rm -rf "$d"; uyar "Yedek açılamadı; dosyalarına dokunulmadı."; return 1
  fi
  # Buradaki farklı dosya silinmez, kenara konur.
  eski="$HOME/yedek-oncesi-$(date +%Y%m%d-%H%M%S)"
  while IFS= read -r -d '' y; do
    if [ -e "$HOME/$y" ] || [ -L "$HOME/$y" ]; then
      cmp -s "$d/y/$y" "$HOME/$y" && continue
      mkdir -p "$(dirname "$eski/$y")" && mv "$HOME/$y" "$eski/$y" || { rm -rf "$d"; uyar "Durdum: $y kenara konamadı."; return 1; }
    fi
    mkdir -p "$(dirname "$HOME/$y")" && cp -a "$d/y/$y" "$HOME/$y" || { rm -rf "$d"; uyar "Durdum: $y yazılamadı."; return 1; }
    n=$((n+1))
  done < <(cd "$d/y" && find . \( -type f -o -type l \) -printf '%P\0')
  rm -rf "$d"
  sed -n 's/^# public key: //p' <<<"$kimlik" | yaz .config/padros/yedek-alici
  tamam "$n dosya geldi."
  [ ! -d "$eski" ] || de "Bu telefondaki farklı hâlleri: $eski"
}

yedek() {
  case "${1-}" in
    gonder|gönder) yedek_gonder ;;
    al) yedek_al ;;
    *) echo "yedek gonder   notları ve ayarları şifreleyip gizli GitHub deposuna gönderir"
       echo "yedek al       son yedeği geri getirir"; return 2 ;;
  esac
}

geri() {
  local d
  [ -e "$YEDEK/tamam" ] || { uyar "Yedek yok, geri alınacak bir şey bulamadım."; return 1; }
  for d in "${DOSYALAR[@]}"; do
    if [ "$d" = .termux/colors.properties ] && aether_renkte; then
      uyar "Renkler Aether'de, onlara dokunmadım."
      continue
    fi
    rm -f "$HOME/$d"
    if [ -e "$YEDEK/$d" ] || [ -L "$YEDEK/$d" ]; then cp -P "$YEDEK/$d" "$HOME/$d"; fi
  done
  if [ -f "$HOME/.local/bin/claude" ] && grep -qxF "# Padros Claude başlatıcısı" "$HOME/.local/bin/claude"; then
    rm -f "$HOME/.local/bin/claude"
    de "Claude Code verileri padros-claude ortamında kaldı."
  fi
  ! calisir mehtap || mehtap kapat
  for d in doktor dosya asya; do
    grep -qxF '# Padros Script' "$PREFIX/bin/$d" 2>/dev/null && rm -f "$PREFIX/bin/$d"
  done
  rm -f "$HOME/.config/padros/yazi/keymap.toml"
  rm -f "$PREFIX/bin/guncelle" "$GUNLUK" "$ISIM" "$BEYIN" "$HOME/.config/padros/asya.md" "$MEHTAP" "$MASAUSTU" "$MENU" "$MASA" "$DUZEN"
  rm -rf "$HOME/.cache/padros"
  fetch_bizim && rm -f "$FETCH" "$FETCH_LOGO.sh" "$FETCH_LOGO.txt"
  mv "$YEDEK" "$YEDEK-$(date +%Y%m%d-%H%M%S)"
  yenile
  de "Eski ayarlar geri geldi. Paketler ve ~/notlar duruyor. Termux'u yeniden aç."
}

ana() {
  case "${PREFIX:-}" in
    *com.termux*) ;;
    *) uyar "Bu script Termux içinde çalışır (Arch'ta değil hocam)."; return 1 ;;
  esac
  if ! calisir apt-get || [ "${TERMUX_APP_PACKAGE_MANAGER:-apt}" != apt ]; then
    uyar "Bu Termux apt yerine ${TERMUX_APP_PACKAGE_MANAGER:-başka bir yönetici} kullanıyor; script apt ister."
    return 1
  fi
  case "${1:-kur}" in
    kur) kur "${2-}" ;;
    guncelle) guncelle ;;
    doktor) shift; doktor "$@" ;;
    dosya) shift; export YAZI_CONFIG_HOME="$HOME/.config/padros/yazi"; exec yazi "$@" ;;
    claude) claude_kur ;;
    durum) durum ;;
    isim) shift; isim "$@" ;;
    yedek) shift; yedek "$@" ;;
    asya) shift; asya "$@" ;;
    geri) geri ;;
    *) sed -n '5,11s/^# \{0,1\}//p' "$0"; return 2 ;;
  esac
}

# Dosya yarım indiyse hiçbir şey çalışmasın diye her şey işlevlerde, çağrı son satırda.
ana "$@"
