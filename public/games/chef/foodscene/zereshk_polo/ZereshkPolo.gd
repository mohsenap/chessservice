extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

const VOICE_DIR := "user://foodscene/zereshk_polo/sound/"
const PLATTERS := ["Platter","ChickenPlatter"]
const LID_HEIGHT := .058
var glass_lid: Node3D
var cuts: Array[Node3D] = []
var berries: Node3D
var sauce_pool: MeshInstance3D
var saffron_water: MeshInstance3D
var chicken_heat: Node3D
var berry_heat: Node3D
var chicken_dial: Node3D
var berry_dial: Node3D
var chicken_spot: Vector3
var berry_spot: Vector3

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	var spice_shelf := room.spices.find_child("WallcabinetShelfSocket2",true,false) as Node3D
	var bowl := Props.group(spice_shelf,Vector3(0,.004,0))
	Props.vessel(bowl,[Vector2(.001,.002),Vector2(.047,.002),Vector2(.062,.04),Vector2(.057,.04),Vector2(.043,.008),Vector2(.001,.008)],Props.finish(Color("#76b8b2")))
	berries = ModelLibrary.instantiate_model("Persian/Barberries")
	bowl.add_child(berries)
	berries.position.y = .024
	var red := Props.finish(Color("#ad1026"))
	for mesh in berries.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = red
	stockroom.label(bowl,"زرشک",.074)
	register_cabinet(stockroom,room.spices,"Wallcabinet","زرشک",bowl)
	var shelf := room.pans.find_child("WallcabinetShelfSocket2",true,false) as Node3D
	var small := Props.group(shelf,Vector3(.171,.005,0))
	Props.vessel(small,[Vector2(.001,.002),Vector2(.071,.002),Vector2(.088,.037),Vector2(.084,.038),Vector2(.067,.008),Vector2(.001,.008)],Props.finish(Color("#37484e"),.55))
	Props.block(small,Vector3(.14,.016,.026),Vector3(.145,.037,0),Props.finish(Color("#81482c"))).rotation.z = .12
	register_cabinet(stockroom,room.pans,"Wallcabinet","BerryPan",small)
	register_cabinet(stockroom,room.pans,"Wallcabinet","ChickenPan",build_chicken_pan(shelf))
	var dishes: Array[Dictionary] = []
	for unit: Dictionary in stockroom.items.values():
		if unit.kind == "Chicken": build_bird(unit.node)
		if unit.kind == "Platter": dishes.append(unit)
		if unit.kind in ["Platter","Colander"]:
			unit.opener = room.dishes.find_child("BasecabinetLeftHinge",true,false)
			unit.second_door = room.dishes.find_child("BasecabinetRightHinge",true,false)
	dishes[-2].kind = "ChickenPlatter"
	super.start(food,chef,stockroom)
	chicken_heat = side_burner("_003",1.0)
	berry_heat = side_burner("",.58)
	chicken_spot = chicken_heat.global_position + Vector3.UP*.032
	berry_spot = berry_heat.global_position + Vector3.UP*.032
	chicken_dial = side_dial("_003")
	berry_dial = side_dial("")

func side_burner(suffix: String, size: float) -> Node3D:
	var stove := service.burner.get_parent_node_3d() as Node3D
	var cap := stove.find_child("Burner cap"+suffix,true,false) as Node3D
	var heat := service.burner.duplicate() as Node3D
	stove.add_child(heat)
	heat.global_position = cap.global_position
	heat.global_position.y = service.burner.global_position.y
	heat.scale = Vector3(size,1,size)
	heat.hide()
	return heat

func side_dial(suffix: String) -> Node3D:
	var stove := service.burner.get_parent_node_3d() as Node3D
	var knob := stove.find_child("Control dial"+suffix,true,false) as Node3D
	var mark := stove.find_child("Dial index"+suffix,true,false) as Node3D
	var pivot := Node3D.new()
	stove.add_child(pivot)
	pivot.global_position = knob.global_position
	knob.reparent(pivot)
	mark.reparent(pivot)
	return pivot

func set_heat(heat: Node3D, dial: Node3D, setting: float) -> void:
	if setting > 0:
		await visit(heat.global_position+Vector3(-.72,.49,.15),heat.global_position,55.)
	game_audio.effect("burner" if setting > 0 else "click")
	await slide(dial,"rotation:z",setting,.35)
	heat.visible = setting > 0
	if heat.visible:
		await get_tree().create_timer(.35).timeout
	else:
		frying_active = false

