extends Node

const PRINCIPLES := {
	"paylasim":"Paylaşım · yardımlar daha etkili; bencillik güven kırar",
	"bilgi":"Bilgi · kanıtlı sözler etkili; asılsız iddialar kuşku yaratır",
	"baris":"Barış · uzlaşma güçlenir; şiddet ağır sadakat kaybettirir",
	"disiplin":"Disiplin · görevli müritler sadakat kazanır; görevden alma tepki yaratır",
	"doga":"Doğa · kuyu onarımı saygınlık getirir; ihmali tepki doğurur",
	"gizem":"Gizem · gizemli vaaz güçlü; büyüler konseyin dikkatini çeker"
}
const ROLES := {"serbest":"Serbest", "vaiz":"Vaiz", "katip":"Kâtip", "erzak":"Erzak sorumlusu"}
var game
var doctrine: Array[String] = []
var quest: Dictionary = {"stage":0,"due":-1,"decision":"","finding":false}
var cases: Array = []
var council: int = 35
var rival: int = 30
var ban_until: int = 0
var permit: bool = false
var last_day: int = -1
var last_debate: int = -1
var last_council: int = -1
var last_rival_peace: int = -1
var feedback: Array[String] = []
var civic_log: Array[String] = []

func setup(owner_game) -> void:
	game = owner_game
	for npc in game.villagers:
		ensure(npc.data)

func ensure(profile: Dictionary) -> void:
	var defaults: Dictionary = {"memories":[],"memory_keys":[],"family_id":int(profile.get("id",0))/2,
		"role":"serbest","dissent_stage":0,"faction":"","influence":0,"promise_due":-1,"promise_kept":false}
	for key in defaults:
		if not profile.has(key):
			profile[key] = defaults[key]

func log_event(message: String) -> void:
	civic_log.append(message)
	if civic_log.size() > 40:
		civic_log.pop_front()
	game._event(message)
	if game.v08_panel != null and game.v08_panel.visible:
		game.v08_panel.notice.text = message

func remember(npc, kind: String, message: String, trust_change: int, key: String, spread: bool = true) -> void:
	if bool(npc.data.get("dead",false)):
		return
	ensure(npc.data)
	var keys: Array = npc.data["memory_keys"]
	if keys.has(key):
		return
	keys.append(key)
	if keys.size() > 100:
		keys.pop_front()
	var memories: Array = npc.data["memories"]
	memories.append({"day":game.day,"kind":kind,"text":message,"trust":trust_change})
	if memories.size() > 12:
		memories.pop_front()
	npc.data["trust"] = clampi(int(npc.data.get("trust",0))+trust_change,0,100)
	if bool(npc.data.get("follower",false)):
		npc.data["loyalty"] = clampi(int(npc.data.get("loyalty",0))+trust_change,0,100)
	if spread:
		for relative in game.villagers:
			ensure(relative.data)
			if relative != npc and relative.data["family_id"] == npc.data["family_id"]:
				remember(relative,kind,"Ailemden %s: %s" % [npc.data["name"],message],int(trust_change/2),key+":family",false)

func choose_doctrine(values: Array) -> void:
	if not game.cult_created:
		game._toast("Önce T menüsünden topluluğunu kur.")
		return
	var chosen: Array[String] = []
	for value in values:
		if not PRINCIPLES.has(str(value)) or chosen.has(str(value)):
			game._toast("Üç farklı öğreti ilkesi seç.")
			return
		chosen.append(str(value))
	if chosen.size() != 3:
		return
	if not doctrine.is_empty():
		game._toast("Öğreti kuruluşta belirlenir; verdiğin ilkeler kalıcıdır.")
		return
	doctrine = chosen
	log_event("Öğreti ilan edildi: " + ", ".join(doctrine))

