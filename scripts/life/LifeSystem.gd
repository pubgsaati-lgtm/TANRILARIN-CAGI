extends Node

var game
var continuity = preload("res://scripts/life/VillageContinuity.gd").new()
var garden = preload("res://scripts/life/HomeGarden.gd").new()
var visit_reputation = preload("res://scripts/life/VisitReputation.gd").new()
var village_letters = preload("res://scripts/life/VillageLetters.gd").new()
var member_offers = preload("res://scripts/life/MemberOffers.gd").new()
var village_scenes = preload("res://scripts/life/VillageScenes.gd").new()
var road_party = preload("res://scripts/life/RoadParty.gd").new()
var offscreen_village = preload("res://scripts/life/OffscreenVillage.gd").new()
var village_calendar = preload("res://scripts/life/VillageCalendar.gd").new()
var road_discoveries = preload("res://scripts/life/RoadDiscoveries.gd").new()
var outlook = preload("res://scripts/life/WorldOutlook.gd").new()
var travel_conditions = preload("res://scripts/life/TravelConditions.gd").new()
var duty_consent = preload("res://scripts/life/DutyConsent.gd").new()
var lodge = preload("res://scripts/life/LodgeLife.gd").new()
var conversation_care = preload("res://scripts/life/ConversationCare.gd").new()
var conversation = preload("res://scripts/life/LiveConversation.gd").new()
var broadcast_equipment = preload("res://scripts/life/BroadcastEquipment.gd").new()
var conversation_panel
var faith_books = preload("res://scripts/life/FaithBooks.gd").new()
var first_chapter = preload("res://scripts/life/FirstChapter.gd").new()
var narrative = preload("res://scripts/life/LivingNarrativeV2.gd").new()
var history = preload("res://scripts/life/CommunityHistory.gd").new()
var politics = preload("res://scripts/life/BeliefPolitics.gd").new()
var seasonal = preload("res://scripts/life/SeasonalSurvival.gd").new()
var mystery = preload("res://scripts/life/MysteryChapter.gd").new()
var mystery_panel
var leadership = preload("res://scripts/life/Leadership.gd").new()
var consequences = preload("res://scripts/life/Consequences.gd").new()
var doctrine = preload("res://scripts/life/Doctrine.gd").new()
var dialogue = preload("res://scripts/life/DialogueDirector.gd").new()
var home_visitors = preload("res://scripts/life/HomeVisitors.gd").new()
var exploration = preload("res://scripts/life/Exploration.gd").new()
var chapter = preload("res://scripts/life/VillageChapter.gd").new()
var visits = preload("res://scripts/life/VisitsAndShops.gd").new()
const INTERACTIONS = preload("res://scripts/life/InteractionResolver.gd")
var library = preload("res://scripts/life/Library.gd").new()
var interiors = preload("res://scripts/life/InteriorObjects.gd").new()
var hidden_rooms = preload("res://scripts/life/HiddenRooms.gd").new()
var arcane = preload("res://scripts/life/ArcaneStudy.gd").new()
var knowledge = preload("res://scripts/life/KnowledgeProgression.gd").new()
var alchemy = preload("res://scripts/life/AlchemyHealer.gd").new()
var activities = preload("res://scripts/life/PhysicalActivities.gd").new()
var visuals = preload("res://scripts/life/VisualAssets.gd").new()
var visual_props = preload("res://scripts/life/VisualProps.gd").new()
var personality = preload("res://scripts/life/Personality.gd").new()
var progression = preload("res://scripts/life/Progression.gd").new()
var quick
var village_map
var journey
var player_action
var blueprint = preload("res://scripts/life/WorldBlueprint.gd").new()
var leisure = preload("res://scripts/life/VillageLeisure.gd").new()
var shop_customers = preload("res://scripts/life/ShopCustomers.gd").new()
var daily = preload("res://scripts/life/DailyLife.gd").new()
var social_life = preload("res://scripts/life/SocialLife.gd").new()
var stories = preload("res://scripts/life/WorldStories.gd").new()
var state
var catalog
var tuning = preload("res://scripts/life/LivingTuning.gd").new()
var zones = preload("res://scripts/life/WorldZones.gd").new()
var events = preload("res://scripts/life/EventRules.gd").new()
var property_links = preload("res://scripts/life/PropertyLinks.gd").new()
var civic_links = preload("res://scripts/life/CivicLinks.gd").new()
var seat_conversations = preload("res://scripts/life/SeatConversations.gd").new()
var economy = preload("res://scripts/life/Economy.gd").new()
var storage = preload("res://scripts/life/HomeStorage.gd").new()
var sleeping = preload("res://scripts/life/SleepSchedule.gd").new()
var powers = preload("res://scripts/life/SpiritualPower.gd").new()
var burials = preload("res://scripts/life/Burials.gd").new()
var funerals = preload("res://scripts/life/Funerals.gd").new()
var escort = preload("res://scripts/life/Escort.gd").new()
var lessons = preload("res://scripts/life/Lessons.gd").new()
var personal_prayer = preload("res://scripts/life/PersonalPrayer.gd").new()
var worship = preload("res://scripts/life/Worship.gd").new()
var career = preload("res://scripts/life/ReligiousCareer.gd").new()
var demography = preload("res://scripts/life/Demography.gd").new()
var relationships = preload("res://scripts/life/Relationships.gd").new()
var escort_tick := 0.0
var needs = preload("res://scripts/life/Needs.gd").new()
var requests = preload("res://scripts/life/Requests.gd").new()
var calls = preload("res://scripts/life/SermonCalls.gd").new()
var properties = preload("res://scripts/life/Properties.gd").new()
var effects = preload("res://scripts/life/WorldEffects.gd").new()
var regions = preload("res://scripts/life/Regions.gd").new()
var messages = preload("res://scripts/life/Messages.gd").new()
var operations = preload("res://scripts/life/Operations.gd").new()
var community = preload("res://scripts/life/Community.gd").new()
var tailoring = preload("res://scripts/life/Tailoring.gd").new()
var gatherings = preload("res://scripts/life/Gatherings.gd").new()
var workplace_staff = preload("res://scripts/life/WorkplaceStaff.gd").new()
var settlement = preload("res://scripts/life/Settlement.gd").new()
var housing = preload("res://scripts/life/Housing.gd").new()
var population = preload("res://scripts/life/Population.gd").new()
var districts = preload("res://scripts/life/Districts.gd").new()
var construction = preload("res://scripts/life/Construction.gd").new()
var households = preload("res://scripts/life/Households.gd").new()
var social_groups = preload("res://scripts/life/SocialGroups.gd").new()
var supply = preload("res://scripts/life/Supply.gd").new()
var broadcast_network = preload("res://scripts/life/BroadcastNetwork.gd").new()
var voice
var panel
var markers: Node2D
var home_id := "karakuyu.founder_home"
var saved_founder: Dictionary = {}
var status: Label
var inventory_button: Button
var scrim: ColorRect
var interaction_hint: Label
var power_bars: Dictionary = {}

