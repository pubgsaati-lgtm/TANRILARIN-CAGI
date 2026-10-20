# Kaynak denetimi — 20 Ekim 2026

Adaptörler ilk demo hazırlanırken eski oyunun yerel kaynak kopyası üzerinden incelendi; aşağıdaki SHA256 değerleri o incelemenin kaydıdır. Bu tabloda depo göreli yollar kullanılır. Adapter eski kaynaklardan preload yapmaz.

Dal geçişinde uzak graphics-painterly ucu ayrıca doğrulandı ve `b4f97a4854c3b02165200d7962d0931e372c9e9d` commit’i `graphics-painterly-OLD-BACKUP` olarak korundu. Gelecek mekanik aktarımında bu yedek esas alınmalıdır; ilk incelemenin her dosyasının yedekle eşit olduğu varsayılmamalıdır.

| İncelenen eski kaynak yolu | SHA256 |
|---|---|
| `scripts/Player.gd` | `0892E745C066D04646172AE7F11BC5459631E80A0AB1BC97622AB268762EF4C7` |
| `scripts/Villager.gd` | `BA763F0FB354279771AB12667EAD806020E5883F0F345D9E609C8E4197177100` |
| `scripts/World.gd` | `8FD236C9A9DB63CEF372E75ED43B44D2A0F0851881D02AF54C2821ACA0AB2F98` |
| `scripts/Game.gd` | `2939E290E6EA791EDCB59F29AF8879482A051E11234382DDCB62F728E298E559` |
| `scripts/V07Wardrobe.gd` | `871F8E7BABBA5347527C6580DB19D80D20F5C114E52BC00D18E2F84184253B30` |
| `scripts/life/LifeState.gd` | `13F5E2C48312593EDC543433BC736ED9557031E0C3C938C33C117571DE6FBF18` |
Doğrulanan sözleşmeler:

- Player.gd: CharacterBody2D; `_physics_process` hızını, çarpışmasını, sınırını, facing/frame değerlerini belirler. `sermon_locked` hareketi kilitler. Adapter bu alanlara yazmaz.
- Villager.gd: Node2D; `setup` profil kopyası alır; `go_to` rota/hedefe karar verir; `_process` yürüme/çalışma görünümünü günceller; `sync_after_load` iç mekan/ölüm durumunu geri yükler. CharacterBody2D.velocity alanı yoktur. `arrived` ve `worked` sinyalleri host olayıdır.
- Game.gd: `_season` 360 günlük yılda 90 günlük dört mevsim üretir; `_weather_for_day` Türkçe hava isimleri üretir. Ortam aktarımı minute/60, day, _season(), climate.snapshot üzerinden `world.apply_environment` çağırır.
- World.gd: `apply_environment(hour, day, season, state)` aydınlatma ve iklim görselini alır; `set_lighting` uyumluluk sarmalayıcısıdır.
- V07Wardrobe.gd: `set_style` 0..5 aralığına sıkıştırır, altı renkli robe/turban çizer. Game.gd `robe_style`, npc.data.wardrobe kullanır; `_v07_snapshot`, `_v07_restore`, `_v07_apply_cult_visuals` bu sistemi yönetir. Kaynak gerçek bir armor/cape/weapon slot envanteri tanımlamaz.
- Game.gd `_save_game` version=1 ve day/minute/player konumu, villagers, climate_v06/v07/v08/omens/life kayıtlarını yazar. `_load_game` SAVE_STORE doğrulaması ve sistem restore işlemlerini yürütür. LifeState.gd `snapshot` derin kopya verir; `restore` schema_version=1 ve SAFE doğrulaması yapar. Adapter bu metotları çağırmaz, save dosyasına yazmaz.

Sınır: kaynak statik olarak incelendi, eski oyuna çalışma zamanı bağlantısı yapılmadı. Hash'ler bu kaynak kopyasını tanımlar; farklı kopyalar/branch'ler yeniden denetlenmelidir.
