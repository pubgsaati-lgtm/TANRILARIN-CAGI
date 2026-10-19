extends Control
## Display-only premium gold HUD for the Astra V0.8 social-simulation baseline.
const GOLD := Color("c49a51")
const LIGHT := Color("f0d08d")
const CREAM := Color("ebdfc3")
const MUTED := Color("aaa398")
const BRONZE := Color("80532f")
var state: Dictionary = {}
var citizen: Dictionary = {}
var player_pos: Vector2 = Vector2(1250,887)
var npcs: Array = []
var zoom: float = 1.0
const FOUNDER := preload("res://assets/characters/kurucu.png")
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280,720)
func update_view(info: Dictionary, selected: Dictionary, position: Vector2, people: Array) -> void:
	state = info.duplicate(); citizen = selected.duplicate(); player_pos=position; npcs=people.duplicate()
	queue_redraw()
func change_map_zoom(by: float) -> void:
	zoom = clampf(zoom+by,1.0,2.4)
	queue_redraw()
func label_text(x: float,y: float,t: String,n: int=14,c: Color=CREAM) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func box(x: float,y: float,w: float,h: float,heading: String="") -> void:
	draw_rect(Rect2(x+3,y+5,w,h),Color(0,0,0,0.56))
	draw_rect(Rect2(x,y,w,h),Color("111216"))
	draw_rect(Rect2(x,y,w,h),BRONZE,false,3)
	draw_rect(Rect2(x+5,y+5,w-10,h-10),Color("4d3929"),false,1)
	for px in [x+5,x+w-5]:
		for py in [y+5,y+h-5]: draw_circle(Vector2(px,py),3.2,GOLD)
	if heading != "":
		draw_rect(Rect2(x+8,y+9,w-16,33),Color("29211c"))
		label_text(x+18,y+31,heading,15,LIGHT)
func bar(x: float,y: float,v: int,c: Color,w: float=100) -> void:
	draw_rect(Rect2(x,y,w,13),Color("101113"))
	draw_rect(Rect2(x+2,y+2,(w-4)*clampf(float(v)/100,0,1),9),c)
	draw_rect(Rect2(x,y,w,13),BRONZE,false,1)
