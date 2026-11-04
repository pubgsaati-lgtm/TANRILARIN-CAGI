extends SceneTree
const EDITOR=preload("res://scripts/life/WorldEditor.gd")
func _initialize():
	var doc={"schema_version":1,"regions":{"karakuyu":[],"sile":[]},"native_positions":{"karakuyu":{"legacy_1":[800,400],"legacy_2":[1500,500],"legacy_6":[1800,1200],"founder":[1500,1300]}}}
	var ok=EDITOR.valid(doc)
	ok=ok and EDITOR.native_point("karakuyu","legacy_1",Vector2(922,460),doc)==Vector2(802,432)
	ok=ok and EDITOR.native_point("karakuyu","legacy_2",Vector2(1605,524),doc)==Vector2(1500,530)
	ok=ok and EDITOR.native_point("karakuyu","legacy_6",Vector2(1710,1216),doc)==Vector2(1800,1234)
	ok=ok and EDITOR.authored_position(doc,"karakuyu","native_positions","founder",Vector2.ZERO)==Vector2(1500,1300)
	if ok: print("NativeRelocationTest PASS")
	else: push_error("Native building doorway offsets failed")
	quit(0 if ok else 1)
