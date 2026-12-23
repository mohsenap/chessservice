extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

const INGREDIENTS := {
	"زرشک":"Barberries", "لوبیا قرمز پخته":"KidneyBeans", "لیموعمانی":"DriedLimes",
	"گوشت خورشتی":"StewLamb", "سبزی قورمه":"StewHerbs"
}
var chicken_meal := false
var pieces: Node3D
var broth: MeshInstance3D
var berries: Node3D

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	chicken_meal = food.FoodId == "zereshk_polo"
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	var column := 0
	for kind in INGREDIENTS:
		if not food.Materials.has(kind): continue
		var fresh: bool = kind in ["گوشت خورشتی","سبزی قورمه"]
		var shelf: Node3D = room.fridge.find_child("FridgeShelf_3_R",true,false) if fresh else room.dishes.find_child("BasecabinetShelfSocket1",true,false)
		var door: Node3D = room.fridge.find_child("FridgeDoorRight",true,false) if fresh else room.dishes.find_child("BasecabinetLeftHinge",true,false)
		var bowl := Props.group(shelf,Vector3((column%3-1)*.14,.014,.08 if fresh else -.10))
		column += 1
		Props.vessel(bowl,[Vector2(.001,.002),Vector2(.047,.002),Vector2(.062,.04),Vector2(.057,.04),Vector2(.043,.008),Vector2(.001,.008)],Props.finish(Color("#76b8b2")))
		var contents := ModelLibrary.instantiate_model("Persian/"+str(INGREDIENTS[kind]))
		if contents == null:
			return
		bowl.add_child(contents)
		contents.name = "Contents"
		contents.position.y = .024
		stockroom.label(bowl,kind,.07)
		stockroom.register(kind,bowl,shelf,"یخچال" if fresh else "کابینت",door)
	super.start(food,chef,stockroom)

func voice_for(_cue: String) -> AudioStream:
	return null

func present_pickup(_unit: Dictionary) -> void:
	pass

func speak_step() -> void:
	pass

func tip(kind: String, vessel: Node3D) -> void:
	var bowl := prop(kind)
	var target := vessel.global_position + Vector3.UP*.13
	await slide(bowl,"global_position",target+Vector3(.06,.08,0),.35)
	await slide(bowl,"rotation:z",1.4,.22)
	var contents := bowl.get_node("Contents") as Node3D
	contents.name = kind
	await move_food(contents,vessel,Vector3.UP*.065,Vector3.ZERO,false)
	await slide(bowl,"rotation:z",0.,.20)
	await return_item(kind)

func sprinkle(kind: String, vessel: Node3D, tint: Color) -> void:
	var jar := prop(kind)
	var to := vessel.global_position + Vector3.UP*.075
	await move_item(kind,to+Vector3(.08,.14,0),"بالای ظرف")
	await slide(jar,"rotation:z",1.65,.22)
	await pour_ingredient(kind,jar.global_position,to,.48,tint)
	await slide(jar,"rotation:z",0.,.22)
	await return_item(kind)

