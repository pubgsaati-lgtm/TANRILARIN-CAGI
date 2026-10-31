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
				if copy.has("loan"):
					var loan=copy.loan
					if not loan is Dictionary: errors.append("Kitap ödünç kaydı geçersiz.")
					else:
						for field in ["uid","venue","shelf"]:
							if not loan.get(field) is String or str(loan.get(field,"")).is_empty(): errors.append("Kitap ödünç kimliği geçersiz.")
						if not SCHEMA.integer(loan.get("npc"),0) or loan.get("phase") not in ["pickup","held","return"]: errors.append("Kitap ödünç aşaması geçersiz.")
						for field in ["due","seconds"]:
							if not (loan.get(field) is int or loan.get(field) is float) or not is_finite(float(loan[field])) or float(loan[field])<0: errors.append("Kitap ödünç süresi geçersiz.")
						if loan.get("phase")=="pickup" and (copy.get("room")!=loan.get("venue") or copy.get("shelf")!=loan.get("shelf")): errors.append("Kitap raf rezervasyonu uyuşmuyor.")
						if loan.get("phase") in ["held","return"] and copy.get("room")!="npc:"+str(loan.get("uid","")): errors.append("Kitap ödünç sahibi uyuşmuyor.")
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
