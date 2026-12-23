extends "user://foodscene/makaroni/Makaroni.gd"

const COLD := "طبقهٔ پایین یخچال"
var fridge_shelf: Node3D
var fridge_door: Node3D
var grill_socket: Node3D
var chicken: Array[MeshInstance3D] = []
var skewers: Array[Node3D] = []
var skewer_slots: Array[Vector3] = []
var grain_pile: Node3D
var cover: MeshInstance3D
var marinade: MeshInstance3D
var grill_flames := Node3D.new()
var platters: Array[Dictionary] = []

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	for unit: Dictionary in stockroom.items.values():
		if unit.kind == "Chicken":
			fridge_shelf = unit.holder
			fridge_door = unit.opener
	grill_socket = get_parent().get_node("PrepareKitchen").find_child("GrillSurfaceSocket",true,false)
	super.start(food,chef,stockroom)

func speak_step() -> void:
	if step == steps.size():
		hint.text = "غذای چهار نفر آماده است. نوش جان!"
		hint.show()
		narrate(voice_for("finished"))
	elif steps[step].Action == "collect" and carrying:
		narrate(voice_for("deliver"))

func present_pickup(unit: Dictionary) -> void:
	narrate(voice_for(unit.kind))
	await narrator.finished

func staging_slot(slot: int) -> Vector3:
	var kind: String = batch[slot-count].kind
	match kind:
		"CuttingBoard": return Vector3(19.24,.905,-2.45)
		"ServingTray": return Vector3(19.94,.905,-2.45)
		"MarinadeBowl": return Vector3(20.57,.905,-2.45)
	return Vector3(20.36-floori(slot/9.)*.60,.905,-1.65+(slot%9)*.54)

func deliver() -> void:
	await super.deliver()
	for unit in batch:
		if unit.kind == "Platter": platters.append(unit)

func voice_for(cue: String) -> AudioStream:
	var path := "user://foodscene/joojeh_kabab/sound/"+cue+".mp3"
	return ModelLibrary.voice(path) if FileAccess.file_exists(path) else null

func interaction_point() -> Vector3:
	if steps[step].Action == "grill": return grill_socket.global_position
	return super.interaction_point()

func prop(kind: String) -> Node3D:
	return picked[kind].node

func close_up(point: Vector3) -> void:
	await visit(point+Vector3(-.25,.48,.28),point,46.)

func frame_chicken_transfer(other: Node3D, destination: Node3D = null, framing := 1.73) -> void:
	var tray := destination if destination != null else prop("ServingTray")
	var midpoint := (other.global_position+tray.global_position)*.5+Vector3.UP*.04
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var distance := maxf(.96,framing*viewport_size.y/viewport_size.x)
	await visit(midpoint+Vector3(0,.92,.39).normalized()*distance,midpoint,50.)

func cut(kind: String, cuts: int) -> void:
	var board := prop("CuttingBoard")
	var focus := board.to_global(Vector3.UP*.021)
	await move_item(kind,focus,"تختهٔ برش")
	var knife := prop("TableKnife")
	await move_item("TableKnife",focus+Vector3.UP*.13,"تختهٔ برش")
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.25)
	await close_up(focus)
	var edge: Vector3 = knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	var raw := Props.finish(Color("#f0e2d9"),0,Vector2(2,3))
	for i in cuts:
		var contact := focus+Vector3((float(i)/cuts-.5)*.11,.005,0)-edge
		await slide(knife,"global_position",contact+Vector3.UP*.095,.14)
		await slide(knife,"global_position",contact,.14)
		game_audio.effect("place")
		if kind == "Chicken":
			for j in 4:
				var pos := Vector3((i-2)*.037,.039,(j-1.5)*.040)
				var piece := Props.oval(board,pos,Vector3(.040,.034,.044),raw)
				piece.rotation.y = i+j*.72
				chicken.append(piece)
			prop(kind).scale *= .79
	if kind == "Onion":
		onion = Props.onion_crescents(board)
	prop(kind).hide()
	await slide(knife,"global_rotation",Vector3.ZERO,.2)
	await return_item("TableKnife")

