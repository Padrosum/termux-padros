# termux-padros

Tek dosyalık Termux kurulumu: Luna renkleri, fish, ay evreli açılış ve kısa komutlar.

![Açılış ekranı](acilis.png)

## Kurulum

Termux içinde:

```sh
curl -fLO https://raw.githubusercontent.com/Padrosum/termux-padros/main/termux-padros.sh
bash termux-padros.sh
```

Sonra Termux'u kapatıp aç. Script önce yarım kalmış kurulumu, bozuk paket aynasını ve eski paketleri düzeltir.
Bir adım takılırsa ötekiler sürer, sonda neyin eksik kaldığı yazılır. Tekrar çalıştırmak güvenlidir.

Bir şey eksikse:

```sh
bash ~/.termux/termux-padros.sh durum      # ne eksik, neden
bash ~/.termux/termux-padros.sh guncelle   # eksikleri tamamla
```

İlk kurulumdan önceki ayarlara dönmek için:

```sh
bash ~/.termux/termux-padros.sh geri
```

`geri` paketleri kaldırmaz. Rust, Ruby ve Python'u istemiyorsan kurarken `PADROS_DILSIZ=1` ver.
Her değişiklik Termux'un ARM Docker ortamında `sina.sh` ile sınanır: temiz kurulum, bozuk ayna, yarım kalmış kurulum, internetsiz başlangıç.

## Ne değiştirir

- `~/.termux` içinde renkler, font (JetBrainsMono Nerd Font), tuş sırası ve kısayollar
- `~/.config/fish/conf.d/padros.fish` ve varsayılan kabuk (fish)
- `~/.local/bin/gez` olarak Hilal tarayıcısı
- Rust, Ruby ve Python (ilk kurulumun tamamı yaklaşık 300 MB indirir, 1,6 GB yer kaplar)
- `ae` paketi ve `~/.config/ae/ayar` (paket deposunun adresi)
- `$PREFIX/bin/guncelle` komutu
- Neovim ve [mehtap](https://github.com/Padrosum/aether-paketler/tree/main/mehtap) teması; varsayılan düzenleyici `nvim` olur. Tema bir kez açılır, `mehtap kapat` dersen `guncelle` onu yeniden açmaz
- Tor: `gez` siteleri onun üstünden açar
- Kurulu bütün Termux paketlerini son sürüme yükseltir
- `~/.hushlogin` ile "Welcome to Termux" yazısını kapatır
- Eski dosyaları önce `~/.padros-yedek` altına yedekler

## Komutlar

![padros komutunun paneli](komutlar.png)

| Komut | İş |
|---|---|
| `padros` | Komut listesi |
| `p [ad]` | `~/Projects` içinde projeye atlar |
| `cek [ad]` | GitHub depolarından birini seçip indirir |
| `yaz [metin]` | `~/notlar` içine hızlı not |
| `odak [dk]` | Odak sayacı (bildirim için Termux:API uygulaması gerekir) |
| `gez [adres ya da arama]` | [Hilal](https://github.com/Padrosum/hilal) okuma tarayıcısı (arm64). Tor üstünden açar; `gez --torsuz` bir kez, `gez --tor kapat` kalıcı kapatır |
| `paylas <dosya>` | Dosya ya da klasörü aynı Wi-Fi'daki cihazlara QR kodla açar |
| `vpn` | WireGuard uygulamasını açar |
| `indir <paket>` | Paket kurar |
| `indir <link>` | Dosyayı telefonun Download klasörüne indirir (depolama izni yoksa ev klasörüne) |
| `ae [ad]` | [ae](https://github.com/Padrosum/aether-paketler): yay benzeri paket yardımcısı, kendi paketlerimiz dahil |
| `guncelle` | Script'i, Termux paketlerini ve kendi paketlerimizi yeniler, eksikleri tamamlar |
| `isim [ad]` | Selamdaki adı değiştirir |
| `durum` | Ne kurulu, ne eksik, neden |
| `fastfetch` | Cihaz, sistem, işlemci, bellek, depolama, paket sayısı, kabuk, açık kalma süresi |

## Kendine göre

Kurulum adını sorar, selamda onu kullanır. Ad yalnız telefonda (`~/.config/padros/isim`) durur; `isim Yeni Ad` ile değişir. `guncelle` yeni sürüm bulunca script'teki değişikliklerinin üzerine yazar; kalıcı eklerini `~/.config/fish/config.fish` içine koy. Açılışta özel gün mesajı için `~/.config/ozel-gunler` dosyasına satır ekle:

```
01-01 Mutlu yıllar!
```

## Lisans

GPL-3.0-or-later. Ayrıntı: [LICENSE](LICENSE). JetBrainsMono Nerd Font ayrıca indirilir ve kendi lisansına tabidir.
