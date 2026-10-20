# Yaşayan Dünya — ilk oynanabilir sürüm tasarımı

Durum: Kullanıcının yazılı tasarım incelemesini bekliyor. Bu belge uygulanmış özellik listesi değildir.

## Amaç ve kapsam

Mevcut Godot oyununda alışveriş, günlük yaşam, NPC ihtiyaçları, vaaz çağrıları, yardım, mülk, sonuç üreten büyüler ve iki köy arasında dolaşmayı birbirine bağlamak. Basit mevcut animasyonlar korunacak. Sonraki toolkit'in düzenleyebileceği veri tanımları kurulacak; toolkit editörü bu teslimata dahil değildir. Tek ajanla çalışılacak. Tamamlanan uygulama ve testler sonrasında main dalına normal push yapılacak.

Tercih: Ayrı ayrı bağlantısız demolar veya her sistemi baştan ayrıntılı simüle etmek yerine bütün sistemlerin küçük, birbirine bağlı ilk sürümü. On farklı harita, yeni sanat paketi, ayrıntılı inşaat meslekleri ve sınırsız doğal dil anlama bu aşamada yoktur.

## Mevcut kodla bağlantı

Game.gd sahne koordinatörü olarak kalır; yeni ekonomi, NPC ihtiyaçları ve bölge mantığı ayrı modüllerde tutulur. V07Home ev etkileşimlerini, Villager hareket ve görünümü, World harita ve navigasyonu yürütmeye devam eder. Mevcut ContentCatalog, ContentRules ve ContentSave ile entegrasyon yapılır; ikinci bir bağımsız malzeme envanteri oluşturulmaz. Mevcut altın/odun/taş ve büyü kaynakları tek otoriteden okunur. Yeni işlemler UI düğmelerinden bağımsız doğrulanan oyun servisleri üzerinden çalışır.

## 1. Veri sözleşmesi ve gelecekteki toolkit

JSON tanımları: eşyalar, dükkânlar, tarifler, durumlar, vaaz çağrıları, yardım istekleri, mülkler, bölge tanımları ve büyü etkileri. Her kaydın benzersiz ve değişmeyen bir kimliği bulunur. Tanım verisi ile oyuncunun değişen kayıt durumu ayrılır.

Yükleyici kimlik çakışması, bilinmeyen referans, desteklenmeyen etki, negatif miktar, geçersiz süre ve yanlış veri tipini dosya/alan bilgisiyle bildirir. Bozuk tanım çalıştırılmaz. JSON içinden kod çalıştırılmaz; etkiler izin verilen işlem listesine bağlanır. Aynı kurallarla içerik eklemek veri düzenlemektir; yeni mekanik kod gerektirir. Sonraki toolkit bu doğrulayıcıyı kullanacak, ayrı kurallar üretmeyecek.

## 2. Envanter ve alışveriş

İlk eşyalar çiğ et, pişmiş et, ekmek ve su; mevcut ayin malzemeleri aynı ekonomiye bağlanır. Envanter adet bazlıdır, ilk sürümde ağırlık sınırı yoktur. Pazar ve kasap haritada E ile açılır. Dükkânın stok ve fiyatı görünür; oyuncu miktar seçer. Alışta altın ve stok, satışta oyuncunun eşyası kontrol edilir. Başarısız işlem hiçbir şeyi tüketmez. Günlük stok yenilemesi bir günde yalnızca bir kez uygulanır. Satış fiyatı alış fiyatından düşüktür.

Sandık gerçek ayrı depodur; eve ve mülke bağlıdır. Koy/çıkar eşyayı taşır, kopyalamaz. Menüden satın alma uzaktan yapılamaz. UI düğmeleri çift tıklamayla aynı işlemi iki kez sonuçlandırmamalıdır.

## 3. Oyuncunun günlük yaşamı

Açlık ve susuzluk 0–100 aralığında oyun zamanı ile artar. Başlangıç oranları saatte 2 açlık ve 3 susuzluktur; veriyle değiştirilebilir. Yemek/su yalnızca yeterli eşya varsa tüketilir. Sıfırın altına inmez. En üst düzeyde devam eden ihtiyaçlar oyun saati başına sağlık kaybına yol açar; arayüz sonuçları açıklar.

Ocak yanıyorsa 1 çiğ etten 1 pişmiş et hazırlanır; 30 oyun dakikası geçer. Mevcut odunla ocak yakma korunur. Uyku, dinlenme, pişirme ve yolculuk aynı zaman ilerletme yolundan geçer: ihtiyaç ve süreli durumlar atlanmaz. Duraklatılmış menüler gerçek zamanla ihtiyaç artırmaz.

