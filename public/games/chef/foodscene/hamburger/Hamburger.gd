extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

const FoodProps := preload("user://foodscene/shared/CounterFoodProps.gd")
const TITLES := {"GoudaBox":"جعبهٔ گودا","Tomatoes":"یک گوجهٔ درشت","MeatGrinder":"چرخ گوشت","BurgerPress":"پرس همبرگر","BurgerBun":"نان همبرگر","GrillTurner":"کاردک گریل","LambShoulder":"سردست گوسفندی"}
const SAUCES := ["KetchupBottle","FrenchBottle","MustardBottle"]
const DESK := {
	"GoudaBox":Vector2(19.22,-2.14),
	"Oil":Vector2(20.39,-.92),"KetchupBottle":Vector2(19.28,1.25),
	"FrenchBottle":Vector2(19.28,1.42),"MustardBottle":Vector2(19.28,1.59),
	"CuttingBoard":Vector2(19.55,-1.34),"TableKnife":Vector2(19.18,-1.37),
	"Tomatoes":Vector2(19.34,-.86),"DillPickle":Vector2(19.65,-.86),
	"LambShoulder":Vector2(20.25,-1.28),"MeatGrinder":Vector2(19.74,-2.55),
	"MarinadeBowl":Vector2(20.12,-.49),"Salt":Vector2(19.23,-.43),
	"BlackPepper":Vector2(19.42,-.43),"Paprika":Vector2(19.61,-.43),
	"BurgerPress":Vector2(19.64,.06),"Mushrooms":Vector2(20.12,.08),
	"GrillTurner":Vector2(20.43,.48),"BurgerBun":Vector2(19.37,.65),"ServingTray":Vector2(19.86,1.25)
}
var fountain: Node3D
var griddle: Node3D
var dial: Node3D
var mince: Node3D
var coarse: Array[Node3D] = []
var raw := Props.finish(Color("ba5351"),0,Vector2(3,4))
var fat := Props.finish(Color("f7d8bd"))
var steel := Props.finish(Color("c5d4db"),.81)
var ebony := Props.finish(Color("282c33"),.15)
var stamp: Node3D
var crown: Node3D
var patty: Node3D
var patties: Array[Node3D] = []
var gouda: Array[Node3D] = []
var recipe_id: String
var double_order := false
var with_cheese := false
var salad: Node3D

