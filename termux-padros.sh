#!/data/data/com.termux/files/usr/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Padros'un Termux'u: Luna renkleri, fish, gerçek ay evreli açılış, kısa komutlar.
#
#   bash termux-padros.sh        kur (tekrar çalıştırmak güvenli)
#   bash termux-padros.sh geri   ilk kurulumdan önceki ayarlara dön
set -euo pipefail

YEDEK="$HOME/.padros-yedek"
DOSYALAR=(.termux/colors.properties .termux/termux.properties .termux/font.ttf
          .termux/shell .termux/termux-padros.sh .hushlogin
          .config/fish/conf.d/padros.fish .local/bin/gez)
FONT_URL=https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/JetBrainsMono.tar.xz
FONT_SHA=ef552a3e638f25125c6ad4c51176a6adcdce295ab1d2ffacf0db060caf8c1582
GEZ_URL=https://github.com/Padrosum/hilal/releases/download/v0.1.0/gez-aarch64
GEZ_SHA=7228e6dadacfb90442d6a40a7cb9b63530a8fe986a9793e37313845816008268
AE_URL=https://github.com/Padrosum/aether-paketler/releases/download/v0.1.1/ae_0.1.1-1_aarch64.deb
AE_SHA=c6167b42b96da35de76b413a8d83c47141f74fb0437413da3c08e0e2a70a1079
AE_DEPO=https://github.com/Padrosum/aether-paketler

de()   { printf '\e[38;2;197;164;255m•\e[0m %s\n' "$*"; }
uyar() { printf '\e[38;2;255;211;138m!\e[0m %s\n' "$*" >&2; }
# Aether renkleri uyguladıysa o dosya onundur; dokunursak "dışarıdan değişti" der.
aether_renkte() { [ -e "$HOME/.aether/applied" ]; }
yenile() { termux-reload-settings || uyar "Termux'u kapatıp aç, ayarlar öyle yüklenir."; }

case "${PREFIX:-}" in
  *com.termux*) ;;
  *) uyar "Bu script Termux içinde çalışır (Arch'ta değil hocam)."; exit 1 ;;
esac

if [ "${1:-}" = geri ]; then
  [ -e "$YEDEK/tamam" ] || { uyar "Yedek yok, geri alınacak bir şey bulamadım."; exit 1; }
  for d in "${DOSYALAR[@]}"; do
    if [ "$d" = .termux/colors.properties ] && aether_renkte; then
      uyar "Renkler Aether'de, onlara dokunmadım."
      continue
    fi
    rm -f "$HOME/$d"
    if [ -e "$YEDEK/$d" ] || [ -L "$YEDEK/$d" ]; then cp -P "$YEDEK/$d" "$HOME/$d"; fi
  done
  mv "$YEDEK" "$YEDEK-$(date +%Y%m%d-%H%M%S)"
  yenile
  de "Eski ayarlar geri geldi. Paketler ve ~/notlar duruyor. Termux'u yeniden aç."
  exit 0
