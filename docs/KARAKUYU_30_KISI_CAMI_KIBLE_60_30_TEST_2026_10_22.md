# TANRILARIN ÇAĞI — Karakuyu 30 NPC / Seccade / 60 Dakikalık Cami Testi
Tarih: 22.10.2026 · main · Godot 4.7.1

## Nüfus
- Gerçek oyun kadrosu 30 NPC: eski karakterler 0–9 aynı kalır; yeni 10–29 kimlikleri eklenir.
- 20 yeni köylü eski 10 eve hane üyesi olur. Yeni ev / tapu / sahiplik sıfırlama yoktur.
- Eski 10 kişilik kayıtlar okununca eksik yeni kişiler eklenir, kaydedilmiş 0–9 değiştirilmez.
- Şile nüfusu aynı kalır. 30 NPC, hepsinin ibadete katılacağı anlamına gelmez; sağlık, mesafe, iş, yol ve kapasite uygulanır.

## Seccade
- Camide bir ayrı PNG seccade = bir NPC. Tek oturma noktası her eşyanın geometrik tam ortasında.
- Cami yönü 3 = yukarı/mihraba doğru, CharacterVisual.direction(Vector2.UP) ile doğrulandı.
- İbadet salonunda seat_count alanı daha büyük olsa bile fiziksel seccade başına bir kişi atanır.
- Toolkit oturma önizlemesi mescit türünde tek bir nokta çizer. Oturulabilir tiki ve otomatik minder/halı işaretleme kullanılabilir.
- Konuklar kapıdan ayrı oturma noktalarına yürür. Yer dolunca kimse başka bir NPC'nin üstüne oturmaz.

## İki zaman ölçüsü
- Dünya saati: ibadet 30 oyun dakikası sürer.
- Cami içi tören saati: aynı süre 60 yerel dakika olarak gösterilir.
- Aktif ibadette oyuncu caminin içindeyken dünya zaman akışı 0.5 katsayısıyla yavaşlatılır; cami dışındaki diğer anlarda normaldir.
- Cami ekranında 0/60 – 60/60 ilerleme metni gösterilir.
- İbadet başlangıç saatleri: 05:00, 12:00, 14:30, 17:45, 20:30.

## Windows kabul adımları
1. main dalını güvenle Pull et, OYNA.bat ile açıp sıfır GDScript derleme hatası kontrol et.
2. Karakuyu'da 30 ayrı NPC'nin göründüğünü; eski 10 kişinin kayıtlarının korunduğunu denetle.
3. İç Mekân Studio'da her seccadenin oturulabilir tiki açık olsun, cami türü mescit olsun. Kaydet.
4. Bir vakitten 60–90 oyun dakikası önce camiyi izle. Köylüler fiziksel olarak kapıya yürüsün; ışınlanma olmasın.
5. Camide NPC'ler tek seccadeye tek kişi, tam ortada, yukarı dönük otursun. Saat 60/60 olduğunda yerler boşalsın.
6. Kayıt/yükleme ve köyler arası dönüşte nüfus, kapılar, ev sahipleri ve mobilya korunsun.

## Test dosyaları
- tests/KarakuyuThirtyPrayerRegressionTest.cjs
- tests/CamiSeatingSmoke.gd
- tests/VillageThirtyGodotSmoke.gd
- tests/WorshipScheduleGodotSmoke.gd

NOT: GitHub push ve statik kod kontrolü, fiziksel Windows/Godot oynanış PASS değildir.
Yedek dallara, oyun kayıtlarına ve var olan PNG/oda verilerine dokunulmaz.
