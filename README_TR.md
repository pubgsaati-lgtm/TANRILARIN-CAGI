# TANRILARIN ÇAĞI — ASTRA TABANLI V0.9 / GOTİK HUD

**Yeni örnek ev — taş ve ahşap:** H → Ev & Yaşam ile mevcut bedellerle satın al (12 altın) veya inşa et (10 odun + 5 taş). Meydanın güneydoğusundaki yeni cephe, fiziksel çarpışma, NPC yol engeli ve sıcak pencere ışıklarıyla görünür. Kapıya önden yaklaşınca E → Eve gir çıkar. İçeride WASD/oklarla yürü, yakındaki yatak/koltuk/masa/ocak/sandık/kitaplığı E ile kullan. Koltuktan E veya yürüyerek kalk; F ile düzenleme moduna geç, eşyayı sürükle, R ile döndür. Kapıyı ve diğer eşyaları kapatan yerleşimler geri alınır. ESC veya kapıda E ile dışarı çık; düzenleme modunda ESC önce yürümeye döner.

Eski eşya düzenleri ve bilerek boşaltılmış evler korunur. Ocak bir odunla yanar; uyku ve dinlenme mevcut zaman/maliyet kurallarını kullanır. Sandık kapağı açılır ve mevcut kaynak toplamları gösterilir; ayrı depo/transfer sistemi henüz yoktur. Alışveriş, açlık/susuzluk, NPC evi bağışı ve tapu devri bu örnek evin kapsamına dahil değildir. Sabit `karakuyu.founder_home` kimliği ve ayrı eşya kaydı ileride mülk bağlantısı için başlangıçtır; tamamlanmış tapu sistemi değildir.

Ev görselleri `scripts/CottageExterior.gd` ve `scripts/CottageInteriorArt.gd` ile çizilir; harici ücretli asset gerekmez. `tests/CottageTest.gd` ve `tests/CottageInteractionTest.gd` hareket/çarpışma/E etkileşimlerini, eşya düzenlemeyi ve gerçek kayıt-yüklemeyi sınar. `tests/PreviewCottage.gd` görsel kontrol için `.test-runs/cottage-*.png` üretir.

**Kompakt siyah-altın HUD:** İnce kaynak/saat şeridi, kurucu portresi ve sağlık/yorgunluk göstergeleri, seçili NPC portresi ve sosyal değerleri, ikonlu eylem çubuğu. Sağdaki görev kartı aktif ayin sırasında sıradaki adımı veya bekleme süresini gösterir. Mana mekaniği korunur; yorgunluk, mevcut güç değerinin ters gösterimidir (100 − güç).

**Ekran uyumu:** Kitap, büyü seçimi ve J → Katalog / Ayin aynı siyah-altın tema ve kategori ikonlarını kullanır. Sağ üst sürgü simgesi yönetim çekmecesini açar: mürit seçimi, kaynak görevleri, inşaat, kayıt/yükleme, hız ve açılıp kapanabilen mini harita buradadır. Harita çizimleri ve oyun kuralları değiştirilmedi. Bildirimler kısa süre görünür; geçmiş J → Günlük / Vaaz bölümünde takip edilir.

**HUD testi:** `tests/RunContent.ps1 HudLayoutTest` veya tam paket için `V08_TEST.ps1 -GodotExe C:\Godot\Godot.exe`. `tests/PreviewHud.gd` görsel kontrol betiği HUD, kitap, katalog ve örnek ayin durumunun PNG görüntülerini `.test-runs` içine üretir; örnek durumlar kayıt dosyasına yazılmaz.

**Yeni:** J → Kehanet / Ritüel. Gerçek hava ile sınanan kehanetler ve mekân/saat/adak/katılımcı seçilen ritüeller. [Kullanım ve kurallar](docs/KEHANET_RITUEL.md).

**İçerik kataloğu güncellemesi:** J → **Katalog / Ayin**. Yedi kehanet, isimli tarifler, ayrı kurban/katılımcı rolleri, şekil çizme ve mum yakma dahil sıralı ayinler; büyü, malzeme ve adak örnekleri. JSON paketleriyle genişletme için [Türkçe TXT kılavuzu](ICERIK_EKLEME_KILAVUZU.txt) ve `content/examples/zz_demo.json` dosyasını kullanın. 1000 tanımla yükleme testi vardır; 1000 hazır içerik üretilmemiştir.

