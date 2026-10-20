# İnanç paketi — doğrulama

Godot: 4.7.1 stable, Windows. Gerçek kullanıcı profili kullanılmadı.

- Toplu tur: 117 kontrol; 115 başarılı, 2 uyumsuzluk (PlayerAuditTest ve SmokeV04).
- Düzeltme turu: import, ana sahne ve etkilenen 20 regresyon = 22/22 başarılı.
- Yeni StatusWorkTest dahil, her kontrolün en son sonucu birleştirildiğinde: 118 farklı kontrol, 0 açık başarısızlık. Bu sayı tek seferde yapılan bir çalıştırma değildir.
- Önceki hatalar: İnanç kategorisinin varsayılan sayfası korundu; iş katılımı ile durum etkisine göre üretim ayrıldı. Zaman atlama üretimi aynı hesapla doğrulandı.
- Kayıt: BeliefSaveTest gerçek izole kayıt dosyasına yazdı/yükledi; yeni modüller çıkarılmış eski biçimle para ve ev düzeni korundu.
- UI: gerçek fare tıklaması, atölyede klavye yazımı, düzenleme/silme/önizleme; yüz yüze erişim ve duvar görüş denetimi.
- GPU: AMD Radeon RX 9070 XT / OpenGL Compatibility; karakter atlası, normal konuşma, diyalog atölyesi, yasak ekranı ve dört keşif noktası görsel olarak incelendi.
- Toolkit: InteriorStudioTest, StudioEditingTest, StudioUiTest, ToolkitBridgeTest, ToolkitTest, VisualToolkitTest toplu turda geçti.

Yerel kanıt klasörleri: .test-runs/belief-release-full, .test-runs/belief-release-fixes, .test-runs/dialogue-form-final, .test-runs/exploration-raster, .test-runs/character-diversity-final.

Yeniden çalıştırma: PowerShell'de tools/RunVisualRegression.ps1 -GodotExe <Godot exe yolu> -RunName <benzersiz ad>. Görsel kontroller tests/PreviewDoctrine.gd, PreviewDialogue.gd, PreviewExploration.gd ile tekrarlanabilir.

Bu kontroller geniş regresyon kapsamı sağlar; kullanıcının birlikte yapacağı bütün oyun kabul turunun tamamlandığı iddia edilmez.