func register_cabinet(stockroom: Inventory, cabinet: Node3D, prefix: String, kind: String, item: Node3D) -> void:
	var unit := stockroom.register(kind,item,item.get_parent(),"کابینت",cabinet.find_child(prefix+"LeftHinge",true,false))
	unit.second_door = cabinet.find_child(prefix+"RightHinge",true,false)

func item_names(kinds: Array) -> String:
	var titles := {"ChickenPan":"تابه بزرگ با در شیشه‌ای","BerryPan":"تابه کوچک زرشک","Platter":"دیس برنج","ChickenPlatter":"دیس مرغ"}
	var names := PackedStringArray()
	for kind in kinds:
		names.append(titles.get(kind,Inventory.NAMES.get(kind,kind)))
	return "، ".join(names)

func staging_slot(slot: int) -> Vector3:
	if batch[slot-count].kind == "Platter": return Vector3(19.94,.905,-2.45)
	if batch[slot-count].kind == "ChickenPlatter":
		return Vector3(20.56,.905,-2.45)
	return super.staging_slot(slot)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice(VOICE_DIR+("Barberries" if cue == "زرشک" else cue)+".mp3")

func announce_open(cue: String) -> void:
	narrate(voice_for(cue))

func present_pickup(unit: Dictionary) -> void:
	var focus: Vector3 = unit.node.global_position + Vector3.UP*.036
	var distance := .80 if unit.kind in PLATTERS else .52
	await visit(focus+(camera.global_position-focus).normalized()*distance,focus,52.)
	await super.present_pickup(unit)

func speak_step() -> void:
	if carrying:
		narrate(voice_for("deliver" if batch.size() > 1 else "deliver_one"))
	elif step == steps.size():
		super.speak_step()

func serving_vessel() -> Dictionary:
	return picked.get("Platter",{})

func flame(on: bool) -> void:
	if service.burner.visible == on:
		return
	await super.flame(on)

func move_item(kind: String, point: Vector3, location: String, holder: Node3D = self) -> void:
	# Both inherited rice steps bring the pot from the sink to the stove.
	if kind == "StockPot" and point == BURNER:
		await light_burner()
	await super.move_item(kind,point,location,holder)

func light_burner() -> void:
	await visit(BURNER+Vector3(-.64,.36,.25),BURNER,52.)
	await flame(true)
	await get_tree().create_timer(.35).timeout

func cook(action_id: String) -> void:
	if action_id in ["measure","wash","boil","drain","bring_cart","push_cart"]:
		await super.cook(action_id)
		if action_id == "boil":
			steam.emitting = false
			await flame(false)
		return
	narrate(voice_for(action_id))
	match action_id:
		"tahdig": await make_tahdig()
		"steam": await steam_rice()
		"bloom": await bloom_saffron()
		"base": await fry_onion()
		"brown_chicken": await brown_chicken()
		"braise": await braise_chicken()
		"berries": await toast_berries()
		"plate_meal": await plate_both()
		"load_cart","deliver_table": await move_platters(action_id == "load_cart")
	if narrator.playing: await narrator.finished

func build_chicken_pan(shelf: Node3D) -> Node3D:
	var pan := Props.group(shelf,Vector3(-.155,.005,0))
	var steel := Props.finish(Color("#c5d0d5"),.82)
	var enamel := Props.finish(Color("#273d46"),.34)
	var grip := Props.finish(Color("#392c26"))
	Props.vessel(pan,[Vector2(.001,.002),Vector2(.131,.002),Vector2(.145,.010),
		Vector2(.159,.056),Vector2(.154,.056),Vector2(.141,.014),
		Vector2(.129,.008),Vector2(.001,.008)],enamel)
	Props.vessel(pan,[Vector2(.154,.053),Vector2(.160,.054),Vector2(.160,.058),Vector2(.153,.058)],steel)
	for side in [-1,1]:
		for z in [-.034,.034]:
			Props.block(pan,Vector3(.048,.009,.012),Vector3(side*.170,.043,z),steel)
		Props.block(pan,Vector3(.020,.016,.092),Vector3(side*.195,.044,0),grip)
	glass_lid = Props.group(pan,Vector3.UP*LID_HEIGHT)
	glass_lid.name = "GlassLid"
	var glass := Props.finish(Color(.81,.94,.98,.24))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.roughness = .08
	Props.vessel(glass_lid,[Vector2(.155,.002),Vector2(.148,.012),Vector2(.119,.027),
		Vector2(.070,.039),Vector2(.001,.044)],glass)
	Props.vessel(glass_lid,[Vector2(.150,0),Vector2(.159,0),Vector2(.159,.005),Vector2(.150,.006)],steel)
	Props.ring(glass_lid,.021,.014,.047,.009,steel)
	Props.ring(glass_lid,.014,.024,.059,.018,grip)
	Props.ring(glass_lid,.024,.022,.070,.005,grip)
	return pan

