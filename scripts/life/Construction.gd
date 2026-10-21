extends "res://scripts/life/LifeService.gd"

const WOOD := [2,3,3,2]
const STONE := [2,1,1,1]

func start(identifier: String, owner: int) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if property.is_empty() or property.built or property.has("construction") or property.has("due") or owner not in property.owners: return result(false,"İnşaata uygun parsel yok.")
	if not life.zones.permits_building(property.region,point(property),false,identifier): return result(false,"Özel bölge, yol ve diğer yapılara inşaat yapılamaz.")
	var wallet: int = game.coins if owner == -1 else int(life.regions.profile(property.region,owner).get("money",0))
	if wallet < 8: return result(false,"İşçi ücretleri için 8 altın gerekli.")
	if owner == -1: game.coins -= 8
	else: life.regions.profile(property.region,owner).money -= 8
	property.construction = {"stage":0,"wood":0,"stone":0,"escrow":8,"next":state.now()+360,"owner":owner,"status":"Malzeme bekliyor"}
	property.build_stage = 0
	return result(true,"Şantiye kuruldu; 10 odun, 5 taş teslim edilince dört aşamada ilerler.")

func deliver(identifier: String) -> Dictionary:
	var property: Dictionary = state.data.properties.get(identifier,{})
	if not property.has("construction") or property.built or -1 not in property.owners: return result(false,"Kendi devam eden şantiyeni seç.")
	var job: Dictionary = property.construction
	var remaining_wood := 0
	var remaining_stone := 0
	for stage in range(int(job.stage),4):
		remaining_wood += WOOD[stage]
		remaining_stone += STONE[stage]
	var wood := maxi(0,mini(game.wood,remaining_wood-int(job.wood)))
	var stone := maxi(0,mini(game.stone,remaining_stone-int(job.stone)))
	if wood+stone == 0: return result(false,"Teslim edilecek malzeme yok.")
	game.wood -= wood
	game.stone -= stone
	job.wood += wood
	job.stone += stone
	job.next = state.now()+360
	return result(true,"Malzemeler şantiye deposuna teslim edildi.")

func advance(now: float) -> void:
	for property in state.data.properties.values():
		if not property.has("construction") or property.built: continue
		var job: Dictionary = property.construction
		var stage := int(job.stage)
		if stage >= 4: continue
		if (int(job.owner) >= 0 or job.has("visitor_id")) and (int(job.wood)<WOOD[stage] or int(job.stone)<STONE[stage]):
			# Migrating families fund their own construction from their visitor wallet.
			var owner: Dictionary = life.population.data().visitors.get(str(job.visitor_id),{}) if job.has("visitor_id") else life.regions.profile(property.region,int(job.owner))
			if not owner.is_empty() and int(owner.get("money",0))>=3 and life.supply.available(property.region,"forest")>=WOOD[stage] and life.supply.available(property.region,"stone")>=STONE[stage]:
				owner.money -= 3
				life.supply.take(property.region,"forest",WOOD[stage])
				life.supply.take(property.region,"stone",STONE[stage])
				life.supply.pay_producer(property.region,"forest",2)
				life.supply.pay_producer(property.region,"stone",1)
				job.wood += WOOD[stage]
				job.stone += STONE[stage]
		if int(job.wood)<WOOD[stage] or int(job.stone)<STONE[stage]:
			job.status = "Malzeme bekliyor"
			while float(job.next)<=now: job.next += 360
			continue
		var worker: Dictionary = {}
		for record in life.regions.people(property.region):
			if not record.get("dead",false) and not life.operations.reserved(str(record.get("uid",""))) and int(record.get("attack_target",-1)) == -1 and (not record.has("construction_site") or record.construction_site == str(property.region)+":"+str(property.x)+":"+str(property.y)):
				if record.get("job","") == "Marangoz" or record.get("employment","") == "unemployed":
					worker = record
					break
		if worker.is_empty():
			job.status = "İşçi bekliyor"
			while float(job.next)<=now: job.next += 360
			continue
		job.status = "İşçi çalışıyor: "+str(worker.name)
		worker.construction_site = str(property.region)+":"+str(property.x)+":"+str(property.y)
		if property.region == state.data.region_id:
			var person = npc(int(worker.id))
			if person != null: person.go_to(point(property)+Vector2(0,25),"construction")
		if now < float(job.next): continue
		job.wood -= WOOD[stage]
		job.stone -= STONE[stage]
		job.escrow -= 2
		worker.money = int(worker.get("money",0))+2
		job.stage += 1
		job.next = now+360
		property.build_stage = int(job.stage)
		if int(job.stage) == 4:
			worker.erase("construction_site")
			if property.region == state.data.region_id:
				var person = npc(int(worker.id))
				if person != null and person.move_mode == "construction": person.go_to(person.position,"routine")
			property.built = true
			if int(job.owner)==-1:
				life.leadership.event("building:"+str(property.region)+":"+str(property.x)+":"+str(property.y),"construction")
				life.history.record("building:"+str(property.region)+":"+str(property.x)+":"+str(property.y),"İnşaat tamamlandı",str(property.name),"construction")
			job.status = "Tamamlandı"
			game._event(property.name+": işçiler inşaatı bitirdi.")
			if property.region == state.data.region_id: life.refresh_markers()
