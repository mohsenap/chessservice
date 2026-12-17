extends "user://foodscene/bake_bread/BakeBread.gd"

var pizza: Node3D
var board: Node3D
var slices: Array[Node3D] = []
var loose_toppings: Array[Node3D] = []
var carton: Dictionary
var packets: Array[Dictionary] = []
var bottles: Array[Node3D] = []
var sauce_stock: Array[Dictionary] = []
var tracking_pizza := false
var dispensing := false
var meat_kind := ""
var voice_folder := "Margherita"
const SAUCE_COLORS := [Color("#ac251b"),Color("#e58a4c"),Color("#e6bc34")]

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	meat_kind = food.get("Meat","")
	voice_folder = food.get("VoiceFolder","Margherita")
	for unit in stockroom.items.values():
		if unit.kind == "Mozzarella":
			fill_mozzarella_bowl(unit.node)
	super.start(food,chef,stockroom)
	for kind in ["Ketchup","French","Mustard"]:
		var entry := inventory.take(kind+"Bottle")
		sauce_stock.append(entry)
		bottles.append(entry.node)

var basil: Array[Node3D] = []
var topping_positions := {}

func _ready() -> void:
	pizza = ModelLibrary.instantiate_model("Margherita")
	bench.add_child(pizza)
	pizza.position = Station.ROLLING_SPOT
	board = pizza.find_child("Board",true,false)
	board.reparent(bench)
	board.position = Vector3(.56,.007,.16)
	for part: Node3D in pizza.find_children("*","MeshInstance3D",true,false):
		part.hide()

func staging_slot(slot: int) -> Vector3:
	return bench.to_global(Vector3(-1.65+.31*slot,0,.68))

func staging_approach() -> Vector3:
	return bench.to_global(Vector3(-1.95,.72,-1.65))

func voice_for(cue: String) -> AudioStream:
	if cue == "load_sauces": return null
	if cue == "PizzaRocker": cue = "TableKnife"
	if cue == "KetchupBottle": cue = "PizzaSauce"
	var folder := "VegetablePizza" if cue == "serve" and not meat_kind.is_empty() else voice_folder
	var path := ModelLibrary.voice_path(folder,cue)
	if FileAccess.file_exists(path): return ModelLibrary.voice(path)
	return ModelLibrary.voice("user://foodscene/margherita/sound/%s.wav" % cue)

func announce_open(cue: String) -> void:
	narrate(voice_for(cue))

func interaction_point() -> Vector3:
	match steps[step].Action:
		"load_sauces": return bottles[1].global_position
		"bake": return bench.loading_peel.global_position+Vector3.UP*.85
		"serve": return bench.unloading_peel.global_position+Vector3.UP*.85
		"slice","pack","cut_meat": return board.global_position
		"dispatch","open_table": return carton.node.global_position
		"get_box": return box_for_pickup().global_position
	return bench.to_global(Station.ROLLING_SPOT)

func fill_mozzarella_bowl(bowl: Node3D) -> void:
	var originals := bowl.find_children("Portion*", "Node3D", true, false)
	if originals.is_empty() or originals.size() >= 72:
		return
	var index := 0
	var counts := [16, 16, 16, 13, 8, 3]
	for layer in counts.size():
		var count: int = counts[layer]
		for slot in count:
			var piece := originals[index % originals.size()] as Node3D
			if index >= originals.size():
				piece = piece.duplicate() as Node3D
				piece.name = "PortionExtra%d" % index
				bowl.add_child(piece)
			var angle := index * 2.39996
			var radius := .0165 * sqrt(slot + .5)
			piece.position = Vector3(radius * cos(angle), .043 + layer * .011, radius * sin(angle))
			piece.rotation.y = angle
			if index < 32:
				piece.scale = Vector3(.9,.85,.7)
			else:
				piece.scale = Vector3.ONE
			index += 1
	for tag in bowl.find_children("*","Label3D",true,false):
		tag.position.y = .126

func spread_bowl(kind: String, phase: float, height: float) -> void:
	var entry: Dictionary = picked[kind]
	var bowl: Node3D = entry.node
	var rest := bowl.global_position
	await transfer(entry,bench.to_global(Vector3(.29,0,.12)),"میز پیتزا",bench)
	await frame_work(pizza.global_position)
	await scatter_portions(bowl,phase,height)
	await transfer(entry,rest,"میز کار")

