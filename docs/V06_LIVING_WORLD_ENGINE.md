# TANRILARIN ÇAĞI — V0.6 LIVING WORLD ENGINE

## Modüller
- \`scripts/ClimateController.gd\`: tek merkezden yağmur, kar, rüzgâr, yön, bulut, sis, sıcaklık, **kalıcı zemin ıslaklığı** ve **kar örtüsü**. Oyun dakikası üzerinden ilerler, parçalara bölünmüş +1 saat/+1 gün ile uyumlu olacak şekilde saatlik segmentlerde hesaplanır.
- \`scripts/DayNightController.gd\`: mevsime göre farklı gün doğumu/gün batımı; renklerin saat içinde kesintisiz interpolasyonu. Gece lambalarının gücü kademeli yükselir, sabah kademeli söner.
- \`scripts/FoliageManager.gd\`: 125+ ağaç için mevsim rengi, 15 günlük renk geçişi, büyüme görünümü, rüzgâr sallanması; ilkbahar çiçekleri, yaz otları, sonbaharda yerde/uçuşan yapraklar, kışın seyrelmiş yaprak ve çıplak dallar.
- \`scripts/WeatherFX.gd\`: yağmur/kar parçacıklarının yoğunluğu ve yatay sürüklenmesi, sis, sağanak yıldırım parlaması.
- \`scripts/VillageDecor.gd\`: yağıştan sonra oluşan su birikintileri, ıslak zemin koyulaşması, kar örtüsü ve yavaş erime. Mevsim değişti diye otomatik zemin boyama yapılmaz.
- \`scripts/World.gd\`: 18 bina çatısı ve sokak lambalarını aynı dünyaya bağlar; ağaçları kaydeder.
- \`scripts/Game.gd\`: her sistem aynı oyun saati/mevsiminden beslenir; NPC'ler şiddetli fırtınaya tepki verir; durum JSON kayıt dosyasına eklenir.

## Oynanış testi

1. GitHub Desktop → **Fetch origin → Pull origin**. Git stash'i veya ana dosyaları temizleme/silme; oyun kayıtlarına dokunma.
2. Önce **V06_TEST.bat** çalıştır (Godot 4.7.1 EXE yolunu daha önce OYNA.bat ile tanıtmış olmalısın). Çıktı başarısızsa \`V06_IMPORT.log\` ve \`V06_TEST.log\` dosyalarını gönder.
3. **OYNA.bat** → gündüzden akşama **+1 OYUN SAATİ** ile ilerle. Gün batımı ve sokak lambaları saatler arasında **yumuşak** değişmeli; gece karanlık, sabah giderek aydınlık olmalı.
4. **F3** ile hava önizlemesini sırayla değiştir: Açık → Bulutlu → Yağmurlu → Fırtına → Sis; kışın ayrıca Kar ve Kar fırtınası görünür. Geçiş anlık değil, 15–60 oyun dakikası sürer. Ertesi gün otomatik hava dönüyor.
5. Yağmuru seçtikten sonra **+1 OYUN SAATİ**'ne bas; ekran damlalarının şiddeti artmalı. Sağanakta yağmur rüzgârla çapraz yağmalı; toprak koyulaşmalı ve su birikintileri artmalı. Ardından F3 ile Açık havaya geç; birkaç oyun saatinde zeminin yavaşça kurumasını izle.
6. **F4** = **+90 oyun günü / bir mevsim** (yalnız V0.6 test kısayolu). Kışa ulaşmak için gerekli sayıda bas. Kışın F3'ten Kar veya Kar fırtınası seç; **+1 OYUN SAATİ** ile biriken örtüyü gözle. Kar taneleri ve zemin kar örtüsü birbirinden ayrıdır.
7. Ağaçları izle: İlkbaharda çiçekler, yazın ot/yeşillik, sonbaharda turuncu yapraklar ve rüzgârda düşen yapraklar, kışın çıplak dallar. Değişim birkaç oyun gününe yayılır.
8. **Kaydet / Yükle** ile kar ve ıslak zemin seviyelerinin aynen kaldığını kontrol et. Önceki V0.4 kayıtlarına yeni iklim alanı şart koşulmaz.
9. Fırtınada köylülerin evlerine yönelmesini; kötü havanın açık hava vaazına ve dışarı işine etkisini gözle.

## Kod testleri
\`godot --headless --editor --path . --import\`

\`godot --headless --path . --script res://tests/SmokeV06.gd\`

Smoke: gün/gece tonu, yaz/kış güneş saatleri, fırtına yoğunluğu, ıslanma/kuruma, kar birikimi/erime, iklim kayıt/yükleme, tek seferde/6x saat iklim karşılaştırması, Game/World/WeatherFX bağlantısı.

## Performans ve sınırlar
- İklim simülasyonu tek merkezde; rüzgâr/ağaç hareketi yaklaşık 7 fps, dünya/ışık 6 fps, aktif yağış yaklaşık 22 fps yenilenir.
- Kar/ıslaklık bu sürümde **2D görsel bindirme ve piksel efektidir**, fiziksel PBR/normal-map yansıması veya gerçek su havzası çözümü değildir.
- Ağaç büyümesi deterministik ölçek ve renk kullanır; benzersiz sap/yaprak sprite aşamaları ayrı bir görsel paketle sonraki turda iyileştirilebilir.
- Mevcut 10 NPC, vaaz sözlüğü, kayıt dosyası ve diğer oyun repoları korunur.
- Windows/Godot 4.7.1 gerçek oynanış PASS, kullanıcı bilgisayarında test edilene kadar **beklemede**.
