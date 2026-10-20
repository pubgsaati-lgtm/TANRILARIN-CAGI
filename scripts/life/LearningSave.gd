extends RefCounted
const SCHEMA = preload("res://scripts/life/LivingSchema.gd")

static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if data.has("library"):
		var library = data.library
		if not library is Dictionary or not library.get("copies") is Dictionary or not library.get("pages") is Dictionary or not SCHEMA.integer(library.get("serial"),0):
			errors.append("Kitap arşivi geçersiz.")
		else:
			if library.copies.size()>1000: errors.append("Nüsha sınırı aşıldı.")
			for identifier in library.copies:
				var copy = library.copies[identifier]
				if not copy is Dictionary: errors.append("Nüsha nesne olmalı."); continue
				for field in ["title","room","shelf","origin_room","origin_shelf"]:
					if not copy.get(field) is String: errors.append("Nüsha alanı geçersiz: "+field)
				if not SCHEMA.integer(copy.get("book"),0) or not copy.get("borrowed") is bool or not copy.get("stolen") is bool: errors.append("Nüsha sahipliği geçersiz.")
				if not copy.get("pages") is Array or copy.pages.is_empty() or copy.pages.size()>100: errors.append("Nüsha sayfaları geçersiz.")
				else:
					for page in copy.pages:
						if not page is String or page.length()>7000: errors.append("Kitap metni geçersiz.")
			for page in library.pages.values():
				if not SCHEMA.integer(page,0,99): errors.append("Okuma ayracı geçersiz.")
	if data.has("arcane"):
		var arcane = data.arcane
		if not arcane is Dictionary or not arcane.get("progress") is Dictionary or not SCHEMA.integer(arcane.get("experiment_day"),-1):
			errors.append("Araştırma kaydı geçersiz.")
		else:
			for field in ["hints","learned","sources"]:
				if not arcane.get(field) is Array or arcane[field].size()>10000: errors.append("Araştırma listesi geçersiz.")
				else:
					for identifier in arcane[field]:
						if not identifier is String: errors.append("Araştırma kimliği geçersiz.")
			for progress in arcane.progress.values():
				if not SCHEMA.integer(progress,0,10000): errors.append("Araştırma ilerlemesi geçersiz.")
	return errors
