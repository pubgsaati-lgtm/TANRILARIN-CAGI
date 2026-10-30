extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(name: String) -> void:
 if DisplayServer.get_name()=="headless": return
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://.test-runs/sermon-clips-inspect/"+name+".png")
func run() -> void:
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.voice_enabled=false
 assert(load("res://tools/ConversationPlaytest.gd").prepare(game))
 var room=game.v07_home
 game.life.conversation_panel.hide()
 await process_frame
 room.set_process(false)
 # Exercise an actual seated player through the room's speech update path.
 room.founder_animation.sit(true)
 room.founder_animation.step(0.2,false,true)
 room._process(0.1)
 assert(room.founder_animation.clip=="floor_talk")
 room.founder_animation.elapsed=1.0
 room.queue_redraw()
 await capture("floor-sermon")
 for key in room.guest_animations:
  var animation=room.guest_animations[key]
  room.react_guest(int(key),"clap")
  assert(animation.clip in ["floor_nod","chair_nod"] if animation.seated else animation.clip=="clap")
 room.queue_redraw()
 await capture("audience-response")
 game.life.player_action.play("prayer",60)
 room.queue_redraw()
 await capture("kneeling-prayer")
 game.life.conversation.end()
 assert(not game.life.conversation.player_speaking())
 game.free()
 print("PreviewSermonAnimations PASS")
 quit()