func setup(owner_game) -> void:
	game = owner_game
	player_action = preload("res://scripts/life/ActionVisual.gd").new()
	game.player.add_child(player_action)
	state = game.life_state
	catalog = game.life_catalog
	first_chapter.setup(self)
	faith_books.setup(self)
	narrative.setup(self)
	for service in [history,politics,leadership,consequences]: service.setup(self)
	for service in [library,interiors,hidden_rooms,arcane]: service.setup(self)
	activities.setup(self)
	visual_props.setup(self)
	personality.setup(self)
	progression.setup(self)
	for service in [continuity,garden,visit_reputation,village_letters,member_offers,village_scenes,road_party]: service.setup(self)
	offscreen_village.setup(self)
	village_calendar.setup(self)
	road_discoveries.setup(self)
	outlook.setup(self)
	travel_conditions.setup(self)
	duty_consent.setup(self)
	quick = preload("res://scripts/life/QuickInteraction.gd").new()
	quick.life = self
	game.ui.add_child(quick)
	journey = preload("res://scripts/life/Journey.gd").new()
	journey.life = self
	game.ui.add_child(journey)
	blueprint.load_config("res://content/living/world.json")
	daily.setup(self)
	shop_customers.setup(self)
	leisure.setup(self)
	social_life.setup(self)
	stories.setup(self)
	tuning.load_config("res://content/living/tuning.json")
	zones.setup(self)
	events.setup(self)
	property_links.setup(self)
	civic_links.setup(self)
	seat_conversations.setup(self)
	for service in [economy,storage,sleeping,needs,requests,calls,properties,effects,regions,messages,operations,community,tailoring,gatherings,workplace_staff,settlement,housing,population,districts,construction,households,social_groups,supply,broadcast_network]: service.setup(self)
	needs.initialize()
	requests.initialize_people()
	properties.initialize_region()
	preload("res://scripts/life/WorldEditor.gd").ensure_properties(self)
	preload("res://scripts/life/WorldEditor.gd").sync_authored_home_positions(self)
	economy.restock(game.day)
	regions.templates = game.initial_profiles.duplicate(true)
	community.initialize()
	game.v07_home.life = self
	voice = preload("res://scripts/life/VoiceBroadcast.gd").new()
	add_child(voice)
	voice.setup(game)
	var ritual_visual = preload("res://scripts/life/RitualVisual.gd").new()
	ritual_visual.life = self
	game.add_child(ritual_visual)
	panel = preload("res://scripts/life/LifePanel.gd").new()
	panel.life = self
	game.ui.add_child(panel)
	scrim = ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02,0.025,0.03,0.6)
	scrim.z_index = 59
	scrim.hide()
	game.ui.add_child(scrim)
	game.ui.move_child(scrim,panel.get_index())
	interaction_hint = Label.new()
	interaction_hint.position = Vector2(500,610)
	interaction_hint.size = Vector2(280,34)
	interaction_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_hint.add_theme_stylebox_override("normal",preload("res://scripts/V08Skin.gd").panel())
	interaction_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction_hint.hide()
	game.ui.add_child(interaction_hint)
	status = Label.new()
	status.position = Vector2(365,77)
	status.add_theme_font_size_override("font_size",12)
	status.add_theme_color_override("font_color",Color("e9ce94"))
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(status)
	var button := Button.new()
	inventory_button = button
	button.text = "I · Çanta"
	button.position = Vector2(455,665)
	button.size = Vector2(110,36)
	preload("res://scripts/V08Skin.gd").button(button)
	button.pressed.connect(func(): open("inventory"))
	game.ui.add_child(button)
	powers.setup(self)
	knowledge.setup(self)
	alchemy.setup(self)
	burials.setup(self)
	funerals.setup(self)
	escort.setup(self)
	lessons.setup(self)
	worship.setup(self)
	personal_prayer.setup(self)
	career.setup(self)
	demography.setup(self)
	relationships.setup(self)
	powers.data()
	for index in range(2):
		var kind: String = ["cinni","ilahi"][index]
		var bar := ProgressBar.new()
		bar.position = Vector2(760+index*155,77)
		bar.size = Vector2(145,24)
		bar.show_percentage = false
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("713c79") if kind=="cinni" else Color("9b8240")
		bar.add_theme_stylebox_override("fill",fill)
		var caption := Label.new()
		caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.add_theme_font_size_override("font_size",12)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_child(caption)
		game.ui.add_child(bar)
		power_bars[kind] = {"bar":bar,"caption":caption}
	chapter.setup(self)
	for service in [doctrine,dialogue,home_visitors,exploration]: service.setup(self)
	seasonal.setup(self)
	seasonal.initialize()
	mystery.setup(self)
	mystery_panel = preload("res://scripts/life/MysteryPanel.gd").new()
	game.add_child(mystery_panel)
	mystery_panel.setup(self)
	visits.setup(self)
	settlement.seed_native_workplaces()
	visits.configure_region()
	lodge.setup(self)
	conversation_care.setup(self)
	conversation.setup(self)
	broadcast_equipment.setup(self)
	conversation_panel = preload("res://scripts/life/LiveConversationPanel.gd").new()
	conversation_panel.life = self
	game.ui.add_child(conversation_panel)
	refresh_markers()
	# GUI hit testing uses sibling order, not CanvasItem.z_index.
	game.ui.move_child(quick,-1)
	village_map = preload("res://scripts/life/VillageMap.gd").new()
	game.ui.add_child(village_map)
	village_map.setup(game)
	village_map.visibility_changed.connect(sync_modal_input)
	quick.visibility_changed.connect(sync_modal_input)