func scatter_portions(bowl: Node3D, phase: float, height: float) -> void:
	var portions := bowl.find_children("Portion*","Node3D",true,false)
	if bowl == picked.get("Mozzarella", {}).get("node") and not meat_kind.is_empty():
		# Take the upper pieces first, leaving the bottom layers for the meat.
		portions.reverse()
		if portions.size() > 40:
			portions.resize(40)
	var flight := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i in portions.size():
		var piece := portions[i] as Node3D
		piece.reparent(pizza)
		loose_toppings.append(piece)
		var radius := .124*sqrt((i+.5)/portions.size())
		var angle := phase+i*2.39996
		var target := Vector3(radius*cos(angle),height,radius*sin(angle))
		var delay := .028*i
		flight.tween_property(piece,"position",target+Vector3.UP*.055,.23).set_delay(delay)
		flight.tween_property(piece,"position",target,.19).from(target+Vector3.UP*.055).set_delay(delay+.23)
	await flight.finished


func add_toppings(parts: Array[Node3D]) -> void:
	for part in parts:
		part.reparent(pizza)
		var target: Vector3 = topping_positions[part]
		await slide(part,"position",target+Vector3.UP*.075,.18)
		await slide(part,"position",target,.13)

func cook(action_id: String) -> void:
	var spot := bench.to_global(Station.ROLLING_SPOT)
	var stone_point := bench.stone.global_position+Vector3.UP*.006
	var mouth := mouth_for(stone_point)
	match action_id:
		"shape":
			await frame_work(spot)
			var ball := bench.rounds.back() as Node3D
			await slide(ball,"global_position",spot+Vector3.UP*.04,.45)
			for i in 4:
				await slide(bench.pin,"global_position",spot+Vector3(0,.077-i*.007,.08 if i%2 else -.08),.32)
				await slide(ball,"scale",Vector3(.077+.025*i,.033-.007*i,.077+.025*i),.18)
			ball.hide()
			pizza.find_child("Base",true,false).show()
			pizza.find_child("Rim",true,false).show()
			await slide(bench.pin,"position",Station.PIN_REST,.35)
		"sauce":
			await frame_work(spot)
			var sauce_bottle: Dictionary = picked.KetchupBottle
			await transfer(sauce_bottle,spot+Vector3(.09,.30,0),"میز پیتزا",bench)
			await slide(sauce_bottle.node,"rotation:z",PI,.3)
			var sauce := pizza.find_child("Sauce",true,false) as Node3D
			var full := sauce.scale
			sauce.scale *= Vector3(.05,1,.05)
			sauce.show()
			var spread := create_tween()
			spread.tween_interval(.3)
			spread.tween_property(sauce,"scale",full,.78)
			await pour_ingredient("KetchupBottle",sauce_bottle.node.to_global(Vector3.UP*.212),spot+Vector3.UP*.014,1.1)
			await slide(sauce_bottle.node,"rotation:z",0.,.25)
			await transfer(sauce_bottle,sauce_bottle.desk,"میز پیتزا",bench)
		"cheese":
			await frame_work(spot)
			if picked.has("Mozzarella"):
				await spread_bowl("Mozzarella",0.,.025)
			else:
				await spread_bowl("ShreddedMozzarella",0.,.024)
				await spread_bowl("Gouda",.6,.027)
		"cut_meat":
			await slice_meat()
		"add_meat":
			if meat_kind == "RoastBeef":
				await spread_bowl(meat_kind,.7,.033)
			else:
				await frame_work((board.global_position+pizza.global_position)*.5)
				await scatter_portions(picked[meat_kind].node,.7,.033)
			await spread_bowl("Mozzarella",1.9,.041)
		"vegetables":
			await spread_bowl("Mushrooms",.7,.032)
			await spread_bowl("Olives",2.4,.034)
			await spread_bowl("Corn",1.3,.032)
		"bake":
			await collect_peel(bench.loading_peel,"Bread paddle")
			var pickup := pizza.global_position
			await frame_work(pickup)
			await cross_aisle(pickup+Vector3(0,0,-.28))
			await move_blade(pickup,.48)
			pizza.reparent(tool)
			await slide(pizza,"global_position",tool.to_global(blade_center)+Vector3.UP*.01,.25)
			await move_blade(pickup+Vector3.UP*.22,.35)
			await show_oven(stone_point)
			await cross_aisle(mouth)
			await move_blade(stone_point,.95)
			pizza.reparent(bench.stone)
			await move_blade(mouth,.75)
			await slide(pizza,"global_position",stone_point,.15)
			for fleck in pizza.find_children("Toast*","MeshInstance3D",true,false):
				fleck.show()
				await get_tree().create_timer(.025).timeout
			tracking_pizza = false
			await rack_peel()
		"serve":
			await collect_peel(bench.unloading_peel,"Turning blade")
			await show_oven(stone_point)
			await cross_aisle(mouth)
			await move_blade(pizza.global_position,.85)
			pizza.reparent(tool)
			await slide(pizza,"global_position",tool.to_global(blade_center)+Vector3.UP*.01,.2)
			await move_blade(mouth,.95)
			var landing := board.global_position+Vector3.UP*.008
			await cross_aisle(landing)
			tracking_pizza = false
			await frame_work(landing)
			pizza.reparent(bench)
			await move_blade(landing+Vector3(0,0,-.32),.42)
			await slide(pizza,"global_position",landing,.2)
			await rack_peel()
			if materials.has("Basil"):
				var herb_bowl: Node3D = picked.Basil.node
				for leaf: Node3D in herb_bowl.find_children("Leaf*","MeshInstance3D",true,false):
					var angle := basil.size()*TAU/6.
					basil.append(leaf)
					topping_positions[leaf] = Vector3(.062*cos(angle),.031,.062*sin(angle))
				await add_toppings(basil)
				loose_toppings.append_array(basil)
		"slice":
			await cut_slices()
		"get_box":
			await fetch_box()
		"pack":
			await pack_slices()
		"load_sauces":
			await load_sauce_bottles()
		"dispatch":
			await deliver_pizza()
		"open_table":
			var center: Vector3 = carton.node.global_position
			await visit(center+Vector3(.07,.87,.66),center+Vector3(0,.02,-.10),48.)
			await slide(carton.node.find_child("Lid",true,false),"rotation:x",-PI,.85)
			game_audio.effect("open")

