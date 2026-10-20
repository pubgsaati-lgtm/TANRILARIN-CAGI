extends "res://scripts/life/LifeService.gd"

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("relationship"): root.relationship = {"partner_uid":""}
	return root.relationship

func propose(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or int(person.data.get("age",26))<18: return result(false,"Yalnız yakındaki yetişkinlerle bu konuşma yapılabilir.")
	var profile: Dictionary = person.data
	if not data().partner_uid.is_empty() or not str(profile.get("partner_uid","")).is_empty(): return result(false,"Mevcut bir ilişki varken yeni teklif yapılamaz.")
	if float(profile.get("romance_retry_at",0))>state.now(): return result(false,"Kararıma saygı göster; şu an yeniden konuşmak istemiyorum.")
	if not profile.has("romance_interest"): profile.romance_interest = abs(str(profile.uid).hash())%3==0
	if not profile.romance_interest or int(profile.get("trust",0))<75 or int(profile.get("hostility",0))>10 or int(profile.get("fear",0))>20:
		profile.romance_retry_at = state.now()+7*1440
		person.say("Sana bu şekilde yakın hissetmiyorum.",4)
		return result(false,"Teklif reddedildi. Güven veya müritlik romantik kabul anlamına gelmez.")
	profile.partner_uid = "player"
	data().partner_uid = str(profile.uid)
	person.say("Ben de seni daha yakından tanımak istiyorum.",4)
	return result(true,"Karşılıklı bir ilişkiye başladınız. Mülkiyet ve müritlik değişmedi.")

func separate() -> Dictionary:
	var uid: String = data().partner_uid
	if uid.is_empty(): return result(false,"Aktif ilişkin yok.")
	var partner: Dictionary = life.operations.profile(uid)
	if partner.get("partner_uid","")=="player": partner.erase("partner_uid")
	data().partner_uid = ""
	return result(true,"İlişki sona erdi; ev, para ve üyelik hakları değişmedi.")

func advance() -> void:
	var uid: String = data().partner_uid
	if uid.is_empty(): return
	var partner: Dictionary = life.operations.profile(uid)
	if partner.is_empty(): return
	if partner.get("dead",false) or int(partner.get("age",26))<18 or partner.get("partner_uid","")!="player" or int(partner.get("trust",0))<30 or int(partner.get("hostility",0))>=50:
		separate()
		game._event("İlişkiniz sona erdi.")