**Ana oyun temeli:** Astra'nın TANRILARIN-CAGI-V08.zip paketi. Üzerine gotik HUD, iki sayfalı kitap editörü ve yeni Godot smoke testi eklendi. GitHub `main` bu birleşimdir; önceki oyun `backup-pre-astra-v08` dalında korunmaktadır.

**Kontroller:** B kitap; T tarikat; R büyü; H ev; V vaaz; Q saldır; G blok; X yatıştır; J topluluk/konsey; sağ üst sürgü simgesi yönetim. Alt sağdaki Katalog / Ayin düğmesi doğrudan kataloğu açar. Oyuncu testleri için `V09_TEST.bat`, oyun için `OYNA.bat`.

**Doğrulama (20 Ekim 2026):** Godot 4.7.1 Windows üzerinde 21 test betiği, import ve ana sahne açılışı geçti. 1000 karışık katalog tanımı yükleme/filtreleme testi, kritik ayin adımlarında gerçek kayıt/yükleme, HUD canlı veri/yönlendirme/taşma testleri, örnek evin fiziksel çarpışma/E/yerleşim/kayıt testleri ve 1280×720 görsel kontrolü yapıldı. Hata durumunda `.test-runs` içindeki logları paylaş.

---

# TANRILARIN ÇAĞI — KARAKUYU / Godot Pixel V0.1

**Ayrı ve düzenlenebilir Godot 4 projesi.** Hedef: Godot 4.7.x (GDScript, 2D, GL Compatibility, Windows PC). 

**Arşiv notu:** Aşağıdaki V0.1 açıklamaları ilk sürüme aittir. Güncel test durumu sayfanın başındadır.

## 1 — Açmak / Oynamak

1. ZIP dosyasını **tamamen çıkar** (ZIP içinden doğrudan açma).
2. Godot 4.7.x Project Manager > **Import** > paketteki `project.godot` dosyasını seç.
3. Assetlerin ilk içe aktarımını bitirmesini bekle. **F6 değil F5** ile ana sahneyi başlat.
4. **WASD / yön tuşları:** hareket. **V:** olduğun yerde vaaza başla. **1 / 2 / 3:** vaaz veya ziyaretçi cevaplarını seç. **E:** yakındaki köylüyle konuş. **Fare sol tık:** NPC bilgilerini sağ panelde göster.
5. Vaaz başlamasıyla NPC'ler animasyonlu yürüyerek yaklaşır. 5 gerçek saniye toplanmalarını izle; üç farklı öğreti sözü seç. Beğenmeyen bazı köylüler ayrılabilir.
6. Sonraki vaaz için en az **6 oyun saati** geçmeli. +1 Saat / +1 Gün / 1×-4×-12× düğmeleri var.
7. Birkaç vaazdan sonra bir köylü seni bulup konuşabilir. Cevaplara bağlı olarak **MÜRİT** olabilir; sağ mürit listesinden görev ata.
8. **Kaydet/Yükle:** Godot'un `user://tanrilarin_cagi_godot_v01.json` alanına kaydeder. HTML'nin tarayıcı kaydına dokunmaz.

## 2 — Bu Godot sürümünde bulunanlar

- Büyük, özgün 2D piksel köy tabanı, modüler ev/orman/çeşme/sahne, gece/akşam renkleri ve gece meşale ışıkları.
- 4 yön x 4 kare sprite sheet; WASD hareket ve vaaz sırasında karakterin yerinde kalması.
- 30 tanımlı NPC: yaş, meslek, gelir, günlük değişen cüzdan, aile, karakter özelliği, güven, ilgi, şüphe, dinlenen vaazlar.
- Saat, 360 günlük yıl, 4 mevsim, yağmur/kar koşulları; kışın açık havada sıfır dinleyici.
- Üç aşamalı canlı vaaz. Dinleyici yürüyerek gelir, sözlere tepki verir, bazen kalabalıktan ayrılır; bir sonraki vaaz 6 saat sonra.
- İlk iki/çoklu vaaz sonrasında kendi isteğiyle yaklaşabilen NPC ve üç seçenekli özel konuşma; eşik sağlanırsa mürit olur. **Sabit '15 vaaz zorunlu' kuralı yok.**
- Mürit görevlerinin ilk prototipi: odun/taş üretimi için haritada iş alanına giderler. Bağışlar gönüllüdür ama kutuyla dinleyici arası yürüme animasyonu **henüz yok**.
- Odun ve taştan **sunak inşa etme** (18 odun + 12 taş). Sunak tamamlandığında haritaya eklenir.
- Farklı mesleklerin maaşı ve günlük yaşam giderlerinden oluşan basit, değişen NPC ekonomik durumu.
- Ayrı Godot JSON save/load sistemi.