func set_lid(covered: bool) -> void:
	var pan := prop("ChickenPan")
	var seat := pan.to_global(Vector3.UP*LID_HEIGHT)
	var rest := pan.global_position+Vector3(0,0,.37)
	glass_lid.reparent(self)
	await slide(glass_lid,"global_position",(rest if covered else seat)+Vector3.UP*.15,.28)
	await slide(glass_lid,"global_position",(seat if covered else rest)+Vector3.UP*.15,.36)
	await slide(glass_lid,"global_position",seat if covered else rest,.26)
	if covered: glass_lid.reparent(pan)
	game_audio.effect("metal")

func make_tahdig() -> void:
	var board := prop("CuttingBoard")
	var knife := prop("TableKnife")
	var potato := prop("Potato")
	var start := Vector3(-.117,.017,0)
	await move_item("Potato",board.to_global(start),"تختهٔ برش")
	await move_item("TableKnife",board.to_global(start+Vector3.UP*.15),"تختهٔ برش")
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.24)
	var edge := knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	var center := board.to_global(Vector3.UP*.024)
	await visit(center+Vector3(-.08,.54,.24),center,47.)
	for i in 7:
		var cut := board.to_global(start+Vector3(.043-i*.013,0,0))
		await slide(knife,"global_position",cut-edge+Vector3.UP*.115,.18)
		await slide(knife,"global_position",cut-edge,.18)
		game_audio.effect("place")
		var round_slice := surface_disc(board,board.to_local(cut)+Vector3.UP*.034,.034,.007,Color("#f4d893"))
		round_slice.rotation.z = PI/2
		slices.append(round_slice)
		potato.scale.x = (6.-i)/7.0 if i < 6 else .01
		potato.global_position.x -= .0065
		if i == 6: potato.hide()
		var spot := Vector3(-.027+(i%3)*.079,.018,.079*(floori(i/3.)-1))
		if i == 6: spot.x += .079
		var lay := create_tween().set_parallel()
		lay.tween_property(knife,"global_position",cut-edge+Vector3.UP*.115,.2)
		lay.tween_property(round_slice,"position",spot,.31)
		lay.tween_property(round_slice,"rotation:z",0.,.31)
		await lay.finished
	await get_tree().create_timer(.85).timeout
	await slide(knife,"global_rotation",Vector3.ZERO,.24)
	await return_item("TableKnife")
	await season("Oil",BURNER+Vector3.UP*.10,-1.95)
	await close_up(BURNER+Vector3.UP*.08)
	for i in slices.size():
		var angle := i*TAU/6.
		var target := Vector3.UP*.022
		if i < 6: target += Vector3(.071*cos(angle),0,.071*sin(angle))
		await move_food(slices[i],prop("StockPot"),target,Vector3.ZERO,false)

