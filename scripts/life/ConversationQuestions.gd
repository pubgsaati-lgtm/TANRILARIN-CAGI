extends RefCounted
## Saved asked receipts remain the source of truth across visits and reloads.
static func seen(asked: Dictionary, uid: String, id: String) -> bool:
 for key in asked:
  if str(key).ends_with(":"+uid+":"+id): return true
 return false
static func remember_heard(asked: Dictionary, listeners: Array, question_id: String) -> void:
 for uid in listeners:
  asked["heard:"+str(uid)+":"+question_id]=true
 while asked.size()>512: asked.erase(asked.keys()[0])
static func choose(base: Dictionary, profile: Dictionary, asked: Dictionary, variants: Dictionary) -> Dictionary:
 if base.is_empty(): return {}
 var uid=str(profile.get("uid",""))
 var id=str(base.id)
 var entries: Array=variants.get(id,[])
 if entries.is_empty(): return {} if seen(asked,uid,id) else base
 var offset=posmod(uid.hash(),entries.size())
 for step in range(entries.size()):
  var item: Dictionary=entries[(offset+step)%entries.size()]
  var key=id+":"+str(item.id)
  if seen(asked,uid,key): continue
  var result=base.duplicate(true)
  result.id=key
  result.question=item.question
  for receipt in asked:
   if (":"+uid+":"+id+":") in str(receipt):
    result.question="Geçen konuşmamızdan sonra başka bir noktayı merak ettim. "+str(result.question)
    break
  result.answers=item.answers.duplicate(true)
  if int(profile.get("doubt",0))>=60: result.question="Sözlerini davranışlarınla karşılaştırıyorum. "+str(result.question)
  elif int(profile.get("trust",0))<40: result.question="Seni henüz pek tanımıyorum; yine de sormak istiyorum. "+str(result.question)
  elif int(profile.get("education",{}).get("faith",0))>=60: result.question="Bu konuda gerekçeni de anlamak istiyorum. "+str(result.question)
  elif int(profile.get("trust",0))>=70: result.question="Sana danışabileceğimi düşünüyorum. "+str(result.question)
  return result
 return {}
static func detect(text: String, fallback: String) -> String:
 var words=text.to_lower().replace("ı","i").replace("ş","s").replace("ğ","g").replace("ü","u").replace("ö","o").replace("ç","c")
 var groups={"health":["hast","tedavi","sifa"],"food":["yemek","aclik","ekmek"],"aid":["borc","para","gecim","maddi"],"justice":["adalet","haksiz","sorumluluk"],"mercy":["merhamet","affet","bagisla"],"evidence":["kanit","kaynak","delil"]}
 for topic in groups:
  for word in groups[topic]:
   if word in words: return topic
 return fallback