## 3 — Bilerek sonraya bıraktıklarımız

- 3/4 açıdan detaylı karakter ve dekor animasyonlarının tümü, ev satın alma ve gerçek yürünebilir iç mekân.
- Oturma/ayakta vaaz dinleme, megafon/ses kristaliyle duyulma, kişiye özel diyalog havuzları.
- Müritlerin fiziksel odun taşıması / bağış kutusuyla tek tek yürüyerek para toplaması, tam inşaat iş akışı.
- İllüzyon, gerçek büyü, ritüel ağaçları, rakip inançlar, mezhepler, geniş dünya.
- Ticari kalite Graveyard Keeper ayrıntısında sprite tasarım revizyonu. Şimdilik **bağımsız üretilmiş pixel-art placeholder seti** kullanılır; başka oyunun sprite'ı/asset'i kopyalanmadı.

## 4 — Proje ağacı

```text
project.godot              Godot import dosyası
scenes/Main.tscn          Ana sahne
scripts/Game.gd           Simülasyon, vaaz, diyalog, HUD, save/load
scripts/World.gd          Köy yerleşimi, çarpışma, gün ışığı
scripts/Player.gd         Karakter kontrolü/kamera/sprite
scripts/Villager.gd       NPC hareketi, animasyon ve konuşma baloncuğu
assets/                    Orijinal PNG sprite ve zeminler
HTML_V0_2_KORUNAN/        Değiştirilmeden saklanmış eski HTML oyunu
tools/generate_assets.py  Özgün pixel-art varlıkları yeniden üretir
tools/make_preview.py     SAHNE_ONIZLEMESI.png oluşturur (gerçek ekran yakalaması değil)
tools/validate_project.py Dosya/sprite bağlantıları statik denetim
tools/WINDOWS_GODOT_TEST.bat  Windows'ta isteğe bağlı Godot test yardımcısı
docs/                     Plan, test raporu ve örnek sahne önizlemesi
```

## 5 — Güvenlik / Koruma

Bu **yeni bağımsız proje klasörüdür**. KÜL-YEMİNİ, PARSEL, herhangi bir GitHub repo/dal, main/test/godottest ve orijinal HTML V0.2 dosyası değiştirilmedi. Godot oyunu HTML'yi açarak çalışmaz; sistemler GDScript ile **yeniden uygulanmıştır**, bir kod dosyasını otomatik çevirmiş gibi düşünme.

## 6 — Oyuncu testi için kontrol sırası

1. Editöre import edip F5 bas. Godot Output'ta kırmızı parser hatası var mı?
2. WASD ile köyde gez, evlerin içinden geçilebiliyor mu?
3. Sabah açık havada V'ye bas. NPC'ler yürüyerek geliyor mu? 3 tur söz seçilebiliyor mu?
4. Vaaz bittikten hemen sonra V tekrar çalışmamalı. +1 Saat düğmesiyle altı saat tamamlanınca yeniden başlasın.
5. Birkaç vaazdan sonra bir NPC yaklaşsın; üç seçenek arasından konuş. Mürit paneli güncellensin.
6. Mürit seçip oduna ata; saatler geçince odun artsın. Yeterli kaynakla sunağı inşa et.
7. +1 Gün ile 275. gün civarına geç; kışın açık hava vaazında kimse gelmesin.
8. Kaydet / Yükle; kaynaklar, NPC ilişkileri, para, saat ve inşa durumu aynı kalsın.

Başarısız bir adımı ve Godot Output satırını paylaşırsan sıradaki düzeltmeyi onun üzerine yapabiliriz.
