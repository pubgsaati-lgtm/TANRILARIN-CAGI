# TANRILARIN ÇAĞI — ASTRA V0.9 Check-up / 19.10.2026

## Kapsam ve doğruluk
Temel: Astra V0.9 + gotik HUD ve iki sayfalı kitap menüsü. GitHub main korunur; backup-pre-astra-v08 dalı korunur. Kod, ZIP içeriği ve Godot kaynak bağlantıları incelendi.

**Yapılan:** V0.9 ZIP açıldı; `tools/validate_project.py` çalıştırıldı ve statik dosya/sprite/referans testleri PASS verdi. GitHub güncel kaynaklarında girinti, çift fonksiyon, parantez ve entegrasyon bağlantıları ayrıca tarandı. Yeni regresyon testi ve manuel CI iş akışı eklendi.

**Yapılamayan:** Bu çalışma ortamında Godot 4.7.1 binary kurulu değil; resmi indirme erişimi başarısız. Godot derleyicisi ve gerçek Windows oyuncu oturumu doğrulanmadı. Statik PASS, oyun oynanış PASS anlamına gelmez.

## FIX-001 — Menü açıkken otomatik ziyaretçi diyaloğu
Önce: Gelen ziyaretçi, kitap/tarikat paneli açıkken "waiting" durumuna geçmişse oyun menünün arkasında yeni bir diyalog başlatabiliyordu.
Şimdi: Oyun duraklatılmışken ziyaretçi diyaloğu açılmıyor. Panel kapanınca konuşma normal başlayabiliyor.

## FIX-002 — Duraklatılmış vaaz sayacı
Önce: Modal diyalog sürerken vaazın dinleyici toplama süresi ilerleyebiliyordu.
Şimdi: Sermon arrival/gathering sayacı gerçekten duraklatılıyor. Bildirim kapanma sayacı ise oyundan bağımsız işlemeye devam ediyor.

## FIX-003 — Çalışma/maaş ve zaman atlama uyumu
Önce: Sadece günün 09–17 arasında olması tüm yaşayan NPC'lere iş kredisi verebiliyor; evdeki, kavga eden ya da dinlenen NPC de ücret kazanabiliyordu.
Şimdi: Normal zaman akışında yalnızca fiilen "work" davranışındaki NPC çalışma kredisi alıyor. En az üç oyun saati süren zaman atlamalarında, ekranda görülmeyen günlük mesai soyut olarak hesaplanıyor. Aktif dövüş, bayılma ve ölüm yine ücret kapsamı dışında.

## FIX-004 — Erken yapılan görevlerin kilitlenmesi
Önce: "Toplantı alanı kur" görevi gelmeden alanı inşa etmek veya ilk müridi erkenden edinmek, sonra aynı göreve takılma riski taşıyordu.
Şimdi: Görev geçişinde ve kayıt yüklemede önceden tamamlanan alan/ilk mürid otomatik tanınıyor.

## Yeni regresyon
`tests/CheckupV09.gd`: NPC'nin evde/çatışmada ücret alamaması, çalışma durumunda ücret alması, zaman atlamasında planlı mesai, menü arkasında ziyaretçi konuşması olmaması, görüşme sonrasında tekrar çalışması, modal vaaz süresi durması, toast kapanması, görev önkoşulu tanınması ve Astra/HUD modüllerinin bağlı kalması. **Test kullanıcı kaydına yazmaz.**

`V09_TEST.bat` -> `V08_TEST.ps1` izole kullanıcı veri dizininde tüm smoke testlerini ve yeni CheckupV09 testini koşar; loglar `.test-runs/<GUID>/` altında oluşur.
`.github/workflows/godot-smoke.yml` manuel iş akışında tüm sürümleri ve CheckupV09'u tarar.

## Kontrol edilen, henüz onaylanamayan alanlar
- Godot 4.7.1 import/parse ve gerçek Windows açılışı
- J topluluk paneli ve kitap ekranının ekran çözünürlüğü/ölçeklendirme
- 10 NPC'nin uzun oynanış sırasında A* navigasyonu, takip ve sıra sistemleri
- Kavga/blok/yatıştırma/bayılma/ölüm etkileşimleri ve 35 saniyelik çatışma kapanması
- Kayıtları V0.4/V0.8/V0.9 arasında açıp kapatırken kalıcılık
- Büyük zaman atlamalarında meslek ekonomisi, iklim ve performans
- NPC vaazına katılımın 0–2 ile başlaması ve havaya bağlı ayrılma

## Tasarım düzeyinde kalan eksikler
- Gerçek karakter/silah/cübbe sprite animasyonları profesyonel seviyede değil; bir kısmı 2D çizim katmanı.
- Ev içi tek odalı, mobilya çarpışmaları sınırlı.
- Suni NPC diyalog sistemi kural tabanlı, harici dil modeli değil.
- HDR/PBR zemin, su yansıması gibi gelişmiş sanat altyapısı yok.
- Konsey ve soruşturma sistemi başlangıç seviyesinde, genişleyen mahkeme/şehir sistemi yok.

## Windows'ta sıradaki adım
1. GitHub Desktop: `TANRILARIN-CAGI` → main → Fetch origin / Pull origin.
2. `V09_TEST.bat` çalıştır; başarısızsa `.test-runs` içinden ilk FAIL testinin stdout/stderr loglarını gönder.
3. PASS olursa `OYNA.bat` ile 20–30 dakika manuel test: J toplum, B kitap, T tarikat, H ev, V vaaz, G blok, X yatıştır, Q çatışma, kaydet/yükle.
4. PASS sonucu veya kanıtı olmadan "hatasız GOLD" iddiası yapılmayacak.
