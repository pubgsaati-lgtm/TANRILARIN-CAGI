# Main görsel uyarlaması — 20 Ekim 2026

Bu değişiklik mevcut oyunun üstten eğik 2D görünümünü korur. Visual Engine'in haritası, sekiz yönlü karakter motoru, envanter modeli veya yeni oyun döngüsü main'e taşınmaz.

## Taşınan görsel parçalar

- `graphics-painterly` dalının `5c68334f150923534cc724083d77082537e82755` commit'inden çimen, taş, çamur, ahşap, duvar, halı PNG'leri; yüzey normal/AO/roughness haritaları; ağaç, bitki ve kandil görselleri.
- `surface.gdshader`: mevcut iklimin ıslaklık/kar değerlerini okuyan 2D yüzey tepkisi. Normal/AO/roughness yükseklik tahminidir, 3D PBR veya gerçek yansıma değildir.
- `atmosphere.gdshader`: mevcut sis yoğunluğu ve rüzgârını kullanan ekran uzayında hareketli sis. Açık havada tamamen gizlenir; HUD girişlerini engellemez.
- Yumuşak `PointLight2D` ışıkları ve PCF5 gölgeleri. Ev kandili kendi kapalı gölge poligonundan hariç tutulur.
- İç mekânlarda mevcut dikdörtgen zemin/duvar/halı alanlarına yeni malzemeler ve yumuşak sıcak ışık çizimi.
- Main'in kamera açısı için yeni önden görünen altı bina PNG'si. Kapılar çizimin merkezine göre değil, `anchors.json` içindeki gerçek kapı noktalarına göre eski dünya konumlarına oturtulur.

İzometrik elmas oda/harita geometrisi ve eski izometrik bina atlasları aktarılmadı. Eski assetler silinmedi.

## Korunan sistemler

`Game.gd`, `Player.gd`, `Villager.gd`, `ClimateController.gd`, `DayNightController.gd`, kayıt şemaları ve NPC kararları değiştirilmedi. Hareket, dört yön/dört kare sprite düzeni, hitbox'lar, navigasyon, ev girişleri ve çalışma noktaları korunur. HUD ve çanta işlevleri mevcut sistemde kalır. Bu geçiş tüm karakterleri veya her küçük dekoru yeniden çizmez; bazı mevcut karakter/nesne görselleri önceki sanat stilindedir.

Genişleyen haritanın inşaat alanı çerçeveleri yeni zeminin üzerinde tutulur. Oyuncunun evi başka bir yapı türüne yükseltildiğinde mevcut yükseltme görselleri ve mantığı kullanılmaya devam eder.

## Yeni bina sanatının kaynağı

Araç: yerleşik `image_gen`, şeffaf 1536×1024 atlas. Kaynak `assets/visual/sources/front_buildings.png`; kesimler ve kapı noktaları `assets/visual/buildings/anchors.json`.

İstem: “Six separate medieval Anatolian dark fantasy buildings, 3 columns × 2 rows, transparent background. Non-isometric top-down oblique JRPG orthographic camera; front wall faces viewer, horizontal wall/roof edges horizontal, vertical posts vertical, roof top visible from above. Painterly pixel art; weathered grey stone, dark oak, slate roofs, amber windows. Cottage, forge, inn, textile merchant, chapel, thatched farmhouse. Complete buildings with central front doors, generous gutters; no text, people, scenery, UI or ground shadow.”

Taşınan malzeme/bitki görselleri önceki Visual Engine çalışmasında aynı yerleşik araçla üretilmiştir. Karakter veya Flare atlasları bu uyarlamaya kopyalanmadı. Atlası kesme ve kapı koordinatı kaydı teknik paketleme işlemidir; yeni PNG sanatı programatik dikdörtgenlerden üretilmemiştir.

## Doğrulama

Godot **4.7.1.stable.official.a13da4feb**, Windows GL Compatibility, AMD Radeon RX 9070 XT.

- 94 mevcut + 2 yeni Godot testi: **96/96 PASS**.
- Import, 120 kare ana sahne açılışı ve 6 Node test script'i dahil tam koşu: **104/104 PASS**.
- Son inceleme düzeltmelerinden sonra 12 ilgili test, import ve açılış: **14/14 PASS**.
- Gerçek GPU'da gündüz, gece, ıslak zemin, sis, ev dışı ve ev içi görüntüleri üretildi; çıkış 0, hata yok.
- Testler ayrı `.test-profile/` dizinleri kullanır; mevcut kullanıcı kayıtları yüklenmez/silinmez/taşınmaz.

Tekrar çalıştırma:

```powershell
.\tools\RunVisualRegression.ps1 -GodotExe "C:\Godot\Godot_v4.7.1-stable_win64.exe" -RunName main-visual-check
```

Görsel kontrol: ayrı test profili ile `Godot --path . --script tests/PreviewMainVisual.gd`. Görüntüler ve loglar `.test-runs/` altında oluşur; test profilleri ve çıktı görüntüleri Git'e eklenmez.
