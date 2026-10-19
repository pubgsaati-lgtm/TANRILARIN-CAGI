# V0.8 — Öğreti ve çatışma

Godot 4.7.1 ile geliştirilmiştir. Önceki oyun kayıtları yüklenebilir. Yeni kayıtlar aynı kullanıcı klasörüne V0.8 alanları eklenerek yazılır; eski bir sürümde yeni kaydı yeniden kaydetmek yeni alanları kaybettirir. Güncellemeden önce mevcut kaydınızı yedekleyin.

## Oynamak

ZIP'i tamamen çıkarıp `OYNA.bat` çalıştırın veya Godot'ta `project.godot` dosyasını açıp F5'e basın. `J · TOPLULUK` düğmesi ve J tuşu yeni yönetim ekranını açar. Paneldeyken simülasyon durur.

1. T ile topluluğu kurun. J → Öğreti bölümünde altı ilke arasından üç farklı ilkeyi ilan edin. Kuruluş ilkeleri kalıcıdır.
2. J → Köylüler bölümünden erzak yardımı, yardım sözü, mürit görevi, uzlaşma ve ihraç seçin. Olaylar NPC hafızasında kalır, eşleşmiş aile bireylerini de etkiler.
3. Vaiz günlük nüfuz kazanır, güçlendikçe kendi yorumunu sorgular. Kâtip günde 1 altına ilk eserden bir kopya üretir. Erzak sorumlusu günde 1 odun ve 1 taş getirir.
4. Şüphe 65'e ulaştığında veya sadakat 30 altına indiğinde mürit önce itiraz eder, ertesi gün hizip oluşturur, üçüncü gün ayrılır. İtiraz varken 5 altınlık uzlaşma sofrasıyla müdahale edebilirsiniz.
5. J → Kuyu/Konsey: kuyuyu araştırın, ertesi gün bulguyu açıklayın, onarım veya ihmal kararı verin. Sonuç bir sonraki gün güven ve saygınlığı etkiler.
6. Konsey güveni 40 olduğunda toplantı izni alın; katılım olasılığına 5 puan eklenir. Rakip vaizle tartışma ve ortak barış bildirisi günde bir kez kullanılabilir.
7. J → Günlük/Vaaz: köylülerin katılım koşullarını, kişilik tepkilerini ve sözlerinize ilişkin beklentilerini okuyun.

## Kavga

| Kontrol | Etki |
| --- | --- |
| Q | Yakındaki saldırgana öncelik veren yumruk. Saldırgan yoksa seçili yakındaki NPC, sonra en yakın bağımsız NPC hedeflenir. 5 güç harcar. |
| G | 8 güç karşılığında 1,5 saniye blok; hasarı %75 azaltır. 3 saniye bekleme. |
| X | Yakındaki kavgayı saygınlık, güven ve barış öğretisiyle yatıştırma. 10 güç, 8 saniye bekleme. |
| WASD | Uzaklaşarak çatışmadan kaçma. Sonuçlanmayan çatışmalar 35 saniyede dağılır. |

- Normal NPC yumrukları öldürmez; canı biten NPC bayılır ve 20 saniye sonra en az 25 canla evine döner. Oyuncunun canı biterse mevcut ölüm ekranı açılır.
- Mevcut ölümcül mürit emri korunmuştur. Bu emir ve buna karşı ölümcül öz savunma NPC ölümüne yol açabilir.
- Öfkeli, farklı görüşlü köylüler yakınlaşınca günde en fazla bir bağımsız kavga çıkabilir. Müritler liderlerini koruyabilir.
- Vaaz saldırıyla kesilir; oyuncu hareket ve savunma kontrolünü geri alır. Kavga sırasında zaman atlama ve yönetim/ev ekranına kaçış kapalıdır.
- Görgü tanıkları soruşturma açar. Ertesi gün konsey, saldırı için 5; ölüm için 20 altın ceza uygular. Oyuncunun suçuysa iki günlük vaaz yasağı da gelir. NPC'nin suçu oyuncuya yazılmaz.
- Kavgada zarar gören ziyaretçi, daha sonraki mürit adaylarının gelişini engellemez.

## Düzeltmeler

- Tarikatı yeniden adlandırarak ün biriktirme kapatıldı.
- Açıklama gibi sözcükler açlık sayılmaz; çok sözcüklü “yok ol” ifadesi ve Türkçe büyük İ işlenir.
- “Yardım etmeli” olumsuz emir sayılmaz; “bağış yapmasın” olumsuz olarak kalır.
- Olumsuz vaaz ilgiyi düşürür. Aynı vaazın tekrarında yeni ilgi artışı verilmez.
- Savunma yakın masum köylü yerine saldırganı hedefler.
- Eski kayıt yüklenirken mevcut oturumun anıları, görevleri ve bayılma süreleri taşınmaz.
- Konsey yaptırımı iki tarafın çatışma durumunu da temizler; saldırı modunda takılma önlenir.
- Yeni kayıtlar öğreti, olay aşaması, soruşturmalar, aile anıları, hizipler ve çatışma sürelerini korur.

## Test

`V08_TEST.bat` veya `powershell -File V08_TEST.ps1 -GodotExe "C:\Godot\Godot.exe"` çalıştırın. Testler ayrı geçici kullanıcı klasörü oluşturur, gerçek oyuncu kayıtlarına yazmaz. Import, V03–V07 regresyonları, üç V08 test dosyası ve ana sahne açılışı denetlenir; hatalarda sıfır olmayan çıkış kodu döner.

## Kapsam

Bu sürümde aileler ikili kimlik gruplarıdır. Konsey ve rakip inanç günlük karar simülasyonudur; haritada yeni muhafız karakterleri veya mahkeme binası yoktur. Kâtip ve erzak görevleri günlük üretimdir. Kuyu çok aşamalı yeni olaydır; eski olay havuzu korunur. Vaaz çözümleyicisi çevrimdışı kurallara dayanır, genel dil anlama modeli değildir. Mevcut piksel varlıkları korunmuştur.