func stream_between(top: Vector3, bottom: Vector3, tint: Color, seconds: float, radius := .004) -> void:
	var stream := surface_disc(self,to_local((top+bottom)*.5),radius,top.distance_to(bottom),tint)
	stream.global_basis = Basis(Quaternion(Vector3.UP,bottom.direction_to(top)))
	game_audio.effect("pour")
	await get_tree().create_timer(seconds).timeout
	stream.queue_free()

func add_to_bowl(kind: String, tint: Color, dry: bool, vessel := "MarinadeBowl") -> void:
	var bowl := prop(vessel)
	var jar := prop(kind)
	var cap := jar.find_child("Cap",true,false)
	if cap: cap.hide()
	var target := bowl.to_global(Vector3.UP*.046)
	var height := .29 if kind == "Oil" else (.16 if kind == "LemonJuice" else .09)
	var tilt := 1.95
	await move_item(kind,target+Vector3.UP*.12-(Vector3.UP*height).rotated(Vector3.BACK,tilt),"بالای کاسه")
	await slide(jar,"rotation:z",tilt,.25)
	await close_up(target)
	if dry:
		await pour_ingredient(kind,jar.to_global(Vector3.UP*height),target,.58,tint)
	else:
		await stream_between(jar.to_global(Vector3.UP*height),target,tint,.64,.008 if kind=="Yogurt" else .004)
	await slide(jar,"rotation:z",0.,.20)
	if cap: cap.show()
	await return_item(kind)

func chill(store: bool) -> void:
	var pos := fridge_shelf.global_position
	await visit(pos+Vector3(0,.18,.83),pos,49.)
	await slide(fridge_door,"rotation:y",-1.48,.38)
	if store:
		await move_item("MarinadeBowl",pos+Vector3.UP*.012,COLD,fridge_shelf)
	else:
		await return_item("MarinadeBowl")
	await slide(fridge_door,"rotation:y",0.,.38)

func rice(parent: Node3D) -> Node3D:
	var pile := Node3D.new()
	parent.add_child(pile)
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = Props.finish(Color("#faf2d9"))
	var grains := MultiMesh.new()
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.mesh = mesh
	grains.instance_count = 8400
	var dome := SphereMesh.new()
	dome.is_hemisphere = true
	dome.radius = .108
	dome.height = .046
	Props.part(pile,dome,Vector3.ZERO,mesh.material)
	var rng := RandomNumberGenerator.new()
	rng.seed = 427
	for i in grains.instance_count:
		var angle := rng.randf()*TAU
		var r := sqrt(rng.randf())*.108
		var height := .046*sqrt(maxf(0.,1.-r*r/(.108*.108)))
		var pos := Vector3(r*cos(angle),height+rng.randf_range(-.001,.0015),r*sin(angle))
		var basis := Basis(Vector3.UP,rng.randf()*PI).scaled_local(Vector3(.003,.003,.008))
		grains.set_instance_transform(i,Transform3D(basis,pos))
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = grains
	pile.add_child(visual)
	return pile

