#!/bin/bash
# Gerçek Termux imajında sınama. ./sina.sh [durum...]  Durumlar ayrı konteynerlerde aynı anda çalışır.
if [ "${1-}" != ic ]; then
  cd "$(dirname "$0")"; m=$(uname -m); yetki=(); [ $m = aarch64 ] && yetki=(--privileged)
  [ $# -gt 0 ] || set -- temiz ayna yarim kopuk debsiz yedek beyin masaustu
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
eksiksiz_dilsiz() { ! eksikler | grep -vxE 'gez|rustc|cargo|ruby|python|paylas|izle|ajan-zeka' | grep .; }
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
# Büyük Linux indirmesini yalnız temiz kurulumda yap.
[ "$2" = temiz ] || export PADROS_CLAUDE_YOK=1
case $2 in
temiz) # yükseltilmemiş, eski paketli, dosya izinleri sıkı Termux
  umask 077
  echo 'eski=1' > .termux/termux.properties 2>/dev/null || { mkdir -p .termux; echo 'eski=1' > .termux/termux.properties; }
  bash termux-padros.sh
  bekle "her komut çalışır" eksiksiz
  bekle "Yazi yerel" dosya --version
  bekle "Android açıcı" grep -q 'termux-open --chooser %h' ~/.config/padros/yazi/keymap.toml
  bekle "arşiv" 7z a deneme.zip termux-padros.sh
  bekle "arşiv doğrulama" 7z t deneme.zip
  bekle "görsel önizleme" chafa --version
  bekle "doktor" test -x "$PREFIX/bin/doktor"
  (
    source <(sed '$d' termux-padros.sh)
    KOMUTLAR=(dosya yazi doktor fish)
    doktor || exit 1
    echo if > .config/fish/conf.d/padros.fish
    doktor && exit 1
    grep -qx if .config/fish/conf.d/padros.fish || exit 1
    doktor onar && grep -qx if .config/fish/conf.d/padros.fish.*.bak
  ) || exit 1
  echo "ok   doktor bozuk ayarı buldu, yedekledi ve onardı"
  bekle "OpenCode açılır" opencode --version
  bekle "Claude kendiliğinden gelmez" test ! -e ~/.local/bin/claude
  bekle "Claude istenince kurulur" bash termux-padros.sh claude
  mkdir -p "örnek proje"
  (cd "örnek proje" && bekle "Claude Code açılır" ~/.local/bin/claude --version) || exit 1
  alp() { proot-distro login padros-claude -- sh -c "$1"; }
  alp 'cd /root/.local/bin && mv claude claude.asil && printf "#!/bin/sh\necho \"[\${ANDROID_ROOT-yok}] \$*\"\n" > claude && chmod 755 claude'
  ANDROID_ROOT=/system ~/.local/bin/claude "a'b c" > cr.txt 2>&1; cat cr.txt; alp 'cd /root/.local/bin && mv -f claude.asil claude'
  bekle "Claude ANDROID_ROOT görmez" grep -qF "[yok] a'b c" cr.txt
  git init -q "örnek proje"; bekle "Claude ortamı Termux deposunu okur" proot-distro login padros-claude --work-dir "$HOME/örnek proje" -- git status
  bekle "Claude Code tekrar kurulum" bash termux-padros.sh claude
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
  bekle "geri: dosya ve doktor gitti" test ! -e "$PREFIX/bin/dosya" -a ! -e "$PREFIX/bin/doktor"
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
beyin) # asya: yerel uzak depo, taklit gh ve opencode; git gerçek
  apt-get update -qq; apt-get -y -qq -o Dpkg::Options::=--force-confnew full-upgrade; apt-get install -y -qq git python
  mkdir -p .termux ~/k; cp termux-padros.sh $S; U=~/uzak.git; git init -q --bare -b main $U
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*'
  pc() { git -C ~/pc -c user.name=pc -c user.email=pc@x "$@"; }
  git clone -q $U ~/pc 2>/dev/null; echo bir > ~/pc/not.md; pc add -A; pc commit -qm bir; pc push -q origin HEAD:main
  printf '#!%s\ncase "$1 $2" in "auth status") ;; "api user") echo "ben 7" ;; "repo clone") echo "$3" > ~/klonlanan; git clone -q ~/uzak.git "$4" ;; *) exit 1 ;; esac\n' $PREFIX/bin/bash > ~/k/gh
  printf '#!%s\nif [ "$1" = auth ]; then cat ~/hesap; exit; fi\n{ pwd; printf "%%s\\n" "$@"; } > ~/oc.txt; echo "$OPENCODE_CONFIG_CONTENT" > ~/oc.json\n' $PREFIX/bin/bash > ~/k/opencode
  echo "No authenticated integrations" > ~/hesap
  chmod 755 ~/k/*; export PATH=~/k:$PATH; a() { bash ~/$S asya "$@" > ~/c.txt 2>&1 </dev/null; r=$?; echo "--- asya $*: $r"; cat ~/c.txt; return $r; }
  T=~/Projects/Beyin
  a; bekle "yol yokken durur, söyler" grep -q "asya yol" c.txt
  python - <<'P'
import os, pty
p, f = pty.fork()
if p == 0: os.execvp("bash", ["bash", ".termux/termux-padros.sh", "asya", "yol"])
o = b""
while "❯".encode() not in o: o += os.read(f, 1000)
os.write(f, b"  ben/Beyin \n")
try:
    while True: o += os.read(f, 1000)
except OSError: pass
P
  bekle "yol sorulur ve kaydedilir" test "$(cat .config/padros/beyin)" = ben/Beyin
  a turna ne durumda; bekle "depo iner, opencode içinde açılır" test "$(sed -n 1p oc.txt)" = "$T" -a "$(cat klonlanan)" = ben/Beyin
  bekle "soru tek parça gider" test "$(sed -n 2,4p oc.txt | tr "\n" "|")" = "--standalone|--prompt|turna ne durumda|"
  ayar() { python -c "import json; a=json.load(open('oc.json')); print($1)"; }
  bekle "hesapsızken eğitmeyen model" test "$(ayar 'a["model"]')" = opencode/muse-ember-1.1-free; bekle "hesapsızken söyler" grep -q "Hesap bağlı değil" c.txt
  bekle "yönerge dosyası var" test -s "$(ayar 'a["instructions"][0]')"; bekle "push yasak" test "$(ayar 'a["permissions"][-1]["effect"]')" = deny
  echo "openai" > hesap; a; bekle "hesap varsa modele karışmaz" test "$(ayar '"model" in a')" = False
  a -c; bekle "opencode seçenekleri geçer" test "$(sed -n 3p oc.txt)" = -c
  echo iki > ~/pc/iki.md; pc add -A; pc commit -qm iki; pc push -q origin HEAD:main
  a; bekle "açılışta çeker" test -e $T/iki.md; bekle "açılış göndermez" test "$(git -C $U rev-list --count main)" = 2
  a push; bekle "değişiklik yokken göndermez" grep -q "değişiklik yok" c.txt
  echo telefon > $T/tel.md; a push; bekle "telefondaki not gider" test "$(git -C $U show main:tel.md)" = telefon
  bekle "yazan GitHub hesabı" test "$(git -C $U log -1 --format='%an %ae' main)" = "ben 7+ben@users.noreply.github.com"
  pc pull -q origin main; echo pc > ~/pc/pc.md; pc add -A; pc commit -qm pc; pc push -q origin HEAD:main
  echo telefon2 > $T/tel2.md; a push; bekle "ayrı değişiklikler birleşir" test "$(git -C $U show main:tel2.md main:pc.md | tr '\n' ' ')" = "telefon2 pc "
  pc pull -q origin main; echo pc-hali > ~/pc/not.md; pc commit -qam c; pc push -q origin HEAD:main; echo tel-hali > $T/not.md
  a; bekle "gönderilmemiş notun üstüne yazmaz" test "$(cat $T/not.md)" = tel-hali; bekle "yine de açılır" test "$(sed -n 1p oc.txt)" = "$T"
  a push; bekle "çatışma gönderilmez" test $? != 0 -a "$(git -C $U show main:not.md)" = pc-hali
  bekle "çatışmada iki taraf da durur" test "$(cat $T/not.md)" = tel-hali -a ! -e $T/.git/MERGE_HEAD; bekle "çatışan dosya söylenir" grep -q not.md c.txt
  git -C $T -c user.name=x -c user.email=x@x merge -q -X ours --no-edit '@{u}'; a push; bekle "çözülünce gider" test "$(git -C $U show main:not.md)" = tel-hali
  mv $U ~/yok.git; a; bekle "internetsiz de açılır" grep -q "son hâli" c.txt; echo cevrimdisi > $T/c.md; a push; bekle "internetsiz push kaybetmez" test $? != 0 -a -e $T/c.md
  mv ~/yok.git $U; a push; bekle "sonra gider" test "$(git -C $U show main:c.md)" = cevrimdisi
  mkdir -p ~/"düz klasör"; a yol '~/düz klasör'; a; bekle "git olmayan klasör de açılır" test "$(sed -n 1p oc.txt)" = ~/"düz klasör"
  a push; bekle "orada push durur" test $? != 0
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
  apt-get update -qq; apt-get -y -qq -o Dpkg::Options::=--force-confnew full-upgrade; apt-get install -y -qq tmux fish fzf neovim gawk procps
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
  b "altı alan çubuğa sığar" bash -c 'tmux -L dis capture-pane -t d -p | tail -1 | grep -qE "P +1 +2 +3 +4 +5 +6 +\+.*:"'; $P kill-window -t :6
  dokun 9 34; b "sayıya dokununca o alan" esit "$P display -p '#{window_index}'" 1
  $D send-keys -t d M-Escape; b "Alt+Esc bölmeyi kapatır" esit alan 5:1:1
  $D split-window -t d -h -d "env -u TMUX -u TMUX_PANE fish -l"; sleep 1.5; b "ikinci oturum düz açılır" esit "$P list-clients | wc -l" 1; $D kill-pane -t d.1 2>/dev/null
  $D send-keys -t d C-Space; sleep 0.1; $D send-keys -t d d; b "ayrılınca düz fish" bekle_icin "❯"; b "oturum sürüyor" $P has-session -t padros
  ac; b "yeniden açınca kaldığı yerden" esit alan 5:1:1; sleep 0.5
  # Alan menüsü: açık alanın sayısına dokununca
  $P select-window -t :2; sleep 0.5; dokun 12 34; b "açık alana dokununca menüsü" bekle_icin "Yeniden adlandır"; cek 6-alan
  $D send-keys -t d a; b "ad sorulur" bekle_icin "Yeni ad:"; $D send-keys -t d C-u; $D send-keys -t d -l "kazı'1"; $D send-keys -t d Enter
  b "alan yeniden adlandırılır" esit "$P display -p '#W'" "kazı'1"
  dokun 12 34; bekle_icin "Yeniden adlandır"; $D send-keys -t d l; b "alan sağa taşınır" esit "$P display -p -t :3 '#W'" "kazı'1"
  sleep 0.5; n=$($P display -p '#{session_windows}'); son_satir=$($D capture-pane -t d -p | tail -1); x=$(( $(printf '%s' "${son_satir%%+*}" | wc -m) + 1 )); dokun $x 34; dokun $x 34
  b "hızlı iki dokunuş iki alan" esit "$P display -p '#{session_windows}'" $((n + 2)); $P kill-window; $P kill-window; $P select-window -t :3; sleep 0.5
  # Açılır terminal
  n=$(alan); $D send-keys -t d M-t; b "Alt+t açılır terminal" bekle_icin "Açılır"; sleep 0.8; $D send-keys -t d -l "set -g gizli 42"; $D send-keys -t d Enter; sleep 0.3; cek 7-acilir
  $D send-keys -t d M-t; sleep 0.5; b "aynı tuş gizler" bash -c '! tmux -L dis capture-pane -t d -p | grep -q "Açılır"'
  $D send-keys -t d M-t; bekle_icin "Açılır"; sleep 0.4; $D send-keys -t d -l 'echo "<$gizli>"'; $D send-keys -t d Enter; b "içindeki iş sürer" bekle_icin "<42>"; $D send-keys -t d M-t; sleep 0.4
  $D send-keys -t d M-t; bekle_icin "Açılır"; $D send-keys -t d M-m; b "açılırda menü" bekle_icin "Neovim"; $D send-keys -t d -l "KatharsisOS"; sleep 0.4; $D send-keys -t d Enter
  b "açılırdan seçilen masaüstünde açılır" esit "$P display -p -t =padros: '#{session_windows} #{b:pane_current_path}'" "$((${n%%:*} + 1)) KatharsisOS"; $P detach-client -s =acilir 2>/dev/null; sleep 0.4; $P kill-window -t =padros:
  b "alanlar etkilenmez" esit "$P display -p -t =padros: '#{session_windows}'" "${n%%:*}"
  # Akıllı çubuk: Termux:API ve ae taklit edilir
  cat > .local/bin/api <<X
#!$PREFIX/bin/bash
case \${0##*/} in
  termux-battery-status) printf '{\n  "percentage": 12,\n  "status": "DISCHARGING"\n}\n' ;;
  termux-volume) [ \$# = 2 ] && { echo "ses \$2" >> ~/api.txt; exit; }; printf '[\n {\n  "stream": "call",\n  "volume": 1,\n  "max_volume": 5\n },\n {\n  "stream": "music",\n  "volume": 6,\n  "max_volume": 15\n }\n]\n' ;;
  ae) [ "\$1" = -Quq ] && printf 'a\nb\nc\n'; echo "ae \$1" >> ~/api.txt ;;
  *) echo "\${0##*/} \$*" >> ~/api.txt ;;
