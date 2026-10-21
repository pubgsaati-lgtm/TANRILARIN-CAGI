# Harita Studio — Living yerleşim bölgeleri
**Dal:** main · Godot 4.7.1 / Windows 10

## Kullanım
1. Toolkit > Harita Studio'yu aç. PNG galerisinin hemen altındaki, haritanın hemen üstündeki **LIVING BÖLGESİ ÇİZ** düğmesini kullan.
2. Haritada boş bir yere basılı tutup sürükle; en az **200×200** dünya birimi bir dikdörtgen oluştur. Her kutu diğer service zone kutularıyla aynı çizim tarzında **Living 1**, **Living 2** olarak görünür. Birden fazla alan çizebilirsin.
3. **Living seç / taşı** ile normal seçime dön. Bir Living kutusunu seçebilir, sürükleyebilir, genişlik/yüksekliğini değiştirebilir, Delete ile kaldırabilir, Ctrl+Z ile geri alabilirsin.
4. Üstteki **KAYDET · PROJEYE** ile content/living/maplayout.json içine kaydet. Eski housing_zones veri alanı korunur; yeni şema/silme/migrasyon gerektirmez.
5. Oyunu yeniden başlatıp yeni ailelerin yerleşmesini gözlemle. Göçmen aileler boş ve güvenli Living noktalarını arar; kaynak/işçi ve NPC ekonomik koşulları sağlandığında inşaata başlar. Bu nedenle çizim tek başına anında ev oluşturmaz.

## Kurallar ve koruma
- Living bir **konut imar bölgesidir**; water, cemetery, meeting, worship gibi mevcut oyun kaynak bölgelerinin yerini almaz ve zones.json dosyasını değiştirmez.
- Yeni göçmen evleri Living alanına bağlıdır; Living yoksa yeni göçmen konutu için geçerli konum yoktur.
- Yerleşim araması, yol koridorlarını, mevcut binaları, mezarları ve korunan oyun bölgelerini reddeder. Living kutusunun bir kısmı yola taşıyor diye yolun üstünde ev yapılmasına izin verilmez.
- Değişiklikler **mevcut bina/PNG/tapu/kayıtları silmez**. Eskiden kurulmuş evler olduğu gibi kalır. Yeni Living alanlarını silmek geçmişte tamamlanan yapıları silmez.
- Tesis seçimi ve çizimi için **Çarpışma çizimi** aracı kapalı olmalı. Living düğmesi bu modu otomatik kapatır.

## Denetim
- node tests/LivingZoneEditorTest.cjs (DOM simülasyonunda çizme, JSON doğrulama, kaydet, sil ve geri al).
- Windows'ta Harita Studio'yu fiziksel olarak açıp seçme/çizme/yükleme ve gerçek Godot'ta yeni göçmenin ev yeri seçimi ayrıca denenmelidir. Git push tek başına PASS değildir.
