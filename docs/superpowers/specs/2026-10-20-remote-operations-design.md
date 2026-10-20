# Uzaktan büyü ve mürit operasyonları

Durum: Kullanıcı incelemesine sunulan tasarım; uygulanmış özellik listesi değildir.

## Amaç ve kapsam

Oyuncu dergâhında otururken hedef seçebilmeli, büyü başlatabilmeli veya bir müride oyun içi saldırı/kundaklama görevi verebilmelidir. Sonuçlar mevcut yangın, yaralanma, ölüm, yas, korku ve güven mekaniklerini kullanmalıdır. Tek ajanla çalışılacak; doğrulanmış uygulama sonunda GitHub main dalına normal push yapılacak, ZIP hazırlanmayacaktır.

Referans görsel aşamalı büyü ve hedefleme düzenini anlatır. Bu kapsam tam görsel toolkit, yeni yüksek çözünürlüklü sanat, on harita veya sınırsız yeni büyü davranışı içermez.

## Yaklaşım

Yalnız mesafe kontrolünü kaldırmak hızlıdır fakat başka köydeki NPC'leri, görev sürelerini ve kayıt güvenliğini çözmez. Her büyü için ayrı görev kodu yazmak ise içerik çoğaldıkça tekrara yol açar. Seçilen yaklaşım: mevcut yaşam servislerine bağlanan ortak, kalıcı operasyon kuyruğu; doğrudan büyü de aynı sonuç uygulayıcısını kullanır.

## Oyuncu akışı

1. Yaşam/Büyüler ekranında hedef rehberi açılır. İsim ve köy araması, tanınan dost/düşman/mürit filtreleri bulunur. Tanınmayan kişiler ayrı gösterilir; özel sağlık, servet ve ilişki bilgileri bilinmiyor olarak kalır. Filtreler gizli bilgiyi açığa çıkarmaz.
2. Hedef NPC veya mülk seçilir. NPC seçimi evini otomatik hedeflemez; mülk ayrıca seçilip sahipleri gösterilir.
3. Yöntem seçilir: doğrudan uygulama, uzaktan ayin, gecikmeli etki veya mürit görevi. Tanımın desteklemediği yöntem kapalıdır. Maliyet, süre, koşul, risk ve olası sonuç önizlenir.
4. Zararlı işlem ikinci onay ister. Ayin başlatılınca menü kapanır; oyun zamanı ilerlerken hazırlık, uygulama ve sonuç aşamaları yürür. Menü açıkken mevcut duraklatma davranışı korunur.
5. Operasyonlar sekmesi aşama, kalan süre ve sonucun kesin mi yoksa haber mi olduğunu gösterir. Bilinmeyen köy sonuçları haber ulaşmadan oyuncuya kesin bilgi olarak sunulmaz.

## Kimlik ve dünya verisi

Yerel sayısal NPC kimlikleri değiştirilmez. Hedefler bölge ve uid (örneğin sile:0), mülkler bölge nitelikli mülk kimliğiyle saklanır. İki mevcut köyün nüfusu deterministik olarak ilk ihtiyaçta oluşturulur; köye ilk giriş yeniden NPC üretmez. Etkin köyde canlı nesne, diğer köyde kayıtlı profil çözülür. Ölü, silinmiş veya geçersiz hedef güvenli başarısızlık üretir.

## Operasyon kaydı

Her kayıt benzersiz kimlik, tanım kimliği ve başlatma anındaki tanım sürümü, yöntem, hedef, uygulayıcı, aşama, zamanlar, ödenen maliyet, sabitlenmiş rastgele sonuç ve tamamlanma makbuzu taşır. Tek ortak oyun saati kullanılır. Uzun zaman atlamaları bütün vadesi dolan aşamaları sırayla işler.

Maliyet yalnız kabul edilmiş başlangıçta bir kez düşer. Ön doğrulama başarısızsa ücret alınmaz; başladıktan sonra iptal veya hedef kaybında harcanan malzeme geri gelmez. Henüz uygulanmamış etki iptal edilir; uygulanmış hasar geri alınmaz. Yükleme maliyet, saldırı, ödül veya haber teslimini tekrarlamaz. Tanımı kaldırılan bekleyen işler karantinaya alınır ve açıklaması gösterilir; rastgele başka davranış çalıştırılmaz.

## Mürit görevleri

Yalnız yaşayan müritler seçilebilir. Sadakat, korku, hedefle bağı ve görev ağırlığı kabul kararına katılır; karar bir kez hesaplanıp saklanır. Ret gerekçesi gösterilir; düşük sadakatli birinin ihbar ihtimali ayrı, kaydedilmiş sonuçtur. Görevli NPC başka ayin, toplantı veya çatışmaya aynı anda atanamaz.

