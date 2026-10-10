# Lemha 1.0 — App Store yayın kontrol listesi

Metinlerin tamamı `store/metadata.md` dosyasında (EN / TR / AR). Uzunlukları `python3 store/check_lengths.py` ile kontrol et.

## 1. Sözleşmeler, vergi, banka (önce bu, yoksa satın alma çalışmaz)
- [ ] App Store Connect › Business: **Paid Apps Agreement** "Active" olmalı. Değilse kabul et.
- [ ] Banka hesabı (IBAN, TRY veya USD) ekle.
- [ ] Vergi formları: ABD için **W-8BEN** (bireysel, Türkiye vergi mukimi). Türkiye–ABD anlaşmasıyla stopaj oranı düşer.
- [ ] Bu üçü tamamlanmadan abonelik ürünleri TestFlight'ta ve incelemede yüklenmez.

## 2. Uygulama kaydı
- [ ] Ad: **Lemha** (müsaitliği burada kesinleşir; alınmışsa "Lemha: Ayet ve Hadis" gibi bir ad kullan).
- [ ] Birincil dil: English (U.S.). Yerelleştirmeler: Turkish, Arabic.
- [ ] Bundle ID `com.ajans.lemha`, SKU örn. `lemha-ios`.
- [ ] Kategori: Lifestyle (birincil), Reference (ikincil).
- [ ] Gizlilik: https://berkegenckaya.github.io/lemha-legal/privacy/ · Destek: https://berkegenckaya.github.io/lemha-legal/support/ · Pazarlama: https://berkegenckaya.github.io/lemha-legal/

## 3. Ödeme: abonelikler ve ömür boyu satın alma
Monetization › Subscriptions:
- [ ] Abonelik grubu: referans adı `Premium`, görünen ad EN/TR "Lemha Premium", AR "لمحة المميّز".
- [ ] `com.ajans.lemha.premium.yearly`: 1 yıl, $14.99, seviye 1. **Introductory Offer**: ücretsiz, 1 hafta, yeni aboneler.
- [ ] `com.ajans.lemha.premium.monthly`: 1 ay, $4.99, seviye 2.
- [ ] Monetization › In-App Purchases: `com.ajans.lemha.premium.lifetime`, Non-Consumable, $49.99.
- [ ] Her ürüne 3 dilde görünen ad ve açıklama gir (metadata.md › In-App Purchases).
- [ ] Her ürüne inceleme ekran görüntüsü (paywall) ve not ekle.
- [ ] Ürün ID'leri koddakilerle birebir aynı olmalı (`Lemha.storekit` ile aynı).

**Türkiye fiyatları (karar verildi):** Temel fiyat USD; yalnızca Türkiye elle ayarlanır: aylık **99,99 ₺**, yıllık **399,99 ₺**, ömür boyu **1.299,99 ₺**.
- [ ] Her üründe: Price Schedule › temel ülke ABD, ilgili USD fiyatı.
- [ ] Aynı ekranda Türkiye satırını düzenle → yukarıdaki TRY fiyatı. Diğer ülkeler otomatik kalır.
- [ ] Yıllık ürünün 7 günlük ücretsiz denemesi tüm ülkelerde geçerli (fiyatsız teklif, ülke ayarı gerekmez).

## 4. Yerelleştirilmiş sayfa (3 dil)
Her dil için metadata.md'den yapıştır: Ad, Alt başlık, Anahtar kelimeler, Tanıtım metni, Açıklama, Yenilikler.
- [ ] English (U.S.)
- [ ] Türkçe
- [ ] العربية. Ad: **لمحة - Lemha** (karar verildi).

## 5. Ekran görüntüleri
- [ ] 6.9" iPhone (1320×2868): kanvastan PNG olarak export et → https://claude.ai/artifact/Y5rg9AdgGS6sGSAPZ52Woh (TR, EN ve AR satırları, her dilde 6 görsel).
- [x] iPad desteği kapatıldı (`TARGETED_DEVICE_FAMILY: "1"`), iPad ekran görüntüsü gerekmiyor. Bu ayar yeni build ile geçerli olur.

## 6. Gizlilik ve yaş
- [ ] App Privacy: **Data Not Collected**, Tracking: No.
- [ ] Yaş derecelendirmesi: tüm sorulara "None" → 4+.
- [ ] Content Rights: "Üçüncü taraf içerik var mı?" → Evet (meal, tefsir, hadis çevirileri). Haklar konusunda aşağıdaki açık maddelere bak.
- [ ] Export compliance: şifreleme yok (Info.plist'te `ITSAppUsesNonExemptEncryption = NO` zaten var).

## 7. Build (gönderimden hemen önce)
- [ ] `project.yml` içinden `SWIFT_ACTIVE_COMPILATION_CONDITIONS: TESTER_PREMIUM` satırını **sil**. Silmezsen incelemeci paywall'u göremez ve red gelir.
- [ ] `CURRENT_PROJECT_VERSION` → 5, `xcodegen generate`.
- [ ] Değişiklikleri commit et, archive al ve upload et (adımlar: dev-workflow notu).
- [ ] TestFlight'ta satın alma akışını sandbox hesabıyla dene: aylık, yıllık deneme, ömür boyu, geri yükle.
- [ ] Sürüm sayfasında build'i seç. "In-App Purchases and Subscriptions" bölümünde **3 ürünü de işaretle**, yoksa ilk sürümle birlikte incelenmezler.

## 8. İnceleme bilgileri
- [ ] Giriş gerekmiyor (Sign-in required: kapalı).
- [ ] İletişim: ad, telefon, berkegenckaya@gmail.com.
- [ ] Notes: metadata.md › App Review notes metnini yapıştır.
- [ ] Yayın: "Manually release this version" seç; onaydan sonra sen yayınlarsın.

## 9. Yayın sonrası
- [ ] Pazarlamaya "App Store'da" setini ver: `my-video/out/app-store/` ve carousel kanvası. "Yakında" seti `my-video/out/yakinda/`.
- [ ] App Store linkini videoların açıklamasına ve profil linkine koy.

## Açık maddeler (göndermeden önce netleşmeli)
- [ ] **Hadis çevirileri**: TR/EN hadis metinlerinin lisansı doğrulanmadı. Ramazan ve Cuma hadislerinin TR çevirileri elle yazıldı, bir hocaya okutulmalı. Mağaza metnindeki "yalnızca sahih ve hasen" iddiası buna dayanıyor.
- [ ] **El-Muhtasar (QuranEnc)**: sürüm numarasını sor, kaynak gösterimini koru, kullanımı onlara bildir.
- [ ] Site (landing + destek + gizlilik) `site/` içinde; `lemha-legal` reposuna push edilince yayında. Uygulama yayına girince `site/assets/i18n.js` içindeki `APP_STORE_URL`'i doldur ve `index.html`'deki apple-itunes-app satırını aç.
