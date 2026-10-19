extends Control
## V0.8 premium gameplay HUD. Purely visual: all actions remain Game.gd buttons.
const W := 1280.0
const H := 720.0
const GOLD := Color("c49a51")
const GOLD_BRIGHT := Color("f0d08d")
const BRONZE := Color("86562d")
const BLACK := Color("0c0e12")
const BG := Color("17191b")
const CREAM := Color("ebdfc3")
const MUTED := Color("b1a798")
const RED := Color("a43c42")
const BLUE := Color("4588b0")
var state: Dictionary = {}
var citizen: Dictionary = {}
var map_player: Vector2 = Vector2(1250,887)
var map_people: Array = []
var zoom: float = 1.0
var protagonist: Texture2D = preload("res://assets/characters/kurucu.png")

func _ready() -> void:
	name = "GothicHUDChrome"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W,H)
	z_index = 0

func update_view(current: Dictionary, selected_npc: Dictionary, player_pos: Vector2, people: Array) -> void:
	state = current.duplicate()
	citizen = selected_npc.duplicate()
	map_player = player_pos
	map_people = people.duplicate()
	queue_redraw()

func change_map_zoom(delta: float) -> void:
	zoom = clampf(zoom+delta,1.0,2.4)
	queue_redraw()

func _text(x: float,y: float,value: String,font_size: int = 15,color: Color = CREAM, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),value,align,width,font_size,color)

func _rect(x: float,y: float,w: float,h: float,color: Color) -> void:
	draw_rect(Rect2(x,y,w,h),color)

func _frame(x: float,y: float,w: float,h: float,heading: String = "") -> void:
	_rect(x+3,y+5,w,h,Color(0,0,0,0.55))
	_rect(x,y,w,h,Color("101114"))
	draw_rect(Rect2(x,y,w,h),BRONZE,false,3.0)
	draw_rect(Rect2(x+5,y+5,w-10,h-10),Color("4c3928"),false,1.0)
	draw_line(Vector2(x+10,y+10),Vector2(x+w-10,y+10),GOLD,1.0)
	draw_line(Vector2(x+10,y+h-9),Vector2(x+w-10,y+h-9),GOLD,1.0)
	# Engraved L-corners and a tiny crimson cloth strip, without blocking world input.
	for xx in [x+2.0,x+w-2.0]:
		var dx: float = 1.0 if xx<x+w/2.0 else -1.0
		draw_line(Vector2(xx,y+17),Vector2(xx+dx*16.0,y+17),GOLD,2.0)
		draw_line(Vector2(xx,y+h-17),Vector2(xx+dx*16.0,y+h-17),GOLD,2.0)
		draw_line(Vector2(xx,y+2),Vector2(xx,y+16),GOLD,2.0)
		draw_line(Vector2(xx,y+h-2),Vector2(xx,y+h-16),GOLD,2.0)
	if not heading.is_empty():
		draw_colored_polygon(PackedVector2Array([Vector2(x+w-38,y+10),Vector2(x+w-25,y+10),Vector2(x+w-25,y+31),Vector2(x+w-31,y+27),Vector2(x+w-38,y+31)]),Color("812d2c"))
	for sx in [x+4.0,x+w-4.0]:
		for sy in [y+4.0,y+h-4.0]:
			draw_circle(Vector2(sx,sy),3.5,GOLD)
			draw_circle(Vector2(sx,sy),1.25,Color("231b16"))
	if not heading.is_empty():
		_rect(x+8,y+9,w-16,32,Color("24201b"))
		draw_line(Vector2(x+13,y+41),Vector2(x+w-13,y+41),BRONZE,1)
		_text(x+18,y+31,heading,15,GOLD_BRIGHT)

func _progress(x: float,y: float,w: float,h: float,value: int,color: Color) -> void:
	var fraction: float = clampf(float(value)/100.0,0.0,1.0)
	_rect(x,y,w,h,Color("111417"))
	_rect(x+2,y+2,maxf(0.0,(w-4)*fraction),h-4,color)
	draw_rect(Rect2(x,y,w,h),Color("8b6947"),false,1)
	if fraction > 0.05:
		draw_line(Vector2(x+2,y+3),Vector2(x+2+(w-5)*fraction,y+3),color.lightened(0.30),1.0)

func _portrait(x: float,y: float,size_xy: Vector2, atlas: Texture2D) -> void:
	_rect(x-3,y-3,size_xy.x+6,size_xy.y+6,Color("221b19"))
	draw_rect(Rect2(x-3,y-3,size_xy.x+6,size_xy.y+6),GOLD,false,2)
	if atlas == null:
		return
	var fw: float = float(atlas.get_width())/4.0
	var fh: float = float(atlas.get_height())/4.0
	draw_texture_rect_region(atlas,Rect2(Vector2(x,y),size_xy),Rect2(0,0,fw,fh),Color.WHITE,false)

