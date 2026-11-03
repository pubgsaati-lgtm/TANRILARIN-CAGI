extends "res://scripts/life/LifeService.gd"
func data() -> Array: return life.continuity.data().letters
func enqueue(profile: Dictionary, message: String) -> Dictionary:
	var uid: String=profile.get("uid","")
	if uid.is_empty() or profile.get("dead",false): return result(false,"Gönderen uygun değil.")
	for letter in data():
		if letter.uid==uid and letter.text==message: return result(false,"Bu haber zaten yolda veya teslim edildi.")
	if data().size()>=48: data().pop_front()
	data().append({"uid":uid,"name":str(profile.name),"text":message.left(400),"due":state.now()+180,"delivered":false})
	return result(true,"Haberci yola çıktı.")
func delivered() -> Array:
	return data().filter(func(letter): return letter.delivered)
func advance(to: float) -> void:
	for letter in data():
		if not letter.delivered and float(letter.due)<=to:
			letter.delivered=true
			life.history.record("letter:"+letter.uid+":"+str(letter.due),"Mektup geldi",letter.name+": "+letter.text,"community")
	var root: Dictionary=life.continuity.data()
	if to<float(root.last_letter)+1440: return
	root.last_letter=to
	for job in life.conversation_care.promises():
		if job.status!="pending" or float(job.due)<=to or float(job.due)-to>360: continue
		var profile: Dictionary=life.operations.profile(str(job.uid))
		if not profile.is_empty() and enqueue(profile,"Söz verdiğin yardımın kalanını bekliyorum. Hatırlatma: "+str({"food":"erzak","health":"bakım","money":"para"}.get(job.kind,"ihtiyaç"))+" yardımı").ok: return
	for region in ["karakuyu","sile"]:
		if region==state.data.region_id: continue
		for profile in life.regions.people(region):
			if not state.data.known_people.get(str(profile.get("uid","")),false) or profile.get("dead",false): continue
			if float(profile.get("life_hunger",0))>=60:
				if enqueue(profile,"Erzağım azaldı. Köyümüze yolun düşerse yardımını konuşabilir miyiz?").ok: return
			elif int(profile.get("trust",0))>=70:
				if enqueue(profile,"Yolun köyümüze düşerse selam ver; yeniden sohbet etmek isterim.").ok: return
func show_letters() -> void:
	life.close()
	life.quick.clear("Gelen mektuplar")
	var lines: Array[String]=[]
	for letter in delivered(): lines.append("Gün %d · %s: %s" % [int(float(letter.due)/1440)+1,letter.name,letter.text])
	life.quick.feedback.text="Henüz mektup gelmedi." if lines.is_empty() else "\n\n".join(lines)
	life.quick.button("Kapat",life.quick.hide)