func cook(action_id: String) -> void:
	narrate(voice_for(action_id))
	match action_id:
		"cut":
			await cut("Chicken",5)
		"marinade":
			var bowl := prop("MarinadeBowl")
			# Move the cut meat off the board before preparing the onion.
			var board := prop("CuttingBoard")
			var tray := prop("ServingTray")
			await frame_chicken_transfer(board)
			for piece in chicken:
				await move_food(piece,tray,Vector3(piece.position.x,.029,piece.position.z),Vector3.ZERO,false)
			await wash_tools()
			await cut("Onion",4)
			await close_up(board.global_position)
			await move_food(onion,bowl,Vector3.UP*.025,Vector3.ONE)
			var cup := prop("RiceCup")
			await add_to_bowl("Saffron",Color("#b65619"),true,"RiceCup")
			var kettle := get_parent().get_node("PrepareKitchen/ElectricWaterBoiler") as Node3D
			var tap := kettle.find_child("Dispensing spout",true,false) as MeshInstance3D
			var bounds := tap.get_aabb()
			var spout := tap.to_global(Vector3(bounds.get_center().x,bounds.position.y,bounds.end.z))
			await move_item("RiceCup",spout-Vector3.UP*.13,"کنار کتری کافی‌شاپ")
			var cup_top := cup.to_global(Vector3.UP*.067)
			await close_up(cup_top)
			await stream_between(spout,cup_top,Color("#d3e2e5"),.42)
			var infusion := surface_disc(cup,Vector3.UP*.059,.034,.005,Color("#e4a927"))
			await time_card(cup_top+Vector3.UP*.06,"دم کشیدن زعفران")
			var center := bowl.to_global(Vector3.UP*.032)
			await move_item("RiceCup",center+Vector3(.09,.15,0),"بالای کاسه")
			await slide(cup,"rotation:z",1.94,.26)
			await stream_between(cup.to_global(Vector3.UP*.073),center,Color("#e4a927"),.65)
			infusion.queue_free()
			await slide(cup,"rotation:z",0.,.23)
			await return_item("RiceCup")
			marinade = surface_disc(bowl,Vector3.UP*.034,.074,.009,Color("#d69b24"))
			for ingredient in [["Yogurt","#f4efdf"],["LemonJuice","#dfd295"],["Oil",COOKING_OIL],["Salt","#eee9d9"],["BlackPepper","#514036"]]:
				await add_to_bowl(ingredient[0],Color(ingredient[1]),ingredient[0] in ["Salt","BlackPepper"])
			await stir_marinade()
			marinade.material_override = Props.finish(Color("#e8b44e"))
		"rest":
			var bowl := prop("MarinadeBowl")
			await frame_chicken_transfer(bowl)
			for i in chicken.size():
				var a := i*2.4
				var r := .066*sqrt((i+.5)/chicken.size())
				await move_food(chicken[i],bowl,Vector3(r*cos(a),.045+.025*(i%2),r*sin(a)),Vector3.ZERO,false)
				chicken[i].material_override = Props.finish(Color("#e7ad54"))
			await stir_marinade()
			cover = surface_disc(bowl,Vector3.UP*.109,.119,.004,Color("#bec9cc"))
			await chill(true)
			await time_card(fridge_shelf.global_position+Vector3(0,.24,.34),"استراحت در یخچال  •  ۲ ساعت")
		"measure":
			var pan := prop("SautePan")
			var cup := prop("RiceCup")
			var bag := prop("RiceBag")
			grain_pile = rice(pan)
			grain_pile.position.y = .024
			grain_pile.hide()
			for i in 3:
				await close_up(bag.global_position+Vector3.UP*.15)
				await slide(cup,"global_position",bag.global_position+Vector3(0,.19,.015),.30)
				await slide(cup,"rotation:x",-.68,.18)
				await slide(cup,"global_position",bag.global_position+Vector3.UP*.13,.22)
				await slide(cup,"rotation:x",0.,.20)
				var measure := surface_disc(cup,Vector3.UP*.067,.035,.005,Color("#eee5c8"))
				await slide(cup,"global_position",pan.global_position+Vector3(.07,.17,0),.38)
				await close_up(pan.global_position)
				await slide(cup,"rotation:z",1.9,.22)
				await pour_ingredient("RiceBag",cup.to_global(Vector3.UP*.068),pan.global_position+Vector3.UP*.04,.65,Color("#f4edd8"))
				measure.queue_free()
				grain_pile.show()
				grain_pile.scale = Vector3.ONE*(.64+i*.18)
				await slide(cup,"rotation:z",0.,.22)
			await return_item("RiceCup")
		"wash":
			var pan := prop("SautePan")
			await move_item("SautePan",SINK,"سینک")
			for i in 4:
				await close_up(SINK)
				await stream_between(SINK+Vector3.UP*.24,SINK+Vector3.UP*.045,Color("#b4d9e3"),.62)
				water = surface_disc(pan,Vector3.UP*.048,.105,.004,Color("#ddd9bf").lerp(Color("#9bc4ce"),i/3.))
				if i < 3:
					await slide(pan,"rotation:z",.57,.34)
					await stream_between(pan.to_global(Vector3(-.105,.056,0)),SINK+Vector3(-.17,-.09,0),Color("#d3d5c6"),.44)
					water.queue_free()
					await slide(pan,"rotation:z",0.,.30)
			await season("Salt",SINK+Vector3.UP*.08,2.)
			await return_item("SautePan")
			await time_card(pan.global_position+Vector3.UP*.15,"خیساندن برنج  •  ۳۰ دقیقه")
		"boil":
			var pan := prop("SautePan")
			await move_item("SautePan",SINK,"سینک")
			await slide(pan,"rotation:z",.65,.3)
			water.queue_free()
			await slide(pan,"rotation:z",0.,.3)
			await return_item("SautePan")
			await move_item("StockPot",SINK,"سینک")
			await stream_between(SINK+Vector3.UP*.25,SINK+Vector3.UP*.09,Color("#a4cdd5"),.85)
			var pot := prop("StockPot")
			water = surface_disc(pot,Vector3.UP*.119,.112,.005,Color("#b1cdd1"))
			await move_item("StockPot",BURNER,"اجاق")
			await season("Salt",BURNER+Vector3.UP*.12,2.)
			await flame(true)
			show_steam(pot,.14)
			await move_item("SautePan",BURNER+Vector3(.12,.24,0),"بالای قابلمه")
			await slide(pan,"rotation:z",1.1,.38)
			await pour_ingredient("RiceBag",pan.to_global(Vector3(-.126,.068,0)),water.global_position,.8,Color("#f3edda"))
			await move_food(grain_pile,pot,Vector3.UP*.102,Vector3.ONE)
			await slide(pan,"rotation:z",0.,.28)
			await return_item("SautePan")
			await time_card(BURNER+Vector3.UP*.19,"جوشیدن برنج  •  حدود ۷ دقیقه")
		"drain":
			var pot := prop("StockPot")
			steam.emitting = false
			await flame(false)
			await move_item("Colander",SINK,"سینک")
			await move_item("StockPot",SINK+Vector3(-.13,.23,0),"بالای آبکش")
			await slide(pot,"rotation:z",-1.3,.4)
			await stream_between(pot.global_position,SINK+Vector3.UP*.04,Color("#dccfb4"),.7)
			water.hide()
			await move_food(grain_pile,prop("Colander"),Vector3.UP*.098,Vector3(1.38,1.12,1.38))
			await slide(pot,"rotation:z",0.,.3)
			await move_item("StockPot",BURNER,"اجاق")
			await close_up(SINK)
			await stream_between(SINK+Vector3.UP*.25,SINK+Vector3.UP*.06,Color("#aed8e4"),.65)
		"tahdig":
			await cut("Potato",6)
			for i in 6:
				slices.append(surface_disc(prop("CuttingBoard"),Vector3(0,.022+i*.007,0),.037,.007,Color("#efdba3")))
			await season("Oil",BURNER+Vector3.UP*.10,-1.95)
			await close_up(BURNER+Vector3.UP*.08)
			for i in slices.size():
				var a := i*TAU/6
				await move_food(slices[i],prop("StockPot"),Vector3(.071*cos(a),.022,.071*sin(a)),Vector3.ZERO,false)
			var middle := surface_disc(prop("StockPot"),Vector3.UP*.022,.035,.007,Color("#efdba3"))
			slices.append(middle)
		"steam":
			var pot := prop("StockPot")
			await move_item("Colander",BURNER+Vector3(-.12,.24,0),"بالای قابلمه")
			await slide(prop("Colander"),"rotation:z",-1.08,.35)
			await move_food(grain_pile,pot,Vector3.UP*.04,Vector3(1.,1.7,1.))
			await slide(prop("Colander"),"rotation:z",0.,.25)
			await return_item("Colander")
			var spoon := prop("Teaspoon")
			var rest_rotation := spoon.rotation
			await slide(spoon,"global_position",pot.global_position+Vector3.UP*.36,.4)
			await slide(spoon,"rotation",Vector3(-PI/2,0,0),.28)
			var tip_offset := spoon.global_basis * Vector3(0,.007,-.13)
			for i in 3:
				var spot := pot.to_global(Vector3(.045*cos(i*2.1),.064,.045*sin(i*2.1)))
				var raised := spot-tip_offset+Vector3.UP*.12
				await slide(spoon,"global_position",raised,.22)
				await slide(spoon,"global_position",spot-tip_offset,.25)
				await slide(spoon,"global_position",raised,.22)
			await slide(spoon,"rotation",rest_rotation,.28)
			await return_item("Teaspoon")
			await flame(true)
			await move_item("PotLid",pot.to_global(Vector3.UP*.163),"در قابلمه",pot)
			show_steam(pot,.19)
			await slide(service.dial,"rotation:z",.45,.3)
		"thread":
			await chill(false)
			cover.hide()
			await move_item("Tomatoes",SINK,"سینک")
			await stream_between(SINK+Vector3.UP*.22,SINK+Vector3.UP*.04,Color("#b4d9e3"),.64)
			await return_item("Tomatoes")
			await thread_food()
		"grill":
			await grill_food()
		"plate":
			await plate_food()
		"load_cart","deliver_table":
			var on_cart := action_id == "load_cart"
			var holder: Node3D = service.cart if on_cart else service.tables[4]
			for i in platters.size():
				var place := Vector3((i-.5)*.37,.841,0) if on_cart else Vector3(0,.761,(i-.5)*.44)
				await transfer(platters[i],holder.to_global(place),"چرخ سرو" if on_cart else "میز مهمان",holder)
				await slide(platters[i].node,"rotation:y",PI/2 if on_cart else 0.,.22)
			await visit(holder.global_position+Vector3(-.55,1.48,.65),holder.to_global(Vector3.UP*.80),53.)
		_:
			await serve_course(action_id)
	if narrator.playing: await narrator.finished

