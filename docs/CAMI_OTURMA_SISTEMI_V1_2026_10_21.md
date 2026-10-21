# TANRILARIN ÇAĞI — CAMİ OTURMA SİSTEMİ V1

**Dal:** main · Godot 4.7.1 / Windows 10
**Kapsam:** V07Home, FurnitureSeats, Gatherings, Interior Studio ve ibadet katılımı.

## Uygulama
- İç mekân eşyalarına **seatable** tiki ile isteğe bağlı **seat_count: 1–6** eklenir. Eski eşyalar bu alan olmadan aynen çalışır; varsayılan tek yer korunur.
- Interior Studio: PNG'yi seç, **Oturulabilir (minder/halı)** işaretle, 1–6 kişilik kapasiteyi belirle. Numara işaretleri salon üstünde görünür ve oyunun dekor katmanına kaydedilmez.
- Toplu işaretleme için **Minder ve halıları otomatik oturulabilir yap** düğmesine bas. Otomatik tespit PNG adına bakar: minder, cushion, seccade, kilim, rug, carpet, hali, halı. Eşyalar **floor** katmanına konur ve soldaki giriş yolu önizlemede kontrol edilir. Yanlış işaretlenmiş bir görselin tiki elle kapatılabilir.
- Uzun halı 2–6 kişiyi kabul edebilir; çok dar halıda fiziksel genişliğin izin verdiği kadar nokta açılır. Girişten ulaşılabilen gerçek yürünebilir noktalar kullanılır; 36 birimden yakın farklı koltuk noktaları tek noktaya sıkıştırılmaz.
- Yalnız bir kişilik eski oturma yerlerinin seat_id kimliği değişmez. Ek yerler seat_id:1, seat_id:2 olarak hesaplanır; var olan envanter/eşya kimlikleri ve kayıtlı oda silinmez.
- Oyuncu camiye sonradan girse bile Worship misafirleri FurnitureSeats üzerinden gerçek boş yere atanır; kapıdan saf/halı yerine yürüyerek ilerler ve var olan seated sprite ile oturur. İbadet bitince mevcut Gatherings.release ile koltuk doluluğu boşalır. Yer kalmayan NPC ayakta kalabilir.
- İbadet eden NPC altında eski yapay kırmızı sandalye dikdörtgeni çizilmez; halının kendisi görünür.
- Yeni kurgu oyun NPC'lerinde beş yetişkin erkek adayın yaratıcı inancı vardır; oyuncunun tarikata girmiş olmaları gerekmiyor. Her vakitte yaklaşık 3–4 kişiye davet çıkar; hastalık, görev, yol ve diğer engeller nedeniyle gerçek gelen sayı daha az olabilir. Eski kayıtların **açıkça belirtilmiş** inanç durumları değiştirilmez.

## Test
- Node: `node tests/CamiSeatingSchemaTest.cjs`
- Node: `node tests/WorshipFiveTimesRegressionTest.cjs`
- Godot: `godot --headless --path . --script res://tests/CamiSeatingSmoke.gd`
- Windows Toolkit: Cami odasını aç, aynı halıya 4 oturma noktası belirle, kaydet; yeniden açınca tik/kapasite korunmalı. Kayıt işlemi odanın kendi KAYDET butonundan yapılmalı.
- Windows oyun: Vakit başlamadan kapıya gelenleri izle, odaya E ile gir, ayrı minder/halı yerlerine yürüyüp oturmalarını kontrol et; +30 oyun dakikası sonra kalkıp normale dönmeleri ve kayıt/yükleme sonrası tekrar çalışması gözlemlenmeli.
- Oyun dosyalarını pushlamak, gerçek Windows Godot testi yapıldığı anlamına gelmez.

**Koruma:** maplayout, eski interiors.json, PNG, save, tapu ve diğer Git dalları silinmez. Cami odası yerel Windows'ta varsa o düzenin üzerine merkezi bir boş JSON yazılmaz.
