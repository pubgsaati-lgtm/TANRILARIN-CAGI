# TANRILARIN ÇAĞI · Visual Engine

Godot **4.7.1** projesi, `pubgsaati-lgtm/TANRILARIN-CAGI` deposunun **graphics-painterly** dalındaki yeni oyun temelidir. `project.godot` doğrudan depo kökündedir.

Önceki oyun `graphics-painterly-OLD-BACKUP` dalında, `b4f97a4854c3b02165200d7962d0931e372c9e9d` commit'inde korunur. Geçiş normal commit'lerle yapılmıştır. `main` değiştirilmez. Eski mekaniklerin taşınması sonraki aşamadır; bu sürüm eski kayıtları yüklemez, silmez veya taşımaz.

## Oyna

Bu dal kaynak proje olarak teslim edilir. EXE Git'e eklenmez. Windows export için Godot 4.7.1 export template'lerini kur, `build/` klasörünü oluştur ve hazır **Windows Desktop** preset'ini kullan.

Kaynak projede `project.godot` dosyasını Godot 4.7.1 ile aç ve **F6 yerine F5** ile demoyu çalıştır. İlk açılışta PNG içe aktarımı tamamlanmalıdır.

| Tuş | İşlem |
|---|---|
| WASD / oklar | Sekiz yönlü hareket |
| Shift | Koş |
| E | Kapıdan gir, konuş, iç mekânda etkileşim |
| Space / 1 | Saldırı animasyonu |
| I / C / J / M | Envanter / karakter / görev / harita |
| N | Gündüz–gece |
| R | Yağmur aç/kapat |
| T | Dört mevsim arasında geç |
| K / L veya 3 / 4 | Ölüm / dirilme örneği |
| Fare tekeri | 0,65–1,6 yakınlaştırma |
| F11 | Tam ekran |
| Escape | Paneli kapat; içeride dışarı çık |

Sağ üst menüden sis, kar ve fırtına da seçilir. Envanterde eşyayı uygun ekipman yuvasına sürükle; çıkarmak için boş çanta yuvasına bırak. Demir göğüslük, deri ceket, kılıç, balta ve pelerin karakter üzerinde ayrı katmanlardır.

Altı binanın kapısına yaklaşınca alt çubukta giriş adı görünür. Han, kilise, dergâh, ev, tüccar evi ve demirci kendi iç mekân düzenini ortak kit üzerinden üretir. Çıkıştan yürüyerek veya E ile köye dönülür.

## Paket içeriği

- `demo/`: yalnız bu örneğe ait hareket, kapı geçişi ve örnek NPC dolaşımı.
- `VISUAL_KIT/character/`: AnimatedSprite2D tabanlı sekiz yön, ekipman ve AnimationPlayer etkileşim hareketi.
- `VISUAL_KIT/inventory/`: bağımsız envanter modeli, doğrulanmış takas/kuşanma.
- `VISUAL_KIT/ui/`: sürüklenebilir paneller, ölçeklenen HUD, küre shader'ı ve eşya PNG'leri.
- `VISUAL_KIT/world/`: köy, çevre sistemi ve otomatik iç mekân üreticisi.
- `VISUAL_KIT/shaders/`: 2D yüzey ışığı, ıslaklık/kar, sis ve küre efektleri.
- `VISUAL_KIT/assets/`: ayrı PNG'ler, ham atlaslar, normal/AO/roughness haritaları.
- `VISUAL_KIT/adapters/`: eski oyunun gerçek kaynak sözleşmelerine göre hazırlanmış sınır katmanı.
- `tests/`: modül, gerçek fare sürüklemesi ve bütün demo akışı testleri.
- `screenshots/`: `-- --capture` ile yerelde üretilen gerçek Godot görüntüleri; Git'e eklenmez.

## Görsel teknolojinin sınırları

Işıklar ve gölgeler Godot 2D `PointLight2D`, `DirectionalLight2D`, `LightOccluder2D` ve PCF filtrelemesiyle çalışır. Yüzey shader'ı normal haritasını kullanır; AO ve roughness kendi hesaplamalarıyla renk ve parlaklık tepkisini değiştirir. **3D PBR, ekran uzayı yansıma, hacimsel sis veya gerçek zamanlı global illumination değildir.** Su birikintileri hareketli normal/parlaklık etkisidir; sahnenin aynası değildir.

Normal/AO/roughness PNG'leri albedodan türetilmiş kabartma tahminleridir. Gerçek taranmış malzeme seti olarak sunulmaz. Kar birikimi zemin shader'ındadır. Mevsimler zemin görünümü ve hava koşullarını değiştirir; her binanın dört ayrı mevsim atlası yoktur.

Ana karakter gerçek katmanlı Flare rig'ini kullanır. Yetişkin ve çocuk ayrı üretilmiş görsellere sahiptir; NPC yürüyüşleri iki gerçek pozdan oluşur. NPC'lere ayrı saldırı/ölüm sinematiği hazırlanmadı. Ana karakter etkileşimi AnimationPlayer ile yapılan ayrı eğilme/uzanma hareketidir.

Eski mekanikler bu yeni oyun temeline henüz taşınmamıştır. Adaptörler önceki kaynak incelemesi ve sahte host sözleşme testleriyle doğrulandı. Sonraki aktarım için `INTEGRATION.md` ve `SOURCE_AUDIT.md` dosyalarını kullan.

## Test

`RunTests.ps1 -GodotPath "C:\...\Godot_v4.7.1-stable_win64.exe"`

Komut önce temiz import kontrolünü, sonra yedi test grubunu çalıştırır. Godot test profili `.test-profile/` altında tutulur; gerçek kullanıcı kayıt dizini kullanılmaz. `TEST_REPORT.md` doğrulama kapsamını kaydeder. PNG sanatının üretimi ve lisans bilgileri `ASSET_PROVENANCE.md` içindedir.

Pelerin, katmanlı karakterin sabit bel/ayak konumuna değil, her animasyon karesindeki boyun/omuz noktasına bağlanır. Sekiz yönlü görsel inceleme: `Godot --path . --script tests/preview_cape.gd`; sonuç `test-results/cape_pose.png`.
