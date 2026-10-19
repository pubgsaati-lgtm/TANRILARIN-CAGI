# Content Catalog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Kehanetleri ve çok adımlı ritüelleri, kurban işlemleri dahil, genişletilebilir içerik paketleriyle çalıştırmak; örnekler ve Türkçe kılavuzla proje ZIP'i teslim etmek.

**Architecture:** JSON katalog doğrulayıcısı, koşul/etki yürütücüsü ve ritüel durum makinesi ayrı bileşenlerdir. Omens mevcut API'yi koruyarak bu bileşenlere yönlendirir. Arayüz yalnızca kimlik ve seçim gönderir; maliyet ve uygunluk oyun katmanında doğrulanır.

**Tech Stack:** Mevcut Godot 4 GDScript, JSON, PowerShell test ve ZIP araçları; ek bağımlılık yok.

**Spec:** `docs/superpowers/specs/2026-10-19-content-catalog-design.md`

## Global Constraints
- Güncel V0.9 gotik arayüz ve eski kayıtlar korunur.
- 1000 özgün içerik üretilmez; 1000 tanımla yükleme/filtreleme sınanır.
- JSON içinden kod çalıştırılmaz; bilinmeyen işlem türleri reddedilir.
- Kurbanlar ve töreni sürdüren katılımcılar ayrı rollerdir; kurban işlemi açık onay gerektirir.
- Kayıt/yükleme tüketim, ölüm ve ödülü tekrar çalıştırmaz.
- ZIP .git, .godot ve test geçici dosyalarını içermez.
- Yeni dal, commit veya push bu planın otomatik adımı değildir; teslim öncelikle ZIP'tir.

## Review Focus
1. Paketler arası yinelenen kimlik ve eksik referans: sessiz ezme veya yarım kayıt olmaz (Görev 1).
2. Kesirli/negatif miktar, aşırı değer ve bozuk kayıt: kaynak üretme veya çökme olmaz (Görev 2, 5).
3. Aynı frame içinde başlayıp biten olay: kehanet anlık durum taramasıyla kaçırılmaz (Görev 3).
4. Onay ekranı açıkken hedefin değişmesi: eski onay başka hedefe uygulanmaz (Görev 4, 6).
5. Katalog güncellemesi sırasında devam eden ritüel: kayıtlı tanım korunur, bilinmeyen işlem güvenle iptal edilir (Görev 5).

## Görev 1 — Doğrulanan katalog
**Files:** Yeni `scripts/content/ContentCatalog.gd`, `content/core.json`, `tests/ContentCatalogTest.gd`.
**Interfaces:** `load_directory(path: String) -> bool`, `load_pack(data: Dictionary, source: String) -> bool`, `get_entry(id: String) -> Dictionary`, `query(category: String, search: String, offset: int, limit: int) -> Array`, `errors: Array[String]`.
- [ ] Test: geçerli paket yüklenir; duplicate ID, eksik referans, bilinmeyen kategori/işlem ve bozuk JSON reddedilir. `query("prophecy", "yağmur", 0, 25).size() == 1`; 1000 farklı ID yüklenir, ikinci sayfada ilk sayfanın ID'leri bulunmaz.
- [ ] Eksik sınıf nedeniyle testi kırmızı çalıştır; ardından kataloğu uygula. Paket şeması `schema_version: 1`, `pack_id`, `entries`; içerik alanları `id`, `category`, `name`, `description`, `costs`, `conditions`, `steps`, `effects`. ID paket öneki taşır. Referanslar iki geçişte çözülür; geçersiz paket atomik reddedilir.
- [ ] Headless `res://tests/ContentCatalogTest.gd` çalıştır; sıfır hata ve exit 0 doğrula. Yükleme süresini raporla; donanımdan bağımsız hız garantisi verme.