func sync_modal_input() -> void:
	var modal: bool = village_map.visible or panel.visible or quick.visible or game.v07_hub.visible or game.v08_panel.visible
	game.player.sermon_locked = modal or game.inside_home or game.game_over or game.sermon_step != -1
	game.v07_home.set_process_input(not modal)
	game.v07_home.set_process(not modal)
	visits.room.set_process_input(not modal)
	visits.room.set_process(not modal)

func _process(_delta: float) -> void:
	if state == null: return
	conversation.tick(_delta)
	lodge.tick(_delta)
	first_chapter.tick(_delta)
	faith_books.tick(_delta)
	personal_prayer.tick()
	if personal_prayer.active():
		if player_action.action!="worship": player_action.play("worship",1)
		else: player_action.remaining = 1
	if village_map != null and village_map.visible:
		sync_presentation()
		return
	visits.tick(_delta)
	shop_customers.tick(_delta)
	leisure.tick(_delta)
	home_visitors.tick()
	sync_presentation()
	if journey!=null and journey.data().active: return
	player_action.visible = not game.inside_home
	for meeting in state.data.meetings.values():
		if meeting.get("status")=="gathering" and meeting.has("worship") and worship.present(meeting):
			if player_action.action!="worship": player_action.play("worship",1)
			else: player_action.remaining = 1
			break
	escort_tick += _delta
	if escort_tick>=0.5 and not panel.visible and not game.game_over:
		escort_tick = 0
		continuity.tick()
		escort.tick()
		funerals.tick()
		property_links.tick()
		social_life.tick()
		personality.tick()
		doctrine.tick()
		game.player.condition_speed=requests.movement_multiplier(exploration.data().player)
		for person in game.villagers: person.status_speed=requests.movement_multiplier(person.data)
	var player_needs: Dictionary = state.data.needs.get("player",{})
	status.position = Vector2(26,673)
	status.text = "Açlık  %d     Susuzluk  %d" % [int(player_needs.get("hunger",0)),int(player_needs.get("thirst",0))]
	for kind in power_bars:
		power_bars[kind].bar.value = powers.value(kind)
		power_bars[kind].caption.text = "%s %d / 100" % ["Cinni" if kind=="cinni" else "İlahi",powers.value(kind)]
	if not panel.visible and not quick.visible and not game.inside_home and not game.game_over: calls.advance(state.now())
	if is_instance_valid(markers):
		for child in markers.get_children():
			if child.has_meta("property"):
				var property: Dictionary = state.data.properties.get(child.get_meta("property"),{})
				child.modulate = Color("ff6b31") if property.has("burn_until") else (Color("907d75") if int(property.get("damage",0)) > 0 else Color.WHITE)
				if property.has("burn_until"): child.rotation = sin(Time.get_ticks_msec()/120.0)*0.025
				else: child.rotation = 0

