extends Node2D
## TANRILARIN CAGI / Godot prototype: social simulation, no click-spam conversion.
const WORLD := preload("res://scripts/World.gd")
const PLAYER := preload("res://scripts/Player.gd")
const VILLAGER := preload("res://scripts/Villager.gd")
const SERMON_ANALYZER := preload("res://scripts/SermonAnalyzer.gd")
const SERMON_LEXICON := preload("res://scripts/life/SermonLexicon.gd")
const FANTASY_EVENTS := preload("res://scripts/FantasyEvents.gd")
const WEATHER_FX := preload("res://scripts/WeatherFX.gd")
const CLIMATE := preload("res://scripts/ClimateController.gd")
const SACRED := preload("res://scripts/SacredLanguage.gd")
const STORY := preload("res://scripts/StoryArc.gd")
const V07_SOCIAL := preload("res://scripts/V07Social.gd")
const V07_HUB := preload("res://scripts/V07Hub.gd")
const V07_HOME := preload("res://scripts/V07Home.gd")
const V07_FX := preload("res://scripts/V07Particles.gd")
const V07_ROBE := preload("res://scripts/V07Wardrobe.gd")
const SOCIETY := preload("res://scripts/Society.gd")
const SOCIETY_PANEL := preload("res://scripts/SocietyPanel.gd")
const CONFLICT := preload("res://scripts/ConflictDirector.gd")
const V08_CHROME := preload("res://scripts/V08HudChrome.gd")
const V08_SKIN := preload("res://scripts/V08Skin.gd")
const SAVE_PATH := "user://tanrilarin_cagi_godot_v04.json"
const SAVE_STORE := preload("res://scripts/life/SaveStore.gd")
const BOOT_STATE := preload("res://scripts/ui/BootState.gd")
const SAVE_SLOTS := preload("res://scripts/ui/SaveSlots.gd")
const VISUAL_OPTIONS := preload("res://scripts/ui/VisualOptions.gd")
const LEGACY_SAVE_PATH := "user://tanrilarin_cagi_godot_v01.json"
const SEASONS := ["İlkbahar", "Yaz", "Sonbahar", "Kış"]
const PRAYER_STRESS_VILLAGERS := 10 # 20 temporary stress-test NPCs no longer spawn
const ORIGINAL_HOUSE_COUNT := 10
const PROFS := ["Oduncu", "Çiftçi", "Demirci", "Dokumacı", "Tüccar", "Şifacı", "Marangoz", "Avcı", "Fırıncı", "Balıkçı"]
const TRAITS := ["meraklı", "gelenekçi", "yardımsever", "şüpheci", "cesur", "utangaç", "cömert", "pragmatik"]
const NAMES := ["Ahmet", "Leyla", "İlyas", "Meryem", "Hasan", "Zehra", "Davut", "Suna", "Emre", "Ayla", "Yusuf", "Narin", "Hüseyin", "Gül", "Salih", "Melis", "Faruk", "İnci", "Kadir", "Esra", "Harun", "Asya", "Kerem", "Derya", "Bora", "Sibel", "Orhan", "Lale", "Mahir", "Nisa"]
const GREEN := Color("8ecaad")
const GOLD := Color("e9c48a")
const CREAM := Color("ede1cb")
var world: CagiWorld
var player: CagiPlayer
var villagers: Array[CagiVillager] = []
var initial_profiles: Array[Dictionary] = []
var day := 12
var minute := 480.0
var speed_multiplier := 1.0
var last_hour_slot := -1
var sermon_count := 0
var last_sermon_at := -100000.0
var sermon_step := -1
var gathering_time := 0.0
var sermon_speech_count: int = 0
var sermon_left_count: int = 0
var sermon_status_refresh: float = 0.0
var sermon_listening_seconds: float = 0.0
var sermon_session_gains: Dictionary = {}
var sermon_trust_baselines: Dictionary = {}
var sermon_finish_button: Button
var audience: Array[CagiVillager] = []
var pending_audience: Array[CagiVillager] = []
var activity := ""
var visitor: CagiVillager
var selected: CagiVillager
var follower_choice: CagiVillager
var dialog_mode := ""
var event_log: Array[String] = []
var wood := 8
var stone := 3
var coins := 16
var belief_name := "Küllerin Yolu"
var shrine_built := false
var weather := "Açık"
var ui: CanvasLayer
var top_time: Label
var top_status: Label
var left_stats: Label
var event_feed: Label
var selected_detail: Label
var follower_list: ItemList
var follow_ids: Array[int] = []
var follow_status: Label
var choice_panel: PanelContainer
var choice_heading: Label
var choice_subtext: Label
var choice_buttons: Array[Button] = []
var buttons: Dictionary = {}
var info_toast: Label
var toast_time := 0.0
var redraw_wait := 0.0
var light_update := -1
var free_sermon_input: TextEdit
var free_sermon_caption: Label
var free_sermon_button: Button
var voice_button: Button
var announcement_button: Button
var voice_enabled: bool = true
var influence: int = 0
var suspicion: int = 0
var last_event_day: int = 0
var active_world_event: Dictionary = {}
var archived_v03_residents: Array = []
var weather_overlay: Control
var climate: RefCounted
var atmosphere_timer: float = 0.0
var first_chapter_state: Dictionary = {}
var story_step: int = 0
var met_residents: Array[int] = []
var helped_residents: Array[int] = []
var sermon_history: Array[String] = []
var meeting_built: bool = false
var social_tick: float = 0.0
var story_label: Label
var story_info: Label
var v07_hub: Control
var v07_home: Control
var v07_fx: Node2D
var home_owned: bool = false
var home_pos: Vector2 = preload("res://scripts/life/WorldEditor.gd").authored_position(preload("res://scripts/life/WorldEditor.gd").read_document(),"karakuyu","native_positions","founder",WORLD.COTTAGE_SITE)
var home_items: Array = []
var home_layout_started: bool = false
var books: Array = []
var next_book_id: int = 1
var stand_active: bool = false
var stand_book: int = -1
var stand_pos: Vector2 = Vector2.ZERO
var stand_region := "karakuyu"
var cult_created: bool = false
var cult_name: String = ""
var robe_style: int = 0
var respect: int = 12
var fame: int = 0
var fear: int = 0
var player_age: int = 18
var founder_display_name: String = "Kurucu"
var active_save_path: String = SAVE_PATH
var inherited_key_pending: bool = false
var inherited_key_on_ring: bool = false
var material_room: Node2D
var material_hidden_items: Dictionary = {}
var visual_settings: Dictionary = VISUAL_OPTIONS.defaults()
var visual_settings_panel: Control
var founder_birth_day: int = 11-18*360
var player_hp: int = 100
var mana: int = 100
var stamina: int = 100
var fire_lit: bool = false
var inside_home: bool = false
var game_over: bool = false
var combat_cycle: float = 0.0
var combat_cooldowns: Dictionary = {}
var death_panel: PanelContainer
var successor_button: Button
var respect_bar: ProgressBar
var outfit_overlay: Node2D
var home_model: Node2D
var home_caption: Label
var stand_model: Node2D
var combat_clock: float = 0.0
var last_brainwash_at: float = -999999.0
var society
var omens
var ritual_marker: Node2D
var conflict
var v08_panel: Control
var hud_chrome: Control
var utility_popup: Control
var life_catalog = preload("res://scripts/life/LifeCatalog.gd").new()
var life_state = preload("res://scripts/life/LifeState.gd").new()
var life

func _ready() -> void:
	world = WORLD.new()
	add_child(world)
	player = PLAYER.new()
	player.name = "Kurucu"
	player.position = Vector2(1250, 887)
	world.depth_root.add_child(player)
	_create_villagers()
	v07_fx = V07_FX.new()
	world.add_child(v07_fx)
	visual_settings = VISUAL_OPTIONS.read_settings()
	_build_ui()
	society = SOCIETY.new()
	add_child(society)
	society.setup(self)
	omens = preload("res://scripts/Omens.gd").new()
	add_child(omens)
	omens.setup(self)
	if not life_catalog.load_directory("res://content/life"):
		for problem in life_catalog.errors: push_warning(problem)
	life_state.setup(self,life_catalog)
	conflict = CONFLICT.new()
	add_child(conflict)
	conflict.setup(self)
	v08_panel = SOCIETY_PANEL.new()
	v08_panel.z_index = 10
	ui.add_child(v08_panel)
	v08_panel.action_requested.connect(_v08_action)
	weather = _weather_for_day()
	climate = CLIMATE.new()
	climate.call("initialize",day,_season(),weather)
	last_hour_slot = int(_absolute_minutes() / 60.0)
	life = preload("res://scripts/life/LifeSystem.gd").new()
	add_child(life)
	life.setup(self)
	life.knowledge.initialize_new_game()
	_start_inherited_home()
	preload("res://scripts/life/WorldEditor.gd").apply(self,true)
	_update_routines()
	_refresh_environment()
	_event("18 yaşındasın. Babandan kalan ev artık senin; Karakuyu'da kendi yolunu kuracaksın.")
	_update_all_ui()
	var boot_action: String = BOOT_STATE.action
	var boot_path: String = BOOT_STATE.save_path
	BOOT_STATE.action = ""
	BOOT_STATE.save_path = ""
	if boot_action in ["new","load"] and SAVE_SLOTS.safe_path(boot_path):
		active_save_path = boot_path
	if boot_action == "new":
		founder_display_name = BOOT_STATE.clean_name(BOOT_STATE.player_name)
		inherited_key_pending = true
		inherited_key_on_ring = false
		_event(founder_display_name+": Babandan kalan anahtarla güneydoğudaki eve git ve E ile kapıyı aç.")
	elif boot_action == "load":
		_load_game()
	_update_all_ui()

func _start_inherited_home() -> void:
	preload("res://scripts/life/InheritedLodge.gd").ensure(life)
	home_items=v07_home._default_items()
	home_layout_started=true
	var property: Dictionary=life_state.data.properties["karakuyu.founder_home"]
	property.name="Baba yadigârı ev"
	property.layout=home_items.duplicate(true)
	property.furnished=true
	life.properties.transfer_title(property,"Babadan kalan miras")
	_v07_install_home()
	for item in v07_home.furniture:
		if int(item.type)==6:
			life.knowledge.seed_inherited_books(life.home_id,life.library.shelf_id(item))
			break
	life.refresh_markers()
	life.history.record("inherited-home","Baba yadigârı","18 yaşında, babandan kalan evin sorumluluğunu üstlendin.","milestone")

func _founder_age() -> int:
	return maxi(1,int(floorf(float(day-1-founder_birth_day)/360.0)))

func _create_villagers() -> void:
	# Use only the ten original handcrafted residents. Existing saved stress-test
	# profiles are preserved in the archive, never recreated as active NPCs.
	for i in range(PRAYER_STRESS_VILLAGERS):
		var profession: String = str(PROFS[posmod(i,PROFS.size())])
		var door: Vector2 = world.home_door(i)
		var workplace: Vector2 = world.work_site(profession)
		# The added residents share homes, not an exact identical spawn point.
		var start: Vector2 = door + Vector2((i % 3 - 1) * 9, 10)
		if i>=ORIGINAL_HOUSE_COUNT:
			start = door+Vector2(-48.0 if i%2==0 else 48.0,48.0+44.0*float(int((i-ORIGINAL_HOUSE_COUNT)/ORIGINAL_HOUSE_COUNT)))
		var profile: Dictionary = {
			"id":i,"name":NAMES[i],"job":profession,"age":22 + (i * 7) % 44,
			"income":4 + (i * 11) % 29,"money":3 + (i * 13) % 45,
			"family":"Kendi evi %02d" % (posmod(i,ORIGINAL_HOUSE_COUNT) + 1),"home_id":posmod(i,ORIGINAL_HOUSE_COUNT),
			"trait":TRAITS[i % TRAITS.size()],
			"interest":9 + (i * 17) % 27,"trust":6 + (i * 7) % 26,
			"doubt":8 + (i * 13) % 25,"sermons":0,"follower":false,
			"task":"Serbest","anger":0,"inside":false,"work_units":0,
			"belief_stance":["geleneksel","kuşkucu","araştırmacı","bağımsız"][i % 4],
			"gender":"male" if i%2==0 else "female",
			"believes_in_creator":i%2==0,
			"word_memory":{},"curiosity":0,"hostility":0,"social_bond":0,"personal_need":"odun" if i == 0 else ("erzak" if i == 1 else "konuşma"),
			"home_x":door.x,"home_y":door.y,
			"work_x":workplace.x,"work_y":workplace.y,
			"x":start.x,"y":start.y,
			"walk_speed":60.0 + float((i * 9) % 22),"visits":0,
			"hp":100,"max_hp":100,"dead":false,"loyalty":22,"fear":0,
			"book_inventory":[],"read_books":{},"reading_book":-1,"reading_due":-1,
			"attack_target":-1,"assault_day":-1,"wardrobe":0
		}
		if i>=ORIGINAL_HOUSE_COUNT:
			profile.residence = "karakuyu.home_"+str(posmod(i,ORIGINAL_HOUSE_COUNT))
			profile.household_id = "karakuyu.family_"+str(int(posmod(i,ORIGINAL_HOUSE_COUNT)/2))
		var npc: CagiVillager = VILLAGER.new()
		world.blueprint.apply_profile("karakuyu",profile)
		profile.home_x = door.x
		profile.home_y = door.y
		workplace = world.work_site(str(profile.job))
		profile.work_x = workplace.x
		profile.work_y = workplace.y
		initial_profiles.append(profile.duplicate(true))
		npc.setup(profile, i)
		npc.set_path_solver(Callable(world,"find_route"))
		npc.worked.connect(_on_villager_worked)
		world.depth_root.add_child(npc)
		if i<ORIGINAL_HOUSE_COUNT: world.label_home(i,str(profile["name"]))
		villagers.append(npc)
	print("KARAKUYU NORMAL NUFUS: %d aktif kisi / 10 orijinal hane." % villagers.size())

func _on_villager_worked(npc: CagiVillager) -> void:
	if npc == null or not npc.visible or bool(npc.data.get("dead",false)):
		return
	if npc.move_mode != "work" or npc.position.distance_to(npc.destination) > 25.0:
		return
	var h: int = int(minute / 60.0)
	if h < 8 or h >= 19:
		return
	_record_work(npc)
	if life!=null:
		var credit: float=float(npc.data.get("condition_work_credit",0))+life.requests.work_multiplier(npc.data)
		npc.data.condition_work_credit=maxf(0,credit-floorf(credit+0.000001))
		if credit<0.999999: return
	var job: String = str(npc.data.get("job",""))
	var duty: String = str(npc.data.get("task",""))
	if bool(npc.data.get("follower",false)):
		if duty == "Odun topla":
			wood += 2 if job == "Oduncu" else 1
		elif duty == "Taş topla":
			stone += 2 if job == "Marangoz" else 1
	world.announce_work(job,npc.position)

func _process(delta: float) -> void:
	if material_room != null:
		for npc in villagers: npc.simulation_paused = true
		return
	if life!=null: life.leadership.sync_actor()
	var home_paused: bool = inside_home and (life == null or life.visits.active_id.is_empty()) and (life == null or (not life.conversation.data().active and life.conversation.data().departures.is_empty() and not life.lodge.is_lodge() and not life.home_visitors.active() and not life.activities.active() and not life.operations.has_active() and not life.gatherings.active() and not life.escort.active() and life.property_links.jobs().is_empty()))
	var paused: bool = (life!=null and life.funerals.decision_paused()) or game_over or v08_panel.visible or v07_hub.visible or home_paused or _dialog_active() or (life != null and (life.panel.visible or life.quick.visible or life.village_map.visible or life.journey.data().active))
	for npc in villagers:
		npc.simulation_paused = paused
		npc.travel_scale = clampf(speed_multiplier,1.0,12.0)
	if not paused:
		# One in-game minute per real second at 1x (was three). Fast-forward
		# buttons and persisted speed multipliers remain unchanged.
		_advance_time(delta * 1.0 * speed_multiplier * (life.worship.interior_time_scale()*life.funerals.time_scale()*life.lodge.time_scale() if life!=null else 1.0))
		conflict.tick(delta)
		_v07_combat(delta)
	atmosphere_timer -= delta
	if atmosphere_timer <= 0.0:
		atmosphere_timer = 0.16
		_refresh_environment()
	social_tick += 0.0 if paused else delta
	if social_tick >= 7.0:
		social_tick = 0.0
		_simulate_social_life()
		_v07_book_stand()
		conflict.daily_brawl()
	# Paused menus freeze sermon arrivals and the audience-gathering countdown.
	if not paused and sermon_step != -1:
		_v07_arrivals(delta)
	if not paused and sermon_step == -2:
		gathering_time -= delta
		if gathering_time <= 0:
			sermon_step = 0
			_show_sermon_choices()
	if not paused and not inside_home and visitor != null and visitor.move_mode == "waiting" and not _dialog_active() and sermon_step == -1:
		if visitor.position.distance_to(player.position) < 72.0:
			_start_visitor_dialog()
	if toast_time > 0.0:
		toast_time -= delta
		if toast_time <= 0.0: info_toast.visible = false
	redraw_wait -= delta
	if redraw_wait <= 0.0:
		redraw_wait = 0.25
		_update_all_ui()

func _absolute_minutes() -> float:
	return float(day - 1) * 1440.0 + minute

func _advance_time(add_minutes: float) -> void:
	if not is_finite(add_minutes) or add_minutes <= 0.0 or add_minutes > 129600.0 or game_over:
		return
	if conflict != null and conflict.active() and add_minutes >= 60.0:
		_toast("Kavga sürerken zamanı atlayamazsın.")
		return
	if life!=null: life.seasonal.begin_time_advance()
	var end: float = _absolute_minutes()+add_minutes
	while _absolute_minutes() < end-0.0001:
		var now: float = _absolute_minutes()
		var checkpoint: float = omens.next_checkpoint(now,end)
		if life != null: checkpoint = minf(checkpoint,life.next_checkpoint(now,end))
		checkpoint = minf(checkpoint,(floorf(now/60.0)+1)*60.0)
		_advance_time_segment(checkpoint-now,add_minutes >= 180.0)
		if life!=null and life.seasonal.skip_interrupted: break
		if _absolute_minutes() <= now:
			break

