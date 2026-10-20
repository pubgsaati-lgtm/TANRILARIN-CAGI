extends RefCounted
static var cache: Dictionary = {}
const PATHS := {
	"illness":'<path d="M12 4h8v8h8v8h-8v8h-8v-8H4v-8h8z"/>',
	"wound":'<path d="m5 12 7-7 15 15-7 7zM12 19l7-7m-9 3 2-2m8 8 2-2"/>',
	"nightmare":'<path d="M22 4A12 12 0 1 0 28 23 12 12 0 0 1 22 4zM7 12l4 3m0-3-4 3"/>',
	"grief":'<path d="M16 28C-7 13 10-1 16 10 22-1 39 13 16 28zM17 8l-5 7 7 3-5 7"/>',
	"disability":'<circle cx="12" cy="5" r="3"/><path d="m12 9 2 10h9l5 8M14 15h8M10 14a8 8 0 1 0 8 11"/>',
	"struck":'<path d="m18 2-12 17h9l-2 11L27 12h-9zM3 5l4 2m19 18 4 2"/>'
}
static func texture(identifier: String) -> Texture2D:
	if not PATHS.has(identifier): return null
	if not cache.has(identifier):
		var image := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><rect x="1" y="1" width="30" height="30" rx="6" fill="#292630"/><g fill="none" stroke="#ecc380" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % PATHS[identifier]
		if image.load_svg_from_string(svg)!=OK: return null
		cache[identifier] = ImageTexture.create_from_image(image)
	return cache[identifier]
