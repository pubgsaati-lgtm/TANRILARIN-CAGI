extends RefCounted
## Scripture-inspired keyword memory: Quran, Bible, Torah and Psalms vocabulary.
## Named terms are NOT intrinsically good or bad; characters react by personal history.
## No copyrighted translated verses are embedded. Rule-based semantics, not a remote LLM.
const TERMS: Array[Dictionary] = [
	{"key":"allah","forms":["allah"],"topic":"divine_name","intensity":3},
	{"key":"tanri","forms":["tanrı","tanri"],"topic":"divine_name","intensity":2},
	{"key":"rab","forms":["rab","rabbim","rabbimiz"],"topic":"divine_name","intensity":2},
	{"key":"yahve","forms":["yahve","yahweh","yehova"],"topic":"divine_name","intensity":2},
	{"key":"kuran","forms":["kur'an","kuran","kur’an"],"topic":"scripture","intensity":2},
	{"key":"incil","forms":["incil"],"topic":"scripture","intensity":2},
	{"key":"tevrat","forms":["tevrat"],"topic":"scripture","intensity":2},
	{"key":"zebur","forms":["zebur","mezmurlar"],"topic":"scripture","intensity":2},
	{"key":"isa","forms":["isa","mesih"],"topic":"prophet","intensity":2},
	{"key":"musa","forms":["musa"],"topic":"prophet","intensity":2},
	{"key":"davud","forms":["davud","davut"],"topic":"prophet","intensity":2},
	{"key":"ibrahim","forms":["ibrahim"],"topic":"prophet","intensity":2},
	{"key":"ayet","forms":["ayet","vahiy","kutsal söz"],"topic":"scripture","intensity":1},
	{"key":"dua","forms":["dua","namaz","ibadet","secde"],"topic":"ritual","intensity":2},
	{"key":"merhamet","forms":["merhamet","şefkat","bağışlama","affet"],"topic":"compassion","intensity":2},
	{"key":"adalet","forms":["adalet","hak","hakkaniyet","zulüm"],"topic":"justice","intensity":2},
	{"key":"umut","forms":["umut","barış","huzur","kardeşlik"],"topic":"hope","intensity":2},
	{"key":"korku","forms":["cehennem","azap","gazap","kıyamet","ceza"],"topic":"judgement","intensity":2},
	{"key":"günah","forms":["günah","tövbe","pişmanlık"],"topic":"repentance","intensity":2},
	{"key":"özgür irade","forms":["özgür irade","seçim hakkı","kimseyi zorlama"],"topic":"freedom","intensity":2},
	{"key":"doğru yol","forms":["doğru yol","hak yol","doğru yola"],"topic":"guidance","intensity":2},
	{"key":"davet","forms":["davet","çağrı","çağırıyor"],"topic":"invitation","intensity":1},
	{"key":"tehdit","forms":["itaat etmezsen","yok edeceğiz","zorla","yakacağız"],"topic":"coercion","intensity":3}
]
const NEGATIONS := ["değil","asla","hayır","yapma","etme","istemem","zorlamayın","inanmıyorum"]

static func normalize(text: String) -> String:
	var output: String = text.to_lower()
	for letter in ["â","î","û"]:
		output = output.replace(letter,{"â":"a","î":"i","û":"u"}[letter])
	output = output.replace("’","'").replace("‘","'")
	return output

static func scan(text: String) -> Array[Dictionary]:
	var src: String = normalize(text)
	var found: Array[Dictionary] = []
	# Whole-word / whole-phrase matching prevents "Allah" inside "inşallah".
	for term in TERMS:
		var matched: bool = false
		var negative: bool = false
		for variant in term["forms"]:
			var pattern: String = "(?<![\\p{L}\\p{N}])" + _escape_regex(normalize(str(variant))) + "(?![\\p{L}\\p{N}])"
			var regex: RegEx = RegEx.new()
			if regex.compile(pattern) != OK:
				continue
			var occurrence: RegExMatch = regex.search(src)
			if occurrence == null:
				continue
			matched = true
			var left: String = src.substr(maxi(0,occurrence.get_start()-32),mini(32,occurrence.get_start()))
			var right: String = src.substr(occurrence.get_end(),mini(28,src.length()-occurrence.get_end()))
			for neg in NEGATIONS:
				if left.contains(neg) or right.contains(neg):
					negative = true
					break
			break
		if matched:
			found.append({"key":str(term["key"]),"topic":str(term["topic"]),"intensity":int(term["intensity"]),"negated":negative})
	return found

static func _escape_regex(value: String) -> String:
	var out: String = value
	for c in ["\\",".","+","*","?","^","$","(",")","[","]","{","}","|"]:
		out = out.replace(c,"\\"+c)
	return out

static func evaluate(mentions: Array[Dictionary], npc: Dictionary) -> Dictionary:
	var reactions: Dictionary = {"interest":0,"trust":0,"doubt":0,"anger":0,"curiosity":0,"hostility":0}
	var tendency: String = str(npc.get("belief_stance","araştırmacı"))
	var disposition: String = str(npc.get("trait",""))
	var learned: Dictionary = npc.get("word_memory",{})
	for hit in mentions:
		var key_name: String = str(hit["key"])
		var topic: String = str(hit["topic"])
		var intensity: int = int(hit["intensity"])
		var seen: int = int(learned.get(key_name,0))
		# Repetition has diminishing effect; a phrase cannot infinitely farm trust.
		var factor: int = 1 if seen < 2 else 0
		learned[key_name] = seen + 1
		var curious: int = 1 + (2 if disposition in ["meraklı","şüpheci"] else 0)
		reactions["curiosity"] += curious
		reactions["interest"] += factor * intensity
		if topic in ["compassion","hope","justice"]:
			reactions["trust"] += factor * (2 if disposition in ["yardımsever","cömert"] else 1)
		elif topic in ["divine_name","scripture","prophet","ritual","guidance","invitation"]:
			match tendency:
				"geleneksel":
					reactions["trust"] += factor * 2
					reactions["interest"] += factor
				"kuşkucu":
					reactions["doubt"] += factor * 2
					reactions["curiosity"] += 1
				"bağımsız":
					reactions["doubt"] += factor
				_:
					reactions["interest"] += factor
		elif topic == "judgement":
			reactions["doubt"] += factor * 2
			reactions["anger"] += factor * (2 if disposition == "cesur" else 1)
		elif topic == "coercion":
			reactions["anger"] += factor * 5
			reactions["hostility"] += factor * 3
			reactions["trust"] -= factor * 3
		if bool(hit["negated"]):
			# Negation does not automatically mean disloyalty. It raises discussion.
			reactions["curiosity"] += 1
			reactions["doubt"] += 1
			if topic == "coercion":
				reactions["anger"] -= factor * 3
				reactions["hostility"] -= factor * 2
	npc["word_memory"] = learned
	for axis in reactions.keys():
		reactions[axis] = clampi(int(reactions[axis]),-12,16)
	return reactions
