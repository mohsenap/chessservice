extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

const NAMES := {"SheepPack":"کله و چهار پاچه","PressureCooker":"زودپز","Ladle":"ملاقه","BrothBowl":"چهار کاسه","Cinnamon":"شیشهٔ دارچین","CarvingTray":"سینی بزرگ پاک‌کردن کله","Sabzi":"سبزی خوردن","Bread":"چهار نان","Onion":"سه پیاز","ServingTray":"چهار سینی","Platter":"دو دیس","OnionPlate":"پیش‌دستی پیاز"}
const LID_REST := Vector3(19.35,.905,-1.45)
const BROTH := Color("#ffc52dcc")
var groups := {}
var cuts: Array[Node3D] = []
var film: Node3D
var lid: Node3D
var foam: Node3D
var onion_pieces: Array[Node3D] = []
var cap: Node3D
var stick: Node3D
var station: Node3D
var glasses: Array[Node3D] = []
var carving := {}
var discarded: Array[Node3D] = []
var rack := [1.141,.831,.521,.211]
var changes := {}
var inserted: Array[Node3D] = []
var pools: Array[MeshInstance3D] = []

func model(path: String, parent: Node3D, at: Vector3) -> Node3D:
	var node := ModelLibrary.instantiate_model(path)
	parent.add_child(node)
	node.position = at
	return node

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	# The inherited grill container is normally attached during grilling.
	add_child(grill_flames)
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	stock_kitchen(room,stockroom)
	var initial := status_marquee_copy
	super.start(food,chef,stockroom)
	if is_instance_valid(initial) and initial != status_marquee_copy and not initial.get_parent(): initial.free()

func stock_kitchen(room: Dictionary, stockroom: Inventory) -> void:
	var cold: Node3D = room.fridge
	var door := cold.find_child("FridgeDoorLeft",true,false) as Node3D
	var shelf := cold.find_child("FridgeShelf_1_L",true,false) as Node3D
	var pack := model("Materials/SheepPack",shelf,Vector3.UP*.013)
	stockroom.register("SheepPack",pack,shelf,"یخچال",door)
	cuts.append(model("Materials/SheepHead",pack,Vector3.UP*.009))
	for i in 4:
		cuts.append(model("Materials/Trotter",pack,Vector3(.108*(1 if i%2 else -1),.01+.044*floori(i/2.),0)))
	film = model("Prepared/Film",pack,Vector3.UP*.004)
	shelf = cold.find_child("FridgeShelf_3_L",true,false)
	var herbs := model("Materials/Sabzi",shelf,Vector3(0,.015,0))
	stockroom.register("Sabzi",herbs,shelf,"یخچال",door)
	shelf = room.dishes.find_child("BasecabinetShelfSocket2",true,false)
	var board := model("Tools/CarvingTray",shelf,Vector3.UP*.004)
	var board_unit := stockroom.register("CarvingTray",board,shelf,"کابینت ظروف",room.dishes.find_child("BasecabinetLeftHinge",true,false))
	board_unit.second_door = room.dishes.find_child("BasecabinetRightHinge",true,false)
	shelf = room.dishes.find_child("WallcabinetShelfSocket2",true,false)
	var saucer := model("Tools/OnionPlate",shelf,Vector3(-.2,.005,0))
	stockroom.register("OnionPlate",saucer,shelf,"کابینت ظروف",room.dishes.find_child("WallcabinetLeftHinge",true,false))
	setup_station(room.spare)
	prepare_rack(get_parent().get_node("PrepareKitchen").service.cart)
	var cabinet: Node3D = room.spices
	var current_food: Dictionary = get_parent().get("CurrentFood")
	var needs_pressure_cooker: bool = "PressureCooker" in current_food.get("Materials",[]) or "PressureCooker" in current_food.get("Tools",[])
	for spec in [["PressureCooker",1,0.,0.],["Ladle",2,-.32,.1],["BrothBowl",2,-.16,0.],["BrothBowl",2,0.,0.],["BrothBowl",2,.16,0.],["BrothBowl",2,.32,0.],["Cinnamon",2,0.,0.]]:
		if spec[0]=="PressureCooker" and not needs_pressure_cooker: continue
		var wall: bool = spec[0]=="Cinnamon"
		var prefix := "Wallcabinet" if wall else "Basecabinet"
		shelf = cabinet.find_child(prefix+"ShelfSocket%d"%spec[1],true,false)
		var obj := model("Tools/CinnamonJar" if wall else "Tools/"+str(spec[0]),shelf,Vector3(spec[2],.004,spec[3]))
		var entry := stockroom.register(spec[0],obj,shelf,"کابینت ادویه‌ها",cabinet.find_child(prefix+"LeftHinge",true,false))
		entry.second_door = cabinet.find_child(prefix+"RightHinge",true,false)
		if wall:
			for i in 7:
				var pos := Vector3(0,.062,0)
				if i: pos += Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6.)*.018
				var wood := model("Materials/Cinnamon",obj,pos)
				wood.rotation.x = PI/2
				if not i: stick = wood
			cap = model("Tools/CinnamonCap",obj,Vector3.UP*.122)
			stockroom.label(obj,"دارچین",.165)
		if spec[0]=="PressureCooker":
			lid = model("Tools/PressureLid",obj,Vector3.UP*.227)
