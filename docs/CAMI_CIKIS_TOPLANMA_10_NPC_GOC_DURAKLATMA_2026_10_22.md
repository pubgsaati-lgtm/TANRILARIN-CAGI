# TANRILARIN ÇAĞI — Cami Çıkışı → Toplanma → İş/Ev | Köy 10 NPC
Tarih: 22 Ekim 2026 · Godot 4.7.1 · yalnız main

## Kesin davranış
1. Cami bitişi: mevcut iç mekân EXIT kuyruğu ve E hotspot geçişi korunur. Dışarıdaki E noktası doluysa yeni kişi sırada bekler; 8 dakika aşılırsa kapının iki yanındaki güvenli kaçış noktalarından biri seçilir. Her NPC için mevcut exiting_ids kaydı korunur.
2. Dışarı çıkan her köylü doğrudan **mevcut meeting / toplanma bölgesinde farklı bir noktaya** yürür. 5 sütun × 3 sıra içinden uygun navigasyon hücresi seçilir. İbadetten sonra doğrudan eve/işe ışınlanma yoktur.
3. Kişi toplanma noktasına **gerçekten ulaştığında** ikinci yürüyüş başlar. 08:00–17:00 arasında employed ise kendi işinin work_x/work_y koordinatına, diğer zamanlarda kendi home_x/home_y adresine gider. Oyun saatinin rutinleri ara güzergâhı iptal edemez.
4. 10 oyun dakikalık worship_cooldown_until işareti, aynı etkinliğe geri dönme döngüsünü önler.
5. İbadet başlar başlamaz dış E kapısı yeni girişe kapatılır (entry_closed), henüz içeri girmemişlerin kararları “İbadet başladı; geç kaldım.” olur. Dışarıdakiler toplanma alanından iş/eve dağılır.
6. Halihazırda camide olanlar 60 yerel / 30 dünya dakikalık ibadet ve ardından sırayla çıkış yaşamaya devam eder.

## Test amaçlı 20 NPC kaldırılması
- Karakuyu yeni oyun ilk nüfusu **10 orijinal NPC**. 30 kişilik geçici stres testi kodu artık NPC 10–29'u aktif üretmez.
- Eskiden kaydedilmiş stres kişileri yalnızca uid, aile kimliği, hane kimliği ve ev numarası eski yapıyla eşleşiyorsa arşivlenir. Gerçek aile göçmeni family_new_* kayıtları filtrelenmez.
- region.stress_test_archive eski NPC sözlüklerini korur; stress_property_links, stress_household_links eski ev/hanenin sakin listelerini saklar; mülk sahipleri, tapular, eşya düzeni ve tarihçe değişmez.
- Eski ibadetlerdeki test NPC kimlikleri aktif cami katılımcı/kapı/çıkış kuyruklarından ayrılır; önceki bilgiler meeting.stress_guest_archive içinde kalır.
- Oyunun iki aşamalı save restore sistemi her iki aşamada da filtreleme yapar. Eski orijinal kayıt dosyası silinmez ve üzerine anlık overwrite yoktur.

## Göç ve taşınma
- Population.MIGRATION_PAUSED = true. Ziyaretçi daveti, ev yapımına göçmen başlatma, yeni sakin kabulü ve otomatik göç günlük ilerletmesi şimdilik devre dışı.
- Mevcut köy/kayıt, tapu ve önceki ziyaretçi verileri saklanır. Bu **köyler arası oyuncu seyahatini** engellemez; kullanıcı göç/yerleşim sistemlerini tasarlayana dek sadece otomatik nüfus artışı durur.

## Windows kabul testleri
1. GitHub Desktop main dalında yerel değişiklikleri koruyarak Pull yap. OYNA.bat Godot derleme kontrolünde parse hatası olmamalı.
2. Yeni oyunda on ana NPC görünmeli; eski save açıldığında stres testi kişileri kalıcı kayıttan silinmeden aktif haritadan kaybolmalı.
3. Camiye gidiş: beş vakit aynı, 30 dk erken giriş korunur. 12:00 başladığında dışarıdakiler geç kalmış sayılıp toplanma alanına dağılmalı.
4. 12:30'da içeri giren NPC'ler tek tek kapıdan çıkıp **toplanma alanındaki ayrı noktalara yürümeli**. Oradan gündüz işe, akşam evine gitmeli. E kapısı önünde yığılma olmamalı.
5. Save / yeniden yükle / diğer köye git-gel: 10 asıl NPC, ev tapuları, kitaplar, seccadeler ve arşivler korunmalı. Gerçek göçmen kayıtları yanlışlıkla filtrelenmemeli.

## Regresyon kanıtı
- tests/VillageReturnAfterWorshipRegressionTest.cjs
- tests/KarakuyuThirtyPrayerRegressionTest.cjs (tarihsel dosya adı korunarak yeni 10 kişilik beklenti)
- tests/WorshipDoorQueueRegressionTest.cjs
- tests/WorshipEarlyEntryRegressionTest.cjs
- tests/WorshipFiveTimesRegressionTest.cjs
- tests/VillageThirtyGodotSmoke.gd (tarihsel dosya adında 10 NPC ve göç pause testi)
- Bunlar statik/kaynak doğrulamasıdır. Windows Godot gerçek oynanış PASS değildir.

**Koruma:** main dışında dallara, mevcut cami PNG'lerine, room JSON'lara, user:// save dosyasına reset/clean/force push yapılmaz.
