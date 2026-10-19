# Genişletilebilir içerik ve sıralı ritüel tasarımı

## Amaç ve kapsam
Güncel V0.9 oyununun kehanet ve ritüel sistemini koruyarak, ileride 1000 farklı içerik tanımı eklenebilen JSON paket altyapısı kurmak. Bu sürüm 1000 özgün içerik üretmez. Kehanet kataloğu, beş yeni kehanet, kaydedilebilir ritüel tarifleri ve aşağıdaki adım sisteminin çalışan örneklerini sunar. Gotik arayüz ve eski kayıtlar korunur.

## Yaklaşım
İçerik tanımları ile bunları çalıştıran Godot kodu ayrılır. Kod içine her yeni içeriği yazmak bakım maliyetini artırır; kapsamlı oyun içi editör bu sürüme alınmaz. JSON paketleri önerilen yaklaşımdır. Aynı kuralları kullanan içerikler yalnızca veri eklenerek oluşturulur; yeni davranış türleri için kayıtlı bir koşul, adım veya etki işleyicisi yazılır. JSON içinden kod çalıştırılmaz.

## Katalog sözleşmesi
Paketler sürüm numarası ve içerik listeleri taşır. Her tanım kalıcı, paket adını içeren benzersiz kimliğe; kategoriye; Türkçe ada ve açıklamaya sahiptir. Kategoriler: kehanet, büyü, malzeme, ritüel/ayin ve adak/kurban. Tanımlar maliyet, önkoşul, adım ve sonuç listelerine referans verebilir. Aynı kimlik sessizce ezilmez. Hatalı paket dosya, içerik kimliği ve alan bilgisiyle reddedilir; sağlam paketler yüklenmeye devam eder. Başvuru bütünlüğü, sayısal sınırlar, bilinen işlem türleri ve yinelenen kimlikler doğrulanır.

## Kehanetler
Mevcut yağmur ve kar korunur. Yeni türler: kavga başlaması, yeni mürit kazanımı, sunak inşasının tamamlanması, servet artışı ve müridin inançtan ayrılması. İlan sırasında başlangıç durumu kaydedilir; önceden gerçekleşmiş olay ödül kazandırmaz. Olay tarihi son süreyle karşılaştırılır; ödül veya başarısızlık yalnızca bir kere uygulanır. Oyuncunun doğrudan tetiklediği olaylar işaretlenir ve daha düşük ün kazandırır; bu ayrım açıklamada görünür. Süre sonu açıklaması ve mevcut bekleme süresi korunur.

## Sıralı ritüel yürütücüsü
Tarif; mekân, saat, katılımcı rolleri, adaklar ve sıralı adımlardan oluşur. İlk desteklenen adımlar: alana toplanma, şekil çizme, mum yakma, belirli süre alanda bekleme, kaynak sunma ve seçilmiş müritleri kurban etme. Çizim ve mum adımları oyuncunun alanda verdiği etkileşimle basit oyun içi görseller oluşturur; serbest çizim editörü kapsam dışıdır. Adımlar birbirinin önkoşulu olabilir, ancak ilk sürümde döngüsüz doğrusal liste ve başarı/başarısızlık sonuçları kullanılır.

Örnek çalışan tarif: iki ayrı yaşayan müridi kurban rolüne seç → şekil çiz → mumları yak → son onayı ver → iki seçili müridi oyun içinde öldür → görüm veya ödül sonucu. Kurbanlar ile töreni sürdüren katılımcılar ayrı rollerdir. Kurban işlemi katılımcı kaybı nedeniyle yanlışlıkla genel ritüel başarısızlığına dönüşmez. Gereken diğer katılımcıların kaybı ise kesintiye yol açabilir.

Kurban adımı, seçili kişilerin adlarını ve geri alınamaz sonucu gösteren açık onay gerektirir; yalnızca seçilmiş, yaşayan, uygun ve alanda bulunan NPC'lere uygulanır. Aynı kişi iki kez sayılamaz. Adım başlamadan bütün hedefler kontrol edilir; geçersiz hedef varsa kimse öldürülmez. Gerçekleşmiş kurban veya harcanmış adak, tören sonra bozulursa geri verilmez. Şiddet grafik olmayan oyun mekaniği olarak temsil edilir. Mevcut ölüm, hareket, ziyaret, çatışma ve mürit sayısı durumları tutarlı güncellenir.

## Etkiler ve sonuçlar
İlk etki türleri: sınırlı kaynak verme/tüketme, ün/saygınlık değişimi, mürit hafızası/güveni, metin ve görsel işaretle görüm gösterme, içerik açma. Maliyet, etki ve başarı ihtimali katalog verisinden gelir. Mevsim, hava, yer ve katılımcı değiştiricileri korunur. Başarısızlık nedeni günlüğe ve ilgili müritlerin hafızasına işlenir. Yeni bir yaratık, harita veya karmaşık büyü fiziği sadece JSON ile otomatik oluşmaz; ayrı mekanik gerektirir.

## Kayıt ve arayüz
Kayıtlar şema sürümü, aktif tarifin tanım kopyası, sabit NPC kimlikleri, adım indeksi, gerçekleşmiş işlemler ve belirlenmiş sonuç bilgisini saklar. Yeniden yüklemek tüketimi, ölümü veya ödülü tekrar çalıştırmaz. Katalogdan kaldırılan aktif tanım, kayıtlı doğrulanmış kopyayla tamamlanabilir; desteklenmeyen işlem varsa açıklamalı güvenli iptal edilir. Eski yağmur/kar ve ritüel kayıtları dönüştürülür.

J panelinde kategori ve metin filtresi, sınırlı sayfalı sonuç listesi, içerik ayrıntısı ve sıradaki adım görünür. Bin içerik için bin kontrol her karede oluşturulmaz. Oyuncu tarifleri adlandırabilir ve kaydedebilir; tüketilebilir kaynak miktarı tarifin içinde envanter gibi saklanmaz. Malzemeler kimlik bazlı envantere bağlanır; mevcut altın, odun ve mana ayrı bir kopya oluşturulmadan mevcut kaynaklara yönlendirilir.

## Doğrulama ve teslim
Mevcut Godot testleri korunur. Yeni testler: katalog ve referans doğrulama, 1000 üretilmiş tanımın yüklenmesi/filtrelenmesi, beş yeni kehanetin olumlu/olumsuz/süre sonu durumları, eski kayıt dönüşümü, tarif kaydı, adım sırası, eksik kaynak, yinelenen ve ölü kurban seçimi, onaysız çalıştırma engeli, beklenen kurban ölümünün töreni bozmaması, yarıda kesinti ve her kritik adımda kayıt/yükleme sonrası tek tüketim/tek sonuç. 1000 tanım testi performans garantisi olarak sunulmaz; ölçülen sonuç raporlanır.

ZIP; Godot proje kaynaklarını, çalışan örnek JSON paketlerini, içerik doğrulama/test komutlarını ve Türkçe ICERIK_EKLEME_KILAVUZU.txt dosyasını içerir. Kılavuz; her kategori için kopyalanabilir örnek, alan açıklamaları, yeni tarif/adım/etki ekleme ayrımı, kurban rolleri, kayıt uyumluluğu ve hata çözümünü açıklar. .git, .godot ve test geçici dosyaları ZIP'e alınmaz.

## Kapsam dışı
1000 el yazımı içerik, görsel içerik editörü, rastgele kod çalıştıran modlar, çevrimiçi çok oyunculu sistem, yeni harita/yaratık üreticisi ve sınırsız dallanan görev dili bu sürüme dahil değildir.