func sync_presentation() -> void:
	var blocked: bool = panel.visible or quick.visible or (village_map != null and village_map.visible) or game.v07_hub.visible or game.v08_panel.visible or journey.data().active or game.inside_home or game._dialog_active()
	status.visible = not blocked
	scrim.visible = panel.visible or quick.visible
	interaction_hint.hide()
	inventory_button.visible = not blocked
	for entry in power_bars.values(): entry.bar.hide()
	game.hud_chrome.visible = not blocked
	var nearest: Label = null
	var best := 100.0
	# Service names live on the map and contextual E hint, not over buildings.
	for marker in markers.get_children():
		if marker is Label: marker.hide()
	var labels: Array = get_tree().get_nodes_in_group("world_captions")
	for child in labels:
		if not child is Label: continue
		child.hide()
		var distance: float = game.player.position.distance_to(child.get_meta("anchor",child.position))
		if distance<best:
			best = distance
			nearest = child
	if nearest!=null and not blocked: nearest.show()
	if not blocked:
		var selected_target := INTERACTIONS.target(self)
		if not selected_target.is_empty():
			if nearest!=null: nearest.hide()
			interaction_hint.text = "E · "+str(selected_target.label)
			interaction_hint.show()

	var speaker = null
	best = 180.0
	for person in game.villagers:
		person.bubble.hide()
		if person.bubble.text.is_empty() or not person.visible: continue
		var distance: float = person.position.distance_to(game.player.position)
		if distance<best:
			best = distance
			speaker = person
	if speaker!=null and not blocked: speaker.bubble.show()
	if activities.active() and not panel.visible and not game.v07_hub.visible and not game.v08_panel.visible:
		interaction_hint.text = "Çalışıyor · %d dk kaldı · Ayrılırsan iptal" % ceili(float(activities.data().remaining))
		interaction_hint.show()
		if player_action.action!="production": player_action.play("production",1)
		else: player_action.remaining = 1

