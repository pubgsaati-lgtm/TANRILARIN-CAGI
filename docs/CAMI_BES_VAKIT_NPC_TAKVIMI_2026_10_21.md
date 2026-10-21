# TANRILARIN ÇAĞI — Beş vakit ve NPC ibadet takvimi
21.10.2026 | Yalnız main | Godot 4.7.1

## Kullanıcı tarafından istenen kesin saatler
| Vakit | Başlar | Biter | Başlangıç dakika |
|---|---|---|---:|
| Sabah | 05:00 | 05:30 | 300 |
| Öğle | 12:00 | 12:30 | 720 |
| İkindi | 14:30 | 15:00 | 870 |
| Akşam | 17:45 | 18:15 | 1065 |
| Yatsı | 20:30 | 21:00 | 1230 |

- Saatler oyun saatidir, gerçek ezan hesabı değildir. season_offsets = [0,0,0,0] olduğundan mevsime göre kaymaz. Süre 30 oyun dakikasıdır.
- Mevcut halka açık mescit/cami kuruluysa Worship.ensure_public_schedule takvimi etkinleştirir; özel oyuncu takvimi varsa üzerine yazılmaz.
- Eski kayıtların sadece henüz başlamamış ve zamanı hâlâ gelecekte kalan ibadetleri yeni saatlere uyarlanır. Tamamlanmış vakitler ve eski kayıtlar silinmez.

## NPC katılımı
- Oyun, uygun kurgu NPC'leri kendi yaratıcı inancı üzerinden değerlendirir; oyuncunun tarikatına katılmak ibadet ön şartı değildir.
- Var olan on kurgu NPC için erkek/kadın ve yaratıcı inancı açık alanlardır. Eski kayıtlar bu alanlar yoksa mevcut kurgu karakter listesiyle geriye uyumlu değerlendirilir.
- Her vakitte yalnız sınırlı bir kısmı aday olur. Hastalık, çalışmak, iş/görev, çatışma, yol ve kapasite gibi filtreler geçerlidir.
- Adaylar en erken 90 oyun dakikası önce kapıya doğru normal yürüme moduna girer. Kapıya yetişmeyen katılmış sayılmaz. İç mekâna alınan katılımcılar salonun saf/oturma noktalarında çizilir.
- Tam 30 dakikadan sonra toplantı kapanır, katılımcılar serbest bırakılır ve günlük rutinlerine devam edebilir.
- Oyuncu gelmedi diye katılımcı NPC'lere oyuncu-lider cezası ve otomatik güven azaltımı uygulanmaz; oyuncuya katılmadığı ibadet için bedava ödül de verilmez.

## Bilerek ayrı tutulan kapsam
- Bu değişiklik bağımsız tam animasyonlu imam NPC'si, imamlık teklifi, 1 saat önce oyuncu bildirimi veya pasif skill kazanımını **tamamlamaz**. Bunlar proje planında açık iş olarak kalır.
- Uzun zaman atlamasında oyuncunun görmediği ibadetler servislerde zaman çizelgesinden işlenir; gerçek zamanlı yürüme/kapı sahnesinin Windows oynanış testi ayrıca yapılır.

## Test
- node tests/WorshipFiveTimesRegressionTest.cjs: saat/algoritma entegrasyonuna statik doğrulama
- Godot 4.7.1, proje kökünde: godot --headless --path . --script res://tests/WorshipScheduleGodotSmoke.gd
- Gerçek oyun: kayıt aç, kurulu Karakuyu camisini doğrula; saat 03:30–05:30 aralığında NPC yürüyüşünü gözle. Sonra 12:00, 14:30, 17:45, 20:30 vakitlerini, 30 dakika sonra dağılışı, oyuncu içerideyken ve değilken, kayıt/yüklemeyi test et.
- GitHub commit veya statik test Windows/Godot oynanış PASS değildir.

## Güvenlik
Eski haritalar, cami PNG'leri, odalar, tapular ve kayıtlar silinmez. graphics-painterly ve graphics-painterly-OLD-BACKUP değişmez.
