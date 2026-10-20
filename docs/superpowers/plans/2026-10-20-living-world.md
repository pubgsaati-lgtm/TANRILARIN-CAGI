# Yaşayan Dünya Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Kullanıcının tercihi tek ajan: alt ajan kullanılmayacak.

**Goal:** Onaylı sekiz sistemi, eski kayıtları koruyan ve JSON ile genişletilebilen ilk oynanabilir sürümde birleştirmek.

**Architecture:** Game.gd yalnızca servisleri ve UI'ı koordine eder. scripts/life altındaki servisler doğrulanmış katalog ve tek dünya durumu üzerinden çalışır; mevcut ContentRules envanteri tek oyuncu eşya kaynağıdır. Bölge geçişi mevcut dünyayı yakalayıp hedef bölgeyi yükler; zaman işlemleri bütün sistemleri aynı oyun saati üzerinden ilerletir.

**Tech Stack:** Godot 4.7.1, GDScript, JSON, PowerShell test runner; yeni harici bağımlılık yok.

**Spec:** `docs/superpowers/specs/2026-10-20-living-world-design.md` (kullanıcı tarafından onaylandı).

## Global Constraints

- Tek ajan; mevcut V09 worktree kullanılacak, diğer checkout değiştirilmeyecek.
- Basit mevcut animasyonlar korunacak; toolkit editörü ve on farklı harita kapsam dışı.
- İki oynanabilir köy, ikinci köyde altı NPC; farklı yerleşim ve nüfus.
- Açlık saatte 2, susuzluk saatte 3; değerler 0–100. Pişirme 1 çiğ et → 1 pişmiş et, 30 dakika.
- İnşaat 10 odun + 5 taş, 1 oyun günü; yolculuk 120 dakika; haberci 2 altın ve 120 dakika.
- Aynı kaynak için ikinci bakiye oluşturulmayacak. Eski kayıt, ev düzeni ve ayin ilerlemesi korunacak.
- Mevcut 21 test ve import/ana sahne kontrolü regresyon kapısıdır; kullanıcı kaydıyla test yapılmayacak.
- Yalnızca görev dosyaları explicit stage edilecek. Üretilen .test-runs, .import ve .uid dosyaları commit edilmeyecek. Force push yok.

## Review Focus

1. Kesirli/NaN miktarlar ve çok büyük zaman atlamaları: hiçbir negatif bakiye veya sonsuz döngü (Görev 1–3).
2. Pencere açıkken hedefin ölmesi, uzaklaşması veya satılması: işlem anında yeniden doğrulama (Görev 2, 4, 5).
3. Türkçe harfler, alıntı ve olumsuz vaaz: yanlış kişiyi çağırmama; eşleşme kuralları görünür (Görev 4).
4. Kaldırılmış içerik ve kesilmiş kayıt yazımı: güvenli karantina ve sağlam önceki kayıt (Görev 1).
5. Bölgede olmayan NPC'ye ait olay ve aynı zaman damgası: yinelenen kimlik/hasar/ödül olmaması (Görev 6–8).

## Çalışma ve test kuralı

Her görev kendi kırmızı → yeşil test döngüsüyle bitirilecek. Test scriptleri mevcut SceneTree test biçimini ve `tests/RunContent.ps1` izolasyonunu kullanır. Servis eylemleri `{ok:bool, reason:String}` döndürür; başarısızlık öncesi/sonrası snapshot eşit olmalıdır. Yeni test adları V08_TEST.ps1 ve .github/workflows/godot-smoke.yml listelerine ilgili görevde eklenecek. Her görev sonunda yalnızca o görevin dosyaları commit edilir; bütünleşik teslimden önce push yapılmaz.

## Görev 1 — Katalog, dünya durumu ve güvenli kayıt