func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for k in kinds: titles.append(NAMES.get(k,Inventory.NAMES.get(k,k)))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/kalle_pache/sound/"+cue+".mp3")

func announce_open(_cue: String) -> void:
	# The pickup narration already names the storage location.
	pass

func collect() -> void:
	if not game_audio.replaying: narrate(voice_for(current.kind))
	await super.collect()
	if narrator.playing: await narrator.finished

func present_pickup(unit: Dictionary) -> void:
	if unit.kind in ["PressureCooker","SheepPack"]:
		var at: Vector3 = unit.node.global_position + Vector3.UP*.115
		await visit(at+unit.holder.global_basis.z.normalized()*.65+Vector3.UP*.14,at,51.)

func sound(cue: String) -> void:
	if game_audio.replaying: return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = ModelLibrary.voice("user://foodscene/kalle_pache/sound/"+cue+".wav")
	player.volume_db = -9
	player.finished.connect(player.queue_free)
	player.play()

func staging_slot(slot: int) -> Vector3:
	var unit: Dictionary = batch[slot-count]
	var i := batch.slice(0,slot-count).filter(func(u): return u.kind==unit.kind).size()
	var at: Vector2
	match unit.kind:
		"SheepPack": at = Vector2(20.3,-1.45)
		"PressureCooker": at = Vector2(19.84,-1.45)
		"Onion": at = Vector2(20.37,-.86+.13*i)
		"CuttingBoard": at = Vector2(19.83,-.65)
		"TableKnife": at = Vector2(19.4,-.6)
		"Ladle": at = Vector2(20.37,-1.86)
		"Platter": at = Vector2(19.4,1.05+i*.54)
		"ServingTray": at = Vector2(20.18,.32+i*.465)
		"CarvingTray": at = Vector2(19.45,.42)
		"Salt": at = Vector2(19.18,-.12)
		"BlackPepper": at = Vector2(19.43,-.12)
		"Turmeric": at = Vector2(19.68,-.12)
		"Cinnamon": at = Vector2(19.97,-.12)
		"BrothBowl": at = Vector2(19.4+i*.22,2.03)
		"Bread": at = Vector2(19.35+i*.32,2.43)
		"OnionPlate": at = Vector2(19.45,-1.92)
		"Sabzi": at = Vector2(20.33+i*.17,2.03)
		_: at = Vector2(19.3+i*.2,-.12)
	return Vector3(at.x,.905,at.y)

func deliver() -> void:
	await super.deliver()
	for u in batch:
		if not groups.has(u.kind): groups[u.kind]=[]
		groups[u.kind].append(u)
		if u.kind=="ServingTray":
			for part in u.node.get_children():
				if part is Node3D: part.transform = Transform3D(Basis.from_scale(Vector3(.70,1,.80)),Vector3.ZERO)*part.transform

func serving_vessel() -> Dictionary:
	return picked.get("ServingTray",{})

func interaction_point() -> Vector3:
	if steps[step].Action=="drinks": return station.global_position+Vector3.UP*.2
	if steps[step].Action in ["bring_cart","push_cart"]: return service.cart.global_position+Vector3.UP*.84
	return super.interaction_point()

