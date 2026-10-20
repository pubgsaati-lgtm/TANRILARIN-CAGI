# TANRILARIN ÇAĞI — İnanç ve köy yaşamı paketi

Bu paket mevcut main oyununa eklenir; eski mekanikleri veya kullanıcı kayıtlarını başka projeye taşımaz. Kaynak proje kökteki project.godot dosyasıdır.

## Oyunda nereden açılır?

- **I → İnanç → Öğreti / Yasaklar:** kural ekleme, açma/kapatma, saat değişikliği ve gerekçeli kişi istisnaları. Önce topluluğunu kur.
- **Aynı ekran → Müritler:** sözcü, bağış sorumlusu ve öğretici atama; aidiyeti gizleme/gösterme; topluluk selamı. Atama yüz yüze yapılır.
- **Müritler → Diyalog atölyesi:** kişi/koşul/metin/yanıt alanları; güvenli önizleme, düzenleme ve silme. Oyun kaydıyla saklanır.
- **NPC ile konuş → Bağlama göre sohbet:** gerçek mevsim/hava, bildiği olaylar, önceki yardım, tutulmayan söz, iş ve özel/toplum önündeki konuşma.
- **Vaaz sonrası NPC ile konuş:** dinleyenlerin sorularını cevapla. Tutmayan kehanet ve kayıplar da açıklama talebi doğurur.
- **Öğreti arşivi:** mevcut kitap menüsünde yazdığın eseri arşivle. Kuralları sonradan değiştirirsen eski nüsha korunur; kitabı okuyan NPC tutarsızlığı gündeme getirebilir.
- **Tanık defteri:** doğrudan tanıklık ile duyum ayrılır; bilginin kimden kime geçtiği izlenir.
- **Kutsal mekânlar:** tamamlanmış ortak etkinlikler ve tanıkları kaydedilir; biriken anlam katılım eşiğini en fazla 10 puan düşürür.
- **Handa Emre:** yanına yaklaşarak 3 altına şarap al; çantadan tüket. İlan ettiğin alkol yasağını gerçek tanık önünde bozarsan güven kaybedersin.
- **Kendi evinde:** uygun, tanıdığın ve güvenen köylü fiziksel olarak kapıya gelir. Davet et veya cevap verme; bekleme süresi sonunda gider.
- **Keşif:** güveni en az 45 olan bir tanıdığına ipucu sor veya yolculukta Çamlık / Taşlı sırt izlerini incele. Güney çıkışından Diyar Yolu'na geç. WASD hareket, E inceleme, 2/3/4 karşılaşma seçenekleri, F5 kayıt.

## Bu sürümdeki içerik

Üç yeni yetişkin kimlik atlası ve ayrı sandalye oturuşlarıyla toplam altı karakter görünümü; farklı yaş, beden, saç, başlık, önlük ve meslek ayrıntıları. Kaynak PNG'ler ve üretim kayıtları assets/characters/generated altında korunur.

Fısıltı Mağarası, iki aşamalı define kazısı, Peri pınarı ve Melek taşı; fiziksel yaklaşma, maliyetler, seçim sonuçları ve tekrar alınamayan ödüller. Mağaraya E ile girilir; içeride kuzeydeki mühre yürünür, güney girişinden çıkılır. Gölet ve kaya engelleri vardır. F5 içerideki konumu saklar. Dört çevre PNG'si, kaynak atlasları ve mağara içi assets/visual/exploration altındadır.

assets/characters/work altında oduncu, kadın çiftçi ve erkek demirci için 48 dört yönlü çalışma pozu bulunur. Yeni atlas yalnız uygun kimlik/meslek çiftinde kullanılır; diğer kimliklerin görünümü değiştirilmez. Bütün meslekler için yeni atlas varmış gibi değerlendirilmemelidir.

Hastalık, yara, kâbus, yas, sakatlık ve Çarpılmış: ayrı ikon, şiddet, süre ve hareket/iş/öğrenme/ikna etkileri. Şifa, Çarpılmış etkisini de kaldırır. Açıklamalar NPC panelindeki ikonların üzerinde ve Müritler ekranında bulunur.

## Diyalog ve kural sınırları

Diyalog sistemi tamamen çevrimdışı ve ücretsizdir. Bir dil modeli çalıştırmaz; yazılmış koşullar, gerçek oyun verisi ve sınırlı konuşma hafızasıyla replik seçer/birleştirir. Editör Karakuyu ve Şile'nin bütün NPC'lerini, dinamik nüfusu ve kalıcı UID kimliklerini destekler. Eski Leyla/İlyas/Emre kuralları Karakuyu'da çalışmaya devam eder. Önizleme dünyayı değiştirmez; uzaktaki kişinin fiziksel koşulları önizlemede değerlendirilmez. Ücretli API, API anahtarı veya model kurulumu gerekmez. Yerel LLM bağlantısı ve serbest oyuncu metni bu sürüme dahil değildir.

Serbest yazılan özel yasaklar ilan ve kayıt olarak çalışır. Otomatik denetim alkol, sokağa çıkma, şiddet, kitap hırsızlığı ve saatli/yiyecek seçmeli oruç türlerinde uygulanır. Yemek yasağı yiyecek tüketimiyle, şiddet gerçek hasarla, hırsızlık başkasının kitaplığından başarılı izinsiz almayla bağlanır. Sadık müritler sokağa çıkma kuralında eve yönelir; görev rezervasyonları önce korunur. Liderin tanıklı ihlali günde/kural revizyonunda bir kez güven cezası üretir.

Görevli müritlerin günlük rapor ve nüfuzu vardır. Bağışlar gerçek NPC parasından düşer; öğreti çalışması mevcut eğitim verisine eklenir. Yeni sistem ücretsiz eşya/altın üreten bir diyalog motoru değildir.

## Kayıt ve doğrulama

Yeni kayıt alanları living.doctrine, living.dialogue ve living.exploration altında isteğe bağlıdır. Eski kayıtlar varsayılanlarla açılır. Geçersiz alanlar canlı kayıt durumunu değiştirmeden reddedilir. Testler ayrı .test-profile klasörleri kullanır; gerçek kullanıcı kayıtlarına dokunmaz.

Godot 4.7.1 ile tools/RunVisualRegression.ps1 tüm GDScript regresyonlarını, importu, ana sahneyi ve mevcut Node toolkit testlerini çalıştırır. Yeni testler: DoctrineTest, DialogueVisitorTest, ExplorationTest, CharacterDiversityTest, BeliefSaveTest. Görsel kontroller: PreviewDoctrine, PreviewDialogue, PreviewExploration.
