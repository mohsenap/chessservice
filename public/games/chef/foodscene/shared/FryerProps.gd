extends "user://foodscene/shared/CounterFoodProps.gd"

static func stock_meal(storage: Dictionary, inventory, chicken: bool) -> void:
	var shelf := storage.dishes.find_child("BasecabinetShelfSocket2",true,false) as Node3D
	var hinge := storage.dishes.find_child("BasecabinetLeftHinge",true,false) as Node3D
	var carton := paper_box(shelf,false)
	carton.position = Vector3(.18,.005,0)
	var unit: Dictionary = inventory.register("FriesCarton",carton,shelf,"کابینت ظروف",hinge)
	unit.second_door = storage.dishes.find_child("BasecabinetRightHinge",true,false)
	if not chicken:
		return
	var box := paper_box(shelf,true)
	box.position = Vector3(-.12,.005,0)
	var package: Dictionary = inventory.register("ChickenBox",box,shelf,"کابینت ظروف",hinge)
	package.second_door = unit.second_door
	var pantry := storage.oils.find_child("BasecabinetShelfSocket1",true,false) as Node3D
	for kind in ["FryingFlour","Breadcrumbs"]:
		var bag := coating_bag(pantry,kind == "Breadcrumbs")
		bag.position.x = .10 if kind == "Breadcrumbs" else -.10
		var stock: Dictionary = inventory.register(kind,bag,pantry,"کابینت مواد غذایی",storage.oils.find_child("BasecabinetLeftHinge",true,false))
		stock.second_door = storage.oils.find_child("BasecabinetRightHinge",true,false)
	var fridge := storage.fridge.find_child("FridgeShelf_4_L",true,false) as Node3D
	var salad := slaw_dish(fridge)
	inventory.register("Slaw",salad,fridge,"یخچال",storage.fridge.find_child("FridgeDoorLeft",true,false))
	var cabinet: Node3D = storage.bread_cabinet
	var bun := small_bun(cabinet)
	inventory.register("MiniBun",bun,cabinet,"کمد نان",cabinet.get_node("BreadCabinetDoor"))
	for entry in inventory.items.values():
		if entry.kind == "Chicken":
			jointed_chicken(entry.node)

static func small_bun(parent: Node3D) -> Node3D:
	var bun := group(parent,Vector3(.33,1.07,.085))
	for loaf in parent.get_children():
		if loaf is MeshInstance3D and loaf.position.distance_to(bun.position+Vector3.UP*.033) < .001:
			loaf.hide()
	var crumb := finish(Color("#ffe5ae"))
	var crust := finish(Color("#d88634"),0,Vector2(4,4))
	ring(bun,.029,.034,.007,.013,crust)
	ring(bun,.034,.034,.014,.003,crumb)
	oval(bun,Vector3.UP*.021,Vector3(.069,.033,.069),crust)
	for i in 22:
		var r := .028*sqrt((i+.5)/22.)
		var seed := oval(bun,Vector3(r*cos(i*2.4),.021+.0165*sqrt(1.-pow(r/.0345,2)),r*sin(i*2.4)),Vector3(.0036,.0015,.0018),crumb)
		seed.rotation.y = i*1.7
	return bun

static func slaw_dish(parent: Node3D) -> Node3D:
	var dish := group(parent,Vector3(.12,.014,0))
	var glass := finish(Color(.76,.94,.97,.32))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .08
	block(dish,Vector3(.112,.005,.084),Vector3.UP*.0025,glass)
	for side in [-1,1]:
		block(dish,Vector3(.112,.046,.003),Vector3(0,.023,side*.041),glass)
		block(dish,Vector3(.003,.046,.082),Vector3(side*.055,.023,0),glass)
	var leaves := [finish(Color("#e1edab")),finish(Color("#fff3cd")),finish(Color("#9aca73")),finish(Color("#ef883b")),finish(Color("#9c4a74"))]
	block(dish,Vector3(.104,.03,.076),Vector3.UP*.020,leaves[1])
	for i in 120:
		var at := Vector3(.039*sin(i*1.77),.036+.006*sin(i*.36),.027*cos(i*2.4))
		var shred := block(dish,Vector3(.023,.003,.004),at,leaves[i%5 if i%4==0 else i%3])
		shred.rotation = Vector3(.22*sin(i),i*1.2,.3*cos(i))
	return dish

