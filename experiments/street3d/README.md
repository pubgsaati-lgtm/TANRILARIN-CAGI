# 3D sokak / Trellis denemesi

Güncel sahne: realistic_street.gd. Ana köy ve normal oyun kayıtları değişmez.
SOKAK_3D_DENE.bat masaüstü sürümünü açar; yan panel sürümü tools/build_web.py ile hazırlanır ve tools/serve_web.py ile 127.0.0.1:8766 adresinde sunulur.

## Kontroller
- Sol tık: engellerin etrafından hedefe yürü. Kapı önüne tıklama: yaklaşınca içeri gir.
- E: yakındaki eve gir / içeride etkileşim. Çıkış aynı kapıya döndürür.
- WASD hareketi kapalıdır; ev içinde de sol tıkla yürünür.
- Tekerlek: yalnızca 22 ve 18 birimlik iki yakınlık seviyesi.
- Q/Z: kamera dönüşü. N: gündüz/gece.
- Hava menüsü: açık, bulutlu, yağmur, sağanak, fırtına, gök gürültülü fırtına.
- Fırtınada şimşeği deneme ve ses açma/kapatma düğmeleri bulunur.

## İçerik
16 gerçek Trellis bina modeli: ev1–ev10, han, dergâh, balıkçı, şifahane, kilise ve kilise2.
Kaynak: denemetheotown/tools/blender/models. Orijinaller değişmeden kopyalanır.
Model dokuları GLB dosyalarının içindedir; boyut ve zemin hizası çalışma sırasında ayarlanır.
Önceki prosedürel evler aktif sahnede kullanılmaz.
Köprü/sur/kuleler ile arazi dokuları theotown paketindedir.
Ev içleri mevcut 2D sistemdir; ilk ev Toolkit düzenini okur, diğerleri deneme iç mekânlarına bağlanır.
Dışarıdaki Kurucu mevcut sekiz yönlü animasyonları kullanır.
Bu sürüm kalıcı kayıt yazmaz. Düzenlemeler oturumla sınırlıdır.

Yağmur dış sahnede parçacıklarla çizilir. İçeri girince dış parçacıklar gizlenir;
iç mekânın mevcut pencere/balkon hava sistemi kullanılır, dış sesler kısılır.
Gök gürültüsü şimşekten sonra gecikmeli çalar. Açık havaya geçiş bekleyen fırtına sesini iptal eder.
Web sürümü Compatibility, masaüstü Forward+ kullanır; görüntü birebir aynı olmayabilir.

## Kontrol
Godot --headless --path . --script experiments/street3d/walk_test.gd -- --realistic

16 iç mekân gidiş-dönüşü, bina çarpışmaları, fare rotası, WASD'nin kapalı olması,
zoom sınırları ve altı hava durumunun geçişleri denetlenir.


## Ana köy (3D)

`ANA_KOY_3D.bat` normal başlangıç ekranını açar. Yeni Oyun / Oyun Yükle artık `main_village.tscn` üzerinden gerçek Game/LifeSystem verilerini 3D gösterir. `SOKAK_3D_DENE.bat` ayrı görsel deneme olarak kalır.

- Karakuyu: Toolkit bina konumları, 10 mevcut hanenin kimliği, işyerleri, mülkiyet ve iç mekân kayıtları kullanılır. 27 bina modeli; hizmet kapıları bağımsız erişim noktalarıdır.
- Sol tık yürür; köylüye tıklamak yanına götürüp yakınken etkileşim panelini açar. Kapıya tıkla veya yakında E kullan. Özel evlerde davet/kapıyı çalma kuralları geçerlidir.
- I çanta, J topluluk, B kitap; Q/Z kamera; tekerlek 18–22 zoom. N zamanı sıradaki gece/gündüze simülasyon üzerinden ilerletir (sadece görsel filtre değildir).
- Hava başlangıçta gerçek mevsimden gelir. Menü seçimi açık hava geçersiz kılmasıdır; Mevsime dön doğal iklimi geri getirir. Şiddetli hava NPC rutinlerine aktarılır.
- Kayıtlar normal oyunun yuvasına yazılır. Tarayıcı kayıtları tarayıcı depolamasındadır; masaüstü kayıtları otomatik tarayıcıya taşınmaz.
- Bölge değişince görünüm yeniden oluşturulur; mevcut oyun durumu aktarılır.

Web: `python experiments/street3d/tools/build_web.py --village`; ardından `python experiments/street3d/tools/serve_web.py`.
Test: Godot `--headless --path . --script experiments/street3d/main_village_test.gd`.
