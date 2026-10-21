# TANRILARIN ÇAĞI — İbadethane Gerçek Kapı Giriş/Çıkış V1
Tarih: 22 Ekim 2026 · yalnız main · Godot 4.7.1

## Önceki hata
Eski Gatherings.gd, bütün NPC'lere aynı dış kapı koordinatını verdi. Katılan aktörler dışarıda visible=false olarak kayboluyor; 30 dünya dakikası bittiğinde release hepsini hemen visible=true yapıyordu. Sonuç: kapı eşiğinde üst üste binme, kapının içinden/dışından anlık belirme.

## Yeni davranış
- Worship pre-arrival (başlangıçtan önceki 90 oyun dakikası): ayrı bekleme noktaları, beş sütunlu, 46 birim yatay/48 dikey satır aralığı.
- İbadet başlayınca yalnız ilk uygun kişi dış E hotspot’una yürür. Bir NPC eşikten en çok 22 birim uzaktaysa giriş yapılmaz. Her başarılı girişten sonra 2 dünya dakikası sıra gecikmesi vardır.
- Giriş, sahne sınırında gerçekleşir: dünya NPC sprite’ı gerçek kapıda kaybolur, iç sahnede ENTRY’den başlayarak oturma yerine yürür. Harita ve oda iki ayrı Godot çizimidir; tek bir kesintisiz fiziksel koridor sahnesi değildir.
- İbadet bittiğinde katılımcılar anında dışarı bırakılmaz. Mevcut meeting içine kalıcı exiting_ids listesi yazılır. İçeride önce tek NPC seccadesinden kalkıp ENTRY’ye yürür, diğerleri oturduğu yerde bekler.
- O NPC gerçek iç kapıya ulaştığında dış dünyadaki E hotspot’unda görünür ve iki yana/dışarı doğru yürür. Sonraki kişi sıraya geçer. 2 dünya dakikasına ayarlanmış çıkış aralığı herkesin üst üste belirmesini engeller.
- Oyuncu caminin dışındaysa (iç sahne çizilmiyorsa), görünmeyen iç adımlar mantıksal olarak tamamlanır ve yalnız dışarıdaki kapıdan sırayla çıkışlar gösterilir.
- Oyun kayıtlarına yazılan exiting_ids, next_exit_at ve departed_count alanları ekranda aktif çıkış sırasında save/load akışı için korunur. Eski finished kayıtları aynı kalır.
- NPC normal günlük rutine dışarıya yürüdükten sonra döner. Başka köylerin ID’leriyle karışma ve ölmüş aktörlerin kuyruk kilitlemesi önlenir.

## Kullanıcı Windows testi
1. main dalını güvenle Pull et. OYNA.bat sıfır derleme hatasıyla açılmalı.
2. Bir sonraki vakitten 60–90 oyun dakikası önce cami önünde bekle. Gelenler tek yığılma değil ayrı kuyruk noktalarında beklemeli.
3. Vakit başlayınca tek tek dış E kapısına gelip giriş yapmalarını izle.
4. Camiye gir; NPC'ler ENTRY’den kendi oturdukları seccadeye yürümeli.
5. İbadet bittiğinde çıkış: biri kalkıp içeride güney E kapısına yürürken diğerleri beklemeli, sonra sonraki gelmeli.
6. Dışarı çıktığında NPC’ler kapıdan aralıklarla görünerek uzaklaşmalı. Kapı dışında tekrar dev bir küme olmamalı.
7. Kaydet/yükle, oyuncu içerideyken dışarı çıkma, bölge değişimi ve 30 NPC stres testi tekrar denenmeli.

## Kanıt ve sınırlar
- tests/WorshipDoorQueueRegressionTest.cjs: Node kaynak kodu regresyon kontrolleri (23 kontrol).
- tests/WorshipDoorGodotSmoke.gd: headless Godot proje parse/15 bekleme noktası kontrolü.
- Bunlar gerçek Windows/Godot 4.7.1 oynanışının yerini tutmaz. GDScript derleme ve NPC geçiş davranışı Windows üzerinde ayrıca kabul edilmelidir.
- Var olan oda JSON, seccadeler, tapular, PNG ve diğer Git dalları değiştirilmez.
