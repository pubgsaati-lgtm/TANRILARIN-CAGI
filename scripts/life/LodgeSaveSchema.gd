extends RefCounted
static func validate(community: Dictionary) -> Array[String]:
	var errors: Array[String]=[]
	var private_talk=community.get("lodge_private",{})
	if not private_talk is Dictionary: errors.append("Özel görüşme geçersiz")
	elif not private_talk.is_empty():
		if not private_talk.get("venue") is String or not private_talk.get("uid","") is String: errors.append("Özel görüşme mekânı geçersiz")
		for field in ["id","x","y"]:
			if not (private_talk.get(field) is int or private_talk.get(field) is float) or not is_finite(float(private_talk[field])) or float(private_talk[field])<(-1 if field=="id" else 0): errors.append("Özel görüşme konumu geçersiz")
	var rooms=community.get("lodge_rooms",{})
	if not rooms is Dictionary: return ["Dergâh kaydı geçersiz"]
	for data in rooms.values():
		if not data is Dictionary: errors.append("Dergâh odası geçersiz"); continue
		for field in ["dirt","fuel"]:
			if not (data.get(field) is int or data.get(field) is float) or not is_finite(float(data[field])) or float(data[field])<0 or float(data[field])>100: errors.append("Dergâh kaynak sınırı geçersiz")
		if not data.get("served") is Dictionary or not data.get("job") is Dictionary: errors.append("Dergâh görev/ikram kaydı geçersiz"); continue
		if data.served.size()>128: errors.append("Dergâh ikram geçmişi sınırı")
		for value in data.served.values():
			if not (value is int or value is float) or not is_finite(float(value)) or float(value)<0: errors.append("İkram zamanı geçersiz")
		if data.has("cups"):
			if not data.cups is Dictionary or data.cups.size()>128: errors.append("İkram kapları geçersiz")
			else:
				for cup in data.cups.values():
					if not cup is Dictionary: errors.append("İkram kabı geçersiz"); continue
					for timer in ["drink_left","sip_left"]:
						if cup.has(timer) and (not (cup[timer] is int or cup[timer] is float) or not is_finite(float(cup[timer])) or float(cup[timer])<0 or float(cup[timer])>90): errors.append("Bardak süresi geçersiz")
					for field in ["x","y"]:
						if not (cup.get(field) is int or cup.get(field) is float) or not is_finite(float(cup[field])): errors.append("İkram kabı konumu geçersiz")
		var job: Dictionary=data.job
		if job.has("stages"):
			if not job.stages is Array or job.stages.is_empty() or job.stages.size()>68: errors.append("İş aşamaları geçersiz")
			else:
				if not (job.get("stage") is int or job.get("stage") is float) or float(job.stage)!=int(job.stage) or int(job.stage)<0 or int(job.stage)>=job.stages.size(): errors.append("İş aşaması indeksi geçersiz")
				for stage in job.stages:
					if not stage is Dictionary: errors.append("İş noktası geçersiz"); continue
					if stage.get("type") not in ["pickup","work","return","serve","collect"]: errors.append("İş noktası türü geçersiz")
					if stage.get("type") in ["serve","collect"]:
						if not stage.get("uid") is String or not stage.get("receipt") is String or not stage.get("done") is bool or not (stage.get("id") is int or stage.get("id") is float): errors.append("İkram hedefi geçersiz")
					for field in ["x","y","facing"]:
						if not (stage.get(field) is int or stage.get(field) is float) or not is_finite(float(stage[field])): errors.append("İş noktası konumu geçersiz")
			if not job.get("applied") is bool: errors.append("İş tüketim kaydı geçersiz")
		if job.is_empty(): continue
		if not job.get("uid") is String or not (job.get("npc") is int or job.get("npc") is float) or job.get("kind") not in ["clean","fuel","bread","water","tea","soup"]: errors.append("Dergâh görevlisi geçersiz")
		for field in ["x","y","seconds","travel"]:
			if not (job.get(field) is int or job.get(field) is float) or not is_finite(float(job[field])) or float(job[field])<0: errors.append("Dergâh görev süresi/konumu geçersiz")
	return errors
