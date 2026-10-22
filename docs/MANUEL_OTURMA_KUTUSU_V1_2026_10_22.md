# TANRILARIN ÇAĞI — Manuel Oturma Kutusu V1
2026-10-22 · Sadece main · Godot 4.7.1

## Ne yapar?
İç Mekân Studio'da her PNG için kullanıcı tarafından çizilmiş oturma alanları. Her kutu ayrı bir kişilik. Minder, seccade, sandalye, koltuk, sedir ve uygun olan diğer tüm iç mekân görsellerinde kullanılabilir. Kutunun geometrik merkezi, NPC'nin son oturmuş görselinin konumudur.

## Kullanım
1. Toolkit > İç Mekân Studio > mevcut odayı aç. Önce eşyayı PNG listesinden veya kanvastan seç.
2. **Oturma kutusu çiz** düğmesini aç. Eşyanın üzerinde sol tuşa basılı tutup bir dikdörtgen çiz. Küçük bir kare de çizebilirsin; kutunun tam orta noktası oturma yeridir.
3. Bir eşyaya en fazla altı kutu. Bir koltuğa tek kutu, geniş sedire iki ayrı kutu gibi.
4. **Taşı / düzelt** ile çizili kutunun üzerine basıp istediğin noktaya sürükle. **Kutuyu sil** ile kutuyu kaldır.
5. **Otomatik yerleşime dön** düğmesi elle çizilmiş kutu bilgisini siler; eski otomatik koltuk konumlarını geri getirir.
6. Yukarı / Aşağı / Sol / Sağ **Oturma yönü** ayarı eşya üzerindeki kutulara da uygulanır. ↑ Yukarı, camide mihraba dönüktür.
7. Kutuların sınırlarını ve merkez numaralarını kanvas üzerinde kontrol et; en son **KAYDET**. Ctrl+Z/Redo ile taslağı geri al.
8. Oyunu kapatıp yeniden aç. NPC boş kutuya yürüyerek yaklaşır ve oturduğunda karakter görseli çizdiğin kutunun merkezine yerleşir.

## Mekanik
- JSON'da item.seat_boxes isteğe bağlı bir dizidir (0–6 kutu). Her kutu, PNG merkezine göre x, y, width, height değerlerini içerir.
- Eski eşyalarda seat_boxes alanı yoksa önceki oturma sistemi olduğu gibi çalışır.
- seat_boxes = [] bilerek hiç manuel oturma yeri bırakılmadığı anlamına gelir. Otomatik moda dönmek için alan silinir.
- PNG taşınırsa, dönerse veya aynalanırsa kutu eşyayla taşınır. PNG boyutu değiştiğinde oturma kutusu da yeniden ölçeklenir, nesne dışına çıkmaz.
- Halı gibi yürünebilen yüzeylerde NPC doğrudan kutu merkezine yürür. Katı/çarpışmalı koltukta yakın erişilebilir yaklaşma noktasına yürür, oturma görseli yine kutu merkezinde çizilir.
- 28 birimden yakın ayrı kutulara iki kişinin aynı anda atanmasına izin verilmez. Boş ve erişilebilir yer yoksa NPC oturamaz.
- Camiye özel tek seccadeye tek NPC kuralı, kutu çizildiğinde bir kutuya bir kişi olacak şekilde devam eder.
- Manuel kutular oturma verisidir; fizik engeli değildir. Çarpışma çizimi / eşya çarpışması araçları ayrı kalır.
- Gelişmiş 9 noktalı deformasyonda oturma kutusu o anki görsel konuma göre kaydedilir; sonradan ek yapılan mesh deformasyonunun kutu konumuna etkisi canlı Windows testinde ayrıca kontrol edilmelidir.

## Regresyon
- tests/SeatBoxEditorTest.cjs: çizme, taşıma, silme, Undo, kayıt-yeniden yükleme
- tests/ManualSeatBoxSchemaTest.cjs: 0–6, eski kayıt uyumluluğu, geçersiz ve taşan koordinatlar
- tests/ManualSeatBoxesGodotSmoke.gd: farklı koltuk ve halılarda görsel merkez, yön, 90 derece dönüş/ayna, erişilebilir yaklaşma, koltuk doluluğu ve bitiş
- Windows Godot 4.7.1 üzerinde gerçek açılış, eşya kayıtları ve NPC oturma görseli yapılmadan oyun PASS verilmez.
- Hiçbir PNG, oda, tapu, kayıt veya graphics-painterly yedek dalı silinmez.
