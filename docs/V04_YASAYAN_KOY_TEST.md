# TANRILARIN ÇAĞI — V0.4 Yaşayan Karakuyu / Test Planı

Kapsam: FIX-001 (köy ortamının ilk görsel toparlaması), FIX-002 (10 ayrı ev), FIX-003 (gece evlere giriş), FIX-004 (30→10 aktif NPC), FIX-005 (gerçek günlük rutin ve iş), FIX-006 (vaazın işi bölmesi). Diğer oyunlara dokunulmadı.

## Oyunda kontrol et

1. GitHub Desktop → Fetch origin / Pull origin; **OYNA.bat** ile aç. Godot ilk açılışta yeni scriptleri import edebilir.
2. Haritada yollar, taşlı meydan, tarla, oduncu bölgesi, su ve pazar ayrımını gör. Her evin sahibi tabelada yazar.
3. **+1 Oyun Saati** ile 08:00–11:00 ilerle; NPC'ler evlerden iş yerlerine yürür. Her birine tıklayınca ev ve mevcut durum görünür.
4. **Ahmet:** Kendi evinden çıkar, odunculuk alanına gider; iş yerinde çalışırken küçük işlem bildirimi gösterir. Çalışma ilerlemesi kazanca etki eder.
5. **V** ile açık hava vaazı başlat; işi bırakmaya razı olan çalışanlar gelir, diğerleri işine devam eder. Vaaz bitince doğru günlük rotasına dönerler.
6. **+1 Oyun Saati** ile 17:00–19:00 aralığına git; köylüler pazara yönelmeli.
7. **20:00–22:00** aralığında kendi evlerine gitmeleri gerekir. Eve varan köylü haritadan kaybolur; HUD'daki **Evde** sayısı artar.
8. **07:00–11:00** sabahında evlerinden tekrar görünerek çıkarlar.
9. Oyun hızını 4x ve 12x yap, geceyi test et. Ekrandan uzaktaki NPC'ler çok hızlı atlamalarda evde simüle edilir.
10. Kaydet ve yükle. Eski V0.3 kaydı varsa **YÜKLE** ile eski dosya okunabilir; V0.4 kendi **user://tanrilarin_cagi_godot_v04.json** yolunu kullanır. Eski sürüm kayıt dosyası değiştirilmez. Kalan 20 V0.3 NPC kaydı arşivlenir, henüz aktif simülasyona katılmaz.

## Teknik doğrulama

- Başlangıç sahnesi: scenes/Main.tscn; controller: scripts/Game.gd.
- Yeni çevre katmanı: scripts/VillageDecor.gd; navigasyon: World.gd / AStarGrid2D.
- NPC ev, iş, pazar yaşamı: Villager.gd ve Game.gd.
- Godot CLI (proje kökünde): \`godot --headless --path . --script res://tests/SmokeV04.gd\`.
- Hata halinde \`GODOT_HATA_TEST.bat\`; \`GODOT_IMPORT_HATA.log\` ve \`GODOT_ACILIS_HATA.log\` dosyalarını gönder.

**Test sınırlaması:** Kodun GitHub bağlantıları ve statik yapısı incelendi; bu ortamda Godot çalıştırıcısı bulunmadığı için Windows/Godot PASS henüz doğrulanamadı. V0.4 grafik katmanı ilk ortam toparlamasıdır; Graveyard Keeper seviyesinde son sanat paketi değildir.
