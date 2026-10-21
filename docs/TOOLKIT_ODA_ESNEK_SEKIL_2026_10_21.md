# İÇ MEKÂN STUDIO — Çoklu seçim ve esnek şekil
Bu güncelleme doğrudan mevcut cami odasını ve JSON içindeki nesne kimliklerini korur; oyun kayıtlarını silmez.

1. **Aynı PNG'leri seç:** Oda tuvalinde bir halıya çift tıkla ya da bir tane seçip **Aynı PNG'leri seç** düğmesine bas. Her kopyanın dosya yolu birebir aynıysa tümü seçilir.
2. **Sil / geri al:** Delete veya Seçilileri sil. Ctrl+Z silmeyi geri alır. Kaydetmeden önce değişiklikler taslaktadır.
3. **Duvara hizala:** Üst, sol, sağ veya duvar merkezine hizala; seçilenleri taşır. Şekil eğildiyse hizalama artık bükülmüş PNG'nin gerçek dış kenarını hesaplar.
4. **Genişlet/biçim ver:** **Şekli bük · 9 kontrol noktası** seç. PNG'nin dört köşesini, dört kenar ortasını ve merkezini sürükle. İnce ayar için ızgarayı kapat; **Kemer gibi bük** ve **Perspektif daralt** hazır başlangıçlardır.
5. **Sıfırlama:** Şekli sıfırla, normal dikdörtgene döner; Ctrl+Z önceki hâli getirir. En altta ya da üstte KAYDET · PROJEYE ile mevcut odayı kaydet.
6. **Oyun farkı:** Godot da aynı dokuz koordinatı 8 dokulu üçgen ile çizer. Çarpışma kutusu şekille otomatik bükülmez; kitaplık/koltuk gibi katı objelerde çarpışma eni/boyunu ayrıca ayarla. Halı, duvar ve tavan katmanları yürüyüşü engellemez.

Not: Bu 9 noktalı deformasyon, iki üçgenli basit perspektiften gelişmiştir ama gerçek 3D hacim ve otomatik duvar geometri algılama değildir. Godot 4.7.1 Windows GPU gerçek testi yapılmadan görsel PASS ilan edilmez.
