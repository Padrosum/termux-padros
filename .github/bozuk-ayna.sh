# Seçili tek ayna açılıyor ama paket listesi yanlış boyutta. Eski script ae kurmadan durur, yenisi tamamlar.
set -e
L=$PREFIX/var/lib/apt/lists A=$(dpkg --print-architecture)
w=$(mktemp -d); mkdir -p "$w/dists/stable/main/binary-$A"
cp "$(ls "$L"/*InRelease | head -1)" "$w/dists/stable/InRelease"; cp "$w/dists/stable/InRelease" "$w/dists/stable/Release"
for u in "" .gz .bz2 .xz; do echo bozuk > "$w/dists/stable/main/binary-$A/Packages$u"; done
cd "$w"; python -m http.server 8099 >/dev/null 2>&1 & s=$!
trap 'kill $s' EXIT
sleep 1; cd ~
boz() {
  apt-get remove -y ae >/dev/null; rm -f "$L"/*Packages* "$L"/*InRelease
  rm -rf $PREFIX/etc/termux/chosen_mirrors
  printf 'WEIGHT=1\nMAIN="http://127.0.0.1:8099"\n' > $PREFIX/etc/termux/chosen_mirrors
  echo "deb http://127.0.0.1:8099 stable main" > $PREFIX/etc/apt/sources.list
}
boz
curl -fsSLo eski.sh https://raw.githubusercontent.com/Padrosum/termux-padros/ca60f7a/termux-padros.sh
echo "eski script:"; r=0; bash eski.sh > c.txt 2>&1 || r=$?; grep -m2 "unexpected size" c.txt; echo "kod $r"
[ $r != 0 ]; ! command -v ae
boz
echo "yeni script:"; bash termux-padros.sh > c.txt 2>&1 || { tail -40 c.txt; exit 1; }
grep '•\|!' c.txt; ae -V
rm -rf $PREFIX/etc/termux/chosen_mirrors
apt-get remove -y ae >/dev/null
echo "guncelle eksik ae'yi tamamlar:"; cp termux-padros.sh ~/.termux/termux-padros.sh
yes "" | fish -ic guncelle > c.txt 2>&1 || true; grep "Eksik: ae" c.txt; ae -V
