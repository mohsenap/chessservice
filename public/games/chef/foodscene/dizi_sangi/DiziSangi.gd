extends "user://foodscene/abgoosht/Abgoosht.gd"

const BREAD_STATION_SCRIPT := "user://foodscene/bake_bread/BreadStation.gd"
const POT_COUNT := 4
const POT_HEIGHT_SCALE := 1.05
const POT_DIAMETER_SCALE := 1.0
const WATER_LEVEL := .108
const POTATO_CENTER := Vector3(.024,.077,0)
const MEAT_BASE := Vector3(-.028,.039,0)
const POT_RIM_HEIGHT := .13*POT_HEIGHT_SCALE
const PEEL_CAMERA_OFFSET := Vector3(.72,1.,-1.25)
const PEEL_CAMERA_FOV := 76.
const DIZI_LABELS := {
	"DiziPot":"چهار دیزی سنگی دردار",
	"FoilRoll":"رول فویل آلومینیومی",
	"Masher":"چهار گوشت‌کوب"
}
const OVEN_SLOTS := [
	Vector3(-.17,.009,-.12),
	Vector3(.17,.009,-.12),
	Vector3(-.17,.009,.12),
	Vector3(.17,.009,.12)
]

var pot_waters: Array[MeshInstance3D] = []
var pot_lids: Array[Node3D] = []
var pot_meat: Array[Node3D] = []
var potatoes: Array[Node3D] = []
var peeled_potatoes: Array[MeshInstance3D] = []
var potato_peels: Array[Node3D] = []
var pot_contents: Array = [[],[],[],[]]
var pot_mashes: Array[Node3D] = []
var foil_wraps: Array[Node3D] = []
var pot_work_positions: Array[Vector3] = []
var dizi_pot_staging_positions: Array[Vector3] = []
var grain_pour_pot_positions: Array[Vector3] = []
var peel_transfers := 0
var baked_on_bread_stone := false
var grain_pour_mouths: Array[Vector3] = []

func _process(delta: float) -> void:
	super._process(delta)
	if peel_camera_following and is_instance_valid(tracked_peel):
		var focus := tracked_peel.to_global(tracked_peel_grip)
		camera.global_position = focus+PEEL_CAMERA_OFFSET
		camera.look_at(focus,Vector3.UP)
		peel_camera_follow_updates += 1
var spice_pour_mouths: Array[Vector3] = []
var spice_pour_pot_positions: Array[Vector3] = []
var tomato_paste_pour_mouths: Array[Vector3] = []
var tomato_paste_pour_pot_positions: Array[Vector3] = []
var peel_camera_handle_focuses: Array[Vector3] = []
var peel_camera_follow_updates := 0
var peel_camera_following := false
var tracked_peel: Node3D
var tracked_peel_grip := Vector3.ZERO

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var kitchen: Node3D = get_parent().get_node("PrepareKitchen")
	var room: Dictionary = kitchen.food_storage
	# Older kitchens also have this cabinet beside the sink.
	if not room.has("dizi_pots"):
		for fixture in kitchen.get_children():
			if fixture is Node3D and fixture.position.is_equal_approx(Vector3(23.42,0,3.005)):
				room.dizi_pots = fixture
				break
	room.dizi_pots.name = "DiziStorageCabinet"
	stock_dizi_gear(room,stockroom)
	super.start(food,chef,stockroom)

# Resolve the doors before RecipeFlow groups pickups by opener.
func stock_kitchen(room: Dictionary, stockroom: Inventory) -> void:
	super.stock_kitchen(room,stockroom)
	# The inherited single masher layout runs into the stack of plates.
	var index := 0
	var cabinet: Node3D = room.dizi_pots
	var shelf := cabinet.find_child("BasecabinetShelfSocket1",true,false) as Node3D
	for unit in stockroom.items.values():
		if unit.kind == "Masher":
			unit.node.reparent(shelf,false)
			unit.node.position = Vector3(-.33+.12*index,0,.12)
			unit.holder = shelf
			unit.opener = cabinet.find_child("BasecabinetLeftHinge",true,false)
			unit.second_door = cabinet.find_child("BasecabinetRightHinge",true,false)
			index += 1

