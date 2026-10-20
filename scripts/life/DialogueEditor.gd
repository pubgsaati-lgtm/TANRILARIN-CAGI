extends RefCounted
var profiles: Array = []
const CONDITIONS := ["Her zaman","Baş başa","Tanıkların yanında","İş başında","Önceki yardım","Tutulmayan söz","Bildiği bir olay","İbadethanede","Dergâhta"]
const ACTION_LABELS := ["Dinle · mevcut güven kuralları","İnancı konuş · mevcut ilişki kuralları","Bağlılık iste · baskı sonucu","Konuşmayı kapat"]
var director
var selector: OptionButton
var npc_field: OptionButton
var condition_field: OptionButton
var line_field: TextEdit
var reply_texts: Array[LineEdit] = []
var reply_actions: Array[OptionButton] = []
var body: VBoxContainer
var selected_rule := -1
var preview_label: Label
func setup(service) -> void:
	director = service
	var quick = director.life.quick
	quick.clear("Diyalog atölyesi")
	quick.position = Vector2(335,35)
	quick.feedback.text = "Çevrimdışı koşullu diyaloglar · Yapay zekâ modeli kullanılmaz.\nÖnizleme güven, para veya eşyaları değiştirmez."
	quick.custom_minimum_size.y = 650
	quick.size.y = 650
	quick.scroller.custom_minimum_size.y = 630
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick.content.add_child(body)
	label("Kayıtlı konuşmalar")
	selector = OptionButton.new()
	body.add_child(selector)
	selector.item_selected.connect(load_rule)
	label("Konuşan kişi")
	npc_field = OptionButton.new()
	profiles = director.roster()
	for profile in profiles: npc_field.add_item(director.roster_caption(profile))
	body.add_child(npc_field)
	label("Bu söz ne zaman söylensin?")
	condition_field = OptionButton.new()
	for caption in CONDITIONS: condition_field.add_item(caption)
	body.add_child(condition_field)
	label("Karakterin sözü · 600 karakter · {name}, {job}, {memory} gerçek kayıtlardan doldurulur")
	line_field = TextEdit.new()
	line_field.custom_minimum_size = Vector2(570,90)
	line_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	body.add_child(line_field)
	label("Oyuncunun yanıtları · Kullanılmayacak satırları boş bırak")
	for index in range(4):
		var text := LineEdit.new()
		text.placeholder_text = "Yanıt %d" % (index+1)
		text.max_length = 100
		body.add_child(text)
		reply_texts.append(text)
		var action := OptionButton.new()
		for caption in ACTION_LABELS: action.add_item(caption)
		body.add_child(action)
		reply_actions.append(action)
	label("Yalnız seçilen oyun eylemi uygulanır. Yazılan metin ödül veya eşya yaratmaz.")
	preview_label = Label.new()
	preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(preview_label)
	quick.button("Önizle · sonuç uygulama",preview)
	quick.button("Konuşmayı kaydet",save_rule)
	quick.button("Seçili konuşmayı sil",delete_rule)
	quick.button("Kapat",quick.hide)
	refresh_list()
	load_rule(0)
func label(text: String) -> void:
	var control := Label.new()
	control.text = text
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(control)
func refresh_list() -> void:
	selector.clear()
	selector.add_item("+ Yeni konuşma")
	var names := {}
	for profile in profiles: names[str(profile.uid)] = director.roster_caption(profile)
	for rule in director.data().rules:
		selector.add_item(str(names.get(director.SCHEMA.target_uid(rule),"Kişi"))+" · "+str(rule.line).left(45))
func load_rule(index: int) -> void:
	selected_rule = index-1
	var rule: Dictionary = {"npc":1,"condition":"private","line":"Baş başa konuşmak iyi geliyor.","replies":[{"text":"Seni dinliyorum.","action":"listen"},{"text":"Görüşürüz.","action":"close"}]}
	if selected_rule>=0 and selected_rule<director.data().rules.size(): rule = director.data().rules[selected_rule]
	var target: String = director.SCHEMA.target_uid(rule)
	for profile_index in range(profiles.size()):
		if str(profiles[profile_index].uid)==target: npc_field.select(profile_index)
	condition_field.select(director.SCHEMA.CONDITIONS.find(str(rule.condition)))
	line_field.text = str(rule.line)
	for reply_index in range(4):
		reply_texts[reply_index].text = str(rule.replies[reply_index].text) if reply_index<rule.replies.size() else ""
		reply_actions[reply_index].select(director.SCHEMA.ACTIONS.find(str(rule.replies[reply_index].action)) if reply_index<rule.replies.size() else 0)
func form_rule() -> Dictionary:
	var replies: Array = []
	for index in range(4):
		if reply_texts[index].text.strip_edges().is_empty(): continue
		replies.append({"text":reply_texts[index].text.strip_edges(),"action":director.SCHEMA.ACTIONS[reply_actions[index].selected]})
	return {"uid":str(profiles[npc_field.selected].uid),"condition":director.SCHEMA.CONDITIONS[condition_field.selected],"line":line_field.text.strip_edges(),"replies":replies}
func valid_form(rule: Dictionary) -> bool:
	if director.SCHEMA.valid_rule(rule): return true
	director.life.quick.feedback.text = "Bir konuşma (1–600 karakter) ve en az bir oyuncu yanıtı yaz."
	return false
func preview() -> void:
	var rule := form_rule()
	if not valid_form(rule): return
	var view: Dictionary = director.preview_uid(str(rule.uid),rule)
	if view.is_empty():
		director.life.quick.feedback.text = "Bu kişi artık kayıtlarda bulunmuyor."
		return
	preview_label.text = ("Koşul şu an sağlanmıyor; normal konuşma:\n" if not view.context.get(rule.condition,false) else "Önizleme:\n")+str(view.line)+( "\nUzak bölge: fiziksel koşullar burada değerlendirilmez." if view.get("remote",false) else "")
func save_rule() -> void:
	var rule := form_rule()
	if not valid_form(rule): return
	var rules: Array = director.data().rules
	if selected_rule<0:
		if rules.size()>=64:
			director.life.quick.feedback.text = "64 konuşma sınırına ulaştın; birini düzenle veya sil."
			return
		rules.append(rule)
		selected_rule = rules.size()-1
	else: rules[selected_rule] = rule
	refresh_list()
	selector.select(selected_rule+1)
	director.life.quick.feedback.text = "Konuşma eklendi. Kalıcı olması için oyunu kaydet."
func delete_rule() -> void:
	if selected_rule<0:
		director.life.quick.feedback.text = "Silmek için kayıtlı bir konuşma seç."
		return
	director.data().rules.remove_at(selected_rule)
	refresh_list()
	load_rule(0)
	director.life.quick.feedback.text = "Konuşma silindi."
