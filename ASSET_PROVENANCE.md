# Varlık kaynağı ve yeniden kullanım

Yeni binalar, zeminler, iç mekân eşyaları, yetişkin/çocuk NPC atlası ve pelerin, bu çalışma sırasında yerleşik **image_gen** ile üretildi. Haricî stok paketinden indirilmedi. İç mekân eşyalarında kullanıcının `Mum Işığında Tarikat Evi UI'si.png` görseli sanat yönü referansı olarak kullanıldı.

Ham bina/eşya/zemin atlasları `VISUAL_KIT/assets/sources/` içinde; karakter kaynak atlasları `VISUAL_KIT/assets/characters/` altında korunur. Kesim bilgileri `assets/manifest.json` ve karakter bölgesindeki JSON dosyalarındadır. Şeffaf kenarlar korunur; bitişik hücreye taşan kaynaklar eşit ızgara varsayımıyla kesilmez.

Zemin normal, AO ve roughness dosyaları teknik yükseklik tahminiyle türetildi. Albedo görselleri programatik çizimler değildir. Başka kare kırıntılarını engellemek için bağımsız PNG tuvalleri ve atlaslarda `filter_clip` kullanılır.

Ana karakterin katmanlı gövdesi ve zırh/silah atlasları kullanıcının mevcut ASTRAWORK çalışma alanındaki **Flare** kaynaklarından alınmıştır: Clint Bellanger ve katkıda bulunanlar, **CC-BY-SA 3.0**. Tam atıf `VISUAL_KIT/assets/characters/FLARE-README.txt` içinde korunur. Bu lisans yalnız ilgili sanat varlıkları ve türevleri için değerlendirilmelidir; bütün yeni kit tek bir Flare ürünü olarak sunulmaz.

Opsiyonel yüksek çözünürlüklü `hero` örneği önceki yerel `KUL_YEMIN_YOLCUSU_8YON` çalışmasında image_gen ile üretilmiştir. Varsayılan oynanabilir karakter bu opsiyonel örnek değildir; gerçek ayrılabilir ekipman kullanan `layered` rig'idir.

HUD eşya ikonları mevcut yerel `KUL_RPG_ITEM_KUTUPHANESI` paketinden kopyalanmıştır. Portre, mevcut üretilmiş karakterin baş/omuz kesimidir. Ayrıntı için `VISUAL_KIT/ui/ART_PROVENANCE.txt` ve `VISUAL_KIT/character/ART_PROVENANCE.txt`.

## Yeni görsellerin istem kayıtları

Araç: yerleşik `image_gen`; CLI veya haricî API anahtarı kullanılmadı.

1. **Binalar:** 1536×1024, altı ayrı şeffaf bina; 3×2 yerleşim; izometrik 2:1 kamera; dark medieval Anatolian fantasy; painterly pixel-art; slate teal roofs, weathered stone, dark oak, amber windows. Han, kilise, kubbeli dergâh, iki farklı ev, açık ocaklı demirci. Her bina tam görünür, yazı/ızgara/zemin yok.
2. **Zeminler:** 1536×1024, altı adet 512 kare; taş, çimen, çamur, ahşap, duvar taşı, bordo desenli halı. Üstten, dağınık nötr ışık, albedo, aynı sanat dili, yazı/kenarlık yok.
3. **İç/dış eşyalar:** referans görselden sanat yönü; 4×3 şeffaf atlas. Kitaplık, minder, mumlu çay masası, mumluk, ağaç, çeşme, sokak kandili, sandık/fıçı, şömine, yatak, saksı, sancak. Üç çeyrek ortografik görünüm, ayrı nesneler.
4. **NPC:** 1536×1024, 8 sütun S/SW/W/NW/N/NE/E/SE; iki yürüyüş pozu yetişkin köylü kadın, iki yürüyüş pozu çocuk. Başörtüsü ve teal şal; çocuk hardal tunik. Şeffaf, silahsız, kimlik ve ölçek tutarlı.
5. **Pelerin:** 1536×1024, 8 yön × 2 salınım pozu; yalnız giysi, gövde/manken yok; altın tokalı kızıl yün, koyu astar, diz boyu; ön görünümde açık orta bölüm, arka görünümde kıvrımlı kumaş; şeffaf.

Bu istemler görsel üretim tarifidir; aynı araçla yeniden çalıştırmak piksel düzeyinde aynı sonuç üretmez.
