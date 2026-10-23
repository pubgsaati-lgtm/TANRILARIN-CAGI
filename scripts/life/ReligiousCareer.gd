extends "res://scripts/life/LifeService.gd"

var rewards = preload("res://scripts/life/CareerRewards.gd").new()

func setup(system) -> void:
	super.setup(system)
	rewards.setup(system)

func capability(action: String) -> Dictionary:
	if action=="create_cult": return result(game.cult_created or bool(rewards.data().create_cult),"Topluluk kurma yetkisi imamlık görevini kabul edince açılır.")
	if action in ["prayer","sermon","worship","study"]: return result(true,"")
	if action in ["leader","leadership","rival","politics"]:
		if not game.cult_created: return result(false,"Önce bir öğreti etrafında topluluk kurmalısın.")
		if int(life.lessons.data().knowledge.get("faith",0))<int(life.tuning.config.ranks.teacher): return result(false,"Topluluk yönetimi için en az %d inanç bilgisi gerekiyor." % int(life.tuning.config.ranks.teacher))
		return result(true,"")
	return result(false,"Bu meslek yetkisi tanımlı değil.")

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("career"): root.career = {"contract":{},"completed":0}
	return root.career

func official() -> int:
	life.civic_links.initialize()
	var uid: String = life.civic_links.officials().get(str(state.data.region_id)+":central","")
	return int(life.operations.profile(uid).get("id",-1))

func is_official(identifier: int) -> bool:
	var person = npc(identifier)
	if person==null: return false
	life.civic_links.initialize()
	return str(person.data.get("uid","")) in life.civic_links.officials().values()

func rank_name() -> String:
	var knowledge := int(life.lessons.data().knowledge.get("faith",0))
	var lessons := int(life.lessons.data().taught)
	if game.cult_created and knowledge>=int(life.tuning.config.ranks.leader) and lessons>=10 and game.respect>=50: return "Şeyh"
	if not data().contract.is_empty(): return "Görevli imam"
	if knowledge>=int(life.tuning.config.ranks.senior) and lessons>=3: return "Hoca efendi"
	if knowledge>=int(life.tuning.config.ranks.teacher) and lessons>=1: return "Hoca"
	if knowledge>=int(life.tuning.config.ranks.student): return "Hafız adayı"
	return "Çırak"

func eligibility(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not is_official(identifier) or not nearby(person) or busy(): return result(false,"Köy temsilcisiyle yüz yüze konuş.")
	if not known(person): return result(false,"Önce köy temsilcisiyle tanış.")
	if not data().contract.is_empty(): return result(false,"Zaten bir imamlık görevin var.")
	var venue: String = life.worship.data().venues.get(state.data.region_id,"")
	var property: Dictionary = state.data.properties.get(venue,{})
	if property.get("building_kind","") not in ["mescit","dergah","tekke"]: return result(false,"Önce bir ibadethanede beş vakit takvimini aç.")
	var rules: Dictionary = life.tuning.config.official
	if int(life.lessons.data().knowledge.get("faith",0))<int(rules.knowledge) or int(life.lessons.data().taught)<int(rules.lessons) or game.respect<int(rules.respect): return result(false,"Bilgi %d, ders %d ve saygınlık %d gerekiyor." % [rules.knowledge,rules.lessons,rules.respect])
	return result(true,"Şartları karşılıyorsun; imamlık görevine başvurabilirsin.")

func accept(identifier: int) -> Dictionary:
	var eligibility_result := eligibility(identifier)
	if not eligibility_result.ok: return eligibility_result
	var venue: String = life.worship.data().venues.get(state.data.region_id,"")
	var rules: Dictionary = life.tuning.config.official
	var reward_result: Dictionary = rewards.grant()
	if not reward_result.ok: return reward_result
	data().contract = {"region":state.data.region_id,"venue":venue,"accepted":state.now(),"missed":0,"paid":0,"miss_limit":int(rules.misses)}
	return result(true,"İmamlık görevini kabul ettin. Dergâh anahtarı, cübbe ve sarık verildi; topluluk kurma yetkin açıldı. Her tamamlanan vakit için ücret; %d ihmalde görev sona erer." % int(rules.misses))

func duty(meeting: Dictionary, completed: bool) -> void:
	var contract: Dictionary = data().contract
	if contract.is_empty() or contract.region!=meeting.region or contract.venue!=meeting.venue or float(meeting.starts_at)<float(contract.accepted): return
	if completed:
		var wage := int(meeting.get("worship_wage",2))
		game.coins += wage
		contract.paid += wage
		data().completed += 1
		game.respect = mini(100,game.respect+1)
	else:
		contract.missed += 1
		game.respect = maxi(0,game.respect-2)
		if int(contract.missed)>=int(contract.get("miss_limit",5)):
			data().contract = {}
			game._event("Görev ihmal sınırı aşıldı; imamlık sözleşmesi sona erdi.")

func authorized(meeting: Dictionary) -> bool:
	var contract: Dictionary = data().contract
	return not contract.is_empty() and contract.get("region","")==meeting.get("region","?") and contract.get("venue","")==meeting.get("venue","?") and float(meeting.get("starts_at",-1))>=float(contract.get("accepted",0))
