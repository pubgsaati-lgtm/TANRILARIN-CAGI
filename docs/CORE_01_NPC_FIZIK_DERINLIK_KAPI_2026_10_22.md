# TANRILARIN ÇAĞI — CORE-01 NPC Fiziği / Katman / Kapı
Tarih: 22 Ekim 2026 · yalnız main · Godot 4.7.1 / Windows 10

## Görülen problem
Karakuyu camisi canlı oyunda oyuncu NPC'nin içinden geçebiliyor, NPC ekranda oyuncunun üstünde çiziliyor, dış kapıda ve seccade önünde insanlar iç içe görünebiliyordu. Eski kodda V07Home.walkable yalnızca sabit mobilya/duvarı kontrol ediyordu ve V07Home._draw bütün misafir NPC'leri en sonda çiziyordu. Köyün oyuncusu CharacterBody2D iken köylüler Node2D olarak fiziksizdi.

## Değişen mekanikler
1. İç mekân: oyuncu ve yürüyen/oturan misafirlerin ayak noktası etrafında 12+12 birim kişisel alan kontrolü. Oyuncu WASD hareketi bu alanı geçemez; iç mekân misafirleri de oyuncunun ve birbirlerinin yakınından geçemez.
2. Mevcut çakışma yükleme/kapı durumunda çözülmez bir kilit oluşmaması için, halihazırda üst üste duran iki karakterin birbirinden uzaklaşması engellenmez. Küçük adımlarla kontrol yapılarak yüksek FPS düşüşünde içeriden geçme azaltılır.
3. Oyuncu oturduğu yerden kalkarken en yakın yürünebilir ve NPC'den boş noktaya taşınır.
4. İç mekân çizimi: oyuncu, NPC ve solid eşyalar tek Y/ayak sırası listesinde çizilir. NPC her zaman oyuncunun önünde görünmez; hangisinin ayağı daha aşağıdaysa önde görünür. PNG'nin floor/wall/ceiling katmanları korunur.
5. Dış köy: Node2D köylülerine oyuncunun mask 2 fizik katmanına uygun küçük StaticBody2D çocuk collider eklendi. NPC görünmez olduğunda, camiye girdiğinde, öldüğünde bu collider devre dışı bırakılır; böylece cami kapısı kapalı gibi kalmaz.
6. Eski ibadet kapı durumları korunur: E hotspot'una yürüyüş ve eşikten kabul, iç mekânda ENTRY'ye yürüyüş ve sıralı dışarı çıkma; save'de exiting_ids kuyruğu. CORE-01 bu kayıt alanlarını değiştirmez.

## Bilinen sınırlar
- StaticBody2D, dış dünyada oyuncu-NPC çarpışmasını sağlar; bütün köy NPC'lerini CharacterBody2D'ye dönüştürmez. Dış NPC-NPC hareketinin tam kalabalık kaçınma sistemi ayrıca derin test ister.
- İç NPC-NPC çarpışması basit ayak mesafesi kullanır; kapı tıkalıysa NPC yerinde bekleyebilir. Gelecekte kuyruk yeniden rota hesaplama, hareket niyeti/öncelik sistemi önerilir.
- Cami 30 NPC / 60 yerel dakika stres senaryosu ve fiziksel Windows/Godot testi olmadan FPS/oynanış PASS verilmez.

## Kontrol
- node tests/Core01NpcPresenceRegressionTest.cjs
- godot --headless --path . --script res://tests/IndoorNpcCollisionGodotSmoke.gd
- godot --headless --path . --script res://tests/OutdoorNpcColliderGodotSmoke.gd
- node tests/WorshipDoorQueueRegressionTest.cjs
- Windows'ta OYNA.bat ile derleme kontrolü, camiye giriş, ibadet boyunca WASD ile NPC'ye temas, NPC ön/arka yürüyüşü, kendi koltuğundan kalkış, sırayla giriş/çıkış ve kayıt yükleme.

## Git kuralları
Sadece main. graphics-painterly / OLD-BACKUP dokunulmaz. Reset/clean/force push yok. Mevcut PNG/oda/tapu/save dosyası değiştirilmez.