func cook(action_id: String) -> void:
	if not game_audio.replaying: narrate(voice_for(action_id))
	var pot: Node3D = prop("PressureCooker") if picked.has("PressureCooker") else null
	var top := pot.global_position+Vector3.UP*.22 if pot else Vector3.ZERO
	match action_id:
		"unwrap":
			await close_up(film.global_position+Vector3.UP*.08)
			sound("wrap")
			await slide(film,"position:y",.21,.55)
			await slide(film,"scale",Vector3(.08,.15,1),.45)
			film.hide()
		"fill":
			await close_up(top)
			await move_food(lid,self,LID_REST)
			await move_item("PressureCooker",SINK-Vector3.UP*.115,"سینک")
			water = surface_disc(pot,Vector3.UP*.02,.152,.004,Color("#88b8c5"))
			var mat := water.mesh.material as StandardMaterial3D
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = .59
			create_tween().tween_property(water,"position:y",.101,1.6)
			await stream_between(SINK+Vector3.UP*.22,SINK-Vector3.UP*.03,Color("#b4dfeb"),1.6,.009)
			await return_item("PressureCooker")
		"boil":
			for i in cuts.size():
				var offset := Vector3.UP*.016 if i==0 else Vector3(.098*(1 if i%2 else -1),.018+.044*floori((i-1)/2.),0)
				await move_food(cuts[i],pot,offset)
				water.position.y += .011
			await move_item("PressureCooker",BURNER,"اجاق")
			await flame(true)
			await close_up(BURNER+Vector3.UP*.18)
			sound("simmer")
			show_steam(pot,.22)
			foam = Node3D.new()
			pot.add_child(foam)
			foam.position.y = .16
			var froth := Props.finish(Color("#e1ceb0"))
			for i in 65:
				var r := .136*sqrt((i+.5)/65.)
				var bubble := Props.oval(foam,Vector3(r*cos(i*2.4),0,r*sin(i*2.4)),Vector3(.034,.012,.026),froth)
				create_tween().set_loops(4).tween_property(bubble,"position:y",.006,.2).from(-.003)
				if i%5==0: await get_tree().create_timer(.09).timeout
		"skim":
			await move_item("Ladle",top,"روی آب")
			await close_up(top)
			await slide(prop("Ladle"),"position:y",BURNER.y+.132,.42)
			sound("ladle")
			foam.reparent(prop("Ladle"))
			var gather := create_tween().set_parallel()
			gather.tween_property(foam,"scale",Vector3(.228,.52,.228),.44)
			gather.tween_property(foam,"position",Vector3.UP*.027,.44)
			await gather.finished
			await slide(prop("Ladle"),"position:y",BURNER.y+.29,.45)
			await close_up(foam.global_position)
			await move_item("Ladle",SINK+Vector3.UP*.1,"سینک")
			await slide(prop("Ladle"),"rotation:z",1.9,.45)
			await slide(foam,"global_position",SINK-Vector3.UP*.05,.29)
			foam.hide()
			await slide(prop("Ladle"),"rotation:z",0.,.3)
			await return_item("Ladle")
		"onions":
			for i in 2: await quarter(i)
		"spice":
			await scatter("Turmeric",Color("#f5aa19"))
			await scatter("BlackPepper",Color("#392619"))
			water.mesh.material.albedo_color = BROTH
		"cinnamon":
			var jar := prop("Cinnamon")
			await close_up(jar.global_position+Vector3.UP*.08)
			await slide(cap,"rotation:y",PI,.44)
			game_audio.effect("click")
			await slide(cap,"position:y",.19,.25)
			await slide(cap,"position",Vector3(.112,.19,0),.22)
			await slide(cap,"position:y",.003,.29)
			await slide(stick,"position:y",.214,.38)
			await slide(stick,"rotation:x",0.,.31)
			await move_food(stick,pot,Vector3(.088,.154,0))
			await close_up(jar.global_position+Vector3.UP*.08)
			await slide(cap,"position:y",.18,.29)
			await slide(cap,"position",Vector3.UP*.18,.22)
			await slide(cap,"position:y",.122,.22)
			await slide(cap,"rotation:y",0.,.43)
			game_audio.effect("click")
		"pressure":
			steam.emitting = false
			await move_food(lid,pot,Vector3.UP*.227)
			sound("lock")
			await slide(lid,"rotation:y",.43,.5)
			show_steam(pot,.31)
			steam.position = lid.transform*Vector3(0,.081,.089)
			steam.emission_sphere_radius = .008
			sound("steam")
			await slide(service.dial,"rotation:z",.42,.4)
			await time_card(top+Vector3.UP*.17,"پس از پخت با شعلهٔ کم")
		"rest":
			await flame(false)
			steam.emitting = false
			await time_card(top+Vector3.UP*.18,"پس از افت کامل فشار")
			for i in cuts.size():
				var old := cuts[i]
				cuts[i] = model("Prepared/BraisedHead" if i==0 else "Prepared/BraisedFoot",pot,old.position)
				old.queue_free()
			water.mesh.material.albedo_color = BROTH
			sound("lock")
			await slide(lid,"rotation:y",0.,.5)
			await move_food(lid,self,LID_REST)
			await close_up(top)
		"finish":
			await move_food(stick,prop("SheepPack"),Vector3.UP*.011)
			await flame(true)
			sound("simmer")
			show_steam(pot,.22)
			steam.position = Vector3.UP*.22
			await scatter("Salt",Color.WHITE)
			await flame(false)
			steam.emitting = false
		"lift_head":
			await move_food(cuts[0],prop("CarvingTray"),Vector3(-.133,.012,0))
			water.position.y -= .025
		"debone","tongue","cheeks","eyes","brain": await carve(action_id)
		"plate": await plate_course()
		"move_pot":
			if service.burner.visible: await flame(false)
			await move_item("PressureCooker",Vector3(19.4,.905,1.35),"میز کار")
			await close_up(pot.global_position+Vector3.UP*.17)
		"glaze": await pour_broth(true)
		"soup": await pour_broth(false)
		"side":
			for i in 4:
				var tray: Node3D = groups.ServingTray[2+floori(i/2.)].node
				for label in groups.Bread[i].node.find_children("*","Label3D",true,false): label.hide()
				groups.Bread[i].node.scale = Vector3(.74,1,.74)
				await transfer(groups.Bread[i],tray.to_global(Vector3(-.113,.011+.027*(i%2),.079)),"سینی",tray)
			var basket_tray: Node3D = groups.ServingTray[2].node
			await transfer(picked.Sabzi,basket_tray.to_global(Vector3(.145,.011,.014)),"سینی",basket_tray)
			var plate_tray: Node3D = groups.ServingTray[3].node
			await transfer(picked.OnionPlate,plate_tray.to_global(Vector3(.144,.011,.014)),"سینی پیاز",plate_tray)
			await quarter(2)
		"drinks": await fill_doogh()
		"bring_cart":
			# Keep the approach north of the oven, then enter the aisle between the tables.
			await service.drive(Vector3(16.3,0,2.95),camera)
			await service.drive(Vector3(17.85,0,4.15),camera)
			await service.drive(Vector3(21.72,0,4.15),camera)
			await service.drive(Vector3(21.72,0,serving_vessel().node.global_position.z),camera)
		"load_cart","deliver_table": await trays(action_id=="load_cart")
		_: await serve_course(action_id)
	if narrator.playing: await narrator.finished