func _draw() -> void:
	draw_rect(Rect2(0,0,1280,73),Color("0c0e12"))
	draw_rect(Rect2(0,69,1280,3),GOLD)
	draw_circle(Vector2(34,36),14,LIGHT)
	label_text(67,35,"TANRILARIN ÇAĞI",25,LIGHT)
	label_text(67,58,"KARAKUYU · ASTRA TOPLUM DÜNYASI",12,MUTED)
	label_text(601,32,"%d. GÜN · %02d:%02d · %s" % [int(state.get("day",12)),int(state.get("hour",8)),int(state.get("minute",0)),str(state.get("season","İlkbahar"))],17,LIGHT)
	label_text(601,56,"%s · Yağmur %d%% · Rüzgâr %d%%" % [state.get("weather","Açık"),int(state.get("rain",0)),int(state.get("wind",0))],12,MUTED)
	box(10,82,277,415,"✥  KARAKUYU · KURUCU")
	box(10,508,277,200,"▤  GÖREVLER & OLAYLAR")
	box(997,82,273,418,"♟  KÖY HALKI & MÜRİTLER")
	box(997,510,273,198,"✧  KARAKUYU · HARİTA")
	if FOUNDER != null:
		var region: Rect2=Rect2(Vector2.ZERO,Vector2(float(FOUNDER.get_width())/4.0,float(FOUNDER.get_height())/4.0))
		draw_texture_rect_region(FOUNDER,Rect2(Vector2(30,146),Vector2(65,65)),region)
	label_text(110,155,str(state.get("belief","Küllerin Yolu")).substr(0,22),16,LIGHT)
	label_text(110,176,"%d YAŞ · KURUCU" % int(state.get("age",26)),12,MUTED)
	label_text(110,197,"Güç %d/100" % int(state.get("stamina",100)),12,CREAM)
	var rows: Array=[
		["İnanç",int(state.get("influence",0))],["Mürit",int(state.get("followers",0))],
		["Can",int(state.get("hp",100))],["Mana",int(state.get("mana",100))],
		["Altın",int(state.get("coins",0))],["Odun",int(state.get("wood",0))],
		["Taş",int(state.get("stone",0))],["Saygınlık",int(state.get("respect",0))],
		["Ün",int(state.get("fame",0))],["Korku",int(state.get("fear",0))]]
	for i in range(rows.size()):
		var y: float=231.0+float(i)*25.0
		if i%2==0:draw_rect(Rect2(23,y-17,250,24),Color(0.32,0.23,0.21,0.30))
		label_text(33,y,str(rows[i][0]),14,CREAM)
		if i in [2,3,7]:
			bar(169,y-13,int(rows[i][1]),Color("a43c42") if i==2 else (Color("4588b0") if i==3 else GOLD),93)
			label_text(268,y-2,str(rows[i][1]),10,LIGHT)
		else:label_text(251,y,str(rows[i][1]),14,LIGHT)
	label_text(30,565,str(state.get("quest","GÖREV")).substr(0,32),15,LIGHT)
	var quest_desc: String=str(state.get("quest_desc",""))
	for i in range(mini(3,int(ceil(float(quest_desc.length())/37.0)))):
		label_text(30,593+float(i)*20,quest_desc.substr(i*37,37),12,MUTED)
	label_text(29,675,str(state.get("last_event","Köy sessiz...")).substr(0,32),12,CREAM)
	if citizen.is_empty():
		label_text(1018,166,"Köyden birini seç.",16,LIGHT)
		label_text(1018,197,"Haritada köylüye tıkla.",12,MUTED)
	else:
		label_text(1017,158,str(citizen.get("name","Köylü")).substr(0,22),18,LIGHT)
		label_text(1017,179,str(citizen.get("job","")),13,MUTED)
		for i in range(6):
			var key: String=["hp","trust","doubt","anger","interest","loyalty"][i]
			var title: String=["Can","Güven","Şüphe","Öfke","İlgi","Sadakat"][i]
			var cy: float=225.0+float(i)*29
			label_text(1018,cy,title,13,CREAM)
			bar(1104,cy-14,int(citizen.get(key,0)),GOLD if i>1 else Color("659b75"),145)
	label_text(1016,464,"MÜRİT: "+str(state.get("follower_name","Yok")).substr(0,22),12,MUTED)
	_draw_minimap()
	_draw_hotkeys()
func _draw_minimap() -> void:
	var area: Rect2=Rect2(1011,555,243,134)
	draw_rect(area,Color("323f31")); draw_rect(area,GOLD,false,1)
	var center: Vector2=player_pos if zoom>1.01 else Vector2(1248,832)
	var map_offset: Vector2=center-Vector2(1248,832)/zoom
	var factor: Vector2=Vector2(area.size.x/2496.0,area.size.y/1664.0)*zoom
	for p in npcs:
		var dot: Vector2=area.position+((p as Vector2)-map_offset)*factor
		if area.has_point(dot):draw_circle(dot,2.5,Color("cfab72"))
	var here: Vector2=area.position+(player_pos-map_offset)*factor
	if area.has_point(here):draw_circle(here,5.0,LIGHT)
func _draw_hotkeys() -> void:
	box(302,637,672,70)
	var actions: Array=[["B","KİTAP"],["T","TARİKAT"],["R","BÜYÜ"],["H","EV"],["V","VAAZ"],["Q","SALDIR"],["E","KONUŞ"]]
	for i in range(actions.size()):
		var x: float=311.0+float(i)*93.0
		draw_rect(Rect2(x,646,86,54),Color("27211b"));draw_rect(Rect2(x,646,86,54),BRONZE,false,1)
		label_text(x+33,672,str(actions[i][0]),22,LIGHT)
		label_text(x+10,690,str(actions[i][1]),10,CREAM)
