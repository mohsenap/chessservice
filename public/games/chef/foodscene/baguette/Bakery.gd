extends "user://foodscene/shared/RecipeFlow.gd"

const Props := preload("user://foodscene/chocolate_cake/PastryProps.gd")
const LABELS := {"MixBowl":"کاسهٔ بزرگ خمیر","BreadFlour":"آرد نان","Yeast":"خمیرمایهٔ فوری","Sesame":"کنجد","KebabButter":"کره","OvenSheet":"سینی پخت نان","WashCup":"پیالهٔ رومال","BreadLame":"تیغ نانوایی","BenchScraper":"کاردک خمیر"}
const SLOTS := {
	"Scale":Vector2(.53,.31),"MixBowl":Vector2(.13,.31),"BreadFlour":Vector2(-.18,.37),
	"Water":Vector2(-.36,.37),"Yeast":Vector2(-.53,.37),"FineSalt":Vector2(-.69,.37),
	"CasterSugar":Vector2(-.86,.37),"KebabButter":Vector2(.86,.38),"Sesame":Vector2(-1.03,.37),
	"Egg":Vector2(.92,.13),"WashCup":Vector2(.67,.06),"Whisk":Vector2(1.08,.06),
	"BenchScraper":Vector2(.49,-.26),"OvenSheet":Vector2(-.74,-.19),"BreadLame":Vector2(-1.19,-.18),
	"PastryBrush":Vector2(-1.19,-.18),"OvenMitts":Vector2(-1.52,-.17)
}
const TINT := {"BreadFlour":"fff4d6","Yeast":"cfa46f","Water":"a3d7ed","CasterSugar":"fffdf6","FineSalt":"ffffff","Sesame":"f1d591"}
var key: String
var buns := false
var bench: Vector3
var stone: Node3D
var rack: Node3D
var dough: MeshInstance3D
var wash: MeshInstance3D
var scale_label: Label3D
var weight := 0.
var loaves: Array[Node3D] = []
var crust := Props.finish(Color("edd1a0"),0,Vector2(4,6))
var steel := Props.finish(Color("98a8b0"),.76)
var wood := Props.finish(Color("9c562a"),0,Vector2(2,8))
var flour := Props.finish(Color("fff2da"))
var cloth: MeshInstance3D

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	key = food.FoodId
	buns = key=="burger_buns"
	var kitchen := get_parent().get_node("PrepareKitchen")
	var room: Dictionary = kitchen.food_storage
	bench = kitchen.get_node("WorkTable2").global_position+Vector3(0,.905,-.43)
	stone = kitchen.bread_oven.find_child("BakingStoneSocket",true,false)
	rack = room.cooling_rack
	stock_bakery(room,stockroom)
	var initial := status_marquee_copy
	super.start(food,chef,stockroom)
	if is_instance_valid(initial) and initial!=status_marquee_copy and not initial.get_parent(): initial.free()