func scatter(kind: String, tint: Color) -> void:
	var at := BURNER+Vector3.UP*.16
	await move_item(kind,at+Vector3(.13,.21,0),"بالای زودپز")
	var jar := prop(kind)
	await slide(jar,"rotation:z",1.98,.33)
	await close_up(at+Vector3.UP*.06)
	game_audio.effect("shake")
	var mouth := jar.to_global(Vector3.UP*.139)
	for j in 4:
		if j: await get_tree().create_timer(.095).timeout
		var target := at+Vector3(.032*cos(j*PI/2),0,.032*sin(j*PI/2))
		if j<3: pour_ingredient(kind,mouth,target,1.,tint)
		else: await pour_ingredient(kind,mouth,target,1.,tint)
	await slide(jar,"rotation:z",0.,.33)
	await return_item(kind)

func quarter(index: int) -> void:
	var bulb: Dictionary = groups.Onion[index]
	var board := prop("CuttingBoard")
	var focus := board.global_position+Vector3.UP*.023
	await transfer(bulb,focus,"تختهٔ برش",board)
	var knife := prop("TableKnife")
	await move_item("TableKnife",focus+Vector3.UP*.15,"تختهٔ برش")
	await close_up(focus)
	bulb.node.hide()
	var wedges: Array[Node3D] = []
	for i in 4:
		var wedge := model("Prepared/OnionWedge",board,Vector3.UP*.023)
		wedge.rotation.y = PI*.5*i
		wedges.append(wedge)
	for i in 2:
		await slide(knife,"rotation",Vector3(0,i*PI*.5,-PI*.5),.26)
		var edge := knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
		await slide(knife,"global_position",focus-edge,.23)
		sound("cut")
		await slide(knife,"global_position",focus-edge+Vector3.UP*.12,.24)
		for w in wedges:
			var dir := w.basis*Vector3(.008,0,-.008)
			w.position[i*2] = dir[i*2]
	await slide(knife,"rotation",Vector3.ZERO,.3)
	await return_item("TableKnife")
	for i in 4:
		if index<2:
			await add_onion(wedges[i],index,i)
		else:
			var offset := wedges[i].basis*Vector3(.01,.007,-.01)
			await move_food(wedges[i],prop("OnionPlate"),offset)
			onion_pieces.append(wedges[i])

