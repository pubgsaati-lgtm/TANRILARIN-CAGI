# Hazır yapılar, ibadet ve köy iş yerleri

Tarih: 2026-10-23
İncelenen main: ab6a17e12ab2b21b488974e0658bac1993276573
Durum: Kullanıcı kapsamı onayladı ve uygulamayı başlattı.

## Amaç ve korunacaklar

Oyuncu Toolkit üzerinden tek yapı seçerek dış görünüşü, girilebilir kapısı ve döşenmiş iç mekânıyla bir ev veya iş yeri yerleştirebilsin. Köyün farklı evleri aynı oda gibi görünmesin. Bireysel ibadet ve imamlık ayrı olsun. İşletme sahibi ile çalışanlar ayrı kişiler olarak izlenebilsin.

Mevcut main mekanikleri, kayıt dosyaları, NPC kimlikleri, ekonomik dengeler ve kullanıcı tarafından döşenmiş odalar korunur. graphics-painterly değiştirilmez. Diğer geliştiricilerin commitleri normal Git birleştirmesiyle korunur. Gerçek kullanıcı kayıtlarında test yapılmaz.

## Mevcut altyapıdan çıkan kararlar

- toolkit/studio-model.js zaten fakir evi, zengin evi, dergâh, aktar ve ayin odası döşemeleri sunuyor. Yeni editör yapılmaz; mevcut harita ve oda editörü birbirine bağlanır.
- scripts/life/InteriorObjects.gd yerleştirilen PNG nesnelerini, kitaplık içeriğini ve oda imzasını yönetiyor. Şablon uygulaması bu mekanizmayı kullanır.
- scripts/visual/InteriorLighting.gd gerçek PointLight2D ve gölge engelleyicileri içeriyor. Pencere ve ateş kaynakları oda içeriğine göre düzenlenir.
- Worship.gd ve ReligiousCareer.gd beş vakit takvimi ile imamlık sözleşmesini zaten yönetiyor. Bireysel ibadet aynı takvimden bağımsız, aynı mekân uygunluğuna bağlı çalışır.
- content/settlement/config.json terzi, marangoz ve şifacı türlerini zaten içeriyor. Meslekler tekrar tanımlanmaz; görünür işletmeler ve personel bağlantıları tamamlanır.
- CharacterVisual.gd dört yönlü atlası 64 piksel hücrelere ve ortak ayak noktasına dönüştürüyor. Oyuncuya özel görünüm bu akışı korur; bütün yetişkin NPC görselleri değiştirilmez.

## 1. Hazır yapı paketleri

İlk paketler: köy evi, çiftçi evi, tüccar evi, terzi, marangoz, şifacı ve dergâh.

Her paket; sabit kimlik, başlık, dış PNG, kapı konumu, çarpışma sınırı, bina türü, iç mekân şablonu, ışık kaynakları ve gerekiyorsa iş yeri türü taşır. Dış PNG değiştirildiğinde kapı ve çarpışma önizlemesi yapılır; görüntüden otomatik kapı tahmini varmış gibi davranılmaz.

Toolkit akışı: paket seç, önizle, haritaya yerleştir, kapıyı/ölçeği ayarla, kaydet. Oda eşyaları ayrı ayrı düzenlenebilir. Aynı paket iki kez yerleştirildiğinde oda, nesne ve kapı kimlikleri çakışmaz.

Varsayılan döşeme yalnız yeni/boş odalara uygulanır. Kaydedilmiş oda döşemesi, eşya envanteri ve kitaplık kitapları kendiliğinden değiştirilmez. Kullanıcı dolu odada şablon değiştirmeyi seçerse mevcut geri-al akışı ve açık değiştirme bildirimi kullanılır.

Kapıdan giriş, yatağa/masaya/kitaplığa erişim ve çıkış yolu test edilir. Dekoratif eşyanın yanlışlıkla etkileşim veya çarpışma hedefi olması engellenir.