func _sun(x: float,y: float,r: float) -> void:
	draw_circle(Vector2(x,y),r*0.58,GOLD_BRIGHT)
	draw_arc(Vector2(x,y),r*0.87,0,TAU,18,GOLD,1.7)
	for i in range(8):
		var a: float = float(i)*TAU/8.0
		var vec: Vector2 = Vector2(cos(a),sin(a))
		draw_line(Vector2(x,y)+vec*r*1.07,Vector2(x,y)+vec*r*1.48,GOLD_BRIGHT,2.4)

func _top() -> void:
	_rect(0,0,W,70,Color("0c0e12"))
	_rect(0,66,W,3,BRONZE)
	_rect(0,69,W,1,GOLD)
	_sun(34,33,15.0)
	_text(65,33,"TANRILARIN ÇAĞI",25,GOLD_BRIGHT)
	_text(67,56,"KARAKUYU  ·  YAŞAYAN DÜNYA",12,MUTED)
	var d: int = int(state.get("day",12))
	var hr: int = int(state.get("hour",8))
	var mn: int = int(state.get("minute",0))
	_text(603,31,"%d. GÜN   ·   %02d:%02d   ·   %s" % [d,hr,mn,state.get("season","İlkbahar")],18,GOLD_BRIGHT)
	_text(602,54,str(state.get("weather","Açık"))+"  ·  Yağmur %d%%  ·  Rüzgâr %d%%  ·  Islak %d%%" %
		[int(state.get("rain",0)),int(state.get("wind",0)),int(state.get("wet",0))],12,MUTED)
	_text(1202,37,"✦",22,GOLD_BRIGHT)

