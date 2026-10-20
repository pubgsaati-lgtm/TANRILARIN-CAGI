# Birlikte oynanış ve toolkit kabul turu

Bu liste otomatik test sonucuyla işaretlenmez. Her adımı kullanıcı oynar; gözlenen sonuç ve varsa hata kaydedilir. Bir bölüm bitmeden sonraki bölüme atlamayacağız. Sorunda ekran görüntüsü, köy, oyun saati ve son eylem yeterli başlangıç kanıtıdır.

## 0 — Hazırlık

- [ ] GitHub Desktop: TANRILARIN-CAGI deposu, main dalı, son commit. Yerel değişiklik varsa üzerine yazmadan önce incele.
- [ ] Kökteki project.godot dosyasını Godot 4.7.1 ile aç; import bitince F5.
- [ ] Mevcut asıl kaydın üzerinde deney yapmak yerine ayrı test profili kullan; asıl kaydı silme veya taşıma.
- [ ] 1280×720 ve 1440×810 pencerelerde menü, metin, araç ipucu ve alt çubuk görünür mü?

İzole oynanış için depo kökünde PowerShell: `./tools/PlayAcceptance.ps1`. Godot masaüstünde değilse `-GodotExe 'C:/Godot/Godot.exe'` ekle. Bu başlatıcı yalnız oyun alt sürecinin profilini `.test-profile/manual-acceptance` olarak değiştirir; gerçek kaydı okumaz/yazmaz, test kaydını da her açılışta silmez. Godot editörünün F5'i normal kullanıcı profilini kullanır; birlikte yeni denemeler için başlatıcıyı tercih edeceğiz. Eski kayıt uyumluluğunu son turda ayrıca kopya üzerinde kontrol edeceğiz.

## 1 — Hareket ve etkileşim

- [ ] Dört yöne yürü; çapraz hız, ayak ankrajı, binaların ön/arka sırası ve duvar çarpışması.
- [ ] Yan yana iki kişi: ekrandaki E etiketi hangi kişiyi söylüyorsa o açılsın.
- [ ] Aynı kişiye duvar arkasından ve uzaktan konuşma denemesi reddedilsin.
- [ ] Kapı önündeki NPC, kapının giriş seçeneğini örtmesin; üst üste etiket olmasın.
- [ ] Oduncu, kadın çiftçi, erkek demirci: uygun görünümde yeni çalışma hareketi; yürüyüşte eski kimliğe dönüş. Diğer meslekler mevcut hareketlerini korur.
- [ ] Sandalye, divan ve toplantı koltuğu: yön ve ayak/oturma noktası; kalkınca normal yürüyüş.

## 2 — Günlük hayat

- [ ] Kasap, bakkal, demirci: kapıdan gir; çalışan yanındayken al/sat, stok ve iki tarafın parası değişsin.
- [ ] Kapalı saat, olmayan çalışan, yetersiz para ve uzak tezgâh için açık ret nedeni.
- [ ] Han ve değirmen: mesai, çalışan ve fiziksel mekân; Leyla, İlyas, Emre hikâyelerinin koşul/ödül/tekrar kontrolü.
- [ ] Başkasının kapısını çal; evde/yok/gece/izin durumlarını gör. Kendi evine gelen konuğu davet et, sonra cevap vermeme seçeneğini dene.
- [ ] Açlık/susuzluk, yemek, su, pişirme, uyku ve dinlenme: stok, saat ve sağlık sonuçları.
- [ ] Ev satın alma, sandık/kiler, kitaplık, eşya taşıma/döndürme: kapıyı kapatan yerleşim reddedilsin.

## 3 — İnanç ve konuşma

- [ ] T ile topluluğu kur; öğreti adı ve ilkeler kayıtta kalsın.
- [ ] V vaaz: dinleyiciler gelsin, tepki versin, süre/yeniden vaaz koşulu korunsun.
- [ ] NPC ile tanış, yardım et, aynı soruyu yinele; yalnız bildiği olaylardan ve gerçek geçmişten söz etsin.
- [ ] I → İnanç → Öğreti / Yasaklar → Müritler → Diyalog atölyesi: iki köyden kişi seç, koşullu replik ekle, önizle, düzenle, sil.
- [ ] Önizleme para/güven/ödül vermesin. Karakuyu ve Şile'de aynı yerel numara yanlış kişiye bağlanmasın.
- [ ] Vaaz sonu sorusu, tutulmayan söz, gerçekleşmeyen kehanet ve ölüm tepkisini ayrı ayrı gör.
- [ ] Alkol, sokağa çıkma, şiddet, kitap hırsızlığı ve yiyecek/saat seçmeli oruç: ilan, kapat/aç, düzenle, istisna ver/kaldır.
- [ ] Tanıklı ihlal güveni etkilesin; duvar arkasındaki veya uzaktaki kişi olayı kendiliğinden bilmesin. Tekrarlanan eylem aynı gün/revizyonda ceza yağdırmasın.
- [ ] Özel metin yasağı açıkça ilan olarak kalsın; metin yazmak yeni kod davranışı yaratmasın.
- [ ] Sözcü/bağışçı/öğretici, rütbe, kıyafet/simge, gizleme/selam ve günlük raporlar.
- [ ] Kitap yaz/bas/dağıt/rafa koy/ödünç al/iade et; öğreti arşivinden sonra kural değiştir ve okumuş NPC'nin itirazını gör.
- [ ] İbadet ve toplantı: takvim, haberci, katılım, konuşma, kutsal mekân hatırası, tanık/duyum zinciri.