func wash_tools() -> void:
	for kind in ["CuttingBoard","TableKnife"]:
		await move_item(kind,SINK,"سینک")
		await stream_between(SINK+Vector3.UP*.23,SINK+Vector3.UP*.02,Color("#b4d9e3"),.5)
		await return_item(kind)

func stir_marinade() -> void:
	var bowl := prop("MarinadeBowl")
	await close_up(bowl.global_position)
	for i in 14:
		var angle := i*TAU/7.
		await slide(prop("Teaspoon"),"global_position",bowl.to_global(Vector3(.046*cos(angle),.065,.046*sin(angle))),.075)
	await return_item("Teaspoon")

func thread_food() -> void:
	var grill := grill_socket.get_parent_node_3d()
	var bars := grill.find_children("Steel skewer*","MeshInstance3D",true,false)
	var grips := grill.find_children("Skewer grip*","MeshInstance3D",true,false)
	var board := prop("CuttingBoard")
	var fruit := prop("Tomatoes").get_children()
	for i in 5:
		var bar := bars[8+i] as Node3D
		var axis := Node3D.new()
		grill.add_child(axis)
		axis.global_position = bar.global_position
		var grip: Node3D
		var nearest := INF
		for candidate: Node3D in grips:
			var distance := absf(grill.to_local(candidate.global_position).x-axis.position.x)
			if distance < nearest:
				grip = candidate
				nearest = distance
		bar.reparent(axis)
		grip.reparent(axis)
		axis.reparent(self)
		skewers.append(axis)
		skewer_slots.append(axis.global_position)
		await close_up(axis.global_position)
		var work := board.global_position+Vector3(0,.09,(i-2)*.063)
		await slide(axis,"global_position",work,.5)
		await close_up(work)
		var number := 4 if i == 4 else 5
		for j in number:
			var food: Node3D = fruit[j] if i == 4 else chicken[i*5+j]
			food.reparent(axis)
			await slide(food,"position",Vector3(0,0,-.37),.2)
			await slide(food,"position",Vector3(0,0,.12-j*.055),.24)
	marinade.hide()