## Görev 2 — Koşullar, kaynaklar ve etkiler
**Files:** Yeni `scripts/content/ContentRules.gd`, `tests/ContentRulesTest.gd`; değişiklik `scripts/Game.gd`.
**Interfaces:** `setup(game, catalog) -> void`, `validate_conditions(conditions: Array, context: Dictionary) -> Dictionary`, `can_pay(costs: Array) -> bool`, `pay(costs: Array) -> bool`, `apply_effects(effects: Array, context: Dictionary) -> bool`; sonuç sözlükleri `{ok: bool, reason: String}`. Yeni malzemeler `inventory: Dictionary`; coins/wood/mana mevcut Game alanlarını kullanır.
- [ ] Test: toplu maliyetin tek kalemi eksikse hiçbir kaynak eksilmez; aynı kaynaklı iki maliyet toplanır; negatif/kesirli değer reddedilir. Uygun olmayan mevsim, yer, saat, hava ve katılımcı koşulları açıklamalı başarısız olur.
- [ ] Kırmızı testi çalıştır, sonra kayıtlı koşul ve etki işleyicilerini uygula. İlk etkiler kaynak, ün, saygınlık, hafıza, görüm ve içerik açmadır; doğrulanmayan liste kısmen uygulanmaz.
- [ ] Testi yeşil çalıştır. Yeni malzeme için bir başlangıç paketi örneği ve kaynak elde etme örneği ekle; mevcut ekonomiyi çoğaltma.

## Görev 3 — Veri tabanlı kehanetler
**Files:** Değişiklik `scripts/Omens.gd`, `scripts/Game.gd`, `scripts/ConflictDirector.gd`, `content/core.json`; yeni `tests/ContentProphecyTest.gd`.
**Interfaces:** Mevcut `proclaim(kind: String, days: int)` korunur; `record_event(kind: String, payload: Dictionary, at: float, player_caused: bool = false) -> void` eklenir. `rain`/`snow` eski adları katalog kimliklerine eşlenir.
- [ ] Test: beş yeni olay ilan öncesi ödül vermez, ilan sonrası verir; deadline dahil, deadline sonrası hariç; yinelenen olay tek ödül; oyuncu kaynaklı olay daha düşük ün; başarısız açıklama mevcut davranışı korur.
- [ ] Kırmızı testi çalıştır. Kavga başlangıcı, takipçi kazanımı/ayrılması, sunak tamamlanması için gerçek değişim noktalarına olay kancaları ekle; servet artışı ilan anına göre hesaplanır. Geçici olayları yalnızca polling ile yakalamaya çalışma. Ödül temel 5, doğrudan oyuncu tetikliyorsa 2; başarısızlık mevcut -3.
- [ ] Yeni test ve mevcut `SmokeOmens.gd` yeşil çalışsın.

## Görev 4 — Sıralı ritüel ve kurban rolleri
**Files:** Yeni `scripts/content/RitualRunner.gd`, `tests/RitualStepsTest.gd`; değişiklik `scripts/Omens.gd`, `scripts/Game.gd`, `content/core.json`.
**Interfaces:** `setup(game, rules) -> void`, `start(definition: Dictionary, selection: Dictionary) -> bool`, `advance(now: float) -> void`, `perform_step(action: String, confirmation: Dictionary = {}) -> bool`, `cancel(reason: String) -> void`, `state: Dictionary`.
- [ ] Test: toplanmadan çizim, çizimden önce mum, onaysız kurban engellenir; iki benzersiz uygun hedef zorunlu; bir hedef geçersizse ikisi de ölmez. Kurban rolü ölümleri devam eden töreni bozmaz; diğer gerekli katılımcının kaybı bozar. Yeniden tıklama aynı etkiyi tekrarlamaz.
- [ ] Kırmızı testi çalıştır. Doğrusal adımlar `gather`, `draw_symbol`, `light_candles`, `wait`, `offer`, `sacrifice`; geçişler ve sonuca uygulanan etki kimliği state içinde saklanır. Onay aktif ritüel kimliği, adım indeksi ve hedef ID listesiyle eşleşmelidir; uygulamadan hemen önce tüm hedefler tekrar doğrulanır.
- [ ] Mevcut Game ölüm yolunu inceleyip ortak ölüm temizliğini dar kapsamlı yardımcıya çıkar; çatışma, ziyaret, follower, hareket, sayımlar ve görsellik tutarlı olsun. Eski saldırı davranışı değişmesin. Şekil/mum için basit yerel görseller oluştur; iptalde temizle.
- [ ] Örnekler: malzeme adağı, basit büyü ve iki kurbanlı görüm ayini. Kurban sonucu grafik olmayan gösterim; onay UI'sı Görev 6'da bağlanana kadar doğrudan oyun çağrısı onaysız çalışmasın.
- [ ] Yeni testler ve mevcut dövüş/regresyon testleri geçsin.

