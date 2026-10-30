extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var gait=load("res://scripts/visual/CharacterGait.gd")
 assert(gait.pace("walk",Vector2.RIGHT)<40.0)
 assert(is_equal_approx(gait.pace("walk",Vector2.RIGHT)/gait.stride("walk",Vector2.RIGHT),gait.pace("walk",Vector2.UP)/gait.stride("walk",Vector2.UP)))
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 assert(load("res://tools/ConversationPlaytest.gd").prepare(game))
 var panel=game.life.conversation_panel
 assert(panel.mode.is_visible_in_tree(),"sound output must be visible while chatting")
 panel.mode.select(1)
 panel.mode.item_selected.emit(1)
 assert(game.life.community.data().settings.mode=="megaphone")
 game.life.voice.set_process(false)
 game.life.voice.stop()
 game.voice_enabled=true
 panel.entry.text="Megafon denemesi bir iki."
 panel.send()
 assert(game.life.voice.pending.size()==1)
 assert(game.life.voice.pending[0].mode=="megaphone","chat sends selected effect mode")
 panel.hide()
 panel.open_chat()
 assert(panel.mode.selected==1,"selection survives reopening")
 game.free()
 print("ChatPaceRegressionTest PASS")
 quit()
