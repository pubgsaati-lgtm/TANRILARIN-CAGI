extends RefCounted
static func render(panel) -> void:
	var access: Dictionary = panel.life.career.capability("politics")
	if not access.ok:
		panel.text(panel.body,"İNANÇ SİYASETİ KİLİTLİ · "+str(access.reason)).add_theme_color_override("font_color",Color("edbc85"))
	var service=panel.life.politics
	var body=panel.body
	panel.text(body,"İnanç yorumları ve bağımsız topluluklar")
	panel.text(body,"Yorumları öğrenmek ve anlaşmazlıkları konuşmak için kişiye yaklaş. Topluluk sandıkları üyelerin gerçek bağışlarıyla büyür.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for person in panel.life.game.villagers:
		if not service.known(person) or person.data.get("dead",false): continue
		var entry:Dictionary=service.data().interpretations.get(str(person.data.uid),{})
		if entry.is_empty(): continue
		body.add_child(HSeparator.new())
		panel.text(body,str(person.data.name))
		if entry.heard: panel.text(body,str(entry.text)).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		else: panel.text(body,"Vaazı dinledi; yorumunu henüz sormadın.")
		var row:=HFlowContainer.new(); body.add_child(row)
		panel.button(row,"Yorumunu dinle",func(): panel.perform(func(): return service.explain(int(person.data.id))))
		panel.button(row,"Niyetini açıkla",func(): panel.perform(func(): return service.explain(int(person.data.id),true)))
	service.sync_groups()
	panel.text(body,"Bağımsız topluluklar")
	var count:=0
	for key in service.data().groups:
		var leader=service.leader(key)
		if leader==null or not service.known(leader): continue
		count+=1
		var group:Dictionary=panel.life.community.data().groups[key]
		var ledger:Dictionary=service.data().groups[key]
		body.add_child(HSeparator.new())
		panel.text(body,str(group.name)+" · Lider: "+str(leader.data.name))
		panel.text(body,"Öncelik: "+str(service.LABELS[ledger.priority])+" · Tutum: "+str({"rival":"Rakip","neutral":"Tarafsız","friendly":"Dost"}[ledger.stance]))
		if service.nearby(leader): panel.text(body,"İlişki %d / 100 · Sandık %d altın" % [ledger.relation,ledger.treasury])
		if service.data().membership==key: panel.text(body,"Bu topluluğun dost üyesisin.")
		var row:=HFlowContainer.new(); body.add_child(row)
		for choice in [["donate","Bağış yap · 5 altın"],["meeting","Ortak sohbet · 3 altın"],["reconcile","Uzlaş"],["join","Katıl"],["leave","Ayrıl"]]:
			var button=panel.button(row,choice[1],func(): panel.perform(func(): return service.negotiate(key,choice[0])))
			button.disabled=not access.ok or not service.nearby(leader)
	if count==0: panel.text(body,"Lideriyle tanıştığın bağımsız bir topluluk yok. Ayrışmalar, müritlerin düşük sadakati ve yüksek kuşkusuyla oluşur.").autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
