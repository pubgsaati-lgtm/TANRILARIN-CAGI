# TANRILARIN ÇAĞI — ASTRA TABANLI V0.9 / GOTİK HUD

## Yaşayan Dünya 2 — günlük eylemler ve bağlantılar

Gerçek stoktan kahvaltı, dükkân yanında NPC alışverişi, günlük sosyal yakınlık,
beş sonuçlu söz/görev türü, şifaya yakın tanıklık ve basit eylem hareketleri eklendi.
**I → Sözler / Görevler** ve **I → Konuşma** ekranlarından erişilir.
Şile/Karakuyu için renk, meslek, kültür ve ibadet saati farkları `world.json` ile düzenlenir.
**Toolkit Bridge V2:** `toolkit/bridge.html`; sürümlü paket, doğrulama, dosya yedeği ve
hatalı aktarımda geri alma. Kullanım ve sınırlar: `docs/YASAYAN_DUNYA_2.txt`.
Bu sürüm yeni yüksek çözünürlüklü sprite paketi veya baştan çizilmiş iki harita değildir.

## Yaşayan dünya — devam eden yeni paket

**Son ek:** Toolkit artık `tuning.json` üzerinden depo/hediye, defin, aile, rütbe, iş teklifi ve refakat kurallarını da düzenliyor. Altı yeni form gerçek Godot davranışlarına bağlıdır; harita/bölge çizimi veya yeni davranış grafı değildir. Ayrıntılar `toolkit/KULLANIM.txt` içinde.

Ev deposu/üretim bağlantısı, kiler, gerçek NPC stoğundan hediye, seçilebilir uyku ve toplantı alarmı; ölüm/mezar kaydı ve Cinni–İlahi güç temeli eklendi. Kitaplık/dersler, beş vakit ve maaşlı imamlık, yaş/doğum/miras, stoktan çocuk besleme, gönüllü refakat ve karşılıklı yetişkin ilişkisi bulunur. Fiziksel cenaze yürüyüşü, enkazdan depo kurtarma ve vasinin güvenli evine yerleşme bağlıdır. Özel bölgeler, koşullu olay kuralları ve mülkiyet/NPC bağlantıları mevcuttur; serbest kod üreten genel olay grafı yoktur. Önceki paket notları `docs/YASAYAN_DUNYA_UYGULAMA.txt`, güncel bağlantılar ve sınırlar `docs/YASAYAN_DUNYA_2.txt` içindedir.

## Topluluk ve yerleşim — genişleme güncellemesi

**I → Kıyafet / Ekipman, Vaaz / Takvim, İşyerleri, Yerleşim** sekmeleri eklendi. Evden ekipmanlı yayın, oturan/ayakta dinleyici, saatli toplantı, üretilebilir tarikat kıyafeti, sermaye yardımıyla NPC dükkânları ve stok/kasa ekonomisi bulunur. Yerleşim ekonomisi ayrıca etkinleştirilir. Yeni NPC'ler boş konuta yerleştirilebilir; inşaat aşamaları görünür.

**Yeni:** Gerçek doğu mahallesi ve genişleyen yürüyüş/kamera sınırı, malzeme ve ücret bekleyen işçili inşaat, NPC tapusu/aylık kira/ailece göç, otomatik yerleşen ziyaretçiler, 13 işletme türü, sınırlı kaynak tedariki ve NPC müşteriler, bağımsız topluluklara ayrılma, haftalık toplantılar, çoklu hoparlör ve içeride yardım görüşmesi.

Beş bina mevcut basit çizim tarzında dış cephe/iç plan varyantlarıdır; yüksek detaylı konseptin birebir asset kopyaları değildir. Ses üretimi Windows SAPI gerektirir; Türkçe ses yoksa varsayılan sistem sesiyle uyarılı çalışır. Güncel kullanım, modüller, içerik ekleme ve sınırlar: `docs/YERLESIM_TAMAMLAMA.txt`. Önceki paket belgesi tarihsel olarak korunmuştur.

## Uzaktan büyü ve mürit operasyonları

