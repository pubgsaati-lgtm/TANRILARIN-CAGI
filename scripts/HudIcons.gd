extends RefCounted

static var cache: Dictionary = {}
const PATHS := {
	"bread": '<path fill="#b78243" d="M3 21C0 11 19 1 27 7c9 8-7 22-18 20z"/><path stroke="#f3d19a" d="m10 10 4 5m3-9 4 5m-16 8 4 4"/>',
	"water": '<path fill="#658e9c" d="M11 3h10v6l5 5v13H6V14l5-5z"/><path d="M7 18h18M12 6h8"/>',
	"meat": '<path fill="#a75f55" d="M5 25C-4 12 10 2 21 5c16 4 5 23-6 23z"/><ellipse cx="17" cy="15" rx="5" ry="4" fill="#e9c6a1"/>',
	"candle": '<path fill="#d7bb76" d="M11 13h10v15H11z"/><path fill="#efa848" d="M16 2c-9 10 6 12 0 0z"/><path d="M7 29h18"/>',
	"book": '<path d="M16 8Q10 4 3 7v20q7-3 13 1 6-4 13-1V7q-7-3-13 1v20M7 12l5 1m-5 4 5 1m8-5 5-1m-5 6 5-1"/>',
	"cult": '<circle cx="16" cy="9" r="4"/><path d="M8 27v-5a8 8 0 0 1 16 0v5M4 15a3 3 0 1 0 0-6m24 6a3 3 0 1 1 0-6M2 25v-4q0-4 4-4m24 8v-4q0-4-4-4"/>',
	"spell": '<path d="m18 3-9 14h7l-2 12 10-16h-7zM5 7v5m-2-3h5m18 14v6m-3-3h6"/>',
	"home": '<path d="m3 15 13-11 13 11M7 13v15h18V13M13 28V18h6v10"/>',
	"sermon": '<path d="m5 12 20-7v22L5 20zM9 21l3 8h5l-3-6M28 12l3-2m-3 11 3 2"/>',
	"attack": '<path d="m8 24 16-20 5-1-1 6L11 26M5 20l10 9M4 29l4-5"/>',
	"talk": '<path d="M4 5h24v18H14l-7 6v-6H4zM9 11h14M9 16h9"/>',
	"ritual": '<circle cx="16" cy="16" r="12"/><path d="m16 5 10 17H6zM9 11h14l-7 15z"/>',
	"prophecy": '<path d="M2 16Q16-3 30 16 16 35 2 16Z"/><circle cx="16" cy="16" r="5"/>',
	"offering": '<path d="M5 16h22q-1 9-11 9T5 16ZM16 25v5M9 30h14M11 12q-5-5 0-9m10 9q-5-5 0-9"/>',
	"material": '<path d="m16 3 11 8-4 15-7 4-7-4-4-15zM16 3v27M5 11l11 5 11-5"/>',
	"key": '<circle cx="10" cy="11" r="6"/><circle cx="10" cy="11" r="2"/><path d="M15 15l14 14m-1-6-5 4m-1-10-5 4"/>',
	"settings": '<path d="M4 8h24M4 16h24M4 24h24"/><circle cx="10" cy="8" r="3" fill="#14171d"/><circle cx="23" cy="16" r="3" fill="#14171d"/><circle cx="13" cy="24" r="3" fill="#14171d"/>'
}

static func texture(key: String) -> Texture2D:
	if not cache.has(key):
		var image := Image.new()
		var markup := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><g fill="none" stroke="#dfbf7d" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % PATHS.get(key,PATHS.spell)
		if image.load_svg_from_string(markup) != OK: return null
		cache[key] = ImageTexture.create_from_image(image)
	return cache[key]
