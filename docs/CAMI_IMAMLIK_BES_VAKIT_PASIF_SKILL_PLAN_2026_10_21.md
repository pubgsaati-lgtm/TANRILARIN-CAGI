# TANRILARIN ÇAĞI — CAMİ / MESCİT / İMAMLIK / PASİF SKİLL GELİŞTİRME TALEPLERİ
Tarih: 21 Ekim 2026
Çalışma dalı: main
Durum: **KULLANICI TALEBİ KAYDEDİLDİ; TÜMÜ UYGULANMIŞ DEĞİL.**
Öncelik: Önce Toolkit ile cami dış PNG'sini haritaya koyup kapı bağlantısı ve mevcut iç mekân Studio akışını dene. Ardından mekanikleri sırayla uygula. Otomatik tam test ve Windows/Godot oynanış testi en son.

## 0. Mevcut proje gerçekleri
- Harita Studio: PNG asset seç, yerleştir, taşı, sil, geri al/ileri al. Asset index her açılışta taranır.
- Bugünkü `maplayout.json` bina işlevleri: `decor`, `house`, `shop`; **doğrudan `mescit` / `worship` işlevi yoktur.**
- Bugünkü E hotspot `house` mülküne bağlanır; sahibi değilse satın alma ekranı, sahibiyse o mülke özgü `V07Home` oynanabilir interior ekranı açılır. Ayrı `.tscn` sahnesi otomatik üretilmez.
- `Housing.TYPES` hâlihazırda `mescit`, `dergah`, `tekke` iç planı/kullanım türlerini tanır; `Housing.convert()` yalnız oyuncunun sahip olduğu sağlam mülkte, bedelli işlemle çalışır. Bu **köyün bağımsız mescidini oluşturmuş sayılmaz**.
- `scripts/life/Worship.gd` ve `content/living/worship.json` içinde 5 oyun-vakti, mevsim kayması, 30 dk süre ve imam yeri var. `Worship.enable` elle açılmalıdır.
- `ReligiousCareer.gd` bilgi/ders/saygınlık şartıyla imamlık başvurusu ve ücretli görev barındırır; ancak kullanıcıya istenen önceden görev teklif etme/1 saat uyarı ve bağımsız köy imamı garantisi mevcut değildir.
- Bugünkü `Gatherings` katılım filtresi otomatik yetişkin/inançlı/erkek kuralına sahip değildir; sıradan toplantı adayını kullanır. Başka sistemlerden gelen görev/sağlık ve kapasite kuralları korunmalıdır.

## 1. Bağımsız köy mescidi ve mevcut imam (YENİ)
- Karakuyu'da **yeni oyunun ilk dakikasından** itibaren, içi döşenmiş, bağımsız kapısı olan, gerçekten girilebilir bir ibadethane ve görevli NPC imam bulunmalı.
- Oyuncu bu yapının sahibi veya mevcut imamı **olarak başlamaz**. NPC imam ve mülk/takvim görev durumu kayıtlı, devamlı ve bağımsız.
- Caminin dış asseti ve detaylarıyla cami odasındaki kitaplık, mihrap, minber, rahle, halılar, kandiller ayrıdır. İç oda düzenini Toolkit'ten değiştirilebilir yap.
- Kapı hotspot'unun `E` ile o binaya doğru bağlanması, içeri geçiş ve çıkışta doğru dış kapı konumuna dönülmesi. Kapı ve eşya çarpışmaları/erişilebilir yollar.

## 2. Beş vakit ve bağımsız NPC ibadeti (YENİ)
- Oyun takviminde günde 5 uygun saat; var olan `worship.json` saatleri ve mevsim/ofset kuralları genişletilsin (gerçek coğrafi ezan hesabı iddia edilmiyor).
- Kullanıcının istediği dünya kuralı: **yetişkin, yaratıcıya inanan erkek NPC'ler** uygun vakitte camiye yürüyerek gelsin; inançsız veya uygun olmayan NPC kendiliğinden katılmasın. İnanç durumu profilde açıkça tanımlı olsun; oyuncuya bağlılık / tarikat üyeliğiyle karıştırılmasın. Sonradan gerçekten inanmaya başlayanlar sonraki vakitlerde aday olabilsin.
- Hastalık, kavga, aktif iş/görev, kapalı yol, uzaklık ve kontenjan katılımı engelleyebilsin; NPC'ler ışınlanmasın.
- İbadethane kapısından gerçekten geçip içeride uygun saf/oturma ya da ayakta pozisyonlarına yerleşsinler; 30 dakika gerçek oyun süresiyle ibadet edip sonra işlerine/evlerine dönsünler.
- **Oyuncu hiç gelmese de** imamın ve cemaatin beş vakit sistemi devam etmeli. Oyuncu içerideyse canlı görseller, değilse tutarlı kayıtlı simülasyon; uzak simülasyon bedava güven/altın/XP üretmesin.
- İlk denemede doğal olarak düşük sayıda cemaat; her vakitte otomatik kalabalık değil.