**I → Hedef rehberi / Uzaktan büyü:** İki köyün NPC listesinden hedef ve gerekirse ayrı mülk seç. Tanışılan kişiler için dost/düşman/mürit filtresi; büyüler için arama ve onarlı sayfalama bulunur. Evden uzaktan ayin veya gecikmeli büyü başlatılabilir. Maliyetler başlangıçta tüketilir; sonuç kaydet/yükle ile tekrarlanmaz.

**Mürit emirleri:** Hedef köydeki boşta bir müridi seçerek saldırı veya kundaklama emri ver. Kabul/ret, ihbar, hazırlık, gerçek yürüyüş (aktif köy), süreli yolculuk (pasif köy) ve dönüş/rapor aşamaları vardır. İlk saldırı emri ölümcül değildir. Tanık olayı görmekle emri vereni bilmek arasında ayrım yapar; her yangın oyuncuya otomatik şüphe eklemez.

**Operasyonlar** sekmesinden takip/iptal yapılır. Menüler zamanı durdurur; açık operasyon varken evde de saat ve ihtiyaçlar ilerler. Basit ayin çemberi/parçacık efektleri kullanılır. Tam toolkit, köyler arasında görevli göçü ve duvar görüşü raycast'i bu kapsamda yoktur. Ayrıntılar ve JSON örneği: `docs/UZAKTAN_BUYU_VE_EMIRLER.txt`. Yeni testler: `RemoteOperationsTest`, `RemoteEdgesTest`.

## Yaşayan Dünya — ilk mekanik sürüm

Bu sürüm Godot 4.7.1 Windows'ta **27 test betiği + import + ana sahne açılışı** ile doğrulandı. Alttaki örnek ev/HUD notları önceki sürümlerin kapsamını da korur.

**I → Yaşam / Çanta**: envanter, alışveriş, NPC ihtiyaçları, mülk, sonuç üreten büyüler, köyler ve toplantılar. Aynı siyah-altın arayüz kullanılır. Menü açıkken oyun durur; miktar alanından adet/yardım miktarı seçilir. Mekanikler prototip kapsamındadır; toolkit editörü bu sürümde yoktur.

- **Kasap ve pazar:** (1355,1004) ve (1450,1004) yakınında E. Et, ekmek, su ve ayin malzemelerini al/sat. Stok her gün yenilenir; uzaktan alışveriş yapılamaz. Çanta oyuncunun mevcut içerik envanteridir, ikinci bir malzeme bakiyesi değildir.
- **Ev yaşamı:** Sandık E ile gerçek koy/çıkar ekranını açar. Yanan ocakla çanta ekranından 1 çiğ et → 1 pişmiş et; 30 dakika geçer. Açlık saatte 2, susuzluk 3 artar. Pişmiş et 30, ekmek 15 açlığı; su 30 susuzluğu azaltır. Uzun süre ihtiyaçlarını karşılamamak can kaybettirir. Uyku ve yolculuk da ihtiyaçları ilerletir.
- **NPC ve vaaz:** Hasta, yaralı, yoksul veya aç NPC'lerle E üzerinden konuş; seçtiğin miktarda para/ekmek ver veya şifa uygula. “Şifa isteyen gelsin”, “Yardım isteyen gelsin”, “Para isteyen gelsin”, “Aç olan gelsin” özel çağrılardır. Gerçek dinleyicilerden uygun olanlar yürüyerek yaklaşır. Bu ifadeler üç kelimeyle de çalışır; diğer serbest vaazlar en az beş kelimedir. Olumsuz ve tırnak içinde aktarılan ifadeler çağrı yapmaz. Eşleştirme kural tabanlıdır.
- **Mülk:** Kapıda I → Mülk. Satılık ev 24 altın; sakinler tapu devrinden sonra da oturma hakkını korur. Bağış için tüm sahiplerin güveni en az 80 ve başka konutu olmalı; teklif ve kabul ayrıdır. Örnek ikinci konut Ahmet/Selim'e aittir. Ortak sahipli ev de bulunur. (1480,1400) parselinde 10 odun + 5 taşla bir günlük inşaat başlatılır. Yeni evler kendi mobilya ve sandık kayıtlarını kullanır. Eski kurucu evi satın alma/inşa davranışı geriye uyumluluk için korunur.
- **Büyüler:** I → Büyüler. Şifa gerçek hastalık/yarayı kaldırır; kalıcı sakatlık ve ölüm kalır. Yağmur başarılı olursa üç saat yağış üretir. Kâbus süreli durum ve korku etkisi taşır; fail bilinmeden oyuncuya bağlılık düşürülmez. Kara ateş ikinci onayla evi yakar, sakinleri kaçışa geçirir; kaçamayanlar yaralanabilir veya ölebilir, ailede yas oluşur. Hasarlı sahipli ev 5 odun + 2 taşla onarılır. Başarısız büyü de maliyet tüketir.
- **Köyler:** (1250,1500) güney çıkışında E → Köyler. Karakuyu ve altı NPC'li Şile ayrı yerleşim, nüfus ve kayıt taşır; aynı görsel assetler yeniden kullanılır. Yolculuk 120 dakika. Çatışma veya aktif ayin sırasında yapılamaz. Bu sürüm on harita içermez.
- **Haberleşme:** I → Toplantı. Miktar alanı kaç saat sonra toplanılacağını belirler. Planlamadan sonra ayrıca 2 altına haberci gönder; ulaşması 120 dakika. Geç ulaşan davet katılım sağlamaz. Mevcut köyde müritler yürür, diğer köyde katılım özetlenir. Gidilmemiş köyde henüz kazanılmış mürit yoktur.

