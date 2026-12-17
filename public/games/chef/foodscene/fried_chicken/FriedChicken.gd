extends "user://foodscene/shared/FryerMeals.gd"


func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	super.start(food,chef,stockroom)
	var table: Node3D = service.tables[2]
	table.get_node("TableSalt").position = Vector3(.20,.761,.32)
	table.get_node("TissueBox").position = Vector3(-.14,.761,.36)
	for setting in table.get_children():
		if setting.is_in_group("dining_place_settings"):
			setting.hide()

func item_names(kinds: Array) -> String:
	if kinds == ["Chicken"]:
		return "دو تکه سینه و دو ران مرغ"
	return super.item_names(kinds)

func voice_for(cue: String) -> AudioStream:
	if cue == "deliver" and batch.size() > 1:
		return super.voice_for("deliver_group")
	if cue in ["ChickenBox","FriesCarton","Whisk","Breadcrumbs","Paprika","BlackPepper","FrenchBottle","MustardBottle"]:
		return null
	return super.voice_for(cue)

func cook(id: String) -> void:
	match id:
		"egg_wash": await beat_eggs()
		"dredge": await coat_chicken()
		"fry": await fry_together()
		"pack_chicken": await pack_chicken()
		"pack_fries":
			var landing := PREP + Vector3(0,.026,.29)
			await skim_fries(fries,landing)
			await slide(baskets[0],"position:y",.807,.28)
			await season("Salt",landing,1.9)
			await pack_fries()
		_: await super.cook(id)

func fry_together() -> void:
	var center := (baskets[0].global_position + baskets[1].global_position) * .5
	await visit(center + Vector3(-.95,1.06,0),center,56.)
	var loading := create_tween().set_parallel()
	for i in 2:
		var food: Node3D = fries if i == 0 else main
		var basket := baskets[i]
		food.reparent(basket)
		loading.tween_property(basket,"position:y",.96,.35)
		loading.tween_property(food,"position",Vector3.UP*.18,.55)
		loading.tween_property(food,"position",Vector3.UP*(.015 if i == 0 else .046),.32).from(Vector3.UP*.18).set_delay(.55)
	await loading.finished
	frying_active = true
	await lift_baskets(.785)
	await get_tree().create_timer(1.5).timeout
	for piece in main.get_children():
		MealProps.fry_piece(piece)
	var gold := FoodProps.finish(Color("#e8ae49"))
	for stick in fries.get_children():
		stick.material_override = gold
	await lift_baskets(.97)
	frying_active = false

func lift_baskets(height: float) -> void:
	var motion := create_tween().set_parallel()
	for basket in baskets:
		motion.tween_property(basket,"position:y",height,.45)
	await motion.finished

func beat_eggs() -> void:
	await move_item("MarinadeBowl",PREP,"میز آماده‌سازی")
	var bowl: Node3D = picked.MarinadeBowl.node
	var center := bowl.global_position+Vector3.UP*.045
	await frame(center)
	var whites := surface_disc(bowl,Vector3.UP*.031,.080,.008,Color("#f8dea0"))
	whites.hide()
	var yolks: Array[Node3D] = []
	for i in eggs.size():
		var egg: Node3D = eggs[i].node
		await slide(egg,"global_position",center+Vector3(.09,.09,0),.38)
		await slide(egg,"global_position",center+Vector3(.09,.066,0),.12)
		game_audio.effect("crack")
		await slide(egg,"global_position",center+Vector3.UP*.14,.25)
		egg.hide()
		await pour_ingredient("Egg",center+Vector3.UP*.14,center,.32,Color("#ffce58"))
		whites.show()
		yolks.append(FoodProps.oval(bowl,Vector3((i-.5)*.064,.042,0),Vector3(.041,.024,.041),FoodProps.finish(Color("#ffac24"))))
	var whisk: Node3D = picked.Whisk.node
	for i in 18:
		await slide(whisk,"global_position",center+Vector3(.035*cos(i*.8),.025,.035*sin(i*.8)),.075)
		if i == 6:
			for yolk in yolks: yolk.hide()
			surface_disc(bowl,Vector3.UP*.042,.090,.012,Color("#ffbc35"))
	await return_item("Whisk")

