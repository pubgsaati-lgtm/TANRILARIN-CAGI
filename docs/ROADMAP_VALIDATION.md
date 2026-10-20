# Roadmap tamamlama turu — 20 Ekim 2026

## 21 Ekim: inanç, liderlik, sonuçlar ve tarihçe

- `six-features-full`: **129/129** başarılı; 121 GDScript testi, import, ana sahne ve 6 Node toolkit testi.
- Ardından ikinci kuşakta ölen liderin gerçek UID ile tutulmuş ilişki bağının temizlenmediği durum bulundu. `successor-partner-red` yalnız bu yeni koşulda başarısız oldu.
- Düzeltmeden sonra `successor-partner-final`: import, ana sahne, haleflik, ilişki, tarihçe, demografi, doğum ve yetim bakımı **8/8** başarılı. Son kod durumunun doğrulaması bu iki yeşil turun birleşimidir.
- Halef kimliği/yaşı, gerçek dosyadan kurucu kaydına dönüş, NPC işlem döngüsünün geri gelmesi, önceki ev düzeninin korunması, ölümde ilişkinin kapanması ve oyuncunun gerçek konumuyla yangın hasarı denendi.
- Kararların sonraki sonucu, aynı olayın tekrar ödül vermemesi, grup kasasının para yaratmaması, uzaktan işlemlerin reddi ve eski isteğe bağlı kayıt alanları denendi.
- GPU üzerinde dört yeni panel boş ve dolu içerikle 1440×810 çözünürlükte açıldı. Ekranlar `.test-runs/new-*.png`; hata içermeyen günlük `.test-runs/leadership-populated-gpu.log`.
- Tüm çalıştırmalar ayrı test profilleri kullandı. Kullanıcının gerçek kayıtları kullanılmadı; ortak manuel kabul turu henüz yapılmadı.

## Önceki tur

Godot 4.7.1 stable / Windows / GL Compatibility. Testlerin tamamı ayrı `.test-profile` dizinlerinde çalıştı; asıl oyuncu kayıtları kullanılmadı.

- `roadmap-release`: **124/124 başarılı**. Bütün keşfedilen GDScript regresyonları, import, ana sahne ve altı Node toolkit testi.
- Son kod incelemesinde iki sınır hatası bulundu: mağaradaki yemek için köyde sahte tanık ve yalnız oruç yiyeceği değiştiğinde eksik kitap çelişkisi konuşması.
- `faith-boundary-red`: yeni test tam bu iki hatada başarısız oldu; beklenen kusurlar yeniden üretildi.
- `roadmap-review-fixes`: bu düzeltmelerden sonra import, ana sahne ve etkilenen on regresyon **12/12 başarılı**.
- Her testin son sonucu birlikte değerlendirildiğinde **125 farklı kontrol, sıfır açık başarısızlık**. 125 sayısı tek bir toplu koşu değildir: 124'lük toplu tur ve son düzeltme turunun birleşimidir.
- Çalışma atlaslarında 48 pozun sınırları, farklı kareleri, doğru kimliği ve dört yönü doğrulandı. Gerçek Villager üzerinde yürüme → iş → saldırı → bayılma geçişleri ve duraklatma denendi. Bayılınca alet sallama pozu kalması düzeltildi.
- Mağara girişi, fiziksel mühre yürüyüş, gölet/kaya çarpışması, çıkış, eski şema, gerçek dosyada iç konumu saklama/yükleme ve tek ödül doğrulandı.
- Diyalog: bütün iki köy nüfusu, dinamik UID kayıtları, eski pilot eşleşmeleri, başka köyde aynı sayısal kimlik, zararsız önizleme ve kaydet/yükle.
- Yasaklar: gerçek yemek, gerçek hasar, gerçek kitap hırsızlığı; mesafe, duvar, savaşan tanık, istisna, saat sınırı ve tekrar cezası.
- GPU: mağara, 12 yönlü çalışma önizlemesi, 1440×810 yasak ekranı ve 1280×720 diyalog editörü/alt eylemler incelendi. OpenGL / AMD Radeon RX 9070 XT. Mağara başlığının görseli örtmesi düzenlendi.
- `tools/PlayAcceptance.ps1` PowerShell sözdizimi doğrulandı. Ortak oynanış için kalıcı, ayrı test profili açar.

Kanıtlar `.test-runs/roadmap-release/manifest.json`, `.test-runs/roadmap-review-fixes/manifest.json` ve ilgili loglardadır. Yeniden çalıştırma:

```powershell
./tools/RunVisualRegression.ps1 -GodotExe 'C:/Godot/Godot.exe' -RunName yeniden-kontrol
```

Birlikte manuel oynanış/kabul turu henüz yapılmadı. [Ortak test listesi](ORTAK_TEST_TURU.md) bunun içindir. Üç yeni meslek/kimlik atlası bütün meslekleri kapsamaz; ücretsiz diyalog koşul motorudur, LLM değildir.