func _advance_time_segment(add_minutes: float, fast_skip: bool = false) -> void:
	if add_minutes <= 0.0 or game_over:
		return
	if conflict != null and conflict.active() and add_minutes >= 60.0:
		_toast("Kavga sürerken zamanı atlayamazsın.")
		return
	# Process every simulated hour in order, including hour boundaries
	# skipped by +1 hour / +1 day. Day wages are paid AFTER the workday.
	var previous_abs: float = _absolute_minutes()
	var final_abs: float = previous_abs + add_minutes
	var prev_hour: int = int(floorf(previous_abs / 60.0))
	var final_hour: int = int(floorf(final_abs / 60.0))
	var climate_checkpoint: float = previous_abs
	for absolute_hour in range(prev_hour + 1, final_hour + 1):
		var until_boundary: float = float(absolute_hour)*60.0-climate_checkpoint
		climate.call("advance",until_boundary,day,_season(),weather)
		climate_checkpoint = float(absolute_hour)*60.0
		var clock_hour: int = posmod(absolute_hour,24)
		minute = float(clock_hour)*60.0
		if clock_hour == 0:
			_daily_economy()
			_v07_new_day()
			day += 1
			society.daily(day)
			weather = _weather_for_day()
			_event("Yeni gün: %d · %s · %s" % [day,_season(),weather])
			_maybe_world_event()
		else:
			_hourly_simulation(clock_hour,fast_skip or add_minutes >= 180.0)
		omens.advance(float(absolute_hour)*60.0)
	climate.call("advance",maxf(0.0,final_abs-climate_checkpoint),day,_season(),weather)
	minute = fposmod(final_abs, 1440.0)
	day = int(floorf(final_abs / 1440.0)) + 1
	omens.advance(final_abs)
	if life != null: life.advance(previous_abs,final_abs)
	last_hour_slot = final_hour
	if prev_hour != final_hour:
		_update_routines()
		var current_hour: int = int(minute / 60.0)
		# On very fast skips, NPCs far away are simulated at home off-screen.
		if fast_skip or add_minutes >= 180.0 or speed_multiplier >= 8.0:
			if current_hour >= 23 or current_hour < 6:
				for npc in villagers:
					if npc == visitor or audience.has(npc) or omens.reserved(npc) or npc.move_mode.begins_with("life_"):
						continue
					if npc.position.distance_to(player.position) > 360.0:
						var door: Vector2 = Vector2(float(npc.data["home_x"]),float(npc.data["home_y"]))
						npc.position = door
						npc.return_inside_if_near_door()
	if prev_hour != final_hour or add_minutes >= 20.0:
		_refresh_environment()

func _refresh_environment() -> void:
	if climate == null or world == null:
		return
	var state: Dictionary = climate.call("snapshot")
	var hour_float: float = minute / 60.0
	var visible_state: Dictionary = state.duplicate()
	if not bool(visual_settings.get("enabled",true)):
		# Switch off presentation effects without mutating the real climate,
		# survival, clock or the persisted weather state.
		visible_state["wetness"] = 0.0
		visible_state["snow_cover"] = 0.0
		visible_state["fog"] = 0.0
	world.apply_environment(hour_float,day,_season(),visible_state)
	if weather_overlay != null:
		var presentation: Dictionary = state.duplicate()
		match str(visual_settings.get("fog","normal")):
			"off": presentation["fog"] = 0.0
			"low": presentation["fog"] = minf(float(presentation.get("fog",0.0)),0.20)
		weather_overlay.modulate.a = float(visual_settings.get("intensity",1.0)) if bool(visual_settings.get("enabled",true)) else 0.0
		weather_overlay.call("set_climate",presentation,hour_float)
	var daylight: CanvasModulate = world.get_node_or_null("WorldColor") as CanvasModulate
	if daylight != null and bool(visual_settings.get("enabled",true)):
		match str(visual_settings.get("mood","neutral")):
			"warm": daylight.color *= Color(1.0,0.94,0.85)
			"fear": daylight.color *= Color(0.82,0.87,1.0)
	for lamp in world.lights:
		if lamp is PointLight2D and is_instance_valid(lamp):
			lamp.energy *= float(visual_settings.get("intensity",1.0)) if bool(visual_settings.get("enabled",true)) else 0.65

func _season() -> String:
	return SEASONS[int((day - 1) % 360 / 90)]

func _weather_for_day() -> String:
	var roll: int = (day * 29 + day * day * 7) % 17
	var season_name: String = _season()
	if season_name == "Kış":
		if roll < 5: return "Kar fırtınası"
		if roll < 10: return "Kar"
		if roll < 13: return "Sis"
		return "Soğuk"
	if season_name == "Yaz":
		if roll == 0: return "Fırtına"
		if roll < 3: return "Yağmurlu"
		if roll < 5: return "Bulutlu"
		return "Açık"
	if roll < 2: return "Fırtına"
	if roll < 5: return "Yağmurlu"
	if roll < 8: return "Sis"
	if roll < 12: return "Bulutlu"
	return "Açık"

func _daily_economy() -> void:
	# Work pays wages, idle residents do not earn free money.
	for npc in villagers:
		if bool(npc.data.get("dead",false)):
			continue
		var amount: int = int(npc.data.get("work_units",0))
		var wage: int = int(npc.data["income"]) if amount > 0 else 0
		if amount>0: wage=roundi(wage*clampf(float(npc.data.get("effective_work",amount))/amount,0.2,1.0))
		if int(npc.data.get("age",26))<18: wage = 0
		if life != null and life.community.data().enabled and npc.data.get("employment","employed") != "employed": wage = 0
		if life != null and life.workplace_staff.has_contract(npc.data): wage = 0
		var upkeep: int = 6 + int(npc.data["id"]) % 7
		npc.data["money"] = maxi(0,int(npc.data["money"]) + wage - upkeep)
		npc.data["work_units"] = 0
		npc.data["effective_work"] = 0.0
		if int(npc.data["money"]) == 0:
			npc.data["interest"] = mini(100,int(npc.data["interest"]) + 1)

func _record_work(npc: CagiVillager) -> void:
	var previous:=int(npc.data.get("work_units",0))
	npc.data.effective_work=float(npc.data.get("effective_work",previous))+(life.requests.work_multiplier(npc.data) if life!=null else 1.0)
	npc.data.work_units=previous+1

func _hourly_simulation(clock_hour: int, fast_forward: bool = false) -> void:
	# Regular play requires actual NPC work activity. On long time skips,
	# simulate the scheduled workday off-screen without pathfinding thousands of steps.
	_v07_book_hour(clock_hour)
	if weather in ["Fırtına","Kar fırtınası"]:
		return
	for npc in villagers:
		if life!=null and life.leadership.represented(npc.data): continue
		if bool(npc.data.get("dead",false)) or npc == visitor or audience.has(npc):
			continue
		var scheduled_work: bool = life != null and life.community.data().enabled
		if int(npc.data.get("age",26))<18: continue
		if life != null and life.escort.reserved(npc.data): continue
		if life != null and life.funerals.reserved(npc.data): continue
		if life != null and life.home_visitors.reserved(npc.data): continue
		if life != null and life.property_links.reserved(npc.data): continue
		if life != null and life.workplace_staff.is_employee(npc.data):
			life.workplace_staff.record_hour(npc,clock_hour)
			continue
		# Shop contracts use 08:00–19:00; ordinary jobs retain their 09:00–17:00 gate.
		if clock_hour < 9 or clock_hour >= 17: continue
		if scheduled_work and (npc.data.get("employment","employed") != "employed" or life.operations.reserved(str(npc.data.get("uid",""))) or life.gatherings.reserved(int(npc.data.id))): continue
		if npc.move_mode in ["attack","flee","defend","down"] or int(npc.data.get("attack_target",-1)) != -1:
			continue
		if not scheduled_work and not fast_forward and (bool(npc.data.get("inside",false)) or npc.move_mode != "work"):
			continue
		_record_work(npc)

func _update_routines() -> void:
	var h: int = int(minute / 60.0)
	var inns: Array[Dictionary] = []
	if life!=null and h>=20 and h<23:
		inns = preload("res://scripts/life/WorldEditor.gd").public_inns(str(life_state.data.region_id))
	for npc in villagers:
		if life!=null and (life.leadership.represented(npc.data) or life.leadership.reserved(str(npc.data.get("uid","")))): continue
		if bool(npc.data.get("dead",false)) or npc.move_mode in ["attack","flee","defend","down"]:
			continue
		if life != null:
			if life.funerals.reserved(npc.data): continue
			if life.home_visitors.reserved(npc.data): continue
			if life.property_links.reserved(npc.data): continue
			if life.seasonal.route(npc): continue
			if int(npc.data.get("age",26))<18:
				npc.go_to(Vector2(float(npc.data.home_x)+40*sin(float(day)),float(npc.data.home_y)+50),"life_child")
				continue
			if life.escort.reserved(npc.data): continue
			if life.gatherings.reserved(int(npc.data.id)): continue
			if life.operations.reserved(str(life_state.data.region_id)+":"+str(int(npc.data.id))): continue
			var property: Dictionary = life_state.data.properties.get(npc.data.get("residence",str(life_state.data.region_id)+".home_"+str(int(npc.data.id))),{})
			if int(property.get("damage",0)) > 0:
				npc.go_to(Vector2(float(npc.data.home_x),float(npc.data.home_y)+140),"life_escape" if property.has("burn_until") else "life_shelter")
				continue
		# A recent worshipper must reach the meeting zone before normal work/home
		# scheduling is allowed to retarget the same NPC.
		if npc.move_mode=="worship_to_meeting": continue
		if npc.move_mode in ["life_call","life_meeting","life_escape","construction"]: continue
		if omens.reserved(npc):
			continue
		if npc == visitor or audience.has(npc) or pending_audience.has(npc) or npc.move_mode == "arriving":
			continue
		if life != null and life.shop_customers.contains(npc): continue
		if life != null and life.civic_links.route(npc): continue
		if life != null and not (npc.data.get("follower",false) and npc.data.get("task","") in ["Odun topla","Taş topla"]) and life.daily.route(npc): continue
		var home: Vector2 = Vector2(float(npc.data["home_x"]),float(npc.data["home_y"]))
		var workplace: Vector2 = Vector2(float(npc.data["work_x"]),float(npc.data["work_y"]))
		var i: int = int(npc.data["id"])
		var duty: String = str(npc.data["task"])
		var storm_force: float = float(climate.get("wind")) * maxf(float(climate.get("rain")),float(climate.get("snowfall")))
		if h>=20 and h<23 and storm_force<0.62 and not inns.is_empty() and bool(npc.data.get("likes_alcohol",npc.data.get("likes_tavern",posmod(i,4)==0))):
			var destination_inn: Dictionary = inns[posmod(i,inns.size())]
			var place := Vector2(float(destination_inn.x)+(i%3-1)*24.0,float(destination_inn.y)+65.0)
			var cell := Vector2i(int(place.x/32.0),int(place.y/32.0))
			if world.nav_grid!=null and world.nav_grid.is_in_boundsv(cell) and not world.nav_grid.is_point_solid(cell):
				npc.go_to(place,"tavern")
				continue
		if h >= 20 or h < 7 or storm_force >= 0.62:
			npc.go_to(home, "home")
		elif h < 8 + i % 3:
			npc.go_to(home + Vector2(8 + i % 4 * 8, 58), "morning")
		elif bool(npc.data["follower"]) and duty == "Odun topla":
			npc.go_to(world.work_site("Oduncu") + Vector2(i % 3 * 12, 0), "work")
		elif bool(npc.data["follower"]) and duty == "Taş topla":
			npc.go_to(Vector2(850 + i % 3 * 21,1060), "work")
		elif h < 17:
			if life != null and life.community.data().enabled and npc.data.get("employment","") == "unemployed": npc.go_to(world.market_spot(i),"market")
			else: npc.go_to(workplace, "work")
		elif h < 20:
			var gathering: Vector2 = life.social_groups.destination(npc.data) if life != null and life.community.data().enabled else Vector2.ZERO
			# Free evenings now distribute residents across the public square and
			# village benches. Jobs, ceremonies, escorts and all reservations won
			# priority checks above; this does not teleport or change ownership.
			var is_public_seat: bool = false
			if gathering == Vector2.ZERO:
				life.leisure.route(npc)
				continue
			npc.go_to(gathering,"market")
			npc.public_seat_requested = is_public_seat


func _simulate_social_life() -> void:
	# NPCs have real conversations in the market and spread remembered sermon words.
	for i in range(villagers.size()):
		var speaker: CagiVillager = villagers[i]
		if not speaker.visible or bool(speaker.data.get("dead",false)) or speaker.move_mode not in ["market","tavern"]:
			continue
		for j in range(i+1,villagers.size()):
			var listener: CagiVillager = villagers[j]
			if not listener.visible or bool(listener.data.get("dead",false)) or listener.move_mode not in ["market","tavern"]:
				continue
			if speaker.position.distance_to(listener.position) > 90.0:
				continue
			speaker.data["social_bond"] = mini(100,int(speaker.data.get("social_bond",0)) + 1)
			listener.data["social_bond"] = mini(100,int(listener.data.get("social_bond",0)) + 1)
			# Readers lend a physical copy to a different citizen; the new reader
			# reads it over the next day instead of instantly converting.
			if life!=null:
				life.doctrine.spread_between(speaker,listener)
				life.narrative.gossip(speaker,listener)
			var passed_book: bool = false
			var read_books: Dictionary = speaker.data.get("read_books",{})
			var listener_reads: Dictionary = listener.data.get("read_books",{})
			for known_id in read_books.keys():
				if listener_reads.has(str(known_id)):
					continue
				var inventory: Array = speaker.data.get("book_inventory",[])
				var pass_id: int = int(known_id)
				if not inventory.has(pass_id):
					continue
				inventory.erase(pass_id)
				speaker.data["book_inventory"] = inventory
				var new_inventory: Array = listener.data.get("book_inventory",[])
				new_inventory.append(pass_id)
				listener.data["book_inventory"] = new_inventory
				speaker.say("Bu kitabı sen de oku!",3.3)
				listener.say("Teşekkür ederim.",3.3)
				_event("%s kitabını %s'e ödünç verdi." % [speaker.data["name"],listener.data["name"]])
				passed_book = true
				break
			if passed_book:
				return
			var memories: Dictionary = speaker.data.get("word_memory",{})
			if not memories.is_empty():
				var remembered_word: String = str(memories.keys()[0])
				var listener_memory: Dictionary = listener.data.get("word_memory",{})
				if not listener_memory.has(remembered_word):
					listener_memory[remembered_word] = 1
					listener.data["word_memory"] = listener_memory
					listener.data["curiosity"] = mini(100,int(listener.data.get("curiosity",0)) + 1)
					speaker.say("Şu vaazda " + remembered_word + " duydum...",3.3)
					listener.say("İlginç, bunu araştıracağım.",3.3)
			elif (day + i + j) % 3 == 0:
				speaker.say("Bu yıl hasat nasıl olacak?",2.5)
				listener.say("Hava hiç belli değil.",2.5)
			return

func _try_sermon() -> void:
	if game_over or inside_home or v07_hub.visible or v08_panel.visible or _dialog_active() or sermon_step != -1:
		return
	if day < society.ban_until:
		_toast("Konsey vaaz iznini %d. güne kadar askıya aldı." % society.ban_until)
		return
	if conflict.active():
		_toast("Önce kavgayı bitir veya yatıştır.")
		return
	society.feedback.clear()
	var remaining: float = 360.0 - (_absolute_minutes()-last_sermon_at)
	if remaining > 0.0:
		_toast("Yeni vaaz için %d saat %d dakika bekle." % [int(remaining/60.0),int(remaining)%60])
		return
	last_sermon_at = _absolute_minutes()
	sermon_count += 1
	sermon_step = -2
	sermon_speech_count = 0
	sermon_listening_seconds = 0.0
	sermon_left_count = 0
	sermon_status_refresh = 0.0
	sermon_session_gains.clear()
	sermon_trust_baselines.clear()
	gathering_time = 7.0
	var stage_position: Vector2 = world.stage_speaker_position()
	if player.position.distance_to(stage_position)<=110 and preload("res://scripts/life/InteractionResolver.gd").clear_path(self,stage_position):
		player.position = stage_position
		player.facing = 0
	player.sermon_locked = true
	audience.clear()
	pending_audience.clear()
	var rain: float = float(climate.get("rain"))
	var snow: float = float(climate.get("snowfall"))
	var wind: float = float(climate.get("wind"))
	var limit: int = clampi(2+int(fame/18)+int(sermon_count/8),2,10)
	var reach: float = 330.0+minf(250.0,float(fame)*3.0)
	for npc in villagers:
		if int(npc.data.get("age",26))<15: continue
		if bool(npc.data.get("dead",false)):
			continue
		if not npc.visible or npc.move_mode == "down":
			society.feedback.append("%s: evinde veya dinleniyor." % npc.data["name"])
			continue
		if _sermon_person_busy(npc):
			society.feedback.append("%s: işi, görevi veya randevusu nedeniyle gelemiyor." % npc.data["name"])
			continue
		if npc.position.distance_to(player.position) > reach:
			society.feedback.append("%s: vaazı duyacak kadar yakın değil." % npc.data["name"])
			continue
		var chance: int = V07_SOCIAL.sermon_chance(npc.data,sermon_count,fame,day,rain,snow,wind,_season(),int(minute/60.0))
		chance = clampi(chance+(5 if society.permit else 0),0,99)
		var roll: int = posmod(int(npc.data["id"])*47+day*23+sermon_count*37+int(npc.data["sermons"])*13,100)
		var reason: String = "ilgi, güven ve şüphe dengesi"
		if rain > 0.3 or snow > 0.3:
			reason = "kötü hava katılımı azaltıyor"
		elif npc.data["job"] == "Çiftçi" and int(minute/60.0) in range(9,17):
			reason = "çalışma saati"
		if pending_audience.size() >= limit:
			reason = "bu vaazın dinleyici sınırı doldu"
		society.feedback.append("%s: katılım %%%d · %s" % [npc.data["name"],chance,reason])
		if roll < chance and pending_audience.size() < limit:
			npc.data["sermon_delay"] = 2.0+float(int(npc.data["id"])%5)*2.6
			pending_audience.append(npc)
	_event("%d. vaaz başladı. %d kişi uzaktan ilgilendi; dinleyenler zamanla gelecek." % [sermon_count,pending_audience.size()])
	_show_choices("VAAZ BAŞLIYOR","İnsanlar işini bırakmak zorunda değil. Merak edenler yavaş yavaş yaklaşabilir.",[])
	_toast("Vaaz başlıyor. Yalnızca kendi sözlerini söyleyeceksin.")