func add_onion(wedge: Node3D, index: int, i: int) -> void:
	await move_food(wedge,prop("PressureCooker"),Vector3(.096*(1 if index else -1),.114,(i-1.5)*.045))

func carve(stage: String) -> void:
	var board := prop("CarvingTray")
	var center := board.to_global(Vector3(-.133,.08,0))
	await visit(center+Vector3(.34,.58,.34),center+Vector3.RIGHT*.11,52.)
	match stage:
		"debone":
			await move_item("TableKnife",center+Vector3.UP*.18,"سینی بزرگ")
			var knife := prop("TableKnife")
			await slide(knife,"rotation:z",-PI/2,.3)
			var edge := knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
			await close_up(center)
			for side in [-1,1]:
				var contact := center+Vector3(.05*side,0,.068)-edge
				await slide(knife,"global_position",contact+Vector3.UP*.13,.32)
				await slide(knife,"global_position",contact,.33)
				sound("cut")
				await slide(knife,"global_position",contact-Vector3.BACK*.135,.52)
				await slide(knife,"global_position",contact+Vector3.UP*.15,.28)
			await slide(knife,"rotation:z",0.,.28)
			await return_item("TableKnife")
			var head := cuts[0]
			await close_up(center)
			var bones := model("Prepared/HeadBones",board,head.position)
			discarded.append(bones)
			carving.tongue = model("Prepared/LambTongue",board,head.position+Vector3(0,.02,.061))
			carving.brain = model("Prepared/LambBrain",board,head.position+Vector3(0,.095,-.057))
			carving.cheeks = []
			carving.orbits = []
			for side in [-1,1]:
				var cheek := model("Prepared/Cheek",board,head.position+Vector3(.056*side,.026,-.036))
				carving.cheeks.append(cheek)
				var eye := head.position+Vector3(.052*side,.083,.028)
				carving.orbits.append(model("Prepared/OrbitalMeat",board,eye))
				discarded.append(model("Prepared/Eyeball",board,eye))
			head.hide()
			await slide(bones,"position:y",.21,.49)
			await slide(bones,"position",Vector3(-.235,.21,0),.44)
			await slide(bones,"position",Vector3(-.235,.012,0),.45)
		"tongue":
			await move_food(carving.tongue,board,Vector3(-.115,.012,.025))
		"cheeks":
			for i in 2:
				await move_food(carving.cheeks[i],board,Vector3(.002,.012,-.089+i*.178))
		"eyes":
			for i in 2:
				await close_up(discarded[i+1].global_position)
				await move_food(discarded[i+1],board,Vector3(-.27+i*.05,.012,.154))
				await move_food(carving.orbits[i],board,Vector3(.116,.012,-.079+i*.152))
		"brain":
			await move_food(carving.brain,board,Vector3(.233,.012,0))
	await visit(board.global_position+Vector3(.06,.68,.35),board.global_position,53.)

