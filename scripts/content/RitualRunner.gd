extends RefCounted

var game
var rules
var state: Dictionary = {}

func setup(owner_game, content_rules) -> void:
	game = owner_game
	rules = content_rules

func active() -> bool:
	return state.get("status","") in ["scheduled","gathering","performing"]

func ids() -> Array:
	var result: Array = state.get("participants",[]).duplicate()
	if not state.get("sacrificed",false): result.append_array(state.get("sacrifices",[]))
	return result

func valid_ids(selected: Array) -> bool:
	var seen: Array = []
	for value in selected:
		if not rules.catalog.integer(value,0,game.villagers.size()-1) or seen.has(int(value)): return false
		seen.append(int(value))
		if not game.omens.eligible(game.villagers[int(value)]): return false
	return true

func start(definition: Dictionary, selection: Dictionary) -> bool:
	if active() or not rules.catalog.validate_definition(definition).is_empty() or definition.get("category") != "ritual" or not rules.available(definition): return false
	var participants = selection.get("participants",[])
	var sacrifices = selection.get("sacrifices",[])
	var place = selection.get("place","")
	var hour = selection.get("hour",-1)
	if not participants is Array or not sacrifices is Array or participants.is_empty() or participants.size() > 5 or sacrifices.size() != int(definition.get("sacrifices",0)): return false
	if place not in game.omens.PLACES or not rules.catalog.integer(hour,0,23): return false
	if (place == "shrine" and not game.shrine_built) or (place == "meeting" and not game.meeting_built): return false
	if not valid_ids(participants+sacrifices): return false
	if not rules.validate_conditions(definition.get("conditions",[]),selection).ok: return false
	if not rules.pay(definition.get("costs",[])): return false
	var now: float = game._absolute_minutes()
	var due: float = floorf(now/1440.0)*1440.0+float(hour)*60.0
	if due <= now: due += 1440.0
	state = {"id":game.omens.next_id,"definition":definition.duplicate(true),"participants":participants.duplicate(),"sacrifices":sacrifices.duplicate(),"place":place,"due":due,"expires":due+1440.0,"status":"scheduled","index":0,"sacrificed":false,"symbol":false,"candles":false,"roll":randi_range(0,99)}
	game.omens.next_id += 1
	game.omens.log_event("AYİN PLANLANDI: %s · %d. gün %02d:00. Malzeme maliyeti her adımda ayrıca alınır." % [definition.name,int(due/1440.0)+1,int(hour)])
	game._update_ritual_marker()
	return true

func reserved(npc) -> bool:
	return state.get("status","") in ["gathering","performing"] and ids().has(int(npc.data.id)) and game.omens.eligible(npc)

func gather() -> void:
	for value in ids():
		var npc = game.villagers[int(value)]
		if game.visitor == npc: game.visitor = null
		npc.go_to(game.omens.site(state.place)+Vector2(int(value)*8-20,20),"ritual")

func present() -> bool:
	if not active() or not valid_ids(ids()) or game.inside_home or game.conflict.active(): return false
	var location: Vector2 = game.omens.site(state.place)
	if game.player.position.distance_to(location) > 160.0: return false
	for value in ids():
		var npc = game.villagers[int(value)]
		if not npc.visible or bool(npc.data.get("inside",false)) or npc.position.distance_to(location) > 160.0: return false
	return true

func current_step() -> Dictionary:
	if not active(): return {}
	var steps: Array = state.definition.steps
	var index: int = int(state.index)
	return steps[index] if index >= 0 and index < steps.size() else {}

func confirmation() -> Dictionary:
	return {"id":state.get("id",-1),"index":state.get("index",-1),"sacrifices":state.get("sacrifices",[]).duplicate()}

func perform_step(action: String, confirmed: Dictionary = {}) -> bool:
	var step: Dictionary = current_step()
	if step.get("type","") != action or not present() or game._absolute_minutes() < float(state.due) or state.has("wait_until"): return false
	if action == "sacrifice" and (confirmed != confirmation() or state.get("sacrificed",false)): return false
	if action == "gather" and not rules.validate_conditions(state.definition.get("conditions",[]),state).ok:
		cancel("Başlangıç koşulları artık sağlanmıyor.")
		return false
	var condition: Dictionary = rules.validate_conditions(step.get("conditions",[]),state)
	if not condition.ok:
		game._toast(condition.reason)
		return false
	if not rules.pay(step.get("costs",[])):
		game._toast("Bu adım için yeterli malzeme yok.")
		return false
	if action == "gather":
		state.status = "performing"
		game._abort_sermon()
		state["chance"] = success_chance()
	elif action == "draw_symbol": state.symbol = true
	elif action == "light_candles": state.candles = true
	elif action == "wait":
		state["wait_until"] = game._absolute_minutes()+float(step.minutes)
		game.omens.log_event("AYİN: %d oyun dakikası alanda bekle; paneli kapat." % int(step.minutes))
		return true
	elif action == "sacrifice":
		state.sacrificed = true
		for value in state.sacrifices:
			game._content_sacrifice(game.villagers[int(value)])
	game.omens.log_event("AYİN ADIMI: "+action)
	complete_step()
	return true

func success_chance() -> int:
	var score: int = int(state.definition.get("base_chance",70))
	score += game.omens.chance(state.place,int(state.due/60.0)%24,"wood",state.participants.size(),game._season(),game.climate.rain,game.climate.wind)-50
	return clampi(score,10,90)

func complete_step() -> void:
	state.index = int(state.index)+1
	if int(state.index) >= state.definition.steps.size():
		finish(int(state.roll) < int(state.get("chance",10)),"Mevsim, saat, mekân, katılımcılar ve hava sonucu belirledi.")
	game._update_ritual_marker()

func advance(now: float) -> void:
	if not active(): return
	if not valid_ids(ids()):
		cancel("Bir katılımcı veya kurban artık uygun değil.")
		return
	if state.status == "scheduled" and now >= float(state.due)-60.0:
		state.status = "gathering"
		gather()
	if state.status == "gathering" and now > float(state.due)+60.0:
		cancel("Başlangıç saati kaçırıldı.")
		return
	if state.status == "performing":
		if not present() or now >= float(state.expires):
			cancel("Alan terk edildi, katılımcı kaybedildi, çatışma çıktı veya süre doldu.")
			return
		if state.has("wait_until") and now >= float(state.wait_until):
			state.erase("wait_until")
			complete_step()

func finish(success: bool, reason: String) -> void:
	if not active(): return
	state.status = "succeeded" if success else "failed"
	state["result"] = reason
	rules.apply_effects(state.definition.get("effects" if success else "failure_effects",[]),{"id":"ritual:%d" % state.id})
	for value in ids():
		var npc = game.villagers[int(value)]
		if npc.move_mode == "ritual": npc.go_to(npc.position,"routine")
	game.omens.log_event(("AYİN BAŞARILI: " if success else "AYİN BOZULDU: ")+reason)
	game._update_routines()
	game._update_ritual_marker()

func cancel(reason: String) -> void:
	finish(false,reason)

func checkpoint(now: float, end: float) -> float:
	if not active(): return end
	for value in [float(state.due)-60.0,float(state.due),float(state.due)+60.001,float(state.expires),float(state.get("wait_until",0.0))]:
		if value > now+0.0001: end = minf(end,value)
	return end