func _sermon_person_busy(npc: CagiVillager) -> bool:
	if not is_instance_valid(npc) or bool(npc.data.get("dead",false)):
		return true
	if npc.move_mode in ["work","shop_visit","worship","worship_to_meeting"]: return true
	if npc == visitor or npc.move_mode in ["attack","defend","flee","down","life_call","life_meeting","life_operation","construction"]:
		return true
	if omens != null and omens.reserved(npc):
		return true
	if life == null:
		return false
	var uid: String = str(npc.data.get("uid",str(life_state.data.region_id)+":"+str(npc.data.get("id",-1))))
	return life.operations.reserved(uid) or life.gatherings.reserved(int(npc.data.id)) or life.escort.reserved(npc.data) or life.funerals.reserved(npc.data) or life.home_visitors.reserved(npc.data) or life.property_links.reserved(npc.data)

func _sermon_goal(npc: CagiVillager, ordinal: int) -> Vector2:
	for attempt in range(12):
		var number := ordinal+attempt
		var angle: float = float(number)*2.39996
		var radius: float = 67.0 + float(number%3)*16.0
		var target := player.position+Vector2(cos(angle)*radius,sin(angle)*radius*0.75+17.0)
		var cell := Vector2i(int(target.x/32.0),int(target.y/32.0))
		if world.nav_grid==null or not world.nav_grid.is_in_boundsv(cell) or world.nav_grid.is_point_solid(cell):
			continue
		if npc.position.distance_to(target)<24.0 or not world.find_route(npc.position,target).is_empty():
			return target
	return Vector2(-1,-1)

func _sermon_status() -> String:
	var travelling: int = 0
	for person in pending_audience:
		if is_instance_valid(person) and person.move_mode == "listening": travelling += 1
	var candidate: int = maxi(0,pending_audience.size()-travelling)
	var status := "Söz %d · Aday %d · Yolda %d · Dinliyor %d · Ayrıldı %d" % [sermon_speech_count,candidate,travelling,audience.size(),sermon_left_count]
	if pending_audience.is_empty() and audience.is_empty():
		status += "\nKatılan yok: mesafe, boş vakit, hava ve ilgi etkili. Ayrıntı için üzerine gel."
	if choice_subtext != null:
		choice_subtext.tooltip_text = "\n".join(society.feedback)
	return status

func _show_sermon_choices() -> void:
	if sermon_step < 0:
		return
	var message := _sermon_status() + " · Vaazı Bitir ile tamamla."
	_show_choices("SERBEST VAAZ",message,[])
	_set_free_sermon_visible(true)
	free_sermon_button.disabled = false

func _v07_arrivals(delta: float) -> void:
	if sermon_step == -1:
		return
	if sermon_step >= 0:
		sermon_listening_seconds += delta
		sermon_status_refresh += delta
		if sermon_status_refresh >= 0.5 and choice_panel != null and choice_panel.visible:
			sermon_status_refresh = 0.0
			choice_subtext.text = _sermon_status() + " · İstediğinde Vaazı Bitir."
	for i in range(pending_audience.size()-1,-1,-1):
		var npc: CagiVillager = pending_audience[i]
		if not is_instance_valid(npc) or bool(npc.data.get("dead",false)) or not npc.visible:
			pending_audience.remove_at(i)
			sermon_left_count += 1
			continue
		if _sermon_person_busy(npc):
			pending_audience.remove_at(i)
			sermon_left_count += 1
			continue
		var rain: float = float(climate.get("rain"))
		var snow: float = float(climate.get("snowfall"))
		if rain >= 0.70 or snow >= 0.70:
			if not bool(npc.data.get("follower",false)):
				pending_audience.remove_at(i)
				sermon_left_count += 1
				if npc.move_mode == "listening": npc.go_to(npc.position,"routine")
				continue
		var delay: float = float(npc.data.get("sermon_delay",0.0))-delta
		npc.data["sermon_delay"] = delay
		if delay > 0.0:
			continue
		if npc.move_mode != "listening":
			var destination_pos: Vector2 = _sermon_goal(npc,audience.size()+i)
			if destination_pos.x < 0.0:
				pending_audience.remove_at(i)
				sermon_left_count += 1
				society.feedback.append("%s: uygun yürünebilir dinleme noktası yok." % npc.data["name"])
				continue
			npc.go_to(destination_pos,"listening")
		if npc.position.distance_to(npc.destination) < 25.0 and npc.position.distance_to(player.position) < 130.0:
			audience.append(npc)
			pending_audience.remove_at(i)
			npc.say("Dinleyelim bakalım...",3.0)
	# A long sermon can bore real listeners; never teleport anyone away.
	if sermon_step >= 0 and (sermon_listening_seconds > 48.0 or sermon_speech_count >= 6):
		for i in range(audience.size()-1,-1,-1):
			var listener: CagiVillager = audience[i]
			if bool(listener.data.get("follower",false)):
				continue
			var patience: int = int(listener.data.get("interest",0)) + int(listener.data.get("trust",0))/2
			if patience < 75 and posmod(int(listener.data.get("id",0))+sermon_speech_count+int(sermon_listening_seconds/15.0),4)==0:
				listener.say("Biraz uzun sürdü...",2.5)
				listener.go_to(Vector2(float(listener.data["home_x"]),float(listener.data["home_y"])),"leaving")
				audience.remove_at(i)
				sermon_left_count += 1
	# NPCs can leave if rain intensifies after a sermon has begun.
	var current_rain: float = float(climate.get("rain"))
	var current_snow: float = float(climate.get("snowfall"))
	if current_rain >= 0.78 or current_snow >= 0.82:
		for i in range(audience.size()-1,-1,-1):
			var person: CagiVillager = audience[i]
			if bool(person.data.get("follower",false)):
				continue
			if posmod(int(person.data["id"])+day,3) == 0:
				continue
			person.go_to(world.home_door(int(person.data["id"])),"home")
			audience.remove_at(i)
			sermon_left_count += 1

func _choose_sermon(index: int) -> void:
	var chosen_sentence: String = str(choice_buttons[index].text).substr(3)
	var mentions: Array[Dictionary] = SACRED.scan(chosen_sentence)
	_speak_sermon(chosen_sentence)
	_set_free_sermon_visible(false)
	var strong: int = 0
	var left_count: int = 0
	var next_audience: Array[CagiVillager] = []
	for npc in audience:
		var npc_trait: String = str(npc.data["trait"])
		var sacred_reaction: Dictionary = _apply_sacred_language(npc,mentions)
		var bonus: int = int(sacred_reaction["interest"])

		if index == 0 and npc_trait in ["yardımsever", "cömert", "pragmatik"]: bonus = 6
		if index == 1 and npc_trait in ["meraklı", "şüpheci", "cesur"]: bonus = 5
		if index == 2 and npc_trait in ["gelenekçi", "şüpheci"]: bonus = -7
		var variability: int = (int(npc.data["id"]) * 7 + sermon_count * 11 + sermon_step * 9) % 7
		var gain: int = 1 + variability + bonus
		npc.data["interest"] = clampi(int(npc.data["interest"]) + maxi(0, gain), 0, 100)
		npc.data["trust"] = clampi(int(npc.data["trust"]) + int(gain / 2), 0, 100)
		if gain < 0:
			npc.data["doubt"] = clampi(int(npc.data["doubt"]) + 5, 0, 100)
			npc.say("Katılmıyorum!")
			if (int(npc.data["id"]) + sermon_step) % 2 == 0:
				npc.go_to(Vector2(float(npc.data["home_x"]),float(npc.data["home_y"])), "leaving")
				left_count += 1
				continue
		else:
			if gain > 7:
				npc.say("İlginç sözler...")
				strong += 1
			elif gain > 2:
				npc.say("Dinliyorum.")
		next_audience.append(npc)
	audience = next_audience
	activity = "Vaazın %d. bölümünde %d kişi etkilendi, %d kişi ayrıldı." % [sermon_step + 1, strong, left_count]
	_event(activity)
	sermon_step += 1
	if sermon_step < 3:
		_show_sermon_choices()
	else:
		_finish_sermon()

func _finish_sermon() -> void:
	if sermon_step == -1:
		return
	if life!=null: life.doctrine.after_sermon(audience)
	if life!=null and not audience.is_empty():
		life.social_groups.initialize()
		life.politics.after_sermon(audience)
		life.narrative.on_sermon(audience)
		life.leadership.event("sermon:"+str(sermon_count),"sermon")
		life.history.record("sermon:"+str(sermon_count),"Vaaz tamamlandı",str(audience.size())+" kişi sonuna kadar dinledi.","belief")
		for listener in audience:
			life.consequences.observe("sermon",str(listener.data.uid),"sermon:"+str(sermon_count)+":"+str(listener.data.uid),{"heard":true,"title":"Vaazdaki farklı yorum"})
	for npc in audience:
		npc.data["sermons"] = int(npc.data["sermons"]) + 1
	fame = clampi(fame+1+audience.size()/2,0,100)
	respect = clampi(respect+(1 if not audience.is_empty() else 0),0,100)
	pending_audience.clear()
	sermon_step = -1
	sermon_session_gains.clear()
	sermon_trust_baselines.clear()
	sermon_speech_count = 0
	sermon_listening_seconds = 0.0
	player.sermon_locked = false
	choice_panel.visible = false
	_set_free_sermon_visible(false)
	_event("Vaaz tamamlandı. Kalan dinleyici: %d. Köylüler seni daha iyi tanıyor." % audience.size())
	_collect_donations()
	if story_step == 2:
		_advance_story("vaaz")
	elif story_step == 5 and sermon_count >= 2:
		_event("Köy konseyi, büyüyen topluluğunu resmen sorgulamaya başladı.")
		suspicion += 4
		_advance_story("konsey")
		var council: Dictionary = FANTASY_EVENTS.EVENTS[5].duplicate(true)
		active_world_event = council
		dialog_mode = "world_event"
		var council_choices: Array = []
		for option in council["choices"]:
			council_choices.append(str(option["label"]))
		_show_choices("KÖY KONSEYİ · İTİRAZ",str(council["body"]),council_choices)
	audience.clear()
	_queue_next_visitor()
	_update_routines()
	_toast("Vaaz bitti. Sonuçları ve yakınlaşan köylüleri izle.")

func _collect_donations() -> void:
	var collectors: int = 0
	for npc in villagers:
		if bool(npc.data["follower"]) and npc.data["task"] == "Bağış topla": collectors += 1
	if collectors == 0: return
	var raised: int = 0
	for npc in villagers:
		if not bool(npc.data["follower"]) and int(npc.data["interest"]) > 33:
			if (int(npc.data["id"]) + sermon_count) % 4 == 0 and int(npc.data["money"]) > 2:
				npc.data["money"] = int(npc.data["money"]) - 1
				raised += 1
	coins += raised
	_event("Gönüllü bağış: +%d altın; herkes bağış yapmadı." % raised)

func _queue_next_visitor() -> void:
	var h: int = int(minute / 60.0)
	if h >= 20 or h < 7: return
	if visitor != null or sermon_count < 2: return
	var candidates: Array[CagiVillager] = []
	for npc in villagers:
		if int(npc.data.get("age",26))<15: continue
		if not bool(npc.data.get("dead",false)) and npc.move_mode != "down" and int(npc.data.get("attack_target",-1)) == -1 and not bool(npc.data["follower"]) and int(npc.data["sermons"]) >= 2 and int(npc.data["interest"]) >= 31:
			candidates.append(npc)
	if candidates.is_empty(): return
	candidates.sort_custom(func(a: CagiVillager, b: CagiVillager) -> bool:
		return int(a.data["interest"]) + int(a.data["trust"]) > int(b.data["interest"]) + int(b.data["trust"]))
	visitor = candidates[0]
	visitor.go_to(player.position + Vector2(36, 28), "arriving")
	visitor.say("Bir şey sorabilir miyim?", 8.0)
	_event("%s seninle özel olarak konuşmak için geliyor." % visitor.data["name"])

func _start_visitor_dialog() -> void:
	if visitor == null: return
	visitor.data["visits"] = int(visitor.data["visits"]) + 1
	dialog_mode = "visitor"
	var name_text: String = str(visitor.data["name"])
	var preface: String = "%s (%s) seni sorguluyor: 'Sözlerini duydum. Neden sana güvenmeliyim?'" % [name_text, visitor.data["job"]]
	if int(visitor.data["interest"]) > 60:
		preface = "%s: 'Vaazlarını dinledim. Belki topluluğunuza katılmalıyım. Bana yer var mı?'" % name_text
	_show_choices("KÖYLÜ SENİNLE KONUŞUYOR", preface, ["Dürüstçe anlat; soru sormasını sağla", "Sorununu dinle; birlikte çözüm ara", "İnanç için hemen bağlılık talep et"])

func _choose_visitor(index: int) -> void:
	if visitor == null: return
	var n: CagiVillager = visitor
	var gain: int = int([11, 15, -7][index])
	n.data["trust"] = clampi(int(n.data["trust"]) + gain, 0, 100)
	n.data["interest"] = clampi(int(n.data["interest"]) + (6 if index != 2 else -4), 0, 100)
	if index == 2: n.data["doubt"] = clampi(int(n.data["doubt"]) + 11, 0, 100)
	var joined: bool = int(n.data.get("age",26))>=15 and int(n.data["interest"]) >= 50 and int(n.data["trust"]) >= 36 and int(n.data["doubt"]) < 54
	if joined:
		if not bool(n.data.get("follower",false)):
			omens.record_event("follower_join",{},_absolute_minutes(),true)
		n.data["follower"] = true
		n.data["loyalty"] = maxi(40,int(n.data.get("loyalty",25)))
		n.data["task"] = "Serbest"
		_v07_apply_outfit()
		n.say("Seninle yürüyeceğim!", 6.0)
		_event("YENİ MÜRİDİNİZ OLDU: %s · %s" % [n.data["name"], n.data["job"]])
		_advance_story("murat")
		_toast("YENİ MÜRİDİNİZ OLDU: " + str(n.data["name"]), 5.0)
	else:
		n.say("Bunu düşüneceğim.", 5.0)
		_event("%s konuşmadan sonra ayrıldı; kararını henüz vermedi." % n.data["name"])
	n.go_to(Vector2(float(n.data["home_x"]),float(n.data["home_y"])), "routine")
	selected = n
	visitor = null
	dialog_mode = ""
	choice_panel.visible = false
	_update_routines()
	_update_follower_list()

func _dialog_active() -> bool:
	return dialog_mode != ""

func _show_choices(heading: String, body: String, choices: Array) -> void:
	_set_free_sermon_visible(false)
	choice_panel.visible = true
	choice_heading.text = heading
	choice_subtext.text = body
	for i in range(choice_buttons.size()):
		choice_buttons[i].visible = i < choices.size()
		if i < choices.size(): choice_buttons[i].text = "%d. %s" % [i + 1, choices[i]]

func _choice_pressed(index: int) -> void:
	if dialog_mode == "world_event":
		_choose_world_event(index)
	elif dialog_mode == "visitor":
		_choose_visitor(index)
	elif sermon_step >= 0:
		_choose_sermon(index)

func _talk(target: CagiVillager = null) -> void:
	if _dialog_active() or sermon_step != -1:
		return
	var closest: CagiVillager
	var best: float = 65.0
	for npc in villagers:
		if not conflict.available(npc) or int(npc.data.get("attack_target",-1)) != -1:
			continue
		if life != null and not life.requests.nearby(npc):
			continue
		var distance: float = npc.position.distance_to(player.position)
		if distance < best:
			best = distance
			closest = npc
	if target != null:
		if not conflict.available(target) or target.position.distance_to(player.position)>=65: return
		if life != null and not life.requests.nearby(target): return
		closest = target
	if closest == null:
		_toast("Yakınında konuşacak kimse yok.")
		return
	selected = closest
	var npc_id: int = int(closest.data["id"])
	var npc_name: String = str(closest.data["name"])
	if life != null: life_state.data.known_people[str(closest.data.uid)] = true
	closest.data["social_bond"] = mini(100,int(closest.data.get("social_bond",0)) + 2)
	if story_step == 0:
		if not met_residents.has(npc_id):
			met_residents.append(npc_id)
			closest.say("Memnun oldum. Burada herkesin bir hikâyesi var.",5.0)
			_event("%s ile tanıştın (%d/2)." % [npc_name,met_residents.size()])
			if met_residents.size() >= 2:
				_advance_story("tanis")
		else:
			closest.say("Yine görüştük.",2.0)
		return
	if story_step == 1 and npc_id in [0,1] and not helped_residents.has(npc_id):
		if npc_id == 0:
			if wood < 3:
				_toast("Ahmet'e yardım için 3 odun gerek.")
				return
			wood -= 3
			wood += 2 # Ahmet is grateful and returns finished timber.
			closest.say("Sağ ol! İşlediğim iki odunu da sen al.",5.0)
		else:
			if coins < 5:
				_toast("Leyla'ya yardım için 5 altın gerek.")
				return
			coins -= 5
			closest.say("Bu parayla evdekilere ilaç alabileceğim.",5.0)
		helped_residents.append(npc_id)
		society.remember(closest,"help","İhtiyacım olduğunda bana yardım etti",4,"story:help")
		closest.data["trust"] = clampi(int(closest.data["trust"]) + 16,0,100)
		influence += 4
		_event("%s için somut bir yardım yaptın." % npc_name)
		_advance_story("yardim")
		return
	if stand_active and stand_book >= 0 and _v07_offer_book(closest):
		return
	if bool(closest.data["follower"]):
		_toast("%s: 'Dinliyorum. Bana görev verebilirsin.'" % npc_name)
		return
	if visitor == null:
		visitor = closest
		_start_visitor_dialog()

