extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var life = game.life
	check(life.funerals.has_method("respond"),"interactive funeral API exists")
	if life.funerals.has_method("respond"):
		life.career.data().contract = {"region":life.state.data.region_id,"venue":"karakuyu.mosque","accepted":life.state.now(),"missed":0,"paid":0,"miss_limit":5}
		var dead: Dictionary = game.villagers[0].data
		dead.dead = true
		life.burials.advance(life.state.now())
		var record: Dictionary = life.powers.data().deaths[dead.uid]
		check(life.funerals.invitation().get("uid","")==dead.uid,"death invites contracted imam")
		life.funerals.ui._process(0.1)
		check(life.funerals.ui.visible and life.funerals.ui.accept.text=="Cenazeyi yöneteceğim","invitation is playable button")
		life.funerals.ui.accept.pressed.emit()
		check(record.invitation=="accepted","accept invitation through UI")
		game.player.position = life.burials.position_for(record)
		life.funerals.advance(float(record.burial_at))
		life.funerals.ui._process(0.1)
		check(not life.funerals.ui.accept.disabled and life.funerals.ui.accept.text=="Defin başlasın","cemetery start button")
		life.funerals.ui.accept.pressed.emit()
		check(record.funeral_stage=="carry","start through cemetery UI")
		record.invite_until = float(record.stage_at)+10
		for stage in ["carry","dig","lower","cover","prayer"]:
			check(record.funeral_stage==stage,"visible stage "+stage)
			var resume_state = load("res://scripts/life/LifeState.gd").new()
			check(resume_state.restore(life.state.snapshot()).is_empty(),"mid-stage save "+stage)
			check(resume_state.data.living.deaths[dead.uid].funeral_stage==stage,"mid-stage restores "+stage)
			life.funerals.advance(float(record.stage_at)+float(life.funerals.duration(stage)))
		check(record.invitation=="accepted","started ceremony retains accepted imam after invitation deadline")
		check(record.funeral_stage=="amin" and not record.buried,"late-start prayer still awaits Amin")
		life.funerals.ui._process(0.1)
		check(life.funerals.ui.accept.text=="Amin","Amin visible button")
		life.funerals.ui.accept.pressed.emit()
		check(record.buried,"permanent grave")
		check(not life.funerals.amin(dead.uid).ok,"cannot repeat completion")
		var second: Dictionary = game.villagers[2].data
		second.dead = true
		life.burials.advance(life.state.now())
		var waiting: Dictionary = life.powers.data().deaths[second.uid]
		check(waiting.invitation=="pending","second death queues invitation")
		life.funerals.advance(float(waiting.invite_until)+1000)
		check(waiting.buried,"timeout substitute completes without waiting forever")
		var validator = load("res://scripts/life/LifeState.gd").new()
		var errors: Array = validator.restore(life.state.snapshot())
		check(errors.is_empty(),"funeral state saves: "+str(errors))
	game.free()
	for message in failures: push_error(message)
	if failures.is_empty(): print("FuneralCeremonyTest PASS")
	quit(0 if failures.is_empty() else 1)
