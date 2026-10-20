extends SceneTree
func _init() -> void:
 call_deferred("_run")
func _run() -> void:
 var script: Script = load("res://VISUAL_KIT/inventory/InventoryModel.gd")
 assert(script != null, "Inventory model must exist")
 var model: Node = script.new()
 model.seed_demo()
 assert(model.move_item("bag", 2, "armor", -1) == false, "Weapon must reject armor slot")
 assert(model.items[2] == "silver_sword", "Rejected transfer must preserve source")
 assert(model.move_item("bag", 2, "weapon", -1))
 assert(model.get_equipment()["weapon"] == "silver_sword")
 assert(model.move_item("weapon", -1, "bag", 5))
 assert(model.items[5] == "silver_sword")
 assert(model.get_equipment()["weapon"] == "")
 assert(model.move_item("bag", 0, "bag", 1))
 assert(model.items[1] == "iron_cuirass" and model.items[0] == "crimson_cloak")
 var hud: CanvasLayer = load("res://VISUAL_KIT/ui/Hud.tscn").instantiate()
 root.add_child(hud)
 await process_frame
 hud.setup(model)
 assert(not hud.panels.inventory.visible)
 hud.toggle_panel("inventory")
 assert(hud.panels.inventory.visible)
 hud.toggle_panel("character")
 assert(hud.panels.character.visible and not hud.panels.inventory.visible)
 hud.set_environment("23:00","Yağmur","Sonbahar")
 assert(hud.weather_options.selected == 1, "Weather dropdown must follow actual environment")
 hud.set_region("KARAKANDİL")
 assert("KARAKANDİL" in hud.region_label.text)
 hud.set_status("Sığınakta")
 assert(hud.status_label.text == "◆  Sığınakta")
 hud.set_vitals(70,100,30,80)
 await process_frame
 for window_size: Vector2i in [Vector2i(1280,720),Vector2i(1886,1061)]:
  root.size = window_size
  root.content_scale_size = Vector2i(1600,900)
  await process_frame
  await process_frame
  var navigation: Control = hud.root.get_node("Navigation")
  for button: Control in navigation.get_children():
   assert(hud.root.get_global_rect().encloses(button.get_global_rect()), "Navigation must fit viewport at " + str(window_size))
 hud.free()
 model.free()
 print("INVENTORY_TESTS_PASSED")
 quit()