func _assign_task(task_name: String) -> void:
	if life != null and (not life.requests.known(follower_choice) or not life.requests.nearby(follower_choice)):
		_toast("Görevi tanıdığın müridine yüz yüze vermelisin.")
		return
	if follower_choice == null or not bool(follower_choice.data["follower"]):
		_toast("Önce mürit kazan ve yönetim çekmecesinden birini seç.")
		return
	follower_choice.data["task"] = task_name
	_event("%s görevlendirildi: %s" % [follower_choice.data["name"], task_name])
	_toast("Görev verildi: " + task_name)
	_update_routines()

func _build_shrine() -> void:
	if not meeting_built:
		if wood < 6 or stone < 2:
			_toast("İlk toplantı yeri: 6 odun, 2 taş gerek.")
			return
		wood -= 6
		stone -= 2
		meeting_built = true
		world.show_meeting_circle()
		_event("Köyde ilk açık toplantı yeri inşa edildi!")
		_toast("Toplantı alanı kuruldu. Şimdi gönüllüler kazan.",5.0)
		_advance_story("toplanti")
		return
	if shrine_built:
		_toast("Sunak zaten inşa edilmiş.")
		return
	if wood < 18 or stone < 12:
		_toast("Sunak için 18 odun ve 12 taş gerekiyor.")
		return
	wood -= 18
	stone -= 12
	shrine_built = true
	omens.record_event("shrine_built",{},_absolute_minutes(),true)
	world.show_altar()
	_event("İLK SUNAK İNŞA EDİLDİ.")
	_toast("İlk sunak tamamlandı!",5.0)

func _cycle_weather_preview() -> void:
	# Developer-only preview. Automatic seasonal weather returns the next game day.
	var choices: Array[String] = ["Açık","Bulutlu","Yağmurlu","Fırtına","Sis"]
	if _season() == "Kış":
		choices.append("Kar")
		choices.append("Kar fırtınası")
	var index: int = (choices.find(weather)+1) % choices.size()
	weather = choices[index]
	_toast("HAVA ÖNİZLEME: " + weather + " (geçiş zamanla olur)",4.0)
	_event("Hava testi: " + weather)
	_update_routines()

func _unhandled_key_input(event: InputEvent) -> void:
	if material_room != null:
		return
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if game_over: return
	if life != null and life.conversation_panel != null and life.conversation_panel.visible: return
	if life != null and life.village_map.visible: return
	if life != null and (life.panel.visible or life.quick.visible or life.journey.data().active): return
	if key_event.keycode == KEY_I and life != null:
		life.open("inventory")
		return
	if v08_panel.visible:
		if key_event.keycode == KEY_ESCAPE:
			_v08_action("close",{})
		return
	if v07_hub.visible:
		if key_event.keycode == KEY_ESCAPE:
			_close_v07()
		return
	if key_event.keycode == KEY_M and life != null:
		life.village_map.show_map()
		return
	if key_event.keycode == KEY_B:
		_open_v07(0)
		return
	if key_event.keycode == KEY_J:
		_open_v08()
		return
	if inside_home:
		if key_event.keycode == KEY_V and life != null: life.conversation_panel.open_chat()
		return
	match key_event.keycode:
		KEY_J:
			_open_v08()
		KEY_G:
			conflict.block()
		KEY_X:
			conflict.calm()
		KEY_B:
			_open_v07(0)
		KEY_T:
			_open_v07(1)
		KEY_R:
			_open_v07(2)
		KEY_H:
			_open_v07(3)
		KEY_Q:
			_v07_player_attack()
		KEY_V:
			_try_sermon()
		KEY_E:
			_hud_interact()
		KEY_F3:
			_cycle_weather_preview()
		KEY_F4:
			pass # Time skipping belongs to explicit sleep/travel actions, never a function key.
		KEY_ESCAPE:
			utility_popup.visible = false
			if dialog_mode != "":
				dialog_mode = ""
				visitor = null
				choice_panel.visible = false
		_:
			if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_3:
				if choice_panel.visible and _dialog_active():
					_choice_pressed(key_event.keycode - KEY_1)


func _unhandled_input(event: InputEvent) -> void:
	if material_room != null:
		return
	if game_over or inside_home or v07_hub.visible or v08_panel.visible or _dialog_active(): return
	if life != null and (life.panel.visible or life.quick.visible or life.village_map.visible or life.journey.data().active): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var at: Vector2 = get_canvas_transform().affine_inverse() * event.position
		var hit = null
		var best := INF
		for npc in villagers:
			if not npc.visible or npc.data.get("dead",false): continue
			if not Rect2(npc.position+Vector2(-20,-52),Vector2(40,58)).has_point(at): continue
			var distance: float = (npc.position+Vector2(0,-24)).distance_squared_to(at)
			if distance < best:
				best = distance
				hit = npc
		if hit != null:
			selected = hit
			_update_selected_detail()
			if life != null and life.requests.nearby(hit): life.quick.person(int(hit.data.id))
			else: _toast("Konuşmak için köylüye yaklaş; aranızda duvar olmamalı.")
			get_viewport().set_input_as_handled()

func _make_panel(p: Control, pos: Vector2, size: Vector2) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.position = pos
	card.size = size
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.075,0.102,0.105,0.92)
	box.border_color = Color("735c41")
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(0,0,0,0.5)
	box.shadow_size = 6
	card.add_theme_stylebox_override("panel", box)
	p.add_child(card)
	return card

func _label(parent: Node, txt: String, p: Vector2, dims: Vector2, fsize: int = 15, color: Color = CREAM) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.position = p
	l.size = dims
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", fsize)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _button(parent: Node, txt: String, p: Vector2, dims: Vector2, callback: Callable) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.position = p
	b.size = dims
	b.add_theme_font_size_override("font_size", 13)
	V08_SKIN.button(b)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _hud_hotkey(root: Control, pos: Vector2, size_xy: Vector2, action: Callable, hint: String) -> Button:
	var hit: Button = _button(root,"",pos,size_xy,action)
	hit.tooltip_text = hint
	for style_name in ["normal","pressed","focus","disabled"]:
		hit.add_theme_stylebox_override(style_name,StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover",V08_SKIN.panel(Color(0.45,0.26,0.14,0.25),V08_SKIN.GOLD_LIGHT,1))
	return hit

func _near_home_door() -> bool:
	var relative: Vector2 = player.position-home_pos
	return home_owned and relative.y >= 5 and relative.y <= 65 and absf(relative.x) <= 36

func _hud_interact() -> void:
	if life != null and life.interact(): return
	if _near_home_door():
		_v07_enter_home()
	else:
		_talk()

func _toggle_hud_settings() -> void:
	utility_popup.visible = not utility_popup.visible

func _hud_action(action: String) -> void:
	if life != null and (life.panel.visible or life.quick.visible or life.journey.data().active): return
	match action:
		"book": _open_v07(0)
		"cult": _open_v07(1)
		"spell": _open_v07(2)
		"home": _open_v07(3)
		"sermon": _try_sermon()
		"attack": _v07_player_attack()
		"talk": _hud_interact()
		"settings": _toggle_hud_settings()
		"zoom_in": hud_chrome.change_map_zoom(0.35)
		"zoom_out": hud_chrome.change_map_zoom(-0.35)
		"society": _open_v08()
		"objective":
			life.first_chapter.show_journal()
		"catalog":
			_open_v08()
			if v08_panel.visible:
				var objective: Dictionary = _hud_objective()
				v08_panel.tabs.current_tab = 5 if action == "catalog" else ((4 if objective.get("legacy",false) else 5) if objective.get("ritual",false) else 3)
	if v07_hub.visible or v08_panel.visible: utility_popup.visible = false

func _hud_objective() -> Dictionary:
	if life != null and life.first_chapter.data().done.size()<life.first_chapter.STEPS.size():
		return life.first_chapter.objective()
	if inherited_key_pending:
		return {"kind":"İLK GÖREV","title":"Baba yadigârı anahtar","detail":"Köy meydanının güneydoğusundaki eve git ve E ile anahtarı kullan.","ritual":false}
	var result: Dictionary = {"kind":"ANA GÖREV","title":story_label.text.trim_prefix("ANA GÖREV • "),"detail":story_info.text,"ritual":false}
	if omens == null: return result
	if omens.runner.active():
		var active: Dictionary = omens.runner.state
		var step: Dictionary = omens.runner.current_step()
		var phase: String = {"scheduled":"PLANLI AYİN","gathering":"TOPLANMA","performing":"AKTİF AYİN"}.get(active.status,"AYİN")
		var next_step: String = {"gather":"Toplanmayı tamamla","draw_symbol":"Şekli çiz","light_candles":"Mumları yak","wait":"Beklemeyi başlat","offer":"Adağı sun","sacrifice":"Kurban işlemini onayla"}.get(step.get("type",""),"Töreni incele")
		var detail: String = "Adım %d/%d · %s" % [int(active.index)+1,active.definition.steps.size(),next_step]
		if active.status == "scheduled":
			detail = "%d. gün %02d:00 · %d katılımcı" % [int(float(active.due)/1440.0)+1,int(float(active.due)/60.0)%24,active.participants.size()]
		elif active.has("wait_until"):
			detail = "Bekleniyor · %d dakika kaldı" % maxi(0,int(ceil(float(active.wait_until)-_absolute_minutes())))
		return {"kind":phase,"title":active.definition.name,"detail":detail+"\nAlana git; adımlar için ayini aç.","ritual":true}
	if omens.ritual.get("status","") in ["scheduled","gathering","performing"]:
		result = {"kind":"AKTİF RİTÜEL","title":"Topluluk ritüeli","detail":"Tören alanına git. J → Kehanet / Ritüel ekranından durumu izle.","ritual":true,"legacy":true}
	return result

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root: Control = Control.new()
	root.name = "Hud"
	root.size = Vector2(1280,720)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)
	weather_overlay = WEATHER_FX.new()
	root.add_child(weather_overlay)
	hud_chrome = V08_CHROME.new()
	root.add_child(hud_chrome)
	hud_chrome.action_requested.connect(_hud_action)
	# Data-only labels: Astra social and quest logic still writes these fields.
	top_time = _label(root,"",Vector2(500,12),Vector2(580,29),17,GOLD)
	top_status = _label(root,"",Vector2(500,38),Vector2(580,24),12,CREAM)
	left_stats = _label(root,"",Vector2(25,220),Vector2(240,236),14,CREAM)
	selected_detail = _label(root,"",Vector2(1015,144),Vector2(236,260),13,CREAM)
	story_label = _label(root,"ANA GÖREV",Vector2(29,551),Vector2(233,27),15,GOLD)
	story_info = _label(root,"",Vector2(29,585),Vector2(235,62),12,CREAM)
	event_feed = _label(root,"",Vector2(29,665),Vector2(234,31),12,CREAM)
	for item in [top_time,top_status,left_stats,selected_detail,story_label,story_info,event_feed]:
		item.visible = false
	respect_bar = ProgressBar.new()
	respect_bar.position = Vector2(172,429)
	respect_bar.size = Vector2(93,13)
	respect_bar.max_value = 100
	respect_bar.show_percentage = false
	respect_bar.visible = false
	root.add_child(respect_bar)
	follower_list = ItemList.new()
	follower_list.position=Vector2(1015,414)
	follower_list.size=Vector2(241,44)
	follower_list.item_selected.connect(_select_follower)
	follower_list.add_theme_stylebox_override("panel",V08_SKIN.panel(Color("14151a"),Color("80502b"),1))
	root.add_child(follower_list)
	follow_status = _label(root,"",Vector2(1015,468),Vector2(240,26),12,CREAM)
	follow_status.visible=false
	utility_popup=Control.new()
	utility_popup.position=Vector2(302,79)
	utility_popup.size=Vector2(672,410)
	root.add_child(utility_popup)
	_make_panel(utility_popup,Vector2.ZERO,Vector2(672,410))
	_button(utility_popup,"+1 SAAT",Vector2(12,12),Vector2(110,36),func(): _advance_time(60.0))
	_button(utility_popup,"+1 GÜN",Vector2(130,12),Vector2(110,36),func(): _advance_time(1440.0))
	buttons["speed"]=_button(utility_popup,"OYUN HIZI 1×",Vector2(251,12),Vector2(145,36),_change_speed)
	_button(utility_popup,"KAYDET",Vector2(410,12),Vector2(113,36),_save_game)
	_button(utility_popup,"YÜKLE",Vector2(535,12),Vector2(123,36),_load_game)
	buttons["construction"]=_button(utility_popup,"TOPLANTI YERİ",Vector2(12,64),Vector2(175,36),_build_shrine)
	buttons["construction"].clip_text = true
	_button(utility_popup,"ODUN TOPLA",Vector2(196,64),Vector2(111,36),func(): _assign_task("Odun topla"))
	_button(utility_popup,"TAŞ TOPLA",Vector2(315,64),Vector2(111,36),func(): _assign_task("Taş topla"))
	_button(utility_popup,"BAĞIŞ TOPLA",Vector2(432,64),Vector2(112,36),func(): _assign_task("Bağış topla"))
	_button(utility_popup,"DİNLEN",Vector2(550,64),Vector2(110,36),func(): _assign_task("Serbest"))
	_label(utility_popup,"MÜRİTLER · Görev vermek için seç",Vector2(16,116),Vector2(305,24),13,GOLD)
	follower_list.reparent(utility_popup)
	follower_list.position = Vector2(16,148)
	follower_list.size = Vector2(300,122)
	selected_detail.reparent(utility_popup)
	selected_detail.position = Vector2(336,116)
	selected_detail.size = Vector2(320,240)
	selected_detail.visible = true
	left_stats.reparent(utility_popup)
	left_stats.position = Vector2(16,280)
	left_stats.size = Vector2(300,112)
	left_stats.add_theme_font_size_override("font_size",11)
	left_stats.visible = true
	_button(utility_popup,"KAPAT",Vector2(554,365),Vector2(104,30),_toggle_hud_settings)
	_button(utility_popup,"HARİTA",Vector2(304,365),Vector2(72,30),func(): life.village_map.show_map(); utility_popup.visible = false)
	_button(utility_popup,"MATERYAL",Vector2(382,365),Vector2(88,30),_open_material_room)
	_button(utility_popup,"GÖRSEL",Vector2(475,365),Vector2(74,30),_open_visual_settings)
	utility_popup.visible=false
	buttons["sermon"] = hud_chrome.actions.sermon
	choice_panel=_make_panel(root,Vector2(309,251),Vector2(661,357))
	choice_heading=_label(root,"VAAZ",Vector2(332,264),Vector2(615,36),18,GOLD)
	choice_subtext=_label(root,"",Vector2(332,305),Vector2(615,48),14,CREAM)
	free_sermon_caption=_label(root,"KENDİ SÖZLERİNİ YAZ",Vector2(334,350),Vector2(600,25),13,GOLD)
	free_sermon_input=TextEdit.new()
	free_sermon_input.position=Vector2(336,382)
	free_sermon_input.size=Vector2(609,153)
	free_sermon_input.placeholder_text="Köy halkına söylemek istediğin sözleri kendi cümlelerinle yaz..."
	free_sermon_input.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	root.add_child(free_sermon_input)
	V08_SKIN.edit(free_sermon_input,true)
	free_sermon_button=_button(root,"SÖZLERİMİ SÖYLE",Vector2(336,547),Vector2(388,39),_choose_free_sermon)
	voice_button=_button(root,"SES: AÇIK",Vector2(740,547),Vector2(206,39),_toggle_voice)
	announcement_button=_button(root,"TOPLANTI / ZİKİR DUYUR",Vector2(336,590),Vector2(295,30),func():
		if life != null: life.open("gatherings"))
	sermon_finish_button=_button(root,"VAAZI BİTİR",Vector2(647,590),Vector2(299,30),_end_sermon_by_player)
	_set_free_sermon_visible(false)
	for i in range(3):
		var option: Button=_button(root,"",Vector2(336,380+i*53),Vector2(609,45),_choice_pressed.bind(i))
		choice_buttons.append(option)
		option.visible=false
	choice_panel.visible=false
	choice_heading.visible=false
	choice_subtext.visible=false
	info_toast = hud_chrome.toast_label
	_update_follower_list()
	v07_hub=V07_HUB.new()
	ui.add_child(v07_hub)
	v07_hub.connect("action_requested",Callable(self,"_v07_action"))
	v07_home=V07_HOME.new()
	ui.add_child(v07_home)
	v07_home.connect("home_action",Callable(self,"_v07_home_action"))


func _open_visual_settings() -> void:
	if visual_settings_panel == null:
		visual_settings_panel = preload("res://scripts/ui/VisualSettingsPanel.gd").new()
		ui.add_child(visual_settings_panel)
		visual_settings_panel.setting_applied.connect(_apply_visual_settings)
		visual_settings_panel.closed.connect(func(): visual_settings_panel.hide())
	visual_settings_panel.show()
	utility_popup.hide()

func _apply_visual_settings(options: Dictionary) -> void:
	visual_settings = VISUAL_OPTIONS.sanitize(options)
	_refresh_environment()

func _open_material_room() -> void:
	if material_room != null or _dialog_active() or sermon_step != -1 or conflict.active():
		_toast("Önce konuşmayı, vaazı veya çatışmayı bitir.")
		return
	material_hidden_items.clear()
	for child in ui.get_children():
		if child is CanvasItem:
			material_hidden_items[child] = child.visible
			child.visible = false
	material_room = preload("res://scenes/MaterialTestRoom.tscn").instantiate()
	ui.add_child(material_room)
	material_room.closed.connect(_close_material_room)
	player.sermon_locked = true

func _close_material_room() -> void:
	for child in material_hidden_items:
		if is_instance_valid(child): child.visible = bool(material_hidden_items[child])
	material_hidden_items.clear()
	material_room = null
	utility_popup.visible = false
	player.sermon_locked = inside_home or sermon_step != -1 or game_over

func _change_speed() -> void:
	if speed_multiplier == 1.0: speed_multiplier = 4.0
	elif speed_multiplier == 4.0: speed_multiplier = 12.0
	else: speed_multiplier = 1.0
	buttons["speed"].text = "OYUN HIZI %d×" % int(speed_multiplier)

