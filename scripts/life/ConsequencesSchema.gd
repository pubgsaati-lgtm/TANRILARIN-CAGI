extends RefCounted
const C = preload("res://scripts/life/LifeCatalog.gd")
const D = preload("res://scripts/life/DoctrineSchema.gd")
static func defaults() -> Dictionary:
	return {"serial":0,"receipts":{},"cases":{}}
static func valid(value: Variant) -> bool:
	if not value is Dictionary or not C.integer(value.get("serial"),0,128): return false
	if not value.get("receipts") is Dictionary or value.receipts.size()>128 or not value.get("cases") is Dictionary or value.cases.size()>128: return false
	if value.cases.size()!=int(value.serial) or value.receipts.size()!=value.cases.size(): return false
	var seen_receipts: Dictionary={}
	for key in value.receipts:
		if not D.short_text(key,240) or value.receipts[key]!=true: return false
	for key in value.cases:
		var item=value.cases[key]
		if not D.short_text(key,40) or not item is Dictionary: return false
		var number: String=str(key).trim_prefix("case_")
		if not number.is_valid_int() or str(key)!="case_"+str(int(number)) or int(number)<1 or int(number)>int(value.serial): return false
		if item.get("chain") not in ["exemption","interpretation","aid"] or item.get("status") not in ["waiting","open","followup","closed"]: return false
		if not D.short_text(item.get("origin"),100) or not D.short_text(item.get("subject"),100) or not D.short_text(item.get("cause"),400) or not D.short_text(item.get("receipt"),240): return false
		if item.status in ["waiting","open"] and item.get("choice")!="": return false
		if item.status in ["followup","closed"] and item.get("choice")=="": return false
		if not value.receipts.has(item.receipt) or not C.integer(item.get("due"),0,2000000000) or item.get("choice") not in ["","repair","stand"]: return false
		if seen_receipts.has(item.receipt): return false
		seen_receipts[item.receipt]=true
	return true
static func content_valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("schema_version")!=1 or not value.get("chains") is Dictionary or value.chains.size()!=3: return false
	for key in ["exemption","interpretation","aid"]:
		var entry=value.chains.get(key)
		if not entry is Dictionary: return false
		for field in ["title","body","repair","stand","repair_later","stand_later"]:
			if not D.short_text(entry.get(field),400) or entry[field].is_empty(): return false
		if not C.integer(entry.get("delay"),30,10080) or not C.integer(entry.get("cost"),0,100) or not C.integer(entry.get("later_delay"),30,10080): return false
	return true
