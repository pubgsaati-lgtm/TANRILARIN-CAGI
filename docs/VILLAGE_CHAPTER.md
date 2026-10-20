# Tahıldan Sofraya — Karakuyu hikâye paketi

## Oyunda başlama

Leyla, İlyas veya Emre ile tanışıp konuşma ekranındaki **Köy hikâyesi** seçeneğini aç. İlyas dükkândaysa önce demirciye gir, tezgâha yaklaş ve **Dükkân sahibiyle konuş** seçeneğini kullan.

- **Leyla — Kayıp değil, bekleyen tahıl:** Güneydoğuda su kıyısındaki değirmenin teslim defterini incele. Bulguları Leyla'ya anlat. Onarımdan sonra geri dönerek hikâyeyi tamamla.
- **İlyas — Bir çarkın hatırı:** Leyla'yla bulguları konuştuktan sonra İlyas'a 3 odun ve 2 taş veya 8 altın ver. 120 oyun dakikası sonra dişliyi yüz yüze teslim al. Değirmende çarka tak; montaj 20 oyun dakikası sürer. İlyas'a sonucu anlat.
- **Emre — Aynı sofrada:** Ortak sofra fikrini konuş. Değirmen onarıldıktan sonra 3 ekmek veya 6 altınla katkıda bulun. Handa 17.00–20.00 arasında Emre ve en az iki köylü gerçekten bulunduğunda sofrayı paylaş.

Han kuzeydoğudaki mevcut han binasından açılır; saatleri 08.00–20.00. Değirmen 08.00–19.00 arasında girilebilir. Görev günlüğündeki **Karakuyu · Tahıldan Sofraya** bölümü sonraki adımı gösterir. Görev dişlisi kalıcı görev durumunda taşınır, ticaret eşyası değildir.

Konuşma menüleri mevcut oyun gibi zamanı durdurur. Hazırlık veya misafir beklerken menüyü kapat. Bir akşamı kaçırmak hikâyeyi başarısız yapmaz; sonraki akşam devam edilebilir.

## Korunan davranışlar

- Mevcut kişilerin kimlikleri, sahiplikleri ve kayıt sistemi değiştirilmez. Yeni bölüm `life.living.village_chapter` altında sürümlü, doğrulanan bir kayıt kullanır.
- Eksik kaynakta ücret alınmaz. Katkı ve ödül aşamaları ikinci kez çalışmaz; kayıt yükleme de ödül çoğaltmaz.
- Ölen kişilerin yerine gizlice yeni NPC üretilmez. Günlük, gereken kişinin artık köyde bulunmadığını belirtir.
- NPC'lerin çatışma, takip, tören, inşaat ve mevcut görev rezervasyonları ana rutin sisteminde önceliğini korur. Yönetilen işletme sahibi yeni rutinle başka işe zorlanmaz.
- İlyas kendi dükkânını 19.00'da kapattıktan sonra hana katılabilir. Leyla ve uygun köylüler akşam yürüyerek gelir; ışınlanmış misafir yaratılmaz.
- Konuşma yalnız ilgili iç mekânda gerçekten bulunan kişiye yaklaşınca açılır. Han/değirmen oyuncunun ev deposu, yatağı veya mülk yetkisini sağlamaz.
- Diğer köylerde aynı yerel NPC numarası bu Karakuyu hikâyesini ilerletemez.

## Görseller ve sınırlar

Değirmen dışı, öğütme düzeneği ve ortak sofra özgün şeffaf PNG olarak paketlidir; diğer mobilyalar mevcut sanat paketinden kullanılır. Kaynak/prompt bilgileri `assets/visual/village/PROVENANCE.md` içindedir.

Bu paket üç yazılmış, birbirine bağlı hikâyedir; sınırsız üretilen görev sistemi değildir. Öğütme makinesi statik boyalı PNG'dir; onarım durumu yazı/ışıkla gösterilir, fiziksel çark animasyonu eklenmemiştir.

## Doğrulama

Godot 4.7.1:

- `RunVisualRegression.ps1 -RunName village-chapter-full`: 111 görev, 0 hata (import, ana sahne, GDScript ve Node kontrolleri).
- Son kayıt ve iç mekân kontrolleri: `chapter-save-final`, 5 görev, 0 hata. Gerçek izole kayıt yazma/yükleme, eski kayıt varsayılanları, ev düzeni ve envanter korunması.
- `VillageChapterTest`: bütün hikâye sırası, zaman/malzeme/mesafe koşulları, tekrar ödül engeli, kayıt doğrulama.
- `VillageVenueTest`: gerçek NPC yol bulma ve yürüme, kapı hedefi, eşya çarpışmaları, iç mekân yakınlığı, saat ve bölgeler arası dönüş.
- `PreviewVillageChapter.gd`: gerçek OpenGL/AMD GPU üzerinde han, konuşma, değirmen, dış görünüş ve günlük ekranları; motor hatası yok.

Test profilleri `.test-profile` altındadır. Gerçek kullanıcı kayıtları test için okunmaz veya değiştirilmez.