func coat_chicken() -> void:
	var chicken: Node3D = picked.Chicken.node
	main = FoodProps.group(self,PREP+Vector3(.32,.048,0))
	await frame(chicken.global_position)
	for i in 4:
		var piece := chicken.get_node("Cut%d" % i) as Node3D
		await move_food(piece,main,Vector3((i%2-.5)*.106,0,.064 if i < 2 else -.066),Vector3.ONE,false)
	chicken.hide()
	await move_item("MixBowl",PREP+Vector3(0,0,-.30),"میز آماده‌سازی")
	var dry: Node3D = picked.MixBowl.node
	var center := dry.global_position+Vector3.UP*.066
	await frame(center)
	for kind in ["Breadcrumbs","FryingFlour"]:
		var bag: Node3D = picked[kind].node
		await slide(bag,"global_position",center+Vector3(.13,.17,0),.4)
		bag.get_node("Seal").hide()
		await slide(bag,"rotation:z",1.94,.28)
		var crumbs: bool = kind == "Breadcrumbs"
		await pour_ingredient(kind,bag.to_global(Vector3.UP*.137),center,.85 if crumbs else .32,Color("#dca957") if crumbs else Color("#fff4d3"))
		await slide(bag,"rotation:z",0.,.26)
		await return_item(kind)
		if crumbs: surface_disc(dry,Vector3.UP*.06,.093,.012,Color("#dfb674"))
	for kind in ["Paprika","BlackPepper","Salt"]:
		await season(kind,center,1.9)
	var whisk: Node3D = picked.Whisk.node
	for i in 12:
		await slide(whisk,"global_position",center+Vector3(.04*cos(i),.022,.04*sin(i)),.08)
	await return_item("Whisk")
	var wet: Vector3 = picked.MarinadeBowl.node.global_position+Vector3.UP*.054
	await frame((wet+center)*.5)
	for piece: Node3D in main.get_children():
		var rest := piece.position
		await slide(piece,"global_position",wet+Vector3.UP*.14,.32)
		await slide(piece,"global_position",wet,.25)
		await slide(piece,"rotation:x",PI,.27)
		await slide(piece,"global_position",wet+Vector3.UP*.14,.25)
		await slide(piece,"global_position",center+Vector3.UP*.14,.24)
		await slide(piece,"global_position",center,.23)
		MealProps.bread_piece(piece)
		await slide(piece,"rotation:x",TAU,.36)
		await slide(piece,"global_position",center+Vector3.UP*.14,.25)
		await slide(piece,"position",rest,.37)

func pack_chicken() -> void:
	await frame(main.global_position)
	var thickest: Node3D = main.get_child(2)
	var probe := FoodProps.group(self,thickest.global_position+Vector3.UP*.15)
	FoodProps.ring(probe,.0018,.0018,.035,.07,FoodProps.finish(Color.SILVER,.85))
	FoodProps.block(probe,Vector3(.054,.028,.012),Vector3.UP*.082,FoodProps.finish(Color("#244548")))
	FoodProps.print_label(probe,"۷۴ °C",Vector3(0,.082,.007),.00031)
	await slide(probe,"global_position",thickest.global_position+Vector3.UP*.023,.32)
	await get_tree().create_timer(.7).timeout
	await slide(probe,"position:y",probe.position.y+.10,.25)
	probe.queue_free()
	var box: Node3D = picked.ChickenBox.node
	var tray: Node3D = picked.ServingTray.node
	await move_food(box,tray,Vector3(-.133,.033,-.061),Vector3.ZERO,false)
	await frame(box.global_position)
	await slide(box.get_node("Lid"),"rotation:x",-1.72,.4)
	var pieces := main.get_children()
	for i in pieces.size():
		var piece := pieces[i] as Node3D
		var spot := Vector3((i%2-.5)*.099,.042 if i < 2 else .124,-.023 if i < 2 else 0.)
		piece.reparent(box)
		await slide(piece,"global_position",piece.global_position+Vector3.UP*.18,.23)
		await slide(piece,"position",spot+Vector3.UP*.19,.48)
		await slide(piece,"position",spot,.32)
	await slide(baskets[1],"position:y",.807,.28)

func plate() -> void:
	var tray: Node3D = picked.ServingTray.node
	await frame(tray.global_position)
	await move_food(picked.MiniBun.node,tray,Vector3(.033,.033,-.083),Vector3.ZERO,false)
	await move_food(picked.Slaw.node,tray,Vector3(.181,.033,-.086),Vector3.ZERO,false)
