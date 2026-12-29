#!/bin/bash
# Gerçek Termux imajında sınama. ./sina.sh [durum...]  Durumlar ayrı konteynerlerde aynı anda çalışır.
if [ "${1-}" != ic ]; then
  cd "$(dirname "$0")"; m=$(uname -m); yetki=(); [ $m = aarch64 ] && yetki=(--privileged)
  [ $# -gt 0 ] || set -- temiz ayna yarim kopuk debsiz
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
eksiksiz_dilsiz() { ! eksikler | grep -vxE 'gez|rustc|cargo|ruby|python|paylas' | grep .; }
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
  bash $S geri
  bekle "geri: fastfetch ayarı gitti" test ! -e .config/fastfetch/config.jsonc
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
  # Yayındaki değil, sınanan sürüm insin.
  curl() { :; }; mkdir -p ~/k; printf '#!%s\nfor a; do case $a in */termux-padros/main/*) while [ $# -gt 0 ]; do [ "$1" = -o ] && exec cp /depo/termux-padros.sh "$2"; shift; done;; esac; done\nexec %s "$@"\n' $PREFIX/bin/bash $PREFIX/bin/curl > ~/k/curl; chmod 755 ~/k/curl; unset -f curl
  PATH=~/k:$PATH PADROS_DILSIZ=1 guncelle; bekle "guncelle tamamladı" eksiksiz_dilsiz
  bekle "kişisel fastfetch ayarı durur" grep -qx "{ }" .config/fastfetch/config.jsonc
  ;;
esac
