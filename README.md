# Padros Script

**Telefonun için güzel bir terminal masaüstü.**

Termux'u açtığında siyah bir ekran yerine ay seni adınla karşılasın. Altta çubuğun, yanında çalışma alanların, bir dokunuş uzağında menün olsun.
Padros Script, Android telefonuna Arch Linux tadında, dokunmayla kullanılan bir masaüstü kurar. Root gerekmez.

![Açılış, menü ve sistem izleyici](masaustu.png)

## Neler yapabilirsin?

**Her şeye tek yerden ulaş.** Çubuktaki **P**'ye dokun, aradığını yaz. Programların, komutların, projelerin ve notların aynı kutuda.

**Birkaç işi bir arada yürüt.** Bir alanda not al, ötekinde kod yaz, üçüncüsünde sistemi izle. Aralarında dokunarak geç, ekranı böl.

**Kaldığın yerden devam et.** Android Termux'u kapatsa bile alanların ve klasörlerin geri gelir, Neovim aynı dosyayı yeniden açar.
Kaydetmediğin iş geri gelmez.

**Küçük işleri hızla bitir.** Saate dokun; fener, ses ve parlaklık orada.
`yaz süt al` not alır, `odak 25` sayaç kurar, `paylas foto.jpg` dosyanı aynı Wi-Fi'daki cihazlara QR kodla açar.

**Telefonuna söyle.** `ajan feneri aç`, `ajan pil kaç kaldı`, `ajan htop kur` yaz ya da menüden **Ajana söyle**'yi seç.
Cümleni telefonun içinde çalışan küçük bir model anlar, internete çıkmaz. Yanılabilir; bu yüzden komutu önce gösterir, bir şeyi değiştirecekse sorar. (64 bit ARM telefonlarda)

**Dosyalarını yönet.** `dosya` ile Yazi’yi aç. Oklarla gezin, `y` ile kopyala veya `x` ile kes, `p` ile yapıştır. Görsellerin terminal önizlemesi için Chafa, arşivler için 7-Zip kurulur. Dosyayı bir Android uygulamasında açmak için büyük `A` tuşuna bas. `q` ile çık.

**Sorunu bul ve onar.** `doktor` paketleri, bağımlılıkları ve ayarları denetler. `doktor onar` yarım kalan paket kurulumlarını tamamlar, eksik temel paketleri kurar ve hatalı Padros Fish ayarını yedekleyip yeniler.

**İkinci beynini yanında taşı.** Notların GitHub’daysa `asya` yaz: son hâlini çeker, [OpenCode](https://opencode.ai)’u içinde açar. “Projem ne durumda?” diye sor, not aldır; `asya push` ile gönder.

**Yapay zekâyla kod yaz.** Proje klasöründe `opencode` yaz. Termux’un kendi paketidir. Hesabını `/connect` ile bağlarsın; bağlamazsan ücretsiz modellerle çalışır.

Claude Code kullanmak istersen `bash ~/.termux/termux-padros.sh claude` onu ayrı bir Alpine ortamına kurar. Önceden kurduysan yerinde kalır, `guncelle` yenilemeyi sürdürür.

**Bilgisayarınla köprü kur.** `kopru esles` ile bir kez eşle; sonra `kopru gonder foto.jpg` dosyanı, `kopru pano` panondaki metni bilgisayarına şifreli geçirir. Aynı Wi-Fi yeter.

**Daha gizli gezin.** `gez` web sayfalarını Tor üstünden, terminalde okunaklı metin olarak açar. (64 bit ARM telefonlarda)

**Telefon değiştir, düzenini taşı.** `yedek gonder` notlarını ve ayarlarını telefonunda şifreler, gizli GitHub depona koyar.
Yeni telefonda `yedek al` yaz, geri gelsin.

![Alan menüsü, açılır terminal ve hızlı ayarlar](masaustu2.png)

## Kurulum

1. **Termux'u kur:** [F-Droid](https://f-droid.org/packages/com.termux/) ya da [GitHub](https://github.com/termux/termux-app/releases) üzerinden.
2. **Termux'u aç, şu iki satırı yapıştır:**

   ```sh
   curl -fLO https://github.com/Padrosum/termux-padros/releases/latest/download/termux-padros.sh
   bash termux-padros.sh
   ```

3. **Adını yaz, bitmesini bekle.** Sonra bildirimden **Exit**'e dokun ve Termux'u yeniden aç.

Yaklaşık 460 MB indirir ve 2 GB yer kaplar. Claude Code'u da istersen onun için ayrıca en az 700 MB boş alan ayır. İlk kurulumda Wi-Fi kullanmanı öneririz. Yarıda kalırsa ikinci satırı yeniden çalıştırman yeterli.

Fener, ses, parlaklık, pil ve bildirimler için **Termux:API** uygulaması da gerekir. Onu Termux'u aldığın yerden kur.

## İlk beş dakika

| Şunu yap | Şu olur |
|---|---|
| Çubuktaki **P**'ye dokun | Menü açılır |
| **+**'ya dokun | Yeni çalışma alanı açılır |
| Açık alanın sayısına dokun | Bölme, adlandırma, taşıma ve kapatma çıkar |
| Saate dokun | Fener, ses, parlaklık ve yedek çıkar |
| Tuş sırasındaki **≡**'yi yukarı kaydır | Açılır terminal gelir, yine kaydırınca gizlenir |
| `padros` yaz | Bütün komutları görürsün |

## Aklına takılabilecekler

**Beğenmezsem?** `bash ~/.termux/termux-padros.sh geri` eski ayarlarına döndürür; kurulan programlar kalır.
Yalnız masaüstünü istemiyorsan `masaustu kapat` yaz.

**Nasıl güncellerim?** `guncelle` yaz. Padros Script'in yalnız bütün sınamalardan geçmiş sürümleri gelir.

**Bir şey çalışmıyor.** `durum` neyin eksik olduğunu ve nedenini yazar. Çözemezsen çıktısını
[buraya](https://github.com/Padrosum/termux-padros/issues) ekle.

**Android değişir mi?** Android yerinde kalır. Her şey Termux’un içinde çalışır.

**Yedek parolamı unutursam?** Yedek açılmaz, biz de açamayız. Parolanı güvenli bir yere yaz.

## Daha fazlası

Bütün komutlar, kısayollar ve kurulumun değiştirdiği dosyalar: [AYRINTILAR.md](AYRINTILAR.md)

## Destek ol

**Geliştiriciye destek ol:** [buymeacoffee.com/padrosum](https://buymeacoffee.com/padrosum)

## Lisans

Özgür yazılım, [GPL-3.0-or-later](LICENSE). JetBrainsMono Nerd Font ayrıca indirilir ve kendi lisansına tabidir.
