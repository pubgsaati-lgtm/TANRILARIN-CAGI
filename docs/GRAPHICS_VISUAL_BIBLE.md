# TANRILARIN ÇAĞI — Görsel Kimlik ve Grafik Dalı V1

## Ana karar

Bu çalışma **yalnızca Tarikat Evi iç mekânını değil, oyunun TAMAMINI** kapsar: köy, mahalle, yollar, orman, göller, maden, tarla, mezarlık, evlerin dış cepheleri ve içleri, mescit/dergâh/tekke, NPC sprite/animasyonları, gece-gündüz, yağmur-kar, UI ve etkileşim efektleri.

**Referans estetik:** karanlık-fantastik, sıcak mum ışıklı, el boyaması hissi veren ayrıntılı 2D izometrik/3-4 açı diorama. Oyuna özel özgün assetler kullanılmalı; referans görsel doğrudan sprite sheet olarak kopyalanmamalı.

## Dal ve güvenlik

- Astra: `main`, yaşam simülasyonu, NPC, ekonomi, mekanik ve veri modelleri.
- Biz: `graphics-painterly`, grafik assetleri, görsel katmanlar, ışık/shader, sprite, animasyon ve UI sunumu.
- `main` üzerinde görsel çalışma YOK. Eski oyun dosyalarını, kullanıcı save dosyalarını ve mevcut assetleri silme.
- Ortak `Game.gd`, `World.gd`, `Villager.gd`, `V07Home.gd` dosyalarını olabildiğince değiştirmeden, bağımsız render bileşenleri ve açık entegrasyon arayüzü kullan. Yeni main güncellemelerini kontrollü eşle.
- Godot Windows gerçek testinden geçmeden PASS yazma.

## Tüm dünya için tek sanat standardı

1. Kamera: şu anki `Camera2D` dünya zoom'u 1.30; ölçek ve yürüme mesafesi korunur. Yerleşim koordinatları ve çarpışma yalnızca görsel iyileştirmeden etkilenmez.
2. Stil: koyu petrol/füme gölgeler, sıcak altın mum ve fener aydınlatması; toprak, kiremit, eski ahşap, eskitilmiş taş; okunabilir orta-yüksek kontrast.
3. Doku: 2D painterly pixel dokusu, tutarlı kontur kalınlığı ve materyal ayrımı. Nearest/linear örnekleme **asset sınıfına göre** seçilir; mevcut 4x4 frame sprite'ların kesimi bozulmaz.
4. Mimari: bütün bina türleri aynı açı ve ölçeği korur. Duvar/çatı oyuncuyu kapatmamalı; kapı-yol-çarpışma korunur.
5. Işık: köy fenerleri, pencere ışıkları, ev içi kandil/mum, ocak, gündüz/akşam/gece. 2D PointLight2D + CanvasModulate temeli üzerinden tek bir renk sıcaklığı ve flicker standardı.
6. Çevre: yol/zemin katmanı, ot/çalı/ağaç, su kıyısı, mevsim örtüsü, maden kayaları, mezartaşları; uygun occlusion ve zemin contact shadow.
7. NPC: yetişkin/çocuk ölçü tutarlılığı, 4 yön/8 yön sprite kararı mevcut hareket motoruyla uyumlu verilecek; yürüme, oturma, çalışma, ibadet, vaaz, cenaze animasyonları.
8. UI: siyah-altın gotik tema, okunaklı metin, yalnızca anlamlı ikona vurgu, aynı panel ve tooltip standardı.
9. Performans: ekran dışı efekt azaltımı, gereksiz dinamik ışık çoğaltmama, atlas/texture cache, küçük ve büyük kamera zoom testleri.

## Mevcut koddan tespit edilen görsel dayanaklar

- `scripts/World.gd`: Sprite2D arazi/yerleşim, CanvasModulate, PointLight2D; yeni mahalle basit `draw_rect` ve `draw_circle` ile gösteriliyor.
- `scripts/CottageInteriorArt.gd`: duvar/yer/halı ve mobilyalar çoğunlukla procedural `draw_rect` ve `draw_polyline`.
- `scripts/CottageExterior.gd`: procedural bina dışı + PointLight2D lamba.
- `scripts/Player.gd`, `scripts/Villager.gd`: mevcut 4x4 sprite grid, fizik ve NPC state'e dokunmadan görseller değiştirilmeli.
- `scripts/V08Skin.gd`: siyah-altın tema.
- Bu temel görselleştirilebilir, ancak referans kalitesi için ayrı materyal/asset üretimi ve Godot sahne testi gerekecek.

## Art üretim sırası — dikey kesit, sonra tüm oyun

**A — Tarikat Evi kalite vitrini:** zemin/duvar/halı, yükseltilmiş sohbet minderi, kitaplık, kandil, sancak, 6–12 cemaat minderi, oturma yönleri, temiz diyalog HUD, sıcak atmosfer. Art ve davranış ayrıdır; mevcut E/WASD/F etkileşimleri bozulmaz.

**B — Tüm bina kütüphanesi:** normal ev, köy evi, mescit, dergâh, tekke; ortak duvar/kapı/çatı/zemin modülleri ve her türün özgün dekor/ışığı.

**C — Dış dünya:** Karakuyu merkez ve doğu mahalle, sonra Şile; taş/toprak/çim/yol, köprü/su, orman, maden, tarla, mezarlık, meydan, dükkânlar; kapı ve AStar sınırları korunur.

**D — Karakterler ve eylemler:** yeni oyuncu/NPC sprite seti, kadın/erkek/çocuk varyantları, giyilebilir tarikat kıyafeti, oturma, ibadet, taşıma, çalışma, konuşma ve cenaze pozları.

**E — Ortak atmosfer:** gündüz-gece ışık, hava ve mevsim, sıcak/soğuk iç-dış alan, fener efekti, yangın ve büyü ışığı, contact shadows.

**F — UI, polish ve optimizasyon:** profesyonel siyah-altın HUD, ibadet/toplantı yerleşimi, NPC diyalogları ve görev ekranı; çözünürlük/zoom/FPS testleri.

## Kabul koşulları

- 1280×720 ve 1920×1080 ekranlarda okunabilirlik, kamerada yakın/uzak zoom.
- Gündüz/gece ve farklı havalarda asset netliği, ışık taşması, gölge doğruluğu.
- NPC'nin duvar/halı önünde/arkasında doğru çizilmesi; kapı hotspotları, AStar, çarpışma ve UI butonları eskisi gibi çalışmalı.
- NPC/oyuncu animasyonlarında kare kesimi, ayak-gölge hizası ve yön hatası olmamalı.
- İlgili testler ve Godot import geçmeli; Windows oyuncu testi ayrı doğrulanmalı.
- Main'den aktarım ancak karşılaştırma, çakışma incelemesi ve kullanıcı testi sonrası yapılmalı.

## Önemli ayrım

Bu dosya grafik dönüşümünün **tasarım standardıdır**, henüz yeni yüksek detaylı sprite/assetlerin yapıldığını veya oyuna işlendiğini iddia etmez.