func action(action_name: String, payload: Dictionary) -> void:
	if game.life!=null and not game.life.activities.completing and action_name in ["council","debate","rival_peace"]:
		game._toast(game.life.activities.start(action_name,payload).reason,6)
		return
	match action_name:
		"doctrine": choose_doctrine(payload.get("values",[]))
		"role", "reconcile", "expel", "aid", "promise":
			var target_id: int = int(payload.get("npc",-1))
			if target_id < 0 or target_id >= game.villagers.size():
				return
			var npc = game.villagers[target_id]
			if bool(npc.data.get("dead",false)):
				return
			if game.life != null and (not game.life.requests.known(npc) or not game.life.requests.nearby(npc)):
				game._toast("Önce tanışmalı ve bu konuşma için kişinin yanına gitmelisin.")
				return
			ensure(npc.data)
			match action_name:
				"role":
					var role: String = str(payload.get("role","serbest"))
					if not bool(npc.data.get("follower",false)) or not ROLES.has(role):
						game._toast("Görev için yaşayan bir mürit seç.")
						return
					if doctrine.has("disiplin") and npc.data["role"] != "serbest" and npc.data["role"] != role:
						remember(npc,"dismissal","Görevim elimden alındı",-4,"dismissal:%d" % game.day)
					npc.data["role"] = role
					log_event("%s görevi: %s" % [npc.data["name"],ROLES[role]])
				"reconcile":
					if int(npc.data["dissent_stage"]) == 0 or not bool(npc.data.get("follower",false)):
						return
					if game.coins < 5:
						game._toast("Uzlaşma sofrası için 5 altın gerekli.")
						return
					game.coins -= 5
					npc.data["dissent_stage"] = 0
					npc.data["doubt"] = maxi(0,int(npc.data["doubt"])-35)
					npc.data["loyalty"] = maxi(55,int(npc.data["loyalty"]))
					npc.data["faction"] = ""
					remember(npc,"peace","İtirazımı dinleyip uzlaştı",6,"peace:%d" % game.day)
					log_event("%s ile uzlaşıldı." % npc.data["name"])
				"expel":
					if not bool(npc.data.get("follower",false)):
						return
					remember(npc,"expelled","Topluluktan kovuldum",-15,"expelled:%d" % game.day)
					npc.data["follower"] = false
					game.omens.record_event("follower_leave",{},game._absolute_minutes(),true)
					npc.data["role"] = "serbest"
					npc.data["faction"] = "Ayrılanlar"
					log_event("%s topluluktan çıkarıldı; ailesi bunu unutmayacak." % npc.data["name"])
				"aid":
					var aid_key: String = "aid:%d" % game.day
					if npc.data["memory_keys"].has(aid_key):
						game._toast("Bu köylüye bugün zaten yardım ettin.")
						return
					if game.coins < 5:
						game._toast("Erzak yardımı için 5 altın gerekli.")
						return
					game.coins -= 5
					npc.data["money"] = int(npc.data["money"])+5
					npc.data["promise_kept"] = true
					remember(npc,"help","Erzak yardımını ulaştırdı",10 if doctrine.has("paylasim") else 6,aid_key)
					council = mini(100,council+2)
					log_event("%s için erzak yardımı yapıldı." % npc.data["name"])
				"promise":
					if int(npc.data["promise_due"]) >= 0:
						game._toast("Bu kişiye verilmiş sözün henüz sonuçlanmadı.")
						return
					npc.data["promise_due"] = game.day+2
					npc.data["promise_kept"] = false
					log_event("%s: İki gün içinde erzak yardımı sözü verdin." % npc.data["name"])
		"quest": quest_action(str(payload.get("choice","")))
		"council":
			if last_council == game.day:
				return
			last_council = game.day
			if game.day < ban_until:
				game._toast("Yaptırım %d. güne kadar sürüyor." % ban_until)
			elif council >= 40:
				permit = true
				log_event("Konsey açık toplantı izni verdi. Katılımda +5 avantaj.")
			else:
				log_event("Konsey izin için en az 40 güven istiyor. Yardım et, kuyu sorununu çöz.")
		"debate":
			if last_debate == game.day:
				game._toast("Bugünkü tartışma tamamlandı.")
				return
			last_debate = game.day
			var won: bool = game.respect + game.influence/3 + (15 if doctrine.has("bilgi") else 0) >= rival
			rival = clampi(rival+(-8 if won else 5),0,100)
			for npc in game.villagers:
				if not bool(npc.data.get("follower",false)) and npc.visible and npc.position.distance_to(game.player.position)<=220:
					remember(npc,"debate","Rakip vaizle tartışması %s." % ("ikna ediciydi" if won else "zayıf kaldı"),3 if won else -2,"debate:%d" % game.day,false)
			log_event("Rakip inançla tartışma: " + ("kanıtların destek buldu." if won else "rakip daha ikna edici bulundu."))
		"rival_peace":
			if last_rival_peace == game.day:
				return
			last_rival_peace = game.day
			council = mini(100,council+3)
			rival = maxi(0,rival-3)
			for npc in game.villagers:
				if npc.visible and npc.position.distance_to(game.player.position)<=220: npc.data["anger"] = maxi(0,int(npc.data.get("anger",0))-5)
			log_event("Rakip inançla ortak barış bildirisi: köyde gerilim azaldı.")

