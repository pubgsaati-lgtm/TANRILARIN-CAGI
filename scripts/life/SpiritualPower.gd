extends "res://scripts/life/LifeService.gd"

const RULES := {
	"grave_prayer":{"cinni":-1,"ilahi":1,"cooldown":1440},
	"prayer":{"cinni":-2,"ilahi":2,"cooldown":240},
	"heal":{"cinni":0,"ilahi":2,"cooldown":1440},
	"aid":{"cinni":0,"ilahi":1,"cooldown":1440},
	"nightmare":{"cinni":2,"ilahi":-1,"cooldown":1440},
	"fire":{"cinni":4,"ilahi":-2,"cooldown":1440},
	"assault":{"cinni":3,"ilahi":-2,"cooldown":1440}
}
var rules: Dictionary = RULES.duplicate(true)
var errors: Array[String] = []

func setup(system) -> void:
	super.setup(system)
	load_rules("res://content/living/powers.json")

func load_rules(path: String) -> bool:
	errors.clear()
	var parser := JSON.new()
	if not FileAccess.file_exists(path) or parser.parse(FileAccess.get_file_as_string(path))!=OK or not parser.data is Dictionary:
		errors.append("Güç kuralları JSON dosyası okunamadı: "+path)
		return false
	var payload: Dictionary = parser.data
	if payload.get("schema_version")!=1 or not payload.get("rules") is Dictionary:
		errors.append("Güç kuralları şeması geçersiz.")
		return false
	var candidate: Dictionary = payload.rules
	if candidate.size()!=RULES.size(): errors.append("Desteklenen bütün güç eylemleri tanımlanmalı.")
	for action in candidate:
		var rule = candidate[action]
		if not RULES.has(action) or not rule is Dictionary:
			errors.append("Desteklenmeyen güç eylemi: "+str(action))
			continue
		for kind in ["cinni","ilahi"]:
			if not preload("res://scripts/life/LivingSchema.gd").integer(rule.get(kind),-100,100): errors.append(action+": güç miktarı -100..100 olmalı.")
		if not preload("res://scripts/life/LivingSchema.gd").integer(rule.get("cooldown"),15,10080): errors.append(action+": bekleme 15..10080 dakika olmalı.")
	if not errors.is_empty(): return false
	rules = candidate.duplicate(true)
	return true

func data() -> Dictionary:
	if state.data.living.is_empty(): state.data.living = preload("res://scripts/life/LivingSchema.gd").defaults()
	return state.data.living

func value(kind: String) -> int:
	return int(data().powers.get(kind,0))

func reward(action: String, target: String) -> bool:
	if not rules.has(action) or target.is_empty(): return false
	var ledger: Dictionary = data()
	var key := action+":"+target
	if float(ledger.cooldowns.get(key,-1))>state.now(): return false
	var rule: Dictionary = rules[action]
	for kind in ["cinni","ilahi"]: ledger.powers[kind] = clampi(value(kind)+int(rule[kind]),0,100)
	ledger.cooldowns[key] = state.now()+int(rule.cooldown)
	if action in ["prayer","grave_prayer"]: life.events.dispatch(action,target,key+":"+str(state.now()))
	return true

func pray() -> Dictionary:
	if busy() or not game.inside_home or not life.properties.can_enter(life.home_id): return result(false,"Dua için güvenli evinde ol.")
	if not reward("prayer","player"): return result(false,"Bu ibadetin güç kazanımı için beklemelisin.")
	game._advance_time(15)
	life.player_action.play("prayer")
	return result(true,"Dua ettin. İlahi güç arttı, Cinni etki azaldı.")

func miracle(identifier: int) -> Dictionary:
	if life.get("knowledge")!=null and not life.knowledge.knows("miracle"): return life.knowledge.can_cast("miracle")
	var person = npc(identifier)
	if not nearby(person) or busy() or int(person.data.get("trust",0))<50: return result(false,"Yakındaki kişi tedaviyi kabul etmiyor.")
	if not person.data.get("life_statuses",{}).has("disability"): return result(false,"Kalıcı sakatlık bulunmuyor.")
	var ledger: Dictionary = data()
	if value("ilahi")<80 or float(ledger.cooldowns.get("miracle",0))>state.now(): return result(false,"80 İlahi güç ve yedi günlük bekleme gerekiyor.")
	if game.coins<100 or life.economy.count("core.herb")<10: return result(false,"100 altın ve 10 şifa otu gerekiyor.")
	game.coins -= 100
	game.omens.rules.set_amount("core.herb",life.economy.count("core.herb")-10)
	ledger.powers.ilahi = value("ilahi")-50
	ledger.cooldowns.miracle = state.now()+10080
	person.data.life_statuses.erase("disability")
	person.data.hp = mini(100,int(person.data.get("hp",100))+25)
	life.community.remember(person.data,"miracle:"+str(game.day),"Kalıcı sakatlığımı iyileştirdi.",10)
	game.v07_fx.emit_spell(person.position,24)
	life.social_life.witness_healing(person)
	life.stories.record("heal",str(person.data.uid))
	return result(true,"Mucizevi şifa gerçekleşti. 50 İlahi güç, 100 altın ve 10 ot tüketildi.")