func steam_rice() -> void:
	var pot := prop("StockPot")
	await move_item("Colander",BURNER+Vector3(-.12,.24,0),"بالای قابلمه")
	await slide(prop("Colander"),"rotation:z",-1.08,.35)
	await move_food(grain_pile,pot,Vector3.UP*.04,Vector3(1.,1.7,1.))
	await slide(prop("Colander"),"rotation:z",0.,.25)
	await return_item("Colander")
	var spoon := prop("Teaspoon")
	var rest := spoon.global_rotation
	await slide(spoon,"global_position",BURNER+Vector3.UP*.36,.45)
	await visit(BURNER+Vector3(-.17,.60,.17),BURNER+Vector3.UP*.10,43.)
	await slide(spoon,"global_rotation",Vector3(-PI/2,0,0),.35)
	var stem := spoon.get_node("Stem") as MeshInstance3D
	var bounds := stem.get_aabb()
	var tip := stem.to_global(Vector3(0,0,bounds.position.z))-spoon.global_position
	var vents := Props.group(pot,Vector3.ZERO)
	for i in 5:
		var angle := i*TAU/5.
		var point := Vector3(.047*cos(angle),.111,.047*sin(angle))
		var above := pot.to_global(point+Vector3.UP*.095)-tip
		await slide(spoon,"global_position",above,.28)
		await slide(spoon,"global_position",pot.to_global(point-Vector3.UP*.052)-tip,.30)
		var vent := surface_disc(vents,point,.007,.002,Color("#987648"))
		vent.rotation = Vector3(.32*sin(angle),0,-.32*cos(angle))
		await slide(spoon,"global_position",above,.28)
	await slide(spoon,"global_rotation",rest,.32)
	await return_item("Teaspoon")
	await move_item("PotLid",pot.to_global(Vector3.UP*.163),"در قابلمه",pot)
	show_steam(pot,.19)
	await slide(service.dial,"rotation:z",.45,.3)
	await time_card(BURNER+Vector3.UP*.20,"دم کشیدن برنج • ۴۰ دقیقه")
	for potato in slices: potato.material_override = Props.finish(Color("#d89135"))
	vents.queue_free()
	service.burner.scale = Vector3(.72,.7,.72)

func bloom_saffron() -> void:
	await add_to_bowl("Saffron",Color("#c46e21"),true,"RiceCup")
	var cup := prop("RiceCup")
	var boiler := get_parent().get_node("PrepareKitchen/ElectricWaterBoiler")
	var nozzle := boiler.find_child("Dispensing spout",true,false) as MeshInstance3D
	var bounds := nozzle.get_aabb()
	var spout := nozzle.to_global(Vector3(bounds.get_center().x,bounds.position.y,bounds.end.z))
	await move_item("RiceCup",spout-Vector3.UP*.13,"زیر شیر کتری")
	var lever := boiler.find_child("Tap lever",true,false) as Node3D
	var closed := lever.rotation.y
	await visit(spout+Vector3(.16,.11,.41),spout,42.)
	await slide(lever,"rotation:y",closed-PI/2,.38)
	await stream_between(spout,cup.global_position+Vector3.UP*.06,Color("#dadcce"),.6)
	await slide(lever,"rotation:y",closed,.38)
	saffron_water = surface_disc(cup,Vector3.UP*.064,.032,.003,Color("#eba51d"))
	await time_card(spout,"دم کردن زعفران • ۱۰ دقیقه")
	await return_item("RiceCup")

func pan_oil(pan: Node3D, center: Vector3, radius: float) -> void:
	var oil := prop("Oil")
	var cap := oil.find_child("Screw cap*",true,false)
	var bottom := center+Vector3.UP*.010
	var end := pan.to_global(bottom)
	var tilt := -1.95
	await move_item("Oil",end+Vector3.UP*.145-(Vector3.UP*.29).rotated(Vector3.BACK,tilt),"بالای تابه")
	if cap: cap.hide()
	await slide(oil,"rotation:z",tilt,.32)
	await close_up(end)
	var pool := surface_disc(pan,bottom,radius,.0018,Color("#ebbd47"))
	pool.scale = Vector3(.04,1,.04)
	create_tween().tween_property(pool,"scale",Vector3.ONE,.67)
	await stream_between(oil.to_global(Vector3.UP*.29),end,Color("#ebbd47"),.7)
	frying_active = true
	await slide(oil,"rotation:z",0.,.26)
	if cap: cap.show()
	await return_item("Oil")