func sermon_bonus(npc, tags: Dictionary, repeated: bool) -> int:
	var bonus: int = 0
	if doctrine.has("bilgi") and int(tags.get("bilgi",0)) > 0:
		bonus += 2
	if doctrine.has("gizem") and int(tags.get("gizem",0)) > 0:
		bonus += 2 if npc.data.get("trait","") != "şüpheci" else -2
	if doctrine.has("baris") and int(tags.get("korku",0)) > 0:
		bonus -= 4
	if int(npc.data.get("promise_due",-1)) >= 0 and not bool(npc.data.get("promise_kept",false)):
		bonus -= 2
	if repeated:
		bonus -= 3
	return bonus

func daily(today: int) -> void:
	if today <= last_day:
		return
	last_day = today
	for npc in game.villagers:
		ensure(npc.data)
		if bool(npc.data.get("dead",false)):
			continue
		var due: int = int(npc.data["promise_due"])
		if due >= 0 and today >= due:
			var kept: bool = bool(npc.data["promise_kept"])
			remember(npc,"promise","Yardım sözünü tuttu" if kept else "Yardım sözünü tutmadı",6 if kept else (-12 if doctrine.has("paylasim") else -8),"promise:%d" % due)
			npc.data["promise_due"] = -1
			log_event("%s: yardım sözü %s." % [npc.data["name"],"tutuldu" if kept else "boşa çıktı"])
		if not bool(npc.data.get("follower",false)):
			if rival >= 60:
				npc.data["interest"] = maxi(0,int(npc.data["interest"])-1)
			continue
		var restless: bool = int(npc.data.get("doubt",0)) >= 65 or int(npc.data.get("loyalty",0)) < 30
		if restless:
			npc.data["dissent_stage"] = mini(3,int(npc.data["dissent_stage"])+1)
			var stage: int = int(npc.data["dissent_stage"])
			if stage == 1:
				log_event("İTİRAZ: %s öğretiyi sorguluyor. Uzlaşmak için zamanın var." % npc.data["name"])
			elif stage == 2:
				npc.data["faction"] = "%s'in yorumu" % npc.data["name"]
				log_event("HİZİP: %s taraftar topluyor; yarın ayrılabilir." % npc.data["name"])
				for ally in game.villagers:
					if ally != npc and bool(ally.data.get("follower",false)) and ally.data.get("belief_stance") == npc.data.get("belief_stance"):
						ally.data["doubt"] = mini(100,int(ally.data["doubt"])+5)
						ally.data["faction"] = npc.data["faction"]
			else:
				npc.data["follower"] = false
				game.omens.record_event("follower_leave",{},game._absolute_minutes(),false)
				npc.data["role"] = "serbest"
				rival = mini(100,rival+5)
				log_event("AYRILIK: %s kendi yoluna gitti." % npc.data["name"])
			continue
		if int(npc.data["dissent_stage"]) > 0:
			npc.data["dissent_stage"] = 0
			npc.data["faction"] = ""
		match str(npc.data["role"]):
			"vaiz":
				game.influence += 2
				npc.data["influence"] = mini(100,int(npc.data["influence"])+3)
				if int(npc.data["influence"]) >= 30:
					npc.data["doubt"] = mini(100,int(npc.data["doubt"])+2)
			"katip":
				if not game.books.is_empty() and game.coins >= 1:
					game.coins -= 1
					game.books[0]["copies"] = int(game.books[0]["copies"])+1
			"erzak":
				game.wood += 1
				game.stone += 1
		if doctrine.has("disiplin") and npc.data["role"] != "serbest":
			npc.data["loyalty"] = mini(100,int(npc.data["loyalty"])+1)
	if int(quest["due"]) >= 0 and today >= int(quest["due"]):
		if int(quest["stage"]) == 0:
			quest["stage"] = 1
			quest["finding"] = true
			quest["due"] = -1
			log_event("KUYU: Mor ışığın altında eski bir mineral ve kırık su kanalı bulundu. Bulguyu açıkla.")
		elif int(quest["stage"]) == 3:
			quest["stage"] = 4
			quest["due"] = -1
			var repaired: bool = quest["decision"] == "repair"
			var gain: int = (10 if doctrine.has("doga") else 7) if repaired else -7
			council = clampi(council+gain,0,100)
			game.respect = clampi(game.respect+gain,0,100)
			for resident in game.villagers:
				remember(resident,"well","Kuyu onarıldı, temiz su geldi" if repaired else "Kuyu ihmal edildi; su kesildi",gain,"well:result",false)
			log_event("KUYU SONUCU: " + ("Temiz su geri geldi. Konsey ve köylüler memnun." if repaired else "Su kesildi. Köylüler yardım bekliyor."))
	for report in cases:
		if bool(report.get("resolved",false)) or today <= int(report["day"]):
			continue
		report["resolved"] = true
		var accused: int = int(report["accused"])
		var fine: int = 20 if bool(report["fatal"]) else 5
		if accused == -2:
			game.coins = maxi(0,game.coins-fine)
			council = maxi(0,council-10)
			ban_until = maxi(ban_until,today+2)
			permit = false
			log_event("KONSEY: Tanıklarla doğrulanan şiddet için %d altın ceza; %d. güne kadar vaaz yasağı." % [fine,ban_until])
		elif accused >= 0 and accused < game.villagers.size():
			var offender = game.villagers[accused]
			offender.data["money"] = maxi(0,int(offender.data["money"])-fine)
			game.conflict.disengage(offender)
			offender.data["anger"] = maxi(0,int(offender.data["anger"])-25)
			log_event("KONSEY: %s için %d altın ceza ve kavganın durdurulması." % [offender.data["name"],fine])
	rival = clampi(rival+(1 if game.fear > 40 else 0),0,100)
	game._update_follower_list()
	game._v07_apply_outfit()

