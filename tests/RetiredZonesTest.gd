extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life=game.life
	assert(not life.zones.entries("karakuyu").has("meeting"))
	assert(not life.zones.entries("karakuyu").has("worship"))
	assert(not life.worship.enable("square").ok)
	assert(not life.gatherings.schedule("21:00",1,"zikir","square",false).ok)
	assert(load("res://scripts/life/WorldEditor.gd").native_worship("karakuyu").is_empty())
	assert(life.gatherings.venue_valid("square"),"player meetings still supported")
	assert(life.worship.data().venues.get("karakuyu","")!="karakuyu.native_legacy_6")
	var venue: String = str(life.worship.data().venues.get("karakuyu",""))
	assert(not venue.is_empty(),"authored ibadethane remains available")
	assert(life.worship.worship_venue(venue,"karakuyu"))
	assert(not life.worship.worship_venue(life.home_id,"karakuyu"),"ordinary house is not worship venue")
	var legacy: Dictionary = life.zones.config.duplicate(true)
	legacy.regions.karakuyu.meeting = {"x":900,"y":900}
	legacy.regions.karakuyu.worship = {"x":800,"y":800}
	assert(life.zones.install(legacy))
	assert(not life.zones.entries("karakuyu").has("meeting"))
	var temple_id := "karakuyu.native_legacy_6"
	life.state.data.properties[temple_id] = {"built":true,"public_access":true,"layout":[{"books":[42]}]}
	load("res://scripts/life/WorldEditor.gd").ensure_properties(life)
	assert(not life.state.data.properties[temple_id].built)
	assert(life.state.data.properties[temple_id].layout[0].books==[42])
	life.state.data.properties.erase(temple_id)
	for meeting in life.state.data.meetings.values():
		if meeting.has("worship") and meeting.status=="scheduled": meeting.venue="square"
	life.worship.data().venues.karakuyu=temple_id
	life.worship.ensure_public_schedule()
	for meeting in life.state.data.meetings.values():
		if meeting.has("worship") and meeting.status=="scheduled": assert(meeting.venue!="square" and meeting.venue!=temple_id)
	assert(load("res://scripts/life/LifeState.gd").new().restore(life.state.snapshot()).is_empty())
	game.world.show_meeting_circle()
	assert(game.world.meeting_node==null,"old saves cannot respawn meeting structure")
	game.free()
	print("PASS RetiredZonesTest")
	quit()