func stock_dizi_gear(room: Dictionary, stockroom: Inventory) -> void:
	var cabinet: Node3D = room.dizi_pots
	var shelf := cabinet.find_child("BasecabinetShelfSocket2",true,false) as Node3D
	var left_door := cabinet.find_child("BasecabinetLeftHinge",true,false) as Node3D
	var right_door := cabinet.find_child("BasecabinetRightHinge",true,false) as Node3D
	for i in POT_COUNT:
		var pot := Node3D.new()
		pot.name = "DiziPot%d" % i
		shelf.add_child(pot)
		pot.position = Vector3(-.315+.21*i,-.004,.12)
		sculpt_dizi_pot(pot)
		var unit := stockroom.register("DiziPot",pot,shelf,"کابینت اختصاصی دیزی سنگی",left_door)
		unit.second_door = right_door

	shelf = room.pans.find_child("BasecabinetShelfSocket2",true,false) as Node3D
	left_door = room.pans.find_child("BasecabinetLeftHinge",true,false) as Node3D
	right_door = room.pans.find_child("BasecabinetRightHinge",true,false) as Node3D
	var roll := Node3D.new()
	roll.name = "FoilRoll"
	shelf.add_child(roll)
	roll.position = Vector3(0,.025,0)
	var foil := Props.finish(Color("#c8cdd0"),.78,Vector2(1,12))
	foil.roughness = .3
	Props.ring(roll,.041,.041,.08,.16,foil)
	Props.ring(roll,.029,.029,.082,.164,Props.finish(Color("#6d7378"),.72))
	var roll_unit := stockroom.register("FoilRoll",roll,shelf,"کابینت ابزار آشپزخانه",left_door)
	roll_unit.second_door = right_door
	stockroom.label(roll,"فویل",.19)

func sculpt_dizi_pot(pot: Node3D) -> void:
	var clay := Props.finish(Color("#095541"),.03,Vector2(3,2))
	clay.roughness = .29
	var dark_clay := Props.finish(Color("#073629"),.02)
	var profile := [Vector2(.055,.004),Vector2(.071,.014),Vector2(.083,.043),Vector2(.083,.112),Vector2(.073,.13),Vector2(.062,.13),Vector2(.061,.04),Vector2(.05,.025)]
	for i in profile.size():
		profile[i] = Vector2(profile[i].x*POT_DIAMETER_SCALE,profile[i].y*POT_HEIGHT_SCALE)
	Props.vessel(pot,profile,clay)
	Props.ring(pot,.061*POT_DIAMETER_SCALE,.061*POT_DIAMETER_SCALE,.023*POT_HEIGHT_SCALE,.004*POT_HEIGHT_SCALE,dark_clay)
	for side in [-1,1]:
		var handle := TorusMesh.new()
		handle.inner_radius = .012
		handle.outer_radius = .017
		var loop := Props.part(pot,handle,Vector3(side*.078*POT_DIAMETER_SCALE,.075*POT_HEIGHT_SCALE,0),clay)
		loop.scale = Vector3.ONE*POT_DIAMETER_SCALE
		loop.rotation.z = PI/2
	var lid := Node3D.new()
	lid.name = "DiziLid"
	pot.add_child(lid)
	lid.position.y = .132*POT_HEIGHT_SCALE
	Props.ring(lid,.073*POT_DIAMETER_SCALE,.073*POT_DIAMETER_SCALE,.005,.009,clay)
	Props.ring(lid,.062*POT_DIAMETER_SCALE,.062*POT_DIAMETER_SCALE,.012,.009,dark_clay)
	Props.ring(lid,.012*POT_DIAMETER_SCALE,.012*POT_DIAMETER_SCALE,.025,.019,clay)
	var foil := Node3D.new()
	foil.name = "FoilWrap"
	pot.add_child(foil)
	var silver := Props.finish(Color("#c5c9cc"),.72,Vector2(2,9))
	silver.roughness = .36
	var foil_profile := [Vector2(.074,.108),Vector2(.087,.108),Vector2(.087,.148),Vector2(.082,.154),Vector2(.07,.154)]
	for i in foil_profile.size():
		foil_profile[i] = Vector2(foil_profile[i].x*POT_DIAMETER_SCALE,foil_profile[i].y*POT_HEIGHT_SCALE)
	Props.vessel(foil,foil_profile,silver)
	var cover := CylinderMesh.new()
	cover.top_radius = .085*POT_DIAMETER_SCALE
	cover.bottom_radius = .085*POT_DIAMETER_SCALE
	cover.height = .003*POT_HEIGHT_SCALE
	Props.part(foil,cover,Vector3.UP*.152*POT_HEIGHT_SCALE,silver)
	foil.hide()

func stock_count(kind: String) -> int:
	return POT_COUNT if kind in ["DiziPot","Masher"] else super.stock_count(kind)

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for kind in kinds:
		titles.append(DIZI_LABELS.get(kind,"چهار سیب‌زمینی" if kind=="Potato" else super.item_names([kind])))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	var path := "user://foodscene/dizi_sangi/sound/"+cue+".mp3"
	return ModelLibrary.voice(path) if FileAccess.file_exists(path) else super.voice_for(cue)