**Files:** Create `scripts/life/LifeCatalog.gd`, `scripts/life/LifeState.gd`, `scripts/life/SaveStore.gd`, `content/life/core.json`, `tests/LifeStateTest.gd`; modify `scripts/Game.gd`, `scripts/content/ContentCatalog.gd`, `scripts/content/ContentSave.gd`.

**Interfaces:** LifeCatalog.load_directory(path:String)->bool, validate(entries:Array)->Array[String], entries:Dictionary. LifeState.setup(game:Node,catalog:RefCounted)->void, snapshot()->Dictionary, restore(data:Dictionary)->Array[String], now()->float. SaveStore.write(path:String,data:Dictionary)->Error, read(path:String)->Dictionary. Katalog kayıtları `{id,kind,...}`; kind item/shop/recipe/status/call/request/property/region/effect. Durum schema_version=1; regions, households, properties, shops, depots, needs, messages, meetings, receipts, quarantine alanları. Oyuncu item miktarları omens.rules.inventory'de kalır; catalog resource_exists yeni eşya tanımlarını tanır. Temel kaynaklar game alanlarından okunur.

- [ ] Test yaz: eski kayıt yüklenince mevcut altın ve ev snapshot eşit; `validate([{id:"a",kind:"item"},{id:"a",kind:"item"}]).size()>0`; NaN, bilinmeyen effect ve referans reddedilir; kaldırılmış eşya karantinada korunur; yarım geçici dosya önceki kaydı bozmaz.
- [ ] `./tests/RunContent.ps1 LifeStateTest` çalıştır; eksik servis nedeniyle FAIL doğrula.
- [ ] Şemayı ve referans doğrulamayı uygula. SaveStore geçici dosyayı yazıp kapatsın, tekrar parse/doğrulasın, eski kaydı .bak'a taşısın, yeni dosyayı yerine taşısın; her hatada önceki kayıt erişilebilir kalsın. Game yüklemesi bütün veriyi doğrulamadan canlı durumu değiştirmesin.
- [ ] Aynı test ve `./tests/RunContent.ps1 ContentSaveTest` PASS doğrula.
- [ ] Görev dosyalarını commit et: `feat: add living world catalog and safe persistence`.

## Görev 2 — Ekonomi, çanta, sandık ve alışveriş UI

**Files:** Create `scripts/life/Economy.gd`, `scripts/life/LifePanel.gd`, `tests/EconomyTest.gd`; modify `scripts/Game.gd`, `scripts/V07Home.gd`, `content/life/core.json`.

**Interfaces:** Economy.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; count(item_id:String)->int; buy(shop_id:String,item_id:String,amount:int)->Dictionary; sell(... aynı parametreler ...)->Dictionary; transfer(property_id:String,item_id:String,amount:int,to_storage:bool)->Dictionary; restock(day:int)->void. LifePanel.open_page(page:String,context:Dictionary)->void; signal action_requested(action:String,payload:Dictionary). Her mutasyon anında yakınlık, mülke erişim, adet ve bakiye doğrulanır.

- [ ] Test yaz: 16 altın ve 3 stokla 2 altınlık 2 et al → 12 altın, 2 et, 1 stok; yetersiz para ve negatif/kesirli payload snapshot değiştirmez. Sandığa 1 et aktar → çantada 1, depoda 1. Aynı gün iki restock aynı stok üretir. Açık UI'dan uzaklaşınca alım reddedilir.
- [ ] `./tests/RunContent.ps1 EconomyTest` FAIL doğrula.
- [ ] Kasap/pazar E etkileşimi, adet seçici, alış/satış ve mülke özel depo sayfası ekle. JSON'a et alış 2/satış 1, ekmek alış 2/satış 1, su alış 1/satış 0 ve mevcut ayin malzemeleri ekle; fiyat/stoğu açık göster. UI sayılarını int'e çevirmeden önce doğrula. Game HUD'a çanta erişimi ekle, mevcut kısayolları değiştirme.
- [ ] Test PASS, gerçek E ile dükkân ve sandık açılmasını doğrula.
- [ ] Commit: `feat: add shops inventory and property storage`.

