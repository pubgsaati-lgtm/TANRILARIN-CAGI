# TANRILARIN ÇAĞI · Ev / kapı / iç mekân ilk testi
**Çalışma dalı:** main. Bu editör geliştirmesi eski kayıtlara, graphics-painterly dalına ve Godot sahnelerine doğrudan dosya silme işlemi yapmaz.

## PNG'ler nereye?
Godot projesi kökü (project.godot'un olduğu yer):
`assets/custom/tanrilar/`
Bu klasöre RAR içinden **çıkarılmış PNG dosyalarını** kopyala. RAR'ın veya zipin kendisini atmak PNG taraması değildir.
`assets/custom/tanrilar/` dışında kalan PNG'ler de `assets/` altında otomatik görülür.
Node sunucusu her `GET /asset-index` isteğinde dosya listesini yeniden okur: önbellek yoktur. Map Studio sayfa açılışında otomatik çağırır, İç Mekân Studio da açıldığında çağırır. Dosya ekledikten sonra “Asset klasörünü tekrar tara” / “Assetleri yenile” ile yeniden oku.

## Toolkit'i başlat
Oyun `project.godot` kökünde terminal: `node tools/asset-studio.cjs`
Tarayıcı: `http://127.0.0.1:8765/toolkit/bridge.html`
`file://` ile çift tıklamak veya Github'daki HTML sayfasını doğrudan açmak asset-index API'sini çalıştırmaz.

## İlk evi çizelim
1. `Karakuyu` seç; PNG kütüphanesinde ev görselini seç.
2. `Seçili PNG ile test evi + kapı ekle` tuşunu kullan. Haritada **test_ev_...** binası + **kapı_...** E hotspot'u doğar.
3. Seç/taşı ile evi oynat: bağlı hotspot da birlikte hareket eder. Kapıyı istersen ayrı taşı; evi silersen bağlantılı hotspot da editör taslağından çıkar. Kapının yerini gerektiğinde ayrı taşı. Hotspot'u gerçek eve en fazla 190 dünya birimi yakın tut. Düğmeyle sil, Ctrl+Z/Y ile geri/ileri al.
4. Ev işlevi *Gerçek satılık ev* ve fiyat **5 altın**. İlk oyunda oyuncunun 16 altını var; döşeli satın alma 5 + 9 = 14, döşemesiz 5.
5. `Seçili evin iç mekânını düzenle` bağlantısından **aynı evin** oda editörünü aç. Kitaplık/halı/masa görsellerini ayrı seçip yerleştir. Oda ID: `karakuyu.toolkit_test_ev_... `. İç mekân dekoru o oda ID ile otomatik yüklenir.
6. Haritada `V2 paketi indir`, iç mekânda `Bridge paketini indir`. Her iki belgede de “doğrula” hatasız olmalı. **Bunları Windows'taki oyuncu kayıtlarıyla karıştırma.** Toolkit kurucu `tools/install-bridge.cjs` revizyonlu paketleri oyun kapalıyken yedekleyerek uygular; yükleme/kurma sırasında mevcut diğer oda/köy verilerini yanlışlıkla değiştirmemek için içerikleri kontrol et.
7. Godot 4.7.1 oyunu aç. Eve E hotspot'tan yaklaş. Satın alınmadıysa E mülk ekranını açar; al. Sonra tekrar E evin bağımsız `V07Home` iç mekân görüntüsünü açar. Burada dışarıyla aynı sahne koordinatında dolaşmak yerine ayrı interior UI/oda planı vardır; `interiors.json` oda kimliğiyle ilişkilidir.
8. Çıkış, eşya etkileşimleri ve tekrar giriş; kaydet/yükle sonrası mülk ve iç düzenin korunması kontrol edilmeli.

**Sınır:** Bu bir ayrı Godot map.tscn üreten Wanderer tarzı tam harita editörü değildir. Dış dünya E hotspot → gerçek mülkün iç mekân UI sahnesi üzerinden geçer. Sonradan oda duvarları/mobilyaları, 2D ışık ve etkileşimler `interiors.html` ile ayarlanır; ayrı yeni oyun haritası için başka entegrasyon gerekir.
**Gerçek test:** Godot/Windows üstünde son kalite ve fizik kontrolleri henüz PASS ilan edilmedi.