esac
X
  chmod 755 .local/bin/api; for k in termux-battery-status termux-volume termux-torch termux-brightness ae; do ln -sf api .local/bin/$k; done
  rm -rf .cache/padros; mkdir -p .cache/padros; echo $(( $(date +%s) + 600 )) > .cache/padros/odak
  c=$(PATH=~/.local/bin:$PATH bash .config/padros/masa.sh cubuk; PATH=~/.local/bin:$PATH bash .config/padros/masa.sh guncelleme)
  b "çubukta düşük pil" grep -q '12#' <<<"$c"; b "çubukta odak" grep -q '10dk' <<<"$c"; b "çubukta güncelleme" grep -q '3 ' <<<"$c"
  $P refresh-client -S; b "çubuk ekranda" bekle_icin "10dk"; b "altı alan bilgilerle de sığar" bash -c 'n=$(tmux -L padros display -p -t =padros: "#{session_windows}"); for i in $(seq $n 5); do tmux -L padros new-window -t =padros:; done; sleep 1; tmux -L padros refresh-client -S; sleep 1; tmux -L dis capture-pane -t d -p | tail -1 | grep -E "P +1 .* 6 .*\+.*10dk.*:"'; while [ $($P display -p -t =padros: "#{session_windows}") -gt 5 ]; do $P kill-window -t =padros:; done; cek 8-cubuk
  PATH=~/.local/bin:$PATH bash .config/padros/masa.sh guncelleme >/dev/null; b "liste günde bir yenilenir" test "$(grep -c 'ae -Sy' api.txt)" = 1
  # Yanıt vermeyen Termux:API çubuğu kilitlemez
  mkdir -p y; printf '#!%s\nsleep 300\n' $PREFIX/bin/bash > y/termux-battery-status; chmod 755 y/termux-battery-status; rm .cache/padros/pil
  SECONDS=0; PATH=~/y:~/.local/bin:$PATH bash .config/padros/masa.sh cubuk >/dev/null; PATH=~/y:~/.local/bin:$PATH bash .config/padros/masa.sh cubuk >/dev/null; b "cevapsız pil bir kez beklenir" test $SECONDS -lt 10
  # Hızlı ayarlar
  $D send-keys -t d M-s; b "Alt+s hızlı ayarlar" bekle_icin "Parlaklık"; sleep 0.4; cek 9-ayar
  $D send-keys -t d Enter; b "fener açılır" esit "grep -c 'termux-torch on' api.txt" 1
  $D send-keys -t d Down; $D send-keys -t d Right; b "ses artar" esit "tail -1 api.txt" "ses 7"
  st=$($D capture-pane -t d -p | grep -n Parlaklık | cut -d: -f1); dokun 30 $st; b "parlaklığa dokununca artar" esit "tail -1 api.txt" "termux-brightness 153"
  $D send-keys -t d q; sleep 0.5; b "q paneli kapatır" bash -c '! tmux -L dis capture-pane -t d -p | grep -q Parlaklık'
  sut=$($D capture-pane -t d -p | tail -1 | wc -m); dokun $((sut - 4)) 34; b "saate dokununca hızlı ayarlar" bekle_icin "Parlaklık"
  st=$($D capture-pane -t d -p | grep -n Durum | cut -d: -f1); n=$($P display -p '#{session_windows}'); dokun 12 $st; b "panelden komut yeni alanda" esit "$P display -p '#{session_windows}'" $((n + 1)); sleep 0.5
  # Düzen: tmux öldürülür, Termux yeniden açılır
  $P kill-window; $P new-window -c "$HOME/Projects/a'b c"; $P split-window -h -c "$HOME/notlar"; $P split-window -v -c "$HOME"; sleep 0.8
  $D send-keys -t d -l "nvim 'notlar/iki \$tek.md'"; $D send-keys -t d Enter; b "nvim açık" esit "$P display -p '#{pane_current_command}'" nvim; sleep 0.5
  cizelge() { $P list-panes -s -t =padros: -F '#{window_index}.#{pane_index} #{window_active}#{pane_active} #{pane_width}x#{pane_height} #{pane_current_path}'; $P list-windows -t =padros: -F '#{window_index} #{?automatic-rename,,#W}'; }
  bash -c 'TMUX=$('"$P"' display -p "#{socket_path},#{pid},0") bash .config/padros/masa.sh kaydet'; once=$(cizelge); cat .config/padros/duzen
  b "nvim dosyasıyla kaydedildi" grep -qF "knvim 'notlar/iki \$tek.md'" .config/padros/duzen
  $D respawn-pane -k -t d "sleep 100"; kill -9 $($P display -p '#{pid}'); sleep 1; b "tmux öldü" bash -c '! tmux -L padros has-session 2>/dev/null'
  ac; bekle_icin " P "; sleep 2.5; b "alanlar, bölmeler, klasörler ve adlar geri gelir" test "$(cizelge)" = "$once"; cek 10-geri
  b "nvim aynı dosyayla geri gelir" pgrep -f 'nvim.*notlar/iki [$]tek.md'; b "komut ortamda kalmaz" bash -c '! tmux -L padros show-environment -t =padros | grep -q ^PADROS_KOS='
  kill -9 $($P display -p '#{pid}'); sleep 3; b "açıkken ölürse kendi geri gelir" esit "$P display -p '#{session_windows}'" "$(grep -c '^[0-9]* *[^.]*$' <<<"$($P list-windows -t =padros: -F '#{window_index}')")"; b "yine aynı düzen" esit cizelge "$once"
  echo bozuk > .config/padros/duzen; $D respawn-pane -k -t d "sleep 100"; $P kill-server; sleep 0.5; echo bozuk > .config/padros/duzen
  ac; b "bozuk düzende boş masaüstü" esit alan 1:1:1; b "bozuk dosya kenarda" test -e .config/padros/duzen.bozuk; sleep 0.5
  $D send-keys -t d M-t; bekle_icin "Açılır"; sleep 0.5; $D send-keys -t d M-t; sleep 0.4
  $P kill-session -t =padros; b "alanlar bitince Termux da kapanır" bekle_icin KAPANDI
  b "kapatılan düzen geri gelmez" test ! -e .config/padros/duzen; b "arkada tmux kalmaz" bash -c '! tmux -L padros list-sessions 2>/dev/null'
  touch .config/padros/masaustu-kapali; ac; b "kapalıyken düz fish" bekle_icin "komutlar: padros"; b "tmux açılmadı" bash -c '! tmux -L padros has-session 2>/dev/null'
  $D send-keys -t d -l "menu"; $D send-keys -t d Enter; b "düz fish'te de menü" bekle_icin "Neovim"; $D send-keys -t d -l "KatharsisOS"; sleep 0.4; $D send-keys -t d Enter; sleep 0.4
  $D send-keys -t d -l "echo [(basename \$PWD)]"; $D send-keys -t d Enter; b "menüden projeye geçer" bekle_icin "[KatharsisOS]"
  rm .config/padros/masaustu-kapali; printf '#!%s\nexit 1\n' $PREFIX/bin/bash > k; mkdir -p .local/bin; mv k .local/bin/tmux; chmod 755 .local/bin/tmux
  ac; b "tmux bozuksa düz fish sürer" bekle_icin "komutlar: padros"
  ;;
esac