func grill_food() -> void:
	var grill := grill_socket.get_parent_node_3d()
	grill.add_child(grill_flames)
	var gas := Props.finish(Color("#298eff"))
	gas.emission_enabled = true
	gas.emission = Color("#247dff")
	for i in 5:
		var local_slot := grill.to_local(skewer_slots[i])
		for j in 8:
			var jet := Props.ring(grill_flames,.014,.003,0,.062,gas)
			jet.position = Vector3(local_slot.x,.876,(j-3.5)*.064)
	game_audio.effect("burner")
	await visit(grill_socket.global_position+Vector3(-.72,.49,.35),grill_socket.global_position,49.)
	for i in skewers.size():
		await slide(skewers[i],"global_position",skewer_slots[i]+Vector3.UP*.13,.43)
		await slide(skewers[i],"global_position",skewer_slots[i],.26)
	var cooked := Props.finish(Color("#b66c2c"),0,Vector2(4,4))
	var charred := Props.finish(Color("#753b28"))
	for turn in 4:
		for i in skewers.size():
			await slide(skewers[i],"rotation:z",skewers[i].rotation.z+PI/2,.22)
		if turn == 1:
			for piece in chicken:
				piece.material_override = cooked
		if turn == 2:
			for fruit: Node3D in skewers[4].get_children():
				if fruit is MeshInstance3D: continue
				for j in 3:
					Props.oval(fruit,Vector3(.020*cos(j*2.1),.006,.020*sin(j*2.1)),Vector3(.011,.018,.009),charred)
		await slide(grill_flames,"scale:y",1.+(.015 if turn%2==0 else -.01),.24)
	var middle := chicken[9].global_position
	await close_up(middle)
	var probe := Node3D.new()
	add_child(probe)
	probe.global_position = middle+Vector3.UP*.14
	Props.ring(probe,.0018,.0018,.025,.05,Props.finish(Color.SILVER,.8))
	Props.block(probe,Vector3(.034,.026,.014),Vector3.UP*.064,Props.finish(Color("#284944")))
	await slide(probe,"global_position",middle,.42)
	await time_card(middle+Vector3.UP*.11,"دمای مرکز جوجه  •  ۷۴ °C")
	probe.queue_free()
	grill_flames.hide()

