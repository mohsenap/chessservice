extends "user://foodscene/makaroni/Makaroni.gd"

const FoodProps := preload("user://foodscene/shared/CounterFoodProps.gd")
const PREP := Vector3(19.25,.905,.8)
var fryer: Node3D
var fountain: Node3D
var fries: Node3D
var main: Node3D
var bread: Node3D
var toppings: Node3D
var potato_units: Array[Node3D] = []
var baskets: Array[Node3D] = []
var chicken_order := false

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room := get_parent().get_node("PrepareKitchen")
	fryer = room.get_node("TwinVatFryer")
	fountain = room.find_child("SodaFountain",true,false)
	chicken_order = food.FoodId == "fried_chicken"
	voice_folder = food.FoodId
	food.PhasedCollection = true
	if chicken_order:
		MealProps.stock_meal(room.food_storage,stockroom,true)
	for side in 2:
		var basket := FoodProps.group(fryer,Vector3((side*2-1)*.302,.807,0))
		for prefix in ["Removable basket weave","Basket rim and bail","Heat-proof grip"]:
			var parts := fryer.find_children(prefix+"*","MeshInstance3D",true,false)
			for part: MeshInstance3D in parts:
				var center := fryer.to_local(part.to_global(part.get_aabb().get_center()))
				if (center.x > 0) == (side == 1):
					part.reparent(basket)
		baskets.append(basket)
	super.start(food,chef,stockroom)

const MealProps := preload("user://foodscene/shared/FryerProps.gd")
const BOTTLES := ["KetchupBottle","FrenchBottle","MustardBottle"]
var voice_folder := ""

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/%s/sound/%s.mp3" % [voice_folder,cue])

func announce_open(cue: String) -> void:
	narrate(voice_for(cue))

func speak_step() -> void:
	if step >= steps.size():
		narrate(voice_for("finished"))
	elif steps[step].Action != "collect":
		narrate(voice_for(steps[step].Action))
	elif carrying:
		var cue := "deliver_eggs" if current.kind == "Egg" else "deliver"
		narrate(voice_for("serve_sauces" if current.kind in BOTTLES else cue))

func collection_aisle() -> float:
	return 4.8 if current.kind in ["Baguette","MiniBun"] else super.collection_aisle()

func present_pickup(unit: Dictionary) -> void:
	var item: Node3D = unit.node
	var focus := item.global_position
	if unit.kind in ["FryerTongs","FryerSkimmer"]:
		var front: Vector3 = unit.opener.global_basis.z.normalized()
		await visit(focus+Vector3.UP*.62+front*.20,focus,55.)
	elif unit.kind == "BeefFrank":
		await visit(focus+Vector3(.04,.19,.40),focus,48.)
		await slide(item,"position:y",item.position.y+.07,.22)
	elif unit.kind != "Egg":
		var direction := (camera.global_position-focus).normalized()
		await visit(focus+direction*.52,focus+Vector3.UP*.038,50.)
	if unit != batch[0] and unit.kind in ["Potato","Egg"]:
		return
	var clip := voice_for(unit.kind)
	if clip:
		narrate(clip)
		await narrator.finished

func deliver() -> void:
	if current.kind in BOTTLES:
		var tray: Node3D = picked.ServingTray.node
		await frame(tray.global_position)
		for unit in batch:
			var slot := BOTTLES.find(unit.kind)
			inventory.move(unit,tray,"سینی سرو")
			await slide(unit.node,"position",Vector3(-.176+slot*.086,.032,.102),.45)
			unit.node.rotation = Vector3.ZERO
			picked[unit.kind] = unit
		return
	await super.deliver()
	for unit in batch:
		if unit.kind == "Potato":
			potato_units.append(unit.node)

func pack_fries() -> void:
	var carton: Node3D = picked.FriesCarton.node
	var tray: Node3D = picked.ServingTray.node
	await move_food(carton,tray,Vector3(.100,.033,.075),Vector3.ZERO,false)
	await frame(carton.global_position)
	var packing := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var sticks := fries.get_children()
	for i in sticks.size():
		var stick := sticks[i] as Node3D
		stick.reparent(carton)
		var spot := Vector3((i%10-4.5)*.0096,.054+.005*sin(i),(.013*(floori(i/10.)-1)))
		var delay := .028*i
		packing.tween_property(stick,"position",spot+Vector3.UP*.14,.33).set_delay(delay)
		packing.tween_property(stick,"rotation",Vector3(.11*cos(i),0,PI/2-.035*(i%10-4.5)),.33).set_delay(delay)
		packing.tween_property(stick,"position",spot,.25).from(spot+Vector3.UP*.14).set_delay(delay+.33)
	await packing.finished

