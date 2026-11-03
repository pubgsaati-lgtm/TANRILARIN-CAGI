extends "res://scripts/life/LifeService.gd"
const NAMES := {"":"Görevsiz","tailor":"Terzi","cook":"Aşçı","messenger":"Haberci","host":"Toplantı sorumlusu","spokesperson":"Sözcü","steward":"Erzak sorumlusu","teacher":"Öğretici"}
func evaluate(profile: Dictionary, role: String) -> Dictionary:
	if not NAMES.has(role): return result(false,"Bu sorumluluğu tanımıyorum.")
	if role.is_empty(): return result(true,"Sorumluluğu bıraktı.")
	if profile.get("dead",false) or not profile.get("follower",false): return result(false,"Bu sorumluluk gönüllü bir topluluk üyesine verilebilir.")
	if int(profile.get("age",26))<18: return result(false,"Bu sorumluluk için yetişkin birini seç.")
	if int(profile.get("life_hunger",0))>=75: return result(false,"Önce karnımı doyurmam gerekiyor; şimdi sorumluluk alamam.")
	for status in profile.get("life_statuses",{}).values():
		if int(status.get("severity",0))>=40: return result(false,"Sağlığım elvermiyor; iyileşince konuşalım.")
	if int(profile.get("trust",0))<30 or int(profile.get("loyalty",0))<20: return result(false,"Sana henüz bu sorumluluğu üstlenecek kadar güvenmiyorum.")
	if role=="teacher" and int(profile.get("education",{}).get("faith",0))<10: return result(false,"Öğretecek kadar bilgim yok; önce ders almam gerek.")
	if role=="messenger":
		var household: String = str(profile.get("household_id",""))
		if not household.is_empty():
			var adults := 0
			var dependents := 0
			for member in life.regions.people(state.data.region_id):
				if member.get("dead",false) or member.get("household_id","")!=household: continue
				if int(member.get("age",26))<18: dependents+=1
				else: adults+=1
			if dependents>0 and adults<=1: return result(false,"Evde çocuklarla ilgilenecek başka yetişkin yok; yol görevini üstlenemem.")
	return result(true,NAMES[role]+" sorumluluğunu kabul etti.")
