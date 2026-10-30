extends "res://scripts/life/LifeService.gd"

const RECIPES := {
	"herbal_tea":{"name":"Ot çayı","costs":{"core.herb":2,"food.water":1},"minutes":20,"status":"illness","relief":25},
	"wound_poultice":{"name":"Yara lapası","costs":{"core.herb":3,"food.water":1},"minutes":30,"status":"wound","relief":30}
}
var crafting := false

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("alchemy"): root.alchemy = {"version":1,"recipes":[]}
	return root.alchemy

func learn_basics() -> void:
	for identifier in RECIPES:
		if identifier not in data().recipes: data().recipes.append(identifier)

func knows(identifier: String) -> bool:
	return RECIPES.has(identifier) and identifier in data().recipes

func count(identifier: String) -> int:
	return life.economy.count("remedy."+identifier)

func workspace() -> bool:
	if not game.inside_home or not life.library.safe() or not life.visits.active_id.is_empty(): return false
	if not life.properties.can_enter(life.home_id): return false
	for item in game.v07_home.furniture:
		if int(item.type)==3 and item.get("behavior","table") in ["table","altar"] and game.v07_home.actor_position.distance_to(Vector2(item.x,item.y))<=110: return true
	return false

func craft(identifier: String) -> Dictionary:
	if not knows(identifier): return result(false,"Önce babanın otlar kitabını tamamla.")
	if crafting or not workspace(): return result(false,"Güvenli evde çalışma masasına yaklaş.")
	var recipe: Dictionary = RECIPES[identifier]
	for item in recipe.costs:
		if life.economy.count(item)<int(recipe.costs[item]): return result(false,"Malzeme eksik: şifalı ot ve temiz su gerekiyor.")
	if count(identifier)>=1000000: return result(false,"İlaç çantası dolu.")
	crafting = true
	for item in recipe.costs: game.omens.rules.set_amount(item,life.economy.count(item)-int(recipe.costs[item]))
	var elapsed: int = life.library.spend(int(recipe.minutes))
	crafting = false
	if elapsed<int(recipe.minutes) or not life.library.safe(): return result(false,"Hazırlık kesildi; kullanılan malzemeler harcandı, ilaç oluşmadı.")
	game.omens.rules.set_amount("remedy."+identifier,count(identifier)+1)
	return result(true,str(recipe.name)+" hazırlandı. Bir uygulamalık ilaç çantanda.")

func apply(identifier: String, target_id: int) -> Dictionary:
	if not knows(identifier) or count(identifier)<1 or busy(): return result(false,"Hazırlanmış ve bildiğin bir ilaç gerekiyor.")
	var person = npc(target_id) if target_id>=0 else null
	if target_id>=0 and (not known(person) or not nearby(person)): return result(false,"Tanıdığın hastaya yaklaş.")
	if target_id < -1 or game.player_hp<=0: return result(false,"Uygun hasta seç.")
	var profile: Dictionary = life.exploration.data().player if target_id==-1 else person.data
	var recipe: Dictionary = RECIPES[identifier]
	life.requests.expire(profile,state.now())
	var status: Dictionary = profile.get("life_statuses",{}).get(recipe.status,{})
	if status.is_empty(): return result(false,"Bu ilaç seçilen kişinin rahatsızlığına uygun değil.")
	game.omens.rules.set_amount("remedy."+identifier,count(identifier)-1)
	var remaining := maxi(0,int(status.severity)-int(recipe.relief))
	if remaining==0: profile.life_statuses.erase(recipe.status)
	else: status.severity = remaining
	if person!=null:
		person.say("Bakımın iyi geldi.",4)
		life.community.remember(profile,"herbal:"+str(recipe.status)+":"+str(state.now()),"Rahatsızlığım için ilaç hazırlayıp bakım yaptı.",2)
		life.stories.record("heal",str(profile.uid))
		life.conversation_care.on_help(person,"health")
	return result(true,"%s uygulandı. %s" % [recipe.name,"Rahatsızlık giderildi." if remaining==0 else "Şiddet %d kaldı." % remaining])

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1 or not value.get("recipes") is Array: return false
	for identifier in value.recipes:
		if identifier not in RECIPES: return false
	return true
