extends Node

var game
var clock: float = 0.0
var block_until: float = -1.0
var next_block: float = 0.0
var next_peace: float = 0.0
var recovery: float = 0.0
var last_brawl: int = -1

func setup(owner_game) -> void:
	game = owner_game

func available(npc) -> bool:
	return npc.visible and not bool(npc.data.get("dead",false)) and float(npc.data.get("down_until",0.0)) <= clock

func active() -> bool:
	for npc in game.villagers:
		if int(npc.data.get("attack_target",-1)) != -1 and not bool(npc.data.get("dead",false)):
			return true
	return false

func block() -> void:
	if game.game_over or game.inside_home or game.stamina < 8 or clock < next_block:
		return
	game.stamina -= 8
	block_until = clock+1.5
	next_block = clock+3.0
	game._toast("BLOK · 1,5 saniye boyunca hasar azaltıldı.",1.5)

func incoming(damage: int) -> int:
	return maxi(1,roundi(damage*0.25)) if clock < block_until else damage

func target():
	var candidate = null
	var best: float = 63.0
	for npc in game.villagers:
		if available(npc) and int(npc.data.get("attack_target",-1)) == -2:
			var distance: float = npc.position.distance_to(game.player.position)
			if distance < best:
				candidate = npc
				best = distance
	if candidate != null:
		return candidate
	if game.selected != null and available(game.selected) and game.selected.position.distance_to(game.player.position) < 63.0:
		return game.selected
	for npc in game.villagers:
		if not available(npc) or bool(npc.data.get("follower",false)):
			continue
		var distance: float = npc.position.distance_to(game.player.position)
		if distance < best:
			candidate = npc
			best = distance
	return candidate

func stop(npc) -> void:
	if game.visitor == npc:
		game.visitor = null
	game.audience.erase(npc)
	game.pending_audience.erase(npc)
	npc.data["attack_target"] = -1
	npc.data["attack_reason"] = ""
	npc.data["lethal"] = false
	npc.data["combat_started"] = -1.0
	npc.go_to(npc.position,"routine")

func disengage(victim) -> void:
	var target_id: int = int(victim.data["id"])
	stop(victim)
	for npc in game.villagers:
		if int(npc.data.get("attack_target",-1)) == target_id:
			stop(npc)

func knockout(victim) -> void:
	victim.data["hp"] = 1
	victim.data["down_until"] = clock+20.0
	disengage(victim)
	victim.go_to(victim.position,"down")
	victim.say("Yere yığıldı...",4.0)
	game._event("%s bayıldı. Kavga sona erdi; bir süre sonra toparlanacak." % victim.data["name"])

func calm() -> void:
	if clock < next_peace or game.game_over or game.stamina < 10:
		return
	var nearby: Array = []
	for npc in game.villagers:
		if available(npc) and npc.position.distance_to(game.player.position) < 180.0 and int(npc.data.get("attack_target",-1)) != -1:
			nearby.append(npc)
	if nearby.is_empty():
		game._toast("Yakında yatıştırılacak kavga yok.")
		return
	game.stamina -= 10
	next_peace = clock+8.0
	var stopped: int = 0
	for npc in nearby:
		var authority: int = game.respect+int(npc.data.get("trust",0))/2+(25 if game.society.doctrine.has("baris") else 0)
		var rage: int = int(npc.data.get("anger",0))+int(npc.data.get("hostility",0))/2
		if authority >= rage or bool(npc.data.get("follower",false)):
			disengage(npc)
			npc.data["anger"] = maxi(0,int(npc.data.get("anger",0))-20)
			npc.say("Tamam, sakinleşiyorum.",3.0)
			stopped += 1
	game._toast("Yatışan kişi: %d. Q: yumruk · G: blok · uzaklaşarak kaçabilirsin." % stopped,4.0)
	if stopped > 0:
		game.society.council = mini(100,game.society.council+2)

func tick(delta: float) -> void:
	clock += delta
	recovery += delta
	for npc in game.villagers:
		if bool(npc.data.get("dead",false)):
			continue
		var down: float = float(npc.data.get("down_until",0.0))
		if down > 0.0:
			if clock < down:
				continue
			npc.data["down_until"] = 0.0
			npc.data["hp"] = maxi(25,int(npc.data["hp"]))
			npc.data["anger"] = maxi(0,int(npc.data.get("anger",0))-20)
			npc.go_to(Vector2(float(npc.data["home_x"]),float(npc.data["home_y"])),"home")
		if int(npc.data.get("attack_target",-1)) != -1:
			if float(npc.data.get("combat_started",-1.0)) < 0.0:
				npc.data["combat_started"] = clock
			if clock-float(npc.data["combat_started"]) > 35.0:
				disengage(npc)
				npc.say("Yeter! Gidiyorum.",3.0)
	if recovery >= 2.0:
		recovery = 0.0
		if not active():
			game.stamina = mini(100,game.stamina+2)

func daily_brawl() -> void:
	if last_brawl == game.day or active():
		return
	for instigator in game.villagers:
		if not available(instigator) or bool(instigator.data.get("follower",false)) or int(instigator.data.get("anger",0)) < 60:
			continue
		for opponent in game.villagers:
			if opponent == instigator or not available(opponent) or instigator.position.distance_to(opponent.position) > 85.0:
				continue
			if instigator.data.get("belief_stance","") == opponent.data.get("belief_stance",""):
				continue
			last_brawl = game.day
			game.omens.record_event("brawl",{},game._absolute_minutes(),false)
			instigator.data["attack_target"] = int(opponent.data["id"])
			instigator.data["attack_reason"] = "tartışma"
			instigator.data["lethal"] = false
			instigator.say("Bu sözün hesabını ver!",3.0)
			game._event("%s ile %s arasında kavga çıktı! Yakınında X ile araya girebilirsin." % [instigator.data["name"],opponent.data["name"]])
			return

func snapshot() -> Dictionary:
	return {"clock":clock,"block_until":block_until,"next_block":next_block,"next_peace":next_peace,"last_brawl":last_brawl}

func restore(data: Dictionary) -> void:
	clock = float(data.get("clock",0.0))
	block_until = float(data.get("block_until",-1.0))
	next_block = float(data.get("next_block",0.0))
	next_peace = float(data.get("next_peace",0.0))
	last_brawl = int(data.get("last_brawl",-1))
	recovery = 0.0
