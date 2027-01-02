# Ayrıntılar

Padros Script'in bütün komutları, kısayolları ve değiştirdiği dosyalar. Tanıtım ve kurulum: [README](README.md)

## Kurulum notları

Script önce yarım kalmış kurulumu, bozuk paket aynasını ve eski paketleri düzeltir. Bir adım takılırsa ötekiler sürer, sonda
neyin eksik kaldığı yazılır. Tekrar çalıştırmak güvenlidir.

`geri` paketleri kaldırmaz. Rust, Ruby ve Python'u istemiyorsan kurarken `PADROS_DILSIZ=1` ver.
Her değişiklik Termux'un ARM Docker ortamında `sina.sh` ile sınanır: temiz kurulum, bozuk ayna, yarım kalmış kurulum, internetsiz başlangıç, yedek.
`guncelle` yalnız bu sınamaların hepsinden geçmiş, etiketli sürümü alır ve SHA-256 özetini denetler.

## Ne değiştirir

- `~/.termux` içinde renkler, font (JetBrainsMono Nerd Font), tuş sırası ve kısayollar
- `~/.config/fish/conf.d/padros.fish` ve varsayılan kabuk (fish)
- `hilal` paketi: `gez` tarayıcısı (kendi paket depomuzdan, arm64)
- `ajan` ve `ajan-zeka` paketleri; ikincisi 63 MB'lık Padros Needle modelini getirir (arm64). İstemezsen: `ae -R ajan-zeka`; ama `guncelle` onu yeniden kurar
- Rust, Ruby ve Python (OpenCode ile birlikte ilk kurulum yaklaşık 460 MB indirir, 2 GB yer kaplar)
- OpenCode (Termux paketi, 64 bit). Claude Code isteğe bağlıdır: `bash ~/.termux/termux-padros.sh claude` onu proot-distro ile ayrı bir Alpine ortamına kurar; kuruluysa `guncelle` yeniler, yenilemesin dersen `PADROS_CLAUDE_YOK=1` ver
- `ae` paketi ve `~/.config/ae/ayar` (paket deposunun adresi)
- `$PREFIX/bin/guncelle` komutu
- tmux; ayarı `~/.config/padros/tmux.conf` içinde ayrı durur, kendi `tmux.conf` dosyana dokunulmaz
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
| `menu` | Program, komut, proje ve notlarda arar (Alt+m, tuş sırasındaki ≡ ya da çubuktaki P) |
| `masaustu [ac\|kapat]` | Termux açılınca tmux masaüstünü getirir ya da düz açar |
| `izle` | Sistem izleyici: bellek, depolama, çekirdek hızı, pil, Termux süreçleri |
| `p [ad]` | `~/Projects` içinde projeye atlar |
| `cek [ad]` | GitHub depolarından birini seçip indirir |
| `yaz [metin]` | `~/notlar` içine hızlı not |
| `odak [dk]` | Odak sayacı (bildirim için Termux:API uygulaması gerekir) |
| `gez [adres ya da arama]` | [Hilal](https://github.com/Padrosum/hilal) okuma tarayıcısı (arm64). Tor üstünden açar; `gez --torsuz` bir kez, `gez --tor kapat` kalıcı kapatır |
| `paylas <dosya>` | Dosya ya da klasörü aynı Wi-Fi'daki cihazlara QR kodla açar |
| `ajan [cümle]` | Telefona Türkçe komut: `ajan feneri aç`, `ajan pil kaç kaldı`. Cümleyi telefondaki model çözer; okuyan ve zararsız komutlar hemen, ötekiler onayınla çalışır. Kesme işaretli cümleler için yalnız `ajan-zeka` yaz, o sorsun. `ajan yardım` bütün komutlar. Termux:API uygulaması gerekir |
| `kopru gonder <dosya>` | Dosyayı eşleşmiş bilgisayara gönderir ([kopru](https://github.com/Padrosum/kopru)); kapalıysa sırada bekler. `kopru pano`, `kopru bildir`, `kopru durum`, ilk kez `kopru esles`. Eşleştikten sonra Termux açılınca kendiliğinden çalışır; durdurmak için `kopru kapat` |
| `asya [soru]` | İkinci beynini GitHub’dan çeker, OpenCode’u içinde açar: `asya turna ne durumda`. `asya push` değişiklikleri gönderir, `asya yol` yerini değiştirir |
| `vpn` | WireGuard uygulamasını açar |
| `indir <paket>` | Paket kurar |
| `indir <link>` | Dosyayı telefonun Download klasörüne indirir (depolama izni yoksa ev klasörüne) |
| `ae [ad]` | [ae](https://github.com/Padrosum/aether-paketler): yay benzeri paket yardımcısı, kendi paketlerimiz dahil |
| `guncelle` | Script'i, Termux paketlerini ve kendi paketlerimizi yeniler, eksikleri tamamlar |
| `yedek gonder` | Notları ve ayarları şifreleyip gizli GitHub deposuna gönderir |
| `yedek al` | Son yedeği geri getirir (yeni telefonda da) |
| `isim [ad]` | Selamdaki adı değiştirir |
| `dosya [dizin]` | Termux’un Yazi paketi. `A` Android uygulama seçicisini açar. Bu kısayol için ayrı profil kullanılır, `yazi` kişisel ayarlarınla açılır. Görsel önizleme terminale göre değişir. |
| `doktor` | dpkg ve APT sorunlarını, eksik komutları ve ayarları değişiklik yapmadan denetler. Sorun varsa 1 döner. |
| `doktor onar` | Yarım kurulumları tamamlar, paket listelerini yeniler, bağımlılıkları ve temel paketleri onarır. Padros komutlarını ve Yazi profilini yeniler. Bozuk Fish dosyasını yanına yedekler, varsayılan kabuğu Fish yapar. Kalan eksikler için `guncelle` çalıştır. |
| `durum` | Ne kurulu, ne eksik, neden |
| `fastfetch` | Canlanan Padros logosu (bir tuş geçer); cihaz, Android, işlemci, bellek, depolama, paket sayısı, kabuk, açık kalma süresi |

## Masaüstü

![Masaüstü, menü ve izle](masaustu.png)

![Alan menüsü, açılır terminal ve hızlı ayarlar](masaustu2.png)

Termux açılınca alttaki çubukla tmux masaüstü gelir; uygulamadan çıkıp dönünce kaldığın yerden sürer. Android Termux'u
tamamen kapatırsa alanlar, bölmeler, adlar ve klasörler sonraki açılışta geri kurulur; `nvim`, `hx`, `lazygit`, `htop`,
`izle` ve `yazi` yeniden başlar. Kaydedilmemiş iş ve öteki programlar geri gelmez. Bütün alanları kendin kapatırsan boş
başlar. `masaustu kapat` düz açılışa döndürür.

Çubukta saatin solunda yalnız gerektiğinde bilgi çıkar: `odak` sayacı, şarj ya da %35 altı pil, 5 GB altı boş yer, bekleyen
paket güncellemesi. Pil ve fener, ses, parlaklık için Termux:API uygulaması gerekir.

| Tuş | İş |
|---|---|
| Çubuktaki **P**, **sayı**, **+**, **saat** | Menü, o alan, yeni alan, hızlı ayarlar |
| Açık alanın sayısı ya da Alt+a | Alan menüsü: böl, büyüt, yeniden adlandır, taşı, kapat |
| Alt+t ya da ≡ yukarı kaydırılınca | Açılır terminal; aynı tuş gizler, içindeki iş sürer |
| Alt+s | Hızlı ayarlar: fener, ses, parlaklık, yedek, güncelle, durum |
| Alt+1 … Alt+9 | O alana geçer; yoksa yeni alan açar |
| Alt+m ya da ≡ | Menü |
| Alt+Enter ya da ◫ | Pencereyi böler (◫ yukarı kaydırılınca ya da Alt+Esc kapatır) |
| Ctrl+Boşluk, d | Masaüstünden ayrılır, düz kabuk kalır |

Kendi tmux eklerin `~/.config/padros/tmux-ek.conf` dosyasına.

## İkinci beyin

Notların bir git deposundaysa (Obsidian kasası gibi) `asya` onu telefonda açar. Kurulum **ikinci beyin yolunu** sorar; GitHub deposu
(`ad/depo`) ya da telefondaki bir klasör yazabilirsin. Boş bırakırsan sonra `asya yol` ile ayarlarsın. Depo ilk `asya`da
`~/Projects` altına iner.

- `asya` yalnız çeker, kendiliğinden hiçbir şey göndermez. İnternet yoksa telefondaki son hâli açar.
- `asya push` depodaki bütün değişiklikleri (`.gitignore` dışında) commit'ler, uzaktakiyle birleştirir ve gönderir. Aynı satır iki
  cihazda da değiştiyse durur, iki hâli de korur.
- Yapay zekâ okuduğu notları seçtiğin modelin sağlayıcısına gönderir. Hesap bağlı değilse ve kendi model ayarın yoksa `asya` ücretsiz
  Muse Ember'i açar: yazışma 30 gün saklanır, eğitimde kullanılmaz. Öteki ücretsiz modellerin çoğu veriyi eğitimde kullanabilir
  ([koşullar](https://opencode.ai/docs/zen)).
- `asya` içinde kabuk komutları onay ister, `git push` kapalıdır.

## Yedek

`yedek gonder` notlarını ve ayarlarını telefonda [age](https://age-encryption.org) ile şifreler, GitHub hesabındaki gizli
`termux-yedek` deposuna gönderir; depo yoksa açar, herkese açıksa göndermez. Parola yalnız ilk seferde belirlenir.
**Parolayı unutursan yedek açılmaz.** Yeni telefonda kurulumdan sonra `yedek al` yaz: GitHub girişi ve parola yeter.
Telefondaki farklı dosyalar silinmez, `~/yedek-oncesi-TARİH` klasörüne taşınır.

Neyin gideceği `~/.config/padros/yedek-liste` dosyasındadır. SSH anahtarları, GitHub girişi, `psifre` kasası ve `gez` geçmişi
listede yoktur. GitHub dosyaları okuyamaz ama yedeğin boyutunu ve zamanını görür. Eski yedekler depo geçmişinde kalır.

![fastfetch: canlanan Padros logosu](fastfetch.gif)

## Kendine göre

Kurulum adını sorar, selamda onu kullanır. Ad yalnız telefonda (`~/.config/padros/isim`) durur; `isim Yeni Ad` ile değişir. `guncelle` yeni sürüm bulunca script'teki değişikliklerinin üzerine yazar; kalıcı eklerini `~/.config/fish/config.fish` içine koy. Açılışta özel gün mesajı için `~/.config/ozel-gunler` dosyasına satır ekle:

```
01-01 Mutlu yıllar!
```

## Yeni sürüm

`SURUM`'u artır, dalı gönder, sonra aynı sürümle etiketle: `git tag vX.Y && git push origin vX.Y`. Sınamalar geçerse GitHub
sürümü kendisi yayımlar. `gez`'in yeni sürümü için yalnız [paket deposundaki](https://github.com/Padrosum/aether-paketler)
`hilal/PKGBUILD` değişir.