func _update_all_ui() -> void:
	var hour: int = int(minute / 60.0)
	var mins: int = int(minute) % 60
	top_time.text = "%d. GÜN  ·  %02d:%02d  ·  %s" % [day, hour, mins, _season()]
	var wet: int = roundi(float(climate.get("wetness"))*100.0)
	var snow: int = roundi(float(climate.get("snow_cover"))*100.0)
	var rain: int = roundi(float(climate.get("rain"))*100.0)
	var wind: int = roundi(float(climate.get("wind"))*100.0)
	top_status.text = "%s · Yağmur %d%% · Rüzgâr %d%% · Islak %d%% · Kar %d%%" % [weather,rain,wind,wet,snow]
	if life!=null: top_status.text = life.seasonal.hud_text()+" · "+weather
	_update_story_ui()
	var follower_count: int = 0
	var inside_count: int = 0
	var working_count: int = 0
	var market_count: int = 0
	for npc in villagers:
		if bool(npc.data["follower"]): follower_count += 1
		if bool(npc.data.get("inside",false)): inside_count += 1
		elif npc.move_mode == "work": working_count += 1
		elif npc.move_mode == "market": market_count += 1
	left_stats.text = "İnanç: %s\nMürit: %d / %d · Yaş: %d\nCan: %d  Mana: %d  Güç: %d\nAltın: %d · Odun: %d · Taş: %d\nSaygınlık: %d · Ün: %d · Korku: %d\nEtki: %d · Şüphe: %d" % [belief_name, follower_count, villagers.size(), player_age, player_hp, mana, stamina, coins, wood, stone, respect, fame, fear, influence, suspicion]
	if inherited_key_on_ring:
		left_stats.text += "\nAnahtarlık: Baba yadigârı anahtar"
	respect_bar.value = respect
	var cooldown: float = 360.0 - (_absolute_minutes() - last_sermon_at)
	buttons["sermon"].disabled = cooldown > 0.0 or sermon_step != -1
	buttons["sermon"].tooltip_text = "Vaaz için %d saat %d dakika bekle" % [int(cooldown / 60.0),int(cooldown)%60] if cooldown > 0.0 else "V · Serbest vaaz"
	event_feed.text = "\n".join(event_log.slice(maxi(0,event_log.size() - 5),event_log.size()))
	_update_selected_detail()
	if follower_choice != null:
		follow_status.text = "Seçili: %s · %s" % [follower_choice.data["name"],follower_choice.data["task"]]
	else: follow_status.text = "Henüz müridin yok; önce vaaz ver."
	# Keep the overlay visible only while a sermon/dialog is active.
	var showing: bool = choice_panel.visible
	choice_heading.visible = showing
	choice_subtext.visible = showing
	for b in choice_buttons:
		if not showing: b.visible = false
	if hud_chrome != null:
		var dots: Array=[]
		for citizen in villagers:
			if citizen.visible and not bool(citizen.data.get("dead",false)):
				dots.append(citizen.position)
		var person: Dictionary=selected.data if selected!=null else {}
		if life != null and selected != null and not life.requests.known(selected): person = {}
		var note: String=_safe_player_message(event_log[event_log.size()-1]) if not event_log.is_empty() else "Karakuyu seni bekliyor."
		var stats: Dictionary={"day":day,"hour":hour,"minute":mins,"season":_season(),"weather":weather,
			"region":life_catalog.entries.get(life_state.data.region_id,{}).get("name","Karakuyu"),
			"player_name":founder_display_name,"player_rank":life.career.rank_name() if life!=null else "Köylü","player_texture":preload("res://scripts/CharacterVisual.gd").texture(preload("res://scripts/CharacterVisual.gd").PLAYER_PROFILE),
			"temperature":life.seasonal.hud_text() if life!=null else "","rain":rain,"wind":wind,"wet":wet,"age":player_age,"belief":belief_name,
			"hp":player_hp,"mana":mana,"stamina":stamina,"wood":wood,"stone":stone,"coins":coins,
			"respect":respect,"fame":fame,"fear":fear,"influence":influence,"followers":follower_count,
			"citizen_texture":selected.sprite.texture if selected != null else null,
			"quest":story_label.text,"quest_desc":story_info.text,"last_event":note,"objective":_hud_objective(),
			"follower_name":str(follower_choice.data["name"]) if follower_choice!=null else "Yok"}
		hud_chrome.call("update_view",stats,person,player.position,dots)
		if life != null and not str(life.leadership.data().represented_by_player).is_empty():
			hud_chrome.founder_name.text = str(life.leadership.data().name)
		hud_chrome.actions.talk.text = "E · EVE GİR" if _near_home_door() else "E · KONUŞ"

func _event(message: String) -> void:
	event_log.append(message)
	if event_log.size() > 40: event_log.pop_front()
	if info_toast != null: _toast(message,4.5)

func _safe_player_message(message: String) -> String:
	if society!=null and life!=null and v08_panel!=null:
		return v08_panel.privacy_text(society,message)
	return message

func _toast(message: String, seconds: float = 3.4) -> void:
	var display_message: String = _safe_player_message(message)
	if inside_home and v07_home != null and v07_home.visible:
		v07_home.call("_set_status",display_message)
	if v07_hub != null and v07_hub.visible:
		v07_hub.report.text = display_message
		return
	if life != null and life.panel != null and life.panel.visible:
		life.panel.notice.text = display_message
		return
	if inside_home and v07_home != null and v07_home.visible:
		v07_home.call("_set_status",display_message)
		return
	if v08_panel != null and v08_panel.visible:
		v08_panel.notice.text = display_message
		return
	info_toast.text = display_message
	info_toast.visible = true
	toast_time = seconds

func _update_selected_detail() -> void:
	if selected == null:
		selected_detail.text = "NPC'ye tıklayarak kişiliğini ve geçimini öğren.\n\nHer köylünün işi, parası, şüphesi ve güveni var."
		return
	var d: Dictionary = selected.data
	if life != null and not life.requests.known(selected):
		selected_detail.text = "Tanımadığın köylü · Yaklaşıp tanış."
		return
	selected_detail.text = "%s · %d yaş · %s\n%s | %s\nHP: %d/100 · Korku: %d\nİlgi %d · Güven %d\nŞüphe %d · Öfke %d\nSadakat %d · %s\nOkuduğu kitap: %d\n%s" % [d["name"],int(d["age"]),str(d.get("job","")),str(d.get("trait","")), "ÖLDÜ" if bool(d.get("dead",false)) else selected.move_mode, int(d.get("hp",100)),int(d.get("fear",0)),int(d.get("interest",0)),int(d.get("trust",0)),int(d.get("doubt",0)),int(d.get("anger",0)),int(d.get("loyalty",0)),V07_SOCIAL.loyalty_stage(d),d.get("read_books",{}).size(),"MÜRİT" if bool(d.get("follower",false)) else "Bağımsız"]

func _update_follower_list() -> void:
	if follower_list == null: return
	follower_list.clear()
	follow_ids.clear()
	for npc in villagers:
		if bool(npc.data["follower"]) and not bool(npc.data.get("dead",false)):
			if life != null and not life.requests.known(npc): continue
			follow_ids.append(int(npc.data["id"]))
			follower_list.add_item("%s · %s" % [npc.data["name"], V07_SOCIAL.loyalty_stage(npc.data)])
	if follower_choice != null and not bool(follower_choice.data["follower"]): follower_choice = null
	if follower_choice != null and life != null and not life.requests.known(follower_choice): follower_choice = null
	if follower_choice == null and not follow_ids.is_empty():
		follower_choice = villagers[follow_ids[0]]
		follower_list.select(0)

func _select_follower(index: int) -> void:
	if index >= 0 and index < follow_ids.size():
		follower_choice = villagers[follow_ids[index]]
		selected = follower_choice

func _save_game() -> void:
	if game_over:
		_toast("Öldün. Son kaydı yüklemen gerek.")
		return
	if life != null:
		var leader_profile: Dictionary=life.operations.profile(str(life.leadership.data().represented_by_player))
		if not leader_profile.is_empty():
			leader_profile.hp=player_hp
			leader_profile.age=player_age
		life.capture_home()
		life.regions.capture_current()
	var records: Array = []
	for npc in villagers:
		var d: Dictionary = npc.data.duplicate(true)
		d["x"] = npc.position.x
		d["y"] = npc.position.y
		records.append(d)
	var save: Dictionary = {"version":1,"day":day,"minute":minute,"speed":speed_multiplier,
		"last_sermon_at":last_sermon_at,"sermon_count":sermon_count,
		"wood":wood,"stone":stone,"coins":coins,"shrine":shrine_built,
		"player_x":player.position.x,"player_y":player.position.y,
		"belief":belief_name,"player_display_name":founder_display_name,
		"inherited_key_pending":inherited_key_pending,"inherited_key_on_ring":inherited_key_on_ring,
		"villagers":records,"journal":event_log,
		"archived_v03_residents":archived_v03_residents,
		"active_world_event":active_world_event,"event_dialog_active":dialog_mode == "world_event",
		"influence":influence,"suspicion":suspicion,"last_event_day":last_event_day,"voice_enabled":voice_enabled,
		"first_chapter":first_chapter_state.duplicate(true),
		"story_step":story_step,"met_residents":met_residents,"helped_residents":helped_residents,
		"sermon_history":sermon_history,"meeting_built":meeting_built,
		"climate_v06":climate.call("snapshot"),"v07":_v07_snapshot(),
		"v08":society.snapshot(),"conflict_v08":conflict.snapshot(),"omens":omens.snapshot(),"life":life_state.snapshot()}
	if not SAVE_SLOTS.safe_path(active_save_path) or SAVE_STORE.write(active_save_path,save) != OK:
		_toast("Kayıt başarısız; önceki kayıt korundu.")
		return
	_toast("Oyun kaydedildi: Godot user://")
	_event("Oyun kaydedildi.")

func _load_game() -> void:
	if life != null and life.visits != null: life.visits.close()
	var read_path: String = active_save_path
	if active_save_path == SAVE_PATH and not SAVE_SLOTS.present(SAVE_PATH):
		read_path = LEGACY_SAVE_PATH
	if not FileAccess.file_exists(read_path) and not FileAccess.file_exists(read_path+".bak"):
		_toast("Henüz kaydedilmiş Godot oyunu yok.")
		return
	var obj: Variant = SAVE_STORE.read(read_path)
	if not (obj is Dictionary) or not SAVE_STORE.valid_game(obj):
		_toast("Kayıt okunamadı / sürüm uyuşmuyor.")
		return
	var life_data = obj.get("life",{})
	if not life_data is Dictionary:
		_toast("Yaşam kaydı geçersiz; oyun değiştirilmedi.")
		return
	var candidate_life = preload("res://scripts/life/LifeState.gd").new()
	if not candidate_life.restore(life_data).is_empty():
		_toast("Yaşam kaydı geçersiz; oyun değiştirilmedi.")
		return
	if life != null:
		life.close()
		life.home_visitors.dismiss()
		life.saved_founder.clear()
		inside_home = false
		life_state.restore(life_data)
		preload("res://scripts/life/WorldEditor.gd").sync_authored_home_positions(life)
		if world.region_id != life_state.data.region_id or (not life_state.data.population.is_empty() and life_state.data.regions.get(life_state.data.region_id,{}).get("people",[]).size() != villagers.size()):
			life.regions.load_region(life_state.data.region_id)
	day = int(obj.get("day",12))
	minute = float(obj.get("minute",480.0))
	speed_multiplier = float(obj.get("speed",1.0))
	last_sermon_at = float(obj.get("last_sermon_at",-100000.0))
	sermon_count = int(obj.get("sermon_count",0))
	wood = int(obj.get("wood",8))
	stone = int(obj.get("stone",3))
	coins = int(obj.get("coins",16))
	shrine_built = bool(obj.get("shrine",false))
	if shrine_built: world.show_altar()
	else: world.hide_altar()
	belief_name = str(obj.get("belief","Küllerin Yolu"))
	founder_display_name = BOOT_STATE.clean_name(str(obj.get("player_display_name","Kurucu")))
	inherited_key_pending = bool(obj.get("inherited_key_pending",false))
	inherited_key_on_ring = bool(obj.get("inherited_key_on_ring",not inherited_key_pending))
	influence = int(obj.get("influence", 0))
	suspicion = int(obj.get("suspicion", 0))
	last_event_day = int(obj.get("last_event_day", 0))
	voice_enabled = bool(obj.get("voice_enabled", true))
	first_chapter_state = obj.get("first_chapter",{}).duplicate(true)
	story_step = clampi(int(obj.get("story_step",0)),0,STORY.STEPS.size())
	met_residents.clear()
	for person_id in obj.get("met_residents",[]):
		met_residents.append(int(person_id))
	helped_residents.clear()
	for person_id in obj.get("helped_residents",[]):
		helped_residents.append(int(person_id))
	sermon_history.clear()
	for sentence in obj.get("sermon_history",[]):
		sermon_history.append(str(sentence))
	meeting_built = bool(obj.get("meeting_built",false))
	if meeting_built:
		world.show_meeting_circle()
	else:
		world.hide_meeting_circle()
	if voice_button != null:
		voice_button.text = "SES: AÇIK" if voice_enabled else "SES: KAPALI"
	player.position = Vector2(float(obj.get("player_x",1250)),float(obj.get("player_y",887)))
	sermon_step = -1
	player.sermon_locked = false
	choice_panel.visible = false
	_set_free_sermon_visible(false)
	dialog_mode = ""
	active_world_event.clear()
	visitor = null
	audience.clear()
	pending_audience.clear()
	var records: Array = obj.get("villagers",[])
	archived_v03_residents = obj.get("archived_v03_residents",[]).duplicate(true)
	for d in records:
		if not (d is Dictionary): continue
		var i: int = int(d.get("id",-1))
		if i >= 0 and i < villagers.size():
			var merged: Dictionary = initial_profiles[i].duplicate(true)
			for key in d.keys():
				merged[key] = d[key]
			# New settlement owns the house and workplace address.
			var door: Vector2 = world.home_door(i)
			if merged.has("residence"):
				var residence: Dictionary = life_state.data.properties.get(merged.residence,{})
				if not residence.is_empty(): door = Vector2(residence.x,residence.y)
			var workplace: Vector2 = world.work_site(str(merged["job"]))
			if merged.has("business_id"):
				var business: Dictionary = life_state.data.businesses.get(merged.business_id,{})
				if business.get("status") == "open": workplace = Vector2(business.definition.x,business.definition.y)
			merged["id"] = i
			merged["home_id"] = i if i<ORIGINAL_HOUSE_COUNT else posmod(i,ORIGINAL_HOUSE_COUNT)
			if i<ORIGINAL_HOUSE_COUNT or not merged.has("family"):
				merged["family"] = "Kendi evi %02d" % (int(merged.home_id) + 1)
			merged["home_x"] = door.x
			merged["home_y"] = door.y
			merged["work_x"] = workplace.x
			merged["work_y"] = workplace.y
			if not merged.has("inside"):
				merged["inside"] = false
			if not merged.has("work_units"):
				merged["work_units"] = 0
			if not merged.has("word_memory"):
				merged["word_memory"] = {}
			if not merged.has("belief_stance"):
				merged["belief_stance"] = ["geleneksel","kuşkucu","araştırmacı","bağımsız"][i % 4]
			for stat_name in ["curiosity","hostility","social_bond"]:
				if not merged.has(stat_name):
					merged[stat_name] = 0
			villagers[i].data = merged
			villagers[i].position = Vector2(float(d.get("x",door.x)),float(d.get("y",door.y)))
			villagers[i].sync_after_load()
		elif i >= villagers.size() and not archived_v03_residents.has(d):
			archived_v03_residents.append(d.duplicate(true))
	selected = null
	follower_choice = null
	event_log.clear()
	for l in obj.get("journal",[]): event_log.append(str(l))
	weather = _weather_for_day()
	climate.call("restore",obj.get("climate_v06",{}),day,_season(),weather)
	_v07_restore(obj.get("v07",{}))
	society.restore(obj.get("v08",{}))
	conflict.restore(obj.get("conflict_v08",{}))
	var omen_data = obj.get("omens",{})
	omens.restore(omen_data if omen_data is Dictionary else {})
	life_state.restore(life_data)
	# The second save restore must not re-activate archived 30-NPC test profiles.
	if life!=null: life.regions.archive_stress_region(str(life_state.data.region_id))
	if life != null:
		life.home_id = str(life_state.data.region_id)+".founder_home"
		var inventory_data = omen_data.get("content",{}).get("inventory",{}) if omen_data is Dictionary and omen_data.get("content",{}) is Dictionary else {}
		if inventory_data is Dictionary:
			for identifier in inventory_data:
				if not omens.catalog.resource_exists(str(identifier),omens.catalog.entries) and omens.catalog.integer(inventory_data[identifier]):
					life_state.data.quarantine[str(identifier)] = inventory_data[identifier]
		life.seasonal.initialize()
		if not life.career.data().contract.is_empty(): life.career.rewards.grant()
		life.career.rewards.sync_visual()
		life.needs.initialize()
		life.requests.initialize_people()
		life.properties.initialize_region()
		preload("res://scripts/life/WorldEditor.gd").sync_authored_home_positions(life)
		life.community.initialize()
		life.settlement.initialize()
		life.economy.restock(day)
		life.visits.configure_region()
		life.refresh_markers()
	_update_ritual_marker()
	v08_panel.visible = false
	combat_cooldowns.clear()
	combat_clock = 0.0
	combat_cycle = 0.0
	for npc in villagers:
		if float(npc.data.get("down_until",0.0)) > conflict.clock and not bool(npc.data.get("dead",false)):
			npc.go_to(npc.position,"down")
	last_hour_slot = int(_absolute_minutes() / 60.0)
	light_update = -1
	_update_routines()
	_refresh_environment()
	_update_follower_list()
	_sync_story_progress()
	active_world_event = obj.get("active_world_event", {})
	if bool(obj.get("event_dialog_active",false)) and not active_world_event.is_empty():
		dialog_mode = "world_event"
		var event_options: Array = []
		for event_item in active_world_event.get("choices",[]):
			event_options.append(str(event_item.get("label","Devam et")))
		_show_choices("VEYRATH · " + str(active_world_event["title"]),str(active_world_event["body"]),event_options)
	_event("Godot V0.4 kaydı yüklendi. Önceki kayıt korunuyor.")
	if not archived_v03_residents.is_empty():
		_event("%d eski köylünün kaydı arşivde (henüz aktif değil)." % archived_v03_residents.size())
	if life!=null: life.activities.restore_context()
	if read_path == LEGACY_SAVE_PATH:
		# Preserve the original V0.1 file when the migrated session is saved.
		active_save_path = SAVE_SLOTS.new_path()
	_toast("Kayıt yüklendi. HTML kayıtları ayrı korunur.")

