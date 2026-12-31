#!/bin/bash
# Gerçek Termux imajında sınama. ./sina.sh [durum...]  Durumlar ayrı konteynerlerde aynı anda çalışır.
if [ "${1-}" != ic ]; then
  cd "$(dirname "$0")"; m=$(uname -m); yetki=(); [ $m = aarch64 ] && yetki=(--privileged)
  [ $# -gt 0 ] || set -- temiz ayna yarim kopuk debsiz yedek masaustu
  d=$(mktemp -d); trap 'rm -rf "$d"' EXIT; declare -A is; son=0
  for g; do
    timeout 420 docker run "${yetki[@]}" --rm -v "$PWD:/depo:ro" termux/termux-docker:$m bash /depo/sina.sh ic $g >"$d/$g" 2>&1 & is[$g]=$!
  done
  for g; do
    if wait ${is[$g]}; then echo "## $g: geçti"; grep '^ok' "$d/$g"; else son=1; echo "## $g: KALDI"; tail -60 "$d/$g"; fi
  done
  exit $son
fi
cd ~; cp /depo/termux-padros.sh .
S=.termux/termux-padros.sh arm=; [ "$(uname -m)" = aarch64 ] && arm=1
L=$PREFIX/var/lib/apt/lists
bekle() { local ad=$1; shift; if "$@"; then echo "ok   $ad"; else echo "HATA $ad"; exit 1; fi; }
# fastfetch Android'in sistem kütüphanelerini ister, imajda yoklar: burada kurulu olması yeter, açılması telefonda görülür.
eksikler() { bash $S durum > d.txt 2>&1; cat d.txt >&2; grep -q 'termux-padros [0-9]' d.txt || echo 'durum çalışmadı'; grep 'Eksik:' d.txt | sed 's/.*Eksik: //; s/, /\n/g' | grep -vxF 'fastfetch (açılmıyor)'; }
# x86'da gez yoktur; geri kalan eksik olmamalı.
eksiksiz() { ! eksikler | grep -vx "$([ -n "$arm" ] || echo gez)" | grep .; }
eksiksiz_dilsiz() { ! eksikler | grep -vxE 'gez|rustc|cargo|ruby|python|paylas|izle' | grep .; }
bozuk_ayna() { # açılıyor ama paket listesi yanlış boyutta
  local w a u; w=$(mktemp -d) a=$(dpkg --print-architecture); mkdir -p $w/dists/stable/main/binary-$a
  cp "$(ls $L/*InRelease | head -1)" $w/dists/stable/InRelease; cp $w/dists/stable/InRelease $w/dists/stable/Release
  for u in "" .gz .bz2 .xz; do echo bozuk > $w/dists/stable/main/binary-$a/Packages$u; done
  (cd $w; exec python -c 'import socket, http.server as h; socket.getfqdn = str   # ters DNS sorgusu bazı ağlarda takılır
h.test(h.SimpleHTTPRequestHandler, h.ThreadingHTTPServer, port=8099)' >/dev/null 2>&1) & sunucu=$!
  for u in $(seq 30); do curl -fsI http://127.0.0.1:8099/dists/stable/Release >/dev/null 2>&1 && break; sleep 1; done
  rm -rf $L/*Packages* $L/*InRelease $PREFIX/etc/termux/chosen_mirrors
  printf 'WEIGHT=1\nMAIN="http://127.0.0.1:8099"\n' > $PREFIX/etc/termux/chosen_mirrors
  echo "deb http://127.0.0.1:8099 stable main" > $PREFIX/etc/apt/sources.list
}
case $2 in
temiz) # yükseltilmemiş, eski paketli, dosya izinleri sıkı Termux
  umask 077
  echo 'eski=1' > .termux/termux.properties 2>/dev/null || { mkdir -p .termux; echo 'eski=1' > .termux/termux.properties; }
  bash termux-padros.sh
  bekle "her komut çalışır" eksiksiz
  echo 'fn main() { println!("rust tamam"); }' > d.rs; rustc d.rs -o d
  bekle "rust derler" test "$(./d)" = "rust tamam"
  fish -ic "fish_greeting; padros; durum; yaz deneme" > c.txt 2>&1; cat c.txt
  bekle "panel" grep -q WireGuard c.txt
  bekle "fish hatasız" bash -c '! grep -iE "unknown command|error|bulunamadı" c.txt'
  bekle "varsayılan düzenleyici nvim" test "$(fish -ic 'echo $EDITOR' 2>/dev/null | tail -1)" = nvim
  tema() { nvim --headless "+lua io.write(vim.g.colors_name or 'yok')" +q 2>&1; }
  bekle "nvim mehtap ile açılır" test "$(tema)" = mehtap
  mehtap kapat; (source <(sed '$d' termux-padros.sh); mehtap_kur) >/dev/null 2>&1
  bekle "kapatılan tema geri açılmaz" test "$(tema)" = yok
  mehtap ac >/dev/null
  timeout 60 tor --SocksPort auto --DataDirectory ~/tv > tor.txt 2>&1 & t=$!
  for u in $(seq 55); do grep -q '100%' tor.txt && break; sleep 1; done; kill $t
  bekle "tor bağlanır" grep -q '100%' tor.txt
  bekle "kendi depomuz" bash -c 'ae -Sl aether | grep -q sayac'
  bekle "ad yokken selam sade" bash -c '! grep -qE "(İyi|Günaydın)[^,]*, " c.txt'
  python - <<'P'
import os, pty, sys
p, f = pty.fork()
if p == 0: os.execvp("bash", ["bash", ".termux/termux-padros.sh", "isim"])
o = b""
while "Adın ne".encode() not in o: o += os.read(f, 1000)
os.write(f, "  Ay\\şe Nur \n".encode())
try:
    while True: o += os.read(f, 1000)
except OSError: pass
P
  bekle "isim sorulur ve kaydedilir" test "$(cat .config/padros/isim)" = "Ayşe Nur"
  fish -ic fish_greeting > g.txt 2>&1
  bekle "selam adla" grep -q ", Ayşe Nur" g.txt
  bash $S isim Deniz >/dev/null; bekle "isim değişir" test "$(cat .config/padros/isim)" = Deniz
  bekle "fastfetch ayarı kondu" grep -q Depolama .config/fastfetch/config.jsonc
  bekle "durgun logo çizildi" test "$(wc -l < .config/fastfetch/padros-logo.txt)" = 10
  # İmajda fastfetch açılmaz; yerine taklidi konup logonun canlandığı, bilginin ardından geldiği görülür.
  mkdir -p ~/k; printf '#!%s\necho "BILGI $*"\n' $PREFIX/bin/bash > ~/k/fastfetch; chmod 755 ~/k/fastfetch
  cat > canli.py <<'PY'
import fcntl, os, pty, struct, sys, termios
p, f = pty.fork()
if p == 0:
    fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", 40, int(sys.argv[1]), 0, 0)); os.execvp("fish", ["fish", "-ic", "fastfetch"])
o = b""
try:
    while True: o += os.read(f, 4096)
except OSError: pass
sys.stdout.buffer.write(o)
PY
  PATH=~/k:$PATH python canli.py 50 > canli.txt; PATH=~/k:$PATH python canli.py 30 > dar.txt
  bekle "logo 41 kare oynar" test "$(grep -ao $'\e\[10A' canli.txt | wc -l)" = 40
  bekle "bilgi logodan sonra gelir" bash -c 'tail -5 canli.txt | grep -q "BILGI --logo none"'
  bekle "imleç geri açılır" bash -c 'tail -c 20 canli.txt | grep -q "?25h"'
  bekle "dar ekranda yazı yok" bash -c 'grep -q Scripting canli.txt && ! grep -q Scripting dar.txt'
  bekle "seçenekle düz fastfetch" bash -c 'PATH=~/k:$PATH fish -ic "fastfetch --version" 2>/dev/null | grep -qx "BILGI --version"'
  bash $S geri
  bekle "geri: fastfetch ayarı gitti" test ! -e .config/fastfetch/config.jsonc -a ! -e .config/fastfetch/padros-logo.sh -a ! -e .config/fastfetch/padros-logo.txt
  bekle "geri: tema kapandı" test "$(tema)" = yok
  bekle "geri: eski ayar döndü" grep -qx eski=1 .termux/termux.properties
  bekle "geri: komutlar gitti" test ! -e $PREFIX/bin/guncelle -a ! -e .config/fish/conf.d/padros.fish -a ! -e .hushlogin
  ;;
ayna)
  apt-get update -qq; apt-get -y -qq -o Dpkg::Options::=--force-confnew full-upgrade; apt-get install -y -qq python
  bozuk_ayna
  PADROS_DILSIZ=1 bash termux-padros.sh > c.txt 2>&1; cat c.txt; kill $sunucu
  bekle "bozuk ayna görüldü" grep -q "unexpected size" c.txt
  bekle "yine de kuruldu" eksiksiz_dilsiz
  ;;
yarim) # dpkg yarıda kesilmiş, ae bozuk, bir paket hiç yok
  apt-get update -qq; apt-get -y -qq -o Dpkg::Options::=--force-confnew full-upgrade
  apt-get download tree; dpkg --unpack tree_*.deb; printf 'Package: tree\nStatus: x' > $PREFIX/var/lib/dpkg/updates/0001
  bekle "eski durumda apt çalışmaz" bash -c '! apt-get install -y zip'
  rm $PREFIX/var/lib/dpkg/updates/0001; echo bozuk > $PREFIX/bin/ae; chmod 755 $PREFIX/bin/ae
  sed 's/^TEMEL=(/TEMEL=(boyle-paket-yok /' termux-padros.sh > t.sh
  PADROS_DILSIZ=1 bash t.sh > c.txt 2>&1; r=$?; cat c.txt
  bekle "olmayan paket söylenir" grep -q 'Kurulamayan: boyle-paket-yok' c.txt
  bekle "başarısızlık gizlenmez" test $r != 0
  bekle "gerisi kuruldu" eksiksiz_dilsiz
  bekle "yarım paket onarıldı" bash -c 'dpkg -s tree | grep -q "install ok installed"'
  ;;
debsiz) # apt .deb dosyasını okuyamıyor; sonra dpkg de kuramıyor
  mkdir ~/k
  printf '#!%s\nfor a; do case $a in *.deb) echo "E: Could not read meta data from $a" >&2; exit 100;; esac; done\nexec %s "$@"\n' $PREFIX/bin/bash $PREFIX/bin/apt-get > ~/k/apt-get; chmod 755 ~/k/apt-get
  export PATH=~/k:$PATH PADROS_DILSIZ=1
  bash termux-padros.sh > c.txt 2>&1; tail -20 c.txt
  bekle "dpkg ile kuruldu" bash -c 'grep -q "dpkg deneniyor" c.txt && dpkg -s ae | grep -q "install ok installed"'
  bekle "eksik yok" eksiksiz_dilsiz
  dpkg -r ae; printf '#!%s\n[ "$1" = -i ] && exit 2\nexec %s "$@"\n' $PREFIX/bin/bash $PREFIX/bin/dpkg > ~/k/dpkg; chmod 755 ~/k/dpkg
  bash termux-padros.sh > c.txt 2>&1; tail -20 c.txt
  bekle "yalın program kondu" grep -q "program doğrudan konuyor" c.txt
  bekle "yine eksik yok" eksiksiz_dilsiz
  ;;
kopuk) # hiç internet yok: ayarlar ve guncelle yine de kurulur; internet gelince guncelle tamamlar
  cp $PREFIX/etc/apt/sources.list s.yedek; mkdir -p .config/fastfetch; echo '{ }' > .config/fastfetch/config.jsonc
  export https_proxy=http://127.0.0.1:9 http_proxy=http://127.0.0.1:9
  PADROS_DILSIZ=1 bash termux-padros.sh > c.txt 2>&1; r=$?; tail -15 c.txt
  unset https_proxy http_proxy
  bekle "başarısızlık söylenir" test $r != 0
  bekle "guncelle bash'te var" test -x $PREFIX/bin/guncelle
  # Yayındaki değil, buradaki sürümler insin. ~/yayin, Release sayfasının yerine geçer.
  mkdir -p ~/k ~/yayin
  cat > ~/k/curl <<X
#!$PREFIX/bin/bash
for a; do case \$a in */termux-padros/releases/latest/download/*) while [ \$# -gt 0 ]; do [ "\$1" = -o ] && exec cp ~/yayin/"\${a##*/}" "\$2"; shift; done;; esac; done
exec $PREFIX/bin/curl "\$@"
X
  chmod 755 ~/k/curl
  yayinla() { sed "s/^SURUM=.*/SURUM=$1/" /depo/termux-padros.sh > ~/yayin/termux-padros.sh; (cd ~/yayin; sha256sum termux-padros.sh > termux-padros.sh.sha256); }
  yenile_dene() { (PATH=~/k:$PATH; source <(sed '$d' $S); kendini_yenile); }
  kurulu() { sed -n 's/^SURUM=//p' $S; }
  simdi=$(kurulu)
  yayinla 0.1; yenile_dene; bekle "eski sürüme düşmez" test $? = 0 -a "$(kurulu)" = "$simdi"
  yayinla 99.1; echo '# kurcalandı' >> ~/yayin/termux-padros.sh
  yenile_dene; bekle "özeti tutmayan sürüm kurulmaz" test $? != 0 -a "$(kurulu)" = "$simdi"
  mv $S s.kopya
  bash -c 'source <(sed "\$d" "$0"); kendini_yenile() { false; }; exec() { [ -s "$KOPYA" ]; }; guncelle' termux-padros.sh
  bekle "kurulu kopya yoksa guncelle onu koyar" test $? = 0; mv s.kopya $S
  yayinla 99.2; PATH=~/k:$PATH PADROS_DILSIZ=1 guncelle; bekle "guncelle tamamladı" eksiksiz_dilsiz
  bekle "yeni sürüm kuruldu" test "$(kurulu)" = 99.2
  # Eski ~/.local/bin/gez, paket açılmadan silinmez; açılınca silinir ki paketi gölgelemesin.
  gez_dene() { (source <(sed '$d' $S); dpkg() { echo aarch64; }; eval "ae() { $1; }"; gez_kur); }
  mkdir -p .local/bin; echo eski > .local/bin/gez; [ -n "$arm" ] || printf '#!%s\necho gez\n' $PREFIX/bin/bash > ~/gez.sahte
  gez_dene false; bekle "paket kurulamazsa eski gez durur" test $? != 0 -a -e .local/bin/gez
  [ -n "$arm" ] || install -m755 ~/gez.sahte $PREFIX/bin/gez
  gez_dene true; bekle "paket gelince eski gez kalkar" test $? = 0 -a ! -e .local/bin/gez
  bekle "kişisel fastfetch ayarı durur" grep -qx "{ }" .config/fastfetch/config.jsonc
  ;;
yedek) # gizli depo yerine yerel git deposu, gh yerine taklit; age ve git gerçek
  apt-get update -qq; apt-get -y -qq -o Dpkg::Options::=--force-confnew full-upgrade; apt-get install -y -qq python git age
  mkdir -p .termux ~/k; cp termux-padros.sh $S; echo PRIVATE > ~/gorunur; export SINA=$HOME
  cat > ~/k/gh <<X
#!$PREFIX/bin/bash
case "\$1 \$2" in
  "auth status") ;;
  "api user") echo ben ;;
  "repo view") [ -d \$SINA/uzak.git ] || { echo "GraphQL: Could not resolve to a Repository with the name 'x'." >&2; exit 1; }; cat \$SINA/gorunur ;;
  "repo create") [ "\$4" = --private ] && git init -q --bare -b main \$SINA/uzak.git ;;
  *) exit 1 ;;