func _unhandled_input(event: InputEvent) -> void:
	if steps.is_empty() or step != steps.size() or dispensing or get_parent().movement_blocked(): return
	var pointer: Vector2
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pointer = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pointer = event.position
	else:
		return
	for i in bottles.size():
		var base := bottles[i].global_position
		if not camera.is_position_in_frustum(base) or camera.global_position.distance_to(base)>1.8: continue
		var bottom := camera.unproject_position(base)
		var top := camera.unproject_position(base+Vector3.UP*.21)
		var radius := bottom.distance_to(camera.unproject_position(base+camera.global_basis.x*.038))
		if pointer.distance_to(Geometry2D.get_closest_point_to_segment(pointer,bottom,top)) <= maxf(8.,radius):
			get_viewport().set_input_as_handled()
			squeeze_sauce(i)
			return

func squeeze_sauce(i: int) -> void:
	dispensing = true
	var bottle := bottles[i]
	var rest := bottle.global_transform
	var box: Node3D = carton.node
	var target := box.to_global(Vector3(-.05+i*.05,.039,.075))
	var pose := Basis(Vector3.BACK,deg_to_rad(154.))
	await slide(bottle,"global_transform",Transform3D(pose,target+Vector3.UP*.013-pose*Vector3.UP*.212),.45)
	await slide(bottle,"scale",Vector3(.85,1.,.85),.18)
	var sauce := StandardMaterial3D.new()
	sauce.albedo_color = SAUCE_COLORS[i]
	sauce.roughness = .24
	for j in 9:
		var bead := SphereMesh.new()
		bead.radius = .005
		bead.height = .008
		var point := target+Vector3(.004*sin(float(j)),0,-j*.005)
		var drop := MeshInstance3D.new()
		drop.mesh = bead
		drop.material_override = sauce
		box.add_child(drop)
		drop.global_position = bottle.to_global(Vector3.UP*.212)
		await slide(drop,"global_position",point,.045)
		bottle.global_position.z -= .005
	await slide(bottle,"scale",Vector3.ONE,.15)
	await slide(bottle,"global_transform",rest,.45)
	dispensing = false

func collect_peel(peel: Node3D, blade_name: String) -> void:
	var focus := peel.global_position+Vector3.UP*.85
	await visit(focus+Vector3(-.2,.22,-1.62),focus,59.)
	await pick_up_peel(peel,blade_name)

func show_oven(stone_point: Vector3) -> void:
	var view := oven_view(stone_point)
	await visit(view.origin,view.origin-view.basis.z,43.)
	tracking_pizza = true

func oven_view(stone: Vector3) -> Transform3D:
	var food := pizza.global_position+Vector3.UP*.025
	var near_stone := 1.-smoothstep(.20,1.20,food.distance_to(stone))
	var eye := food+Vector3(.14,lerpf(.54,.24,near_stone),-.74)
	var target := food+Vector3(0,.012,.048*near_stone)
	return Transform3D(Basis.IDENTITY,eye).looking_at(target,Vector3.UP)