## Görev 3 — Tek zaman akışı, ihtiyaçlar ve pişirme

**Files:** Create `scripts/life/Needs.gd`, `tests/NeedsTest.gd`; modify `scripts/Game.gd`, `scripts/V07Home.gd`, `scripts/V08HudChrome.gd`, `scripts/life/LifePanel.gd`, `content/life/core.json`.

**Interfaces:** Needs.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; advance(from:float,to:float)->void; consume(item_id:String)->Dictionary; cook(recipe_id:String,property_id:String)->Dictionary. Game.advance_world_minutes(amount:float)->void mevcut dakika/gün/ayin checkpoint akışını koruyan tek giriş olur; normal tick, uyku, dinlenme, pişirme ve sonraki yolculuk aynı akışı kullanır. needs.last_at yeniden yüklemede geçen zamanı iki kez saymaz.

- [ ] Test yaz: 0'dan 60 dakikada açlık=2, susuzluk=3; 8 saat uyku 16/24 artırır. 100 üzerinde saatte 2 sağlık açlık, 3 sağlık susuzluk kaybı; kesirli süre birikimi korunur. Geri zaman ve aynı timestamp etkisiz. 1 çiğ et + yanan ocak → 1 pişmiş et ve 30 dakika; sönük ocakta her değer sabit. Büyük sıçrama bounded hesapla biter.
- [ ] `./tests/RunContent.ps1 NeedsTest` FAIL doğrula.
- [ ] İhtiyaç ve yiyecek etkilerini JSON'dan uygula; pişmiş et açlığı 30, ekmek 15, su susuzluğu 30 azaltır. Tam doygunlukta tüketim UI'da uyarılır. Menü duraklaması korunur; ocakta pişirme menüsü ve HUD ihtiyaç göstergeleri eklenir.
- [ ] Test, CottageTest ve RitualPersistenceTest PASS doğrula.
- [ ] Commit: `feat: add hunger thirst and cooking on shared game clock`.

## Görev 4 — NPC talepleri, konuşma ve vaaz kuyruğu

**Files:** Create `scripts/life/Requests.gd`, `scripts/life/SermonCalls.gd`, `tests/RequestsTest.gd`, `tests/SermonCallsTest.gd`; modify `scripts/Game.gd`, `scripts/Villager.gd`, `scripts/life/LifePanel.gd`, `content/life/core.json`.

**Interfaces:** Requests.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; describe(npc_id:int)->Dictionary; aid(npc_id:int,kind:String,amount:int)->Dictionary. SermonCalls.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; match_calls(text:String)->Array[String]; proclaim(text:String,audience_ids:Array)->void; advance(now:float)->void; cancel()->void. Status kaydı `{id,severity,started_at,expires_at}`; expires_at=-1 kalıcıdır. Talep kimliği NPC + ihtiyaç türü + olay kimliği.

- [ ] Test yaz: 10 altın hedefli, 3 altınlı NPC 7 ister; 2 yardım sonrası talep 5, oyuncudan yalnızca 2 düşer. Tekrarlanan tamamlanmış yardım güven vermez; hedef ölünce açık diyalogdan yardım reddedilir.
- [ ] Test yaz: “ŞİFA İSTEYEN GELSİN” hastayı seçer, sağlıklıyı seçmez; “şifa isteyen gelmesin” ve “şifa isteyen gelsin demiyorum” çağrı yapmaz; eşleşme tırnak içindeki aktarılan sözde çalışmaz. Çağrı iki kez aynı kişiyi kuyruğa eklemez; yürüyüş gözlenir, timeout 120 oyun dakikası; köy değişimi iptal eder.
- [ ] İki test runner'ında FAIL doğrula.
- [ ] NPC kartına durumlar, E konuşmasına talep ve yardım seçenekleri ekle. Temel geçim hedefi 10, yoksulluk bu değerin altı; güven artışı giderilen miktarla sınırlı ve ihtiyaç başına en fazla 10. Çağrılar tamamlanmış vaazın gerçek dinleyici listesine uygulanır; savaş/ayin/ölüm rutinleri önceliklidir. Kuyruktaki ilk NPC ulaşınca konuşma açılır, E ile sıradakine geçilir; yardımda gereksiz otomatik mürit dönüşümü yok.
- [ ] İki test ve SmokeV09HUD PASS; gerçek NPC hareketini UI testinde doğrula.
- [ ] Commit: `feat: connect NPC needs dialogue and sermon invitations`.