esac
X
  chmod 755 ~/k/gh; export PATH=~/k:$PATH; U=~/uzak.git
  export GIT_CONFIG_COUNT=2 GIT_CONFIG_KEY_0=url.$U.insteadOf GIT_CONFIG_VALUE_0=https://github.com/ben/termux-yedek.git GIT_CONFIG_KEY_1=safe.directory GIT_CONFIG_VALUE_1='*'
  # age parolayı /dev/tty'den okur: sahte uçbirimde çalıştırılır, her "passphrase" sorusuna bir kez cevap verilir.
  cat > ucbirim.py <<'PY'
import os, pty, re, sys
ev, parola, *k = sys.argv[1:]
p, f = pty.fork()
if p == 0:
    os.environ["HOME"] = ev; os.chdir(ev); os.execvp(k[0], k)
o = b""; n = 0
try:
    while True:
        o += os.read(f, 1000)
        while n < len(re.findall(rb"passphrase[^\n]*: ", o)):
            os.write(f, parola.encode() + b"\n"); n += 1
except OSError: pass
sys.stdout.write(o.decode(errors="replace"))
sys.exit(os.waitstatus_to_exitcode(os.waitpid(p, 0)[1]))
PY
  ev() { local h=$1 pr=$2; shift 2; timeout 60 python ~/ucbirim.py "$h" "$pr" bash ~/$S yedek "$@" > ~/c.txt 2>&1; r=$?; echo "--- $h $*: $r"; cat ~/c.txt; return $r; }
  sayi() { git -C $U rev-list --count main; }
  A=~/a B=~/b; mkdir -p $A/ortak $A/.config/padros $A/.ssh $B/notlar $B/.config/padros
  ln -s ortak $A/notlar; echo "gizli satır GIZLIMETIN" > "$A/ortak/çok özel.md"; echo Ayşe > $A/.config/padros/isim; echo OZELANAHTAR > $A/.ssh/id
  ev $B x al; bekle "yedek yokken al durur" grep -q "yedek bulunamadı" c.txt
  ev $A "doğru parola 1" gonder; bekle "ilk yedek gider" test $? = 0
  bekle "depoda yalnız şifreli iki dosya" test "$(git -C $U ls-tree --name-only main | tr '\n' ' ')" = "anahtar.age yedek.age "
  { git -C $U cat-file --batch-all-objects --batch; git -C $U log --all; } > ham.txt
  bekle "depoda düz metin yok" bash -c '[ -s ham.txt ] && ! grep -aqE "GIZLIMETIN|AGE-SECRET|Ayşe|özel" ham.txt'
  bekle "gizli anahtar telefonda düz durmaz" bash -c '! grep -rqa AGE-SECRET ~/a'
  ev $A x gonder; bekle "değişmeyen yedek yeniden gitmez" test $? = 0 -a "$(sayi)" = 1
  echo ikinci > $A/ortak/iki.md; ev $A x gonder; bekle "ikinci yedek gitti" test $? = 0 -a "$(sayi)" = 2
  bekle "ikinci yedek parola sormaz" bash -c '! grep -q passphrase c.txt'
  echo Başka > $B/.config/padros/isim; echo benim > $B/notlar/iki.md; echo yerel > $B/notlar/uc.md
  ev $B x gonder; bekle "görülmemiş yedeğin üstüne yazmaz" test $? != 0 -a "$(sayi)" = 2
  ev $B "yanlış" al; bekle "yanlış parola açmaz, dosyaya dokunmaz" test $? != 0 -a "$(cat $B/notlar/iki.md)" = benim
  ev $B "doğru parola 1" al; bekle "öbür telefonda açılır" test $? = 0
  bekle "notlar geldi" grep -q GIZLIMETIN "$B/notlar/çok özel.md"
  bekle "isim geldi" test "$(cat $B/.config/padros/isim)" = Ayşe
  bekle "farklı not kenara kondu" test "$(cat $B/yedek-oncesi-*/notlar/iki.md)" = benim
  bekle "yalnız burada olan not durur" test "$(cat $B/notlar/uc.md)" = yerel
  bekle "ssh anahtarı yedeğe girmez" test ! -e $B/.ssh
  ev $B x gonder; bekle "sonra öbür telefon da gönderir" test $? = 0 -a "$(sayi)" = 3
  echo dört > $A/ortak/dort.md
  ev $A x gonder; bekle "ilk telefon habersiz ezmez" test $? != 0 -a "$(sayi)" = 3
  ev $A "doğru parola 1" al; bekle "ilk telefon yenisini alır" test $? = 0 -a "$(cat $A/ortak/uc.md)" = yerel
  bekle "bağlantı klasör bağlantı kalır" test -L $A/notlar -a "$(cat $A/ortak/dort.md)" = dört
  printf '#!%s\nexit 1\n' $PREFIX/bin/bash > $U/hooks/pre-receive; chmod 755 $U/hooks/pre-receive
  ev $A x gonder; bekle "gönderilemeyen yedek söylenir" test $? != 0 -a "$(sayi)" = 3
  rm $U/hooks/pre-receive
  ev $A x gonder; bekle "sonraki deneme gider" test $? = 0 -a "$(sayi)" = 4
  echo PUBLIC > ~/gorunur; echo beş > $A/ortak/bes.md
  ev $A x gonder; bekle "herkese açık depoya göndermez" test $? != 0 -a "$(sayi)" = 4
  ;;
