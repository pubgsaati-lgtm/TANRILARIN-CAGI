# V0.1 Kontrol Raporu — 2026-10-19

## Otomatik olarak kontrol edilenler

- `project.godot`, `scenes/Main.tscn`, 4 Godot/GDScript betiği yerinde.
- GDScript kaynaklarındaki bütün statik/dinamik `res://...` asset yol referansları yerinde.
- 23 PNG başarıyla çözümlenebiliyor; 7 adet karakter sprite sheet'i 128×192 ve 4 yön × 4 kare.
- Kaynak metninde tırnak, parantez, köşeli ve süslü parantez dengesi kontrol edildi.
- HTML V0.2 kaynak dosyasının kopyası Godot proje klasöründe korunuyor.
- `project.godot`, sahne, kod, rehber ve görseller tek dizine bağlı.

## YAPILAMAYAN TEST — MUTLAKA YAPILMALI

Bu çalışma ortamında **Godot binary/editor kurulumu ve dışarıdan indirimi mümkün olmadı**. Bu nedenle:

- GDScript'in Godot editöründe derlendiği/hatayı sıfırladığı teyit edilemedi.
- İlk F5 açılışı, NPC path, HUD etkileşimleri, renderer ve ses, gerçek Windows 10/11 Godot çalışma testi yapılamadı.
- `tools/WINDOWS_GODOT_TEST.bat` test yardımcısı hazır, ama burada **çalıştırılmadı**.
- `docs/SAHNE_ONIZLEMESI.png` PNG varlıklardan birleştirilmiş **temsili sanat/arayüz maketi**, gerçek Godot ekran yakalaması **değil**.

## İlk kullanıcı testinde öncelikli doğrulanacaklar

1. Parser veya bulunamayan asset uyarısı olmadan F5 açılış.
2. Merkez Karakuyu görünümü, WASD kontrolü, ev colliderları.
3. Vaazın 3 fazı, NPC'lerin yaklaşması/ayrılması.
4. 6 oyun saati cooldown; +1 Saat, +1 Gün ve hız kontrolleri.
5. Tek NPC ziyaretçisi diyaloğu ve katılma kararı; sağ mürit listesi.
6. Odun/taş görevleri, sunak inşası, kayıt/yükleme.
7. Kış 275. gün ve açık havada dinleyici olmaması.

Bu rapor hiçbir Godot runtime özelliğine `PASS` demiyor; yukarıdaki ilk grubun durumu **statik kontrol PASS**.
