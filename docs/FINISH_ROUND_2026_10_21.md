# TANRILARIN ÇAĞI - Kısmi işler kapatma turu (21 Ekim 2026)

Hedef branch: `main`. `graphics-painterly` ve `graphics-painterly-OLD-BACKUP` korunur.
Önceki baz: `545b7a535a18c50389972d8e25c87ce18c1b224f`.

Bu turdaki gerçek GitHub commit başlıkları:
- FINISH-01: Yeni karaktere ayrı kayıt yuvası, kayıt seçici, eski V0.1 koruması.
- FINISH-02: Vaaz için görev rezervasyonları, yürünebilir dinleme hedefleri, oturum güven üst sınırı.
- FINISH-03: Konseyin rütbe kapıları ve bilinmeyen NPC adlarının raporda filtrelenmesi.
- FINISH-04: Platinum panelinde kayan açıklamalar, bildirim ve tipografi düzeni.
- FINISH-05: Toolkit dükkânının gerçek, sermayeli, mevcut NPC sahibiyle eski işletme/stok/iç mekân sistemine bağlanması.
- FINISH-06/06a: Opt-in özgün yol düzeni, eski yolları koruma, dokulu yeni yollar, hatalı şemayı reddetme.
- FINISH-07: HUD/toast ve topluluk gruplarında tanınmayan adların gösterilmemesi.

Kullanıcı kayıtlarının bulunduğu `user://` dosyaları bu GitHub işlemleriyle değiştirilmedi. Var olan Windows klonunun yerel .import değişiklikleri veya stash'i silinmedi.

## Gerçek test sonucu

- GitHub commit ve push işlemleri doğrulandı.
- Toolkit JavaScript kaynakları yalnız **sözdizim kontrolünden** geçti; Node/browser fonksiyonel test değil.
- GDScript kaynakları temel statik yapı/referans denetiminden geçti; **Godot parser/engine testi değil**.
- Bu oturumda Godot 4.7.1 Windows exe ve gerçek GPU'ya erişim yok; otomatik tam test, manuel oynanış, FPS/görsel kontrol, kayıt round-trip testi **henüz PASS değil**.

## Önceki tarihsel TXT ile fark

`docs/DEVIR_2026_10_21.txt` ve `EKLENECEKLER.txt` orijinal tarihsel istek/devir metinleridir. Oradaki eski `henüz yok` satırları yeniden yazılmadı. Buradaki kod değişiklikleri tamamlandıktan sonra gerçek oynanış ve regresyonla doğrulanacaktır.

Sınırlar: Toolkit otomatik dükkân, ancak var olan bir yetişkin NPC sahibi ile yeterli sermaye/ekonomi/arsa şartı sağlanınca işlevseldir; boşluktan para ve çalışan yaratmaz. Özel yol düzeni bilinçli seçilen köyde ve en az 3 yol işaretlenince varsayılanları değiştirir; eski kayıtlar bu modu kendiliğinden açmaz. Mevcut meslek atlasları tüm meslekler için benzersiz animasyon içermez.

## Son doğrulama

Windows grafik klonunda değil **ana oyun main klonunda**, Godot kapalıyken Fetch/Pull. Yerel çatışmalarda Discard/Reset/Clean/Force Push yapma. Kökten `FULL_TEST.bat` çalıştır. Regresyon başarısızsa `.test-runs/full_acceptance_20261021/manifest.json` ve ilgili *-errors.log ile ilerle. Otomatik testler yeşil olduktan sonra BAT'ın manuel test seçeneği ayrı, kalıcı bir kabul profili başlatır. `docs/ORTAK_TEST_TURU.md` adımlarının tümü gerçek oyuncu tarafından doğrulanmadan `0 açık hata` iddiası verilmez.
