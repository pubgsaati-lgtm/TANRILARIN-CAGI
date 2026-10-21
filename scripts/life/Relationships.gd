extends "res://scripts/life/LifeService.gd"

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("relationship"): root.relationship = {"partner_uid":""}
	return root.relationship

func player_uid() -> String:
	var identity: String=str(life.leadership.data().represented_by_player)
	return "player" if identity.is_empty() else identity

func change_protagonist(previous_uid: String, successor: Dictionary, died: bool) -> void:
	var previous_partner: Dictionary=life.operations.profile(str(data().partner_uid))
	if not previous_partner.is_empty() and previous_partner.get("partner_uid","") in ["player",previous_uid]:
		if not died and not previous_uid.is_empty(): previous_partner.partner_uid=previous_uid
		else: previous_partner.erase("partner_uid")
	data().partner_uid=""
	var next_partner: Dictionary=life.operations.profile(str(successor.get("partner_uid","")))
	if not next_partner.is_empty() and not next_partner.get("dead",false) and str(next_partner.get("uid",""))!=str(successor.uid) and next_partner.get("partner_uid","")==successor.uid:
		data().partner_uid=str(next_partner.uid)

func propose(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if not nearby(person) or busy() or int(person.data.get("age",26))<18: return result(false,"Yalnız yakındaki yetişkinlerle bu konuşma yapılabilir.")
	if not known(person): return life.personality.refuse(person,"romance","Birbirimizi tanımıyoruz. Önce tanışalım; bu kadar kişisel bir teklif için çok erken.")
	var profile: Dictionary = person.data
	if not data().partner_uid.is_empty() or not str(profile.get("partner_uid","")).is_empty(): return result(false,"Mevcut bir ilişki varken yeni teklif yapılamaz.")
	if float(profile.get("romance_retry_at",0))>state.now(): return life.personality.refuse(person,"romance","Kararıma saygı göster; şu an yeniden konuşmak istemiyorum.")
	if person.move_mode=="work" or (life.daily.phase(profile,game.minute)=="sleep" and int(profile.get("trust",0))<85):
		return life.personality.refuse(person,"romance","Bunu aceleye getirmek istemiyorum. İşim ve dinlenmem bittikten sonra konuşalım.")
	if not profile.has("romance_interest"): profile.romance_interest = abs(str(profile.uid).hash())%3==0
	if not profile.romance_interest or int(profile.get("trust",0))<75 or int(profile.get("hostility",0))>10 or int(profile.get("fear",0))>20:
		profile.romance_retry_at = state.now()+7*1440
		return life.personality.refuse(person,"romance","Sana bu şekilde yakın hissetmiyorum." if int(profile.get("trust",0))>=50 else "Seni yeterince tanımıyorum; böyle bir yakınlık istemiyorum.")
	profile.partner_uid = player_uid()
	var protagonist: Dictionary=life.operations.profile(player_uid())
	if not protagonist.is_empty(): protagonist.partner_uid=str(profile.uid)
	data().partner_uid = str(profile.uid)
	person.say("Ben de seni daha yakından tanımak istiyorum.",4)
	return result(true,"Karşılıklı bir ilişkiye başladınız. Mülkiyet ve müritlik değişmedi.")

func separate() -> Dictionary:
	var uid: String = data().partner_uid
	if uid.is_empty(): return result(false,"Aktif ilişkin yok.")
	var partner: Dictionary = life.operations.profile(uid)
	if partner.get("partner_uid","") in ["player",player_uid()]: partner.erase("partner_uid")
	var protagonist: Dictionary=life.operations.profile(player_uid())
	if protagonist.get("partner_uid","")==uid: protagonist.erase("partner_uid")
	data().partner_uid = ""
	return result(true,"İlişki sona erdi; ev, para ve üyelik hakları değişmedi.")

func advance() -> void:
	var uid: String = data().partner_uid
	if uid.is_empty(): return
	var partner: Dictionary = life.operations.profile(uid)
	if partner.is_empty(): return
	if partner.get("dead",false) or int(partner.get("age",26))<18 or partner.get("partner_uid","") not in ["player",player_uid()] or str(partner.get("uid",""))==player_uid() or int(partner.get("trust",0))<30 or int(partner.get("hostility",0))>=50:
		separate()
		game._event("İlişkiniz sona erdi.")
