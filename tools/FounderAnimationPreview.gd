extends SceneTree
class Preview extends Control:
	var actor = preload("res://scripts/visual/FounderAnimation.gd").new()
	func _process(delta: float) -> void:
		actor.elapsed += delta
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(0,0,1120,620),Color("242b30"))
		for direction in range(8):
			var at := Vector2(155+(direction%4)*270,270+int(direction/4)*240)
			draw_line(at-Vector2(100,0),at+Vector2(100,0),Color("aa9560"),1)
			actor.paint(self,at,direction,180)
			draw_string(ThemeDB.fallback_font,at+Vector2(-45,40),["Ön","Sol","Sağ","Arka","Ön sağ","Ön sol","Arka sağ","Arka sol"][direction],HORIZONTAL_ALIGNMENT_LEFT,-1,20)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size = Vector2i(1120,620)
	var view := Preview.new()
	root.add_child(view)
	var options := OptionButton.new()
	options.position = Vector2(24,25)
	options.size = Vector2(530,45)
	var names := {"idle":"Ayakta bekleme","walk":"Yürüme","sit_down":"Koltuğa oturma","chair_idle":"Koltukta bekleme","floor_idle":"Yerde oturma (geçiş yok)","stand_up":"Koltuktan kalkma","stand_up_alt":"Alternatif kalkma","chair_talk":"Oturarak konuşma","talk":"Talking dosyası — oturan poz","argue":"Ayakta tartışma","carry_walk":"Yük taşıyarak yürüme","walk_alt":"Alternatif yürüyüş","pickup":"Yerden alma","backward":"Geri yürüme"}
	for key in names: options.add_item(names[key])
	options.item_selected.connect(func(index):
		view.actor.play(names.keys()[index])
		view.actor.elapsed = 0
		view.actor.sitting = view.actor.clip in ["chair_idle","floor_idle","chair_talk","talk"])
	view.add_child(options)
	var restart := Button.new()
	restart.text = "Yeniden oynat"
	restart.position = Vector2(580,25)
	restart.size = Vector2(170,45)
	restart.pressed.connect(func(): view.actor.elapsed = 0)
	view.add_child(restart)
	var note := Label.new()
	note.text = "Animasyon önizleme · Kayıt dosyalarına dokunmaz.\nTek seferlik hareketler sonunda durur; tekrar için Yeniden oynat."
	note.position = Vector2(24,575)
	view.add_child(note)
	if "--capture" in OS.get_cmdline_user_args():
		view.actor.play("walk")
		view.actor.elapsed = 0.3
		view.set_process(false)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.test-runs/founder-eight-directions.png")
		quit()
