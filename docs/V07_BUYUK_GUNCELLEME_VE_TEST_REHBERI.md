# TANRILARIN ÇAĞI — V0.7 BÜYÜK GÜNCELLEME

Repo: pubgsaati-lgtm/TANRILARIN-CAGI — branch main.

## Yüklü 12 özellik
1. Hazır vaaz seçenekleri kaldırıldı. V ile yalnızca oyuncunun serbest metni kullanılır. Vaaz soğuması 6 oyun saati.
2. Yağmur, kar, ün, yakınlık, iş ve kişiliğe göre başlangıçta 0–2 kişi gelebilir; dinleyiciler gecikmeli yaklaşır, kötü havada ayrılır.
3. H ile 12 altına ev al / 10 odun+5 taşla inşa et. E ile gir. Çift boyutlu oda, sürüklenen ve döndürülen mobilyalar; Uyu, Otur, Şömineyi Yak, Sandığı Aç. Yerleşim kaydedilir.
4. B ile kitap yaz: çift parşömen sayfası, başlık, 100 sayfa çifti, yeni eser, otomatik kopya (birim altın), kitap standı, NPC kabul/ret, günler içinde okuma ve başka NPC'ye ödünç verme.
5. HUD saygınlık barı, ün ve korku.
6. 360 gün = 1 karakter yaşı; başlangıç yaşı 26.
7. T ile tarikat kur/adlandır.
8. Tarikat için 6 renk ve model cübbe/sarık görünümü; kurucu ve müridler üzerinde 2D çizim katmanları.
9. R ile Rüyaya Gir (15 mana), Cin Musallatı (30), Kehanet (22), Karanlık Ritüel (40); büyü parçacıkları.
10. NPC korku/öfke/şüphe/güven/merak gibi tepkileri ve kelime tekrarlarının sınırlı etkisi.
11. Vaazda saldırı, Q ile savunma, karşılıklı vuruş, HP, kan parçacıkları, ölüm, ölü NPC kalıcılığı, ölüm ekranı.
12. Mürit bağlılığı (İlgili/Şüpheci/Bağlı/Âşık/Tutkulu/TAPIYOR), toplantıda Beyinlerini Yıka seçeneği, sadakatle NPC öldürme emri. Mürit hedefe yürür, hedef savunur, tanıklar tepki verir ve mürit oyuncuyu koruyabilir.

## Kontroller
WASD: yürü; E: NPC ile konuş / eve gir; V: vaaz; B: kitap; T: tarikat; R: büyü; H: ev; Q: yakın dövüş; ESC: kapat; F3: hava; F4: 90 gün ileri (test); KAYDET/YÜKLE mevcut HUD'da.

## Test
1. GitHub Desktop Fetch origin → Pull origin (yalnız TANRILARIN-CAGI).
2. V07_TEST.bat çalıştır. Godot import + V0.7 smoke + V0.6 smoke + V0.5 smoke çalışır. Windows/Godot 4.7.1 PASS burada henüz doğrulanmadı.
3. Başarılıysa OYNA.bat ile aç. B'de kitap yaz, bitir, kopyala, stand kur. NPC'ye E ile teklif et, günleri ilerlet, kitap okumasını izle.
4. T'de tarikat kur ve kıyafet uygula; H'de ev al, iç mekânda yatağa Uyu, mobilyayı sürükle, kaydet/yükle.
5. R'de bir NPC'ye büyü yap; V ile vaaz sırasında ilk başta az dinleyici, yağmurda daha az katılımı gözle.
6. Mürit kazan, toplantıda sadakat geliştir, hedefe saldırı emri ver. Q ile kendini savun. Ölüm olayları kayıtta kalıcıdır.

## Loglar
V07_IMPORT.log — GDScript/asset import
V07_TEST.log — V0.7 smoke
V07_REGRESSION.log — V0.6 smoke
V07_V05_REGRESSION.log — V0.5 smoke
GODOT_OYNA_HATA.log — normal oyun başlatma

## Sınırlar (gizlenmiyor)
Bu çalışır altyapı için gerçek Windows/Godot oynanış PASS testi yapılmadı. Evin şu an tek odası var ve oda editöründe çarpışma tam değil. Kitap çift parşömen TextEdit görünümündedir (gerçek 3D sayfa çevirme yok). NPC'ler kural tabanlıdır; uzaktaki bir dil modelini çalıştırmaz. Cübbe/sarık ve bıçaklar basit çizim katmanlarıdır; profesyonel 8-yön animasyon paketleri değildir. Köy muhafızları/mahkemeler henüz tam simülasyon değildir. Bunlar sonraki görsel/denge aşamasıdır.
