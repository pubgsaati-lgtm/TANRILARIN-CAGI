# TANRILARIN ÇAĞI – Tek tuşla Toolkit SAVE (21.10.2026)

## Kullanıcı akışı
- `TOOLKIT_BASLAT.bat` ile yerel sunucuyu aç. `file://` sayfasından Save işlemi çalışmaz.
- **Harita Studio → KAYDET · PROJEYE:** görünen haritanın `maplayout.json` belgesini aynı oyun klasörüne yaz.
- **İç Mekân Studio → KAYDET · PROJEYE:** bütün odaların `interiors.json` belgesini proje klasörüne yaz.
- Oyunu yeniden başlat. Kaydetmek için Bridge paketi indirmek, revizyon girmek veya terminal komutu kullanmak **gerekmiyor**.
- Her başarılı değişiklik `content/living/studio-backups/` içinde otomatik yedeklenir.
- Diğer açık editörün aynı dosyayı sonradan değiştirdiği anlaşıldığında eski taslakla üzerine yazmak reddedilir.
- Yanlış/eksik asset, geçersiz harita veya oda JSON'u reddedilir. Dolu harita/oda sıfır nesneli taslakla sessizce silinmez.
- Eski **Bridge paketi indir (yedek)** düğmesi isteğe bağlı alternatif olarak kaldı.

## Kullanıcının gönderdiği iki dosyanın durumu
- `interiors-bridge.json` → `karakuyu.toolkit_test_ev_1792554378919` odasına ait 21 gerçek dekor nesnesi var.
- `world-bridge-r1.json` → `documents.maplayout.regions.karakuyu=[]`; yani ekranda görünen cami/kapı o eski paketle indirilmemiş.
- Haritayı boş paketle kurmak yerine ekran görüntüsünden yaklaşık konumlu dış bina/E hotspot kurtarma paketi çıkarıldı. Kurtarılan yer sonradan Toolkit üzerinden değiştirilebilir.
- Önceki Toolkit sürümü örnek kapı ID'sini Türkçe `kapı_` başlığıyla üretmiş, ASCII kimlik şemasında reddediliyordu. Yeni araç `kapi_` kullanır; Kaydet eski `kapı_` kimliklerini dönüştürür.
- Kurtarma betiği eski var olan cami konumunu korur; yoksa yaklaşık konum atar. Diğer oda, yollar ve mülkler korunur.

## Sınırlar
- Bu özellik Godot `user://` oyuncu kayıtlarını değiştirmez.
- Sahiplik modeli hâlâ geçici `house` türündedir; köyden bağımsız imam/5 vakit cami sistemi ayrı geliştirme.
- Yeni kodun fonksiyonel Windows Godot/Chrome kabul turu kullanıcı bilgisayarında gereklidir.