Aşamalar: emir iletimi, kabul/ret, hazırlık, yolculuk, uygulama, dönüş ve rapor. Aynı köyde görünür karakter gerçekten yürür; başka köyde süreli simülasyon kullanılır. Köy değiştirmek aynı görevi ikinci kez oluşturmaz. Mürit ölürse, ayrılırsa veya hedef geçersizleşirse iş sonlandırılır ve rezervasyon kaldırılır. İlk görevler oyun içi saldırı ve mülk kundaklamadır; gerçek dünyaya yönelik operasyon talimatı içermez.

## Tanık ve suçlama

Olayı görmek, uygulayıcıyı görmek ve emri veren kişiyi bilmek ayrı kayıtlardır. Yangın tek başına oyuncuya otomatik +15 şüphe eklemez. Görünür doğrudan eylem, tanık ifadesi veya görevlinin ihbarı kişiye bağlanan kanıt üretir. Söylenti kesin kanıt sayılmaz. Mevcut toplum/suç kayıtları yalnız uygun suçlama olduğunda beslenir; yerel sayısal kimlik başka köydeki kişiyle karıştırılmaz.

Etkin köyde mesafe ve görünürlük kullanılır. Pasif köyde tanık olasılığı olay anında bir kez hesaplanır ve saklanır. Ailelerin korkusu/yası olayın sonucundan etkilenebilir; fail bilinmeden oyuncuya düşmanlık atfedilmez.

## Büyü aşamaları ve içerik

İlk içerikler mevcut şifa, yağmur, kâbus ve yangın etkilerinin uygun yöntemleridir. Uzaktan yöntemler tanımda açıkça izinli olmalıdır. Hazırlık, işaret, etki ve kalıntı aşamalarında mevcut basit parçacık/çizim tarzı korunur. Uzaktaki hedef ekranda değilse efekt için kamera zorla taşınmaz; sonuç ilgili köy yüklendiğinde dünya durumunda görünür.

JSON tanımlarında izinli yöntemler, süreler, maliyetler, hedef türü, koşullar ve efekt kimlikleri doğrulanır. Yeni davranışlar kod gerektirir; mevcut davranışların kombinasyonları JSON ile eklenir. Türkçe kılavuz örnek tanımları, hata mesajlarını ve test komutlarını açıklar. Görsel toolkit editörü sonraki kapsamdır.

## Entegrasyon ve sınırlar

LifeState kalıcı operasyon/kanıt verisini eski kayıtlar için boş varsayılanlarla yükler. LifeCatalog tanımları doğrular. Yeni hedef rehberi, operasyon ve kanıt servisleri LifeSystem üzerinden ortak saate bağlanır. WorldEffects hedef doğrulama ile sonuç uygulamayı ayırır; LifePanel mevcut siyah-altın HUD içinde seçim ve takip sunar. Regions geçişleri ve rutinler görev rezervasyonlarına saygı gösterir. İlgisiz mekanikler yeniden yazılmaz.

## Kabul ve doğrulama

- İç mekânda uzaktan başlatma çalışır; doğrudan yöntemin mevcut yakınlık koşulu korunur.
- Her iki köyde aynı yerel kimliğe sahip NPC'ler karışmaz; ziyaret edilmemiş köy nüfusu sonradan değişmez.
- Kaydet/yükle ve uzun zaman atlamasında maliyet, etki ve haber yalnız bir kez gerçekleşir.
- Kabul, ret, ihbar, ölüm, ayrılma, hedef kaybı ve görev çakışması test edilir.
- Tanıksız yangın otomatik oyuncu suçlaması üretmez; görgü tanığı ve ihbar uygun kanıt üretir.
- Aktif/pasif köy yangını mevcut yaralanma ve aile yasını çalıştırır; köy geçişi ikinci hasar vermez.
- Tanınmayan NPC'nin özel bilgisi listede, filtrede ve önizlemede sızmaz.
- Eski kayıtlar açılır; bozuk tanımlar açıklayıcı hata verir; 1000 tanımla sayfalı yükleme testi çalışır.
- Mevcut 27 test, yeni operasyon testleri, import ve ana sahne kontrolü geçer. HUD ve basit efektler gerçek oyun görüntüsünde incelenir.
- Yalnız ilgili kaynaklar commit edilir; üretilen test dosyaları ve kişisel kayıtlar push edilmez. Uzak dal değişmişse force push yapılmaz.
