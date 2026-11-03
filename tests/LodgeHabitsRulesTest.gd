extends SceneTree
func _initialize() -> void:
	var rules=load("res://scripts/life/LodgeHabits.gd")
	if rules==null: quit(1); return
	var p={"uid":"visitor","life_hunger":0,"life_thirst":0,"drink_preference":"water"}
	assert(not rules.accepts(p,"tea"))
	p.life_thirst=60
	assert(not rules.accepts(p,"tea") and rules.accepts(p,"water"))
	p.drink_preference="tea"
	assert(rules.accepts(p,"tea"))
	p.life_thirst=0
	assert(rules.accepts(p,"tea"),"tea is hospitality, not only thirst treatment")
	p.life_hunger=40
	assert(rules.accepts(p,"bread"))
	print("LodgeHabitsRulesTest PASS")
	quit()