## 2. Görsel çeşitlilik ve ışık

Ev türleri parke/zemin dokusundan duvar kaplamasına, mobilya yerleşiminden halısına kadar farklılaşır; yalnız renk değiştirmek yeterli değildir. Birbirinden farklı planlar aynı kapı ve oyuncu koordinat sistemiyle çalışır.

Pencere ışığı saatle değişir; gece azalır. Kandil, mum ve şömine yalnız kendi konumunda sıcak ışık üretir. Yanmadığında ışık ve alev görünmez. Duvar ve büyük eşyalar gölge oluşturur. Işık sayısı sınırlandırılır; sahneye her girişte birikmez.

Islaklık yağmurla dış mekânda artar ve yağmur bitince zamanla azalır. Taş ve ahşap materyaller farklı tepki verir. Kapalı odalara dış yağmur ıslaklığı uygulanmaz. Normal/AO/roughness mevcut 2D shader olanakları içinde değerlendirilir; gerçek 3D yansıma veya global aydınlatma sunulduğu iddia edilmez. Görsel efekt kapatma seçeneği korunur.

## 3. Genç ve uzun sakallı oyuncu

Oyuncu başlangıç yaşı 18 olarak korunur. Genç yüz, koyu uzun sakal ve mevcut çevreyle uyumlu kıyafet kullanılır. Dört yönlü yürüyüş, duruş ve oturma görünümü aynı kimliği taşır. Geri görünüşe sakal yapıştırılmaz; yan profillerde sakal anatomik konumda olur.

Şeffaf PNG kaynakları projede saklanır. Kare sınırları, ayak noktası, gölge, mevcut ekipman katmanları ve iç/dış mekân ölçeği kontrol edilir. Diğer NPC atlasları korunur.

## 4. Dergâh görsel paketi

Teslim: şeffaf dış bina; kapı; duvar parçaları; minder; kitaplık; rahle; kandil; halı; döşenmiş sohbet odası şablonu. Mobilyalar ayrı PNG olarak kullanılabilir. İnsanlar ve yazılar mobilya PNG içine gömülmez. Yürünebilir zemin ve koltuk/minder hedefleri gerçek sahne nesneleri olarak kalır.

Paket Toolkit kataloğundan yerleştirilebilir. Yeni bir dergâh koymak oyuncuya otomatik mülkiyet veya dinî görev vermez; mevcut satın alma/inşa/erişim kuralları korunur.

## 5. Bireysel ibadet ve imamlık

Boş ve ulaşılabilir seccadeye yaklaşınca İbadet et seçeneği görünür. Normal ziyaretçi ve görevli imam bireysel ibadet edebilir. Tek seccadeyi iki kişi aynı anda kullanamaz. İç mekânın başka yerinden veya dışarıdan başlatılamaz.

Bireysel ibadet 30 oyun dakikası sürer. İptal edilebilir; erken ayrılma tamamlanma ödülü vermez. İlk tamamlanmada mevcut yorgunluk 5 azalır; günde yalnız bir kez bu fayda alınır. Açlık, susuzluk, hastalık veya bilgi yerine geçmez. Bilgi kitap okuyarak yükselir.

Oyuncuyu aynı mekânda gerçekten gören, inançlı NPC için günlük en fazla +1 güven önerilir. Uzaktaki veya görmeyen NPC etkilenmez; otomatik müritlik/inanç dönüşümü yoktur. NPC'nin kendi ibadeti de aynı günlük yorgunluk sınırını kullanır.

Cemaate imamlık yap; yalnız mevcut imamlık sözleşmesi o mekâna ait olduğunda, uygun vakitte ve mihrabın önünde açılır. Rütbe adı tek başına yetki sayılmaz. Uygun olmayan durumda neden açıkça gösterilir. Normal ziyaretçinin mevcut İmam yerine geç düğmesiyle yetkiyi atlaması engellenir.