func advance(from: float, to: float) -> void:
	continuity.advance(to)
	conversation_care.advance(to)
	seasonal.advance(from,to)
	doctrine.advance(to)
	requests.expire(exploration.data().player,to)
	activities.advance(from,to)
	personal_prayer.advance(from,to)
	daily.advance(from,to)
	offscreen_village.advance(from,to)
	stories.advance(to)
	demography.advance(to)
	relationships.advance()
	needs.advance(from,to)
	economy.restock(game.day)
	properties.advance(to)
	operations.advance(to)
	effects.advance(to)
	messages.advance(to)
	lessons.advance(from,to)
	worship.advance(from,to)
	# Execute the real meeting/door scheduler; scheduled worship alone cannot
	# move, admit, seat or dismiss NPCs without this advance call.
	gatherings.advance(to)
	community.advance(to)
	# Refresh existing forest/stone stocks before the first immigrant site starts.
	supply.advance(to)
	# Migration is daily and throttled; construction progresses only when its
	# stored stage deadline and worker/material requirements are satisfied.
	workplace_staff.advance(to)
	population.advance(to)
	construction.advance(to)
	narrative.advance(to)
	politics.advance(to)
	consequences.advance(to)
	leadership.advance(to)
	history.observe()
	lessons.advance(to,to)
	worship.advance(to,to)
	burials.advance(to)
	civic_links.initialize()
	civic_links.passive_funerals(to)
	funerals.tick()
	escort.tick()
	property_links.tick()
	for region in catalog.entries:
		if catalog.entries[region].kind != "region": continue
		for record in regions.people(region): requests.expire(record,to)

func next_checkpoint(now: float, end: float) -> float:
	var next := end
	var deadlines: Array = []
	for pending in consequences.data().cases.values():
		if pending.status in ["waiting","followup"]: deadlines.append(pending.due)
	for order in leadership.data().orders.values():
		if order.status=="pending": deadlines.append(order.due)
	for death in powers.data().deaths.values():
		if not death.buried: deadlines.append(death.burial_at)
		deadlines.append(float(death.burial_at)-int(death.get("ceremony_window",60)))
		deadlines.append(float(death.burial_at)+int(death.get("ceremony_window",60)))
	for property in state.data.properties.values():
		if property.has("construction") and not property.built: deadlines.append(property.construction.next)
	for business in state.data.businesses.values():
		if business.status == "construction": deadlines.append(business.due)
	var production: Dictionary = community.data().production
	if not production.is_empty(): deadlines.append(production.due)
	for meeting in state.data.meetings.values():
		if meeting.get("custom",false) and meeting.status in ["scheduled","gathering"]:
			deadlines.append(meeting.starts_at)
			deadlines.append(float(meeting.starts_at)+float(meeting.get("duration",120)))
	var broadcast: Dictionary = community.data().broadcast
	if not broadcast.is_empty() and float(broadcast.until)>now:
		deadlines.append(broadcast.get("next_warning",float(broadcast.until)-45))
		deadlines.append(broadcast.until)
	for deadline in deadlines:
		if float(deadline)>now+0.0001: next = minf(next,float(deadline))
	return next