func move_blade(point: Vector3, seconds: float) -> void:
	if not tracking_pizza:
		await super.move_blade(point,seconds)
		return
	var initial := tool.global_position
	var destination := point-tool.global_basis*blade_center
	var motion := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	motion.tween_method(func(t: float):
		tool.global_position = initial.lerp(destination,t)
		camera.global_transform = oven_view(bench.stone.global_position)
	,0.,1.,seconds)
	await motion.finished

func _process(delta: float) -> void:
	super._process(delta)
	if tracking_pizza:
		camera.global_transform = oven_view(bench.stone.global_position)


func load_sauce_bottles() -> void:
	var stock: Dictionary = sauce_stock[1]
	var door: Node3D = stock.opener
	var front := door.get_parent_node_3d().global_basis.z.normalized()
	var center := bottles[1].global_position
	await visit(center+front*.85+Vector3.UP*.10,center,52.)
	game_audio.effect("open")
	await slide(door,"rotation:y",-1.48,.3)
	await slide(stock.second_door,"rotation:y",1.48,.3)
	for i in sauce_stock.size():
		var bottle := bottles[i]
		await slide(bottle,"global_position",bottle.global_position+front*.45,.45)
		var slot := Vector3(.28,.841,(i-1)*.085)
		await transfer(sauce_stock[i],service.cart.to_global(slot),"چرخ سرو",service.cart)
	await slide(stock.second_door,"rotation:y",0.,.3)
	await slide(door,"rotation:y",0.,.3)

func deliver_pizza() -> void:
	var cart: Node3D = service.cart
	var table: Node3D = service.tables[2]
	for child in table.get_children():
		if child.is_in_group("dining_place_settings"): child.hide()
	var dock := bench.global_position + Vector3(0,0,-1.55)
	dock.y = 0
	await service.drive(Vector3(15,0,dock.z),camera)
	await service.drive(dock,camera)
	await transfer(carton,cart.to_global(Vector3(0,.841,0)),"چرخ سرو",cart)
	await service.drive(Vector3(15,0,dock.z),camera)
	await service.drive(Vector3(11,0,0),camera)
	await service.drive(service.doorway+Vector3(1.7,0,0),camera)
	while service.aperture < .99:
		await get_tree().process_frame
	await service.drive(service.doorway-Vector3(2.4,0,0),camera)
	var parking := table.global_position+Vector3(float(table.get_meta("radius"))+.8,0,0)
	await service.drive(Vector3(parking.x,parking.y,service.doorway.z),camera)
	await service.drive(parking,camera)
	table.get_node("TissueBox").position.x = -.32
	table.get_node("TableSalt").position.x = .30
	await transfer(carton,table.to_global(Vector3(0,.761,.035)),"میز مهمان",table)
	await slide(carton.node,"rotation:y",0.,.3)
	for i in packets.size():
		var packet := packets[i]
		inventory.move(packet,table,"میز مهمان")
		await slide(packet.node,"position",Vector3((i%3-1)*.062,.762,.285+.083*floori(i/3.)),.24)
	for i in bottles.size():
		var bottle := bottles[i]
		inventory.move(sauce_stock[i],table,"میز مهمان")
		await slide(bottle,"position",Vector3(.30,.761,-.16+i*.092),.38)
		await slide(bottle,"rotation",Vector3.ZERO,.18)

func slice_meat() -> void:
	var entry: Dictionary = picked[meat_kind]
	var meat: Node3D = entry.node
	var knife: Node3D = picked.TableKnife.node
	var rest := knife.global_transform
	await transfer(entry,board.global_position+Vector3.UP*.008,"تختهٔ برش",bench)
	for tag in meat.find_children("*","Label3D",true,false): tag.hide()
	var portions := meat.find_children("Portion*","Node3D",true,false)
	portions.sort_custom(func(a,b): return a.position.x > b.position.x)
	var radius := .031 if meat_kind == "Mortadella" else .018
	await transfer(picked.TableKnife,meat.global_position+Vector3.UP*.14,"تختهٔ برش",bench)
	await frame_work(meat.global_position)
	knife.global_rotation = Vector3(0,0,-PI/2)
	var edge: Vector3 = knife.get_meta("cutting_edge")
	for i in portions.size():
		var piece := portions[i] as Node3D
		var cut := piece.global_position-Vector3.UP*radius
		var bottom := cut-knife.global_basis*edge
		await slide(knife,"global_position",bottom+Vector3.UP*(2.*radius+.024),.16)
		await slide(knife,"global_position",bottom,.17)
		await slide(knife,"global_position",bottom+Vector3.UP*(2.*radius+.024),.12)
		var spot := Vector3((i%4-1.5)*.064,.006,(-1. if i<8 else 1.)*(.06+.05*(floori(i/4.)%2)))
		if meat_kind == "Sausage":
			var side := -1.0 if i < 12 else 1.0
			spot = Vector3((i % 6 - 2.5) * .042, .006, .022 + side * (.063 + .041 * (floori(i / 6.0) % 2)))
		var lay := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		lay.tween_property(piece,"position",spot,.18)
		lay.tween_property(piece,"rotation:z",PI/2,.18)
		await lay.finished
	await transfer(picked.TableKnife,rest.origin,"میز کار")
	knife.global_transform = rest

