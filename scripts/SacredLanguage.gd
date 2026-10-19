extends RefCounted
## Scripture-inspired keyword memory: Quran, Bible, Torah and Psalms vocabulary.
## Named terms are NOT intrinsically good or bad; characters react by personal history.
## No copyrighted translated verses are embedded. Rule-based semantics, not a remote LLM.
const TERMS: Array[Dictionary] = [
	{"key":"allah","forms":["allah"],"topic":"divine_name","intensity":3},
	{"key":"bakara 2:256","forms":["bakara 2:256","bakara suresi 256"],"topic":"freedom","intensity":2},
	{"key":"maide 5:8","forms":["maide 5:8"],"topic":"justice","intensity":2},
	{"key":"hucurat 49:13","forms":["hucurat 49:13"],"topic":"hope","intensity":2},
	{"key":"fatiha 1:6","forms":["fatiha 1:6"],"topic":"guidance","intensity":2},
	{"key":"matta 5:9","forms":["matta 5:9"],"topic":"hope","intensity":2},
	{"key":"lukas 10:27","forms":["lukas 10:27"],"topic":"compassion","intensity":2},
	{"key":"matta 7:7","forms":["matta 7:7"],"topic":"invitation","intensity":2},
	{"key":"levililer 19:18","forms":["levililer 19:18"],"topic":"compassion","intensity":2},
	{"key":"tesniye 6:5","forms":["tesniye 6:5","yasanin tekrari 6:5"],"topic":"divine_name","intensity":2},
	{"key":"cikis 20","forms":["çıkış 20","cikis 20"],"topic":"justice","intensity":2},
	{"key":"mezmur 23","forms":["mezmur 23","zebur 23"],"topic":"guidance","intensity":2},
	{"key":"mezmur 51","forms":["mezmur 51","zebur 51"],"topic":"repentance","intensity":2},
	{"key":"mezmur 82:3","forms":["mezmur 82:3","zebur 82:3"],"topic":"justice","intensity":2},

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
		var occurrences: int = 0
		for variant in term["forms"]:
			var pattern: String = "(?<![\\p{L}\\p{N}])" + _escape_regex(normalize(str(variant))) + "(?![\\p{L}\\p{N}])"
			var regex: RegEx = RegEx.new()
			if regex.compile(pattern) != OK:
				continue
			var matches: Array[RegExMatch] = regex.search_all(src)
			if matches.is_empty():
				continue
			var occurrence: RegExMatch = matches[0]
			occurrences = maxi(occurrences,matches.size())
			matched = true
			var left: String = src.substr(maxi(0,occurrence.get_start()-32),mini(32,occurrence.get_start()))
			var right: String = src.substr(occurrence.get_end(),mini(28,src.length()-occurrence.get_end()))
			for neg in NEGATIONS:
				if left.contains(neg) or right.contains(neg):
					negative = true
					break
			break
		if matched:
			found.append({"key":str(term["key"]),"topic":str(term["topic"]),"intensity":int(term["intensity"]),"count":mini(8,occurrences),"negated":negative})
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
		var intensity: int = int(hit["intensity"])+clampi(int(hit.get("count",1))-1,0,3)
		var seen: int = int(learned.get(key_name,0))
		# Repetition has diminishing effect; a phrase cannot infinitely farm trust.
		var factor: int = 1 if seen < 2 else 0
		learned[key_name] = seen + 1
		var curious: int = 1 + (2 if disposition in ["meraklı","şüpheci"] else 0)
		reactions["curiosity"] += curious * factor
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