var mushrooms: Array[Node3D] = []

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	recipe_id = food.FoodId
	double_order = recipe_id.begins_with("double_")
	with_cheese = recipe_id.ends_with("cheeseburger")
	add_child(grill_flames)
	var kitchen := get_parent().get_node("PrepareKitchen")
	var room: Dictionary = kitchen.food_storage
	fountain = kitchen.find_child("SodaFountain",true,false)
	var plate := kitchen.find_child("Cast-iron cooking surface",true,false) as MeshInstance3D
	dial = kitchen.find_child("Raised dial grip",true,false)
	griddle = Props.group(self,Vector3.ZERO)
	griddle.global_position = plate.to_global(Vector3.UP*plate.get_aabb().end.y)
	# Restrict this order to the matching set in the sauce cupboard.
	for unit in stockroom.items.values():
		if unit.kind=="DillPickle":
			for pickle in unit.node.find_children("Pickle*","Node3D",false,false):
				pickle.scale = Vector3(1.18,1.15,1.15)
		if unit.kind=="Tomatoes":
			var stock: Node3D = unit.node
			for i in 4:
				var fruit := stock.get_child(0) as Node3D
				fruit.scale = Vector3.ONE*1.86
				if i<3:
					fruit.reparent(unit.holder)
					fruit.position = Vector3(.10+i*.094,.058,-.078)
				else:
					fruit.position = Vector3.UP*.044
			stock.position.z = .066
		if unit.kind in SAUCES and unit.location=="یخچال":
			unit.available = false
	var cold: Node3D = room.fridge
	if with_cheese: stock_gouda(cold,stockroom)
	var shelf := cold.find_child("FridgeShelf_1_L",true,false) as Node3D
	var shoulder := ModelLibrary.instantiate_model("Materials/LambShoulder")
	shelf.add_child(shoulder)
	shoulder.position = Vector3.UP*.013
	stockroom.register("LambShoulder",shoulder,shelf,"یخچال",cold.find_child("FridgeDoorLeft",true,false))
	var cabinet: Node3D = room.spices
	shelf = cabinet.find_child("BasecabinetShelfSocket1",true,false)
	var motor := ModelLibrary.instantiate_model("Tools/MeatGrinder")
	shelf.add_child(motor)
	motor.position = Vector3(-.19,.003,0)
	var press := Props.group(shelf,Vector3(.19,.005,0))
	Props.ring(press,.106,.103,.008,.016,ebony)
	Props.ring(press,.096,.096,.019,.008,steel)
	Props.vessel(press,[Vector2(.083,.022),Vector2(.089,.022),Vector2(.089,.058),Vector2(.083,.058),Vector2(.083,.022)],steel)
	stamp = Props.group(press,Vector3.UP*.06)
	Props.ring(stamp,.08,.08,.005,.01,steel)
	Props.ring(stamp,.019,.016,.041,.065,steel)
	Props.block(stamp,Vector3(.14,.026,.034),Vector3.UP*.079,ebony)
	for pair in [["MeatGrinder",motor],["BurgerPress",press]]:
		var unit := stockroom.register(pair[0],pair[1],shelf,"کابینت زیر ادویه‌ها",cabinet.find_child("BasecabinetLeftHinge",true,false))
		unit.second_door = cabinet.find_child("BasecabinetRightHinge",true,false)
	var drawer := room.cutlery.find_child("Drawer 3",true,false) as Node3D
	shelf = drawer.find_child("DrawerContents*",true,false)
	var blade := Props.group(shelf,Vector3(-.12,.014,-.08))
	Props.block(blade,Vector3(.126,.004,.144),Vector3.ZERO,steel)
	Props.block(blade,Vector3(.032,.005,.102),Vector3(0,.015,.111),steel).rotation.x = -.29
	Props.block(blade,Vector3(.037,.023,.152),Vector3(0,.032,.222),ebony)
	for z in [.177,.264]: Props.ring(blade,.005,.005,.044,.002,steel).position.z = z
	stockroom.register("GrillTurner",blade,shelf,"کشوی کاردک",drawer,true)
	var rack: Node3D = room.bread_cabinet
	var pos := Vector3(.33,1.07,.085)
	for child in rack.get_children():
		if child is MeshInstance3D and child.position.distance_to(pos)<.05: child.hide()
	var bun := Props.group(rack,pos)
	make_bun(bun)
	stockroom.register("BurgerBun",bun,rack,"کمد نان",rack.get_node("BreadCabinetDoor"))
	var initial := status_marquee_copy
	super.start(food,chef,stockroom)
	if is_instance_valid(initial) and initial!=status_marquee_copy and not initial.get_parent(): initial.free()
	var table: Node3D = service.tables[2]
	table.get_node("TableSalt").position = Vector3(.20,.761,.32)
	table.get_node("TissueBox").position = Vector3(-.14,.761,.36)
	for setting in table.get_children():
		if setting.is_in_group("dining_place_settings"): setting.hide()

