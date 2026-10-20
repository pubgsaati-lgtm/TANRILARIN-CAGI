extends "res://scripts/life/LifeService.gd"
const SCHEMA = preload("res://scripts/life/ConsequencesSchema.gd")
var chains:Dictionary={}
var errors:Array[String]=[]
func setup(system) -> void:
	super.setup(system)
	load_content("res://content/living/consequences.json")
func load_content(path:String) -> bool:
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not SCHEMA.content_valid(parsed):
		errors=["Gecikmiş sonuç içeriği geçersiz."]
		return false
	chains=parsed.chains.duplicate(true)
	errors.clear()
	return true
func data() -> Dictionary:
	var ledger:Dictionary=life.powers.data()
	if not ledger.has("consequences"): ledger.consequences=SCHEMA.defaults()
	return ledger.consequences
func person_by_uid(uid:String):
	for person in game.villagers:
		if str(person.data.get("uid",""))==uid and not person.data.get("dead",false): return person
	return null
func observe(kind:String,subject_uid:String,receipt:String,details:Dictionary={}) -> bool:
	if receipt.is_empty() or receipt.length()>240 or data().receipts.has(receipt) or data().receipts.size()>=128: return false
	var chain:String=""
	if kind=="aid": chain="aid"
	elif kind=="doctrine_exception" and details.get("rule_kind")=="curfew" and not str(details.get("reason","")).is_empty(): chain="exemption"
	elif kind=="doctrine_rule" and not str(details.get("previous","")).is_empty(): chain="interpretation"
	elif kind=="sermon" and details.get("heard",false): chain="interpretation"
	if chain.is_empty() or not chains.has(chain): return false
	# Reactions belong only to the direct beneficiary or an actual supplied witness.
	var subject=person_by_uid(subject_uid)
	if kind in ["doctrine_exception","doctrine_rule"]:
		subject=null
		for uid in details.get("witnesses",[]):
			var witness=person_by_uid(str(uid))
			if witness!=null and known(witness):
				subject=witness
				break
	if subject==null or not known(subject): return false
	var active:int=0
	for entry in data().cases.values():
		if entry.status!="closed" and entry.chain==chain and entry.subject==str(subject.data.uid): return false
		if entry.status!="closed": active+=1
	if active>=24: return false
	data().serial=int(data().serial)+1
	data().receipts[receipt]=true
	var id:String="case_"+str(data().serial)
	var cause:String=str(details.get("reason",details.get("previous",details.get("title","Önceki yardım"))))
	data().cases[id]={"chain":chain,"subject":str(subject.data.uid),"origin":subject_uid.left(100),"cause":cause.left(400),"receipt":receipt,"status":"waiting","choice":"","due":int(state.now())+int(chains[chain].delay)}
	return true
func advance(now:float) -> void:
	for id in data().cases:
		var entry:Dictionary=data().cases[id]
		if entry.status not in ["waiting","followup"] or now<float(entry.due): continue
		var person=person_by_uid(entry.subject)
		if person==null:
			# The subject may be in another region; keep the due event until available.
			continue
		if entry.status=="waiting":
			entry.status="open"
			log_event(id+":open",str(chains[entry.chain].title),"Konuşmak isteyen: "+str(person.data.name))
		else:
			entry.status="closed"
			var repaired:bool=entry.choice=="repair"
			var delta:int=3 if repaired else (0 if entry.chain=="aid" else -3)
			person.data.trust=clampi(int(person.data.get("trust",0))+delta,0,100)
			log_event(id+":end",str(chains[entry.chain].title),str(chains[entry.chain]["repair_later" if repaired else "stand_later"]))
func choose(id:String,choice:String) -> Dictionary:
	if not data().cases.has(id) or choice not in ["repair","stand"]: return result(false,"Geçerli bir seçenek seç.")
	var entry:Dictionary=data().cases[id]
	if entry.status!="open": return result(false,"Bu olay zaten yanıtlandı veya henüz açılmadı.")
	var person=person_by_uid(entry.subject)
	if person==null or not known(person) or not nearby(person) or busy(): return result(false,"Konuşmak için ilgili kişinin yanına gel ve mevcut işini bitir.")
	var cost:int=int(chains[entry.chain].cost) if choice=="repair" else 0
	if game.coins<cost: return result(false,"Bu görüşme için %d altın gerekiyor." % cost)
	game.coins-=cost
	person.data.money=int(person.data.get("money",0))+cost
	entry.choice=choice
	entry.status="followup"
	entry.due=int(state.now())+int(chains[entry.chain].later_delay)
	person.data.trust=clampi(int(person.data.get("trust",0))+(1 if choice=="repair" else 0),0,100)
	log_event(id+":choice",str(chains[entry.chain].title),str(chains[entry.chain][choice]))
	return result(true,"Yanıtın kaydedildi; etkisi zamanla görülecek.")
func log_event(key:String,title:String,detail:String) -> void:
	if life.get("history")!=null: life.history.record("consequence:"+key,title,detail,"event")
	game._event(title+" · "+detail+" · I → Topluluk → Kararların yankısı")
