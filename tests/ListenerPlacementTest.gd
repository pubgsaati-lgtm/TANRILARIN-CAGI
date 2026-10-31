extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var game=load("res://scripts/Game.gd").new()
 root.add_child(game)
 await process_frame
 game.set_process(false)
 game.voice_enabled=false
 assert(load("res://tools/ConversationPlaytest.gd").prepare(game))
 var room=game.v07_home
 room.guest_positions.clear()
 room.guest_routes.clear()
 for step in range(1200):
  room._process(0.1)
  if step%100==0: await process_frame
  if room.guest_frame.all(func(guest): return room.guest_positions.get(str(guest.id),room.ENTRY).distance_to(Vector2(guest.x,guest.y))<12): break
 var arrived=0
 for guest in room.guest_frame:
  if room.guest_positions.get(str(guest.id),room.ENTRY).distance_to(Vector2(guest.x,guest.y))<12: arrived+=1
 print("Listeners reached targets: ",arrived,"/",room.guest_frame.size())

 if arrived!=10: game.free(); quit(1); return
 if DisplayServer.get_name()!="headless":
  game.life.conversation_panel.hide()
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://.test-runs/listener-placement.png")
 room.furniture.append({"type":7,"behavior":"standing","x":1000.0,"y":520.0,"width":32,"height":32,"seat_id":"stand_test","seat_facing":7,"solid":false})
 var slots=room.seats.available(true)
 assert(slots.has("stand_test") and slots.stand_test.get("standing",false),"Authored standing slot")
 assert(slots.stand_test.facing==7,"Authored diagonal facing")
 # Departure releases reservations and all ten physically reach the exit.
 for id in range(10): game.life.conversation.leave(id,"Test: günlük işlerime dönüyorum.")
 game.life.conversation.tick(0.1)
 var waiting=game.life.conversation.departure_guests()
 assert(waiting.all(func(guest): return Vector2(guest.x,guest.y).distance_to(room.guest_positions[str(guest.id)])<1),"Farewell pause holds all guests")
 game.life.conversation.tick(2.0)
 waiting=game.life.conversation.departure_guests()
 assert(waiting.filter(func(guest): return Vector2(guest.x,guest.y).distance_to(room.ENTRY)<1).size()==1,"Only head walks toward exit")
 for step in range(1800):
  room._process(0.1)
  game.life.conversation.tick(0.1)
  # Released people must walk away outside; freezing them blocks the real doorway.
  for person in game.villagers:
   if person.visible: person._process(0.1)
  if step%100==0: await process_frame
  if game.life.conversation.data().departures.is_empty(): break
 if not game.life.conversation.data().departures.is_empty():
  print("Stuck departures: ",game.life.conversation.data().departures.keys())
  game.free(); quit(1); return
 assert(room.seats.occupants.is_empty() and room.seats.standing_occupants.is_empty(),"Departed guests release seats")
 game.free()
 print("ListenerPlacementTest PASS")
 quit()
