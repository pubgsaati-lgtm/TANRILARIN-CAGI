# TANRILARIN ÇAĞI — Godot yol haritası

## GODOT V0.1 — Karakuyu (bu paket)
Tek bölge, animasyonlu NPC kalabalığı, 6 saat vaaz molası, zaman, mevsim, temel konuşma ve mürit kazanma, iş emirlerinin ilk şekli, tek JSON kayıt.

## V0.2 — Vaazın yaşayan kalabalığı
- Vaaz animasyonu (konuşma ağız hareketi, el hareketi), duyulabilir ses seviyesi; her NPC'nin gerçek dinleme/şikâyet/tereddüt animasyonu.
- Yerli sosyal ağ: NPC'ler birbirlerine olayları anlatsın, aile/arkadaş bağları gerçekten yayılsın; dinlenmiş öğreti hafızası.
- Müritlerin vaaz sırasında **kutu alıp sırayla ziyaretçi gezmesi**, gerçek gönüllü bağış ve kasa defteri.
- Günlük güzergâhlarda daha iyi engel kaçınma (NavigationAgent2D + NavigationRegion2D).

## V0.3 — Ev, iş ve inşa
- Ev arsası/seçimi/satın alma, gerçek iç mekânlar, sandalye/salon oturma kapasitesi.
- Ses kristali / boru / megafonun köy dışına duyurması ve komşu olayları.
- Planlı bina inşası, malzemenin sahada toplanması, depoya fiziksel taşınması.
- İş/meslekten üretkenlik, yorgunluk, maaş ve gerçek iş gücü dengesi.

## V0.4 — Dark fantasy
- İllüzyon ile gerçek mucizeyi ayrı büyü ağaçlarına ayırma.
- Kara ritüeller, sağlık, baskı/Engizisyon, rakip dinî kurumlar.
- Mucizenin şahitlerini, söylenti yayılmasını ve toplumsal karşı tepkiyi modelleme.

## V0.5+ — Nesiller, mezhepler, krallıklar
Sosyal ağdan bölgesel simülasyona ölçekleme, kurumlar, liderlik değişimi, ölüm ve miras, mezhepler, şehirler, büyük dünya haritası.

### Tasarım ilkesi
Oyuncu tekrarlı NPC tıklamalarıyla inanç puanı çiftlemez. Bir eylem yapar; gerçek kişiler tepki verir, hayatlarına devam eder ve sosyal çevrelerini etkiler. Her sonraki modül aynı Godot oyununa eklenir, ayrı demo projesi açılmaz.