## 4. NPC durumları ve konuşma

NPC kimliği bölgeden bağımsız sabittir. Hastalık, yara, kâbus, yas ve kalıcı sakatlık; şiddet, başlangıç ve varsa bitiş zamanı taşır. İlk örnek nüfusta hasta, yaralı ve yoksul kişiler bulunur. Durumlar NPC bilgi kartında ve konuşmada görünür; kısa baloncuklar ve mevcut animasyonlar geri bildirim verir.

E konuşmasında kişinin derdi, talebi, sunulabilecek yardım ve ret seçenekleri görünür. Maddi ihtiyaç hedef temel geçim tutarı ile mevcut para arasındaki farktan türetilir, tekrar konuşunca rastgele değişmez. Oyuncu 1 ile ihtiyaç/kendi parası sınırı arasında miktar seçebilir; yiyecek ve şifa da seçenek olabilir. Ölü veya ulaşılamayan kişiyle konuşma yapılmaz. Yardım anında takipçi yapmaz; güven artışı gerçek giderilen ihtiyaçla sınırlıdır. Aynı ihtiyacı tekrar tekrar ödüllendirmek mümkün değildir.

## 5. Vaaz çağrıları

İlk çağrılar: “Şifa isteyen gelsin”, “Yardım isteyen gelsin”, “Aç olan gelsin”. “Para isteyen gelsin” maddi yardım çağrısının eş anlamlısıdır. Tanımlar ifade listesi, uygunluk koşulu ve konuşma/istek türünü içerir. Büyük-küçük harf ve Türkçe karakter normalizasyonu uygulanır; eşleşme kelime sınırlarına uyar. Olumsuz ifade örnekleri (“gelmesin”, “istemiyorum”) çağrı başlatmaz. Bu kural tabanlı eşleştirmedir, genel dil anlama iddiası yoktur.

Yalnızca mevcut köyde çağrıyı duyan, yaşayan ve uygun NPC'ler sıraya girer. Savaş, başka ayin ve ölüm gibi öncelikli durumlar çağrıyı engeller. NPC mevcut yol bulucuyla yaklaşır; teleport olmaz. Kuyruk tekil kimliklerle tutulur, mevcut ihtiyaç tekrar kontrol edilir. Ulaşamayan kişi zaman aşımına uğrar. Sırayla konuşulur; oyuncu ayrılırsa veya köy değiştirirse kuyruk güvenle kapanır.

## 6. Aile ve mülk

Hane kaydı aile üyeleri, mülk sahipleri ve sakinleri ayrı tutar. Ev sahibi olmak bütün sakinleri otomatik takipçi yapmaz. Mevcut kurucu evi sabit kimliğiyle mülk sistemine taşınır; eşyalar korunur. En az bir satılık, bir bağışa uygun ve bir ortak sahipli örnek mülk bulunur.

Satın alma bedeli arayüzde görünür, onaylanınca altın ve tapu tek işlemde değişir. Bağış ancak yaşayan sahibin açık teklifiyle mümkündür; yüksek güven tek başına yeterli değildir. İlk bağış koşulu yüksek güvene ek olarak sahibin başka konutunun bulunmasıdır. Ortak sahiplerin hepsi onaylamadan devir yapılmaz. Tapu geçmişi önceki/yeni sahibi ve zamanı tutar. Bağış kabulü aileyi otomatik evsiz bırakmaz; sakinlik/kullanım hakları sürer. Girilebilen evler ortak iç mekân çizicisini, kendi eşya ve sandık kayıtlarını kullanır.

İnşaat yalnızca tanımlı boş parselde: ilk tarif 10 odun + 5 taş, 1 oyun günü. Malzeme başlangıçta bir kez alınır; bitiş bir kez uygulanır. İlk sürüm serbest bina çizme veya işçi inşaat animasyonu içermez. Eski tamamlanmış kurucu evi kaybolmaz.

## 7. Dünyayı etkileyen büyüler

Şifa uygun hastalık/yara şiddetini azaltır; ölü diriltmez, kalıcı sakatlığı otomatik silmez. Yağmur büyüsü başarılıysa iklim denetleyicisinde süreli yağış oluşturur; mevcut yağmur kehaneti gerçek hava olayını görebilir. Başarısız büyü hava değiştirmez. Kâbus hedefte süreli durum ve davranış etkisi yaratır.

Yangın hedef mülkün hasar durumunu değiştirir, görünür basit efekt üretir ve sakinleri tahliye hareketine geçirir. Hasarlı ev onarılana kadar normal kullanılamaz. Sakinlerin yaralanma veya ölüm sonuçları kaçış başarısı ve olay zamanlamasına bağlanır; tek tıkla bütün aileyi otomatik öldürmez. Ölüm mevcut ölüm mekanizmasından geçer; ailede yas ve tanıklarda korku doğurur. Geri döndürülemez saldırı hedef ve maliyet gösteren onay ister. Olayın sonuçları günlüğe kaydedilir. Kaydet/yükle ile maliyet veya hasar yinelenmez.