func sound(cue: String) -> void:
	if FileAccess.file_exists("user://foodscene/dizi_sangi/sound/"+cue+".wav"):
		if game_audio.replaying: return
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.stream = ModelLibrary.voice("user://foodscene/dizi_sangi/sound/"+cue+".wav")
		player.volume_db = -9
		player.finished.connect(player.queue_free)
		player.play()
	else:
		super.sound(cue)

func staging_slot(slot: int) -> Vector3:
	var unit: Dictionary = batch[slot-count]
	var index := batch.slice(0,slot-count).filter(func(entry): return entry.kind==unit.kind).size()
	match unit.kind:
		"DiziPot":
			var position := Vector3(19.18+.23*index,.905,-1.95)
			if not dizi_pot_staging_positions.has(position):
				dizi_pot_staging_positions.append(position)
			return position
		"FoilRoll": return Vector3(19.52,.905,-.12)
		"Masher": return Vector3(19.3+.12*index,.905,.49)
		"OnionPlate": return Vector3(19.45,.905,-2.20)
	return super.staging_slot(slot)

func collect() -> void:
	var spacing := {"DiziPot":.214,"Masher":.12,"BrothBowl":.17,"MashPlate":.177,"PickleDish":.114}
	if not spacing.has(current.kind):
		await super.collect()
		return
	if not game_audio.replaying: narrate(voice_for(current.kind))
	var front: Vector3 = current.holder.global_basis.z.normalized()
	var focus: Vector3 = current.holder.global_position + Vector3.UP*.09
	await visit(focus+front*1.22+Vector3.UP*.12,focus,53.)
	var doors := [current.opener]
	if current.has("second_door"): doors.append(current.second_door)
	game_audio.effect("open")
	for door in doors:
		await slide(door,"rotation:y",1.48 if str(door.name).contains("Right") else -1.48,.3)
	for i in batch.size():
		var unit: Dictionary = batch[i]
		var obj: Node3D = unit.node
		await slide(obj,"global_position",obj.global_position+Vector3.UP*.035,.12)
		await slide(obj,"global_position",obj.global_position+front*.34,.28)
		inventory.move(unit,camera,"دست آشپز")
		var x := (1.5-i)*float(spacing[current.kind])
		await slide(obj,"position",Vector3(x,-.20,-.72),.3)
	game_audio.effect("close")
	for door in doors: await slide(door,"rotation:y",0.,.3)
	if narrator.playing: await narrator.finished

func present_pickup(unit: Dictionary) -> void:
	if unit.kind == "FoilRoll":
		var focus: Vector3 = unit.node.global_position+Vector3.UP*.09
		await visit(focus+unit.holder.global_basis.z.normalized()*.62+Vector3.UP*.04,focus,48.)
	else:
		await super.present_pickup(unit)

func pots() -> Array:
	var result: Array = []
	for unit in groups.get("DiziPot",[]):
		result.append(unit.node)
	return result

func cook(action_id: String) -> void:
	var custom := ["fill","wash","slice","load","onions","spice","paste","wrap","bake","unwrap","settings","garnish","soup","debone","mash","portion","pickles","stack_bread","yogurts"]
	if action_id in custom and not game_audio.replaying:
		narrate(voice_for(action_id))
	match action_id:
		"fill": await fill_dizi_pots()
		"wash": await wash_potatoes()
		"slice": await divide_meat()
		"load": await load_dizi_ingredients()
		"onions": await add_onions(false)
		"spice": await season_pots()
		"paste": await add_tomato_paste()
		"wrap": await wrap_pots()
		"bake": await bake_pots()
		"unwrap": await unwrap_pots()
		"settings": await set_dizi_table()
		"garnish": await garnish_table()
		"soup": await serve_broth()
		"debone": await discard_bones()
		"mash": await mash_servings()
		"portion": await plate_servings()
		"pickles": await serve_pickles()
		"stack_bread": await serve_bread()
		"yogurts": await serve_yogurts()
		"deliver_table": await deliver_dizi_table()
		_: 
			await super.cook(action_id)
			return
	if narrator.playing: await narrator.finished

func fill_dizi_pots() -> void:
	var units := pots()
	var sink := SINK
	for i in units.size():
		var pot: Node3D = units[i]
		var lid: Node3D = pot.get_node("DiziLid")
		pot_lids.append(lid)
		await move_food(lid,self,Vector3(19.18+.23*i,.905,-1.74))
		var rest := pot.global_position
		await slide(pot,"global_position",sink+Vector3((i%2-.5)*.13,-.13,.04*floori(i/2)),.24)
		var water := surface_disc(pot,Vector3.UP*.029,.060,.004,Color("#88b8c5"))
		var material := water.mesh.material as StandardMaterial3D
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = .62
		pot_waters.append(water)
		await close_up(pot.global_position+Vector3.UP*.08)
		await stream_between(pot.global_position+Vector3.UP*.25,pot.global_position+Vector3.UP*.01,Color("#b4dfeb"),.45,.008)
		await slide(water,"position:y",.078,.2)
		await slide(pot,"global_position",rest,.24)

