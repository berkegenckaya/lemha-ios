# Lemha 1.0 — App Store yayın kontrol listesi

Metinlerin tamamı `store/metadata.md` dosyasında (EN / TR / AR). Uzunlukları `python3 store/check_lengths.py` ile kontrol et.

## 1. Sözleşmeler, vergi, banka (önce bu, yoksa satın alma çalışmaz)
- [x] App Store Connect › Business: **Paid Apps Agreement** "Active" olmalı. Değilse kabul et.
- [x] Banka hesabı (IBAN, TRY veya USD) ekle.
- [x] Vergi formları: ABD için **W-8BEN** (bireysel, Türkiye vergi mukimi). Türkiye–ABD anlaşmasıyla stopaj oranı düşer.
- [x] Bu üçü tamamlanmadan abonelik ürünleri TestFlight'ta ve incelemede yüklenmez.

## 2. Uygulama kaydı
- [x] Ad: EN **Lemha**. TR ve AR'de "Lemha" başka bir kayıtta, bu yüzden TR **Lemha - Günün Ayeti & Hadisi**, AR **لمحة - ودجت آيات وأحاديث**.
- [x] Birincil dil: English (U.S.). Yerelleştirmeler: Turkish, Arabic.
- [x] Bundle ID `com.ajans.lemha`, SKU örn. `lemha-ios`.
- [x] Kategori: Lifestyle (birincil), Reference (ikincil).
- [x] Gizlilik: https://berkegenckaya.github.io/lemha-legal/privacy/ · Destek: https://berkegenckaya.github.io/lemha-legal/support/ · Pazarlama: https://berkegenckaya.github.io/lemha-legal/

## 3. Ödeme: abonelikler ve ömür boyu satın alma
Monetization › Subscriptions:
- [x] Abonelik grubu: referans adı `Premium`, görünen ad EN/TR "Lemha Premium", AR "لمحة المميّز".
- [x] `com.ajans.lemha.premium.yearly`: 1 yıl, $14.99, seviye 1. **Introductory Offer**: ücretsiz, 1 hafta, yeni aboneler.
- [x] `com.ajans.lemha.premium.monthly`: 1 ay, $4.99, seviye 2.
- [x] Monetization › In-App Purchases: `com.ajans.lemha.premium.lifetime`, Non-Consumable, $49.99.
- [x] Her ürüne 3 dilde görünen ad ve açıklama gir (metadata.md › In-App Purchases).
- [x] Her ürüne inceleme ekran görüntüsü (paywall) ve not ekle.
- [x] Ürün ID'leri koddakilerle birebir aynı olmalı (`Lemha.storekit` ile aynı).

**Türkiye fiyatları (karar verildi):** Temel fiyat USD; yalnızca Türkiye elle ayarlanır: aylık **99,99 ₺**, yıllık **399,99 ₺**, ömür boyu **1.299,99 ₺**.
- [x] Her üründe: Price Schedule › temel ülke ABD, ilgili USD fiyatı.
- [x] Aynı ekranda Türkiye satırını düzenle → yukarıdaki TRY fiyatı. Diğer ülkeler otomatik kalır.
- [x] Yıllık ürünün 7 günlük ücretsiz denemesi tüm ülkelerde geçerli (fiyatsız teklif, ülke ayarı gerekmez).

## 4. Yerelleştirilmiş sayfa (3 dil)
Her dil için metadata.md'den yapıştır: Ad, Alt başlık, Anahtar kelimeler, Tanıtım metni, Açıklama, Yenilikler.
- [x] English (U.S.)
- [x] Türkçe
- [x] العربية. Ad: **لمحة - ودجت آيات وأحاديث**.

## 5. Ekran görüntüleri
- [x] App Store Connect artık "iPhone with Dynamic Island (medium display)" alanını istiyor: `screenshots/6.3/` (1206×2622) yüklendi. Kaynak `screenshots/6.9/` (1320×2868), kanvas: https://claude.ai/artifact/Y5rg9AdgGS6sGSAPZ52Woh
- [x] iPad desteği kapatıldı (`TARGETED_DEVICE_FAMILY: "1"`), iPad ekran görüntüsü gerekmiyor. Bu ayar yeni build ile geçerli olur.

## 6. Gizlilik ve yaş
- [x] App Privacy: **Data Not Collected**, Tracking: No.
- [x] Yaş derecelendirmesi: tüm sorulara "None" → 4+.
- [x] Content Rights: "Üçüncü taraf içerik var mı?" → Evet (meal, tefsir, hadis çevirileri). Haklar konusunda aşağıdaki açık maddelere bak.
- [x] Export compliance: şifreleme yok (Info.plist'te `ITSAppUsesNonExemptEncryption = NO` zaten var).

## 7. Build (gönderimden hemen önce)
- [x] `TESTER_PREMIUM` bayrağı kaldırıldı.
- [x] Build 7 TestFlight'a yüklendi.
- [x] Değişiklikleri commit et, archive al ve upload et (adımlar: dev-workflow notu).
- [ ] TestFlight'ta satın alma akışını sandbox hesabıyla dene: aylık, yıllık deneme, ömür boyu, geri yükle.
- [x] Sürüm sayfasında build 7 seçildi. Ürünler sürüm sayfasından değil, her ürünün kendi sayfasındaki **Add for Review** ile aynı gönderime eklendi (grup sayfasından değil). 19 Ekim 2026'da 1.0 (7) + grup + 3 ürün incelemeye gönderildi.

## 8. İnceleme bilgileri
- [x] Giriş gerekmiyor (Sign-in required: kapalı).
- [x] İletişim: ad, telefon, berkegenckaya@gmail.com.
- [x] Notes: metadata.md › App Review notes metnini yapıştır.
- [x] Yayın: "Manually release this version" seç; onaydan sonra sen yayınlarsın.

## 9. Yayın sonrası
- [ ] Pazarlamaya "App Store'da" setini ver: `my-video/out/app-store/` ve carousel kanvası. "Yakında" seti `my-video/out/yakinda/`.
- [ ] App Store linkini videoların açıklamasına ve profil linkine koy.

## Açık maddeler (göndermeden önce netleşmeli)
- [ ] **Hadis çevirileri**: TR/EN hadis metinlerinin lisansı doğrulanmadı. Ramazan ve Cuma hadislerinin TR çevirileri elle yazıldı, bir hocaya okutulmalı. Mağaza metnindeki "yalnızca sahih ve hasen" iddiası buna dayanıyor.
- [ ] **El-Muhtasar (QuranEnc)**: sürüm numarasını sor, kaynak gösterimini koru, kullanımı onlara bildir.
- [ ] Site (landing + destek + gizlilik) `site/` içinde; `lemha-legal` reposuna push edilince yayında. Uygulama yayına girince `site/assets/i18n.js` içindeki `APP_STORE_URL`'i doldur ve `index.html`'deki apple-itunes-app satırını aç.
