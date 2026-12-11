# Lemha · Ramazan'a kadar yol haritası

Ramazan 1448 tahmini başlangıç: **8 Şubat 2027**. Ramazan In-App Event'i aramada **25 Ocak**'tan itibaren görünebilir (`store/in-app-events.md`).

Kurallar:
- Kur'an ve hadis metinleri, tefsir ve şerhler hiçbir zaman kilitli değil. Premium = içeriğin etrafındaki araçlar (seriler, takip, hatırlatma, temalar).
- QuranEnc ve HadeethEnc metinleri kısaltılmaz, değiştirilmez. Kaynak + sürüm numarası Ayarlar › Kaynaklar'da. Widget'a sığmayan metin uygulamada tam açılır.
- Hadislerde yalnızca sahih ve hasen; derece kartta yazar.
- Fıkıh ayrıntısında kendi hükmümüz yok; gerekirse resmi kaynağa bağlantı (TR: Diyanet).

---

## 1.1 · Hadis Kütüphanesi (HadeethEnc) — gönderim 21 Aralık, yayın ~23 Aralık

Bu sürümde HadeethEnc içeriği ve yeni tasarım var. Ramazan'a özel her şey 1.2'de.

Yeni tasarım: koyu yeşil (#0D1512 zemin, altın kenarlı #1A3A2F kartlar, #E3B35C altın; Amiri + Newsreader). Ekranlar Claude Design canvas'ında onaylı.

Kütüphane'de dört bölüm:
1. **Kur'an**: mevcut konulara göre ayetler (değişiklik yok).
2. **Hadis**: konulara göre hadisler (HadeethEnc kategorileri, bizim seçimimizle). Havuz 45'ten birkaç yüze çıkar.
3. **Peygamberimizin Hayatından**: ~200 hadis. Peygamber'in Hayatı, Aile, Şemail, Ahlak, Sünnet, Sahabenin faziletleri.
4. **Dua ve Zikir**: ~145 hadis (sabah-akşam, namaz sonrası, uyku, günlük dualar).

Ücretsiz:
- Her hadise **şerh** ve **bu hadisten dersler** (HadeethEnc `explanation`, `hints`, `words_meanings`). TR, EN, AR.
- Yeni paylaşım kartları: ayet, hadis, Cuma (gönderi ve hikâye boyutu).
- Widget havuzu büyür: yalnızca metnin tamamı sığan hadisler widget'a girer. Sığmayanlar uygulamada tam açılır. Widget'a dokununca şerh açılır.
- Günün saatine göre zikir (sabah, akşam, yatarken) widget döngüsüne girer.
- QuranEnc tefsiri son sürüme güncellenir, sürüm numarası Kaynaklar'da gösterilir.

Premium / paywall:
- Widget içerik seçici (yalnızca ayet / hadis / siyer / dua).
- Widget'ta renk × süsleme: 6 renk (Krem ücretsiz) × 6 süsleme (Sade ücretsiz; Pul, Kemer, Köşe, Tezhip, Lale).
- Deneme süresi zaman çizelgesi (bugün ücretsiz → 5. gün hatırlatma → 7. gün ücret) ve deneme bitmeden yerel bildirim.

Seçim filtresi (inceleme güvenliği): Cihad, Velâ-Berâ, had cezaları ve suçlar, başka inanç ve gruplar hakkında sert metinler alınmaz. Gazve rivayetlerinden yalnızca Peygamber'in sabrını ve merhametini anlatanlar alınır. "Yakında" ya da boş bölüm yayınlanmaz (kural 2.1).

## 1.2 · Ramazan — gönderim 11 Ocak, yayın ~18 Ocak

Ücretsiz:
- **Ramazan Rehberi**: oruç, orucun adabı, sahur ve iftar, teravih, Kadir Gecesi, itikâf, fitre ve sadaka, bayram. Ayet + hadis + şerh ile. Ramazan'da Bugün ekranında öne çıkar.
- **Ramazan'da 30 gün** serisi (her gün bir ayet ve tefsiri).
- **Zikirmatik**: sahih hadise dayanan sayılar (namaz sonrası 33×3, yatarken tesbihat), etkileşimli widget.
- **Kur'an okuyucu**: 114 sure, Arapça + meal + Muhtasar tefsir.
- Ramazan widget'ı, bayram tebrik kartları.

Premium:
- **Seriler** altyapısı: ilerleme, kaldığın yer, günlük hatırlatma. İlk 3 gün herkese açık.
- **Nevevî'nin Kırk Hadisi** (40 gün, şerhiyle) ve **30 günde Peygamberimizin ahlakı**.

Sıkışırsa 1.3'e kayan: Kur'an okuyucu, ahlak serisi.

## Sonrası (1.3+)

Notlar ve koleksiyonlar, ezber modu, etkileşimli widget, Apple Watch / StandBy, esnek hatırlatmalar. İmsakiye: karar verilmedi (yanlış vakit riski, konum).

---

## Takvim

| Tarih | İş |
|---|---|
| 11–12 Ara | HadeethEnc verisi yeniden çekilir (TR/EN/AR). Seçim listesi sayfası: metin, derece, uzunluk, bölüm, al/alma. |
| **13 Ara** | **Seçim listesi onayı (Berke)** |
| 13–17 Ara | content.json + şerh dosyası, Kütüphane'de 4 bölüm, şerh ve dersler ekranı, widget havuzu ve dokunma, Kaynaklar |
| 17–18 Ara | Widget içerik seçici, paywall zaman çizelgesi + deneme bildirimi |
| 14–20 Ara | ASO ölçümü (cuma dışı TR gösterimleri, 1.0.1 öncesi ~15–20/gün) |
| 19–20 Ara | Çeviri kontrolü, TestFlight, ekran görüntüleri, Yenilikler |
| **21 Ara** | **1.1 incelemeye** |
| ~23 Ara | 1.1 yayın (elle) |
| 22 Ara–3 Oca | Seriler altyapısı, Ramazan Rehberi içeriği, zikirmatik |
| 4–10 Oca | Seri içerikleri, test, ekran görüntüleri, Yenilikler, inceleme notu |
| **11 Oca** | **1.2 incelemeye** |
| ~18 Oca | 1.2 yayın |
| 25 Oca | Ramazan etkinliği aramada |
| 7 Şub | Etkinlik başlar · 8 Şub Ramazan |
