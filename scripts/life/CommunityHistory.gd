extends "res://scripts/life/LifeService.gd"
const KINDS := ["event","belief","leadership","milestone","book","construction"]
func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("history"): root.history = {"entries":[],"keys":{}}
	return root.history
func record(key: String, title: String, detail: String, kind: String="event") -> bool:
	if key.is_empty() or key.length()>300 or kind not in KINDS or data().keys.has(key) or data().keys.size()>=4096: return false
	data().keys[key]=true
	data().entries.append({"key":key,"at":int(state.now()),"title":title.left(120),"detail":detail.left(1200),"kind":kind})
	return true
func observe() -> void:
	if game.cult_created: record("foundation","Topluluk kayda geçti","Topluluğun varlığı tarihçeye ilk kez işlendi.","milestone")
	for region in ["karakuyu","sile"]:
		for person in life.regions.people(region):
			if person.get("follower",false) and not person.get("dead",false):
				record("first-follower","İlk kaydedilen mürit",str(person.name)+" topluluğun bir üyesi olarak ilk kez tarihçeye işlendi.","milestone")
	for key in life.community.data().get("groups",{}):
		var group: Dictionary=life.community.data().groups[key]
		record("split:"+str(key),"Toplulukta ayrılık",str(group.name)+" ayrı bir yol izlemeye başladı.","belief")
	for key in state.data.properties:
		var property: Dictionary=state.data.properties[key]
		if -1 in property.get("owners",[]) and property.get("built",false) and property.get("building_kind","") in ["mescit","dergah","tekke"]:
			record("temple:"+str(key),"İbadethane",str(property.get("name","İbadethane"))+" topluluğun mekânları arasına katıldı.","milestone")
static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.size()!=2 or not value.get("entries") is Array or not value.get("keys") is Dictionary: return false
	if value.entries.size()>4096 or value.keys.size()!=value.entries.size(): return false
	var seen: Dictionary={}
	for entry in value.entries:
		if not entry is Dictionary or entry.size()!=5: return false
		if not entry.get("key") is String or entry.key.is_empty() or entry.key.length()>300 or seen.has(entry.key) or value.keys.get(entry.key)!=true: return false
		if not preload("res://scripts/life/LivingSchema.gd").integer(entry.get("at"),0): return false
		if not entry.get("title") is String or entry.title.length()>120 or not entry.get("detail") is String or entry.detail.length()>1200 or entry.get("kind") not in KINDS: return false
		seen[entry.key]=true
	return true
static func render(panel) -> void:
	panel.text(panel.body,"TOPLULUĞUN TARİHÇESİ")
	panel.text(panel.body,"Kuruluşlar, ayrılıklar, verilen sözler ve liderler: topluluğunun hatırlanan geçmişi.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var entries: Array=panel.life.history.data().entries.duplicate()
	entries.reverse()
	if entries.is_empty(): panel.text(panel.body,"Henüz kayda geçen olay yok.")
	var offset: int=clampi(int(panel.context.get("history_offset",0)),0,maxi(0,entries.size()-1))
	var controls:=HBoxContainer.new()
	panel.body.add_child(controls)
	panel.button(controls,"Daha yeni",func(): panel.context.history_offset=maxi(0,offset-20); panel.render()).disabled=offset==0
	panel.button(controls,"Daha eski",func(): panel.context.history_offset=offset+20; panel.render()).disabled=offset+20>=entries.size()
	for entry in entries.slice(offset,offset+20):
		panel.text(panel.body,"Gün %d · %02d:%02d · %s" % [int(entry.at/1440)+1,int(entry.at/60)%24,int(entry.at)%60,entry.title])
		panel.text(panel.body,entry.detail).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		panel.body.add_child(HSeparator.new())
