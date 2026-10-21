# TANRILARIN ÇAĞI — Orijinal binalar / Harita Studio eşleştirmesi
21 Ekim 2026 · yalnız main

## Neden eksikti?
Oyunda World.gd içindeki HOUSES listesi 8 sabit bina üretirken Harita Studio yalnız 10 NPC evinin eski ikonlarını ve sonradan eklenen maplayout yapılarını çiziyordu. Bu nedenle oyundaki Han, Demirci vb. Toolkit haritasında yoktu. Yaşanan fark doğrudan oyunun farklı çizim kaynağından geliyordu.

## Mevcut yapıların korunması
- content/living/native-world-buildings.json, World.gd HOUSES listesinden çıkarılmış 8 sabit bina koordinatını içerir. Bu dosya bina üretmez; orijinal binaları yeniden yaratmaz.
- Toolkit bu sekiz yapı ile 10 NPC evini gerçek assets/visual/buildings PNG'leri ve anchors.json kapı bağlantılarıyla çizer. Düz zemin/oyun ışıkları hâlâ ayrı sistemlerdir ve Toolkit'in tam oyun ekranıyla aynı olduğu iddia edilmez.
- Orijinal 8 bina Toolkit'te yerleşik/korumalıdır; sürüklenip silinemez. Eski maplayout.json, world.json, tapular ve kayıtlar olduğu gibi kalır.
- Mevcut 10 NPC evi odası region.home_ID biçiminde düzenleyicide açılabilir; oyuna giriş için mülkiyet/erişim kuralları eskisi gibi geçerlidir.

## Mevcut Han
- Oyunun kendi Han'ı: World.gd HOUSES[2], Karakuyu/Sile dünya koordinatı (1605,494).
- Düzenlenecek oda: karakuyu.native_han (Şile'de sile.native_han).
- Toolkit Harita Studio harita üstündeki MEVCUT HANIN İÇİNİ DÜZENLE bağlantısını veya doğrudan orijinal Han'ı seçip oda bağlantısını kullan.
- Oyunda yeni bina oluşturmadan, mevcut Han'ın önündeki E noktasına bağlanmış halka açık bir property kaydı ilk çalıştırmada oluşturulur. Kayıtlar eskiden varsa üzerine yazılmaz.
- Han NPC gece ziyaretleri hâlihazırdaki 20:00–23:00 rutiniyle bu yerleşik binayı da hedefler.
- Kapı erişimi, Godot fizik engelleri, gerçek NPC akışı ve canlı Windows 10 testi hâlâ kullanıcı doğrulaması gerektirir.

## Hata
Game.gd:516 typed Array[Dictionary] değişkeninin koşullu Array ifadesiyle başlatılması çalışma zamanı tür hatasına neden oldu. Ayrı ve güvenli typed empty + koşullu atama ile düzeltildi.

## Denetimler
- tests/NativeWorldBuildingsTest.cjs: 8 bina, oyun kaynak listesi, han kimliği, görsel bağlantıları ve Game.gd regresyon koruması.
- JS test simülasyonunda: 8 orijinal bina + 10 NPC evi; native Han oda bağlantısı; silmeye karşı koruma kontrol edildi.
- Godot 4.7.1 Windows gerçek oynanış/derleme yapılmadan PASS verilmez.