## V0.3: Claude fikrinden uyarlanmis serbest vaaz, Turkce TTS ve dunya olaylari.
func _set_free_sermon_visible(enabled: bool) -> void:
	if free_sermon_input == null:
		return
	free_sermon_input.visible = enabled
	free_sermon_caption.visible = enabled
	free_sermon_button.visible = enabled
	voice_button.visible = enabled
	announcement_button.visible = enabled
	if sermon_finish_button != null:
		sermon_finish_button.visible = enabled

func _end_sermon_by_player() -> void:
	if sermon_step < 0:
		return
	if sermon_speech_count == 0:
		# Summoning an audience without a speech never yields free rewards.
		_abort_sermon()
		_toast("Bir söz söylemeden vaazı kapattın; ödül yok.")
		return
	_finish_sermon()

func _toggle_voice() -> void:
	voice_enabled = not voice_enabled
	voice_button.text = "SES: AÇIK" if voice_enabled else "SES: KAPALI"
	_toast("Sesli vaaz %s." % ("açıldı" if voice_enabled else "kapatıldı"))

func _speak_sermon(text: String) -> void:
	player.speak(clampf(text.length()/14.0,2.0,32.0))
	if not voice_enabled or life==null: return
	var settings: Dictionary = life.community.data().settings
	var selected_mode: String = str(settings.mode) if inside_home else "normal"
	if inside_home and not life.broadcast_equipment.audible(selected_mode):
		_toast("Ses cihazı kapalı; normal ses kullanılıyor.")
		selected_mode="normal"
	life.voice.configure(selected_mode,int(settings.volume) if inside_home else 70)
	if not life.voice.speak(text): _toast("Ses kuyruğu dolu; konuşmanın bitmesini bekle.")

func _choose_free_sermon() -> void:
	if sermon_step < 0:
		free_sermon_caption.text = "Önce vaaza başla."
		return
	var text: String = free_sermon_input.text.strip_edges().substr(0, 450)
	var result: Dictionary = SERMON_ANALYZER.analyze(text)
	if text.is_empty():
		free_sermon_caption.text = "Söylemek istediğin sözü yaz."
		return
	var strong: int = 0
	var leaving: int = 0
	var retained: Array[CagiVillager] = []
	var seed_value: int = sermon_count * 13 + sermon_step * 71 + day
	var mentions: Array[Dictionary] = SACRED.scan(text)
	var repeated: bool = false
	for previous in sermon_history:
		if SERMON_ANALYZER.fold(previous.strip_edges()) == SERMON_ANALYZER.fold(text):
			repeated = true
			break
	for npc in audience:
		if bool(npc.data.get("dead",false)) or npc.move_mode == "down":
			continue
		var reaction: Dictionary = SERMON_ANALYZER.reaction(result, npc.data, seed_value)
		var person_key: String = str(npc.data.get("uid",npc.data.get("id",0)))
		if not sermon_trust_baselines.has(person_key):
			sermon_trust_baselines[person_key] = int(npc.data.get("trust",0))
		var sacred_reaction: Dictionary = _apply_sacred_language(npc,mentions)
		var custom: Dictionary = SERMON_LEXICON.evaluate(text,npc.data)
		var gain: int = int(reaction["gain"]) + int(sacred_reaction["interest"]) + int(sacred_reaction["curiosity"]) / 2
		gain += int(custom["interest"]) + int(custom["attention"]) / 2
		gain += society.sermon_bonus(npc,result["tags"],repeated)
		if int(result["words"]) < 5:
			gain = int(roundf(float(gain)*0.45))
		if repeated:
			gain = mini(0,gain)
		var already: int = int(sermon_session_gains.get(person_key,0))
		if gain > 0:
			gain = mini(gain,maxi(0,12-already))
			sermon_session_gains[person_key] = already+gain
		npc.data["interest"] = clampi(int(npc.data["interest"]) + gain,0,100)
		var reason: String = "kişilik ve meslek tepkisi"
		if repeated:
			reason = "aynı vaazı tekrar duydu; yeni ilgi kazanılmadı"
		elif int(npc.data.get("promise_due",-1)) >= 0 and not bool(npc.data.get("promise_kept",false)):
			reason = "yardım sözünün yerine getirilmesini bekliyor"
		society.feedback.append("%s: %+d ilgi · %s (%s)" % [npc.data["name"],gain,reason,npc.data["trait"]])
		var capped_trust: int = int(sermon_trust_baselines[person_key])+12
		npc.data["trust"] = clampi(mini(int(npc.data["trust"])+int(gain/2)+int(custom["love"]),capped_trust),0,100)
		npc.data["doubt"] = clampi(int(npc.data["doubt"]) + int(reaction["doubt"]) + int(custom["doubt"]) + (4 if gain < 0 else 0),0,100)
		npc.data["anger"] = clampi(int(npc.data.get("anger", 0)) + int(reaction["doubt"]) + int(custom["anger"]) + (3 if gain < -3 else -1), 0, 100)
		if (gain < -3 or int(npc.data.get("anger",0)) >= 35) and (int(npc.data["id"]) + seed_value) % 3 != 0:
			npc.say("YUH! Katılmıyorum!" if int(npc.data.get("anger",0)) >= 35 else "Buna katılmıyorum!")
			npc.go_to(Vector2(float(npc.data["home_x"]),float(npc.data["home_y"])),"leaving")
			leaving += 1
			sermon_left_count += 1
			continue
		if gain >= 6:
			npc.say("Bunu düşünmeliyim...")
			strong += 1
		elif gain < 0:
			npc.say("Şüpheliyim...")
		else:
			npc.say("Dinliyorum.")
		retained.append(npc)
	audience = retained
	_speak_sermon(text)
	var tag_names: PackedStringArray = PackedStringArray()
	for tag_name in result["tags"].keys():
		tag_names.append(str(tag_name))
	_event("Serbest vaaz · %s · etkilenen: %d, ayrılan: %d" % [", ".join(tag_names),strong,leaving])
	influence += strong
	sermon_history.append(text)
	if sermon_history.size() > 30:
		sermon_history.pop_front()
	if not mentions.is_empty():
		var words: PackedStringArray = PackedStringArray()
		for mention in mentions:
			words.append(str(mention["key"]))
		_event("VAAZ HAFIZASI: " + ", ".join(words))
	_set_free_sermon_visible(false)
	free_sermon_input.text = ""
	sermon_speech_count += 1
	sermon_step += 1
	if life != null:
		var listener_ids: Array = []
		for person in audience: listener_ids.append(int(person.data.id))
		life.calls.proclaim(text,listener_ids)
	_show_sermon_choices()
	free_sermon_caption.text = "Söyledin · Şu an dinleyen yok." if audience.is_empty() else "Söyledin · %d kişi dinliyor, %d kişi etkilendi." % [audience.size(),strong]

func _maybe_world_event() -> void:
	if day < 16 or day % 4 != 0 or last_event_day == day:
		return
	if _dialog_active() or sermon_step != -1 or visitor != null:
		return
	active_world_event = FANTASY_EVENTS.event_for(day, _season() == "Kış")
	if active_world_event.is_empty():
		return
	last_event_day = day
	dialog_mode = "world_event"
	var options: Array = []
	for item in active_world_event.get("choices",[]):
		options.append(str(item.get("label", "Devam et")))
	_show_choices("VEYRATH · " + str(active_world_event["title"]),str(active_world_event["body"]),options)
	_event("Dünya olayı: " + str(active_world_event["title"]))
	_toast("Köyde yeni bir olay yaşanıyor!",4.0)

func _choose_world_event(index: int) -> void:
	if active_world_event.is_empty():
		return
	var options: Array = active_world_event.get("choices",[])
	if index < 0 or index >= options.size():
		return
	var picked: Dictionary = options[index]
	if coins < int(picked.get("cost",0)):
		_toast("Bu karar için yeterli altının yok.")
		return
	if wood < int(picked.get("wood_cost",0)):
		_toast("Bu karar için yeterli odunun yok.")
		return
	if bool(picked.get("followers_required",false)):
		var anyone: bool = false
		for npc in villagers:
			if bool(npc.data["follower"]):
				anyone = true
				break
		if not anyone:
			_toast("Bu iş için en az bir gönüllü mürit gerekli.")
			return
	var effects: Dictionary = picked.get("effects",{})
	coins = maxi(0,coins + int(effects.get("coins",0)))
	wood = maxi(0,wood + int(effects.get("wood",0)))
	stone = maxi(0,stone + int(effects.get("stone",0)))
	influence = maxi(0,influence + int(effects.get("trust",0)))
	suspicion = maxi(0,suspicion + int(effects.get("suspicion",0)))
	for npc in villagers:
		if (int(npc.data["id"]) + day) % 7 != 0:
			continue
		npc.data["trust"] = clampi(int(npc.data["trust"]) + int(effects.get("trust",0)),0,100)
		npc.data["doubt"] = clampi(int(npc.data["doubt"]) + int(effects.get("doubt",0)),0,100)
	_event("Olay sonucu: " + str(picked.get("outcome","")))
	_toast(str(picked.get("outcome","")),5.5)
	active_world_event.clear()
	dialog_mode = ""
	choice_panel.visible = false
	_set_free_sermon_visible(false)


func _apply_sacred_language(npc: CagiVillager, mentions: Array[Dictionary]) -> Dictionary:
	var reaction: Dictionary = SACRED.evaluate(mentions,npc.data)
	for axis in ["trust","doubt","anger","curiosity","hostility"]:
		npc.data[axis] = clampi(int(npc.data.get(axis,0)) + int(reaction[axis]),0,100)
	return reaction


func _advance_story(expected: String) -> void:
	var mission: Dictionary = STORY.current(story_step)
	if str(mission["id"]) != expected:
		return
	story_step += 1
	_event("GÖREV TAMAMLANDI: " + str(mission["title"]))
	_sync_story_progress()
	_toast("YENİ GÖREV: " + str(STORY.current(story_step)["title"]),5.0)

func _sync_story_progress() -> void:
	# If the player completed objectives early, never demand the same action
	# again or trap them behind an already-built meeting place.
	for _step in range(3):
		var completed: bool = false
		if story_step == 3:
			completed = meeting_built
		elif story_step == 4:
			for npc in villagers:
				if bool(npc.data.get("follower",false)) and not bool(npc.data.get("dead",false)):
					completed = true
					break
		if not completed:
			break
		var earlier: Dictionary = STORY.current(story_step)
		story_step += 1
		_event("ÖNCEDEN TAMAMLANMIŞ GÖREV: " + str(earlier["title"]))

func _update_story_ui() -> void:
	if life != null and story_label != null and life.first_chapter.data().done.size()<life.first_chapter.STEPS.size():
		var chapter_goal: Dictionary = life.first_chapter.objective()
		story_label.text = chapter_goal.title
		story_info.text = chapter_goal.detail
		return
	if story_label == null:
		return
	var mission: Dictionary = STORY.current(story_step)
	story_label.text = "ANA GÖREV • " + str(mission["title"])
	story_info.text = str(mission["desc"])
	if story_step == 0:
		story_info.text += " (%d/2)" % met_residents.size()
	if buttons.has("construction"):
		buttons["construction"].text = "SUNAK KUR" if meeting_built else "TOPLANTI YERİ KUR"
		buttons["construction"].tooltip_text = "18 odun + 12 taş" if meeting_built else "6 odun + 2 taş"


## ---- V0.7 living-world interactions -------------------------------------------------
func _open_v07(tab: int) -> void:
	if game_over or sermon_step != -1 or _dialog_active() or v08_panel.visible or conflict.active():
		_toast("Önce devam eden vaazı veya konuşmayı tamamla.")
		return
	var list: Array = []
	for npc in villagers:
		if life != null and not life.requests.known(npc): continue
		var row: Dictionary = {
			"id":int(npc.data.get("id",-1)),"name":str(npc.data.get("name","")),
			"follower":bool(npc.data.get("follower",false)),
			"dead":bool(npc.data.get("dead",false)),
			"stage":V07_SOCIAL.loyalty_stage(npc.data)}
		list.append(row)
	v07_hub.call("sync_state",{"npcs":list,"books":books,"learned":life.knowledge.learned_spells(),
		"cult_name":cult_name,"outfit":robe_style,"cult_allowed":life.career.capability("create_cult").ok,
		"report":"Saygınlık %d · Şöhret %d · Korku %d · Mana %d" % [respect,fame,fear,mana]})
	v07_hub.call("switch_tab",tab)
	if inside_home:
		v07_home.visible = false
		if life != null and not life.visits.active_id.is_empty(): life.visits.room.hide()
	v07_hub.visible = true
	utility_popup.visible = false
	player.sermon_locked = true

func _close_v07() -> void:
	v07_hub.visible = false
	if inside_home and (life == null or life.visits.active_id.is_empty()):
		v07_home.visible = true
	elif inside_home:
		life.visits.room.show()
	player.sermon_locked = inside_home or sermon_step != -1 or game_over

func _v07_action(action_name: String, payload: Dictionary) -> void:
	if action_name=="scribe_copy" and life!=null:
		_toast(life.narrative.request_scribe(int(payload.get("book_id",-1)),int(payload.get("amount",1))).reason,6.0)
		return
	if life!=null and not life.activities.completing and action_name in ["finish_book","copy_book","stand"]:
		_toast(life.activities.start(action_name,payload).reason,6)
		return
	match action_name:
		"close":
			_close_v07()
		"cult_name":
			if life!=null and not life.career.capability("create_cult").ok:
				_toast(life.career.capability("create_cult").reason)
				return
			var chosen: String = str(payload.get("name","")).strip_edges().substr(0,48)
			if chosen.length() < 3:
				_toast("Tarikatına en az 3 harfli bir ad ver.")
				return
			if not cult_created:
				fame = clampi(fame+2,0,100)
			cult_name = chosen
			cult_created = true
			belief_name = chosen
			_event("Yeni tarikat: "+cult_name)
			_toast("Tarikatın kuruldu: "+cult_name)
		"outfit":
			robe_style = clampi(int(payload.get("index",0)),0,5)
			_v07_apply_outfit()
			_toast("Cübbe ve sarık kıyafeti değiştirildi.")
		"finish_book":
			var book_title: String = str(payload.get("title","")).strip_edges()
			var passages: Array = payload.get("pages",[])
			if book_title.length() < 2 or passages.is_empty():
				_toast("Kitabın adını ve sayfalarını doldur.")
				return
			var content: String = "\n".join(PackedStringArray(passages))
			if content.strip_edges().length() < 12:
				_toast("Kitabına biraz daha metin yaz.")
				return
			books.append({"id":next_book_id,"title":book_title,"pages":passages.duplicate(true),
				"copies":1,"readers":[],"created_day":day})
			if life!=null: life.narrative.on_book_created(next_book_id)
			if life!=null and payload.get("faith_kind","general") in ["sacred","religious"]:
				var classified: Dictionary = life.faith_books.publish(next_book_id,str(payload.faith_kind))
				_event(classified.reason)
			next_book_id += 1
			v07_hub._new_book()
			respect = clampi(respect+1,0,100)
			_event("KİTAP TAMAMLANDI: "+book_title+" (1 asıl nüsha)")
			_toast("Kitabın tamamlandı. Artık kopyalarını yazabilirsin.",4.0)
			_close_v07()
		"copy_book":
			var bk_idx: int = _v07_book_index(int(payload.get("book_id",-1)))
			var amount: int = clampi(int(payload.get("amount",1)),1,100)
			if bk_idx < 0:
				_toast("Kopyalamak için önce bir eser seç.")
				return
			if coins < amount:
				_toast("%d kopya için %d altın gerekli." % [amount,amount])
				return
			coins -= amount
			books[bk_idx]["copies"] = int(books[bk_idx].get("copies",0))+amount
			_event("%s · %d kopya hazır." % [books[bk_idx]["title"],amount])
			_toast("%d yeni kitap kopyası yazıldı." % amount)
			_close_v07()
		"stand":
			if stand_active:
				stand_active = false
				_v07_show_stand()
				_toast("Kitap standını kapattın.")
			else:
				var selected_id: int = int(payload.get("book_id",-1))
				if _v07_book_index(selected_id) < 0:
					_toast("Önce kitap listesinden bir eser seç.")
					return
				stand_book = selected_id
				stand_active = true
				stand_pos = player.position
				stand_region = life_state.data.region_id
				_v07_show_stand()
				_toast("Kitap standı kuruldu! Gelen NPC'ler kitap isteyebilir.")
			_close_v07()
		"brainwash":
			if _absolute_minutes()-last_brainwash_at < 360.0:
				_toast("Bir sonraki tarikat toplantısı için 6 oyun saati bekle.")
				return
			var changed: int = 0
			var resisted: int = 0
			for npc in villagers:
				if not bool(npc.data.get("follower",false)) or bool(npc.data.get("dead",false)):
					continue
				var outcome: Dictionary = V07_SOCIAL.brainwash(npc.data,day)
				if society.doctrine.has("baris"):
					society.remember(npc,"pressure","Barış öğretisine rağmen baskı gördüm",-4,"pressure:%d" % day,false)
				if bool(outcome["resisted"]):
					resisted += 1
				else:
					changed += 1
			if changed+resisted == 0:
				_toast("Toplantı için en az bir müridin olmalı.")
				return
			last_brainwash_at = _absolute_minutes()
			fear = clampi(fear+changed/2,0,100)
			suspicion += resisted
			_event("Mürit toplantısı: %d sadıklaşan, %d karşı çıkan." % [changed,resisted])
			_toast("Toplantı tamamlandı. Sadakat ve şüpheleri incele.")
			_update_follower_list()
			_close_v07()
		"spell":
			_v07_spell(int(payload.get("target",-1)),int(payload.get("spell",0)))
		"assassination":
			_v07_order(int(payload.get("follower",-1)),int(payload.get("target",-1)))
		"home_buy":
			if home_owned:
				_toast("Zaten bir evin var.")
				return
			if coins < 12:
				_toast("Ev satın almak için 12 altın gerekli.")
				return
			coins -= 12
			_v07_install_home()
			_toast("Evini satın aldın! H menüsünden içeri gir.")
			_close_v07()
		"home_build":
			if home_owned:
				_toast("Zaten bir evin var.")
				return
			if wood < 10 or stone < 5:
				_toast("Ev inşası için 10 odun ve 5 taş gerekli.")
				return
			wood -= 10
			stone -= 5
			_v07_install_home()
			_toast("Evin tamamlandı! Mobilyalarını düzenle.")
			_close_v07()
		"home_enter":
			if not home_owned:
				_toast("Önce ev al veya inşa et.")
				return
			_close_v07()
			_v07_enter_home()

