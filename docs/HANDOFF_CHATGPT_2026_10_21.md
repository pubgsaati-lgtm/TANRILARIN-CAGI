# TANRILARIN ÇAĞI · Açık İş Devralma Kaydı · 21 Ekim 2026

Hedef: `main`. Önceki başlık: `ed780f61dcd72f5d432c8ad875d66078da095d30`. Yerel Windows klonunun **423 değişmiş dosyası / stash'i** GitHub bağlantısıyla değiştirilmedi veya silinmedi. `graphics-painterly` ve `graphics-painterly-OLD-BACKUP` dalları korunur.

## Bu çalışma kapsamında GitHub'a yazılanlar

- HANDOFF-01 — Manuel bitirilen çoklu vaaz oturumu, 10 konuşma sınırı, NPC oturum kazanç sınırı, kısa sözler, uzun vaazdan sıkılan dinleyiciler; NPC hızını %78'e düşürme; toolkit ziyaretçi doğuşunun yeni davetlilere bağlanması, AStar kontrolü.
- HANDOFF-02 — Bağımsız yeni oyun / kayıt yükleme / ayarlar / çıkış ekranı, isim seçimi; babadan kalan evin ilk anahtar açılışı ve anlatısal anahtarlık durumu (sürümlü oyun kaydına isteğe bağlı alanlar); materyal test odasına oyun içinden giriş; başlatıcı headless testlerde gerçek Main sahnesini çağırır.
- HANDOFF-03 — Kullanıcı kayıtlarından ayrı görsel tercih dosyası: efekt açık/kapalı, yoğunluk, hafif/kapalı sis, sıcak/korku/normal renk teması; 2B malzeme görsellerine uygulanır; HUD oyun içi CanvasLayer olarak korunur.
- HANDOFF-04 — NPC akşamları birbirinden farklı park/meydan noktalarında toplanabilir, mevcut görev rezervasyonları önce gelir; tanınmayan kişi bilgileri Konsey, yerleşim, liderlik ve uzak hedef panellerinde kısmen gizlenir.
- HANDOFF-05 — Gerçek `toolkit/sermon.html` ifade editörü, 5 tepki ekseni, cümle/NPC mizacı önizlemesi; geçerli `content/living/sermon_phrases.json` oyunda `SermonLexicon.gd` üzerinden okunur.
- HANDOFF-06 — İnanç siyaseti/liderlik ekranlarında kariyer eşiği görünürlüğü ve pasif düğmeler; Platinum topluluk yazı boyutu ve bildirim alanı iyileştirildi.

## Durum sınırları ve dürüst test sonucu

Bu oturumda GitHub blob/tree/commit/ref işlemleri doğrulandı. Kaynak dosyalarının ayraç/dize bütünlüğü statik olarak incelendi. **Gerçek Godot 4.7.1 binary'si ve Windows GPU bu çalışma ortamında yoktu; Godot import, çalıştırma, regresyon veya UI/GPU PASS verilmedi.** Eklenen GDScript testlerinin varlığı, geçtikleri anlamına gelmez.

Açık veya yalnız kısmen ele alınmış:
- Gerçek dünya NPC oturma pozları, vaaz aday→yolda→dinliyor→ayrıldı durumlarının kapsamlı HUD görünümü, tüm diyalog/kimlik sızıntılarının bütün ekranlarda denetlenmesi.
- Harita dekorundan otomatik gerçek dükkân/işletme/ev/hane üretilmesi ve varsayılan tüm yol ağının baştan tasarlanması. Mevcut kayıt ve NPC/kapı sözleşmeleri çözümlenmeden otomatik yapılmadı.
- Başlangıç anahtarı anlatısal token ve anahtarlık bayrağıdır; kapsamlı eşya slotu/animasyon olarak envantere konmadı.
- Tüm oynanış ve toolkit tarayıcı/GPU/Windows kabul turu. Yapay PASS yok.

## Güvenli ilk doğrulama

Yerel klonda eski değişiklikler varsa `git reset`, `clean`, `discard` yapma. Yeni kodu ayrı **temiz test klonunda** veya önce yerel değişiklikleri güvenle saklayıp doğruladıktan sonra çek.

Windows 10 / Godot 4.7.1:
```powershell
./tools/RunVisualRegression.ps1 -GodotExe 'C:/path/Godot_v4.7.1-stable_win64.exe' -RunName chatgpt-handoff
```
Ardından gerçek kayıttan bağımsız oyun:
```powershell
./tools/PlayAcceptance.ps1 -GodotExe 'C:/path/Godot_v4.7.1-stable_win64.exe'
```
Yeni Oyun / Yükle / Ayarlar / materyal, çoklu vaaz, tanışılmamış NPC ve akşam rotalarını oyun ekranında sınayın. `docs/ORTAK_TEST_TURU.md` adımlarını kullan.