func wash_potatoes() -> void:
	var units: Array = groups.get("Potato",[])
	var sink := SINK
	assert(units.size()==POT_COUNT, "Dizi Sanghi requires one potato per pot")
	for i in POT_COUNT:
		var potato: Node3D = units[i].node
		await move_food(potato,self,sink-Vector3.UP*.04)
		await close_up(sink)
		await stream_between(sink+Vector3.UP*.22,sink+Vector3.UP*.025,Color("#b4dfeb"),.6,.008)
		var pot: Node3D = pots()[i]
		# Center the actual produce mesh. Its basket pivot sits below the bulb.
		var body := potato.get_child(0) as MeshInstance3D
		var bounds := body.transform * body.get_aabb()
		var axis := bounds.size.max_axis_index()
		var upright := Basis(Quaternion([Vector3.RIGHT,Vector3.UP,Vector3.BACK][axis],Vector3.UP))
		var size := (Transform3D(upright,Vector3.ZERO) * bounds).size
		body.transform = Transform3D(upright,-(upright * bounds.get_center())) * body.transform
		potato.rotation = Vector3.ZERO
		potato.scale = Vector3(.052,.09,.052)/size
		await move_food(potato,self,pot.global_position+Vector3.UP*.21)
		await move_food(potato,pot,POTATO_CENTER,potato.scale)
		await slide(pot_waters[i],"position:y",.09,.15)
		potatoes.append(potato)
		pot_contents[i].append(potato)

func divide_meat() -> void:
	var board := prop("CuttingBoard")
	var focus := board.global_position+Vector3.UP*.024
	var shoulder := prop("LambShoulder")
	var knife := prop("TableKnife")
	await move_item("LambShoulder",focus,"تخته")
	await move_item("TableKnife",focus+Vector3.UP*.16,"تخته")
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.24)
	await close_up(focus)
	# Three cuts divide one shoulder into four portions.
	for cut in 3:
		var contact := focus+Vector3.RIGHT*(cut-1)*.067-knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
		await slide(knife,"global_position",contact+Vector3.UP*.14,.22)
		await slide(knife,"global_position",contact,.25)
		sound("cut")
		await slide(knife,"global_position",contact+Vector3.UP*.14,.18)
	shoulder.hide()
	for i in POT_COUNT:
		var portion := Props.group(board,Vector3((i-1.5)*.067,.024,0))
		oval(portion,Vector3(0,.026,0),Vector3(.028,.026,.043),glaze("b43b35"))
		oval(portion,Vector3(.009,.044,.008),Vector3(.015,.011,.029),glaze("de7866"))
		var bone := Props.group(portion,Vector3(-.008,.044,0))
		oval(bone,Vector3.ZERO,Vector3(.007,.007,.048),glaze("f6dfba"))
		bones.append(bone)
		pot_meat.append(portion)
	var separate := create_tween().set_parallel()
	for i in POT_COUNT:
		separate.tween_property(pot_meat[i],"position:x",(i-1.5)*.085,.45)
	await separate.finished
	await slide(knife,"global_rotation",Vector3.ZERO,.2)
	await return_item("TableKnife")
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		await move_food(pot_meat[i],pot,MEAT_BASE,Vector3(.78,1,.9))
		pot_contents[i].append(pot_meat[i])

func load_dizi_ingredients() -> void:
	for kind in ["Chickpeas","WhiteBeans"]:
		var jar := prop(kind)
		var jar_lid: Node3D = jar.get_meta("lid")
		await move_food(jar_lid,self,jar.global_position+Vector3.BACK*.16)
		await close_up(jar.global_position+Vector3.UP*.12)
		for pot_index in POT_COUNT:
			var pot: Node3D = pots()[pot_index]
			var pour_at := pot.global_position+Vector3(.17,.42,0)
			await move_item(kind,pour_at,"بالای دیزی")
			await slide(jar,"rotation:z",1.94,.35)
			var mouth_offset := jar.global_basis*Vector3(0,.19,0)
			var mouth_target := pot.global_position+Vector3.UP*.29
			var pour_position := mouth_target-mouth_offset
			await slide(jar,"global_position",pour_position,.2)
			var mouth := jar.to_global(Vector3(0,.19,0))
			grain_pour_mouths.append(mouth)
			grain_pour_pot_positions.append(pot.global_position)
			await visit(mouth+Vector3(-.34,.28,.43),pot.global_position+Vector3.UP*.12,47.)
			var rain := create_tween().set_parallel()
			for grain_index in 30:
				var grain: Node3D = doses[kind].pop_back()
				grain.global_position = mouth+Vector3(randf_range(-.012,.012),0,randf_range(-.012,.012))
				grain.reparent(pot,true)
				grain.show()
				var angle := TAU*(grain_index%15)/15. + (.2 if kind=="WhiteBeans" else 0.)
				var radius := .019 if kind=="WhiteBeans" else .031
				var position := Vector3(-.021+radius*cos(angle),.101+.012*floori(grain_index/15.),radius*sin(angle))
				grain.scale *= .66
				rain.tween_property(grain,"position",position,.3).set_delay(grain_index*.006)
				pot_contents[pot_index].append(grain)
			await rain.finished
			await slide(pot_waters[pot_index],"position:y",WATER_LEVEL if kind=="WhiteBeans" else .099,.15)
			await slide(jar,"rotation:z",0.,.28)
		await return_item(kind)
		await move_food(jar_lid,jar,Vector3.UP*.197)