func _v07_install_home() -> void:
	home_owned = true
	if life != null:
		var identifier := str(life_state.data.region_id)+".founder_home"
		if life_state.data.properties.has(identifier):
			life_state.data.properties[identifier].x=home_pos.x
			life_state.data.properties[identifier].y=home_pos.y
			life_state.data.properties[identifier].built = true
			life_state.data.properties[identifier].owners = [-1]
	if home_model == null or not is_instance_valid(home_model):
		home_model = world.show_cottage(home_pos)
		home_caption = Label.new()
		home_caption.text = "Senin evin"
		home_caption.add_to_group("world_captions")
		home_caption.set_meta("anchor",home_pos)
		home_caption.position = home_pos+Vector2(-73,-184)
		home_caption.add_theme_font_size_override("font_size",13)
		home_caption.add_theme_color_override("font_color",Color("e9ce94"))
		world.depth_root.add_child(home_caption)
	_event("Karakuyu'da bir evin var. Konum: köy meydanının güneydoğusu.")

func _v07_enter_home() -> void:
	if conflict.active() or sermon_step != -1 or _dialog_active():
		_toast("Önce devam eden etkileşimi veya kavgayı tamamla.")
		return
	if not home_owned:
		return
	if life != null:
		life.home_id = str(life_state.data.region_id)+".founder_home"
		if not life.properties.can_enter(life.home_id):
			_toast("Ev hasarlı; önce onar.")
			return
	if inherited_key_pending:
		inherited_key_pending = false
		inherited_key_on_ring = true
		_event("Baba yadigârı anahtarı kullandın. Artık anahtarlığında; kayıtta korunacak.")
	inside_home = true
	v07_hub.visible = false
	v07_home.call("configure",home_items,not home_layout_started)
	v07_home.call("set_fire_lit",fire_lit)
	home_layout_started = true
	v07_home.visible = true
	player.sermon_locked = true
	_toast("Evine hoş geldin. N: görev günlüğü ve babanın mektubu. WASD: yürü; E: etkileşim.")

func _v07_home_action(action_name: String, payload: Dictionary) -> void:
	if action_name in ["layout","add_furniture"] and (life==null or not life.properties.can_edit(life.home_id)):
		_toast("Bu mekânı düzenleme yetkin yok.")
		return
	match action_name:
		"desk":
			if life != null: life.quick.desk()
		"exit":
			if life!=null and life_state.data.properties.get(life.home_id,{}).has("secret_parent"):
				_toast(life.hidden_rooms.traverse().reason)
				return
			home_items = v07_home.call("snapshot")
			if life != null: life.exit_home()
			inside_home = false
			v07_home.visible = false
			player.sermon_locked = sermon_step != -1 or game_over
		"layout":
			home_items = payload.get("items",[]).duplicate(true)
			home_layout_started = true
			v07_home.refresh_routes()
		"sleep":
			if life != null: life.open("sleep")
		"sit":
			_toast("Oturdun. Kalkmak için E; kitap okumak için çantanı aç.")
		"rest":
			if life!=null:
				_toast(life.library.rest(30).reason)
				return
			stamina = mini(100,stamina+12)
			_advance_time(45.0)
			_toast("Dinlendin. Güç +12.")
		"fire":
			if not fire_lit and wood < 1:
				_toast("Şömineyi yakmak için odun gerek.")
				return
			if not fire_lit:
				wood -= 1
			fire_lit = not fire_lit
			v07_home.call("set_fire_lit",fire_lit)
			_toast("Şömine "+("yakıldı." if fire_lit else "söndürüldü."))
		"chest":
			_toast("Sandık · Odun %d · Taş %d · Altın %d" % [wood,stone,coins])
			if life != null: life.open("inventory")
		"bookshelf":
			_open_v07(0)
		"add_furniture":
			if coins < 3:
				_toast("Yeni mobilya 3 altın.")
				return
			if v07_home.call("add_piece",int(payload.get("type",0))): coins -= 3

func _v07_book_index(book_id: int) -> int:
	for i in range(books.size()):
		if int(books[i].get("id",-1)) == book_id:
			return i
	return -1

func _v07_book_text(book_id: int) -> String:
	var idx: int = _v07_book_index(book_id)
	if idx < 0:
		return ""
	var pieces: PackedStringArray = PackedStringArray()
	for passage in books[idx].get("pages",[]):
		pieces.append(str(passage))
	return "\n".join(pieces)

func _v07_offer_book(npc: CagiVillager) -> bool:
	if life!=null and (stand_region!=life.state.data.region_id or inside_home or npc.position.distance_to(stand_pos)>100): return false
	var idx: int = _v07_book_index(stand_book)
	if idx < 0 or int(books[idx].get("copies",0)) <= 0:
		return false
	if int(npc.data.get("last_offer_day",-1)) == day or bool(npc.data.get("dead",false)):
		return false
	var prior_reads: Dictionary = npc.data.get("read_books",{})
	var already_holds: Array = npc.data.get("book_inventory",[])
	if prior_reads.has(str(stand_book)) or already_holds.has(stand_book):
		return false
	npc.data["last_offer_day"] = day
	var chance: int = clampi(44+int(npc.data.get("curiosity",0))/3+
		int(npc.data.get("interest",0))/4-int(npc.data.get("hostility",0))/2,8,92)
	var roll: int = posmod(int(npc.data.get("id",0))*37+day*13+stand_book*7,100)
	if roll >= chance:
		npc.say("Bugün okumayacağım.",3.0)
		return true
	var inventory: Array = npc.data.get("book_inventory",[])
	inventory.append(stand_book)
	npc.data["book_inventory"] = inventory
	books[idx]["copies"] = int(books[idx]["copies"])-1
	npc.say("Kitabı okuyacağım!",4.0)
	_event("%s '%s' kitabını aldı." % [npc.data["name"],books[idx]["title"]])
	return true

func _v07_show_stand() -> void:
	if stand_model != null and is_instance_valid(stand_model):
		stand_model.queue_free()
		stand_model = null
	if not stand_active or (life!=null and stand_region!=life.state.data.region_id):
		return
	stand_model = Node2D.new()
	stand_model.position = stand_pos
	world.depth_root.add_child(stand_model)
	var desk: Polygon2D = Polygon2D.new()
	desk.polygon = PackedVector2Array([Vector2(-37,-12),Vector2(37,-12),Vector2(34,12),Vector2(-34,12)])
	desk.color = Color("8b583c")
	stand_model.add_child(desk)
	var sign: Label = Label.new()
	sign.text = "KİTAPLAR"
	sign.position = Vector2(-38,-51)
	sign.add_theme_font_size_override("font_size",13)
	stand_model.add_child(sign)

func _v07_book_stand() -> void:
	if not stand_active or game_over or inside_home or (life!=null and stand_region!=life.state.data.region_id):
		return
	for npc in villagers:
		if not npc.visible or bool(npc.data.get("dead",false)):
			continue
		if npc.position.distance_to(stand_pos) <= 100.0:
			if _v07_offer_book(npc):
				break

func _v07_book_hour(hour: int) -> void:
	if hour != 10 and hour != 18:
		return
	for npc in villagers:
		if bool(npc.data.get("dead",false)):
			continue
		var book_id: int = int(npc.data.get("reading_book",-1))
		if book_id >= 0 and day >= int(npc.data.get("reading_due",999999)):
			var content: String = _v07_book_text(book_id)
			if not content.is_empty():
				var result: Dictionary = V07_SOCIAL.read_book(npc.data,content,book_id)
				var idx: int = _v07_book_index(book_id)
				if idx >= 0:
					var readers: Array = books[idx].get("readers",[])
					if not readers.has(int(npc.data["id"])):
						readers.append(int(npc.data["id"]))
					books[idx]["readers"] = readers
				_event("%s kitap okudu: %d özel kelime. %s" % [npc.data["name"],int(result["mentions"]),str(result["interest"])])
				if life!=null: life.narrative.on_book_read(npc,book_id)
			npc.data["reading_book"] = -1
			npc.data["reading_due"] = -1
		if int(npc.data.get("reading_book",-1)) < 0:
			var inventory: Array = npc.data.get("book_inventory",[])
			for one in inventory:
				if not npc.data.get("read_books",{}).has(str(one)):
					npc.data["reading_book"] = int(one)
					npc.data["reading_due"] = day+1+int(npc.data["id"])%2
					break

func _v07_new_day() -> void:
	player_age = life.leadership.current_age() if life != null else _founder_age()
	mana = mini(100,mana+6)
	stamina = maxi(0,stamina-3)
	if fire_lit and day%3 == 0:
		fire_lit = false
		if v07_home != null: v07_home.call("set_fire_lit",false)
	if day%6 == 0 and respect < 100 and fame > 15:
		respect = mini(100,respect+1)

func _v07_snapshot() -> Dictionary:
	if inside_home and v07_home != null and (life == null or life.visits.active_id.is_empty()):
		home_items = v07_home.call("snapshot")
	var draft_data: Dictionary = {}
	if v07_hub != null:
		draft_data = v07_hub.call("draft_snapshot")
	var founder: Dictionary = life.saved_founder if life != null else {}
	return {"home_owned":home_owned,"home_items":founder.get("home_items",home_items).duplicate(true),
		"home_layout_started":founder.get("home_layout_started",home_layout_started),
		"books":books.duplicate(true),"next_book_id":next_book_id,"stand_active":stand_active,
		"stand_book":stand_book,"stand_x":stand_pos.x,"stand_y":stand_pos.y,"stand_region":stand_region,
		"cult_created":cult_created,"cult_name":cult_name,"robe_style":robe_style,
		"respect":respect,"fame":fame,"fear":fear,"player_age":player_age,"founder_birth_day":founder_birth_day,
		"last_brainwash_at":last_brainwash_at,
		"hp":player_hp,"mana":mana,"stamina":stamina,"fire_lit":founder.get("fire_lit",fire_lit),"book_draft":draft_data}

func _v07_restore(data: Dictionary) -> void:
	home_owned = bool(data.get("home_owned",false))
	home_items = data.get("home_items",[]).duplicate(true)
	# JSON reads numeric enums as floats; restore furniture field types without changing layout.
	for item in home_items:
		for field in ["type","rotation"]:
			if item.has(field): item[field] = int(item[field])
	home_layout_started = bool(data.get("home_layout_started",not home_items.is_empty()))
	books = data.get("books",[]).duplicate(true)
	next_book_id = maxi(1,int(data.get("next_book_id",1)))
	stand_active = bool(data.get("stand_active",false))
	stand_book = int(data.get("stand_book",-1))
	stand_region = str(data.get("stand_region","karakuyu"))
	stand_pos = Vector2(float(data.get("stand_x",0.0)),float(data.get("stand_y",0.0)))
	cult_created = bool(data.get("cult_created",false))
	cult_name = str(data.get("cult_name",""))
	robe_style = clampi(int(data.get("robe_style",0)),0,5)
	respect = clampi(int(data.get("respect",12)),0,100)
	fame = clampi(int(data.get("fame",0)),0,100)
	fear = clampi(int(data.get("fear",0)),0,100)
	player_age = maxi(1,int(data.get("player_age",26)))
	# Existing saves retain their age and original year boundary; only new games start at 18.
	founder_birth_day=int(data.get("founder_birth_day",day-1-player_age*360-posmod(day-12,360)))
	last_brainwash_at = float(data.get("last_brainwash_at",-999999.0))
	player_hp = clampi(int(data.get("hp",100)),0,100)
	mana = clampi(int(data.get("mana",100)),0,100)
	stamina = clampi(int(data.get("stamina",100)),0,100)
	fire_lit = bool(data.get("fire_lit",false))
	game_over = player_hp <= 0
	inside_home = false
	v07_home.visible = false
	v07_hub.visible = false
	v07_hub.call("restore_draft",data.get("book_draft",{}))
	if home_model != null and is_instance_valid(home_model) and not home_owned:
		world.hide_cottage()
		home_model = null
		if home_caption != null and is_instance_valid(home_caption):
			home_caption.queue_free()
			home_caption = null
	if home_owned:
		_v07_install_home()
	_v07_show_stand()
	_v07_apply_outfit()
	for npc in villagers:
		if bool(npc.data.get("dead",false)):
			npc.visible = false
	_v07_update_death_screen()

func _v07_apply_outfit() -> void:
	var career_outfit: bool = life!=null and life.career.rewards.equipped()
	if not cult_created and not career_outfit:
		var former: Node2D = player.get_node_or_null("CultRobe") as Node2D
		if former != null:
			former.queue_free()
	if cult_created or career_outfit:
		var robe_node: Node2D = player.get_node_or_null("CultRobe") as Node2D
		if robe_node == null:
			robe_node = V07_ROBE.new()
			robe_node.name = "CultRobe"
			player.add_child(robe_node)
		robe_node.call("set_style",1 if career_outfit else robe_style)
	for npc in villagers:
		var follower: bool = bool(npc.data.get("follower",false)) and not bool(npc.data.get("dead",false))
		var robe_node: Node2D = npc.get_node_or_null("CultRobe") as Node2D
		if follower and cult_created:
			if robe_node == null:
				robe_node = V07_ROBE.new()
				robe_node.name = "CultRobe"
				npc.add_child(robe_node)
			robe_node.call("set_style",robe_style)
		elif robe_node != null:
			robe_node.queue_free()


## ---- V0.7 dark-fantasy rituals and LIVE conflicts ---------------------------------
func _v07_spell(target_id: int, kind: int) -> void:
	if kind<0 or kind>3: return
	var access: Dictionary = life.knowledge.can_cast("legacy."+str(kind))
	if not access.ok:
		_toast(access.reason)
		return
	var person = life.requests.npc(target_id)
	if not life.requests.known(person):
		_toast("Önce hedef kişiyle tanışmalısın.")
		return
	if target_id < 0 or target_id >= villagers.size():
		_toast("Büyü yapmak için listeden bir hedef seç.")
		return
	var npc: CagiVillager = villagers[target_id]
	if bool(npc.data.get("dead",false)):
		_toast("Bu karakter artık hayatta değil.")
		return
	var costs: Array[int] = [15,30,22,40]
	if kind < 0 or kind >= costs.size():
		return
	if mana < costs[kind]:
		_toast("Yeterli manan yok. Gerekli: %d" % costs[kind])
		return
	mana -= costs[kind]
	var resistance: int = int(npc.data.get("doubt",0))+int(npc.data.get("hostility",0))/2
	var affinity: int = int(npc.data.get("interest",0))+int(npc.data.get("trust",0))/3
	var favorable: bool = posmod(day*17+target_id*41+kind*13,100) < clampi(42+affinity/3-resistance/3,8,82)
	var names: Array[String] = ["Rüyaya Gir","Cin Musallatı","Kehanet Göster","Karanlık Ritüel"]
	match kind:
		0:
			npc.data["curiosity"] = mini(100,int(npc.data.get("curiosity",0))+12)
			npc.data["fear"] = mini(100,int(npc.data.get("fear",0))+6)
			npc.data["trust"] = clampi(int(npc.data.get("trust",0))+(7 if favorable else -6),0,100)
		1:
			npc.data["fear"] = mini(100,int(npc.data.get("fear",0))+24)
			npc.data["hostility"] = mini(100,int(npc.data.get("hostility",0))+(7 if favorable else 20))
			npc.data["anger"] = mini(100,int(npc.data.get("anger",0))+(3 if favorable else 16))
		2:
			npc.data["interest"] = clampi(int(npc.data.get("interest",0))+(12 if favorable else 3),0,100)
			npc.data["doubt"] = clampi(int(npc.data.get("doubt",0))+(-7 if favorable else 10),0,100)
		3:
			npc.data["fear"] = mini(100,int(npc.data.get("fear",0))+20)
			npc.data["curiosity"] = mini(100,int(npc.data.get("curiosity",0))+13)
			npc.data["hostility"] = mini(100,int(npc.data.get("hostility",0))+(4 if favorable else 18))
			suspicion += 6
	fear = clampi(fear+(5 if kind in [1,3] else 1),0,100)
	fame = clampi(fame+1,0,100)
	if npc.visible:
		v07_fx.call("emit_spell",npc.position,24)
		npc.say("Bu nasıl bir şey?!",4.0)
	_event("%s üzerinde '%s'. Tepki: %s" % [npc.data["name"],names[kind],"merak" if favorable else "direniş"])
	_toast("%s etkilendi. Sonuçları NPC detayında incele." % str(npc.data["name"]))
	_close_v07()

func _v07_order(follower_id: int, target_id: int) -> void:
	if follower_id < 0 or follower_id >= villagers.size() or target_id < 0 or target_id >= villagers.size() or follower_id == target_id:
		_toast("Önce farklı bir mürit ve hedef NPC seç.")
		return
	var agent: CagiVillager = villagers[follower_id]
	var victim: CagiVillager = villagers[target_id]
	if not bool(agent.data.get("follower",false)) or bool(agent.data.get("dead",false)) or bool(victim.data.get("dead",false)):
		_toast("Emir verilecek mürit ve hedef hayatta olmalı.")
		return
	var loyalty: int = int(agent.data.get("loyalty",22))
	if loyalty < 70:
		agent.say("Böyle bir şeyi yapamam!",4.0)
		agent.data["doubt"] = mini(100,int(agent.data.get("doubt",0))+8)
		_event("%s öldürme emrini reddetti!" % agent.data["name"])
		_toast("Mürit bu emri reddetti. Sadakat seviyesi gerekli.")
		return
	if loyalty < 90 and posmod(day*7+follower_id*17,100) > loyalty:
		agent.data["loyalty"] = maxi(0,loyalty-8)
		_toast("Mürit vicdan azabı duydu; emri reddetti.")
		return
	agent.data["attack_target"] = target_id
	omens.record_event("brawl",{},_absolute_minutes(),true)
	agent.data["attack_reason"] = "emir"
	agent.data["lethal"] = true
	suspicion += 3
	_event("%s, %s'e saldırmak üzere yola çıktı!" % [agent.data["name"],victim.data["name"]])
	_toast("Emir verildi: Çatışma haritada canlı gerçekleşecek.",4.0)
	_close_v07()

