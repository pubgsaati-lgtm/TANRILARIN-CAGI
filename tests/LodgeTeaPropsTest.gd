extends SceneTree
func _initialize() -> void:
	var script=load("res://scripts/visual/LodgeTeaProps.gd")
	if script==null: quit(1); return
	var job={"kind":"tea","applied":true,"stage":2,"stages":[{"type":"serve","done":false},{"type":"serve","done":true},{"type":"collect","done":false}]}
	assert(script.portions(job)==1)
	job.stages[0].done=true
	assert(script.portions(job)==0)
	job.applied=false
	assert(not script.carrying(job))
	job.applied=true
	assert(script.carrying(job))
	assert(not script.carrying({"kind":"clean","applied":true,"stage":2}))
	print("LodgeTeaPropsTest PASS")
	quit()