func open(page: String, context: Dictionary = {}) -> void:
	if journey.data().active: return
	if game.game_over or game.conflict.active() or game._dialog_active() or (game.sermon_step != -1 and page != "gatherings"): return
	if game.v07_hub.visible or game.v08_panel.visible: return
	quick.hide()
	if page == "people" and context.has("npc"):
		if not requests.known(requests.npc(int(context.npc))):
			quick.person(int(context.npc))
			return
	game.player.sermon_locked = true
	game.v07_home.set_process_input(false)
	game.v07_home.set_process(false)
	panel.z_index = 85 if not visits.active_id.is_empty() else 60
	panel.open_page(page,context)

func close() -> void:
	if panel.page == "people": calls.dismiss(int(panel.context.get("npc",-1)))
	panel.hide()
	game.player.sermon_locked = game.inside_home or game.game_over or game.sermon_step != -1
	game.v07_home.set_process_input(true)
	game.v07_home.set_process(true)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or panel.visible or quick.visible or village_map.visible or game._dialog_active(): return
	if event.keycode==KEY_N and not game.v07_hub.visible and not game.v08_panel.visible and not first_chapter.busy():
		var focused := get_viewport().gui_get_focus_owner()
		if focused is LineEdit or focused is TextEdit: return
		first_chapter.show_journal()
		get_viewport().set_input_as_handled()
		return
	var mode: String = {KEY_F6:"follow",KEY_F7:"wait",KEY_F8:"dismiss"}.get(event.keycode,"")
	if not mode.is_empty():
		game._toast(escort.command(mode).reason)
		get_viewport().set_input_as_handled()

func interact() -> bool:
	if quick.visible or journey.data().active: return true
	if panel.visible: return true
	if game.inside_home:
		if not visits.active_id.is_empty(): visits.use_keeper(); return true
		return false
	var selected_target := INTERACTIONS.target(self)
	if selected_target.is_empty(): return false
	match selected_target.kind:
		"person": quick.person(int(selected_target.id))
		"door": game._toast(visits.interact(str(selected_target.id)).reason)
		"toolkit_door":
			var destination: String = str(selected_target.id)
			if properties.can_enter(destination):
				game._toast(enter(destination).reason)
			else:
				open("properties",{"property":destination})
		"own_home": game._v07_enter_home()
		"grave": open("grave",{"uid":selected_target.id})
		"property": open("properties",{"property":selected_target.id})
		"garden": garden.show_plot(str(selected_target.id))
		"regions": open("regions")
	return true

func enter(identifier: String) -> Dictionary:
	if not properties.can_enter(identifier) or not properties.at_property(identifier): return {"ok":false,"reason":"Eve erişimin yok veya kapıda değilsin."}
	close()
	if identifier == "karakuyu.founder_home":
		game._v07_enter_home()
		return {"ok":true,"reason":"Eve girdin."}
	saved_founder = {"home_items":game.home_items.duplicate(true),"home_layout_started":game.home_layout_started,"fire_lit":game.fire_lit}
	var property: Dictionary = state.data.properties[identifier]
	home_id = identifier
	game.home_items = property.layout.duplicate(true)
	game.home_layout_started = property.furnished
	game.fire_lit = property.fire_lit
	game.inside_home = true
	game.v07_home.configure(game.home_items,false)
	game.v07_home.set_fire_lit(game.fire_lit)
	game.home_layout_started = true
	game.v07_home.show()
	game.player.sermon_locked = true
	return {"ok":true,"reason":"Eve girdin."}

func capture_home() -> void:
	if visits != null and not visits.active_id.is_empty(): return
	if not game.inside_home or not state.data.properties.has(home_id): return
	var property: Dictionary = state.data.properties[home_id]
	if properties.can_edit(home_id):
		if game.v07_home.FLOORPLANS.active(game.v07_home):
			game.v07_home.FLOORPLANS.capture(game.v07_home)
		else:
			property.layout = game.v07_home.snapshot()
		property.furnished = not property.layout.is_empty()
	property.fire_lit = game.fire_lit

func exit_home() -> void:
	capture_home()
	if not saved_founder.is_empty():
		game.home_items = saved_founder.home_items.duplicate(true)
		game.home_layout_started = saved_founder.home_layout_started
		game.fire_lit = saved_founder.fire_lit
		saved_founder.clear()
	home_id = str(state.data.region_id)+".founder_home"

