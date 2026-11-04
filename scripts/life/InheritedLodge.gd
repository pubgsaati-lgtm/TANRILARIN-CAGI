extends RefCounted
static func identifier(life) -> String:
	for id in life.state.data.properties:
		var home: Dictionary=life.state.data.properties[id]
		if home.get("inherited_lodge",false) and -1 in home.get("owners",[]): return str(id)
	return ""
static func ensure(life) -> String:
	var existing=identifier(life)
	if not existing.is_empty(): return existing
	for id in life.state.data.properties:
		var home: Dictionary=life.state.data.properties[id]
		if home.get("region","")=="karakuyu" and home.get("building_kind","")=="dergah" and -1 in home.get("owners",[]):
			home.inherited_lodge=true
			return str(id)
	var id=life.career.rewards.find_lodge()
	if id.is_empty(): return ""
	var home: Dictionary=life.state.data.properties[id]
	# Do not replace an occupied or privately owned deed.
	if not home.get("owners",[]).is_empty() or not home.get("residents",[]).is_empty(): return ""
	home.owners=[-1]
	home.inherited_lodge=true
	home.name="Baba yadigârı dergâh"
	home.public_access=false
	home.price=0
	life.refresh_markers()
	return id