func fry_onion() -> void:
	await cut("Onion",12)
	# Spread four batches of crescents across the board and keep them in one pan group.
	var strands := onion.get_children()
	for layer in range(1,4):
		var angle := layer * TAU / 3.
		for strand in strands:
			var extra := strand.duplicate() as MeshInstance3D
			onion.add_child(extra)
			extra.rotate_y(angle+.41)
			extra.position += Vector3(.036*cos(angle),layer*.005,.036*sin(angle))
	var pan := prop("ChickenPan")
	await set_heat(chicken_heat,chicken_dial,1.15)
	await move_item("ChickenPan",chicken_spot,"اجاق")
	await close_up(chicken_spot)
	await set_lid(false)
	await pan_oil(pan,Vector3.ZERO,.130)
	await close_up(chicken_spot)
	await move_food(onion,pan,Vector3.UP*.013,Vector3.ONE,false)
	var spoon := prop("Teaspoon")
	await slide(spoon,"global_position",chicken_spot+Vector3.UP*.16,.42)
	await slide(spoon,"rotation:x",.76,.24)
	for i in 24:
		var angle := i*TAU/12.
		await slide(spoon,"global_position",chicken_spot+Vector3(.043*cos(angle),.025,.043*sin(angle)),.095)
		onion.rotation.y -= .19
		onion.position = Vector3(.019*cos(angle),.013,.019*sin(angle))
	await slide(spoon,"rotation:x",0.,.2)
	await return_item("Teaspoon")
	await time_card(chicken_spot+Vector3.UP*.12,"تفت پیاز • تا طلایی شدن")
	var gold := Props.finish(Color("#dfaa57"))
	for strand in onion.get_children(): strand.material_override = gold

# Paired thighs, drumsticks, breasts and wings share their cut surfaces
# from the whole bird through to service.
func build_bird(bird: Node3D) -> void:
	for child in bird.get_children():
		if child is MeshInstance3D: child.hide()
	var skin := Props.finish(Color("#f0c1a6"),0,Vector2(4,4))
	var bone := Props.finish(Color("#f7e1bf"))
	var sizes := [Vector3(.066,.055,.070),Vector3(.039,.039,.065),Vector3(.072,.070,.105),Vector3(.032,.030,.064)]
	var origins := [Vector3(.056,.035,.040),Vector3(.065,.031,.090),Vector3(.033,.049,-.034),Vector3(.076,.035,-.044)]
	for i in 8:
		var side := -1. if i%2 == 0 else 1.
		var part := floori(i/2.)
		var at: Vector3 = origins[part]
		at.x *= side
		var piece := Props.group(bird,at)
		cuts.append(piece)
		piece.name = ["Thigh","Drumstick","Breast","Wing"][part]+str(i%2+1)
		piece.rotation.y = side*[.32,-.32,-.10,.35][part]
		var size: Vector3 = sizes[part]
		var meat := Props.oval(piece,Vector3.ZERO,size,skin)
		# Taper the joint ends and curve the breast towards the keel.
		var arrays := meat.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for j in vertices.size():
			var v := vertices[j]
			var taper: float = 1.0-v.z*[.24,.82,.39,.45][part]
			v.x = v.x*taper+side*.36*v.z*v.z
			v.y *= taper
			vertices[j] = v
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var shaped := ArrayMesh.new()
		shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		meat.mesh = shaped
		meat.material_override = skin
		if part == 1:
			Props.oval(piece,Vector3(0,0,.032),Vector3(.017,.018,.036),skin)
			Props.oval(piece,Vector3(0,0,.050),Vector3(.020,.017,.014),bone).name = "Bone"
		elif part == 3:
			var tip := Props.oval(piece,Vector3(-side*.012,.006,.029),Vector3(.022,.021,.055),skin)
			tip.rotation.y = -side*1.04
		elif part == 0:
			Props.oval(piece,Vector3(side*.008,.005,.018),Vector3(.052,.042,.044),skin)

