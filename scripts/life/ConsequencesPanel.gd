extends RefCounted
static func render(panel) -> void:
	var service=panel.life.consequences
	panel.text(panel.body,"Kararların gecikmiş sonuçları")
	panel.text(panel.body,"Üç kısa olay zinciri: gece istisnası, sözün yorumu ve yardımın karşılığı. Yanıtlamak için ilgili kişinin yanına git.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var count:int=0
	for id in service.data().cases:
		var entry:Dictionary=service.data().cases[id]
		if entry.status!="open": continue
		var person=service.person_by_uid(entry.subject)
		if person==null or not service.known(person): continue
		count+=1
		var authored:Dictionary=service.chains[entry.chain]
		panel.body.add_child(HSeparator.new())
		panel.text(panel.body,str(authored.title)+" · "+str(person.data.name))
		panel.text(panel.body,str(authored.body)+"\nNeden: "+str(entry.cause)).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var row:=HFlowContainer.new(); panel.body.add_child(row)
		for choice in ["repair","stand"]:
			var button=panel.button(row,str(authored[choice]),func(): panel.perform(func(): return service.choose(id,choice)))
			button.disabled=not service.nearby(person)
	if count==0: panel.text(panel.body,"Şu anda yanıt bekleyen bir olay yok.")
