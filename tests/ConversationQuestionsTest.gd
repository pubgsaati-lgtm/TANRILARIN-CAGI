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
 var shared={}
 var listeners=[]
 for i in range(10): listeners.append("listener:"+str(i))
 var questions={}
 for uid in listeners:
  var chosen=q.choose(base,{"uid":uid},shared,variants)
  if chosen.is_empty(): continue
  assert(not questions.has(chosen.id),"Audience repeats a question it already heard")
  questions[chosen.id]=true
  q.remember_heard(shared,listeners,str(chosen.id))
 assert(questions.size()==2)
 assert(q.choose(base,{"uid":"late_arrival"},shared,variants).size()>0)
 var restored=JSON.parse_string(JSON.stringify(shared))
 assert(q.choose(base,{"uid":listeners[0]},restored,variants).is_empty())
 print("ConversationQuestionsTest PASS")
 quit()