## Görev 5 — Haneler, tapu, erişim ve inşaat

**Files:** Create `scripts/life/Properties.gd`, `tests/PropertiesTest.gd`; modify `scripts/Game.gd`, `scripts/World.gd`, `scripts/V07Home.gd`, `scripts/life/LifePanel.gd`, `content/life/core.json`.

**Interfaces:** Properties.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; can_enter(property_id:String)->bool; purchase(property_id:String)->Dictionary; offer_donation(property_id:String,owner_id:int)->Dictionary; accept_donation(property_id:String,offer_id:String)->Dictionary; build(property_id:String)->Dictionary; advance(now:float)->void. Property owners:Array[int], residents:Array[int], household_id:String, layout:Array, depot:Dictionary, damage:int, history:Array; oyuncu owner_id=-1. Sadece bu servis tapuyu değiştirir.

- [ ] Test yaz: satın alma altını bir kez düşürür; ikinci satın alma reddedilir. Bir ortak onaylamazsa mülk aktarılmaz. Güven>=80 ve alternatif konutu olan sahip teklif verebilir; aynı teklif iki kez kabul edilemez. Devir residents listesini değiştirmez. 10 odun/5 taş bir kez alınır, 1439 dakikada bitmez, 1440'da bir kez biter.
- [ ] `./tests/RunContent.ps1 PropertiesTest` FAIL doğrula.
- [ ] Kurucu evini göç ettir; eski layout ve boş layout ayrımı korunur. Her ev açılışında ilgili property_id üzerinden eşya/depo bağla. Satılık fiyat 24 altın olan örnek ev, alternatif konutlu tek sahip ve ortak sahipli örnek tanımla. Bağış teklifi konuşmada ayrı görünür, onay yoksa işlemez. İnşaat süresini ve bedelini önceden göster.
- [ ] PropertiesTest ve CottageInteractionTest PASS; iki evin eşya kayıtlarının birbirine karışmadığını sınayarak doğrula.
- [ ] Commit: `feat: add households property transfers and timed construction`.

## Görev 6 — Kalıcı büyü sonuçları

**Files:** Create `scripts/life/WorldEffects.gd`, `tests/WorldEffectsTest.gd`; modify `scripts/ClimateController.gd`, `scripts/content/ContentRules.gd`, `scripts/Game.gd`, `scripts/World.gd`, `scripts/life/LifePanel.gd`, `content/life/core.json`.

**Interfaces:** WorldEffects.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; cast(effect_id:String,target:Dictionary,confirmed:bool)->Dictionary; advance(now:float)->void. ClimateController.set_rain_override(until:float)->void süreli gerçek yağış sağlar; snapshot/restore bu alanı korur. Sonuçlar receipt id ile tekilleşir; rastgele karar yalnızca ilk olay oluştuğunda alınır ve saklanır.

