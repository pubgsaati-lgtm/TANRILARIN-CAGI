extends SceneTree
func _initialize() -> void:
 var q=load("res://scripts/life/ConversationQuestions.gd")
 var base={"id":"aid","question":"base","answers":[]}
 var variants={"aid":[{"id":"a","question":"A","answers":[]},{"id":"b","question":"B","answers":[]}]}
 var profile={"uid":"village:1"}
 var first=q.choose(base,profile,{},variants)
 var receipts={"1:village:1:"+str(first.id):true}
 var second=q.choose(base,profile,receipts,variants)
 assert(first.id!=second.id)
 receipts["9:village:1:"+str(second.id)]=true
 assert(q.choose(base,profile,receipts,variants).is_empty())
 assert(not q.choose(base,{"uid":"village:2"},receipts,variants).is_empty())
 assert(q.detect("Hastalara şifa ve tedavi","mercy")=="health")
 assert(q.detect("Merhaba dostlar","justice")=="justice")
 print("ConversationQuestionsTest PASS")
 quit()
