# TANRILARIN ÇAĞI — GRAFİK V0.1 / Kontrol rehberi

**Çalışma dalı:** `graphics-painterly`. Astra'nın `main` dalına hiçbir değişiklik aktarılmadı.

## Bu teslimde gerçekten değiştirilenler

- **İç mekân (`scripts/V07Home.gd`):** `scripts/graphics/PainterlyInteriorPass.gd` üzerinden sabit ahşap/zemin dokuları, duvar bandı, özel bina türlerinde lider kürsüsü ve büyük halı, duvar sancağı, işlemeli paneller, mum/kandiller, dinamik hafif ışık halkaları ve kenar vignette.
- **Dış cephe (`scripts/CottageExterior.gd`):** `PainterlyExteriorPass.gd` üzerinden tüm beş bina türünde çatı, taş duvar, kapı, bitki ve lambaların görsel detayları.
- **Açık dünya (`scripts/World.gd`):** `PainterlyLandscape.gd` çocuk düğümü ile köy meydanında taş dokusu, ot/zemin varyasyonu ve açılabilir doğu mahallesinde taş yol / parsel kenarı detayları.
- **Önizleme (`tests/PreviewPainterly.gd`):** 2 dış dünya görüntüsü + 5 bina iç mekânı PNG yakalama denemesi.

Bu teslim **yeni NPC sprite seti, el çizimi ayrıntılı atlas, 2D normal map veya örnek resimdeki izometrik odanın aynısı değildir**. İlk katman kalite/entegrasyon prototipidir.

## Güvenli deneme sırası (Windows, GitHub Desktop)

1. Oyun açıkken kaydını yedekle. Godot'un kendi save dosyalarını ve klasörlerini silme.
2. GitHub Desktop'ta `TANRILARIN-CAGI` deposunu seç; **Fetch origin**, sonra **Current Branch → graphics-painterly** seç.
3. Godot Project Manager ile aynı projenin `project.godot` dosyasını import et. F5 ile normal oyunu aç.
4. Önce **köy meydanının taş dokusunu ve ev cephesindeki lambaları** gör.
5. Evine gir, `I → Yerleşim` üzerinden bina türünü **dergâh/tekke** yapabiliyorsan büyük halı/kürsü/sancağı da kontrol et. Eşya değişiminde eski kayıtların güvenliği korunmalı.
6. Bir oda içinde yürüyüş, F eşya düzenleme, E eşya etkileşimi, kapı ve NPC misafir hareketlerini dene.
7. Doğu mahalleyi açtıysan yeni taş yolu ve mevcut evlerin çarpışmalarını dene.
8. Sonucu bizimle ekran görüntüsü + Godot Output satırlarıyla paylaş. Grafik dalında düzenlemeyi sürdürelim.

### Geliştiriciye yönelik, isteğe bağlı PNG önizleme

Godot'un **grafikli sürümü** ile `tests/PreviewPainterly.gd` çalıştırılır; `--headless` kullanılmaz. Godot proje dizini içindeki `.test-runs/painterly-*.png` dosyaları oluşur. Test, ana oyuncu kaydına yazmayı amaçlamaz. Ayrı geçici APPDATA ve LOCALAPPDATA kullanmak daha güvenlidir.

Beklenen görüntü adları:

- `painterly-village-before.png`
- `painterly-village-east.png`
- `painterly-interior-house.png`
- `painterly-interior-village_house.png`
- `painterly-interior-mescit.png`
- `painterly-interior-dergah.png`
- `painterly-interior-tekke.png`

## Ne korunmalı?

- Yürüme / çarpışma, AStar, NPC pathfinding.
- Mevcut ev mobilyaları ve F ile düzenleme.
- E ile yatak, kapı, sandık, ocak ve kiler etkileşimi.
- `main` dalı, `test` gibi diğer depolar/dallar, oyuncu kayıtları.
- Main'den gelen Astra özellikleri yalnız kontrollü karşılaştırmayla alınacak.

## Doğrulama durumu

GitHub'da dosya varlığı ve ayrı dal karşılaştırması kontrol edildi. **Bu çalışma ortamında Godot çalıştırıcısı olmadığından Godot import, görsel ekran görüntüsü, FPS ve Windows oyuncu testi henüz PASS değildir**. Kullanıcı Windows ekran görüntüsüyle birlikte gözle kontrol edecek.

## Sonraki gerçek grafik aşaması

1. Özgün painterly pixel sprite/atlas üretimi: halı, ahşap, taş, duvar, kandil, pencere, bitki, çatı.
2. 3/4 açı mimari, çatı/yaprak ön-arka ve karakter ölçeği standardı.
3. Gündüz/gece ve iklim için tek renk/ışık pipeline.
4. NPC'lerin oturma/vaaz/ibadet/çalışma animasyon seti.
5. Harita/NPC/asset görsel kataloglarını KARAKUYU STUDIO Toolkit'e bağlama.