func interaction_point() -> Vector3:
	match steps[step].Action:
		"pack_fries": return baskets[0].global_position
		"fry","pack_chicken","fry_frank": return baskets[1].global_position
		"soda": return fountain.global_position
		"cut_fries","dredge","egg_wash","garnish","plate": return PREP
	return super.interaction_point()

func frame(point: Vector3) -> void:
	await visit(point+Vector3(-.38,.42,.28),point,52.)

func cook(id: String) -> void:
	match id:
		"cut_fries": await cut_fries()
		"fry_frank": await fry_sausage()
		"garnish": await garnish()
		"plate": await plate()
		"soda": await pour_soda()
		_: await serve_course(id)

func cut_fries() -> void:
	var board: Node3D = picked.CuttingBoard.node
	await move_item("CuttingBoard",PREP,"میز آماده‌سازی")
	await frame(PREP)
	fries = FoodProps.group(self,PREP+Vector3(0,.026,.29))
	var raw := FoodProps.finish(Color("#f2dfae"))
	for i in potato_units.size():
		var potato := potato_units[i]
		await move_food(potato,board,Vector3.UP*.021,Vector3.ZERO,false)
		var knife: Node3D = picked.TableKnife.node
		for cut in 4:
			var at := board.to_global(Vector3((cut-1.5)*.015,.022,0))
			await cut_at(knife,at)
		potato.hide()
		for j in 10:
			var stick := FoodProps.block(fries,Vector3(.080+(j%3)*.008,.009,.009),Vector3((i-1)*.096,.006+(j/5)*.011,(j%5-2)*.012),raw)
			stick.rotation.y = .10*sin(j)
	await return_item("TableKnife")
	await slide(fries,"global_position",SINK+Vector3.UP*.025,.55)
	await frame(fries.global_position)
	await pour_ingredient("Water",SINK+Vector3.UP*.24,fries.global_position,.65,Color("#a8d7e5"))
	var towel := FoodProps.block(self,Vector3(.36,.006,.15),PREP+Vector3(0,.004,.30),FoodProps.finish(Color("#e1e2d9"),0,Vector2(12,12)))
	await slide(fries,"global_position",towel.global_position+Vector3.UP*.008,.6)
	await frame(fries.global_position)

func skim_fries(food: Node3D, landing: Vector3) -> void:
	var skimmer: Node3D = picked.FryerSkimmer.node
	var sticks := food.get_children()
	# Each potato makes ten sticks. Lift one scoop at a time.
	for start in range(0,sticks.size(),10):
		var first := sticks[start] as Node3D
		var offset := Vector3(first.position.x,0,0)
		var scoop := food.to_global(offset)
		await frame(scoop)
		await slide(skimmer,"global_position",scoop+Vector3(0,.12,.08),.36)
		await slide(skimmer,"global_position",scoop-Vector3.UP*.009,.25)
		for i in range(start,mini(start+10,sticks.size())):
			sticks[i].reparent(skimmer)
		await slide(skimmer,"global_position",scoop+Vector3.UP*.14,.38)
		await get_tree().create_timer(.26).timeout
		var end := landing+food.global_basis*offset
		await slide(skimmer,"global_position",end+Vector3.UP*.10,.48)
		await frame(end)
		await slide(skimmer,"global_position",end,.23)
		for i in range(start,mini(start+10,sticks.size())):
			sticks[i].reparent(self)
		await slide(skimmer,"global_position",end+Vector3(0,.06,-.12),.23)
	food.reparent(self)
	food.global_position = landing
	for stick in sticks: stick.reparent(food)
	await return_item("FryerSkimmer")

func season(kind: String, point: Vector3, tilt: float) -> void:
	var jar: Node3D = picked[kind].node
	await slide(jar,"global_position",point+Vector3(.13,.16,0),.32)
	await slide(jar,"rotation:z",tilt,.23)
	await pour_ingredient(kind,jar.to_global(Vector3.UP*.139),point,.55)
	await slide(jar,"rotation:z",0.,.20)
	await return_item(kind)

func set_jaws(tool: Node3D, angle: float) -> void:
	var pinch := create_tween().set_parallel()
	pinch.tween_property(tool.get_node("JawLeft"),"rotation:y",angle,.18)
	pinch.tween_property(tool.get_node("JawRight"),"rotation:y",-angle,.18)
	await pinch.finished