func quest_action(choice: String) -> void:
	match int(quest["stage"]):
		0:
			if choice == "investigate" and int(quest["due"]) < 0:
				quest["due"] = game.day+1
				log_event("KUYU: Araştırma başladı. Bulgular yarın gelecek.")
		1:
			if choice not in ["evidence","omen"]:
				return
			quest["stage"] = 2
			var honest: bool = choice == "evidence"
			council = clampi(council+(5 if honest else -5),0,100)
			for npc in game.villagers:
				remember(npc,"well","Kuyunun bulgularını paylaştı" if honest else "Mineral ışığını ilahi işaret diye sundu",4 if honest else (-6 if doctrine.has("bilgi") else -2),"well:explain",false)
			log_event("KUYU: " + ("Bulgular açıklandı. Kanalı onarmak gerekiyor." if honest else "İşaret iddiası kuşku doğurdu. Kanal hâlâ kırık."))
		2:
			if choice not in ["repair","ignore"]:
				return
			if choice == "repair":
				if game.wood < 3 or game.stone < 2:
					game._toast("Onarım için 3 odun ve 2 taş gerekli.")
					return
				game.wood -= 3
				game.stone -= 2
			quest["decision"] = choice
			quest["stage"] = 3
			quest["due"] = game.day+1
			log_event("KUYU: Kararın sonucu yarın belli olacak.")

func report_crime(victim, accused: int, fatal: bool) -> void:
	var witnesses: Array[int] = []
	for npc in game.villagers:
		if npc == victim or int(npc.data["id"]) == accused or not npc.visible or bool(npc.data.get("dead",false)):
			continue
		if npc.position.distance_to(victim.position) <= 160:
			witnesses.append(int(npc.data["id"]))
			npc.say("Konseye haber verin!",3.0)
	if witnesses.is_empty():
		return
	for report in cases:
		if int(report["day"]) == game.day and int(report["accused"]) == accused and int(report["victim"]) == int(victim.data["id"]):
			report["fatal"] = bool(report["fatal"]) or fatal
			return
	cases.append({"day":game.day,"accused":accused,"victim":int(victim.data["id"]),"fatal":fatal,"witnesses":witnesses,"resolved":false})
	if cases.size() > 60:
		cases.pop_front()
	log_event("SORUŞTURMA: %s olayını %d tanık bildirdi. Konsey yarın karar verecek." % [victim.data["name"],witnesses.size()])

func snapshot() -> Dictionary:
	return {"doctrine":doctrine.duplicate(),"quest":quest.duplicate(true),"cases":cases.duplicate(true),"council":council,"rival":rival,
		"ban_until":ban_until,"permit":permit,"last_day":last_day,"last_debate":last_debate,"last_council":last_council,
		"last_rival_peace":last_rival_peace,"feedback":feedback.duplicate(),"log":civic_log.duplicate()}

func restore(data: Dictionary) -> void:
	doctrine.clear()
	for principle in data.get("doctrine",[]):
		if PRINCIPLES.has(str(principle)) and not doctrine.has(str(principle)) and doctrine.size() < 3:
			doctrine.append(str(principle))
	quest = {"stage":0,"due":-1,"decision":"","finding":false}
	quest.merge(data.get("quest",{}),true)
	cases = data.get("cases",[]).duplicate(true)
	council = clampi(int(data.get("council",35)),0,100)
	rival = clampi(int(data.get("rival",30)),0,100)
	ban_until = int(data.get("ban_until",0))
	permit = bool(data.get("permit",false))
	last_day = int(data.get("last_day",game.day))
	last_debate = int(data.get("last_debate",-1))
	last_council = int(data.get("last_council",-1))
	last_rival_peace = int(data.get("last_rival_peace",-1))
	feedback.assign(data.get("feedback",[]))
	civic_log.assign(data.get("log",[]))
	for npc in game.villagers:
		ensure(npc.data)