func add_onions(garnish: bool) -> void:
	if garnish:
		await quarter(2)
	else:
		await quarter(0)
		await quarter(1)

func add_onion(wedge: Node3D, index: int, i: int) -> void:
	var pot: Node3D = pots()[i]
	var target := Vector3(.014,.092,.032 if index else -.032)
	await visit(pot.global_position+Vector3(-.18,.49,.21),pot.global_position+Vector3.UP*.09,42.)
	wedge.scale *= .58
	await move_food(wedge,pot,target+Vector3.UP*.12,Vector3.ZERO,false)
	await slide(wedge,"position",target,.35)
	onion_pieces.append(wedge)
	pot_contents[i].append(wedge)

func season_pots() -> void:
	for kind in ["Turmeric","BlackPepper","Salt"]:
		var shaker := prop(kind)
		for i in POT_COUNT:
			var pot: Node3D = pots()[i]
			var landing := pot.global_position+Vector3.UP*WATER_LEVEL
			await slide(shaker,"global_position",pot.global_position+Vector3(.13,POT_RIM_HEIGHT+.16,0),.16)
			await slide(shaker,"rotation:z",2.,.2)
			var mouth_target := pot.global_position+Vector3.UP*(POT_RIM_HEIGHT+.036)
			var mouth_offset := shaker.global_basis*Vector3.UP*.139
			await slide(shaker,"global_position",mouth_target-mouth_offset,.12)
			var mouth := shaker.to_global(Vector3.UP*.139)
			spice_pour_mouths.append(mouth)
			spice_pour_pot_positions.append(pot.global_position)
			await visit(mouth+Vector3(-.32,.24,.42),landing,48.)
			await pour_ingredient(kind,mouth,landing,.38)
			var tint := Color("#d59a32") if kind=="Turmeric" else (Color("#392f28") if kind=="BlackPepper" else Color("#e8dfc8"))
			for grain in 6:
				var at := Vector3.RIGHT.rotated(Vector3.UP,grain*2.4)*randf_range(.012,.05)
				pot_contents[i].append(oval(pot,at+Vector3.UP*WATER_LEVEL,Vector3(.003,.002,.003),Props.finish(tint)))
			await slide(shaker,"rotation:z",0.,.16)
		await return_item(kind)

func add_tomato_paste() -> void:
	var tin := prop("TomatoPaste")
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		var water: MeshInstance3D = pot_waters[i]
		await move_item("TomatoPaste",pot.global_position+Vector3(.1,POT_RIM_HEIGHT+.16,0),"بالای دیزی")
		await slide(tin,"rotation:z",2.15,.26)
		var mouth_target := pot.global_position+Vector3.UP*(POT_RIM_HEIGHT+.036)
		var mouth_offset := tin.global_basis*Vector3.UP*.1
		await slide(tin,"global_position",mouth_target-mouth_offset,.12)
		var mouth := tin.to_global(Vector3.UP*.1)
		tomato_paste_pour_mouths.append(mouth)
		tomato_paste_pour_pot_positions.append(pot.global_position)
		await visit(mouth+Vector3(-.32,.24,.42),pot.global_position+Vector3.UP*.13,48.)
		await stream_between(mouth,water.global_position,Color("#ae2815"),.28,.009)
		(water.mesh.material as StandardMaterial3D).albedo_color = Color("#c75117")
		await slide(tin,"rotation:z",0.,.22)
	await return_item("TomatoPaste")

func wrap_pots() -> void:
	var roll := prop("FoilRoll")
	var units := pots()
	for i in POT_COUNT:
		var pot: Node3D = units[i]
		var lid: Node3D = pot_lids[i]
		await move_food(lid,pot,Vector3.UP*(.132*POT_HEIGHT_SCALE))
		await move_item("FoilRoll",pot.global_position+Vector3.UP*.19,"کنار دیزی")
		var wrapper: Node3D = pot.get_node("FoilWrap")
		wrapper.show()
		foil_wraps.append(wrapper)
		await slide(roll,"rotation:z",TAU,.28)
	await return_item("FoilRoll")