func stock_gouda(cold: Node3D, stockroom: Inventory) -> void:
	var shelf := cold.find_child("FridgeShelf_3_R",true,false) as Node3D
	var box := Props.group(shelf,Vector3(0,.015,0))
	var card := Props.finish(Color("fff1cf"),0,Vector2(18,18))
	var band := Props.finish(Color("164e58"))
	var gold := Props.finish(Color("ffb522"))
	Props.block(box,Vector3(.168,.004,.168),Vector3.ZERO,card)
	for side in [-1,1]:
		Props.block(box,Vector3(.004,.056,.166),Vector3(side*.082,.03,0),card)
		Props.block(box,Vector3(.168,.056,.004),Vector3(0,.03,side*.082),band)
	Props.print_label(box,"گودا",Vector3(0,.029,.085),.00045)
	var flap := Props.group(box,Vector3(0,.059,-.084))
	flap.name = "CartonLid"
	Props.block(flap,Vector3(.17,.003,.17),Vector3(0,0,.084),card)
	Props.block(flap,Vector3(.17,.001,.054),Vector3(0,.002,.084),band)
	Props.ring(flap,.028,.028,.004,.002,gold).position.z = .084
	var film := Props.finish(Color("c3edff55"))
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	film.roughness = .09
	var seam := Props.finish(Color("d7e9e9"),.3)
	for i in 6:
		var packet := Props.group(box,Vector3(0,.007+.008*i,0))
		packet.name = "Packet%d"%i
		var cheese := Props.block(packet,Vector3(.131,.005,.131),Vector3.ZERO,Props.finish(Color("ffc223")))
		cheese.name = "Slice"
		for side in [-1,1]:
			var wrap := Props.group(packet,Vector3(-.074,.0034*side,0))
			wrap.name = "TopFilm" if side>0 else "BottomFilm"
			Props.block(wrap,Vector3(.148,.0004,.145),Vector3(.074,0,0),film)
			Props.block(wrap,Vector3(.007,.0006,.145),Vector3(.144,0,0),seam)
	stockroom.register("GoudaBox",box,shelf,"یخچال",cold.find_child("FridgeDoorRight",true,false))

func unwrap_gouda() -> void:
	var box := prop("GoudaBox")
	await close_up(box.global_position+Vector3.UP*.06)
	await slide(box.get_node("CartonLid"),"rotation:x",-2.15,.5)
	for i in 2:
		var packet := box.get_node("Packet%d"%(5-i)) as Node3D
		var cheese := packet.get_node("Slice") as Node3D
		# Peel each packet in midair and take the slice straight to the grill.
		await slide(packet,"position:y",.19,.39)
		await close_up(packet.global_position)
		var film := packet.get_node("TopFilm") as Node3D
		await slide(film,"rotation:z",PI*.91,.68)
		cheese.reparent(self)
		await slide(cheese,"global_position:y",cheese.global_position.y+.087,.32)
		await slide(packet,"position:x",-.17,.32)
		packet.hide()
		var meat := patties[i%patties.size()]
		var height := .033 if i==0 or patties.size()==2 else .038
		await move_food(cheese,griddle,Vector3(meat.position.x,height,meat.position.z),Vector3.ONE)
		await slide(cheese,"rotation:y",.32 if i==0 else -.38,.24)
		cheese.reparent(meat)
		gouda.append(cheese)
	await slide(box.get_node("CartonLid"),"rotation:x",0.,.4)

func warm_gouda() -> void:
	await grill_view()
	var soften := create_tween().set_parallel()
	for cheese in gouda:
		soften.tween_property(cheese,"scale",Vector3(1.035,.83,1.035),1.1)
		soften.tween_property(cheese.mesh.material,"albedo_color",Color("ffac0d"),1.1)
	await soften.finished
	await stop_griddle()

func make_bun(bun: Node3D) -> void:
	var crust := Props.finish(Color("ce7227"),0,Vector2(5,3))
	var crumb := Props.finish(Color("ffdf9c"))
	Props.ring(bun,.078,.088,.014,.026,crust)
	Props.ring(bun,.088,.088,.028,.004,crumb)
	crown = Props.group(bun,Vector3.UP*.031)
	Props.vessel(crown,[Vector2(.001,0),Vector2(.089,0),Vector2(.088,.014),Vector2(.082,.026),Vector2(.07,.036),Vector2(.048,.043),Vector2(.022,.047),Vector2(.001,.048)],crust)
	for i in 92:
		var a := i*2.4
		var r := .067*sqrt((i+.5)/92.)
		var seed := Props.oval(crown,Vector3(r*cos(a),.0485-2.48*r*r,r*sin(a)),Vector3(.005,.0018,.0025),crumb)
		seed.rotation.y = a*1.8

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for k in kinds: titles.append(TITLES.get(k,Inventory.NAMES.get(k,k)))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/"+recipe_id+"/sound/"+cue+".mp3")