**Kayıt:** Geçici dosya + önceki sağlam `.bak` kullanılır. Yeni dünya alanları eski kayıtlar için varsayılanlarla oluşturulur. Silinen eşya tanımları kayıttan yüklenirken karantinaya alınır. İki köyün kişi kimliği yeni sistemlerde `köy:id` biçimindedir; eski ayin/savaş kodlarının yerel sayısal kimlikleri korunur. Yeni testler: `LivingWorldTest`, `WorldConsequencesTest`, `LifeEdgesTest`, `LifeUiTest`. Tüm testler `V08_TEST.ps1` ile çalışır; görsel kontrol `tests/PreviewLivingWorld.gd` ile yapılır.

**İçerik geliştirme:** `content/life/*.json`, mevcut ayin kataloğunun yanındaki yaşam tanımlarıdır. Eşya, tarif, dükkân, özel vaaz ifadesi, mevcut işlem türleriyle büyü ve ek mülk eklenebilir. Kopyalanabilir örnekler `ICERIK_EKLEME_KILAVUZU.txt` içindedir. Yeni davranış türü veya yeni harita geometrisi kod gerektirir; bu sürüm görsel toolkit değildir.

**Yeni örnek ev — taş ve ahşap:** H → Ev & Yaşam ile mevcut bedellerle satın al (12 altın) veya inşa et (10 odun + 5 taş). Meydanın güneydoğusundaki yeni cephe, fiziksel çarpışma, NPC yol engeli ve sıcak pencere ışıklarıyla görünür. Kapıya önden yaklaşınca E → Eve gir çıkar. İçeride WASD/oklarla yürü, yakındaki yatak/koltuk/masa/ocak/sandık/kitaplığı E ile kullan. Koltuktan E veya yürüyerek kalk; F ile düzenleme moduna geç, eşyayı sürükle, R ile döndür. Kapıyı ve diğer eşyaları kapatan yerleşimler geri alınır. ESC veya kapıda E ile dışarı çık; düzenleme modunda ESC önce yürümeye döner.

Eski eşya düzenleri ve bilerek boşaltılmış evler korunur. Ocak bir odunla yanar; uyku ve dinlenme mevcut zaman/maliyet kurallarını kullanır. Yaşayan Dünya güncellemesi sandık transferi, ihtiyaçlar ve mülk mekaniklerini bu ev temeline bağlar. Sabit kurucu ev kimliği `karakuyu.founder_home` korunur.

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