func bake_pots() -> void:
	var prep := get_parent().get_node("PrepareKitchen")
	assert(FileAccess.file_exists(BREAD_STATION_SCRIPT), "The bread oven station script was not downloaded")
	var station: Node = prep.get("bakery")
	assert(station != null, "The bakery peel station is missing")
	var stone := station.get("stone") as Node3D
	var loading_peel := station.get("loading_peel") as Node3D
	var unloading_peel := station.get("unloading_peel") as Node3D
	assert(stone != null and loading_peel != null and unloading_peel != null, "The bread oven and both bread peels are required")
	var destinations: Array[Node3D] = []
	var positions: Array[Vector3] = []
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		pot_work_positions.append(pot.global_position)
		destinations.append(stone)
		positions.append(OVEN_SLOTS[i])
	await move_pots_with_peel(loading_peel,"Bread paddle",destinations,positions)
	baked_on_bread_stone = true
	await time_card(stone.global_position+Vector3.UP*.52,"پخت آرام در تنور نانوایی")
	destinations.clear()
	positions.clear()
	for i in POT_COUNT:
		destinations.append(self)
		positions.append(to_local(pot_work_positions[i]))
	await move_pots_with_peel(unloading_peel,"Turning blade",destinations,positions)
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		(water_material(i)).albedo_color = Color("#c75117")
		for part in pot_meat[i].find_children("*","MeshInstance3D",true,false):
			part.material_override = glaze("834125",.46)

func move_peel_blade(peel: Node3D, blade_center: Vector3, target: Vector3, duration: float) -> void:
	await slide(peel,"global_position",target-peel.global_basis*blade_center,duration)

func move_pots_with_peel(peel: Node3D, blade_name: String, destinations: Array[Node3D], positions: Array[Vector3], track_camera := true) -> void:
	assert(destinations.size()==POT_COUNT and positions.size()==POT_COUNT)
	var blade := peel.find_child(blade_name,true,false) as MeshInstance3D
	var handle := peel.find_child("Beech handle*",true,false) as MeshInstance3D
	assert(blade != null and handle != null, "The selected bread peel is missing its blade or handle")
	var rack_pose := peel.global_transform
	var blade_center := peel.to_local(blade.to_global(blade.get_aabb().get_center()))
	var handle_center := handle.to_global(handle.get_aabb().get_center())
	if track_camera:
		tracked_peel = peel
		tracked_peel_grip = peel.to_local(handle_center)*.16
		var handle_focus := peel.to_global(tracked_peel_grip)
		peel_camera_handle_focuses.append(handle_focus)
		await visit(handle_focus+PEEL_CAMERA_OFFSET,handle_focus,PEEL_CAMERA_FOV)
		peel_camera_following = true
	else:
		await visit(handle_center+Vector3(.42,.58,-.65),handle_center,55.)
	await slide(peel,"global_position",Vector3(rack_pose.origin.x,.28,4.22),.55)
	await slide(peel,"global_rotation",Vector3(PI/2,0,0),.42)
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		var source := pot.global_position
		if not track_camera:
			await visit(source+Vector3(-.42,.62,.52),source+Vector3.UP*.07,52.)
		await move_peel_blade(peel,blade_center,Vector3(source.x,1.28,4.22),.36)
		await move_peel_blade(peel,blade_center,Vector3(source.x,1.28,source.z),.32)
		await move_peel_blade(peel,blade_center,source,.3)
		pot.reparent(peel,true)
		await slide(pot,"global_position",source+Vector3.UP*.025,.22)
		var destination := destinations[i]
		var target := destination.to_global(positions[i])
		await move_peel_blade(peel,blade_center,Vector3(target.x,1.28,4.22),.38)
		await move_peel_blade(peel,blade_center,Vector3(target.x,1.28,target.z),.32)
		await move_peel_blade(peel,blade_center,target-Vector3.UP*.025,.32)
		await slide(pot,"global_position",target,.25)
		pot.reparent(destination,true)
		pot.global_rotation = Vector3.ZERO
		peel_transfers += 1
		if not track_camera:
			await visit(target+Vector3(-.34,.48,.38),target,50.)
	await move_peel_blade(peel,blade_center,Vector3(peel.global_position.x,1.28,4.22),.38)
	await slide(peel,"global_transform",rack_pose,.62)
	if track_camera:
		peel_camera_following = false
		tracked_peel = null

func unwrap_pots() -> void:
	for i in POT_COUNT:
		var wrapper: Node3D = pots()[i].get_node("FoilWrap")
		wrapper.hide()

func water_material(index: int) -> StandardMaterial3D:
	return pot_waters[index].mesh.material as StandardMaterial3D

