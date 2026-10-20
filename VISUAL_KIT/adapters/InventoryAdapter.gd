extends RefCounted
## Integer robe IDs are the only legacy garment IDs verified in this source.
signal equipment_requested(slot: String, visual_id: String)
const ALLOWED := {"armor":["", "pilgrim_coat", "iron_cuirass"], "cape":["", "crimson_cloak"], "weapon":["", "silver_sword", "wood_axe"]}
var host_command := Callable()
func project_wardrobe(style: int) -> Dictionary:
	if style < 0 or style > 5: return {}
	# Lossy cosmetic placeholder, not semantic equivalence to legacy robe colors.
	return {"armor":"pilgrim_coat", "cape":"", "weapon":""}
func project_snapshot(snapshot: Dictionary) -> Dictionary:
	if snapshot.has("wardrobe"): return project_wardrobe(int(snapshot["wardrobe"]))
	if snapshot.has("robe_style"): return project_wardrobe(int(snapshot["robe_style"]))
	return {}
func project_equipment(host_approved_visual_ids: Dictionary) -> Dictionary:
	var result := {}
	for slot in ALLOWED:
		var id := str(host_approved_visual_ids.get(slot, ""))
		result[slot] = id if id in ALLOWED[slot] else ""
	return result
func request_equipment(slot: String, visual_id: String) -> bool:
	if not ALLOWED.has(slot) or not visual_id in ALLOWED[slot]: return false
	equipment_requested.emit(slot, visual_id)
	if host_command.is_valid(): host_command.call(slot, visual_id)
	return true