func announce_open(_cue: String) -> void:
	pass

func present_pickup(unit: Dictionary) -> void:
	if unit==current and not game_audio.replaying:
		narrate(voice_for(unit.kind))
		if narrator.playing: await narrator.finished

func collection_aisle() -> float:
	return 4.8 if current.kind=="BurgerBun" else super.collection_aisle()

func staging_slot(slot: int) -> Vector3:
	var pos: Vector2 = DESK[batch[slot-count].kind]
	return Vector3(pos.x,.905,pos.y)

func serving_vessel() -> Dictionary:
	return picked.get("ServingTray",{})

func interaction_point() -> Vector3:
	match steps[step].Action:
		"griddle","flip","warm_gouda": return griddle.global_position
		"soda": return fountain.global_position
	var target: String = steps[step].get("Target","")
	if picked.has(target) and steps[step].Action not in ["bring_cart","push_cart"]: return prop(target).global_position
	return super.interaction_point()

func frame(point: Vector3) -> void:
	await visit(point+Vector3(-.38,.42,.28),point,52.)

func cook(action_id: String) -> void:
	if not game_audio.replaying: narrate(voice_for(action_id))
	match action_id:
		"slice": await slice_salad()
		"grind":
			await grind(false)
			await return_item("MarinadeBowl")
			await wash_tools()
		"mix": await mix_meat()
		"press":
			for i in patties.size():
				await shape_patty(patties[i])
				var x := (i-.5)*.18 if double_order else 0.
				await move_food(patties[i],prop("CuttingBoard"),Vector3(x,.036,0))
		"unwrap_gouda": await unwrap_gouda()
		"warm_gouda": await warm_gouda()
		"griddle": await start_griddle()
		"flip": await turn_food()
		"assemble": await build_burger()
		"soda": await pour_soda()
		"cart_sauces":
			var tray := prop("ServingTray")
			for i in SAUCES.size():
				var at := tray.to_global(Vector3(-.248+.104*i,.013,.118))
				await move_item(SAUCES[i],at,"روی چرخ سرو",tray)
			await frame(tray.global_position)
		_: await serve_course(action_id)
	if narrator.playing: await narrator.finished