func arrange_shared(unit: Dictionary, tray_index: int, position: Vector3) -> void:
	var tray: Node3D = groups.ServingTray[tray_index].node
	await transfer(unit,tray.to_global(position),"سینی",tray)

func set_dizi_table() -> void:
	for i in POT_COUNT:
		await arrange_shared(groups.DiziPot[i],i,Vector3(-.14,.012,.05))
		await arrange_shared(groups.Masher[i],i,Vector3(0,.012,0))
	for i in POT_COUNT:
		await arrange_shared(groups.BrothBowl[i],0,Vector3(.135,.012+.036*i,0))
		await arrange_shared(groups.MashPlate[i],1,Vector3(.135,.012+.019*i,-.058))

func garnish_table() -> void:
	await add_onions(true)
	await arrange_shared(groups.OnionPlate[0],3,Vector3(.136,.012,0))

func serve_pickles() -> void:
	await close_up(jar_cap.global_position)
	await slide(jar_cap,"rotation:y",PI,.35)
	await slide(jar_cap,"position",Vector3(0,.21,0),.2)
	await move_food(jar_cap,self,Vector3(19.48,.913,.27))
	for i in POT_COUNT:
		var dish: Node3D = groups.PickleDish[i].node
		await move_food(garlic.pop_back(),dish,Vector3.UP*.037)
		await arrange_shared(groups.PickleDish[i],i,Vector3(-.14,.012,-.096))

func serve_bread() -> void:
	for unit in groups.Bread:
		for label in unit.node.find_children("*","Label3D",true,false):
			label.hide()
		unit.node.scale = Vector3(.47,1,.53)
		await arrange_shared(unit,2,Vector3(.103,.012+.027*groups.Bread.find(unit),0))
	await arrange_shared(groups.Ladle[0],2,Vector3(.196,.018,.102))
	# The handle rises 117 mm over its 214 mm run in the imported model.
	var spoon := prop("Ladle")
	spoon.scale = Vector3.ONE*.82
	await slide(spoon,"rotation:x",-atan2(.117,.214),.3)

func serve_yogurts() -> void:
	for i in POT_COUNT:
		await arrange_shared(groups.Yogurt[i],i,Vector3(-.01,.012,.105))

func place_drink(glass: Node3D, index: int) -> void:
	# Leave each finished glass at the dispenser until all four are full.
	await slide(glass,"position",Vector3(-.32+.086*index,0,.03),.36)

func fill_doogh() -> void:
	await super.fill_doogh()
	var carrier := Props.group(self,station.global_position+Vector3(-.19,0,.03))
	for glass in glasses: glass.reparent(carrier)
	var landing := Vector3(19.53,.905,1.31)
	await slide(carrier,"global_position",carrier.global_position+Vector3.UP*.2,.36)
	var offset := Vector3(-.6,.72,.7)
	await visit(carrier.global_position+offset,carrier.global_position,55.)
	var carry := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	carry.tween_property(carrier,"global_position",landing+Vector3.UP*.2,2.1)
	carry.tween_property(camera,"global_position",landing+Vector3.UP*.2+offset,2.1)
	await carry.finished
	await slide(carrier,"global_position",landing,.36)
	for i in POT_COUNT:
		await move_food(glasses[i],groups.ServingTray[i].node,Vector3(0,.012,-.105))
	carrier.queue_free()

const HERB_SHELF := 1.451

func prepare_rack(cart: Node3D) -> void:
	# Extend the uprights once, then keep the four original tray heights.
	var levels := rack.duplicate()
	rack = [HERB_SHELF,levels[0],levels[1],levels[3]]
	super.prepare_rack(cart)
	rack = levels
	var shelf := cart.find_child("Walnut shelf_001",true,false) as MeshInstance3D
	var extra := shelf.duplicate() as Node3D
	shelf.get_parent().add_child(extra)
	extra.global_position.y -= HERB_SHELF-rack[2]
	inserted.append(extra)

func trays(loading: bool) -> void:
	await super.trays(loading)
	if loading:
		var cart: Node3D = service.cart
		await transfer(picked.Sabzi,cart.to_global(Vector3.UP*HERB_SHELF),"طبقهٔ بالای چرخ",cart)

func deliver_dizi_table() -> void:
	await super.cook("deliver_table")
	var table: Node3D = service.tables[4]
	await transfer(groups.OnionPlate[0],table.to_global(Vector3(-.2,.77,0)),"وسط میز مهمان",table)
	await transfer(groups.Ladle[0],table.to_global(Vector3(-.58,.77,.1)),"کنار سینی‌ها",table)
	for i in POT_COUNT:
		await move_food(groups.Bread[i].node,table,Vector3(.59,.77+.027*i,0))
	# Unstack from the top after the trays have reached the table.
	for i in range(3,-1,-1):
		await arrange_shared(groups.BrothBowl[i],i,Vector3(.136,.012,-.086))
		await arrange_shared(groups.MashPlate[i],i,Vector3(.136,.012,.066))
	await table_view()