func brown_chicken() -> void:
	var board := prop("CuttingBoard")
	var bird := prop("Chicken")
	var knife := prop("TableKnife")
	var pan := prop("ChickenPan")
	await move_item("Chicken",board.global_position+Vector3.UP*.021,"روی تخته")
	await move_item("TableKnife",bird.global_position+Vector3.UP*.18,"روی تخته")
	await close_up(bird.global_position)
	for i in [2,3,0,1,6,7,4,5]:
		var piece := cuts[i]
		var side := -1. if i%2 == 0 else 1.
		var joint := piece.global_position
		joint.x -= side*(.033 if i in [4,5] else .016)
		joint.y = bird.global_position.y+.003
		if i in [2,3]: joint.z -= .023
		await slide(knife,"global_rotation",Vector3(0,PI/2 if i in [2,3] else side*.17,-PI/2),.15)
		var bottom := joint-knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
		await slide(knife,"global_position",bottom+Vector3.UP*.115,.24)
		await slide(knife,"global_position",bottom,.24)
		game_audio.effect("place")
		await slide(knife,"global_position",bottom+Vector3.UP*.115,.2)
		await slide(piece,"position:x",piece.position.x+side*.052,.22)
	await slide(knife,"global_rotation",Vector3.ZERO,.23)
	await close_up(chicken_spot)
	for i in cuts.size():
		var piece := cuts[i]
		var angle: float = (i%2)*PI+(2. if i >= 6 else floori(i/2.))*PI/3.
		var at := Vector3(.103*cos(angle),.039,.103*sin(angle))
		if i in [4,5]: at = Vector3((i-4.5)*.071,.046,0)
		await move_food(piece,pan,at,Vector3.ZERO,false)
		piece.rotation.y = -angle
	await time_card(chicken_spot+Vector3.UP*.15,"طلایی شدن روی اول مرغ")
	var browned := Props.finish(Color("#c77935"),0,Vector2(5,5))
	for piece in cuts:
		await slide(piece,"rotation:z",PI,.28)
		for surface in piece.get_children():
			if surface.name != &"Bone": surface.material_override = browned
	await time_card(chicken_spot+Vector3.UP*.15,"سرخ شدن طرف دوم مرغ")
	await wash_tools()

func braise_chicken() -> void:
	var pan := prop("ChickenPan")
	var cup := prop("RiceCup")
	# Keep the saffron infusion for the sauce and rice.
	var water_jug := Props.group(self,SINK)
	Props.vessel(water_jug,[Vector2(.001,.002),Vector2(.042,.002),Vector2(.048,.118),Vector2(.045,.118),Vector2(.039,.008),Vector2(.001,.008)],Props.finish(Color("#bdd9dc"),.35))
	await close_up(SINK)
	await stream_between(SINK+Vector3.UP*.24,SINK+Vector3.UP*.075,Color("#c1e3ee"),.7)
	await slide(water_jug,"global_position",chicken_spot+Vector3(.13,.21,0),.55)
	await close_up(chicken_spot)
	await slide(water_jug,"rotation:z",1.94,.28)
	frying_active = false
	await stream_between(water_jug.to_global(Vector3.UP*.12),chicken_spot+Vector3.UP*.028,Color("#bfdce5"),.78)
	water_jug.queue_free()
	sauce_pool = surface_disc(pan,Vector3.UP*.036,.134,.005,Color("#dbab61"))
	await pan_season("TomatoPaste",Color("#ae361f"))
	sauce_pool.material_override = Props.finish(Color("#b64620"))
	await pan_season("Turmeric",Color("#efb237"))
	await pan_season("BlackPepper",Color("#493e35"))
	await pan_season("Salt",Color.WHITE)
	await move_item("RiceCup",chicken_spot+Vector3(.085,.18,0),"بالای تابه")
	await slide(cup,"rotation:z",1.88,.28)
	await stream_between(cup.to_global(Vector3.UP*.07),sauce_pool.global_position,Color.GOLD,.48)
	saffron_water.position.y = .030
	await slide(cup,"rotation:z",0.,.26)
	await return_item("RiceCup")
	await set_lid(true)
	await slide(chicken_dial,"rotation:z",.45,.32)
	await time_card(chicken_spot+Vector3.UP*.18,"پخت آرام مرغ در سس • ۴۵ تا ۶۰ دقیقه")
	await set_heat(chicken_heat,chicken_dial,0.)
	await flame(false)
	service.burner.scale = Vector3.ONE
	steam.emitting = false

func pan_season(kind: String, tint: Color) -> void:
	var jar := prop(kind)
	var height := .10 if kind == "TomatoPaste" else .139
	var target := sauce_pool.global_position+Vector3.UP*.012
	await move_item(kind,target+Vector3.UP*.14-(Vector3.UP*height).rotated(Vector3.BACK,1.9),"بالای تابه")
	await slide(jar,"rotation:z",1.9,.26)
	await pour_ingredient(kind,jar.to_global(Vector3.UP*height),target,.58,tint)
	await slide(jar,"rotation:z",0.,.25)
	await return_item(kind)

