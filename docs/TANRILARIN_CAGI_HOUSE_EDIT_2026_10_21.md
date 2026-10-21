# HOUSE EDIT — Gerçek Ev Taşıma ve Tüm Odalara Erişim
Proje: TANRILARIN ÇAĞI · Dal: main · Godot 4.7.1

## Neden bazı evler hareket etmiyordu?
- Önceki WORLD SYNC sürümü 8 yerleşik yapıyı tamamen kilitlemişti.
- NPC evleri harita önizlemesinde hareket edebiliyor, fakat Harita Studio KAYDET yalnız maplayout.json yazdığı için world.json üzerinde kalan düzenleme kaydedilmiyordu.
- Bunlar iki ayrı gerçek hataydı.

## Düzeltilen taşıma akışı
- Oyunun kendi sabit Ev nesneleri: legacy_0, legacy_5 ve legacy_7. Sürüklenebilir; koordinatlar maplayout.json içindeki native_positions ile saklanır.
- NPC evleri: home.0, home.1... Sürüklenebilir; koordinatlar maplayout.json içindeki home_positions ile saklanır.
- Yeni konumlar Godot World.gd tarafından bina oluşturulmadan önce okunur; sprite, fizik ve AStar ayak izi aynı konumdan kurulur.
- Eski save yüklendiğinde ve köyler arası geçişte evin tapusundaki pozisyonu ile NPC'nin eve dönüş koordinatları senkronize edilir. NPC'ler zorla ışınlanmaz, tapu sahipleri/eşyalar/geçmiş değiştirilmez.
- Han, Demirci, Dokumacı, Samanlık, Tapınak gibi mevcut görev/işletme binaları şimdilik taşınamaz: başka sistemlerde sabit iş ve görev noktaları vardır. İzin verilmeyen taşıma JSON doğrulamasında da reddedilir.
- Yol ve başka bina ile yakın çakışma girişimleri editörde engellenir. Geçersiz harita JSON'u Godot'a yüklenmez.
- Reset ve Ctrl+Z koordinat değişikliğini geri alır. Orijinal evler Delete ile silinemez.

## Her odanın adresi
- Harita Studio > EV / BİNA İÇ MEKÂNLARI açılır listesi; 8 eski oyun binası + Karakuyu 10 NPC evi (Şile'de 6 NPC evi) ve Toolkit'ten eklenen uygun binaları içerir.
- Orijinal Han: karakuyu.native_han
- Orijinal Ev örnekleri: karakuyu.native_legacy_0, karakuyu.native_legacy_5, karakuyu.native_legacy_7
- NPC evleri: karakuyu.home_0 ... karakuyu.home_9
- Oda linkleri İç Mekân Studio'yu bu kimlikle açar ve çizimler mevcut interiors.json'daki ayrı odalara kaydedilir.
- ÖNEMLİ: Önceden Toolkit'te hazırlanmamış bir oda boş görünüyorsa, oyunun kaydedilmiş kişisel mobilya düzeni otomatik içe aktarılmış sayılmaz. İlk statik oda düzenini İç Mekân Studio'da oluşturup kaydetmek gerekir.
- ÖNEMLİ: Her odayı Toolkit'te açmak, her özel evin oyuncu tarafından E ile ücretsiz ziyaret edilebildiği anlamına gelmez. Oyun içi mülkiyet/giriş yetkisi hâlâ geçerlidir. Eski Han halka açık E girişini kullanır.

## Yeni araçlar
1. Harita Studio'da aşağı kaydırarak EV / BİNA İÇ MEKÂNLARI kısmını bul.
2. Seçim menüsünden istediğin evi seç, yanındaki bağlantıyla oda Studio'sunu aç.
3. Haritada Seç/taşı aracına geç. Bir Ev'i sürükle ya da X/Y değerlerini değiştir. İstersen Izgara = Serbest seç.
4. Seçili evi ilk yerine döndür düğmesi ve Ctrl+Z kullanılabilir.
5. KAYDET · PROJEYE (maplayout.json) de, sonra oyunu tamamen kapatıp yeniden aç.
6. Değişiklik sırasında kayıt başlarsa, işlem bittiğinde yeniden KAYDET uyarısı görünebilir; veriler silinmeden yeni değişiklikler taslakta kalır.

## Testler
- tests/HousePlacementEditorTest.cjs Node regresyonu: 18 oda, Ev ve NPC evini konumlandırma, yol/görev koruma, kaydet, reset ve Undo.
- Kod tarafında JS DOM simülasyonu PASS. Godot 4.7.1 Windows gerçek derleme ve oyuncu yürüme testi gerekiyor; push = PASS değil.
- main dışında dala, tapu kayıtlarına, PNG varlıklarına veya kullanıcı save dosyalarına dokunulmaz.
