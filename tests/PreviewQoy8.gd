extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.voice_enabled=false
 assert(load("res://tools/ConversationPlaytest.gd").prepare(game))
 game.life.conversation_panel.hide()
 await process_frame
 assert(game.v07_home.guest_animations.has("5"))
 assert(game.v07_home.guest_animations["5"].actor=="qoy8")
 if DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://.test-runs/qoy8-inspect/in-game.png")
 game.free()
 print("PreviewQoy8 PASS: Zehra uses new model in live lodge")
 quit()