func plate_course() -> void:
	for i in 2:
		var tray: Node3D = groups.ServingTray[i].node
		var dish: Node3D = platters[i].node
		dish.scale = Vector3.ONE*.746
		await transfer(platters[i],tray.to_global(Vector3(-.045,.011,0)),"سینی",tray)
		for j in 2:
			var foot := cuts[1+i*2+j]
			await move_food(foot,dish,Vector3(-.017+.062*j,.025,-.025))
			water.position.y -= .006
		carving.cheeks[i].rotation.y = -.16
		await move_food(carving.cheeks[i],dish,Vector3(-.121,.025,0))
		await move_food(carving.orbits[i],dish,Vector3(.088,.025,.088))
		var portion: Node3D = carving.tongue if i==0 else carving.brain
		if i==0: portion.rotation.y = .32
		await move_food(portion,dish,Vector3(.134,.025,-.014))
		await close_up(dish.global_position+Vector3.UP*.045)

func golden(parent: Node3D, at: Vector3, radius: float) -> MeshInstance3D:
	var liquid := surface_disc(parent,at,radius,.003,BROTH)
	var mat := liquid.mesh.material as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = .18
	return liquid

func pour_broth(on_meat: bool) -> void:
	var spoon := prop("Ladle")
	var source := prop("PressureCooker").global_position
	for i in (2 if on_meat else 4):
		var vessel: Node3D
		if on_meat:
			vessel = platters[i].node
		else:
			var tray: Node3D = groups.ServingTray[2+floori(i/2.)].node
			vessel = groups.BrothBowl[i].node
			await transfer(groups.BrothBowl[i],tray.to_global(Vector3(-.155+.154*(i%2),.011,-.065)),"سینی",tray)
		await move_item("Ladle",source+Vector3.UP*.26,"زودپز")
		await slide(spoon,"position:y",source.y+water.position.y-.022,.48)
		var scoop := golden(spoon,Vector3.UP*.028,.04)
		water.position.y -= .005 if on_meat else .012
		await slide(spoon,"position:y",source.y+.27,.35)
		await move_item("Ladle",vessel.global_position+Vector3(.035,.18,0),"بالای ظرف")
		await close_up(vessel.global_position+Vector3.UP*.05)
		await slide(spoon,"rotation:z",1.22,.34)
		scoop.queue_free()
		sound("ladle")
		var soup := golden(vessel,Vector3.UP*(.025 if on_meat else .014),.141 if on_meat else .063)
		pools.append(soup)
		soup.scale = Vector3(.16,1,.16)
		var pour := create_tween().set_parallel()
		pour.tween_property(soup,"scale",Vector3(1.48 if on_meat else 1.,1,1),.86)
		pour.tween_property(soup,"position:y",.033 if on_meat else .054,.86)
		await stream_between(spoon.to_global(Vector3(-.043,.032,0)),vessel.global_position+Vector3.UP*.049,BROTH,.86,.007)
		for j in 26:
			var r: float = .87*soup.mesh.top_radius*sqrt(j/26.)
			surface_disc(soup,Vector3(r*sin(j*2.4),.002,r*cos(j*2.4)),.001+j%4*.001,.0006,Color("#ffe779"))
		await slide(spoon,"rotation:z",0.,.34)
	await return_item("Ladle")

func setup_station(counter: Node3D) -> void:
	station = preload("res://Scripts/Fixtures/SodaFountain.gd").fountain(counter)
	station.position = Vector3(-.22,.91,.35)
	station.name = "DooghFountain"
	var enamel := Props.finish(Color("#137b91"),.24)
	for child in station.get_children():
		if child is Label3D: child.text = "دوغ"
		elif child is MeshInstance3D and child.position.y > .19 and child.position.z < 0:
			child.material_override = enamel
	for i in 4: glasses.append(station.get_node("Glass%d"%i))

