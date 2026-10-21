extends RefCounted
static func render(panel) -> void:
	var leadership=panel.life.leadership
	var body=panel.body
	var access: Dictionary = panel.life.career.capability("leadership")
	if not access.ok:
		panel.text(body,"KİLİTLİ · "+str(access.reason)).add_theme_color_override("font_color",Color("e6b58a"))
	panel.text(body,"LİDERLİK • YETENEKLER • HALEFLİK").add_theme_font_size_override("font_size",22)
	panel.text(body,"Oynadığın kişi: "+str(leadership.data().name)+" · Kuşak "+str(int(leadership.data().generation)+1))
	panel.text(body,"Deneyim: %d • Bu kuşağın gerçek olayları: %d/8" % [leadership.data().xp,leadership.data().earned])
	panel.text(body,"Tamamlanan vaaz, yardım, toplantı ve inşa deneyim kazandırır. Aynı olay yalnız bir kez sayılır. Her dal 3 deneyimdir.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var captions := {"hitabet":"Soruyu tanıklar önünde açıkla · 15 güç", "diplomacy":"Köylü kavgasına aracılık et · 2 altın", "management":"Bağışçıdan ihtiyaç sahibine dayanışma · 10 güç", "wisdom":"Söylentiyi asıl tanıkla doğrula · 10 güç", "organization":"Yarın ortak meclise topluca davet et · 2 altın", "planning":"Müritle ekmek yardımı gönder · 1 ekmek"}
	var picker:=OptionButton.new()
	var ids: Array=[]
	for person in panel.life.game.villagers:
		if leadership.known(person) and not person.data.get("dead",false) and not leadership.represented(person.data):
			picker.add_item(str(person.data.name)); ids.append(int(person.data.id))
	if ids.is_empty():
		picker.add_item("Önce bir köylüyle tanış")
		picker.disabled=true
	picker.tooltip_text="Yetenek eylemi için görüşeceğin kişiyi seç."
	body.add_child(picker)
	for branch in leadership.SCHEMA.BRANCHES:
		var row:=HFlowContainer.new(); body.add_child(row)
		row.add_theme_constant_override("h_separation",16)
		panel.text(row,str(leadership.SCHEMA.BRANCHES[branch])).custom_minimum_size.x=150
		if leadership.data().abilities.has(branch):
			var action_button = panel.button(row,str(captions[branch]),func(): panel.perform(func(): return leadership.action(branch,int(ids[picker.selected]) if picker.selected>=0 and picker.selected<ids.size() else -1)))
			action_button.disabled = not access.ok
		else:
			var unlock_button = panel.button(row,"Aç · 3 deneyim",func(): panel.perform(func(): return leadership.unlock(branch)))
			unlock_button.disabled = not access.ok or int(leadership.data().xp)<3
	for order in leadership.data().orders.values():
		var actor: Dictionary=panel.life.operations.profile(str(order.actor))
		var target: Dictionary=panel.life.operations.profile(str(order.target))
		var actor_name: String = str(actor.get("name","Ayrılan köylü")) if panel.life.state.data.known_people.get(str(order.actor),false) else "Tanışılmamış kişi"
		var target_name: String = str(target.get("name","Ayrılan köylü")) if panel.life.state.data.known_people.get(str(order.target),false) else "Tanışılmamış kişi"
		panel.text(body,"Kurye: "+actor_name+" → "+target_name+" · "+str({"pending":"Yolda","delivered":"Teslim edildi","failed":"Teslim edilemedi"}.get(order.status,order.status))).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(HSeparator.new())
	panel.text(body,"Meclis liderliği ve halef mücadelesi")
	panel.text(body,"Halef: görevli yetişkin mürit; güven ve sadakat 60+. Yüz yüze belirlenir. Destek = güven + sadakat + görev nüfuzu. Daha güçlü rakip varken devir olmaz.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for person in leadership.candidates():
		if not leadership.known(person): continue
		var row:=HFlowContainer.new(); body.add_child(row)
		panel.text(row,str(person.data.name)+" · Destek "+str(leadership.support(person))+(" · HALEF" if str(person.data.uid)==leadership.data().heir else " · Rakip aday"))
		var heir_button = panel.button(row,"Yüz yüze halef göster",func(): panel.perform(func(): return leadership.nominate(int(person.data.id))))
		heir_button.disabled = not access.ok or not leadership.nearby(person)
	panel.text(body,str(leadership.eligibility().reason)).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.text(body,"Devirde seçtiğin halef yeni oynanabilir lider olur. Köylü kimliği ve dünyadaki geçmişi korunur. Eski karakter ölür veya emekli olur; yetenekler sıfırlanır. Aynı halef tekrar kullanılamaz; sonraki kuşak için 7 gün ve 8 yeni olay gerekir.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var retire_button = panel.button(body,"Gönüllü emeklilik ve halef olarak devam",func(): panel.perform(func(): return leadership.retire()))
	retire_button.disabled = not access.ok or not leadership.eligibility().ok
	for previous in leadership.data().past:
		panel.text(body,str(previous.name)+(" · Hayatını kaybetti" if previous.fate=="dead" else " · Emekli"))
