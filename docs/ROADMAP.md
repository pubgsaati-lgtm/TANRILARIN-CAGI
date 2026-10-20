# TANRILARIN ÇAĞI — Yol haritası ve uygulama durumu

Ana tema: kurmaca dünyada inanç yaymak, insanları etkilemek, mürit toplamak ve topluluk üzerinde güç kurmak. Köy yaşamı bu temayı destekler.

## Bu pakette uygulanan oynanabilir ilk sürüm

- [x] Farklı yaş, yüz, saç ve beden siluetleri; üç yeni yetişkin PNG atlası.
- [x] Mesleğe uygun önlük, başlık, çanta ve alet ayrıntıları.
- [x] Altı ayırt edilebilir görünüm; dört yön, yürüyüş, ayak ankrajı ve ayrı sandalye oturuşları.
- [x] Oyun içi form tabanlı diyalog atölyesi; koşul, metin ve izinli yanıt düzenleme, silme ve önizleme.
- [x] Ücretsiz çevrimdışı bağlam sistemi; gerçek hava/mevsim, NPC'nin bildiği olaylar, yardım, tutulmayan söz ve konuşma hafızası.
- [x] Leyla, İlyas ve Emre editör pilotları; diğer NPC'lerde mevcut kişilik ve bağlam konuşmaları.
- [x] Sınırlı konuşma geçmişi ve tekrarlanan sorular; konuşma ödülleri mevcut oyun kurallarıyla sınırlı.
- [x] Özel/kamusal konuşma ayrımı; dış mekânda duvar görüş denetimi, iç mekânda gerçek konuk konumları.
- [x] Vaaz sonrasında destek, soru ve yanlış yorum tepkileri; yüz yüze açıklama.
- [x] Sözcü, bağış sorumlusu ve öğretici rolleri; günlük rapor, sadakat koşulu ve kişisel nüfuz.
- [x] Mevcut kitap üretim/dağıtım sistemine bağlı öğreti arşivi; eski metin ve kuralların korunması.
- [x] Eski yazılı kuralla yeni kural arasındaki değişiklikler; kitabı okumuş NPC'nin gündeme getirmesi.
- [x] Tanık/duyum ayrımı ve kaynak zinciri; NPC'nin öğrenmediği söylentiye erişmemesi.
- [x] Gerçekleşmeyen kehanet ve köydeki ölüm üzerine açıklama talepleri.
- [x] Ortak ibadet/toplantı geçmişiyle kutsal mekân anlamı ve katılıma etkisi.
- [x] Yasak ekleme, düzenleme, işaretleyerek açma/kapatma ve ilan geçmişi.
- [x] Alkol yasağı; gerçek tüketim ve gerçek tanık üzerinden ihlal.
- [x] Saat aralıklı sokağa çıkma yasağı; gece yarısını aşan aralıklar ve sadık müritlerin eve yönelmesi.
- [x] Gerekçeli kişi istisnaları ve istisna kaldırma.
- [x] Serbest metin özel yasaklar; ilan/kayıt olarak açıkça işaretlenmesi.
- [x] Mevcut topluluk kıyafeti/simge sistemi; aidiyeti gizleme/gösterme ve özel selam.
- [x] NPC'den veya keşiften gelen harita ipuçları ve harita işaretleri.
- [x] Mağara girişinde cin karşılaşması, kaynak maliyetleri ve seçimler.
- [x] İki aşamalı kazı ve tek seferlik define ödülü.
- [x] Peri pınarı ve Melek taşı karşılaşmaları; seçimlerin kaynak/durum/araştırma sonuçları.
- [x] Altı durum etkisinin ikonları, açıklamaları, şiddet ve süreleri.
- [x] Çarpılmış dahil hareket, çalışma, öğrenme ve sosyal etki bağlantıları.
- [x] İbadethane/dergâh konuşma bağlamı; mevcut ibadet katılım ve konuk sistemleriyle bağlantı.
- [x] Oyuncunun kapısına fiziksel ziyaret, tokmak sesi, davet, cevap vermeme ve süre sonunda ayrılma.
- [x] Ziyaretçiyle çakışan refakat/operasyon/taşıma/toplantı görevlerinin engellenmesi.
- [x] Yeni ve eski kayıtlarla gerçek dosyaya yazma/yükleme testi; modüller olmadan varsayılan açılış.
- [x] Tekrarlanan ödüller, uzaktan işlemler, hatalı veri ve UI için yeni regresyon testleri.

## Açık sınırlar ve sonraki genişlemeler

- Bu sürüm bir LLM çalıştırmaz. Ücretli servis yoktur. İsteğe bağlı yerel dil modeli ve serbest oyuncu metni ayrı bir gelecek geliştirmedir.
- Özel yazılmış her yasak cümlesini otomatik yorumlayan bir sistem yoktur. Otomatik denetim türleri şu anda alkol ve sokağa çıkma aralığıdır.
- Mağara karşılaşması girişte oynanır; ayrı gezilebilir mağara iç haritası henüz yoktur.
- Cin/peri/melek içerikleri dört kontrollü keşif noktasıdır; sınırsız olay veya otomatik yeni harita üretimi değildir.
- Karakter çeşitliliği altı kimlik görünümüdür; sınırsız yüz/saç birleştirme editörü değildir.
- Çalışma hareketleri mevcut el/alet animasyonlarıyla devam eder; bütün meslekler için yeni el çizimi animasyon seti yapılmış sayılmaz.
- Kullanıcının birlikte bütün oyunu oynayarak yapacağı kabul testi, otomatik regresyonların yerine geçmez; sonraki ortak oynanış turu ayrıca yapılacak.

Açılış yolları, içerik kapsamı ve kayıt davranışı: [Paket kullanım notları](BELIEF_VILLAGE_PACKAGE.md).