extends "res://scripts/life/LifeService.gd"

const CHOICES := {"listen":"Derdini dinle; sözünü kesmeden anlamaya çalış.","values":"İnancını anlat; sorularını cevapla.","demand":"Bağlılığını kanıtlamasını iste."}

func can_talk(identifier: int) -> bool:
	return game.inside_home and not game.v07_home.editing and nearby(npc(identifier)) and game.v07_home.seats.seated(identifier)

func talk(identifier: int, choice: String) -> Dictionary:
	if not CHOICES.has(choice) or busy() or not can_talk(identifier): return result(false,"Oturmuş ziyaretçinin yanına yaklaş.")
	var person = npc(identifier)
	var outcome: Dictionary = life.personality.converse(identifier,choice,true)
	if outcome.ok:
		life.community.remember(person.data,"seated_chat:"+str(person.data.uid)+":"+choice+":"+str(state.now()),str(outcome.get("dialogue",outcome.reason)),0)
	return outcome