- [ ] Test yaz: şifa yarayı azaltır ama ölüyü diriltmez/sakatlığı kaldırmaz; başarısız yağmur havayı değiştirmez, başarılı yağmur kehanete ulaşır. Kâbus süresi bitince kalkar. Onaysız yangında kaynak değişmez. Yangın kaydet/yükle sonrası aynı NPC'ye ikinci kez hasar vermez.
- [ ] `./tests/RunContent.ps1 WorldEffectsTest` FAIL doğrula.
- [ ] İlk büyü maliyetleri JSON'da: şifa 10 mana+1 ot, yağmur 20 mana+2 ot, kâbus 10 mana+1 mum, yangın 20 mana+2 mum. Başarı yüzdesi veriyle belirlenir ve oyuncuya gösterilir. Yağmur 180, kâbus 480 dakika sürer. Yangın 30 dakika: tahliye yolları ve NPC konumu kontrol edilir; güvenli kapıya erişen etkilenmez, kalan yaralanır, sağlık<=0 mevcut ölüm yoluna gider. Sahnede olmayan bölge için saklanan kaçış sonucu kullanılır. Hasarlı evin onarım bedeli 5 odun+2 taş; sakinler, aile ve tanıkların yas/korkusu güncellenir.
- [ ] Efekt testi ve SmokeOmens PASS; sahnede yağış, yangın ve NPC balonlarını görsel doğrula.
- [ ] Commit: `feat: make healing weather nightmares and fire affect the world`.

## Görev 7 — İki bölge ve yolculuk

**Files:** Create `scripts/life/Regions.gd`, `tests/RegionsTest.gd`; modify `scripts/World.gd`, `scripts/Game.gd`, `scripts/life/LifePanel.gd`, `content/life/core.json`.

**Interfaces:** Regions.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; capture_current()->Dictionary; travel(region_id:String)->Dictionary; load_region(region_id:String)->void; summary()->Array[Dictionary]. World.configure_region(definition:Dictionary)->void evleri, iş yerlerini, çıkışı ve navigasyonu bölgeye göre kurar. Karakuyu eski NPC id'lerini korur; ikinci köy id'leri 100–105. Bölge kimliği şimdiki tek haritaya varsayılan olarak karakuyu atanır.

- [ ] Test yaz: iki köye gidip dönünce ilk köy altın/stok/mülk/NPC durumları korunur; ikinci köyün altı benzersiz NPC'si vardır. Yerleşim koordinatları farklıdır. Her seyahat tam 120 dakika; çatışma/aktif ayin seyahati reddeder. NPC düğümleri ve navigasyon engelleri her geçişte çoğalmaz.
- [ ] `./tests/RunContent.ps1 RegionsTest` FAIL doğrula.
- [ ] Harita sabitlerini veri temelli yerleşime taşı; Karakuyu koordinatları geriye uyumlu kalır. Sahne düğümlerini güvenli temizleyip yeniden kur, HUD seçili NPC ve çağrı kuyruğunu sıfırla. İkinci köyün farklı yol/ev yerleşimini aynı basit çizimlerle oluştur. Çıkış E menüsü hedef/süre gösterir; pasif bölge olayları shared clock üzerinden işlenir.
- [ ] RegionsTest, CottageTest, SmokeV04 PASS; gerçek çıkış etkileşimi ve gidiş-dönüş görüntüsünü doğrula.
- [ ] Commit: `feat: add persistent travel between two playable villages`.

## Görev 8 — Haberci, mürit dağılımı ve toplantı

**Files:** Create `scripts/life/Messages.gd`, `tests/MessagesTest.gd`; modify `scripts/Game.gd`, `scripts/life/LifePanel.gd`, `content/life/core.json`.

**Interfaces:** Messages.setup(game:Node,state:RefCounted,catalog:RefCounted)->void; schedule(region_id:String,starts_at:float)->Dictionary; send(meeting_id:String)->Dictionary; advance(now:float)->void. Meeting id, region_id, starts_at, notified_ids, attendee_ids, status tutar; message id, meeting_id, due, delivered tutar. Katılım yalnızca mesajı zamanında almış, yaşayan, müsait, ilgili köydeki müritlerdir.