func cut_slices() -> void:
	var rocker: Dictionary = picked.PizzaRocker
	var knife: Node3D = rocker.node
	var origin := pizza.global_position
	var rest := knife.global_transform
	await transfer(rocker,origin+Vector3.UP*.16,"تختهٔ پیتزا",bench)
	await frame_work(origin)
	for i in 3:
		var angle := i*PI/3.
		knife.global_rotation = Vector3(0,angle,-.40)
		await slide(knife,"global_position",origin+Vector3.UP*.028,.28)
		await slide(knife,"global_rotation",Vector3(0,angle,.40),.52)
		await slide(knife,"global_position",origin+Vector3.UP*.14,.22)
	var cut := ModelLibrary.instantiate_model("Pizza/CutCrust")
	pizza.add_child(cut)
	for i in 6:
		slices.append(cut.find_child("Slice%d" % i,true,false))
	for topping in loose_toppings:
		var angle := fposmod(atan2(-topping.position.z,topping.position.x),TAU)
		topping.reparent(slices[mini(5,floori(angle*6./TAU))])
	for part in pizza.find_children("*","MeshInstance3D",true,false):
		if not cut.is_ancestor_of(part): part.hide()
	var separate := create_tween().set_parallel()
	for i in 6:
		var angle := (i+.5)*PI/3.
		separate.tween_property(slices[i],"position",Vector3(cos(angle),0,-sin(angle))*.009,.35)
	await separate.finished
	await transfer(rocker,rest.origin,"میز کار")
	knife.global_transform = rest

func box_for_pickup() -> Node3D:
	if carton.is_empty():
		carton = inventory.take("PizzaBox")
	return carton.node

func fetch_box() -> void:
	var box := box_for_pickup()
	var door: Node3D = carton.opener
	var focus := box.global_position
	var front := door.get_parent_node_3d().global_basis.z.normalized()
	var stack_center := focus-Vector3.UP*.06
	await visit(stack_center+front*1.14+Vector3.UP*.04,stack_center,56.)
	game_audio.effect("open")
	await slide(door,"rotation:y",-1.48,.3)
	await slide(carton.second_door,"rotation:y",1.48,.3)
	await visit(stack_center+front*.86+Vector3.UP*.04,stack_center,48.)
	await get_tree().create_timer(.4).timeout
	for kind in ["KetchupPacket","MayoPacket","FrenchPacket"]:
		for packet in inventory.take_units(kind,2):
			var i := packets.size()
			packets.append(packet)
			inventory.move(packet,box,"روی جعبه")
			await slide(packet.node,"position",packet_spot(i),.20)
	await slide(box,"global_position",focus+front*.58+Vector3.UP*.01,.48)
	await slide(door,"rotation:y",0.,.3)
	await slide(carton.second_door,"rotation:y",0.,.3)
	await transfer(carton,bench.to_global(Station.ROLLING_SPOT),"میز پیتزا",bench)
	await frame_work(box.global_position)
	for i in packets.size():
		var packet := packets[i]
		inventory.move(packet,bench,"میز پیتزا")
		await slide(packet.node,"position",Vector3(-.44+.065*i,0,-.36),.16)
	await slide(box.find_child("Lid",true,false),"rotation:x",-1.75,.4)

func packet_spot(i: int) -> Vector3:
	return Vector3((i%3-1)*.062,.056,(floori(i/3.)-.5)*.084)

func pack_slices() -> void:
	var box: Node3D = carton.node
	await frame_work((box.global_position+board.global_position)*.5)
	for wedge in slices:
		var offset := wedge.position*.4
		wedge.reparent(box)
		await slide(wedge,"position",Vector3.UP*.09+offset,.28)
		await slide(wedge,"position",Vector3.UP*.005+offset,.18)
	await slide(box.find_child("Lid",true,false),"rotation:x",0.,.55)
	game_audio.effect("close")
	for i in packets.size():
		inventory.move(packets[i],box,"روی جعبه")
		await slide(packets[i].node,"position",packet_spot(i),.18)
	await frame_work(box.global_position)