func stock_bakery(room: Dictionary, stockroom: Inventory) -> void:
	# Enlarge only the bowl mesh so dough and ingredient animations use world units.
	for unit in stockroom.items.values():
		if unit.kind=="MixBowl":
			for part in unit.node.get_children():
				if part is MeshInstance3D: part.scale = Vector3(1.46,1.32,1.46)
	var shelf := room.oils.find_child("WallcabinetShelfSocket1",true,false) as Node3D
	for spec in [["BreadFlour",-.24],["Yeast",-.06],["Sesame",.12]]:
		if not buns and spec[0]=="Sesame": continue
		var jar := Props.group(shelf,Vector3(spec[1],.004,0))
		Props.build(jar,spec[0],LABELS[spec[0]])
		var lid := jar.get_node("Lid") as MeshInstance3D
		lid.material_override = Props.finish(Color({"BreadFlour":"9c4d28","Yeast":"377c83","Sesame":"daa137"}[spec[0]]),.32)
		jar.scale = Vector3.ONE*(1.12 if spec[0]=="BreadFlour" else .78)
		var unit := stockroom.register(spec[0],jar,shelf,"کابینت مواد غذایی",room.oils.find_child("WallcabinetLeftHinge",true,false))
		unit.second_door = room.oils.find_child("WallcabinetRightHinge",true,false)
	shelf = room.dishes.find_child("BasecabinetShelfSocket1",true,false)
	var pan := Props.group(shelf,Vector3.UP*.006)
	var dark := Props.finish(Color("495661"),.78)
	Props.block(pan,Vector3(.55,.006,.428),Vector3.UP*.003,dark)
	for side in [-1,1]:
		Props.block(pan,Vector3(.006,.022,.428),Vector3(.272*side,.012,0),steel)
		Props.block(pan,Vector3(.55,.022,.006),Vector3(0,.012,.211*side),steel)
		Props.block(pan,Vector3(.027,.006,.125),Vector3(.285*side,.02,0),dark)
	Props.block(pan,Vector3(.53,.001,.409),Vector3.UP*.007,Props.finish(Color("f5e0bd"),0,Vector2(9,9)))
	var entry := stockroom.register("OvenSheet",pan,shelf,"کابینت ظروف",room.dishes.find_child("BasecabinetLeftHinge",true,false))
	entry.second_door = room.dishes.find_child("BasecabinetRightHinge",true,false)
	var drawer := room.cutlery.find_child("Drawer 3",true,false) as Node3D
	shelf = drawer.find_child("DrawerContents*",true,false)
	var scraper := Props.group(shelf,Vector3(-.088 if not buns else 0.,.023,.108))
	Props.block(scraper,Vector3(.135,.002,.089),Vector3.ZERO,steel)
	Props.block(scraper,Vector3(.14,.022,.024),Vector3(0,.009,.045),wood)
	stockroom.register("BenchScraper",scraper,shelf,"کشوی بالای آشپزخانه",drawer,true)
	if not buns:
		var lame := Props.group(shelf,Vector3(.085,.022,.108))
		Props.block(lame,Vector3(.019,.014,.12),Vector3(0,0,.042),wood)
		Props.block(lame,Vector3(.008,.004,.06),Vector3(0,0,-.042),steel)
		Props.block(lame,Vector3(.026,.001,.044),Vector3(0,0,-.08),steel).rotation.y = .32
		stockroom.register("BreadLame",lame,shelf,"کشوی بالای آشپزخانه",drawer,true)
		return
	shelf = room.fridge.find_child("FridgeShelf_3_R",true,false)
	var butter := ModelLibrary.instantiate_model("Materials/KebabButter")
	shelf.add_child(butter)
	butter.position = Vector3(.05,.014,0)
	stockroom.register("KebabButter",butter,shelf,"یخچال",room.fridge.find_child("FridgeDoorRight",true,false))
	shelf = room.dishes.find_child("WallcabinetShelfSocket2",true,false)
	var cup := Props.group(shelf,Vector3(-.19,.006,0))
	Props.vessel(cup,[Vector2(.001,0),Vector2(.046,0),Vector2(.072,.062),Vector2(.068,.062),Vector2(.042,.005),Vector2(.001,.005)],Props.finish(Color("207882")))
	stockroom.register("WashCup",cup,shelf,"کابینت ظروف",room.dishes.find_child("WallcabinetLeftHinge",true,false))

func item_names(kinds: Array) -> String:
	var labels := PackedStringArray()
	for kind in kinds: labels.append(LABELS.get(kind,Inventory.NAMES.get(kind,kind)))
	return "، ".join(labels)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/"+key+"/sound/"+cue+".mp3")

func refresh() -> void:
	super.refresh()
	if step==steps.size():
		update_status_marquee(dish_name+"  •  چهار نان روی قفسه")
		hint.text = "نان‌ها در حال خنک شدن‌اند."

func speak_step() -> void:
	if game_audio.replaying: return
	if step==steps.size(): narrate(voice_for("finished"))
	elif carrying: narrate(voice_for("deliver"))

func announce_open(_cue: String) -> void:
	pass