## 4 — Diğer mekanikler

- [ ] Görev/söz: yardım, şifa, taşıma, dua ve arabuluculuk; süre aşımı, tek ödeme, tekrar konuşma.
- [ ] Büyü araştırma, ders/kitap, güç maliyeti, hedef, bekleme süresi ve başarısızlık sonucu.
- [ ] Ayin/kehanet: alan, saat, katılımcı, adak, mum, çizim, aşamalar ve kayıt sonrası devam.
- [ ] Uzak büyü ve mürit emri: kabul/ret, yol, görev çakışması, iptal, rapor ve tekrar ödül engeli.
- [ ] İş/ücret, kaynak stokları, işletme kasa/üretim, tedarik, inşaat, kira/tapu ve nüfus göçü.
- [ ] Aile, çocuk bakımı, yaş, ilişki, vasi, ölüm, cenaze, miras ve yangın sonrası kurtarma.
- [ ] Mürit refakati, taşıma, depo izinleri, toplantı ve ziyaretçi rezervasyonları birbirini bozmasın.

## 5 — Yolculuk ve keşif

- [ ] Güney çıkışı → Diyar Yolu; Karakuyu/Şile geçişinde NPC ve mülk kimlikleri korunsun.
- [ ] Çamlıkta mağara haritası; mağara girişinde E, kuzeye yürüyüp mührü incele, güneyden çık.
- [ ] Gölet ve kayadan geçilemesin. Girişten mührün seçeneği uzaktan çalışmasın.
- [ ] Mağarada F5, kapat/aç/yükle: aynı iç konum; ödül tekrar verilmesin.
- [ ] Defineyi iki aşamada kaz; kaynak/saat ve tek seferlik ödül.
- [ ] Peri pınarı ve Melek taşı: maliyet, ayrılma, şifa/araştırma ve tekrar engeli.
- [ ] Hastalık/yara/kâbus/yas/sakatlık/Çarpılmış ikonları; süre, hareket, iş, öğrenme ve sosyal sonuçlar.

## 6 — Toolkit (ayrı test kopyasında)

- [ ] toolkit/index.html: mevcut JSON aç → değiştir → doğrula → indir → content/living içine uygula → oyunda gerçek sonucu kontrol et.
- [ ] Güçler, ibadet, dersler; depo/hediye, defin, rütbe, iş, aile ve refakat formlarını tek tek dene.
- [ ] Özel bölge editörü: koordinat/boyut/kaynak/erişim; harita önizlemesi ve oyun sınırları aynı olsun.
- [ ] Olay editörü: sebep/koşul/sonuç, bekleme süresi; geçersiz kimlik/sayı reddedilsin.
- [ ] toolkit/bridge.html: NPC/konut/köy taslağı, paket doğrulama, yedek ve hatalı aktarımda geri alma.
- [ ] İç mekân stüdyosu: oda şablonu, mobilya, raf/kapı, engel, dışa aktar/geri yükle; canlı oyundaki karşılığı.
- [ ] Yanlış JSON veya sürüm canlı kayıt durumunu değiştirmesin; eski düzgün pakete geri dönülebilsin.

## 7 — Son kayıt turu

- [ ] Eski test kaydı açılıyor; yeni alanlar varsayılan geliyor.
- [ ] Yeni kayıt: görev, kişi hafızası, kural, istisna, NPC kıyafeti, ev eşyası, operasyon ve mağara konumu korunuyor.
- [ ] Aynı kaydı iki kez yüklemek gelir, görev ödülü, eşya veya insan çoğaltmıyor.
- [ ] Tespit edilen her hata için tekrar adımları + düzeltme + aynı adımların yeniden kontrolü.

Sonuç satırı: `Bölüm/adım | geçti/kaldı | gözlem | düzeltme commit'i | yeniden test`.