func fry_sausage() -> void:
	main = picked.BeefFrank.node
	var tool: Node3D = picked.FryerTongs.node
	var basket := baskets[1]
	var center := main.global_position+Vector3(0,.018,.012)
	await frame(center)
	await slide(tool,"global_position",center+Vector3.UP*.09,.3)
	await slide(tool,"global_position",center,.22)
	await set_jaws(tool,.116)
	main.reparent(tool)
	await slide(tool,"global_position",center+Vector3.UP*.15,.22)
	await frame(basket.global_position)
	await slide(tool,"global_position",basket.global_position+Vector3.UP*.16,.55)
	await slide(tool,"global_position",basket.global_position+Vector3.UP*.022,.32)
	main.reparent(basket)
	await set_jaws(tool,.22)
	await slide(tool,"global_position",tool.global_position+Vector3.UP*.13,.26)
	frying_active = true
	await slide(basket,"position:y",.777,.28)
	await get_tree().create_timer(.8).timeout
	var browned := FoodProps.finish(Color("#9e492d"),0,Vector2(6,2))
	for surface: MeshInstance3D in main.get_child(0).get_children():
		surface.material_override = browned
	var opening := create_tween().set_parallel()
	for score: Node3D in main.get_node("Scores").get_children():
		opening.tween_property(score,"scale:x",score.scale.x*3.0,.38)
	await opening.finished
	await slide(tool,"global_position",main.global_position+Vector3(0,.018,.012),.32)
	await set_jaws(tool,.116)
	main.reparent(tool)
	frying_active = false
	await slide(tool,"global_position",tool.global_position+Vector3.UP*.19,.39)
	await get_tree().create_timer(.45).timeout
	await slide(basket,"position:y",.807,.25)
	var place := bread.to_global(Vector3(0,.026,-.006)) + tool.global_position - main.global_position
	await slide(tool,"global_position",place+Vector3.UP*.11,.55)
	await frame(place)
	await slide(tool,"global_position",place,.25)
	main.reparent(bread)
	await set_jaws(tool,.22)
	await slide(tool,"global_position",place+Vector3.UP*.09,.23)
	await return_item("FryerTongs")

func garnish() -> void:
	var board: Node3D = picked.CuttingBoard.node
	await frame(board.global_position)
	bread = picked.Baguette.node
	await move_food(bread,board,Vector3(0,.023,-.067),Vector3.ZERO,false)
	var knife: Node3D = picked.TableKnife.node
	var jar: Node3D = picked.DillPickle.node
	var lid := jar.get_node("Lid") as Node3D
	await frame(jar.global_position)
	await slide(lid,"position:y",.195,.14)
	await slide(lid,"position:x",-.10,.18)
	var pickles: Array[Node3D] = []
	for i in 2:
		var link := jar.get_node("Pickle%d" % i) as Node3D
		await slide(link,"position:y",.24,.32)
		link.reparent(self)
		await slide(link,"global_position",link.global_position+Vector3.RIGHT*(.11+i*.04),.22)
		pickles.append(link)
	await slide(lid,"position:x",0.,.20)
	await slide(lid,"position:y",.155,.14)
	var tomato: Node3D = picked.Tomatoes.node.get_child(0)
	for i in pickles.size():
		await move_food(pickles[i],board,Vector3(-.065,.028,.045+i*.035),Vector3.ONE,false)
	await move_food(tomato,board,Vector3(.08,.047,.065),Vector3.ZERO,false)
	toppings = FoodProps.group(board,Vector3(0,.025,.105))
	for i in pickles.size():
		await slice_vegetable(pickles[i],knife,false,i)
	await slice_vegetable(tomato,knife,true)
	await prepare_frank(board,knife)
	await return_item("TableKnife")

func cut_at(knife: Node3D, point: Vector3, yaw := 0.0) -> void:
	# The tapered edge lies along local +X. Keep it facing the board for every cut.
	knife.global_basis = Basis(Vector3.UP,yaw) * Basis(Vector3.BACK,-PI/2)
	var edge: Vector3 = knife.global_basis * Vector3(knife.get_meta("cutting_edge"))
	await slide(knife,"global_position",point-edge+Vector3.UP*.07,.23)
	await slide(knife,"global_position",point-edge,.24)
	await slide(knife,"global_position",point-edge+Vector3.UP*.05,.18)

func tomato_half(parent: Node3D, radius: float, thickness: float, color: Color) -> void:
	var arc := PackedVector2Array()
	for i in 25:
		var angle := PI * i / 24.0
		arc.append(Vector2(cos(angle), sin(angle)) * radius)
	var half := CSGPolygon3D.new()
	half.polygon = arc
	half.depth = thickness
	half.material = FoodProps.finish(color)
	half.rotation.x = PI / 2
	parent.add_child(half)