func collect() -> void:
	if current.kind!="BenchScraper":
		await super.collect()
		return
	var drawer: Node3D = current.opener
	var closed := drawer.position.z
	var front := drawer.global_basis.z.normalized()
	var focus: Vector3 = current.holder.to_global(Vector3(0,.023,.108))
	await visit(focus+front*1.16+Vector3.UP*.62,focus,53.)
	game_audio.effect("drawer")
	await slide(drawer,"position:z",closed+.52,.46)
	focus = current.holder.to_global(Vector3(0,.023,.108))
	var aspect := camera.get_viewport().get_visible_rect().size.aspect()
	var distance := maxf(.52,.52/aspect)
	await visit(focus+(Vector3.UP+front*.22)*distance,focus,46.)
	if not game_audio.replaying:
		narrate(voice_for("BenchScraper"))
		if narrator.playing: await narrator.finished
	await get_tree().create_timer(.8).timeout
	var lift := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for unit in batch:
		var item: Node3D = unit.node
		inventory.move(unit,camera,"دست آشپز")
		lift.tween_property(item,"position",Vector3(item.position.x,-.055,-distance*.78),.42)
	await lift.finished
	game_audio.effect("place")
	await visit(focus+front*.81+Vector3.UP*.56,focus,56.)
	await slide(drawer,"position:z",closed,.38)
	game_audio.effect("close")

func present_pickup(unit: Dictionary) -> void:
	if unit.kind=="OvenSheet":
		var target: Vector3 = unit.node.global_position
		await visit(target+Vector3(0,.17,.89),target,52.)
	if not game_audio.replaying:
		narrate(voice_for(unit.kind))
		if narrator.playing: await narrator.finished

func staging_slot(slot: int) -> Vector3:
	var offset: Vector2 = SLOTS[batch[slot-count].kind]
	return bench+Vector3(offset.x,0,offset.y)

func staging_approach() -> Vector3:
	return Vector3(19,1.58,4.73)

func collection_aisle() -> float:
	return -4.8

func prop(kind: String) -> Node3D:
	return picked[kind].node

func interaction_point() -> Vector3:
	if steps[step].Action in ["bake","cool"]: return Vector3(stone.global_position.x,1.19,4.87)
	var target: String = steps[step].Target
	return prop(target).global_position if picked.has(target) else bench

func frame(at: Vector3, distance := .68) -> void:
	await visit(at+Vector3(.15,.82,-.64)*distance,at,48.)

func card(at: Vector3, words: String) -> void:
	var label := Props.print_label(self,words,at,.00065)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 36
	label.modulate = Color("fff4cb")
	label.outline_size = 9
	await get_tree().create_timer(1.65).timeout
	label.queue_free()

