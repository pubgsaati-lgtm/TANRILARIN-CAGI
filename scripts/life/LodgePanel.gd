extends ScrollContainer
var life
var info: Label
var worker: OptionButton
var offers: VBoxContainer
var notice: Label
var signature := ""
func _ready() -> void:
	name="Dergâh"
	horizontal_scroll_mode=SCROLL_MODE_DISABLED
	var box=VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_child(box)
	info=Label.new()
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	offers=VBoxContainer.new()
	box.add_child(offers)
	worker=OptionButton.new()
	box.add_child(worker)
	for kind in ["bread","water","tea","soup","clean","fuel"]:
		var captions={"bread":"Ekmek dağıt · kişi başı 1 ekmek","water":"Su dağıt · kişi başı 1 su","tea":"Çay hazırla · kişi başı su + ot","soup":"Çorba hazırla · kişi başı su + et","clean":"Odayı temizle","fuel":"Şömineye odun taşı · 1 odun"}
		var key: String=kind
		var button=Button.new()
		button.text=captions[kind]
		preload("res://scripts/V08Skin.gd").button(button)
		button.custom_minimum_size.y=38
		button.pressed.connect(func():
			if worker.selected<0: notice.text="Burada bulunan bir mürit gerekli."; return
			notice.text=life.lodge.assign_job(worker.get_selected_id(),key).reason
			refresh())
		box.add_child(button)
	var cancel=Button.new()
	cancel.text="Dergâh görevini iptal et"
	preload("res://scripts/V08Skin.gd").button(cancel)
	cancel.custom_minimum_size.y=38
	cancel.pressed.connect(func(): life.lodge.cancel_job(); refresh())
	box.add_child(cancel)
	notice=Label.new()
	notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(notice)
func refresh() -> void:
	if info==null: return
	if not life.lodge.is_lodge(): info.text="Bu bölüm dergâhta kullanılır."; worker.disabled=true; return
	worker.disabled=false
	var data: Dictionary=life.lodge.room()
	var job_text := "Boşta"
	if not data.job.is_empty():
		var person=life.requests.npc(int(data.job.npc))
		var stages: Array=data.job.get("stages",[])
		var phase: String=str(stages[int(data.job.get("stage",0))].type) if not stages.is_empty() else "work"
		job_text="Görevli: "+(str(person.data.name) if person!=null else "ayrıldı")+" · "+{"pickup":"Malzemeyi alıyor","work":"Hazırlıyor","serve":"Misafire ikram götürüyor","collect":"Boşları topluyor","return":"Tepsiyi yerine götürüyor"}.get(phase,"Çalışıyor")
	info.text="Normal hızda: 20 saniye = 1 oyun dakikası.\nKir: %d/100 · Sıcak ikram yakıtı: %d\n%s" % [int(data.dirt),int(data.fuel),job_text]
	var members: Array=life.lodge.workers()
	var new_signature=JSON.stringify([members,life.lodge.private_offers,life.conversation.data().topic,life.conversation.data().book,life.conversation.audience(),life.library.data().copies])
	if signature==new_signature: return
	signature=new_signature
	var previous=worker.get_selected_id() if worker.item_count>0 else -1
	worker.clear()
	for id in members:
		worker.add_item(str(life.requests.npc(id).data.name),id)
		if id==previous: worker.select(worker.item_count-1)
	for child in offers.get_children(): offers.remove_child(child); child.queue_free()
	for id in life.lodge.private_offers:
		var identifier: int=id
		var button=Button.new()
		preload("res://scripts/V08Skin.gd").button(button)
		button.custom_minimum_size.y=38
		var person=life.requests.npc(id)
		button.text=(str(person.data.name) if life.requests.known(person) else "Bir ziyaretçi")+" · Özel görüş"
		button.pressed.connect(func():
			notice.text=life.lodge.accept_private(identifier).reason
			life.conversation_panel.open_chat()
			life.conversation_panel.tabs.current_tab=0
			life.conversation_panel.refresh())
		offers.add_child(button)

	if life.conversation.data().topic=="own":
		for id in life.conversation.audience():
			var person=life.requests.npc(id)
			if person==null or int(person.data.get("interest",0))<50: continue
			var identifier: int=id
			var share=Button.new()
			share.text=(str(person.data.name) if life.requests.known(person) else "Bir ziyaretçi")+" · Kitabımı raftan ödünç ver"
			preload("res://scripts/V08Skin.gd").button(share)
			share.pressed.connect(func(): notice.text=life.lodge.books.offer(identifier).reason; refresh())
			offers.add_child(share)
	for copy in life.library.data().copies.values():
		var loan: Dictionary=copy.get("loan",{})
		if loan.is_empty() or loan.venue!=life.home_id: continue
		var label=Label.new()
		label.text=str(copy.title)+" · "+{"pickup":"Raftan alınıyor","held":"Ödünçte; bir gün sonra sonraki ziyaretinde iade","return":"Kitaplığa iade ediliyor"}.get(str(loan.phase),"")
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		offers.add_child(label)
