extends SceneTree
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value: failures.append(message)
func run() -> void:
	var game = load("res://scripts/Game.gd").new()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var staff = game.life.workplace_staff
	var record := {"version":1,"shops":{"fixture":{"region":"karakuyu","owner":4,"type":"market","capacity":2,"workers":{"8":{"last_hour":1,"paid":0,"worked_hours":0,"arrears":0}}}}}
	game.life.state.data.living.workplace_staff = JSON.parse_string(JSON.stringify(record))
	check(staff.has_contract({"id":4.0,"uid":"karakuyu:4"}),"loaded numeric owner retains contract; cannot be hired elsewhere")
	check(staff.contract({"id":8.0,"uid":"karakuyu:8"})=="fixture","loaded numeric employee resolves canonical worker key")
	check(staff.contract({"id":8.0})=="fixture","missing uid fallback canonicalizes numeric identity")
	check(not staff.has_contract({"id":8.0,"uid":"sile:8"}),"same numeric person in another region remains distinct")
	check(preload("res://scripts/life/WorkplaceStaffSchema.gd").valid(staff.data()),"round-tripped staff validates")
	game.free()
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("WorkplaceIdentityTest PASS")
	quit(0 if failures.is_empty() else 1)