func _v07_combat(delta: float) -> void:
	if game_over or inside_home:
		return
	combat_clock += delta
	combat_cycle -= delta
	if combat_cycle > 0.0:
		return
	combat_cycle = 0.38
	_v07_try_spontaneous_assault()
	for attacker in villagers:
		if bool(attacker.data.get("dead",false)) or float(attacker.data.get("down_until",0.0)) > conflict.clock:
			continue
		var attack_id: int = int(attacker.data.get("attack_target",-1))
		if attack_id == -1:
			continue
		var opponent_pos: Vector2
		var victim: CagiVillager
		if attack_id == -2:
			opponent_pos = player.position
		elif attack_id >= 0 and attack_id < villagers.size() and attack_id != int(attacker.data["id"]):
			victim = villagers[attack_id]
			if bool(victim.data.get("dead",false)) or float(victim.data.get("down_until",0.0)) > conflict.clock:
				attacker.data["attack_target"] = -1
				attacker.go_to(world.work_site(str(attacker.data.get("job",""))),"routine")
				continue
			if bool(victim.data.get("inside",false)):
				if attacker.destination.distance_to(world.home_door(attack_id)) > 25.0:
					attacker.go_to(world.home_door(attack_id)+Vector2(0,38),"attack")
				continue
			opponent_pos = victim.position
		else:
			attacker.data["attack_target"] = -1
			continue
		if bool(attacker.data.get("inside",false)):
			attacker.go_to(Vector2(float(attacker.data["home_x"]),float(attacker.data["home_y"]))+Vector2(0,39),"attack")
		if not attacker.visible:
			continue
		var distance: float = attacker.position.distance_to(opponent_pos)
		if distance > 35.0:
			if attacker.destination.distance_to(opponent_pos) > 22.0:
				attacker.go_to(opponent_pos + Vector2(13,10),"attack")
			continue
		if combat_clock < float(combat_cooldowns.get(str(attacker.data["id"]),0.0)):
			continue
		combat_cooldowns[str(attacker.data["id"])] = combat_clock + 1.15+float(int(attacker.data["id"])%4)*0.20
		var damage: int = 7+posmod(day*3+int(attacker.data["id"])*7+roundi(combat_clock*8.0),11)
		if attack_id == -2:
			_v07_hurt_player(damage,attacker)
			if game_over:
				return
		elif victim != null:
			_v07_hurt_npc(victim,damage,attacker)

func _v07_try_spontaneous_assault() -> void:
	if sermon_step == -1:
		return
	for npc in villagers:
		if not conflict.available(npc) or bool(npc.data.get("follower",false)):
			continue
		if int(npc.data.get("attack_target",-1)) != -1:
			continue
		if int(npc.data.get("assault_day",-1)) == day:
			continue
		if npc.position.distance_to(player.position) > 115.0:
			continue
		var rage: int = int(npc.data.get("anger",0))+int(npc.data.get("hostility",0))
		if rage < 95:
			continue
		npc.data["assault_day"] = day
		if posmod(day*31+int(npc.data["id"])*17+sermon_count*11,100) >= clampi(rage-60,8,52):
			continue
		npc.data["attack_target"] = -2
		omens.record_event("brawl",{},_absolute_minutes(),false)
		npc.data["attack_reason"] = "düşmanlık"
		npc.data["lethal"] = false
		_abort_sermon()
		npc.say("KES SESİNİ!",3.0)
		_event("%s vaazın ortasında sana saldırdı!" % npc.data["name"])
		_toast("SALDIRI! Savunmak için Q'ya bas!",4.0)
		_v07_followers_defend(npc)
		break

func _v07_followers_defend(aggressor: CagiVillager) -> void:
	for ally in villagers:
		if life != null and life.escort.reserved(ally.data): continue
		if not bool(ally.data.get("follower",false)) or not conflict.available(ally) or ally == aggressor:
			continue
		if int(ally.data.get("attack_target",-1)) != -1:
			continue
		if ally.position.distance_to(player.position) > 240:
			continue
		if int(ally.data.get("loyalty",0)) < 35:
			continue
		ally.data["attack_target"] = int(aggressor.data["id"])
		ally.data["attack_reason"] = "koruma"
		ally.data["lethal"] = false
		ally.say("LİDERİMİ KORUYUN!",3.0)

func _v07_hurt_npc(victim: CagiVillager, damage: int, attacker: CagiVillager) -> void:
	if bool(victim.data.get("dead",false)) or float(victim.data.get("down_until",0.0)) > conflict.clock:
		return
	omens.record_event("brawl",{},_absolute_minutes(),attacker == null or attacker.data.get("attack_reason","") == "emir")
	var attacker_id: int = -2 if attacker == null else int(attacker.data["id"])
	var lethal: bool = attacker != null and bool(attacker.data.get("lethal",false))
	var culpable: int = -2 if attacker != null and attacker.data.get("attack_reason","") == "emir" else attacker_id
	var defending: bool = int(victim.data.get("attack_target",-1)) == attacker_id
	if not defending or (lethal and damage >= int(victim.data.get("hp",100)) and culpable == -2):
		society.report_crime(victim,culpable,lethal and damage >= int(victim.data.get("hp",100)))
	if culpable == -2:
		society.remember(victim,"violence","Liderin şiddetine uğradım",-14 if society.doctrine.has("baris") else -8,"violence:%d" % day)
	if damage>0 and int(victim.data.get("hp",100))>0: life.doctrine.event("hit",attacker)
	victim.data["hp"] = maxi(0,int(victim.data.get("hp",100))-damage)
	v07_fx.call("emit_blood",victim.position+Vector2(0,-17),7)
	victim.say("AH! -%d CAN" % damage,1.4)
	victim.shared_animation.react("shove")
	if int(victim.data["hp"]) <= 0 and not lethal:
		conflict.knockout(victim)
		return
	if int(victim.data["hp"]) > 0:
		if int(victim.data.get("attack_target",-1)) == -1:
			victim.data["attack_target"] = attacker_id
			victim.data["attack_reason"] = "öz savunma"
			victim.data["lethal"] = lethal
	else:
		victim.data.death_cause = "murder"
		_remove_dead_npc(victim,true)
		if culpable == -2:
			suspicion += 18
			respect = clampi(respect-9,0,100)
		fear = clampi(fear+8,0,100)
		_event("ÖLÜM: %s öldürüldü! Köyde korku ve soruşturma başladı." % victim.data["name"])
		_toast("%s öldü! Köy halkı olaya tepki veriyor." % victim.data["name"],5.0)
		_update_follower_list()
		_v07_witnesses(victim.position)

func _remove_dead_npc(victim: CagiVillager, corpse: bool) -> void:
	conflict.disengage(victim)
	victim.data["dead"] = true
	victim.data["hp"] = 0
	victim.data["follower"] = false
	victim.move_mode = "dead"
	victim.visible = false
	if corpse: _v07_corpse(victim.position)
	_update_follower_list()

func _content_sacrifice(victim: CagiVillager) -> void:
	if bool(victim.data.get("dead",false)): return
	life.doctrine.event("hit",null)
	victim.data.death_cause = "ritual"
	society.report_crime(victim,-2,true)
	_remove_dead_npc(victim,false)
	suspicion += 18
	respect = clampi(respect-9,0,100)
	fear = clampi(fear+8,0,100)
	_event("KURBAN: %s ayinde yaşamını yitirdi. Köy bunu unutmayacak." % victim.data["name"])
	_v07_witnesses(victim.position)

func _v07_hurt_player(damage: int, attacker: CagiVillager) -> void:
	if game_over:
		return
	damage = conflict.incoming(damage)
	if damage>0 and player_hp>0: life.doctrine.event("hit",attacker)
	_abort_sermon()
	player_hp = maxi(0,player_hp-damage)
	v07_fx.call("emit_blood",player.position+Vector2(0,-16),11)
	_toast("%s sana vurdu! -%d HP · Q ile karşılık ver." % [attacker.data["name"],damage],2.0)
	_v07_followers_defend(attacker)
	if player_hp <= 0:
		game_over = true
		player.sermon_locked = true
		sermon_step = -1
		_event("KURUCU ÖLDÜ. Son kaydı yükleyerek yeniden dene.")
		_v07_update_death_screen()

func _v07_player_attack() -> void:
	if game_over or inside_home or v07_hub.visible or v08_panel.visible or _dialog_active() or stamina < 5:
		return
	var nearest: CagiVillager = conflict.target()
	if nearest == null:
		_toast("Yakında saldırabileceğin kimse yok.")
		return
	var cooldown: float = float(combat_cooldowns.get("player",0.0))
	if combat_clock < cooldown:
		return
	combat_cooldowns["player"] = combat_clock + 1.0
	_abort_sermon()
	stamina -= 5
	_v07_hurt_npc(nearest,10+posmod(day+roundi(combat_clock*7),9),null)
	_event("Kurucu, %s'e vurdu!" % nearest.data["name"])
	if int(nearest.data.get("hp",0)) > 0 and int(nearest.data.get("attack_target",-1)) == -2:
		_v07_followers_defend(nearest)

func _v07_corpse(at: Vector2) -> void:
	var stain: Polygon2D = Polygon2D.new()
	stain.position = at
	stain.polygon = PackedVector2Array([Vector2(-14,-2),Vector2(12,-4),Vector2(18,2),Vector2(-11,7)])
	stain.color = Color("6d171b")
	world.depth_root.add_child(stain)

func _v07_witnesses(at: Vector2) -> void:
	for npc in villagers:
		if not npc.visible or bool(npc.data.get("dead",false)):
			continue
		if npc.position.distance_to(at) > 160:
			continue
		npc.data["fear"] = mini(100,int(npc.data.get("fear",0))+13)
		npc.data["doubt"] = mini(100,int(npc.data.get("doubt",0))+7)
		npc.say("MUHAFIZLAR! CİNAYET!",4.0)
		if not bool(npc.data.get("follower",false)):
			npc.go_to(Vector2(float(npc.data["home_x"]),float(npc.data["home_y"])),"home")

func _v07_update_death_screen() -> void:
	if life!=null:
		if game_over: life.leadership.mark_death()
		life.leadership.sync_actor()
	if death_panel == null:
		death_panel = PanelContainer.new()
		death_panel.position = Vector2(410,250)
		death_panel.custom_minimum_size = Vector2(460,210)
		ui.add_child(death_panel)
		var group: VBoxContainer = VBoxContainer.new()
		group.add_theme_constant_override("separation",17)
		death_panel.add_child(group)
		var title: Label = Label.new()
		title.text = "KURUCU ÖLDÜ"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size",33)
		group.add_child(title)
		var description: Label = Label.new()
		description.text = "Karakuyu'da hikâyen sona erdi. Son kaydından devam edebilirsin."
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		group.add_child(description)
		var button: Button = Button.new()
		button.text = "SON KAYDI YÜKLE"
		button.pressed.connect(_load_game)
		group.add_child(button)
		successor_button = Button.new()
		successor_button.text = "HALEF OLARAK DEVAM ET"
		successor_button.pressed.connect(func():
			var outcome: Dictionary=life.leadership.succeed()
			_toast(outcome.reason,5)
			_v07_update_death_screen())
		group.add_child(successor_button)
		var again: Button = Button.new()
		again.text = "YENİ OYUNA BAŞLA"
		again.pressed.connect(func(): get_tree().reload_current_scene())
		group.add_child(again)
	death_panel.visible = game_over
	if successor_button!=null and life!=null:
		var access: Dictionary=life.leadership.eligibility()
		successor_button.disabled=not access.ok
		successor_button.tooltip_text=access.reason
	if game_over:
		v07_hub.visible = false
		v07_home.visible = false
		v08_panel.visible = false

func _leadership_resume() -> void:
	_abort_sermon()
	for person in villagers: conflict.disengage(person)
	if life!=null:
		if inside_home and life.visits.active_id.is_empty():
			life.capture_home()
			life.exit_home()
		life.visits.close()
		life.home_visitors.dismiss()
		life.exploration.cave().inside=false
		life.journey.data().active=false
		life.journey.hide()
		life.close()
		life.quick.hide()
	inside_home=false
	v07_home.hide()
	v07_hub.hide()
	v08_panel.hide()
	dialog_mode=""
	choice_panel.hide()
	player.sermon_locked=false
	if death_panel!=null: death_panel.hide()
	_update_routines()
	if life!=null: life.leadership.sync_actor()
	_update_all_ui()

func _abort_sermon() -> void:
	if sermon_step == -1:
		return
	sermon_step = -1
	sermon_session_gains.clear()
	sermon_trust_baselines.clear()
	sermon_speech_count = 0
	sermon_listening_seconds = 0.0
	audience.clear()
	pending_audience.clear()
	_set_free_sermon_visible(false)
	choice_panel.visible = false
	player.sermon_locked = false
	_update_routines()
	_event("Vaaz çatışma nedeniyle kesildi.")

func _open_v08() -> void:
	if game_over or v07_hub.visible or _dialog_active() or sermon_step != -1 or conflict.active():
		_toast("Önce konuşmayı, vaazı veya kavgayı tamamla.")
		return
	v08_panel.call("sync",society,villagers)
	v08_panel.visible = true
	if inside_home:
		v07_home.hide()
		if life != null and not life.visits.active_id.is_empty(): life.visits.room.hide()
	utility_popup.visible = false
	player.sermon_locked = true

func _v08_access(action_name: String) -> Dictionary:
	if life == null:
		return {"ok":true,"reason":""}
	if action_name == "role":
		return life.career.capability("leadership")
	if action_name in ["debate","rival_peace"]:
		return life.career.capability("politics")
	return {"ok":true,"reason":""}

func _v08_action(action_name: String, payload: Dictionary) -> void:
	if action_name == "close":
		v08_panel.visible = false
		if inside_home:
			if life != null and not life.visits.active_id.is_empty(): life.visits.room.show()
			else: v07_home.show()
		player.sermon_locked = inside_home or sermon_step != -1 or game_over
		return
	if action_name == "noop" or game_over:
		return
	var access: Dictionary = _v08_access(action_name)
	if not access.ok:
		_toast(str(access.reason))
		return
	if action_name.begins_with("omen_"):
		_omen_action(action_name.trim_prefix("omen_"),payload)
		return
	society.action(action_name,payload)
	_update_follower_list()
	_v07_apply_outfit()
	if v08_panel.visible:
		v08_panel.call("sync",society,villagers)

func _omen_action(action_name: String, payload: Dictionary) -> void:
	if game_over:
		return
	if action_name in ["start_content","use_content"]:
		var identifier := str(payload.get("id",""))
		var entry: Dictionary = omens.content_entry(identifier)
		if entry.get("category","") in ["spell","ritual"]:
			var access: Dictionary = life.knowledge.can_cast(identifier)
			if not access.ok:
				_toast(access.reason)
				return
	match action_name:
		"proclaim": omens.proclaim(str(payload.get("kind","")),int(payload.get("days",3)))
		"explain": omens.explain(str(payload.get("choice","")))
		"ritual": omens.schedule(str(payload.get("place","")),int(payload.get("hour",20)),str(payload.get("offering","")),payload.get("participants",[]))
		"start_content":
			if not omens.start_content_ritual(str(payload.get("id","")),payload.get("selection",{})):
				_toast("Ayin planlanamadı: maliyet, koşullar, roller veya 24 saatlik hazırlık süresini kontrol et.")
		"use_content":
			if not omens.use_content(str(payload.get("id","")),payload.get("selection",{})):
				_toast("İçerik kullanılamadı: kilit, maliyet, koşul veya bekleme süresi.")
		"content_step":
			if not omens.runner.perform_step(str(payload.get("action","")),payload.get("confirmation",{})):
				_toast("Adım uygulanamadı: saat, alan, kişiler, malzeme ve onayı kontrol et.")
		"cancel_content": omens.runner.cancel("Lider ayini iptal etti.")
		"save_recipe":
			var definition: Dictionary = omens.content_entry(str(payload.get("id","")))
			definition["selection_defaults"] = payload.get("selection",{}).duplicate(true)
			if omens.save_recipe(str(payload.get("name","")),definition).is_empty(): _toast("Tarif kaydedilemedi: geçerli ayin ve 1–80 karakterlik isim gerekli.")
		"delete_recipe": omens.delete_recipe(str(payload.get("id","")))
	_update_ritual_marker()
	if v08_panel.visible:
		v08_panel.call("sync",society,villagers)

func _update_ritual_marker() -> void:
	if ritual_marker != null:
		ritual_marker.queue_free()
		ritual_marker = null
	var current: Dictionary = omens.runner.state if omens.runner.active() else omens.ritual
	if current.get("status","") not in ["scheduled","gathering","performing"]:
		return
	ritual_marker = Node2D.new()
	ritual_marker.position = omens.site(current["place"])
	world.add_child(ritual_marker)
	var circle: Line2D = Line2D.new()
	circle.width = 3.0
	circle.default_color = Color("d5b478")
	for index in range(33):
		var angle: float = float(index)*TAU/32.0
		circle.add_point(Vector2(cos(angle)*65,sin(angle)*35))
	ritual_marker.add_child(circle)
	var caption: Label = Label.new()
	caption.text = "RİTÜEL ALANI"
	caption.position = Vector2(-50,-60)
	ritual_marker.add_child(caption)
	if current.get("symbol",false):
		var symbol: Line2D = Line2D.new()
		symbol.width = 3
		symbol.default_color = Color("ede1cb")
		for point in [Vector2(0,-32),Vector2(42,22),Vector2(-42,22),Vector2(0,-32)]: symbol.add_point(point)
		ritual_marker.add_child(symbol)
	if current.get("candles",false):
		for offset in [Vector2(-50,0),Vector2(50,0)]:
			var candle: Polygon2D = Polygon2D.new()
			candle.polygon = PackedVector2Array([Vector2(-4,8),Vector2(4,8),Vector2(0,-10)])
			candle.color = Color("ffd778")
			candle.position = offset
			ritual_marker.add_child(candle)
