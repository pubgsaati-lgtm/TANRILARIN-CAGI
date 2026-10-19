# ASTRA V0.9 — TOPLUM MOTORU + GOTİK HUD

**Yeni oyun temeli: kullanıcının gönderdiği TANRILARIN-CAGI-V08.zip.**

Korunan Astra sistemleri: Society.gd (öğreti, aile hafızası, konsey, hizip ve kuyu), SocietyPanel.gd (J topluluk), ConflictDirector.gd (G blok, X yatıştır, Q saldırı), Astra Game.gd oyun kuralları, tüm PNG assetleri, testler ve mevcut kayıt yolu.

Üzerine eklenenler: V08Skin.gd, V08HudChrome.gd (dinamik HP/mana/saygınlık/NPC/minimap, gotik HUD), V08BookChrome.gd (iki parşömen), düzeltilmiş V07Hub.gd kitap ekranı, Astra'nın Game.gd içindeki HUD entegrasyonu, gotik SocietyPanel teması.

Kontroller: WASD hareket; J topluluk/konsey; G blok; X kavgayı yatıştır; Q saldır; B kitap; T tarikat; R ritüel; H ev; V vaaz; E etkileşim; F3 hava; F4 +90 gün test; ekranın sağ üstü AYAR.

**TEST:** ZIP'i çıkar. Önce V09_TEST.bat (veya V08_TEST.bat) ile Godot 4.7.1 testlerini çalıştır; Astro'nun testleri ve ek SmokeV09HUD testi PASS vermeli. Sonra OYNA.bat ile açıp HUD/kitap/J ve eski kayıt uyumluluğunu dene. Test çıktıları `.test-runs` altında, gerçek kayıtlardan ayrı bir kullanıcı klasöründe oluşur.

**Gerçek Windows PASS değil:** Bu ortamda Godot çalıştırıcısı yok, statik kod bağlantıları incelendi ama Godot açılışını kullanıcı doğrulayacak. GitHub `main` V0.9 Astra tabanlı birleşime hızlı ileri taşınmıştır; gerçek Godot testi henüz beklenmektedir. İlgili yedek dal `backup-pre-astra-v08`, entegrasyon dalı `astra-v09-integration` olarak GitHub'da açılmıştır; kaynak ZIP burada dağıtılan aday pakettir.