func oval(parent: Node3D, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.
	mesh.height = 2.
	mesh.radial_segments = 24
	mesh.rings = 12
	var shape := Props.part(parent,mesh,at,mat)
	shape.scale = radii
	return shape

func carry(node: Node3D, at: Vector3) -> void:
	var h := maxf(node.global_position.y,at.y)+.155
	await slide(node,"global_position",Vector3(node.global_position.x,h,node.global_position.z),.22)
	await slide(node,"global_position",Vector3(at.x,h,at.z),.4)
	await slide(node,"global_position",at,.25)

func liquid(top: Vector3, end: Vector3, tint: Color) -> void:
	var mat := Props.finish(tint)
	mat.roughness = .18
	if tint.a<1: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ribbon := Props.ring(self,.004,.005,0,top.distance_to(end),mat)
	ribbon.global_position = (top+end)*.5
	ribbon.global_basis = Basis(Quaternion(Vector3.UP,end.direction_to(top)))
	game_audio.effect("pour")
	await get_tree().create_timer(.62).timeout
	ribbon.queue_free()

func egg_wash() -> void:
	var cup := prop("WashCup")
	var egg := prop("Egg")
	var center := cup.global_position
	await frame(center+Vector3.UP*.06)
	await carry(egg,center+Vector3.UP*.15)
	game_audio.effect("click")
	egg.hide()
	await liquid(egg.global_position,center+Vector3.UP*.025,Color("ffd359"))
	wash = Props.ring(cup,.046,.056,.019,.024,Props.finish(Color("ffbf33")))
	var whisk := prop("Whisk")
	await carry(whisk,center+Vector3.UP*.16)
	await slide(whisk,"rotation:z",1.28,.28)
	for i in 16:
		var at := center+Vector3.UP*.047+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*.026
		await slide(whisk,"global_position",at-whisk.global_basis*Vector3(-.06,.034,0),.08)
	await slide(whisk,"rotation:z",0.,.24)
	await carry(whisk,picked.Whisk.desk)

func weigh(kind: String, grams: float) -> void:
	var bowl := prop("MixBowl")
	var jar := prop(kind)
	var home := jar.global_position
	var at := bowl.global_position+Vector3.UP*.092
	var amount := Props.print_label(self,item_names([kind])+"  •  "+str(grams)+" g",at+Vector3.UP*.245,.00055)
	amount.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	amount.no_depth_test = true
	var cap := jar.get_node("Lid") as Node3D
	cap.hide()
	var tilt := 2.08
	var spout := Vector3.UP*.172*jar.scale.y
	var from := at+Vector3.UP*.151
	await slide(jar,"global_position",from-spout.rotated(Vector3.BACK,tilt),.41)
	await slide(jar,"rotation:z",tilt,.27)
	if kind=="Water":
		await liquid(from,at,Color("9ed8e699"))
	else:
		await pour_ingredient(kind,from,at,.57,Color(TINT[kind]))
	weight += grams
	scale_label.text = str(weight)+" g"
	var mound := oval(bowl,Vector3(0,.057+.003*bowl.get_child_count(),0),Vector3(.084,.012,.084)*clampf(sqrt(grams/90.),.22,1.),Props.finish(Color(TINT[kind])))
	mound.add_to_group("measured_powder")
	await slide(jar,"rotation:z",0.,.22)
	await slide(jar,"global_position",home,.32)
	amount.queue_free()
	cap.show()

func mix(starter: bool) -> void:
	var bowl := prop("MixBowl")
	if not dough:
		scale_label = prop("Scale").find_children("*","Label3D",true,false)[0]
		scale_label.rotation.z = PI
		scale_label.position.z = -.092
		await carry(bowl,prop("Scale").global_position+Vector3(0,.038,.016))
	var at := bowl.global_position+Vector3.UP*.085
	await frame(at,.82)
	if starter:
		await weigh("BreadFlour",120)
		await weigh("Water",113)
		await weigh("Yeast",.2)
	elif buns:
		await weigh("BreadFlour",210)
		await weigh("Water",99)
		await weigh("Yeast",4.5)
		await weigh("FineSalt",3.5)
		await weigh("CasterSugar",25)
		var butter := prop("KebabButter")
		await carry(butter,at+Vector3.UP*.09)
		await slide(butter,"global_position",at,.25)
		butter.hide()
		var cup := prop("WashCup")
		await carry(cup,at+Vector3(.076,.134,0))
		await slide(cup,"rotation:z",1.44,.3)
		await liquid(cup.to_global(Vector3(.06,.062,0)),at,Color("ffcb41"))
		wash.scale.y = .5
		wash.position.y = .014
		await slide(cup,"rotation:z",0.,.25)
		await carry(cup,picked.WashCup.desk)
		weight += 39
		scale_label.text = str(weight)+" g"
	else:
		await weigh("BreadFlour",420)
		await weigh("Water",255)
		await weigh("Yeast",4.8)
		await weigh("FineSalt",12)
	for part in bowl.get_children():
		if part.is_in_group("measured_powder"): part.queue_free()
	if not dough:
		dough = oval(bowl,Vector3.UP*.049,Vector3(.074,.032,.074),Props.finish(Color("ecd19a"),0,Vector2(4,5)))
	for i in 10:
		var a := i*TAU/5.
		await slide(dough,"position",Vector3(.015*cos(a),.052,.015*sin(a)),.095)
		dough.scale.x = .074+.012*cos(a)
	dough.position = Vector3.UP*.051
	dough.scale = Vector3(.074,.033,.074) if starter else Vector3(.088,.046,.088)

func rest_dough(starter: bool) -> void:
	var bowl := prop("MixBowl")
	var at := bowl.global_position
	await frame(at+Vector3.UP*.082,.8)
	var towel := Props.finish(Color("b4553c"),0,Vector2(16,16))
	cloth = oval(bowl,Vector3.UP*.27,Vector3(.19,.018,.186),towel)
	for side in [-1,1]:
		var stripe := Props.ring(cloth,.78,.78,0,.035,flour)
		stripe.rotation.z = PI/2
		stripe.position.x = side*.64
	await slide(cloth,"position:y",.148,.35)
	var cycles := 1 if starter or buns else 2
	for i in cycles:
		var caption := "۱۴ ساعت بعد" if starter else ("۱ تا ۲ ساعت بعد" if buns else "۴۵ دقیقه بعد")
		await card(at+Vector3.UP*.215,caption)
		await slide(cloth,"position:y",.34,.27)
		cloth.hide()
		await slide(dough,"scale",Vector3(.094,.053,.094) if starter else Vector3(.108,.078,.108),.46)
		if i+1<cycles:
			await slide(dough,"scale",Vector3(.087,.044,.08),.33)
			cloth.show()
			await slide(cloth,"position:y",.148,.29)
	cloth.queue_free()
	if starter:
		var foam := Props.finish(Color("bd965e"))
		for i in 38:
			var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.82*sqrt((i+.5)/38.)
			p.y = sqrt(1.-p.length_squared())
			oval(dough,p,Vector3(.042,.015,.042),foam)
		await get_tree().create_timer(.66).timeout

func knead() -> void:
	for bubble in dough.get_children(): bubble.queue_free()
	var at := bench+Vector3(.12,.057,-.16)
	await frame(at)
	await carry(dough,at)
	for i in 6:
		await slide(dough,"scale",Vector3(.142,.036,.084),.21)
		await slide(dough,"rotation:y",PI*.5*(i+1),.16)
		await slide(dough,"scale",Vector3(.084,.06,.082),.21)
	await carry(dough,prop("MixBowl").global_position+Vector3.UP*.054)

func divide() -> void:
	var center := bench+Vector3(.075,.048,-.155)
	var scraper := prop("BenchScraper")
	await frame(center,.91)
	await carry(dough,center)
	await slide(dough,"rotation",Vector3.ZERO,.22)
	await slide(dough,"scale",Vector3(.262,.049,.081),.45)
	await slide(scraper,"rotation",Vector3(PI/2,PI/2,0),.25)
	for i in 3:
		var p := center+Vector3.RIGHT*(i-1)*.13
		await slide(scraper,"global_position",p+Vector3.UP*.116,.27)
		await slide(scraper,"global_position",p,.2)
		game_audio.effect("place")
	dough.hide()
	for i in 4:
		var loaf := Props.group(self,center+Vector3.RIGHT*(i-1.5)*.13)
		loaf.name = "Loaf%d"%i
		loaves.append(loaf)
		oval(loaf,Vector3.ZERO,Vector3(.059,.048,.059),crust)
	await slide(scraper,"rotation",Vector3.ZERO,.2)
	await carry(scraper,picked.BenchScraper.desk)
	if not buns: await card(center+Vector3.UP*.13,"۱۵ دقیقه استراحت چانه‌ها")

func loaf_slot(i: int) -> Vector3:
	if buns: return Vector3((i%2-.5)*.246,0,(floori(i/2.)-.5)*.19)
	return Vector3(0,0,(i-1.5)*.099)

# Round shoulders on the baguette, domed buns and a flat contact patch on the pan.
func formed_mesh() -> ArrayMesh:
	var profile := SphereMesh.new()
	profile.radius = 1.
	profile.height = 2.
	profile.radial_segments = 64
	profile.rings = 32
	var arrays := profile.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var p := points[i]
		if not buns:
			var x2 := p.x*p.x
			var fullness := sqrt(1.+x2+x2*x2)
			p.y *= fullness
			p.z *= fullness
		if p.y<0.: p.y = maxf(-1.,p.y*1.42)
		points[i] = p
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var surface := SurfaceTool.new()
	surface.create_from(mesh,0)
	surface.generate_normals()
	surface.set_material(crust)
	return surface.commit()

func shape() -> void:
	var formed := formed_mesh()
	var sheet := prop("OvenSheet")
	for i in 4:
		var loaf := loaves[i]
		var point := bench+Vector3(.084,.042,-.39)
		await frame(point,.7)
		await carry(loaf,point)
		var ball := loaf.get_child(0) as MeshInstance3D
		if buns:
			await slide(ball,"scale",Vector3(.071,.028,.071),.45)
		else:
			for j in 4:
				await slide(ball,"scale",Vector3(.09+.042*j,.04-.003*j,.053-.006*j),.21)
				await slide(loaf,"rotation:x",PI*.5*(j+1),.23)
		ball.mesh = formed
		await frame(sheet.global_position,.87)
		await carry(loaf,sheet.global_position+loaf_slot(i)+Vector3.UP*(.036 if buns else .039))
		loaf.reparent(sheet)

func proof() -> void:
	var sheet := prop("OvenSheet")
	await frame(sheet.global_position,.89)
	await card(sheet.global_position+Vector3.UP*.16,"یک ساعت استراحت  •  تنور ۱۹۰ درجه" if buns else "۴۵ تا ۶۰ دقیقه استراحت  •  تنور ۲۳۰ درجه")
	var rise := create_tween().set_parallel()
	for loaf in loaves:
		rise.tween_property(loaf.get_child(0),"scale",Vector3(.082,.037,.082) if buns else Vector3(.231,.037,.043),1.12)
		rise.tween_property(loaf,"position:y",.045,1.12)
	await rise.finished

func score() -> void:
	var blade := prop("BreadLame")
	var crumb := Props.finish(Color("f9e7b7"),0,Vector2(5,2))
	for loaf in loaves:
		await frame(loaf.global_position,.64)
		for i in 3:
			var x := (i-1)*.119
			var y := .037*sqrt(1.-pow(x/.231,6))
			var point := loaf.global_position+Vector3(x,y,0)
			await slide(blade,"global_position",point+Vector3(-.042,.033,.069),.25)
			await slide(blade,"global_position",point+Vector3(.042,.001,.092),.23)
			var cut := oval(loaf,Vector3(x,y,0),Vector3(.051,.003,.009),crumb)
			cut.rotation.y = -.26
			cut.rotation.z = -.023*(i-1)
			game_audio.effect("place")
	await carry(blade,picked.BreadLame.desk)

func glaze() -> void:
	var brush := prop("PastryBrush")
	var jar := prop("Sesame")
	var cap := jar.get_node("Lid") as Node3D
	var seed := Props.finish(Color("ffebbc"))
	await frame(prop("WashCup").global_position)
	await carry(brush,prop("WashCup").global_position+Vector3(0,.022,.024))
	await frame(prop("OvenSheet").global_position,.87)
	for loaf in loaves:
		for side in [-1,1]:
			await slide(brush,"global_position",loaf.global_position+Vector3(.046*side,.031,.023),.31)
	crust.roughness = .24
	await carry(brush,picked.PastryBrush.desk)
	cap.hide()
	await slide(jar,"rotation:z",2.,.24)
	for loaf in loaves:
		var point := loaf.global_position+Vector3.UP*.037
		await slide(jar,"global_position",point+Vector3.UP*.11-jar.global_basis*Vector3.UP*.17,.39)
		await pour_ingredient("Sesame",jar.to_global(Vector3.UP*.17),point,.39,Color(TINT.Sesame))
		for i in 47:
			var r := .069*sqrt((i+.5)/47.)
			var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r
			p.y = .037*sqrt(1.-pow(r/.082,2))
			oval(loaf,p,Vector3(.0029,.001,.0014),seed).rotation.y = i*1.51
	await slide(jar,"rotation:z",0.,.26)
	await carry(jar,picked.Sesame.desk)
	cap.show()

func oven_view() -> void:
	var at := stone.global_position
	await visit(Vector3(at.x,at.y+.29,4.18),at+Vector3.UP*.04,40.)

func grip_sheet(take: bool) -> void:
	var gloves := prop("OvenMitts")
	var sheet := prop("OvenSheet")
	if take:
		await carry(gloves,sheet.global_position+Vector3.UP*.033)
		gloves.reparent(sheet)
		for part in gloves.get_children():
			if not part.has_meta("rest"): part.set_meta("rest",part.position)
			var p: Vector3 = part.get_meta("rest")
			part.position.x = p.x+signf(p.x)*.153
	else:
		gloves.reparent(self)
		await slide(gloves,"global_position",gloves.global_position+Vector3.UP*.23,.35)
		gloves.hide()

func load_oven() -> void:
	var sheet := prop("OvenSheet")
	await frame(sheet.global_position,.94)
	await grip_sheet(true)
	var at := stone.global_position
	await slide(sheet,"global_position",Vector3(sheet.global_position.x,1.32,4.23),.68)
	await visit(Vector3(at.x+.2,1.74,3.27),Vector3(at.x,1.18,4.88),53.)
	await slide(sheet,"global_position",Vector3(at.x,1.32,4.23),1.55)
	await slide(sheet,"global_position",Vector3(at.x,at.y+.035,4.42),.4)
	await slide(sheet,"global_position",at+Vector3.UP*.035,.91)
	await slide(sheet,"global_position",at,.24)
	await grip_sheet(false)
	await oven_view()
	game_audio.effect("place")

func bake() -> void:
	var at := stone.global_position
	await oven_view()
	var glow := OmniLight3D.new()
	add_child(glow)
	glow.global_position = at+Vector3(0,.24,-.24)
	glow.light_color = Color("ffb15a")
	glow.light_energy = .48
	glow.omni_range = 1.1
	var mist := Node3D.new()
	add_child(mist)
	if not buns:
		var vapor := Props.finish(Color("ffefd826"))
		vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for i in 16:
			var puff := oval(mist,at+Vector3(.23*cos(i*2.4),.044,.18*sin(i*2.4)),Vector3(.036,.024,.032),vapor)
			create_tween().tween_property(puff,"position:y",at.y+.26,.87+.047*i)
		create_tween().tween_property(vapor,"albedo_color:a",0.,1.7)
	var cook_time := create_tween().set_parallel()
	cook_time.tween_property(crust,"albedo_color",Color("d98931" if buns else "c3782a"),2.2)
	for loaf in loaves:
		cook_time.tween_property(loaf,"scale:y",1.15,2.2)
		cook_time.tween_property(loaf,"position:y",.051,2.2)
	await cook_time.finished
	mist.queue_free()
	await card(at+Vector3.UP*.17,"۱۵ تا ۱۸ دقیقه  •  ۱۹۰ درجه" if buns else "۲۴ تا ۲۸ دقیقه  •  ۲۳۰ درجه")
	glow.queue_free()

func cool() -> void:
	var sheet := prop("OvenSheet")
	var gloves := prop("OvenMitts")
	var at := stone.global_position
	await oven_view()
	gloves.global_position = Vector3(at.x,at.y+.09,4.47)
	gloves.show()
	await slide(gloves,"global_position",at+Vector3.UP*.033,.73)
	gloves.reparent(sheet)
	await slide(sheet,"global_position:y",at.y+.032,.19)
	await visit(Vector3(at.x+.58,1.82,3.25),Vector3(at.x,1.21,4.9),52.)
	await slide(sheet,"global_position:z",4.23,1.04)
	var wire := rack.find_child("Shelf 4 cross wire",true,false) as MeshInstance3D
	var y := (wire.global_transform*wire.get_aabb()).end.y
	var landing := Vector3(rack.global_position.x,y,rack.global_position.z)
	var front := Vector3(landing.x,y+.064,landing.z-.66)
	await visit(front+Vector3(.78,.72,-1.02),landing+Vector3.UP*.045,47.)
	await slide(sheet,"global_position",Vector3(front.x,1.28,4.23),.86)
	await slide(sheet,"global_position",front,.86)
	for i in 4:
		# Fill the back first so the remaining loaves can enter without crossing.
		var loaf := loaves[3-i]
		var dest := landing+loaf_slot(3-i)+Vector3.UP*.044
		loaf.reparent(rack)
		await slide(loaf,"global_position:y",y+.161,.23)
		await slide(loaf,"global_position",dest+Vector3.UP*.067,.59)
		await slide(loaf,"global_position",dest,.28)
	await slide(sheet,"global_position:z",4.23,.65)
	await visit(landing+Vector3(.22,.24,-.95),landing+Vector3.UP*.052,44.)
	await slide(sheet,"global_position",Vector3(picked.OvenSheet.desk.x,1.28,4.23),1.1)
	await carry(sheet,picked.OvenSheet.desk)
	gloves.reparent(self)
	for part in gloves.get_children(): part.position = part.get_meta("rest")
	await carry(gloves,picked.OvenMitts.desk)
	await card(landing+Vector3.UP*.164,"چهار نان روی قفسهٔ خنک‌کننده")

func cook(action_id: String) -> void:
	if not game_audio.replaying: narrate(voice_for(action_id))
	match action_id:
		"egg_wash": await egg_wash()
		"poolish","mix": await mix(action_id=="poolish")
		"overnight","rise": await rest_dough(action_id=="overnight")
		"knead": await knead()
		"divide": await divide()
		"shape": await shape()
		"proof": await proof()
		"score": await score()
		"glaze": await glaze()
		"load_oven": await load_oven()
		"bake": await bake()
		"cool": await cool()
	if narrator.playing: await narrator.finished