static func coating_bag(parent: Node3D, crumbs: bool) -> Node3D:
	var bag := group(parent,Vector3.ZERO)
	var paper := finish(Color("#f4e3b9"),0,Vector2(3,5))
	var ink := finish(Color("#aa3f1e") if crumbs else Color("#17646a"))
	block(bag,Vector3(.107,.137,.064),Vector3.UP*.069,paper)
	block(bag,Vector3(.109,.015,.066),Vector3.UP*.010,ink)
	block(bag,Vector3(.112,.009,.071),Vector3.UP*.141,ink).name = "Seal"
	block(bag,Vector3(.108,.047,.065),Vector3.UP*.091,ink)
	print_label(bag,"پودر سوخاری" if crumbs else "آرد گندم",Vector3(0,.091,.033),.00026)
	for i in 11:
		oval(bag,Vector3((i%6-2.5)*.012,.035+.012*floori(i/6.),.033),Vector3(.009,.005,.002),ink).rotation.z = i*.7
	return bag

static func paper_box(parent: Node3D, chicken: bool) -> Node3D:
	var box := group(parent,Vector3.ZERO)
	var width := .224 if chicken else .109
	var depth := .154 if chicken else .055
	var height := .069 if chicken else .062
	var red := finish(Color("#b42330"))
	var cream := finish(Color("#fff0cf"))
	var gold := finish(Color("#f9b438"))
	block(box,Vector3(width,.003,depth),Vector3.UP*.002,cream)
	for side in [-1,1]:
		var z: float = side*depth*.5
		var wall := block(box,Vector3(width,height,.002),Vector3(0,height*.5,z),red)
		block(wall,Vector3(width,.004,.003),Vector3.UP*(height*.5-.003),cream)
		block(wall,Vector3(width,.003,.003),Vector3.DOWN*(height*.5-.005),gold)
		for i in 5:
			var stripe := block(wall,Vector3(.004,height*.55,.003),Vector3(-width*.435+i*.008,0,0),cream)
			stripe.rotation.z = -.24
		var label := print_label(wall,"سوخاری" if chicken else "سیب‌زمینی",Vector3(.015,0,side*.0016),.00043 if chicken else .00022)
		if side < 0: label.rotation.y = PI
		block(box,Vector3(.002,height,depth),Vector3(side*width*.5,height*.5,0),red)
	if chicken:
		var hinge := group(box,Vector3(0,height,-depth*.5))
		hinge.name = "Lid"
		block(hinge,Vector3(width,.003,depth),Vector3(0,0,depth*.5),cream)
		block(hinge,Vector3(width*.93,.004,depth*.88),Vector3(0,0,depth*.5),red)
		var logo := print_label(hinge,"مرغ سوخاری",Vector3(0,.003,depth*.5),.00056)
		logo.rotation.x = -PI/2
		for i in 4:
			block(hinge,Vector3(.024,.005,.004),Vector3((i-1.5)*.036,0,.026),gold)
	else:
		block(box,Vector3(width,.022,.002),Vector3(0,height+.010,-depth*.5),red)
	return box

static func jointed_chicken(bird: Node3D) -> void:
	for child in bird.get_children():
		if child is MeshInstance3D: child.hide()
	var skin := finish(Color("#f2c4ac"),0,Vector2(3,4))
	var bone := finish(Color("#f6e2c6"))
	for i in 4:
		var side := -1. if i%2 == 0 else 1.
		var leg := i < 2
		var piece := group(bird,Vector3(side*(.063 if leg else .034),.035,.059 if leg else -.028))
		piece.name = "Cut%d" % i
		piece.rotation.y = side*(.30 if leg else -.11)
		var size := Vector3(.070,.063,.085) if leg else Vector3(.069,.077,.124)
		piece.set_meta("size",size)
		oval(piece,Vector3.ZERO,size,skin)
		if leg:
			oval(piece,Vector3(0,-.004,.047),Vector3(.037,.037,.075),skin)
			oval(piece,Vector3(0,-.004,.081),Vector3(.024,.021,.022),bone)
		else:
			oval(piece,Vector3(0,.011,-.019),Vector3(.057,.061,.084),skin)

static func bread_piece(piece: Node3D) -> void:
	var crumbs := finish(Color("#e5c688"),0,Vector2(6,6))
	var size: Vector3 = piece.get_meta("size")
	for surface in piece.get_children():
		if surface.position.z < .08: surface.material_override = crumbs
	for i in 84:
		var y := 1.-2.*(i+.5)/84.
		var r := sqrt(1.-y*y)
		var at := Vector3(r*cos(i*2.4),y,r*sin(i*2.4))*size*.5
		var flake := oval(piece,at,Vector3(.011,.009,.014),crumbs)
		flake.rotation.z = i*1.6

static func fry_piece(piece: Node3D) -> void:
	var gold := finish(Color("#db8c31"),0,Vector2(7,7))
	var toasted := finish(Color("#b85b1e"))
	for surface in piece.get_children():
		if surface.position.z < .08:
			surface.material_override = toasted if surface.get_index()%4 == 2 else gold