func toast_berries() -> void:
	var small := prop("BerryPan")
	var bowl := prop("زرشک")
	await set_heat(berry_heat,berry_dial,.39)
	await move_item("BerryPan",berry_spot,"روی شعله کوچک")
	await pan_oil(small,Vector3.ZERO,.064)
	await move_item("زرشک",berry_spot+Vector3(.061,.144,0),"بالای تابه")
	await close_up(berry_spot)
	await slide(bowl,"rotation:z",1.96,.28)
	await move_food(berries,small,Vector3.UP*.012,Vector3.ONE,false)
	await slide(bowl,"rotation:z",0.,.25)
	await return_item("زرشک")
	await close_up(berry_spot)
	for angle in [.12,-.12,.09,0.]:
		await slide(small,"rotation:x",angle,.18)
	await time_card(berry_spot+Vector3.UP*.1,"تفت کوتاه زرشک • حرارت کم")
	await set_heat(berry_heat,berry_dial,0.)
	await return_item("BerryPan")

func lift_both() -> void:
	var center := (BURNER + chicken_spot)*.5
	await visit(center+Vector3(-.92,.76,.14),center,56.)
	var end := (Vector3(picked.StockPot.desk)+Vector3(picked.ChickenPan.desk))*.5
	for phase in 3:
		var motion := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		for kind in ["StockPot","ChickenPan"]:
			var vessel := prop(kind)
			var desk: Vector3 = picked[kind].desk
			var lift := Vector3.UP*(.60 if kind == "StockPot" else .23)
			var target := [vessel.global_position+lift,desk+lift,desk]
			motion.tween_property(vessel,"global_position",target[phase],1.45 if phase == 1 else .42)
		if phase == 1:
			motion.tween_property(camera,"global_position",end+Vector3(-1.04,1.24,.15),1.45)
		await motion.finished
	for kind in ["StockPot","ChickenPan"]:
		inventory.move(picked[kind],self,"میز کار")

func plate_both() -> void:
	await lift_both()
	await return_item("PotLid")
	await close_up(prop("ChickenPan").global_position)
	await set_lid(false)
	var rice_platter := prop("Platter")
	var chicken_platter := prop("ChickenPlatter")
	await close_up(rice_platter.global_position)
	await move_food(grain_pile,rice_platter,Vector3(-.046,.024,0),Vector3(1.18,1.65,1.),false)
	for i in slices.size():
		await move_food(slices[i],rice_platter,Vector3(.106+(i%2)*.044,.027+.005*i,(i-3)*.025),Vector3.ZERO,false)
	var topping := rice(rice_platter)
	topping.scale = Vector3(.82,.61,.66)
	topping.position = Vector3(-.045,.085,0)
	var golden := Props.finish(Color("#f5bd30"))
	for surface in topping.get_children(): surface.material_override = golden
	await move_item("RiceCup",topping.global_position+Vector3(.07,.137,0),"بالای برنج")
	await slide(prop("RiceCup"),"rotation:z",1.95,.28)
	await stream_between(prop("RiceCup").to_global(Vector3.UP*.07),topping.global_position,Color.GOLD,.5)
	saffron_water.hide()
	await slide(prop("RiceCup"),"rotation:z",0.,.22)
	await return_item("RiceCup")
	await close_up(rice_platter.global_position)
	await move_food(berries,rice_platter,Vector3(-.045,.110,0),Vector3(1.5,.7,1.),false)
	await close_up(chicken_platter.global_position)
	await move_food(sauce_pool,chicken_platter,Vector3.UP*.028,Vector3(1.43,1.,.89),false)
	for i in cuts.size():
		var spot := Vector3((i%4-1.5)*.084,.061,(floori(i/4.)-.5)*.094)
		await move_food(cuts[i],chicken_platter,spot,Vector3.ZERO,false)
		cuts[i].rotation.y = .24

func move_platters(on_cart: bool) -> void:
	var holder: Node3D = service.cart if on_cart else service.tables[4]
	for i in PLATTERS.size():
		var entry: Dictionary = picked[PLATTERS[i]]
		var at := Vector3((i-.5)*.37,.841,0) if on_cart else Vector3(0,.761,(i-.5)*.36)
		var above := holder.to_global(at+Vector3.UP*.20)
		await transfer(entry,above,"چرخ سرو" if on_cart else "میز مهمان",holder)
		await slide(entry.node,"rotation:y",PI/2 if on_cart else 0.,.30)
		await slide(entry.node,"position",at,.35)
	await visit(holder.global_position+Vector3(-.55,1.48,.65),holder.to_global(Vector3.UP*.80),53.)
