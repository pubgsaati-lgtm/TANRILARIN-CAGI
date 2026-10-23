extends RefCounted
const C = preload("res://scripts/life/LifeCatalog.gd")
static func text(v: Variant, n: int = 200) -> bool: return v is String and v.length()<=n
static func book(v: Variant) -> bool:
	if not v is Dictionary or v.get("kind") not in ["sacred","religious"] or not text(v.get("title")) or not C.integer(v.get("revision"),1,10000): return false
	if not v.get("pages") is Array or v.pages.size()>100 or not v.get("rules") is Array or v.rules.size()>24: return false
	for page in v.pages:
		if not text(page,7000): return false
	for rule in v.rules:
		if not text(rule,80): return false
	if not v.get("contribution") is Dictionary: return false
	if not v.contribution.is_empty() and (not C.integer(v.contribution.get("amount"),1,10) or not C.integer(v.contribution.get("days"),1,30)): return false
	return true
static func valid(v: Variant) -> bool:
	if not v is Dictionary or v.get("version")!=1: return false
	for key in ["books","members","answers","daily","payments"]:
		if not v.get(key) is Dictionary or v[key].size()>(64 if key=="books" else 512): return false
		for id in v[key]:
			if not text(id,160): return false
	for b in v.books.values():
		if not book(b): return false
	if not v.get("editions") is Array or v.editions.size()>128: return false
	for edition in v.editions:
		if not edition is Dictionary or not C.integer(edition.get("book")) or not book(edition.get("snapshot")) or not preload("res://scripts/life/DoctrineSchema.gd").rules(edition.get("rules")): return false
	for member in v.members.values():
		if not member is Dictionary or not text(member.get("book")) or not v.books.has(member.book) or v.books[member.book].kind!="sacred" or not C.integer(member.get("conviction"),0,100) or not C.integer(member.get("joined")): return false
	for answer in v.answers.values():
		if answer not in ["explain","contradict","unknown"]: return false
	for amount in v.daily.values():
		if not C.integer(amount,0,4): return false
	for day in v.payments.values():
		if not C.integer(day): return false
	return true
