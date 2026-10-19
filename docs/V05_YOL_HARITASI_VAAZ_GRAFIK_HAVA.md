# TANRILARIN ÇAĞI V0.5 — YAŞAYAN İNANÇ & GÖRSEL YENİLEME

## İlk teslim (kodlandı; fiziksel Godot testi bekliyor)
- 10 bağımsız ev/meslek, iş–pazar–ev/uyku, A* rotalar (V0.4 korunuyor).
- Başlangıç görev zinciri: iki kişiyle tanış → Ahmet/Leyla'ya yardım et → ilk vaaz → 6 odun + 2 taşla toplantı yeri → ilk gönüllü → köy konseyinin sorgulaması.
- Dört kutsal metnin kültürel kelime havuzlarıyla ilgili kavramlar: Kur'an, İncil, Tevrat, Zebur ve ilahi isimler; merhamet, adalet, doğru yol, dua, ayet, vahiy, özgür irade, bağışlama, günah, tövbe ve korku.
- Sözcük/ifade eşleştirme + yakın bağlam/olumsuzluk + NPC'nin kişiliği ve bireysel geçmişi + kelimeyi ne sıklıkla duyduğu → ilgi, merak, güven, şüphe, öfke ve düşmanlık puanları.
- Vaazı duyan NPC'ler, akşam pazarda bazı kavramları başkalarına aktarabilir. NPC'lerin kelime hafızası eski JSON kaydına ek alan olarak yazılır.
- Mevsim temelli hava olasılıkları: açık, bulutlu, yağmurlu, sis, fırtına, kar, kar fırtınası, soğuk. Yazın kar yağmaz; yağmur/kar/fırtına/sis ekran efekti, gece atmosferi, hava nedeniyle iş/vaaz değişimi.
- Kenney Tiny Town CC0 16x16 gerçek PNG tilesheet oyuna eklendi. Çevrede rastgele dekorlar olarak kullanılır (tam harita yeniden tasarımı değil).

## Geliştirilecek ikinci faz
1. **Bütünleşik sanat geçişi:** tek bir 16x16 ya da 32x32 3/4 perspektif standardı; mevcut 32x48 4 yön karakterlerin boy/animasyon dönüşümü; karakter ve evlerin aynı palete geçirilmesi.
2. **Grafik paketleri:** Kenney Roguelike RPG Pack (CC0, 1700 16x16), Tiny Town yanında içerik genişletme; Kenney Pixel UI Pack (CC0) ile kullanışlı arayüz. Orijinal sitelerden kaynak/izin kontrolü yapıldı; bu iki paket henüz oyuna kurulmadı.
3. **Gerçek iş üretimi:** odun stokları ve kesilen ağaçların kalıcı dünya durumu, taş çıkarma, tarım döngüsü, dinamik pazar fiyatları, ürün aktarımı.
4. **NPC yaşamı:** aile ve ev içi sahneler, sağlık ve ihtiyaçlar, fiyatlar, ilişkiler, hafızaya dayalı kalıcı kişisel kararlar.
5. **Dini metin anlambilimi V2:** isteğe bağlı düzenlenebilir JSON sözlüğü; doğrulanmış referans/çeviri sürümü; doğrudan uzun ayet kopyalamak yerine kavramlar ve kısa, özgün açıklamalar; cümle niyeti ve karşıt anlam modellemesi.
6. **Düşmanlık ve siyaset:** eski rahip ve yönetici NPC, aleni tartışma, sonuçları olan ilişkiler ve ayrılan müritler.
7. **Topluluk/dergâh:** alan seçme, yerleştirme fırçası, gerçek şantiye ve inşaatçı davranışları, dış/iç mekân kapasitesi ve ses yayılımı.
8. **Güvenlik/denge:** gerçek dinlere ait hiçbir isim tek başına 'öfkeli' veya 'itaatkâr' olarak kodlanmaz. NPC tepkisi bireysel özellik ve bağlama göre değişir. Oyuncunun vaazı gerçek görüşler hakkında doğruluk puanı üretmez.

## Kelime listesinden örnekler

| Kavram | Metinlerde/konuşmalarda kullanılabilecek sözcükler | Ölçülen temalar |
|---|---|---|
| İlahi isim | Allah, Tanrı, Rab, Yahve | inanç, gelenek, merak |
| Metin adı | Kur'an, İncil, Tevrat, Zebur | kültürel referans, bilgi |
| Kişi | İsa, Musa, Davud, İbrahim | tarihsel/geleneksel referans |
| İnsanî değer | merhamet, şefkat, adalet, barış, kardeşlik | güven, ilgi |
| Yol gösterme | doğru yol, çağrı, davet, ayet, vahiy | merak, şüphe |
| Uyarı | azap, kıyamet, günah, tövbe, ceza | kaygı, karşı çıkış |
| Özgürlük/baskı | özgür irade, seçim, zorla, tehdit | güven, düşmanlık |

ÖRNEK: 'Allah sizi doğru yola davet ediyor.' → 'allah' + 'doğru yol' + 'davet' sözleri yakalanır. Dinleyicinin kişisel görüşüne göre ilgi, şüphe, merak ve güven farklı etkilenir; salt 'Allah' sözcüğü otomatik düşmanlık vermez.

**Önemli teknik not:** Mevcut sistem tam bir LLM değil; çevrimdışı, tekrarları ve bireysel hafızayı hesaba katan kurallı bir semantik motordur.

## Lisans ve kaynaklar
- Kurulan tilesheet: [Kenney Tiny Town](https://kenney.nl/assets/tiny-town) — CC0 1.0; 16x16, orijinal Kenney eseri. GitHub'daki topluluk aynasından aynı byte içerikle alındı: https://github.com/GeorgeQLe/assets-2d-city/tree/main/assets/kenney/tiny-town
- Planlanan geniş paket: https://kenney.nl/assets/roguelike-rpg-pack (CC0); henüz repoda yok.
- Planlanan UI: https://kenney.nl/assets/pixel-ui-pack (CC0); henüz repoda yok.

## TEST
1. GitHub Desktop Fetch/Pull; OYNA.bat aç.
2. E ile 2 farklı köylüyle konuş, sonra Ahmet'e (3 odun) veya Leyla'ya (5 altın) yardım et.
3. V ile serbest vaaz gir: 'Allah sizi doğru yola davet ediyor'; izleyici tepkisi ve konsol günlük kaydı takip et.
4. İlk toplantı yerini 6 odun+2 taşla inşa et; görünen yapı oluşmalı.
5. +1 saat, +1 gün, farklı mevsimlerde hava efekti ve akşam pazardaki konuşmaları izle.
6. Kaydet/Yükle. Önceki V0.4 kaydı korunarak yeni alanlar varsayılanlarla yüklenmeli.
7. Otomatik smoke: godot --headless --path . --script res://tests/SmokeV05.gd

**Doğrulama:** GitHub'a push edildi; bu oturumda fiziksel Windows/Godot açılışı yapılmadı. Otomatik Actions testi private runner erişimi nedeniyle önceki sürümde kullanılamadı.