func fill_doogh() -> void:
	for i in 4:
		await visit(station.to_global(Vector3(0,.46,.88)),station.to_global(Vector3(0,.17,.08)),51.)
		var glass := glasses[i]
		await slide(glass,"position",Vector3(0,.059,.25),.43)
		await slide(glass,"position",Vector3(0,.042,.085),.42)
		var liquid := Props.finish(Color("#faf8e9"))
		var stream := Props.ring(station,.005,.005,.161,.216,liquid)
		stream.position.z = .085
		var drink := Props.ring(glass,.024,.035,.012,.139,liquid)
		drink.scale.y = .02
		game_audio.effect("pour")
		var fill := create_tween().set_parallel()
		fill.tween_property(drink,"scale:y",1.,1.24)
		fill.tween_property(drink,"position:y",.081,1.24)
		await fill.finished
		stream.queue_free()
		Props.ring(glass,.035,.035,.152,.005,Props.finish(Color.WHITE))
		await slide(glass,"position",Vector3(0,.06,.26),.34)
		await place_drink(glass,i)

func place_drink(glass: Node3D, i: int) -> void:
	var tray: Node3D = groups.ServingTray[floori(i/2.)].node
	await move_food(glass,tray,Vector3(.18,.011,-.078+.156*(i%2)))

# Same post extension and shelf spacing as the four-tray cafe cart.
func prepare_rack(cart: Node3D) -> void:
	var rise: float = rack[0]-.841
	for part: MeshInstance3D in cart.find_children("*","MeshInstance3D",true,false):
		var bounds := part.get_aabb()
		if part.name.begins_with("Upright"):
			changes[part] = part.transform
			var stretch := rise/bounds.size.y
			part.scale.y += stretch
			part.position.y -= bounds.position.y*stretch
		elif bounds.position.y > .8:
			changes[part] = part.transform
			part.position.y += rise
	var shelf := cart.find_child("Walnut shelf_001",true,false) as MeshInstance3D
	for i in [1,2]:
		var extra := shelf.duplicate() as Node3D
		extra.name = "Walnut shelf middle %d"%i
		shelf.get_parent().add_child(extra)
		extra.global_position.y -= rack[0]-rack[i]
		inserted.append(extra)

func _exit_tree() -> void:
	for part in changes:
		if is_instance_valid(part): part.transform = changes[part]
	for shelf in inserted:
		if is_instance_valid(shelf): shelf.queue_free()

func trays(loading: bool) -> void:
	var cart: Node3D = service.cart
	var table: Node3D = service.tables[4]
	if not loading:
		for spec in [["TissueBox",-.348],["TableSalt",.358]]:
			var piece := table.get_node(spec[0]) as Node3D
			changes[piece] = piece.transform
			await slide(piece,"position",Vector3(spec[1],.761,0),.26)
	for i in 4:
		var unit: Dictionary = groups.ServingTray[i]
		var tray: Node3D = unit.node
		var level := Vector3(0,rack[i],0)
		# The push bar is on +Z. Go around the side before entering the open -Z end.
		var approach := level+Vector3(0,.006,-.69)
		var outside := Vector3(0,1.24,-.69)
		var eye := cart.to_global(Vector3(.88,rack[i]+.41,-1.37))
		var focus := cart.to_global(level+Vector3(0,.075,-.26))
		if loading:
			var side := 1. if cart.to_local(tray.global_position).x>=0 else -1.
			var corner := outside+Vector3.RIGHT*side*.93
			await transfer(unit,cart.to_global(corner),"جلوی چرخ",cart)
			await slide(tray,"rotation:y",0.,.26)
			await slide(tray,"position",outside,.46)
			await visit(eye,focus,53.)
			await slide(tray,"position",approach,.45)
			await slide(tray,"position",level,.67)
		else:
			await visit(eye,focus,53.)
			await slide(tray,"position",approach,.67)
			await slide(tray,"position",outside,.45)
			var side := 1. if cart.to_local(table.global_position).x>=0 else -1.
			await slide(tray,"position",outside+Vector3.RIGHT*side*.93,.46)
			var dest := Vector3((i%2-.5)*.49,.761,-.247 if i<2 else .247)
			await transfer(unit,table.to_global(dest),"میز مهمان",table)
			await slide(tray,"rotation:y",0.,.27)
	if not loading:
		if picked.has("Sabzi"): await transfer(picked.Sabzi,table.to_global(Vector3.UP*.761),"وسط میز مهمان",table)
		await visit(table.to_global(Vector3(.07,2.1,.94)),table.to_global(Vector3.UP*.79),53.)

