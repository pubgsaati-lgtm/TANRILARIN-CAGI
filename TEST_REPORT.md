# Dal geçişi doğrulaması — 20 Ekim 2026

Godot **4.7.1.stable.official.a13da4feb**, GL Compatibility; test edilen proje graphics-painterly çalışma kopyasının kökündedir.

- Godot editor import: çıkış 0, hata yok.
- Karakter, envanter/HUD, adaptör, altı iç mekân, çevre, oynanabilir akış ve gerçek fare sürükle-bırak testleri: **7/7 PASS**.
- Pelerin regresyonu: omuz bağlantısı testi eski kodda çıkış 1 ile başarısız oldu; yeni kodda PASS. Idle, walk ve attack karelerinde ölçülmüş boyun noktaları kontrol edilir; etkileşim dönüşü ve ölüm görünürlüğü testleri de geçer.
- Sekiz yön × üç hareket için gerçek GPU pelerin önizlemesi incelendi (`tests/preview_cape.gd`).
- Ana sahne açılışı ve otomatik oynanış görüntü akışı: çıkış 0, `CAPTURE_COMPLETE`, hata yok. Köy, gece/yağmur, dergâh, kış, envanter ve yakın ekipman görünümü üretildi.
- GPU: AMD Radeon RX 9070 XT; ana oyun çizimi 1600×900.
- Önceki teslimdeki **302 PNG** yeni depo kökünde SHA256 ile birebir doğrulandı. Ham atlaslar, normal/AO/roughness haritaları ve sanat lisansları kaynakta tutulur.

Komut: `RunTests.ps1 -GodotPath <Godot 4.7.1 exe>`. Testler `.test-profile/` altında ayrı kullanıcı profili kullanır; mevcut oyun kayıtlarına dokunmaz. Ham loglar `test-results/`, GPU görüntüleri `screenshots/` altında yerel olarak oluşur; bunlar Git'e eklenmez. EXE bu geçişte üretilmedi veya pushlanmadı.

## Geçmiş ve kapsam

Eski graphics-painterly ucu `b4f97a4854c3b02165200d7962d0931e372c9e9d`, `graphics-painterly-OLD-BACKUP` dalında korunur. Eski dosyaların kaldırılması ve yeni kök projenin eklenmesi ayrı normal commit'lerdir. Force push/reset/clean kullanılmaz. `main` bu çalışmanın hedefi değildir.

Eski mekanikler bu sürüme henüz aktarılmadı; eski testler ve mekanikler yedek dalda korunur. Buradaki testler yeni Visual Engine testleridir. Tüm donanımlarda performans veya eski kayıt uyumluluğu iddia edilmez. 2D grafik ve sanat sınırlamaları README ve ASSET_PROVENANCE belgelerindedir.