func cook(action_id: String) -> void:
	var pan := prop("FryingPan")
	match action_id:
		"measure","wash","boil","drain","steam":
			await super.cook(action_id)
			if action_id == "steam":
				await time_card(BURNER+Vector3.UP*.20,"دم کشیدن برنج • ۴۰ دقیقه")
				await flame(false)
				steam.emitting = false
				await return_item("PotLid")
				await return_item("StockPot")
		"base":
			await cut("Onion",4)
			await move_item("FryingPan",BURNER,"اجاق")
			await flame(true)
			await season("Oil",BURNER,-1.95)
			await move_food(onion,pan,Vector3.UP*.022,Vector3.ONE,false)
			await sprinkle("Turmeric",pan,Color("#d89d29"))
			await sprinkle("Salt",pan,Color.WHITE)
			await sprinkle("BlackPepper",pan,Color("#463f39"))
		"brown_chicken":
			await cut("Chicken",4)
			pieces = Props.group(pan,Vector3.UP*.018)
			for i in chicken.size():
				await move_food(chicken[i],pieces,Vector3((i%4-1.5)*.032,.021,(i/4-1.5)*.036),Vector3.ZERO,false)
				chicken[i].material_override = Props.finish(Color("#cb8743"))
			await wash_tools()
			await sprinkle("TomatoPaste",pan,Color("#b33724"))
		"bloom":
			await sprinkle("Saffron",prop("RiceCup"),Color("#c46e21"))
			var cup := prop("RiceCup")
			var boiler: Node3D = get_parent().get_node("PrepareKitchen/ElectricWaterBoiler")
			var spout_mesh := boiler.find_child("Dispensing spout",true,false) as MeshInstance3D
			var spout_bounds := spout_mesh.get_aabb()
			var spout := spout_mesh.to_global(Vector3(spout_bounds.get_center().x,spout_bounds.position.y,spout_bounds.end.z))
			await move_item("RiceCup",spout-Vector3.UP*.13,"زیر شیر کتری آبجوش")
			await stream_between(spout,cup.global_position+Vector3.UP*.06,Color("#dadcce"),.5)
			await time_card(spout,"دم کردن زعفران • ۱۰ دقیقه")
			await return_item("RiceCup")
		"braise","simmer":
			frying_active = false
			var tint := Color("#af4923") if chicken_meal else Color("#38532c")
			broth = surface_disc(pan,Vector3.UP*.036,.095,.006,tint)
			await stream_between(pan.global_position+Vector3.UP*.25,broth.global_position,Color("#b4d7db"),.6)
			if chicken_meal:
				var cup := prop("RiceCup")
				await move_item("RiceCup",pan.global_position+Vector3.UP*.18,"بالای مرغ")
				await stream_between(cup.global_position,broth.global_position,Color.GOLD,.45)
				await return_item("RiceCup")
			await move_item("PotLid",pan.global_position+Vector3.UP*.08,"در ظرف")
			await time_card(pan.global_position+Vector3.UP*.15,str(steps[step].Prompt))
			await return_item("PotLid")
			await flame(false)
			await return_item("FryingPan")
		"sear_lamb":
			pieces = prop("گوشت خورشتی").get_node("Contents")
			await tip("گوشت خورشتی",pan)
			await close_up(pan.global_position)
		"herbs":
			var herb_pan := prop("SautePan")
			await move_item("SautePan",BURNER+Vector3(.32,0,0),"اجاق")
			await sprinkle("Oil",herb_pan,Color("#dbb452"))
			await tip("سبزی قورمه",herb_pan)
			await time_card(herb_pan.global_position+Vector3.UP*.15,"تفت آرام تا سبز تیره شدن سبزی")
			var herbs := herb_pan.get_node("سبزی قورمه") as Node3D
			await move_food(herbs,pan,Vector3.UP*.028,Vector3.ZERO,false)
		"finish_stew":
			await move_item("FryingPan",BURNER,"اجاق")
			await flame(true)
			await tip("لوبیا قرمز پخته",pan)
			var limes := prop("لیموعمانی")
			await slide(prop("TableKnife"),"global_position",limes.global_position+Vector3.UP*.05,.32)
			await return_item("TableKnife")
			await tip("لیموعمانی",pan)
			await time_card(pan.global_position+Vector3.UP*.15,"جا افتادن خورش • ۳۰ دقیقه")
			await flame(false)
		"berries":
			var small := prop("SautePan")
			await move_item("SautePan",BURNER,"اجاق")
			await flame(true)
			await sprinkle("Oil",small,Color("#d2ab49"))
			frying_active = true
			berries = prop("زرشک").get_node("Contents")
			await tip("زرشک",small)
			await time_card(small.global_position+Vector3.UP*.1,"تفت کوتاه زرشک • حرارت کم")
			await flame(false)
		"plate_meal":
			var dish := prop("Platter")
			await close_up(dish.global_position)
			await move_food(grain_pile,dish,Vector3(-.07,.024,0),Vector3.ZERO,false)
			if chicken_meal:
				var topping := rice(grain_pile)
				topping.scale = Vector3(.70,.40,.70)
				topping.position.y = .041
				var golden := Props.finish(Color("#ecb237"))
				for surface in topping.get_children():
					if surface is GeometryInstance3D: surface.material_override = golden
				var cup := prop("RiceCup")
				await move_item("RiceCup",topping.global_position+Vector3.UP*.13,"بالای پلو")
				await stream_between(cup.global_position,topping.global_position,Color.GOLD,.35)
				await return_item("RiceCup")
				await move_food(berries,grain_pile,Vector3.UP*.062,Vector3.ZERO,false)
			await move_food(broth,dish,Vector3(.10,.026,0),Vector3.ZERO,false)
			await move_food(pieces,dish,Vector3(.10,.035,0),Vector3.ZERO,false)
			if not chicken_meal:
				for ingredient in pan.get_children():
					if str(ingredient.name) in ["سبزی قورمه","لوبیا قرمز پخته","لیموعمانی"]:
						await move_food(ingredient,dish,Vector3(.10,.04,0),Vector3.ZERO,false)
		_:
			await serve_course(action_id)