func return_item(kind: String) -> void:
	if kind != "Ladle":
		await super.return_item(kind)

func serve_broth() -> void:
	var cart: Node3D = service.cart
	for i in POT_COUNT:
		var lid: Node3D = pot_lids[i]
		var rest := Vector3((i%2-.5)*.19,HERB_SHELF,(floori(i/2.)-.5)*.19)
		await move_food(lid,cart,rest,Vector3.ONE)
	var spoon := prop("Ladle")
	await slide(spoon,"rotation:x",0.,.2)
	spoon.scale = Vector3.ONE
	for i in POT_COUNT:
		await ladle_broth(groups.BrothBowl[i].node,pots()[i],pot_waters[i])
	await move_item("Ladle",cart.to_global(Vector3(0,rack[0],.115)),"چرخ",cart)

func table_view() -> void:
	var table: Node3D = service.tables[4]
	await visit(table.to_global(Vector3(0,2.24,.75)),table.to_global(Vector3.UP*.84),52.)

func interaction_point() -> Vector3:
	if steps[step].Action in ["soup","debone","mash","portion"]:
		return service.tables[4].to_global(Vector3.UP*.74)
	return super.interaction_point()

func discard_bones() -> void:
	await table_view()
	for i in bones.size():
		var bone: Node3D = bones[i]
		await slide(bone,"global_position",bone.global_position+Vector3.UP*.13,.26)
		bone.hide()
	for i in POT_COUNT:
		var potato: Node3D = potatoes[i]
		var pot: Node3D = pots()[i]
		potato.hide()
		var peeled := oval(pot,POTATO_CENTER,Vector3(.024,.042,.024),glaze("f0d28a",.48))
		peeled.name = "PeeledPotato%d" % i
		peeled_potatoes.append(peeled)
		pot_contents[i].append(peeled)
		for strip_index in 6:
			var angle := strip_index*TAU/6.
			var strip := oval(pot,Vector3(.031*cos(angle),.06,.031*sin(angle)),Vector3(.012,.004,.021),glaze("9b6637",.7))
			strip.name = "PotatoPeel%d_%d" % [i,strip_index]
			strip.rotation.y = angle
			potato_peels.append(strip)
			await slide(strip,"position:y",.158,.18)
			strip.hide()

func mash_servings() -> void:
	await table_view()
	pot_mashes.clear()
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		var masher: Node3D = groups.Masher[i].node
		var origin := masher.global_position
		var mash := Node3D.new()
		mash.name = "MashedDizi%d" % i
		pot.add_child(mash)
		mash.position = Vector3.UP*.045
		mash.scale = Vector3.ONE*.01
		var brown := glaze("994522",.68,0,Vector2(3,3))
		var amber := glaze("c77135",.56)
		var fibers := glaze("74351f",.62)
		oval(mash,Vector3.UP*.014,Vector3(.045,.018,.039),brown)
		for piece in 64:
			var angle := piece*2.4+i
			var fraction := sqrt((piece+.5)/64.)
			var radius := (.041+.005*sin(3*angle)+.003*cos(5*angle))*fraction
			var at := Vector3(cos(angle)*radius,.035-.019*fraction*fraction,sin(angle)*radius*.89)
			var chunk := oval(mash,at,Vector3(.011,.006+.003*sin(angle),.008),amber if piece%7==0 else brown)
			chunk.rotation.y = angle
			if piece%3==0:
				var fiber := oval(mash,at+Vector3.UP*.006,Vector3(.009,.0015,.0018),fibers)
				fiber.rotation.y = angle*.7
		for strike in 5:
			var offset := Vector3.RIGHT.rotated(Vector3.UP,strike*TAU/5.)*.009
			await slide(masher,"global_position",pot.global_position+offset+Vector3.UP*.2,.13)
			await slide(masher,"global_position",pot.global_position+offset+Vector3.UP*(.098-.011*strike),.10)
			sound("cut")
		for ingredient in pot_contents[i]:
			if is_instance_valid(ingredient): ingredient.hide()
		pot_waters[i].hide()
		await slide(mash,"scale",Vector3.ONE,.35)
		await slide(masher,"global_position",origin,.18)
		pot_mashes.append(mash)

func plate_servings() -> void:
	for i in POT_COUNT:
		var plate: Node3D = groups.MashPlate[i].node
		var serving := pot_mashes[i]
		serving.name = "MeatPortion%d" % i
		await move_food(serving,plate,Vector3.UP*.012,Vector3(1.23,1.12,1.22))