func _left() -> void:
	_frame(10,82,277,419,"✥  KARAKUYU · KURUCU")
	_portrait(27,137,Vector2(66,66),protagonist)
	_text(107,153,str(state.get("belief","Küllerin Yolu")).substr(0,21),16,GOLD_BRIGHT)
	_text(107,175,"%d YAŞ  ·  KURUCU" % int(state.get("age",26)),12,MUTED)
	_text(108,196,"Güç: %d / 100" % int(state.get("stamina",100)),12,CREAM)
	var rows: Array = [
		["✺","İnanç",int(state.get("influence",0)),""],
		["♟","Mürit",int(state.get("followers",0)),""],
		["♥","Can",int(state.get("hp",100)),"hp"],
		["◉","Mana",int(state.get("mana",100)),"mana"],
		["◆","Altın",int(state.get("coins",0)),""],
		["▰","Odun",int(state.get("wood",0)),""],
		["▱","Taş",int(state.get("stone",0)),""],
		["❖","Saygınlık",int(state.get("respect",0)),"respect"],
		["★","Ün",int(state.get("fame",0)),""],
		["♠","Korku",int(state.get("fear",0)),""]
	]
	for i in range(rows.size()):
		var row: Array = rows[i]
		var yy: float = 227.0+float(i)*25.0
		if i%2==0:
			_rect(22,yy-16,250,24,Color(0.26,0.23,0.20,0.22))
		_text(28,yy,str(row[0]),17,GOLD_BRIGHT)
		_text(53,yy,str(row[1]),14,CREAM)
		var mode: String = str(row[3])
		if mode.is_empty():
			_text(182,yy,str(row[2]),14,GOLD_BRIGHT,80,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			var tint: Color = RED if mode=="hp" else (BLUE if mode=="mana" else GOLD)
			_progress(160,yy-13,103,13,int(row[2]),tint)
			_text(210,yy-2,str(row[2]),11,CREAM,50,HORIZONTAL_ALIGNMENT_RIGHT)

func _quest() -> void:
	_frame(10,512,277,196,"▤  GÖREVLER & OLAYLAR")
	var title: String = str(state.get("quest","Köyde yeni bir gün")).substr(0,43)
	_text(26,575,title,15,GOLD_BRIGHT)
	var text_lines: String = str(state.get("quest_desc","")).substr(0,115)
	var fragments: PackedStringArray = text_lines.split(" ",false)
	var ln: String = ""
	var y: float = 600.0
	for word in fragments:
		if ln.length()+word.length() >= 31:
			_text(27,y,ln,12,MUTED)
			y += 17
			ln = ""
			if y>645.0:
				break
		ln += word+" "
	if y<=648:
		_text(27,y,ln,12,MUTED)
	draw_line(Vector2(23,658),Vector2(271,658),BRONZE,1.0)
	_text(26,679,str(state.get("last_event","Köy günlüğü boş.")).substr(0,32),12,CREAM)
	_text(26,694,"⚙ Yönetim: sağ üst",10,MUTED)

func _right() -> void:
	_frame(997,82,273,420,"♟  KÖY HALKI & MÜRİTLER")
	if citizen.is_empty():
		_text(1012,161,"Köyden birini seç.",15,GOLD_BRIGHT)
		_text(1012,191,"Haritada köylüye tıkla;",13,MUTED)
		_text(1012,212,"duygularını ve sadakatini gör.",13,MUTED)
		return
	var idx: int = int(citizen.get("id",0))
	var portrait_tex: Texture2D = load("res://assets/characters/koylu_%d.png" % (idx%6+1))
	_portrait(1015,141,Vector2(63,63),portrait_tex)
	_text(1090,161,str(citizen.get("name","Köylü")).substr(0,17),18,GOLD_BRIGHT)
	_text(1090,184,str(citizen.get("job",""))+" · "+str(citizen.get("trait","")),12,MUTED)
	_text(1090,200,"Mürit" if bool(citizen.get("follower",false)) else "Bağımsız",12,GOLD)
	var vals: Array = [
		["♥","Can",int(citizen.get("hp",100)),RED],
		["✥","Güven",int(citizen.get("trust",0)),Color("5b9a68")],
		["?","Şüphe",int(citizen.get("doubt",0)),GOLD],
		["!","Öfke",int(citizen.get("anger",0)),RED],
		["◆","İlgi",int(citizen.get("interest",0)),Color("659b60")],
		["✦","Sadakat",int(citizen.get("loyalty",0)),BLUE],
	]
	for i in range(vals.size()):
		var yy: float = 236.0+float(i)*26.0
		var item: Array = vals[i]
		if i%2==0:
			_rect(1007,yy-16,250,24,Color(0.23,0.18,0.15,0.27))
		_text(1013,yy,str(item[0]),15,GOLD_BRIGHT)
		_text(1037,yy,str(item[1]),13,CREAM)
		_progress(1104,yy-14,144,12,int(item[2]),item[3])
		_text(1212,yy-2,str(item[2]),11,CREAM,36,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(1011,388),Vector2(1257,388),BRONZE,1)
	_text(1014,405,"MÜRİT LİSTESİ",12,GOLD_BRIGHT)
	_text(1014,479,"Seçili mürit: "+str(state.get("follower_name","Yok")).substr(0,23),11,MUTED)

func _map() -> void:
	_frame(997,511,273,196,"✧  KARAKUYU · HARİTA")
	var rect: Rect2 = Rect2(1011,556,243,133)
	_rect(rect.position.x,rect.position.y,rect.size.x,rect.size.y,Color("343f2e"))
	draw_rect(rect,BRONZE,false,2)
	# Fixed map data mirrors the real coordinate system; marker uses live player position.
	var center: Vector2 = map_player if zoom>1.01 else Vector2(1248,832)
	var min_pt: Vector2 = center-Vector2(1248,832)/zoom
	var factor: Vector2 = Vector2(rect.size.x/2496.0,rect.size.y/1664.0)*zoom
	for i in range(46):
		var map_x: float = float(posmod(i*761,2496))
		var map_y: float = float(posmod(i*433+191,1664))
		var v: Vector2 = rect.position+(Vector2(map_x,map_y)-min_pt)*factor
		if rect.has_point(v):
			draw_circle(v,2.5,Color("6c774b"))
	var buildings: Array = [Vector2(610,514),Vector2(920,428),Vector2(1605,494),Vector2(1950,560),Vector2(552,1105),Vector2(930,1210),Vector2(1710,1182),Vector2(2050,1096),Vector2(550,722),Vector2(752,711),Vector2(958,711),Vector2(1665,742),Vector2(1880,832),Vector2(518,1392),Vector2(757,1422),Vector2(1004,1430),Vector2(1760,1425),Vector2(2015,1432)]
	for pos in buildings:
		var p: Vector2 = rect.position+(pos-min_pt)*factor
		if rect.has_point(p):
			draw_rect(Rect2(p.x-4,p.y-3,8,6),Color("a79c75"))
	for npc in map_people:
		var p: Vector2 = rect.position+((npc as Vector2)-min_pt)*factor
		if rect.has_point(p):
			draw_circle(p,2.0,Color("d2ad6d"))
	var player_p: Vector2 = rect.position+(map_player-min_pt)*factor
	if rect.has_point(player_p):
		draw_circle(player_p,5.0,Color("121517"))
		draw_circle(player_p,3.0,Color("f8db82"))
		draw_arc(player_p,7.0,0,TAU,16,GOLD_BRIGHT,1.5)

func _actions() -> void:
	_frame(302,638,672,70)
	var tiles: Array = [
		["▤","B","KİTAP"],["♟","T","TARİKAT"],["✧","R","BÜYÜ"],
		["⌂","H","EV"],["◈","V","VAAZ"],["⚔","Q","SALDIR"],["☷","E","KONUŞ"]
	]
	for i in range(tiles.size()):
		var x: float = 311.0+float(i)*93.0
		_rect(x,646,86,55,Color("22201e"))
		draw_rect(Rect2(x,646,86,55),BRONZE,false,1)
		_text(x+3,667,str(tiles[i][0]),24,GOLD_BRIGHT,80,HORIZONTAL_ALIGNMENT_CENTER)
		_text(x+3,683,str(tiles[i][1])+" · "+str(tiles[i][2]),11,CREAM,80,HORIZONTAL_ALIGNMENT_CENTER)
	_sun(314,638,3.0)
	_sun(963,638,3.0)

func _draw() -> void:
	_top()
	_left()
	_quest()
	_right()
	_map()
	_actions()
