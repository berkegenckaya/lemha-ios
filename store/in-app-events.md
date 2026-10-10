# Lemha · App Store In-App Events

In-App Event'ler mağaza aramasında, Bugün sekmesinde ve uygulama sayfasında ayrı bir kart olarak görünür. Ücretsizdir. App Store Connect → Uygulama → **In-App Events** → (+). Yalnızca uygulama App Review'dan geçip yayına girdikten sonra eklenebilir.

Görseller `my-video/out/store/events/` içinde (her etkinlik için 3 dil × 2 boyut):
- **Event card**: 1920×1080 (`card-<etkinlik>-<dil>.png`)
- **Event details page**: 1080×1920 (`detail-<etkinlik>-<dil>.png`)

Görsellerde başlık yok. App Store, etkinlik adını, rozeti ve kısa açıklamayı görselin alt kısmına kendisi yazar. Bu yüzden alt kısım koyu bırakıldı. Yeniden üretmek için: `npx remotion still EventCard-ramadan-tr out.png` (kompozisyonlar `src/store/EventArt.tsx`).

Sınırlar: ad en fazla 30, kısa açıklama 50, uzun açıklama 120 karakter. Aşağıdaki metinlerin hepsi sınırın altında.

---

## 1. Ramazan Seçkisi (ana etkinlik)

- **Rozet (badge):** Special Event
- **Tarih:** Ramazan 1448'in tahmini başlangıcı 8 Şubat 2027, bayram 9-10 Mart 2027 civarı (hilale göre bir gün kayabilir). Öneri: başlangıç **7 Şubat 2027 18:00**, bitiş **9 Mart 2027 23:59**. Etkinlik en fazla 31 gün sürebilir.
- **Yayın (promotion) başlangıcı:** etkinlikten en fazla 14 gün önce → **25 Ocak 2027**
- **Amaç (purpose):** Attract new users + Keep active users informed
- **Satın alma gerekir mi:** Hayır
- **Deep link:** boş bırakılabilir
- Uygulamada karşılığı: Ramazan havuzu (oruç, Kadir, dua, sabır ayetleri) Ramazan boyunca widget'larda otomatik gösterilir.

| Dil | Ad | Kısa açıklama | Uzun açıklama |
|---|---|---|---|
| TR | Ramazan Seçkisi | Ramazan boyunca her gün kilit ekranında bir ayet | Oruç, Kadir gecesi, dua ve sabır ayetleri Ramazan boyunca kilit ekranında ve ana ekranında. Ücretsiz. |
| EN | Ramadan Selection | A Ramadan verse on your Lock Screen every day | Verses on fasting, Laylat al-Qadr, dua and patience on your Lock Screen and Home Screen all month. Free. |
| AR | مختارات رمضان | آية رمضانية على شاشة القفل كل يوم | آيات الصيام وليلة القدر والدعاء والصبر على شاشة القفل والشاشة الرئيسية طوال الشهر. مجانًا. |

## 2. Cuma Mesajları (dikkatli kullan)

Apple, etkinliklerin zamanla sınırlı olmasını ister. Her hafta tekrar eden bir özelliği sürekli etkinlik olarak girmek reddedilebilir. Öneri: yalnızca **lansmandan sonraki ilk Cuma** için tek seferlik kullan (Perşembe 18:00 → Cuma 23:59). Reddedilirse sorun değil, Ramazan etkinliği asıl hedef.

- **Rozet:** Special Event
- Uygulamada karşılığı: Cuma widget teması, 5 tebrik kartı, Kehf hatırlatıcısı.

| Dil | Ad | Kısa açıklama | Uzun açıklama |
|---|---|---|---|
| TR | Cuma Mesajları | 5 Cuma tebrik kartı ve Kehf hatırlatıcısı | Cuma'ya özel yeşil-altın widget teması, ayetli 5 tebrik kartı ve her Cuma sabahı Kehf suresi hatırlatıcısı. |
| EN | Friday Messages | 5 Friday greeting cards and an al-Kahf reminder | A green and gold Friday widget theme, 5 greeting cards with a verse and a Surat al-Kahf reminder every Friday. |
| AR | رسائل الجمعة | ٥ بطاقات لتهنئة الجمعة وتذكير بسورة الكهف | مظهر أخضر وذهبي للودجت يوم الجمعة، و٥ بطاقات تهنئة مع آية، وتذكير بسورة الكهف كل صباح جمعة. |

---

# App Preview (mağaza videosu)

Dosyalar: `my-video/out/store/preview/app-preview-<dil>.mp4` (886×1920, 30 fps, 22 sn, sessiz). Bu boyut 6.9" iPhone için kabul edilir. App Store Connect'te her dilin **6.9" Display** bölümüne, ekran görüntülerinin önüne yükle (en fazla 3 video).

- Videodaki her kare uygulamanın gerçek simülatör ekran görüntüsü. Apple önizlemelerde uygulamanın kendisini görmek ister. Cihaz çerçevesi ve fiyat yok.
- Ses yok, ama dosyada sessiz bir stereo ses kanalı var (App Store Connect ses kanalı olmayan videoyu bazen reddediyor). Yeniden render edersen tekrar ekle: `ffmpeg -i in.mp4 -f lavfi -i anullsrc=r=44100:cl=stereo -shortest -c:v copy -c:a aac out.mp4`
- Poster frame (kapak karesi) olarak 1. sahnenin ortası (yaklaşık 2. saniye) iyi durur.
- Yeniden üretmek için: `npx remotion render AppPreview-tr out/store/preview/app-preview-tr.mp4 --crf 16` (`src/store/AppPreview.tsx`).
