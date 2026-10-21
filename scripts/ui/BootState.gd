extends RefCounted
## Only the startup request crosses from the title screen into Game.
## No saved-game data or global player state is changed by this bridge.
static var action: String = ""
static var player_name: String = "Kurucu"
static var save_path: String = ""

static func clean_name(raw: String) -> String:
	var name_text := raw.strip_edges().substr(0,24)
	return "Kurucu" if name_text.is_empty() else name_text