elif [ $# -gt 0 ]; then
  sed -n '3,6s/^# \{0,1\}//p' "$0"; exit 2
fi

# pkg aynanın yalnız açıldığına bakar; eşitlemesi yarım kalmış ayna "File has unexpected size" verir
# ve pkg onu saatlerce bırakmaz. O zaman başka ayna, son çare Termux'un ana adresi denenir.
paket_kur() {
  local liste="$PREFIX/etc/apt/sources.list" i
  for i in 1 2; do
    if pkg install -y "$@"; then return 0; fi
    uyar "Paket aynası sorunlu olabilir, başkası deneniyor."
    pkg --check-mirror update || true
  done
  if TERMUX_PKG_NO_MIRROR_SELECT=1 pkg install -y "$@"; then return 0; fi
  uyar "Termux'un ana adresi deneniyor."
  cp "$liste" "$liste.padros"
  echo "deb https://packages-cf.termux.dev/apt/termux-main/ stable main" > "$liste"
  if apt-get update && apt-get install -y "$@"; then rm -f "$liste.padros"; return 0; fi
  mv "$liste.padros" "$liste"
  return 1
}

de "Paketler (sorarsa onayla)"
paket_kur fish git gh fzf zoxide eza bat ripgrep fd helix lazygit openssh gawk xz-utils curl termux-api || {
  uyar "Paketler kurulamadı. İnternetini denetle; sürerse yukarıdaki E: ile başlayan satırı gönder."
  exit 1
}

# ae: yay benzeri paket yardımcısı; bizim depodaki paketleri de kurar ve günceller.
# Yalnız varlığına değil çalıştığına bak: 0.1.0 bazı telefonlarda "unexpected e_type: 2" veriyordu.
if ! ae -V >/dev/null 2>&1 || [ "$(ae -V)" = "ae 0.1.0" ]; then
  if [ "$(uname -m)" != aarch64 ]; then
    uyar "ae'nin hazır derlemesi yalnız arm64 için kuruluyor."
  else
    de "ae paket yardımcısı"
    deb="$(mktemp -d)"
    if curl -fL --retry 2 -# -o "$deb/ae.deb" "$AE_URL" &&
       echo "$AE_SHA  $deb/ae.deb" | sha256sum -c --quiet &&
       apt-get install -y --reinstall "$deb/ae.deb"; then :; else
      uyar "ae kurulamadı; guncelle bir sonraki sefere pkg ile sürer."
    fi
    rm -rf "$deb"
  fi
fi
# Başka bir depo seçildiyse ona dokunma.
if ae -V >/dev/null 2>&1 && ! ae -Pg | grep -q '^depo='; then
  ae --depo "$AE_DEPO" --save && ae -Sya || uyar "Aether deposu ayarlanamadı."
fi

mkdir -p "$HOME/.termux" "$HOME/.config/fish/conf.d" "$HOME/.local/bin"
if [ ! -e "$YEDEK/tamam" ]; then
  de "Mevcut ayarların yedeği: $YEDEK"
  for d in "${DOSYALAR[@]}"; do
    if [ -e "$HOME/$d" ] || [ -L "$HOME/$d" ]; then
      mkdir -p "$YEDEK/$(dirname "$d")"
      cp -P "$HOME/$d" "$YEDEK/$d"
    fi
  done
  mkdir -p "$YEDEK"
  touch "$YEDEK/tamam"
fi
# Dosya sembolik bağlantıysa hedefini ezmemek için önce bağlantıyı kaldır.
yaz() { rm -f "$HOME/$1"; cat > "$HOME/$1"; }

yaz .hushlogin </dev/null   # "Welcome to Termux" yazısını kapatır
# guncelle bu kopyayı depodakiyle karşılaştırır, geri de buradan çalışır.
if [ -f "$0" ]; then yaz .termux/termux-padros.sh < "$0"; fi

if aether_renkte; then
  de "Renkler Aether'de, olduğu gibi bıraktım."
else
  de "Renkler: Luna"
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
fi

de "Tuş sırası, imleç, kısayollar"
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
  {key: BKSP, popup: {macro: "CTRL w", display: "kelime sil"}} \
], [ \
  {key: TAB, popup: {macro: "CTRL r", display: "geçmiş"}}, \
  {key: CTRL, popup: {macro: "CTRL c", display: "dur"}}, \
  {key: ALT, popup: {macro: "CTRL l", display: "temizle"}}, \
  {key: LEFT, popup: HOME}, \
  {key: DOWN, popup: PGDN}, \
  {key: RIGHT, popup: END} \
]]
# DeX ve fiziksel klavye
shortcut.create-session = ctrl + t
shortcut.previous-session = ctrl + 1
shortcut.next-session = ctrl + 2
EOF

if [ ! -e "$YEDEK/font" ]; then
  de "Font: JetBrainsMono Nerd Font (6 MB)"
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  if curl -fL --retry 2 -# -o "$tmp/f.tar.xz" "$FONT_URL" &&
     echo "$FONT_SHA  $tmp/f.tar.xz" | sha256sum -c --quiet &&
     tar xJf "$tmp/f.tar.xz" -C "$tmp" JetBrainsMonoNerdFontMono-Regular.ttf; then
    yaz .termux/font.ttf < "$tmp/JetBrainsMonoNerdFontMono-Regular.ttf"
    touch "$YEDEK/font"
  else
    uyar "Font inmedi; eskisi duruyor, simgeler kutu görünebilir. Sonra yeniden çalıştır."
  fi
fi

gez="$HOME/.local/bin/gez"
if [ "$(uname -m)" != aarch64 ]; then
  uyar "Hilal'in hazır derlemesi yalnız arm64 için; gez komutu kurulmadı."
elif ! echo "$GEZ_SHA  $gez" | sha256sum -c --status 2>/dev/null; then
  de "Hilal tarayıcısı (gez)"
  # Yanına indirip taşı: yarım ya da bozuk dosya çalışan sürümün yerine geçmesin.
  if curl -fL --retry 2 -# -o "$gez.yeni" "$GEZ_URL" &&
     echo "$GEZ_SHA  $gez.yeni" | sha256sum -c --quiet; then
    chmod +x "$gez.yeni"
    mv -f "$gez.yeni" "$gez"
  else
    rm -f "$gez.yeni"
    uyar "Hilal inmedi. Sonra şunu çalıştır: bash ~/.termux/termux-padros.sh"
  fi