func slice_vegetable(vegetable: Node3D, knife: Node3D, is_tomato: bool, index := 0) -> void:
	var board: Node3D = picked.CuttingBoard.node
	var center := board.to_global(Vector3(0,.028,.012))
	var cutting_surface := board.to_global(Vector3(0,.023,.012))
	await visit(center+Vector3(.12,.22,.21),center,49.)
	vegetable.global_rotation = Vector3.ZERO
	await slide(vegetable,"global_position",center+Vector3.UP*(.018 if is_tomato else 0.),.32)
	if is_tomato:
		await cut_at(knife,cutting_surface,PI/2)
	var skin := FoodProps.finish(Color("#53712e"))
	var flesh := FoodProps.finish(Color("#b8c878"))
	for i in 4:
		var cut := cutting_surface + (Vector3((1.5-i)*.014,0,0) if is_tomato else Vector3(0,0,(1.5-i)*.006))
		await cut_at(knife,cut,0.0 if is_tomato else PI/2)
		var piece := FoodProps.group(toppings,Vector3.ZERO)
		piece.global_position = cut
		var offset: Vector3
		if is_tomato:
			tomato_half(piece,.035,.007,Color("#c84231"))
			tomato_half(piece,.030,.0076,Color("#f37d52"))
			offset = Vector3((i-1.5)*.064,.014,-.006)
			vegetable.scale.x *= .75
		else:
			FoodProps.block(piece,Vector3(.102,.007,.006),Vector3.ZERO,flesh)
			FoodProps.block(piece,Vector3(.102,.0015,.006),Vector3.UP*.004,skin)
			offset = Vector3((index-.5)*.107,.006,(i-1.5)*.007-.013)
			vegetable.scale.z *= .75
		await slide(piece,"position",offset,.26)
	vegetable.hide()

func prepare_frank(board: Node3D, knife: Node3D) -> void:
	var frank: Node3D = picked.BeefFrank.node
	var sleeve := frank.get_child(0).duplicate() as Node3D
	frank.add_child(sleeve)
	sleeve.scale *= 1.07
	var film := FoodProps.finish(Color("#eac5a5"),.16)
	for mesh: MeshInstance3D in sleeve.get_children():
		mesh.material_override = film
	await move_food(frank,board,Vector3(0,.026,-.012))
	var top := frank.to_global(Vector3(0,.035,.01))
	await visit(top+Vector3(.10,.18,.22),top,48.)
	await cut_at(knife,frank.to_global(Vector3(.067,.035,.005)),PI/2)
	var peel := create_tween().set_parallel()
	peel.tween_property(sleeve,"position",sleeve.position+Vector3(-.14,.045,0),.85)
	peel.tween_property(sleeve,"scale:x",.30,.85)
	await peel.finished
	await slide(sleeve,"position:z",.14,.34)
	sleeve.queue_free()
	var scores := FoodProps.group(frank,Vector3.ZERO)
	scores.name = "Scores"
	for i in 5:
		var x := (i-2)*.027
		var at := Vector3(x,.033,.012*(1.-pow(x/.089,2)))
		await cut_at(knife,frank.to_global(at),.44)
		var score := FoodProps.oval(scores,at,Vector3(.002,.005,.021),FoodProps.finish(Color("#dc986c")))
		score.rotation.y = .44

func plate() -> void:
	var tray: Node3D = picked.ServingTray.node
	await move_food(toppings,bread,Vector3(0,.048,0))
	await move_food(bread,tray,Vector3(0,.032,-.085))

func serving_vessel() -> Dictionary:
	return picked.get("ServingTray",{})

func pour_soda() -> void:
	var glass := fountain.get_node("Glass0") as Node3D
	await frame(fountain.to_global(Vector3(0,.16,.085)))
	await slide(glass,"position",Vector3(0,.042,.085),.4)
	var cola := FoodProps.finish(Color("#492319"))
	var stream := FoodProps.ring(fountain,.005,.005,.161,.216,cola)
	stream.position.z = .085
	var drink := FoodProps.ring(glass,.024,.035,.080,.139,cola)
	drink.scale.y = .02
	drink.position.y = .012
	var fill := create_tween().set_parallel()
	fill.tween_property(stream,"scale:y",.36,1.15)
	fill.tween_property(stream,"position:y",.23,1.15)
	fill.tween_property(drink,"scale:y",1.,1.15)
	fill.tween_property(drink,"position:y",.080,1.15)
	await fill.finished
	stream.queue_free()
	FoodProps.ring(glass,.035,.035,.152,.006,FoodProps.finish(Color("#e7c89b")))
	var tray: Node3D = picked.ServingTray.node
	await move_food(glass,tray,Vector3(.218,.032,.082),Vector3.ZERO,false)
