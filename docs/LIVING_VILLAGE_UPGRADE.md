# Köy etkileşimleri ve karakterler — 20 Ekim 2026

- E hedefi ve ekrandaki etkileşim ipucu aynı en yakın hedef seçimini kullanır. Duvar görüş hattını keser; eski konuşma kısayolu da bu kontrolü uygular.
- Kuyu ve meydan masalarının ayak izleri çarpışma ve yol bulma sistemine eklendi.
- Kasap, bakkal ve demirci kapısından ayrı iç mekâna girilir. Tezgâha yaklaşıp E veya çalışan üzerine tıklama ile alışveriş açılır. 08.00–19.00 mesaisi ve yaşayan satıcının gerçek konumu doğrulanır. İşletme sahipliği korunur.
- Ev kapısında çalma, gecikmeli yanıt, evde bulunma/uyku kontrolü ve süreli davet vardır. Oyuncunun kendi evi davet istemez.
- Stok, para ve kapalı dükkân gerekçeleri gösterilir; alışverişten sonra stok ve para yenilenir.
- Ziyaret odası oyuncunun ev deposuna, üretimine veya yatağına uzaktan erişim sağlamaz. Ev düzeni kaydedilirken ziyaret odası eski evin üzerine yazılmaz.
- Yetişkin, kadın ve çocuk için gerçek PNG yürüyüş atlasları ve dört yönlü oturma görselleri eklendi. Ayak noktaları normalize edilir; yönlü kıyafet katmanları korunur.
- NPC selamlaşırken oyuncuya döner. İş animasyonları PNG gövde üzerinde mevcut el/alet hareketlerinden oluşur; ayrı elle çizilmiş meslek animasyon atlasları değildir.
- Diyaloglar güncel ihtiyaç, yardım/söz hafızası, bilinen olaylar, güven ve tekrarlanan sorulara göre değişir. Bunlar durum tabanlı yazılmış yanıtlar; sınırsız üretken diyalog değildir.
- Kapı tokmağı, ayak sesi ve dükkân zili özgün WAV efektleridir.

## Doğrulama

Godot 4.7.1 ile `RunVisualRegression.ps1 -RunName living-final`: import, ana sahne, GDScript ve Node kontrolleri dahil 109 görev, 0 hata.

Son ziyaret/depo/uyku korumalarından sonra `living-last-guards`: 8 görev, 0 hata. Son yazı tipi ve yerleşim değişiklikleri ayrıca `PreviewLivingVillage.gd` üzerinden gerçek OpenGL/AMD ekranında çalıştırıldı; `LIVING GPU PASS`, motor hatası yok.

Testler ayrı `.test-profile` kullanıcı dizinlerinde çalışır. Gerçek oyuncu kayıtları kullanılmaz. Önizlemeler `tests/PreviewCharacters.gd` ve `tests/PreviewLivingVillage.gd` ile yeniden üretilebilir.

Bu kontrol tüm olası oyun durumlarının hatasız olduğuna dair garanti değildir. Yeni iç mekânlar aynı oda iskeletini mesleğe özel PNG eşyalarla kullanır; bütün evler için benzersiz mimari oluşturulmamıştır.