masaustu) # dıştaki tmux telefon ekranının yerini tutar: 45x34, gerçek tuş ve dokunma
  apt-get update -qq; apt-get -y -qq -o Dpkg::Options::=--force-confnew full-upgrade; apt-get install -y -qq tmux fish fzf neovim gawk
  mkdir -p .config/padros .config/fish/conf.d Projects/"a'b c" Projects/KatharsisOS notlar .local/bin
  source <(sed '$d' termux-padros.sh)
  fish_ayari; masaustu_ayari; echo Padros > .config/padros/isim
  # izle'nin kendi sınaması paket deposunda; burada menüden açılması yeter.
  printf '#!%s\necho SÜREÇ; read -rsn1\n' $PREFIX/bin/bash > .local/bin/izle; chmod 755 .local/bin/izle
  echo "# not" > notlar/2026-12-31.md
  export LANG=en_US.UTF-8 TERM=xterm-256color
  D="tmux -L dis"
  $D -f /dev/null new -d -s d -x 45 -y 34 "bash --norc"
  $D set -g status off; $D set -ga terminal-overrides ",*:RGB"; $D set -g mouse off; $D set -g escape-time 0
  ac() { $D respawn-pane -k -t d "env -u TMUX -u TMUX_PANE TERM=tmux-256color fish -l; echo KAPANDI; sleep 100"; }
  P="tmux -L padros"
  b() { local ad=$1; shift; if "$@"; then echo "ok   $ad"; else echo "HATA $ad"; $D capture-pane -t d -p; exit 1; fi; }
  icinde() { $D capture-pane -t d -p | grep -qF -- "$1"; }
  bekle_icin() { for i in $(seq 40); do icinde "$1" && return 0; sleep 0.1; done; return 1; }
  alan() { $P display -p '#{session_windows}:#{window_index}:#{window_panes}'; }
  esit() { for i in $(seq 25); do [ "$(eval "$1")" = "$2" ] && return 0; sleep 0.1; done; echo "  gelen: $(eval "$1")"; return 1; }
  dokun() { $D send-keys -t d -l $'\e[<0;'"$1;$2"'M'; $D send-keys -t d -l $'\e[<0;'"$1;$2"'m'; }

  ac; b "açılınca masaüstü gelir" bekle_icin " P "; b "ilk alanda selam var" bekle_icin "komutlar: padros"; sleep 0.5
  b "tek alan" esit alan 1:1:1
  $D send-keys -t d M-2; b "Alt+2 yeni alan açar" esit alan 2:2:1; sleep 0.6; b "yeni alanda selam yok" bash -c '! tmux -L dis capture-pane -t d -p | grep -q "komutlar: padros"'
  $D send-keys -t d M-1; b "Alt+1 döner" esit alan 2:1:1
  $D send-keys -t d M-Enter; b "Alt+Enter böler" esit alan 2:1:2; sleep 0.5
  $D send-keys -t d M-m; b "Alt+m menüyü açar" bekle_icin "Neovim"; sleep 0.3
  $D send-keys -t d -l "izle"; sleep 0.4; $D send-keys -t d Enter
  b "menüden izle yeni alanda" bekle_icin "SÜREÇ"; b "üç alan" esit alan 3:3:1; sleep 2
  $D send-keys -t d q; sleep 0.7; b "izle kapanınca kabuk kalır" esit "$P display -p '#{pane_current_command}'" fish
  $D send-keys -t d M-m; bekle_icin Neovim; $D send-keys -t d -l "a'b"; sleep 0.4; $D send-keys -t d Enter
  b "tırnaklı proje klasörü açılır" esit "$P display -p '#{pane_current_path}'" "$HOME/Projects/a'b c"
  $D send-keys -t d M-m; bekle_icin Neovim; $D send-keys -t d -l "paylas"; sleep 0.4; $D send-keys -t d Enter
  b "parametreli komut satıra yazılır" bekle_icin "❯ paylas"
  n=$(alan); dokun 3 34; b "P'ye dokununca menü" bekle_icin "Neovim"; $D send-keys -t d Escape; sleep 0.7
  b "vazgeçince alan değişmez" esit alan "$n"
  son_satir=$($D capture-pane -t d -p | tail -1); x=$(( $(printf '%s' "${son_satir%%+*}" | wc -m) + 1 ))
  dokun $x 34; b "+ dokununca yeni alan" esit alan 5:5:1; sleep 0.5; $D send-keys -t d M-6; sleep 0.6
  b "altı alan çubuğa sığar" bash -c 'tmux -L dis capture-pane -t d -p | tail -1 | grep -qE "P +1 +2 +3 +4 +5 +6 fish +\+.*:"'; $P kill-window -t :6
  dokun 9 34; b "sayıya dokununca o alan" esit "$P display -p '#{window_index}'" 1
  $D send-keys -t d M-Escape; b "Alt+Esc bölmeyi kapatır" esit alan 5:1:1
  $D split-window -t d -h -d "env -u TMUX -u TMUX_PANE fish -l"; sleep 1.5; b "ikinci oturum düz açılır" esit "$P list-clients | wc -l" 1; $D kill-pane -t d.1 2>/dev/null
  $D send-keys -t d C-Space; sleep 0.1; $D send-keys -t d d; b "ayrılınca düz fish" bekle_icin "❯"; b "oturum sürüyor" $P has-session -t padros
  ac; b "yeniden açınca kaldığı yerden" esit alan 5:1:1; sleep 0.5
  $P kill-session -t padros; b "alanlar bitince Termux da kapanır" bekle_icin KAPANDI
  touch .config/padros/masaustu-kapali; ac; b "kapalıyken düz fish" bekle_icin "komutlar: padros"; b "tmux açılmadı" bash -c '! tmux -L padros has-session 2>/dev/null'
  $D send-keys -t d -l "menu"; $D send-keys -t d Enter; b "düz fish'te de menü" bekle_icin "Neovim"; $D send-keys -t d -l "KatharsisOS"; sleep 0.4; $D send-keys -t d Enter; sleep 0.4
  $D send-keys -t d -l "echo [(basename \$PWD)]"; $D send-keys -t d Enter; b "menüden projeye geçer" bekle_icin "[KatharsisOS]"
  rm .config/padros/masaustu-kapali; printf '#!%s\nexit 1\n' $PREFIX/bin/bash > k; mkdir -p .local/bin; mv k .local/bin/tmux; chmod 755 .local/bin/tmux
  ac; b "tmux bozuksa düz fish sürer" bekle_icin "komutlar: padros"
  ;;
esac