## 3. İmamlık/hocalık teklifi ve uyarıları (YENİ)
- Oyuncu ileride yeterli eğitim/inanç bilgisi/saygınlık ve gerçek ilişki şartını sağlarsa köy yetkilisinden **imam/hoca görevi teklifi** alabilsin; şimdiki imamın durumu ve yetki devri anlamlı biçimde çözülsün.
- Kabul/ret, sözleşme, saat/konum, görev devamlılığı ve kaydet/yükle işlemleri.
- Görev kabul edilince her vakitten **1 oyun saati önce bir kez** 'İbadet vaktine 1 saat kaldı; ibadethaneye git' bildirimi. Gerekirse görev panelinde geri sayım, tekrar spam yok.
- Oyuncu imam yerine ulaşıp 'İbadete başla' seçince 30 oyun dakikalık trans/ibadet animasyonu; isteğe bağlı iptal/müdahale koşulları, gerçek zaman ilerlemesi ve görev tamamlanması.
- Oyuncuyu **gören** NPC'ler yalnız o vakitte ve gerçek görgü/tanıklık varsa çok küçük, üst limitli güven kazanabilsin. Aynı vakti tekrar ederek sınırsız kazanım olmasın; sırf camide durmak yeterli olmasın.
- Kaçırılan vakitlerin işlenmesi ve güven/maaş/ün denge sonuçları; oyuncu gelmese de NPC imamın işi bitirmesi, toplu ibadetin iptal olmaması.

## 4. Cami kütüphanesi ve pasif yetenekler (YENİ)
- Cami içinde kitaplık/raf, etkileşim `E`; gerçek kitap içeriğiyle okuyup araştırma/öğrenme ilerlemesi.
- Oyuncu yalnız başına kitap okusa bile uygun **eğitim/öğrenme pasif becerisi** XP kazanabilsin; okunan kitabın bilgisi, süre ve tekrar üst sınırı hesaba katılsın.
- Pasif beceri sistemi için ayrı XP/seviye/eşik/yetenek etkisi; ilk beceriler: `Eğitim / Araştırma`, `Hitabet`, `Topluluk Yönetimi`, `İbadet Disiplini` (oyun tasarımı, nihai sayılar denge testinden sonra).
- Eski `life.lessons`, `life.knowledge`, `life.career` sistemlerini kullan; kopya, bağlantısız skill/XP ekonomisi kurma. Eski kayıtlara varsayılan alan ekleyerek geçiş.

## 5. Toolkit ergonomisi (YENİ)
- Harita Studio'ya açık `Mescit / İbadethane` bina işlevi ve editör içindeki sahiplik, imam, vaaz/ibadet kapasitesi, giriş hotspot bağlantısı.
- Dış cami PNG'sini ayrı görsel; iç dekor PNG'lerini `assets/custom/cami_ic_mekan/objects/` içinden otomatik tarasın. Dosyalar oyun kökünde `assets/` altında bulunmalı.
- Harita Studio -> 'İç mekânı aç' aynı oda kimliği; ayrı oda düzeni, eşya ve yol/çarpışma, kapıdan dışarı aynı eşikle dönme; Godot canlı oyunuyla eşleşme.
- Yalnız dekor yerleştirmek ile işlevsel ibadet mekânı kurmak arasında açık ayrım. Varsayılan yeni yapı eski mülk tapusunu veya kaydı yeniden yazmasın.

## 6. Deneme sırası ve PASS ölçütü
1. **ŞİMDİ:** Cami dış PNG'sini Karakuyu haritasına koy; boyut/konum; kapı hotspot ve iç oda editörü açılışını kontrol et. Henüz sahiplik/imamlık vaadi yok.
2. Cami mekân türü, köy sahibi, NPC imam ve canlı giriş/çıkış bağını ekle; test.
3. Beş vakit uygunluk, geliş, içerde ibadet, dağılma ve oyuncu olmadan simülasyon; test.
4. İmamlık teklifi, 1 saat uyarı, 30 dakika oyuncu görevi, tanık/güven; test.
5. Kitaplık + eğitim XP + pasif yetenek sistemi; test.
6. Eski kayıt, zaman atlama, NPC yol/çarpışma, kapı tekrar girişi, Toolkit aktarımı, tüm sistemin Godot/Windows/GPU ve kullanıcı kabul testi. **Test edilmeden PASS yazma.**

**Güvenlik:** `main` üzerinde küçük güvenli commit; `graphics-painterly` ve `graphics-painterly-OLD-BACKUP` korunur. Force push, reset, clean veya yerel kayıt silme yok.
