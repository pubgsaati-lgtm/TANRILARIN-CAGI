# TANRILARIN ÇAĞI — V0.8 GOTİK HUD GRAFİK GEÇİŞİ

Repo: pubgsaati-lgtm/TANRILARIN-CAGI — yalnız main. Diğer repolar, NPC verileri ve eski kayıt şemaları korunur.

## Gerçek Godot menüsü — onaylanan referansa göre

- Ana HUD artık ekranın ortasında eski yönetim kutuları göstermiyor. Ortada oynanabilir köy haritası kalıyor.
- Üst: altın işlemeli koyu başlık, tarih/saat/mevsim ve gerçek yağış/rüzgâr göstergeleri.
- Sol üst: kurucu portresi, 10 ayrı stat, gerçek can/mana/saygınlık barları ve ekonomi.
- Sol alt: görevler ve son köy olayı.
- Sağ üst: seçili NPC'nin sprite portresi, ismi, mesleği ve güven/ilgi/öfke/şüphe/sadakat/HP barları. Altında çalışan mürit listesi.
- Sağ alt: gerçek karakter/NPC koordinatlarını gösteren stilize minimap, çalışan +/- zoom alanları.
- Alt orta: B kitap, T tarikat, R büyü, H ev, V vaaz, Q saldırı, E etkileşim; gösterilen simgelerin üzerine basılabilir.
- Sağ üst "AYAR": saat ilerletme, kayıt, yükle, sunak/toplantı yeri ve mürit görevleri için açılır menü.
- Serbest vaaz ve sohbet diyalogları korunur, ana HUD ortasında gereksiz hazır düğmeler yoktur.

## Kitap yazma ekranının büyük onarımı

V0.7'de TabContainer/HBoxContainer çocuklarının birbirini sıkıştırması yüzünden 'Kitabın adı' gibi başlıklar dikey diziliyordu. V0.8'de kitap sekmesi artık HBox boyut paylaştırmasına bağlı değildir.

- Sabit genişlikte kitabın adı alanı, iki ayrı geniş düzenlenebilir parşömen, sayfa geçişi.
- Açık kitap deri sırtı, dokulu iki yaprak, altın-gold düğmeler ve koyu baskı arşivi.
- Önceki kitap yaz, kopyala, stand kur, NPC okuması, kayıt ve taslak işlevleri aynen devam eder.
- Tarikat, büyü ve ev sekmeleri aynı koyu bronz tema ile stillendirilir.

## Dosyalar

scripts/V08Skin.gd — buton/input tema sistemi
scripts/V08HudChrome.gd — gerçek verilerle güncellenen oyuncu arayüz çizimleri ve minimap
scripts/V08BookChrome.gd — açık kitap/parşömen görsel katmanı
scripts/Game.gd — eski HUD yerine yeni ekran, gerçek butonlar, kayıt ve vaaz entegrasyonu
scripts/V07Hub.gd — iki sayfalı kitap editörünün layout düzeltmesi
tests/SmokeV08.gd — HUD açılışı, veri bağlama, minimap, sayfa genişliği, menü kontrolü
V08_TEST.bat — Godot import + V0.8/V0.7/V0.6 regresyonlarını koşturur

## Test

1. GitHub Desktop: Fetch origin → Pull origin.
2. V08_TEST.bat çalıştır. FAIL olursa V08_IMPORT.log ve V08_TEST.log dosyalarını gönder.
3. OYNA.bat aç. Ana ekranın orta kısmında yürümeyi, solda HP/Mana ve sağda seçili NPC'nin bilgilerini dene.
4. B ile kitap ekranını aç. 'Kitabın adı' artık yatay olmalı; iki parşömen sağ/sol yan yana, yazı alanları geniş.
5. Alt aksiyon şeridindeki tuşlara tıkla: B, T, R, H, V, Q, E. Fareyle NPC seç, minimap işaretlerini kontrol et.
6. Üst sağ AYAR'a bas: KAYDET, YÜKLE, +1 saat, +1 gün, hız ve mürit görevlerini dene.

## Gerçeklik notu

Bu sürüm onaylanan düzeni **çalışan Godot Control ve CanvasItem çizimleriyle** uyarlar; konsept ekran görüntüsündeki elle boyanmış her taş/raven/kafatası pikselinin aynısı değildir. Gösterilen dekorlar çizim tabanlı ilk grafik katmanıdır. Kaynak PNG/animasyon atlaslarıyla birebir görsel kalite için ayrı bir sanat/asset pass gerekir.

Bu ortamda Godot exe yok; gerçek Windows başlatma ve piksel hizalama PASS onayı kullanıcı testine kadar beklemede.
