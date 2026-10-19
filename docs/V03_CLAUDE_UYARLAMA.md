# TANRILARIN ÇAĞI — Claude Uyarlama V0.3

Sadece `pubgsaati-lgtm/TANRILARIN-CAGI` reposundaki `main` güncellendi.
KÜL-YEMİNİ ve diğer oyunların dosyaları değiştirilmedi. HTML V0.2 klasörü korundu.

## Yeni sistemler
- **Serbest vaaz:** V ile vaaz başlat. Köylüler toplandıktan sonra üç aşamanın her birinde hazır söz seçebilir ya da üstteki kutuya en az 5 kelimelik konuşma yazıp **KENDİ SÖZLERİMİ SÖYLE** diyebilirsin.
- **Dinleyici tepkisi:** Yardım, bilgi, umut, korku, gizem, bağış, gelenek ve özgürlük temaları NPC meslek/kişiliklerine göre ilgi, güven, şüphe ve öfkeyi değiştirir. Bazı dinleyiciler yuhalayıp ayrılır.
- **Opsiyonel Türkçe ses:** Ses: Açık/Kapalı butonu. Windows Türkçe metin-okuma sesi varsa vaazı okur. Ses bulunamazsa oyun sessiz devam eder. Bu *anahtar kelime analizidir*, üretken yapay zekâ değildir.
- **13 Veyrath olayı:** Dört oyun gününde bir seçime dayalı olaylar (çakışan vaaz veya konuşma varsa sonraki takvim fırsatına ertelenir). Ekonomi, itibar, şüphe ve birkaç köylünün davranışları etkilenir. Hiçbiri otomatik mürit vermez.
- **Kayıt:** Eski kayıtların 'version:1' biçimi korunur. Yeni alanlar isteğe bağlıdır; açık olay da kayıtla devam eder.
- **Var olanlar:** 6 oyun saati vaaz aralığı, mevsimler, NPC rutinleri, mürit işleri, ev/sunak, HTML arşivi.

## Oyuncu testi
1. GitHub Desktop → Fetch origin / Pull origin, sonra **OYNA.bat**.
2. `V` ile vaaz başlat. Hazır seçenekleri ve ayrı olarak serbest konuşmayı dene.
3. İki zıt konuşma dene: 'Köylüleri doyurup yardım edelim' ve 'Kimseye yardım etmeyin'. Yakındaki aynı köylülerin tavrı değişmeli.
4. Türkçe ses varsa duyulmalı; yoksa oyun devam etmeli. Ses düğmesi kapanınca konuşma kesilmese bile sonraki cümleler sessiz kalır.
5. +1 Gün ile 16. güne kadar ilerle; dünya olayı gelmeli. Yetersiz altın seçeneği engellenmeli.
6. Olay açıkken Kaydet/Yükle ve eski V0.1 kayıt denemesi yap.
7. Hata olursa `GODOT_HATA_TEST.bat` çalıştır, iki LOG dosyasını gönder.

## Otomatik kontrol
Godot komut satırı çalışıyorsa:
`godot --headless --path . --script res://tests/SmokeV03.gd`

**Doğrulama sınırı:** GitHub kod ve statik çağrı kontrolü yapıldı. Bu geliştirme ortamında Godot editörü çalıştırılamadığı için gerçek Windows/Godot oynanış PASS olarak işaretlenmedi.