- [ ] Test yaz: send 2 altın düşürür, 119 dakikada teslim edilmez, 120'de edilir. Toplantıdan sonra ulaşan davet katılımcı üretmez. Aynı zamanda iki advance ve kayıt/yükleme çift ödeme/katılım yaratmaz. Oyuncunun olmadığı köyde sonuç özeti tek kez oluşur.
- [ ] `./tests/RunContent.ps1 MessagesTest` FAIL doğrula.
- [ ] Köy başına mürit listesi, tarih/saat seçimi, haberci durumu ve toplantı günlüğü ekle. Aktif köyde mevcut navigasyon ile toplantı yürüyüşü; pasif köyde katılımcı durumlarından özet. Toplantı başlamadan ölen/ayrılan NPC listeden çıkarılır.
- [ ] MessagesTest ve RegionsTest PASS doğrula.
- [ ] Commit: `feat: add couriers and village meetings`.

## Görev 9 — Bütünleşik senaryo, kılavuz ve push

**Files:** Create `tests/LivingWorldIntegrationTest.gd`, `tests/LifeCatalogScaleTest.gd`, `tests/PreviewLivingWorld.gd`; modify `ICERIK_EKLEME_KILAVUZU.txt`, `README_TR.md`, `V08_TEST.ps1`, `.github/workflows/godot-smoke.yml`.

**Interfaces:** Önceki görevlerin servisleri ve gerçek UI sinyalleri kullanılır; yeni oyun servisi yok.

- [ ] Integration test: kasaptan et al → sandığa koy/çıkar → pişir/ye → vaazla hasta çağır → şifa/yardım → uygun bağış kabul et → yeni eve gir → diğer köye git → haberci/toplantı → kaydet/yükle → her miktar ve kimliği doğrula. Aktif ayin ve eski kayıt göçü ayrıca korunmalı.
- [ ] Scale test: 1000 benzersiz item/status/call tanımı, geçerli çapraz referanslar ve arama/filtreleme; yinelenen kimlik ve yanlış referansların reddi. Sadece 1000 kopya içerik üretip oyuna ekleme yok.
- [ ] Testleri önce çalıştır, entegrasyon eksiklerinin FAIL sonuçlarını kaydet; yalnızca görev kapsamındaki sorunları düzelt, sonra PASS doğrula.
- [ ] PreviewLivingWorld ile 1280×720 çanta, alışveriş, konuşma, ev ve iki köy görüntülerini üretip gözle incele; metin taşması, modal arkasından işlem ve E hedef önceliğini kontrol et.
- [ ] TXT'ye her kategori için kopyalanabilir JSON, referans/koşul/etki alanları, dosya yolu, eski kayıt davranışı ve test komutlarını ekle; uygulanmayan toolkit'i mevcutmuş gibi anlatma.
- [ ] `./V08_TEST.ps1 -GodotExe 'C:/Users/pc/Desktop/Godot_v4.7.1-stable_win64.exe'` ve `git -c safe.directory='*' diff --check` çalıştır; bütün testler, import ve MainScene PASS olmalı.
- [ ] Kendi değişikliklerini spec kapsamına göre gözden geçir; eksik kriter varsa tamamlanmış deme. Kaynakları explicit commit et, `git fetch origin main`, uzak dal ayrışmıyorsa `git push origin HEAD:main`; ayrışıyorsa önce değişiklikleri güvenli uzlaştırıp testleri tekrarla. `git ls-remote origin refs/heads/main` ile SHA doğrula. Son mesajda gerçek tamamlanan mekanikler, testler ve commit bağlantısını bildir.

## Öz inceleme ve yürütme kapısı

Spec'in sekiz alanı Görev 1–8'e, kabul/teslim ölçütleri Görev 9'a bağlandı. Review Focus maddeleri ilgili test adımlarına dağıtıldı; toolkit editörü eklenmedi. Plan kullanıcının incelemesini bekliyor. Kullanıcı planı doğrulayınca tek ajanla, görev sırasını izleyerek uygulama başlayacak.