## 8. İki köy, yolculuk ve toplantı

Karakuyu ve ikinci köy ayrı nüfus, mülk, dükkân stoğu, kaynak ve yerleşim verisine sahiptir. Aynı assetler kullanılabilir fakat ikinci köy yalnızca ilk köyün adının değişmesi değildir; farklı yerleşim ve sakinler taşır. İlk ikinci köy nüfusu altı NPC'dir. Tek sahne içinde bölge yükleyici kullanılır; ayrılan köyün durumunu kaydetmeden yenisi açılmaz.

Haritadaki çıkıştan seçilen yolculuk 120 oyun dakikası sürer; çatışma, aktif ayin veya açık kritik işlem sırasında engellenir. Aynı NPC iki bölgede çoğalmaz. Pasif köyde süreler toplu işlenir, sahne dışı ayrıntılı yürüme simülasyonu yapılmaz.

Köy başına mürit sayısı gösterilir. Haberci göndermek 2 altın ve 120 dakika alır. Toplantı köyü ve zamanı seçilir; mesaj yetişmezse katılım garantisi yoktur. İlgili köyde yaşayan ve müsait müritler toplantı yerine yürür. Oyuncunun olmadığı köyde sonuç özetlenir; gelişigüzel teleport yapılmaz. Mesaj ve toplantı kimlikleri kayıt/yükleme sonrası aynı sonucu ikinci kez üretmez.

## Kayıt, doğrulama ve hatalar

Yeni sürümlü dünya kaydı bölge durumları, envanter/depolar, haneler/mülkler, ihtiyaçlar, mesajlar ve bekleyen işlemleri saklar. Eski kayıtlarda eksik alanlar güvenli varsayılanlarla tamamlanır; mevcut altın, mürit, ev düzeni ve ayin ilerlemesi korunur. Kayıt önce geçici dosyaya yazılır; doğrulandıktan sonra önceki kayıt yedeklenerek değiştirilir. Bozuk dosya mevcut oturumu sessizce silmez.

Her maliyetli işlem önce bütün koşulları doğrular, sonra tek sonuç üretir. Yükleme, zaman atlaması ve bölge değişimi yinelenen ödül/ödeme oluşturamaz. Tanımı sonradan kaldırılmış içerik bildirilen hata ve güvenli karantina ile ele alınır; bilinmeyen eşya kimlikleri başka eşyaya çevrilmez.

## Kabul testleri

- Mevcut 21 test, import ve ana sahne açılışı geçer.
- Alış/satış, negatif miktar, yetersiz para, sıfır stok, sandık transferi ve kayıt/yükleme sınanır.
- Açlık/susuzluk normal akış, uyku, yolculuk ve yüklemede tutarlı ilerler; pişirme atomiktir.
- Hasta/yoksul çağrıya yürüyerek gelir; uygun olmayan ve olumsuz cümle çağrı üretmez. Kuyruk ve kısmi yardım tekrar ödül vermez.
- Mülk satın alma, ortak sahip ret durumu, bağış, sakin hakları ve inşaat tamamlanması sınanır.
- Yağmur iklimi ve kehaneti etkiler; şifa gerçek durumu değiştirir. Yangın, tahliye ve kayıt sonrası tek sonuç sınanır.
- İki köy arasında gidiş-dönüşte NPC kimlikleri, envanter, mülkler ve stoklar korunur. Haberci/toplantı zamanlaması sınanır.
- 1000 farklı kimlikli tanımla yükleme, referans doğrulama ve filtreleme testi yapılır; bu 1000 hazır özgün içerik vaadi değildir.
- 1280×720 görüntülerle envanter, konuşma, alışveriş ve köy arayüzü kontrol edilir; gerçek E etkileşimleri test edilir.

## Teslim ve sıralama

Uygulama planı bağımlılık sırasıyla veri/kayıt → envanter/ekonomi → ihtiyaç/konuşma/vaaz → hane/mülk → büyü sonuçları → bölgeler/haberciler → bütünleşik test şeklinde hazırlanacak. ICERIK_EKLEME_KILAVUZU.txt yeni şema ve kopyalanabilir örneklerle genişletilecek. Tamamlanmamış özellikler açıkça belirtilecek; tasarım belgesi özellik uygulanmış gibi sunulmayacak. Toolkit sonraki ayrı çalışmadır.
