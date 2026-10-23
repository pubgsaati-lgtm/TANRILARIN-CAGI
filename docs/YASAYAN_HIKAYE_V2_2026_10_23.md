# TANRILARIN ÇAĞI — YAŞAYAN HİKÂYE V2 (2026-10-23)

## Kapsam: 3, 4, 5, 6, 8, 9, 10

Bu güncelleme mevcut **EVE DÖNÜŞ / ilk bölüm** üzerine eklenir; save, bölge, tapu, karakter, ev ve PNG'leri silmez. `LifeSystem.narrative` hizmeti isteğe bağlı `life.living.story_v2` durumunu kullanır. Var olmayan alan eski save dosyasında kabul edilir.

| Başlık | Gerçekleştirilen oynanış bağlantısı |
|---|---|
| 3. Çok aşamalı sohbet | Tanıdık NPC → Uzun sohbet. Dinle → sonraki oyun günü nedenini sor → bir sonraki oyun günü konuyu sürdür. UID hafızası / tekrarlanmazlık. Eski kişilik ve bağlam sohbetleri ayrı durur. |
| 4. Dedikodu | Gerçek park/pazar yakınlığındaki köylüler kitap, yardım ve vaaz haberini zincirle taşır. Aynı haberi ikinci defa alan kişiye tekrar kazanç verilmez; kuşkucular duyduklarından emin olmadıklarını söyler. |
| 5. Aile ve ev | Aynı hanede yaşayanlar ve evleri konuşmada gösterilir; aile bireyinin inanç farkı korunur. Akşam gerçekten aynı evde olan aile fertleri söylenti paylaşabilir. N → evde komşu davet etmek mevcut kapıya yürüyüş / tokmak / konuk kabul sistemini kullanır. |
| 6. Yazarlık ve kâtip | Mevcut kitap yazma, nüsha, pazar standı ve gerçek NPC okuma kuralları korunur. Yeni eserler anahtar kavrama göre tema kaydeder. B / kitap ekranında ücretli kâtibe 1–8 nüsha siparişi vardır; 2 altın/adet, 1 oyun günü, köyde gerçek Dokumacı/Terzi çalışanı gerekir. |
| 8. Sebepli olay | Yaşayan NPC'nin yara, açlık, barınma sıkıntısı veya gerçekten hasarlı konut hali günlükte gösterilir. Dışarıdan hayali salgın/yangın/ev üretmez. Mevcut yardım ve şifa sonuçları hafızaya yazılır. |
| 9. Vaaz sonrası | Gerçek dinleyiciler kişiliklerine göre soru tutar; yakın konuşmada dinlemek veya tartışmak bir kez etkiler; otomatik mürit üretmez. |
| 10. Yaşam günlüğü | N → Köyün yaşam günlüğü. Tarih sırasıyla 12'şer olay, yeni/eski sayfa, söylenti/kâtip bilgisi ve ilk bölüme dönüş. |

## Oyun içi deneme

1. `N` → İlk bölüm → **Köyün yaşam günlüğü**.
2. Tanıdığın NPC ile konuş → **Uzun sohbet** → bugün Dinle; ertesi oyun günü Nedenini sor; daha sonraki oyun günü Devam et.
3. Konuşma → **Ailesini ve evini sor**. Ev içindeyken `N` → **Tanıdık komşumu evime davet et**. Yürüme/kapı denetimi geçilirse ziyaretçi fiziksel olarak gelir.
4. B → Kitap yaz (eski gerçek masa, metin, para, süre kuralları) → **KÂTİBE NÜSHA YAZDIR**. Mevcut çalışan kâtip, altın ve 1 oyun günü gerektirir.
5. Kitap standı → NPC kitabı alsın → 10.00/18.00 okumaları → aynı okuyucuyla **Kitabım hakkında konuş**. Sorunun seçimi kitap temasına bağlıdır.
6. Vaaz ver → katılan NPC'yle konuş → **Son vaaz hakkında sorusunu dinle**. Ödül tekrarı denenmeli.
7. Parkta/han çevresinde gerçek iki köylünün yakın sohbeti → N günlüğünden iletim zincirini kontrol et.
8. Gerçek aç/kırık ev/yara hali → günlükte olay → normal yardım veya şifa işlemi → ertesi gün hafıza kaydını kontrol et.

## Test sınırları

- `tests/LivingNarrativeV2SourceTest.cjs`: entegrasyon koruma testleri (Node).
- `tests/LivingNarrativeV2Test.gd`: in-memory Godot testi: tema, söylenti, vaaz sorusu, kâtip, tekrar teslim, eski/yeni save doğrulama.
- İzole `KOY_GOC_V2_TEST.bat` içindeki test listesine bağlandı.
- **Godot Windows 4.7.1 import ve gerçek kullanıcı gameplay PASS verilmedi.** Bütün son iki günlük patchler birlikte sonradan test edilecek.
- Serbest metin anlayan yapay zekâ, tamamen yeni NPC atlasları, bina dekorları, her söylenti için uzun dallanan diyalog ve kendiliğinden oluşan kapsamlı aile görevleri bu küçük V2 çekirdeğinin kapsamı dışındadır.

## Veri güvenliği

- Yeni kayıt `life.living.story_v2` isteğe bağlıdır, eski `first_chapter`, `village_chapter`, `population`, `properties`, `households` sözlükleri kalır.
- 240 olay, 100 söylenti, 96 sohbet ve 12 kâtip siparişi sınırlandırıldı.
- Testler mevcut kullanıcı save slotunu veya `content/living/maplayout.json` dosyasını değiştirmez.
