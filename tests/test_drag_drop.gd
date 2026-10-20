extends SceneTree
var model: Node
var hud: CanvasLayer
var slots: Array[Control] = []
func _init() -> void:
 call_deferred("_run")
func _run() -> void:
 root.size = Vector2i(1600,900)
 root.content_scale_size = Vector2i(1600,900)
 Input.use_accumulated_input = false
 model = load("res://VISUAL_KIT/inventory/InventoryModel.gd").new()
 model.seed_demo()
 hud = load("res://VISUAL_KIT/ui/Hud.tscn").instantiate()
 root.add_child(hud)
 await process_frame
 hud.setup(model)
 hud.toggle_panel("inventory")
 await process_frame
 await process_frame
 _collect(hud)
 await _drag(_slot("bag",0),_slot("armor",-1))
 if not _check(model.get_equipment().armor == "iron_cuirass","native drag bag armor -> equipment"): return
 await _drag(_slot("armor",-1),_slot("bag",5))
 if not _check(model.items[5] == "iron_cuirass" and model.get_equipment().armor == "","native drag unequip -> empty bag"): return
 await _drag(_slot("bag",2),_slot("armor",-1))
 if not _check(model.items[2] == "silver_sword" and model.get_equipment().armor == "","invalid native drop must reject atomically"): return
 await _drag(_slot("bag",3),_slot("bag",6))
 if not _check(model.items[6] == "wood_axe" and model.items[3] == "","native drag bag -> bag"): return
 hud.free()
 model.free()
 print("NATIVE_DRAG_DROP_TESTS_PASSED")
 quit()
func _check(condition: bool, message: String) -> bool:
 if not condition:
  push_error(message)
  quit(1)
 return condition
func _collect(node: Node) -> void:
 if node.get_script() == load("res://VISUAL_KIT/ui/ItemSlot.gd"): slots.append(node)
 for child: Node in node.get_children(): _collect(child)
func _slot(source: String, index: int) -> Control:
 for slot: Control in slots:
  if slot.source == source and slot.index == index: return slot
 return null
func _motion(position: Vector2, relative: Vector2, pressed: bool) -> void:
 var event: InputEventMouseMotion = InputEventMouseMotion.new()
 event.position = position
 event.global_position = position
 event.relative = relative
 event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
 Input.parse_input_event(event)
func _button(position: Vector2, pressed: bool) -> void:
 var event: InputEventMouseButton = InputEventMouseButton.new()
 event.position = position
 event.global_position = position
 event.button_index = MOUSE_BUTTON_LEFT
 event.pressed = pressed
 event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
 Input.parse_input_event(event)
func _drag(source: Control, target: Control) -> void:
 var start: Vector2 = source.get_global_rect().get_center()
 var finish: Vector2 = target.get_global_rect().get_center()
 _motion(start,Vector2.ZERO,false)
 await process_frame
 _button(start,true)
 await process_frame
 _motion(start+Vector2(28,0),Vector2(28,0),true)
 await process_frame
 _motion(finish,finish-start-Vector2(28,0),true)
 await process_frame
 _button(finish,false)
 await process_frame
 await process_frame