func refresh_markers() -> void:
	# New editor properties are installed once; older deeds and layouts are never rewritten.
	preload("res://scripts/life/WorldEditor.gd").ensure_properties(self)
	worship.ensure_public_schedule()
	districts.apply()
	storage.initialize()
	if is_instance_valid(markers): markers.queue_free()
	markers = Node2D.new()
	game.world.depth_root.add_child(markers)
	markers.y_sort_enabled = true
	var garden_visual=preload("res://scripts/life/GardenVisual.gd").new()
	garden_visual.life=self
	markers.add_child(garden_visual)
	var graves = preload("res://scripts/life/GraveVisual.gd").new()
	graves.life = self
	markers.add_child(graves)
	var visitors = preload("res://scripts/life/VisitorVisual.gd").new()
	visitors.life = self
	markers.add_child(visitors)
	game.world.property_footprints.clear()
	add_marker(Vector2(1250,1500),"KÖY YOLU · E",Color("b6a06a"))
	for identifier in catalog.entries:
		var entry: Dictionary = catalog.entries[identifier]
		if entry.kind == "shop" and entry.region == state.data.region_id: add_marker(Vector2(entry.x,entry.y),str(entry.name)+" · E",Color("c89b50"))
	for resource in zones.resources(state.data.region_id):
		if supply.NODES.has(resource):
			var resource_visual = preload("res://scripts/life/ResourceVisual.gd").new()
			resource_visual.kind = resource
			resource_visual.position = zones.center(state.data.region_id,resource)
			markers.add_child(resource_visual)
			add_marker(zones.center(state.data.region_id,resource),str(supply.NODES[resource].job)+" çalışma alanı",Color("c1d6a2"))
	for kind in zones.entries(state.data.region_id):
		if kind in ["water","hunting"]:
			var zone_visual = preload("res://scripts/life/ZoneVisual.gd").new()
			zone_visual.life = self
			zone_visual.kind = kind
			markers.add_child(zone_visual)
		if kind not in zones.resources(state.data.region_id):
			add_marker(zones.center(state.data.region_id,kind),zones.NAMES[kind]+" · I / Bölgeler",Color("c1d6a2"))
	civic_links.initialize()
	for identifier in civic_links.officials():
		if str(identifier).begins_with(str(state.data.region_id)+":"):
			add_marker(civic_links.workplace(state.data.region_id,str(identifier).get_slice(":",1)),"MUHTARLIK · 09:00–17:00",Color("d8bd7a"))
	for identifier in state.data.properties:
		var property: Dictionary = state.data.properties[identifier]
		if property.region != state.data.region_id: continue
		if property.has("secret_parent"): continue
		var visual = preload("res://scripts/life/PropertyVisual.gd").new()
		visual.property = property
		visual.position = Vector2(property.x,property.y-30)
		if property.get("extra",false) and property.built and not property.get("visual_from_map",false):
			var cottage = preload("res://scripts/CottageExterior.gd").new()
			cottage.building_kind = property.get("building_kind","house")
			cottage.position = visual.position
			markers.add_child(cottage)
			game.world.property_footprints.append(Rect2(cottage.position+Vector2(-82,-46),Vector2(164,46)))
		markers.add_child(visual)
		for speaker in property.get("speakers",[]):
			add_marker(supply.point(speaker),"◉ Hoparlör",Color("d6b56c"))
		var label := add_marker(Vector2(property.x,property.y),str(property.name)+" · E",Color("a7bcb0"))
		label.set_meta("property",identifier)
		if identifier == "karakuyu.founder_home" and is_instance_valid(game.home_model):
			game.home_model.building_kind = property.get("building_kind","house")
			game.home_model.queue_redraw()
	game.world._build_navigation()

func add_marker(at: Vector2, caption: String, color: Color) -> Label:
	var label := Label.new()
	label.position = at+Vector2(-70,-38)
	label.text = caption
	label.add_theme_font_size_override("font_size",12)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	label.z_index = 4
	label.set_meta("anchor",at)
	label.hide()
	markers.add_child(label)
	return label