func tomato_half(parent: Node3D, radius: float, thickness: float, color: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := Props.finish(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	var top := Vector3.UP*thickness
	for i in 24:
		var a := Vector3.RIGHT.rotated(Vector3.UP,PI*i/24.)*radius
		var b := Vector3.RIGHT.rotated(Vector3.UP,PI*(i+1)/24.)*radius
		for v in [top,a+top,b+top,Vector3.ZERO,b,a,a,b,b+top,a,b+top,a+top]:
			surface.add_vertex(v)
	var edge := Vector3.RIGHT*radius
	for v in [-edge,edge,edge+top,-edge,edge+top,top-edge]:
		surface.add_vertex(v)
	surface.generate_normals()
	var segment := MeshInstance3D.new()
	segment.mesh = surface.commit()
	parent.add_child(segment)

func slice_salad() -> void:
	var board := prop("CuttingBoard")
	var knife := prop("TableKnife")
	var jar := prop("DillPickle")
	var lid := jar.get_node("Lid") as Node3D
	await close_up(jar.global_position+Vector3.UP*.09)
	await slide(lid,"position",Vector3(-.13,.20,0),.36)
	var pickle := jar.get_node("Pickle0") as Node3D
	await slide(pickle,"position:y",.24,.32)
	await move_food(pickle,board,Vector3(-.081,.041,0),pickle.scale)
	await slide(lid,"position",Vector3.UP*.155,.36)
	var tomato := prop("Tomatoes").get_child(0) as Node3D
	await move_food(tomato,board,Vector3(.072,.067,0))
	await move_item("TableKnife",board.global_position+Vector3.UP*.15,"تخته")
	await close_up(board.global_position+Vector3.UP*.045)
	salad = Props.group(board,Vector3(0,.024,.096))
	await cut_at(knife,board.to_global(Vector3(.072,.023,0)))
	for i in 4:
		await cut_at(knife,board.to_global(Vector3(.046+.016*i,.023,0)))
		tomato.scale.x *= .7
		var piece := Props.group(board,tomato.position)
		tomato_half(piece,.044,.006,Color("b83324"))
		tomato_half(piece,.040,.0068,Color("ee6541"))
		for j in 5:
			var a := (j+.5)*PI/5.
			Props.oval(piece,Vector3(.022*cos(a),.007,-.022*sin(a)),Vector3(.004,.001,.002),Props.finish(Color("ffcf77")))
		slices.append(piece)
		await move_food(piece,salad,Vector3(-.105+.070*i,.003,0),Vector3.ONE,false)
	tomato.hide()
	for i in 6:
		await cut_at(knife,board.to_global(Vector3(-.081,.024,-.0175+i*.007)),PI/2)
		pickle.scale.z *= .76
		var piece := Props.group(board,pickle.position)
		Props.block(piece,Vector3(.119,.008,.007),Vector3.UP*.004,Props.finish(Color("b9c665")))
		Props.block(piece,Vector3(.119,.0016,.007),Vector3.UP*.008,Props.finish(Color("416128")))
		slices.append(piece)
		await move_food(piece,salad,Vector3(0,.003,-.05-.009*i),Vector3.ONE,false)
	pickle.hide()
	await slide(knife,"global_rotation",Vector3.ZERO,.23)
	await return_item("TableKnife")
	await move_food(salad,self,Vector3(19.46,.908,.28))

func mix_meat() -> void:
	var bowl := prop("MarinadeBowl")
	for pair in [["Salt","fff3d8"],["BlackPepper","372517"],["Paprika","b32e16"]]:
		await add_to_bowl(pair[0],Color(pair[1]),true)
		for i in 24:
			var at := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.064*sqrt(i/24.)
			Props.oval(mince,at+Vector3.UP*.082,Vector3(.005,.004,.005),Props.finish(Color(pair[1])))
	await close_up(bowl.global_position+Vector3.UP*.075)
	for i in 8:
		await slide(mince,"rotation:y",.85*(i+1),.18)
		await slide(mince,"scale",Vector3(.88,.8,.88) if i%2 else Vector3(.78,1.14,.78),.12)
	patty = Props.group(bowl,Vector3.UP*.061)
	Props.ring(patty,.074,.074,0,.024,raw)
	for i in 190:
		var r := .074*sqrt(i/190.)
		var position_on_disk := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r
		Props.oval(patty,position_on_disk+Vector3.UP*.011,Vector3(.016,.006,.013),fat if i%14==0 else raw)
	patty.scale = Vector3(.67,2.6,.67)
	patties.append(patty)
	if double_order:
		var second := patty.duplicate() as Node3D
		bowl.add_child(second)
		patties.append(second)
		patty.position.x = -.051
		second.position.x = .051
	mince.hide()

func shape_patty(piece: Node3D) -> void:
	var press := prop("BurgerPress")
	await close_up(press.global_position+Vector3.UP*.09)
	await slide(stamp,"position",Vector3(.22,.16,0),.48)
	await move_food(piece,press,Vector3.UP*.056)
	await slide(stamp,"position",Vector3.UP*.092,.48)
	var compression := create_tween().set_parallel()
	compression.tween_property(stamp,"position:y",.05,.64)
	compression.tween_property(piece,"position:y",.036,.64)
	compression.tween_property(piece,"scale",Vector3.ONE,.64)
	await compression.finished
	game_audio.effect("click")
	await slide(stamp,"position:y",.18,.42)
	await slide(stamp,"position",Vector3(.21,.01,0),.42)

func grill_view() -> void:
	var at := griddle.global_position
	await visit(at+Vector3(-.32,.56,.015),at+Vector3.UP*.022,46.)

func start_griddle() -> void:
	await close_up(dial.global_position)
	await slide(dial,"rotation:z",1.2,.32)
	game_audio.effect("click")
	await grill_view()
	var oil := prop("Oil")
	var cap := oil.find_child("Screw cap*",true,false) as Node3D
	var end := griddle.global_position+Vector3.UP*.002
	var tilt := -2.04
	await move_item("Oil",end+Vector3.UP*.15-(Vector3.UP*.29).rotated(Vector3.BACK,tilt),"گریل")
	if cap: cap.hide()
	await slide(oil,"rotation:z",tilt,.34)
	await grill_view()
	var film := surface_disc(griddle,Vector3.UP*.001,.109,.001,COOKING_OIL)
	film.name = "ThinOil"
	film.scale = Vector3(.05,1,.05)
	create_tween().tween_property(film,"scale",Vector3(1,1,1.85),.86)
	await stream_between(oil.to_global(Vector3.UP*.29),end,COOKING_OIL,.86,.0025)
	await slide(oil,"rotation:z",0.,.26)
	if cap: cap.show()
	await return_item("Oil")
	await grill_view()
	for i in patties.size():
		var x := (i-.5)*.179 if double_order else 0.
		await move_food(patties[i],griddle,Vector3(x,.015,-.104),Vector3.ZERO,false)
	await move_item("Mushrooms",griddle.global_position+Vector3(-.26,.2,.12),"گریل")
	await grill_view()
	var portions := prop("Mushrooms").find_children("Portion*","Node3D",true,false)
	for i in portions.size():
		var piece := portions[portions.size()-1-i] as Node3D
		mushrooms.append(piece)
		piece.reparent(griddle)
		var dest := Vector3((i%4-1.5)*.052,.009,.064+.053*floori(i/4.))
		await slide(piece,"position",dest,.14)
	await return_item("Mushrooms")
	await grill_view()
	show_steam(griddle,.038)
	game_audio.effect("sizzle")
	await get_tree().create_timer(1.3).timeout

func turn_food() -> void:
	var blade := prop("GrillTurner")
	for i in range(patties.size()-1,-1,-1):
		var piece := patties[i]
		var center := piece.global_position
		await move_item("GrillTurner",center+Vector3(-.19,.07,0),"گریل")
		await slide(blade,"global_rotation:y",-PI/2,.3)
		await grill_view()
		await slide(blade,"global_position",center-Vector3.UP*.012,.52)
		piece.reparent(blade)
		await slide(blade,"global_position:y",center.y+.125,.41)
		piece.reparent(griddle)
		await slide(blade,"global_position:x",center.x-.19,.18)
		raw.albedo_color = Color("754026")
		fat.albedo_color = Color("c7864a")
		await slide(piece,"rotation:x",PI,.41)
		await slide(piece,"position:y",.015,.24)
	var browned := {}
	for i in 3:
		await slide(blade,"position",griddle.global_position+Vector3(-.14,.007,.064+i*.053),.26)
		var stir := create_tween().set_parallel()
		stir.tween_property(blade,"global_position:x",griddle.global_position.x+.09,.49)
		for j in mushrooms.size():
			if floori(j/4.)!=i: continue
			var m := mushrooms[j]
			stir.tween_property(m,"position",Vector3(.052*(1.5-j%4),.011,.071+.05*i),.46)
			stir.tween_property(m,"rotation:x",PI,.46)
			for mesh: MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
				for surface in mesh.mesh.get_surface_count():
					var finish := mesh.get_active_material(surface) as StandardMaterial3D
					if finish and not browned.has(finish):
						browned[finish] = true
						finish.albedo_color *= Color("d9aa79")
		await stir.finished
	await slide(blade,"global_rotation:y",0.,.22)
	await return_item("GrillTurner")
	await grill_view()
	await time_card(griddle.global_position+Vector3.UP*.22,"پس از پخت کامل دو طرف")
	if not with_cheese: await stop_griddle()

func stop_griddle() -> void:
	steam.emitting = false
	await slide(dial,"rotation:z",0.,.32)
	game_audio.effect("click")

func build_burger() -> void:
	var bun := prop("BurgerBun")
	var tray := prop("ServingTray")
	var paper := Props.group(self,Vector3(19.78,.91,1.74))
	paper.name = "SandwichPaper"
	Props.block(paper,Vector3(.31,.001,.204),Vector3.ZERO,Props.finish(Color("fff4d7"),0,Vector2(15,15)))
	var ink := Props.finish(Color("b33822"))
	for side in [-1,1]:
		for i in 20:
			Props.block(paper,Vector3(.01,.0003,.007),Vector3((i-9.5)*.015,.00065,.093*side),ink)
	await move_food(paper,tray,Vector3(-.062,.011,-.048))
	await move_food(bun,tray,Vector3(-.062,.012,-.048))
	await close_up(bun.global_position+Vector3.UP*.055)
	await slide(crown,"position",Vector3(.198,.002,-.07),.46)
	var height := .045
	for piece in patties:
		await move_food(piece,bun,Vector3.UP*height)
		height += .029
		for cheese in gouda:
			if cheese.get_parent()==piece: height += .005
	var extra := height-.074
	await close_up(bun.global_position+Vector3.UP*.064)
	for i in mushrooms.size():
		var dest := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.053*sqrt(float(i)/mushrooms.size())
		await move_food(mushrooms[i],bun,dest+Vector3.UP*(.064+extra),Vector3.ZERO,false)
	for i in slices.size():
		var angle := i*TAU/4. if i<4 else (i-4)*TAU/6.
		var dest := Vector3.RIGHT.rotated(Vector3.UP,angle)*.032 if i<4 else Vector3(0,0,(i-6.5)*.013)
		await move_food(slices[i],bun,dest+Vector3.UP*(extra+(.075 if i<4 else .084)),Vector3.ONE,false)
		slices[i].rotation.y = angle-PI/2 if i<4 else .22
	await slide(crown,"position",Vector3.UP*.18,.37)
	await slide(crown,"position",Vector3.UP*(.094+extra),.54)
	await frame(bun.global_position+Vector3.UP*.06)

func portion_shoulder() -> Array[Node3D]:
	var board := prop("CuttingBoard")
	var focus := board.global_position+Vector3.UP*.022
	var shoulder := prop("LambShoulder")
	var knife := prop("TableKnife")
	await move_item("LambShoulder",focus,"تختهٔ برش")
	await move_item("TableKnife",focus+Vector3.UP*.16,"تختهٔ برش")
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.24)
	var edge: Vector3 = knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	await close_up(focus)
	var chunks: Array[Node3D] = []
	for i in 5:
		var contact := focus+Vector3(-.102+i*.023,0,0)-edge
		await slide(knife,"global_position",contact+Vector3.UP*.136,.23)
		await slide(knife,"global_position",contact,.19)
		game_audio.effect("place")
		shoulder.scale.x -= .09
		shoulder.global_position.x += .012
		for j in 2:
			var piece := Node3D.new()
			board.add_child(piece)
			piece.global_position = contact+edge+Vector3(0,.022,(j-.5)*.076)
			Props.oval(piece,Vector3.ZERO,Vector3(.043,.04,.063),raw)
			Props.oval(piece,Vector3(.006,.013,.004),Vector3(.024,.014,.048 if j else .023),fat).rotation.y=.4*i
			chunks.append(piece)
			await slide(piece,"position",Vector3(-.151+.036*i,.043,(j-.5)*.085),.15)
	await slide(knife,"global_rotation",Vector3.ZERO,.22)
	await return_item("TableKnife")
	await return_item("LambShoulder")
	await close_up(focus)
	return chunks

func grinder_audio() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = 22050
	wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wave.loop_end = wave.mix_rate*2
	var data := PackedByteArray()
	data.resize(wave.loop_end*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 413
	var noise := 0.
	for i in wave.loop_end:
		var t := TAU*i/wave.mix_rate
		var phase := 94*t+.52*sin(5*t)+.18*sin(13*t)
		noise = .64*noise+.36*rng.randf_range(-1.,1.)
		var sample := .31*sin(phase)+.17*sin(phase*2)+.09*sin(phase*7)+(.36+.2*sin(23*t))*noise
		data.encode_s16(i*2,int(sample*27000))
	wave.data = data
	player.stream = wave
	player.volume_db = -14
	if not game_audio.replaying: player.play()
	return player


func grind(second: bool) -> void:
	var motor := prop("MeatGrinder")
	var bowl := prop("MarinadeBowl")
	var feed := motor.to_global(Vector3(0,.27,.117))
	var outlet := motor.to_global(Vector3(0,.12,.183))
	var chunks: Array[Node3D] = []
	if not second:
		chunks = await portion_shoulder()
		await move_item("MarinadeBowl",outlet+Vector3(0,-.12,.071),"زیر چرخ گوشت")
	else:
		chunks.assign(coarse)
		for i in chunks.size():
			await move_food(chunks[i],prop("CuttingBoard"),Vector3((i%5-2)*.05,.044,.05 if i>=5 else -.05),Vector3.ZERO,false)
	await close_up(motor.global_position+Vector3(0,.14,.12))
	game_audio.effect("click")
	var motor_sound := grinder_audio()
	mince = Node3D.new()
	bowl.add_child(mince)
	for i in chunks.size():
		var piece := chunks[i]
		await slide(piece,"global_position",feed+Vector3.UP*.054,.31)
		await slide(piece,"global_position",feed-Vector3.UP*.04,.23)
		piece.hide()
		motor_sound.pitch_scale = .88+.025*(i%3)
		var clump := Node3D.new()
		mince.add_child(clump)
		clump.global_position = outlet+Vector3.BACK*.015
		if not second: coarse.append(clump)
		for j in (44 if second else 28):
			var a := j*2.4
			var w := .005 if second else .007
			Props.oval(clump,Vector3(.026*sqrt((j+1.)/44.)*cos(a),.026*sqrt((j+1.)/44.)*sin(a),.006*sin(j)),Vector3(w,w,.054),fat if j%7==0 else raw).rotation.y=.26*sin(j)
		motor_sound.pitch_scale = 1.
		clump.scale = Vector3(.65,.65,.1)
		await slide(clump,"scale",Vector3.ONE,.18)
		await slide(clump,"position",Vector3(.047*cos(i*2.4),.037+.003*i,.045*sin(i*2.4)),.22)
	await create_tween().tween_property(motor_sound,"pitch_scale",.49,.28).finished
	motor_sound.queue_free()
	game_audio.effect("click")
	if second:
		await return_item("MarinadeBowl")
		await wash_tools()

func cut_at(knife: Node3D, point: Vector3, yaw := 0.0) -> void:
	# The tapered edge lies along local +X. Keep it facing the board for every cut.
	knife.global_basis = Basis(Vector3.UP,yaw) * Basis(Vector3.BACK,-PI/2)
	var edge: Vector3 = knife.global_basis * Vector3(knife.get_meta("cutting_edge"))
	await slide(knife,"global_position",point-edge+Vector3.UP*.07,.23)
	await slide(knife,"global_position",point-edge,.24)
	await slide(knife,"global_position",point-edge+Vector3.UP*.05,.18)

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
