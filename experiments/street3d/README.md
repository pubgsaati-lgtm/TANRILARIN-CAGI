# 3D sokak denemesi

Ana klasördeki SOKAK_3D_DENE.bat ile açılır (Godot 4.7, Forward+).
WASD / oklar: karakteri yürüt. E: yakındaki eve gir. Q/Z: kamerayı döndür.
Fare tekerleği: yakınlaş. N: gece/gündüz. T: saat. R: ıslaklık. K: kar.
Ev içinde mevcut WASD / E / merdiven sistemi çalışır. Zemin katta kapıdan veya çıkış düğmesinden sokağa dönülür.

Mevcut Kurucu karakterinin sekiz yönlü animasyonları 3D ortamda kullanılır.
Üç evin çarpışması ve ayrı iç mekânları bulunur. İlk ev Toolkit'teki baba yadigârı ev düzenini okur.
Diğer iki ev mevcut Anadolu ev planlarından gelir. Çıkış aynı evin kapısının önüne döndürür.
Bu deneme ana köyü değiştirmez. Kayıt yükleme/yazma kapalıdır; düzenlemeler yalnızca bu oturumda tutulur.
Ev içleri mevcut 2D sistemdir; dışarıdaki karakter henüz tam 3D model değildir.

Kontrol:
Godot --path . --rendering-method forward_plus --script experiments/street3d/walk_test.gd
Üç ev için giriş/çıkış, çapraz hız ve bina çarpışmaları kontrol edilir.
Görseller .test-runs/street-walking.png ve street-interior.png dosyalarına yazılır.

Eski yalnızca görsel deneme experiments/street3d/project.godot üzerinden ayrıca açılabilir.
Kaynak: denemetheotown projesindeki 3D köy prototipinden uyarlanmıştır.