İnançlı, uygun yetişkin erkek NPC'ler boş zamanlarında bireysel ziyaret yapabilir. İş, uyku, çatışma, hastalık, kapalı erişim ve dolu seccadeler dikkate alınır. Beş vakit mevcut cemaat düzeniyle çakışan ikinci rezervasyon oluşturulmaz.

## 6. İş yeri sahipleri ve çalışanlar

Terzi, marangoz ve şifacı için yol ve bina çarpışmalarına uygun girilebilir iş yerleri yerleştirilir. Sahip mevcut kalıcı NPC kimliğiyle bağlanır; yeni açılan dükkân rastgele başka bir işletmenin sahibini veya çalışanını devralmaz.

Bilgi kartı: işletme adı, ana sahip, çalışanlar, mesai, açık pozisyon ve kapalıysa neden. Tanışılmayan NPC'nin özel ilişki istatistikleri gösterilmez. Kart haritadan okunabilir; alışveriş için fiziksel olarak içeride uygun çalışanın yanında bulunmak gerekir.

Terzi, marangoz ve fırın: bir sahip ve üç çalışan; demirci, bakkal, kasap, şifacı: bir sahip ve iki çalışan. Kapasite Toolkit üzerinden değiştirilebilir. İş arayan yetişkin, hayatta, başka iş sözleşmesi olmayan göçmen veya köylü uygun boşluğa başvurabilir. Aynı kişi iki işe atanamaz; çalışan olarak atanmak mülkiyet vermez. Sahip ölür, taşınır veya işletme kapanırsa ilişki sessizce başka NPC'ye kaymaz.

Ücret mevcut ekonomi üzerinden gerçek para transferidir; çalışma yapılmadan günlük para üretilmez. İş veren ödeme yapamıyorsa neden görünür. Sahip ile çalışan ayrı gösterilir; sahibi bulunmayan dükkân için hayalî sahip yaratılmaz. Yetkili çalışan da yoksa otomatik satış yapılmaz.

## Kabul testleri

- Aynı yapı paketini iki kez ekle; benzersiz oda/kapı kimlikleri ve doğru giriş/çıkış.
- Kaydet/yükle ve şablon güncellemesi sonrasında kullanıcı eşyaları ve kitaplık içeriği korunur.
- Her hazır odada kapı, masa, yatak ve kitaplığa yürünebilir rota vardır.
- Gündüz/gece ışık karşılaştırması; yağmurda dış taş ıslanırken kapalı oda kuru kalır.
- Oyuncunun dört yön ve oturma pozlarında ayak noktası, sakal ve atlas kenarları doğru.
- İmamsız oyuncu bireysel ibadet edebilir; imamlık yapamaz. Başka caminin sözleşmesi yetki vermez.
- Yarım bırakma, aynı gün tekrar, kayıt/yükle, dolu seccade ve uzaktan çağrı ödül açığı oluşturmaz.
- Uzaktaki NPC ibadetten güven kazanmaz; aynı tanık günde en fazla +1 kazanır.
- Sahip ve çalışan farklı kimliklerdir; işsiz başvurusu tek pozisyon doldurur, tekrar atama engellenir.
- Çalışan/sahip yokken satış, mesai dışında ücret ve kayıttan sonra çift maaş engellenir.
- Godot import, ana sahne açılışı, ilgili ibadet/kayıt/ekonomi/Toolkit regresyonları ve gerçek GPU görüntü kontrolü.

## Teslim biçimi

Onaylanan kapsam kod, kaynak PNG, şablon verisi, shader ve testlerle birlikte normal Git commitleri olarak main'e gönderilir. Push öncesinde origin/main yeniden kontrol edilir. Sonuçta commit SHA, deneme yolları ve gerçekten çalıştırılmış testler bildirilir. Bu tasarım belgesinin hazırlanması özelliklerin uygulanmış olduğu anlamına gelmez.
