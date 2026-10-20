# Entegrasyon sınırı

Bu kaynak proje artık graphics-painterly dalının kökündeki oyun temelidir. Önceki oyun graphics-painterly-OLD-BACKUP dalında korunur. Eski mekanikler henüz aktarılmamıştır; eski kayıtlara ve köylü kararlarına çalışma zamanı bağlantısı yoktur.

`VISUAL_KIT/adapters/IntegrationExample.gd` gerçek, isteğe bağlı bağlantı örneğidir. Yalnız VISUAL_KIT içindeki yolları kullanır; eski global/autoload yüklemez. Host, `attach_player(player, visual_parent, environment_view, Callable(host, "on_visual_request"))` çağırır. `refresh_from_host(game, running, robe_style)` host güncellemesinden sonra çalıştırılır. Görsel ebeveynin konumu host tarafından takip edilmelidir. Eski Sprite2D/CultRobe görünürlüğünü değiştirmek host entegrasyonunun kararıdır; adapter yapmaz.

CharacterAdapter yalnız CharacterBody2D.velocity okur; `set_motion`, `play_action`, `set_equipment` çağrılarını görsele yollar. `request_action` sadece sinyal ve açıkça verilen Callable üzerinden host'a istek yollar. İstek saldırıyı, hasarı veya animasyonu kendiliğinden başlatmaz. Host onayından sonra `present_action` çağrılır. Hem sinyal hem Callable bağlanırsa çift işleme engeli host sorumluluğundadır; tek kanal seçin.

Eski Villager.gd Node2D'dir. CharacterBody2D gibi bağlanamaz. Host, köylünün otoriter hareket güncellemesinden gözlenen hızını görsele `set_motion` ile aktarabilir. Yeni rota, iş, hedef, hasar ya da özerklik kararı üretilmez.

InventoryAdapter: kaynakta doğrulanan 0..5 tamsayı robe stilleri `pilgrim_coat` için kayıplı kozmetik önizlemeye dönüşür. Renk/giysi eşdeğerliği değildir; bilinmeyen stil boş döner. Kaynakta `iron_cuirass`, `crimson_cloak`, `silver_sword`, `wood_axe` legacy kimlikleri bulunmadı. Bunlar yeni görsel kimliklerdir; `project_equipment` ancak host'un açıkça onayladığı kimlik sözlüğünü süzer. `request_equipment` envanter değiştirmez. Kitap/material envanteri bu üç slota taşınmaz. Yeni kimlikler eski save içine yazılmamalıdır.

EnvironmentAdapter varsa `minute`, `day`, `weather`, `season` alanlarını okur. Dakika /60 saate; gün 90 günlük mevsimlere dönüşür (0 ilkbahar, 1 yaz, 2 sonbahar, 3 kış). Yok alan görseli değiştirmez. Bulutlu→clear ve Kar fırtınası→snow yaklaşık eşlemedir; eski iklimin ıslaklık/kar birikimi aktarılmaz. Yeni setter'lar eski zamanı/havayı değiştirmez.

Test: `Godot --headless --path . --script tests/test_adapter.gd`. Test doubles host hızını, konumunu, veri sözlüğünü ve kilidini karşılaştırır; snapshot değişmezliği, bilinmeyen kimlik ve eksik ortam alanını kontrol eder. Bu, eski oyunda uçtan uca entegrasyon testi değildir.

## Otomatik iç mekân

`VISUAL_KIT/world/interiors/InteriorFactory.gd` bağımsız `create_room(kind, seed)` arayüzünü sunar. `kind`: `inn`, `chapel`, `lodge`, `cottage`, `merchant`, `forge`. Aynı yapıdan taş duvar, ahşap kiriş, zemin, halı, mobilya, ışık ve çarpışma üretilir; düzen bina türüne göre seçilir. Seed yalnız küçük dekor renk farklarını belirler; her çağrı rastgele bir oda planı kurmaz.

```gdscript
const InteriorFactory = preload("res://VISUAL_KIT/world/interiors/InteriorFactory.gd")
var room_view = InteriorFactory.new().create_room("lodge", 42)
add_child(room_view)
var spawn: Vector2 = room_view.get_meta("spawn")
var exit_position: Vector2 = room_view.get_meta("exit")
var sorted_visual_parent: Node2D = room_view.get_node("Actors")
```

Host'un bina kimliğini bu altı görsel türe açıkça eşle. Mevcut karakter/NPC görselleri `Actors` altında ayak noktalarına göre sıralanabilir. Fabrika iç mekâna giriş, eski haritadan ayrılma, kayıt yazma veya NPC yer değiştirme kararı vermez. Bunların örnek akışı yalnız `demo/Demo.gd` içindedir.

Fabrika demo için çarpışma gövdeleri de üretir. Eski oyunun mevcut iç mekân çarpışmalarını koruyacaksan bu yeni gövdeleri devre dışı bırak veya sahneye yalnız görsel alt düğümleri al; iki çarpışma dünyasını üst üste bağlama. Kaynak koordinatlarını yeni elmas odaya otomatik dönüştürdüğü iddia edilmez.