## Görev 5 — Tarifler ve kayıt uyumluluğu
**Files:** Yeni `scripts/content/ContentSave.gd`, `tests/ContentSaveTest.gd`; değişiklik `scripts/Omens.gd`, `scripts/Game.gd`.
**Interfaces:** `encode(runtime: Dictionary) -> Dictionary`, `decode(saved: Dictionary, catalog) -> Dictionary`; Omens üzerinde `save_recipe(name: String, definition: Dictionary) -> String`, `delete_recipe(id: String) -> bool`.
- [ ] Test: eski rain/snow ve eski aktif ritüel kaydı açılır; her adım öncesi/sonrası JSON roundtrip aynı ilerleme ve kaynakları verir; kurban sonrası ikinci ölüm/ödül yok; tarif silinmesi aktif kopyayı bozmaz; bilinmeyen işlem ve bozuk ID güvenle iptal edilir.
- [ ] Kırmızı testi çalıştır, sonra sürümlü kayıt/migrasyon ekle. Tanım kopyasını doğrula; NPC ID listelerini int'e normalize et; geçersiz numeric alanları reddet. Tarif adı boş olamaz, en fazla 80 karakter; tarif kimliği adından bağımsızdır.
- [ ] Testi yeşil çalıştır; mevcut gerçek `_save_game`/`_load_game` yoluyla entegrasyon testi ekle.

## Görev 6 — Katalog ve ritüel ekranı
**Files:** Değişiklik `scripts/OmensPanel.gd`, `scripts/SocietyPanel.gd`, `scripts/Game.gd`; yeni `tests/ContentPanelTest.gd`.
**Interfaces:** Panel action sinyali korunur; payload'lar içerik ID, katılımcı/kurban ID listesi, aktif adım ve onay bağlamı taşır. OmensPanel katalog query'sini 25 kayıtlık sayfalarla kullanır.
- [ ] Test: kategori/arama/sayfa değişimi geçersiz eski seçimi temizler; kurban ve katılımcı seçimi çakışmaz; farklı adıma ait eski onay reddedilir; tarif kaydı listede görünür; boş sonuçlarda eylem düğmeleri pasiftir.
- [ ] Kırmızı testi çalıştır, ardından kategori/arama, ayrıntılar, maliyetler, tarif adı/kaydetme ve sıradaki adım düğmelerini bağla. Onay diyalogu kurban isimleri ve kalıcı sonucu gösterir. Yönetim ekranı simülasyonu durdurduğundan bekleme adımı panel kapalıyken ilerler; kullanıcıya bunu belirt.
- [ ] Yeni test ve HUD testini yeşil çalıştır; gerçek Godot görüntüsünde kaydırma, uzun Türkçe metin, seçim ve onay diyalogunu kontrol et.

## Görev 7 — Tam doğrulama, kılavuz ve ZIP
**Files:** Yeni `ICERIK_EKLEME_KILAVUZU.txt`, `content/examples/README.txt` ve geçerli örnek paketler; değişiklik `README_TR.md`, `V08_TEST.ps1`. ZIP workspace `outputs` klasörüne.
- [ ] Tüm yeni testleri mevcut runner listesine ekle. Çalıştır: `./V08_TEST.ps1 -GodotExe C:/Users/pc/Desktop/Godot_v4.7.1-stable_win64.exe`; her test PASS ve hatasız main scene gereklidir. `git diff --check` temiz olsun.
- [ ] Türkçe TXT'de kurulum, paket yolu, her kategori için gerçek çalışan kopyalanabilir JSON, ID/ref kuralları, adım/koşul/etki listesi, kurban rolleri, kayıt dönüşümü, kod gerektiren genişletmeler ve test komutlarını yaz. Örnek klasörü normal katalog taramasında otomatik ikinci kez yüklenmesin.
- [ ] Kılavuz örneklerini validator ile doğrula. ZIP'i staging klasöründe açık dosya listesiyle üret; .git/.godot/.test-runs ve kullanıcı kayıtlarını dışarıda bırak.
- [ ] ZIP'i ayrı geçici konuma açıp import ve testleri çalıştır; arşivde kılavuz ve örneklerin bulunduğunu doğrula. Son raporda test sayısı, 1000 kayıt ölçümü ve ZIP bağlantısı ver; uygulanmayan şeyi tamamlandı diye sunma.

## Uygulama yöntemi
Öneri: görevleri aynı oturumda tek uygulayıcıyla sırayla yürütmek; bileşenler birbirine bağlı ve kullanıcı kredi kullanımını önemsiyor. Alternatif: her göreve ayrı uygulayıcı ve inceleyici ajan; daha fazla bağımsız kontrol, daha fazla bağlam maliyeti. Plan incelemesi ve yöntem seçimi sonrasında uygulamaya geçilir.