func plate_food() -> void:
	await time_card(BURNER+Vector3.UP*.23,"پایان دم کشیدن پلو  •  حدود ۴۰ دقیقه")
	steam.emitting = false
	await flame(false)
	await return_item("PotLid")
	var dish: Node3D = platters[0].node
	await move_food(grain_pile,dish,Vector3(0,.033,-.018),Vector3(1.60,1.55,1.05))
	for i in slices.size():
		slices[i].material_override = Props.finish(Color("#bd8438"))
		await move_food(slices[i],dish,Vector3(-.09+(i%4)*.035,.035+floori(i/4.)*.009,.091),Vector3(.73,1,.73),false)
	dish = platters[1].node
	for i in skewers.size():
		var axis := skewers[i]
		var point := dish.global_position+Vector3((i-2)*.052,.14,.33)
		await slide(axis,"global_position",point,.45)
		await frame_chicken_transfer(axis,dish,2.2)
		var portions: Array[Node] = []
		for child in axis.get_children():
			if not (child is MeshInstance3D) or child in chicken:
				portions.append(child)
		portions.reverse()
		for j in portions.size():
			await slide(portions[j],"position",Vector3(0,0,-.37),.32)
			var landing := Vector3((i-1.5)*.067,.043,(j-2)*.041)
			if i == 4: landing = Vector3((j-1.5)*.045,.047,-.093)
			await move_food(portions[j],dish,landing,Vector3.ZERO,false)
		await slide(axis,"global_position",skewer_slots[i],.4)
	await close_up(dish.global_position)

func time_card(at: Vector3, words: String) -> void:
	var tag := Label3D.new()
	tag.text = words
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.pixel_size = .00055
	tag.font_size = 34
	tag.outline_size = 9
	add_child(tag)
	tag.global_position = at
	await visit(at+Vector3(-.25,.18,.55),at,46.)
	await get_tree().create_timer(1.0).timeout
	tag.queue_free()