fi

de "fish"
yaz .config/fish/conf.d/padros.fish <<'EOF'
# termux-padros.sh yazdı; tekrar kurulumda üzerine yazılır.
# Kendi eklerini ~/.config/fish/config.fish içine koy, ona dokunulmaz.
status is-interactive; or exit

set -gx EDITOR hx
fish_add_path -gP ~/.local/bin
set -g fish_color_command c5a4ff
set -g fish_color_param e2dcff
set -g fish_color_quote 8fe3b4
set -g fish_color_error ff7d9c
set -g fish_color_comment 6f6a96
set -g fish_color_autosuggestion 6f6a96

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
        hx $f
    end
end

function odak -d 'Odak sayacı, dakika (varsayılan 25)'
    set -l dk 25
    set -q argv[1]; and set dk $argv[1]
    string match -qr '^[1-9][0-9]{0,2}$' -- $dk; or begin
        echo 'odak <1-999 dakika>'; return 2
    end
    # bash: Ctrl+C'de de uyku kilidi bırakılsın diye.
    bash -c 'trap "termux-wake-unlock 2>/dev/null" EXIT; trap "exit 130" INT
        termux-wake-lock 2>/dev/null
        son=$(( $(date +%s) + $1 * 60 ))
        while k=$(( son - $(date +%s) )); [ $k -gt 0 ]; do
            printf "\r   %02d:%02d " $((k/60)) $((k%60)); sleep 1
        done' odak $dk
    or return
    printf '\r   %s dakika doldu.\a\n' $dk
    # Termux:API uygulaması yoksa komut beklemede kalabilir, arkada dursun.
    type -q termux-notification; and termux-notification -t 'Odak bitti' -c "$dk dakika doldu, Padros." --vibrate 400,200,400 >/dev/null 2>&1 &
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
    pkg update; or pkg --check-mirror update
    # ae hem Termux paketlerini hem kendi paketlerimizi yükseltir.
    if ae -V >/dev/null 2>&1
        ae -Sya
        ae -Su
    else
        pkg upgrade
    end
    set -l paket $status
    set -l yeni (mktemp); or return
    if not curl -fsSL -o $yeni https://raw.githubusercontent.com/Padrosum/termux-padros/main/termux-padros.sh
        rm -f $yeni
        echo 'Yeni sürüme bakılamadı, kurulum olduğu gibi duruyor.'; return 1
    end
    # Script aynı olsa da yarım kalmış kurulum tamamlanır.
    set -l eksik
    set -l gerekli rustc ruby python
    test (uname -m) = aarch64; and set -a gerekli ae
    for k in $gerekli
        command -sq $k; or set -a eksik $k
    end
    set -q eksik[1]; and echo "Eksik: $eksik"
    if not set -q eksik[1]; and cmp -s $yeni ~/.termux/termux-padros.sh
        rm -f $yeni
        echo 'termux-padros zaten güncel.'; return $paket
    end
    echo 'termux-padros yenileniyor.'
    bash -n $yeni; and bash $yeni
    set -l sonuc $status
    rm -f $yeni
    test $sonuc -eq 0; or return $sonuc
    exec fish
end
function güncelle; guncelle; end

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
    __padros_baslik $en ffd38a Günlük ├ ┤
    __padros_satir $en ffd38a \uf040 'yaz [metin]' 'hızlı not'
    __padros_satir $en ffd38a \uf017 'odak [dk]' 'odak sayacı'
    __padros_satir $en ffd38a \uf0ac 'gez [adres]' 'Hilal tarayıcı'
    __padros_satir $en ffd38a \uf132 vpn "WireGuard'ı aç"
    __padros_baslik $en 8fe3b4 Sistem ├ ┤
    __padros_satir $en 8fe3b4 \uf019 'indir <ad>' 'paket / dosya'
    __padros_satir $en 8fe3b4 \uf021 guncelle 'her şeyi yenile'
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
    LC_ALL=C.UTF-8 gawk -v simdi=(date +%s) -v en=$COLUMNS -v selam="$selam, Padros" \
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
EOF
chsh -s fish
yenile

de "Rust, Ruby, Python (ilk seferde büyük indirme)"
paket_kur rust ruby python || uyar "Diller kurulamadı, gerisi hazır. Sonra 'guncelle' yazınca yeniden denenir."

de "Bitti. Termux'u kapatıp aç, sonra 'padros' yaz."
de "Beğenmezsen: bash ~/.termux/termux-padros.sh geri"
