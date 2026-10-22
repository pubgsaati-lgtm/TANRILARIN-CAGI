# TANRILARIN ÇAĞI — Cami Erken Giriş / Bekleme V1
22 Ekim 2026 · Yalnız GitHub main · Godot 4.7.1

## Davranış
- Beş vakit başlangıçları değişmez: 05:00, 12:00, 14:30, 17:45, 20:30.
- Uygun köylüler 90 oyun dakikası önce kendi günlük rutinlerinden ayrılarak cami civarındaki farklı kuyruk noktalarına yürüyebilir.
- İbadetten 30 dakika önce **kapıdan içeri kabul penceresi** açılır. Herkes aynı dakika yürümez: kişi kimliğine ve güne göre 28, 19, 11 veya 7 dakika kala ilk kapı girişini deneyebilir.
- Tek NPC kapının yürüyüş hedefini sahiplenir. Aynı anda 10 NPC doğrudan kapıya yönlenmez. Başarılı girişten sonra sıradaki için 4 dünya dakikalık giriş aralığı.
- Kapı eşiğine dışarıdan en çok 22 dünya birimi yaklaşmadan içeride görünmez. Eşiğe ulaşınca oyun motorunun mevcut giriş/oda temsil sistemine geçer.
- Kapısı 12 dakika boyunca tıkalı kalan NPC, o vakitten vazgeçer ve kapı önünden uzaklaştırılır. Bu sayede bütün cemaat bir kişiye takılı kalmaz.
- Erken girenler caminin iç odasında mevcut FurnitureSeats/elle çizilen seat_boxes noktalarından boş bir yere yürür ve oturur. Görünür NPC misafiridir; hayalet değildir.
- Erken girenler **gathering status** durumuna geçmez, ibadet animasyonu/ibadet ödülü/zaman sayacı erken başlamaz. Ekranda **İBADETE X DK · N KİŞİ İÇERİDE BEKLİYOR** bilgisi çıkar.
- Vakit gelince toplantı status = gathering olur, bekleyenlerin oturma noktaları korunur ve önceden seçilen NPC'ler yeniden kapıya çağrılmaz.
- Asıl 30 dünya dakikası süresince cami yerel sayacı 60 dakika gösterir. Bitişte exiting_ids ile var olan sıralı iç kapıya yürüme / dış kapıdan çıkma akışı devam eder.

## Neden kilitleniyordu?
- Eski Gatherings.advance fonksiyonu yazılmıştı ama LifeSystem.advance içinde çağrılmıyordu. Bu nedenle toplu kapı, oturma ve çıkış durum geçişleri oyun saatinde düzenli ilerlemiyordu. Bu eksik çağrı eklendi.
- Eski kapı hedefi ibadet anında bütün uygun NPC'ler için kullanılabiliyordu. approach owner + kapı bekleme/timeout kontrolü eklendi.
- Statik çarpışma ve kişisel alan sistemleri korunur. NPC'lerin kapı önünde tamamen birbirini kilitlemediği Windows oynanış testi gerektirir.

## Ayarlar (content/living/worship.json)
- travel_lead_minutes: 90
- early_entry_minutes: 30
- entry_interval_minutes: 4
- door_timeout_minutes: 12
- duration: 30 dünya dakikası
- ceremony_minutes: 60 yerel dakika
Yukarıdaki yeni alanlar opsiyoneldir, eski yapı/kayıtları bozmaz; Worship.load_config aralıklarını doğrular.

## Deney
1. main dalını güvenle çek; Windows'ta OYNA.bat derleme kontrolünü geçir.
2. Örneğin sabah ibadetinden önce **03:30** civarı caminin yakınında dolaş; gelenlerin ayrı sırada beklediğini gözle.
3. **04:30–05:00** aralığında kapıyı izle: NPC'ler sıra geldikçe gerçek E kapısına yürümeli.
4. **04:45** civarı oyuncu camiye girsin: erken gelenler seccadede oturmalı, üstte İBADETE ... DK mesajı olmalı.
5. **05:00** itibarıyla İBADET 0/60 başlamalı. Daha önce oturanlar tekrar kapıya gitmemeli. 05:30 dünya saati bitiminde içeriden sırayla çıkmalılar.
6. Her vakitte en fazla boş ve erişilebilir seccade kapasitesi kadar NPC yerleşmeli. Boşta kalanlar salonun yürünebilir alanını tıkamamalı. Üzerine çarpışma boxı çizdiğin mobilyalar korunmalı.
7. Kayıt/yükleme, başka köye gitme, NPC ölmesi/kaçması ve hız artırma tekrar sınanmalı.

## Test
- node tests/WorshipEarlyEntryRegressionTest.cjs (statik/dosya entegrasyonu)
- godot --headless --path . --script res://tests/WorshipEarlyEntryGodotSmoke.gd
- tests/WorshipDoorQueueRegressionTest.cjs (eski kapı/çıkış regresyonu)
- Windows'ta gerçek Godot 4.7.1 ve oyuncu testi olmadan PASS verilmez.

Koruma: PNG, iç mekân odaları, tapular, kullanıcı kayıtları, graphics-painterly ve graphics-painterly-OLD-BACKUP değiştirilmez.
