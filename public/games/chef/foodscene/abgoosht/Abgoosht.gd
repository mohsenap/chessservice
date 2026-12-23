extends "user://foodscene/kalle_pache/Kalle.gd"

const LABELS := {"LambShoulder":"سردست گوسفندی","Chickpeas":"شیشهٔ نخود","WhiteBeans":"شیشهٔ لوبیا","Potato":"سه سیب‌زمینی","Masher":"گوشت‌کوب","MashPlate":"چهار پیش‌دستی","SirTorshi":"شیشهٔ سیرترشی","PickleDish":"چهار ظرف ترشی","Yogurt":"چهار ماست","BrothBowl":"چهار کاسهٔ آبگوشت"}
var doses := {"Chickpeas":[],"WhiteBeans":[]}
var cut_meat: Node3D
var bones: Array[Node3D] = []
var cooked_grains: Array[Node3D] = []
var ingredients: Array[Node3D] = []
var mashed: Node3D
var garlic: Array[Node3D] = []
var jar_cap: Node3D
var finishes := {}

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for k in kinds: titles.append(LABELS.get(k,super.item_names([k])))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/abgoosht/sound/"+cue+".mp3")

func sound(cue: String) -> void:
	if game_audio.replaying: return
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = ModelLibrary.voice("user://foodscene/abgoosht/sound/"+cue+".wav")
	player.finished.connect(player.queue_free)
	player.volume_db = -9
	player.play()

func glaze(hex: String, rough := .51, metal := 0., grain := Vector2.ZERO) -> StandardMaterial3D:
	if not finishes.has(hex):
		var mat := Props.finish(Color(hex),metal,grain)
		mat.roughness = rough
		if mat.albedo_color.a < 1.: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		finishes[hex] = mat
	return finishes[hex]

func oval(parent: Node3D, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh.radius = 1
	mesh.height = 2
	var part := Props.part(parent,mesh,at,mat)
	part.scale = radii
	return part

func dish(parent: Node3D, radius: float, height: float) -> void:
	var porcelain := glaze("fff4db",.18)
	Props.ring(parent,radius*.73,radius,.5*height,height,porcelain)
	var lip := TorusMesh.new()
	lip.inner_radius = radius-.005
	lip.outer_radius = radius+.001
	Props.part(parent,lip,Vector3.UP*height,glaze("087989",.15))
	for i in 24:
		var at := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/24.)*(radius-.009)
		oval(parent,at+Vector3.UP*height,Vector3(.002,.001,.002),glaze("194681"))

func sculpt(kind: String, obj: Node3D) -> void:
	match kind:
		"Masher":
			var wood := glaze("c98547",.34,0,Vector2(5,.42))
			var brass := glaze("efb94d",.21,.86)
			var walnut := glaze("68331e",.32,0,Vector2(4,.3))
			var y := 0.
			for band in [[46,48,8,walnut],[48,43,35,wood],[43,42,4,brass],[42,21,21,walnut],[21,16,6,brass],[16,12,68,wood],[12,17,48,wood],[17,18,4,brass],[18,21,12,walnut],[21,14,9,wood]]:
				var h: float = band[2]*.001
				Props.ring(obj,band[0]*.001,band[1]*.001,y+h*.5,h,band[3])
				y += h
			oval(obj,Vector3.UP*y,Vector3(.014,.007,.014),brass)
		"MashPlate": dish(obj,.078,.014)
		"PickleDish": dish(obj,.047,.026)
		"SirTorshi":
			var glass := glaze("bce8dc42",.09)
			Props.ring(obj,.052,.052,.071,.142,glass)
			Props.ring(obj,.052,.042,.149,.014,glass)
			Props.ring(obj,.049,.049,.06,.113,glaze("69230e77",.16))
			jar_cap = Props.ring(obj,.045,.045,.162,.014,glaze("ba8538",.24,.8))
			for i in 12:
				var bulb := Node3D.new()
				obj.add_child(bulb)
				bulb.name = "PickledBulb%d"%i
				garlic.append(bulb)
				bulb.position = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)*.025+Vector3.UP*(.023+.031*floori(i/3.))
				for j in 7:
					var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7.)
					oval(bulb,v*.011,Vector3(.009,.015,.009),glaze("86391b" if j%2 else "ac5627",.19))
				oval(bulb,Vector3.UP*.009,Vector3(.006,.012,.006),glaze("c37b40"))
		"Chickpeas","WhiteBeans":
			var chick := kind=="Chickpeas"
			Props.ring(obj,.062,.062,.095,.19,glaze("bee8ed36",.1))
			var cover_node := Props.ring(obj,.064,.064,.197,.014,glaze("137578" if chick else "a83a31"))
			obj.set_meta("lid",cover_node)
			for i in 360:
				var angle := i*2.4
				var p := Vector3.RIGHT.rotated(Vector3.UP,angle)*.052*sqrt((i%30+.5)/30.)
				p.y = .009+.015*floori(i/30.)
				var grain := oval(obj,p,Vector3(.008,.008,.008) if chick else Vector3(.010,.007,.006),glaze("dba34c" if chick else "fff0cc"))
				grain.rotation.y = angle
				if i>=240: doses[kind].append(grain)
		"Yogurt":
			Props.ring(obj,.041,.053,.05,.1,glaze("fffdf4",.25))
			Props.ring(obj,.045,.052,.058,.054,glaze("117fad",.24))
			Props.ring(obj,.056,.056,.103,.006,glaze("22cbbc",.2,.3))
			Props.ring(obj,.043,.043,.107,.002,glaze("fffdf4"))
			for i in 8:
				var p := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*.024
				oval(obj,p+Vector3.UP*.109,Vector3(.012,.002,.006),glaze("137578")).rotation.y = i*TAU/8.
			Props.print_label(obj,"ماست",Vector3(0,.059,.053),.00032)

func stock_yogurts(stockroom: Inventory) -> void:
	var cooler := get_parent().get_node("PrepareKitchen").find_child("Glass door beverage cooler",true,false) as Node3D
	for part in cooler.get_children():
		if part.position.y<.45 and (str(part.name).begins_with("Yogurt cup") or str(part.name).begins_with("Sealed lid")):
			part.hide()
	for i in 15:
		var cup := Node3D.new()
		cooler.add_child(cup)
		cup.position = Vector3((i%5-2)*.165,.312,.18-.2*floori(i/5.))
		sculpt("Yogurt",cup)
		cup.scale = Vector3(.79,.49,.79)
		if i<4: stockroom.register("Yogurt",cup,cooler,"یخچال نوشابه")

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	stock_yogurts(stockroom)
	for spec in [["LambShoulder",2,0.],["SirTorshi",3,.19],["MashPlate",0,.12],["Masher",0,-.05],["PickleDish",0,.30],["Chickpeas",-1,-.27],["WhiteBeans",-1,-.11]]:
		var cold: bool = spec[1]>0
		var dry: bool = spec[1]<0
		var holder: Node3D = room.fridge if cold else (room.oils if dry else room.dishes)
		var shelf := holder.find_child("FridgeShelf_%d_L"%spec[1] if cold else "WallcabinetShelfSocket2",true,false) as Node3D
		var door := holder.find_child("FridgeDoorLeft" if cold else ("WallcabinetRightHinge" if spec[2]>0 else "WallcabinetLeftHinge"),true,false)
		for i in stock_count(spec[0]):
			var obj := Node3D.new()
			shelf.add_child(obj)
			obj.position = Vector3(spec[2]+(.1*i if spec[0]=="Masher" else 0.),.015+(.019 if spec[0]=="MashPlate" else .033)*(0 if spec[0]=="Masher" else i),0.)
			if spec[0]=="LambShoulder": model("Materials/LambShoulder",obj,Vector3.ZERO)
			sculpt(spec[0],obj)
			stockroom.register(spec[0],obj,shelf,"یخچال" if cold else ("کابینت مواد غذایی" if dry else "کابینت ظروف"),door)
	super.start(food,chef,stockroom)
	if film: film.get_parent().hide()

func stock_count(kind: String) -> int:
	return 4 if kind in ["PickleDish","MashPlate"] else 1

func present_pickup(unit: Dictionary) -> void:
	if unit.kind=="Yogurt":
		if unit==current:
			var focus: Vector3 = unit.holder.to_global(Vector3(0,.38,.18))
			await visit(focus+unit.holder.global_basis.z.normalized()*.86+Vector3.UP*.21,focus,54.)
	else:
		await super.present_pickup(unit)

func staging_slot(slot: int) -> Vector3:
	var index := slot-count
	match batch[index].kind:
		"LambShoulder": return Vector3(20.3,.905,-1.45)
		"Chickpeas","WhiteBeans": return Vector3(20.21+.17*index,.905,-1.16)
		"Potato": return Vector3(20.1+.13*index,.905,-1.68)
		"TomatoPaste": return Vector3(19.92,.905,-.12)
		"MarinadeBowl": return Vector3(19.49,.905,.53)
		"MashPlate": return Vector3(19.23+.26*(index%2),.905,-2.67+.26*floori(index/2.))
		"Yogurt": return Vector3(19.23+.15*index,.905,1.72)
		"Masher": return Vector3(19.23,.905,.57)
		"SirTorshi": return Vector3(19.33,.905,.27)
		"PickleDish": return Vector3(19.23+.14*index,.905,.88)
	return super.staging_slot(slot)

func pour_grains(kind: String, pot: Node3D, layer: int) -> void:
	var jar := prop(kind)
	var top := pot.global_position+Vector3.UP*.34
	await close_up(jar.global_position+Vector3.UP*.11)
	var jar_lid: Node3D = jar.get_meta("lid")
	await move_food(jar_lid,self,jar.global_position+Vector3.BACK*.16)
	await move_item(kind,top+Vector3.RIGHT*.17,"زودپز")
	await visit(top+Vector3(-.42,.35,.45),top-Vector3.UP*.08,48.)
	await slide(jar,"rotation:z",1.94,.5)
	var rain := create_tween().set_parallel()
	for i in doses[kind].size():
		var grain: Node3D = doses[kind][i]
		grain.reparent(pot)
		grain.hide()
		rain.tween_callback(grain.show).set_delay(i*.011)
		grain.global_position = jar.to_global(Vector3(randf_range(-.03,.03),.19,randf_range(-.03,.03)))
		var end := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.137*sqrt((i+.5)/120.)
		end.y = .04+.017*layer
		rain.tween_property(grain,"position",end,.38).set_delay(i*.011).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		cooked_grains.append(grain)
	await rain.finished
	await slide(jar,"rotation:z",0.,.35)
	await return_item(kind)
	await move_food(jar_lid,jar,Vector3.UP*.197)

func slice_shoulder(pot: Node3D) -> void:
	var board := prop("CuttingBoard")
	var focus := board.global_position+Vector3.UP*.024
	var shoulder := prop("LambShoulder")
	var knife := prop("TableKnife")
	await move_item("LambShoulder",focus,"تخته")
	await move_item("TableKnife",focus+Vector3.UP*.16,"تخته")
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.24)
	await close_up(focus)
	var contact := focus-Vector3.RIGHT*.035-knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	await slide(knife,"global_position",contact+Vector3.UP*.14,.24)
	await slide(knife,"global_position",contact,.35)
	sound("cut")
	shoulder.scale.x *= .64
	shoulder.global_position.x += .055
	cut_meat = Node3D.new()
	board.add_child(cut_meat)
	cut_meat.global_position = focus-Vector3.RIGHT*.102
	for i in 5:
		var p := Vector3(.016*cos(i*2.4),.032+.012*(i%2),.024*(i-2))
		oval(cut_meat,p,Vector3(.039,.034,.031),glaze("aa382e" if i%2 else "c84b42"))
	for side in [-1,1]:
		var bone := Node3D.new()
		cut_meat.add_child(bone)
		bone.position = Vector3(side*.018,.059,0)
		oval(bone,Vector3.ZERO,Vector3(.009,.009,.075),glaze("f6dfba"))
		for z in [-.068,.068]: oval(bone,Vector3(0,0,z),Vector3(.014,.013,.013),glaze("fff1cc"))
		bones.append(bone)
	await slide(knife,"global_rotation",Vector3.ZERO,.2)
	await return_item("TableKnife")
	await move_food(cut_meat,pot,Vector3(0,.063,0))
	ingredients.append(cut_meat)
	await return_item("LambShoulder")

func arrange(unit: Dictionary, index: int, x: float, z: float, y := .011) -> void:
	var tray: Node3D = groups.ServingTray[index].node
	await transfer(unit,tray.to_global(Vector3(x,y,z)),"سینی",tray)

func cook(action_id: String) -> void:
	var pot: Node3D = prop("PressureCooker") if picked.has("PressureCooker") else null
	if action_id in ["wash","slice","load","paste","rest","soup","garnish","peel","drain","debone","mash","portion","pickles","stack_bread","yogurts"] and not game_audio.replaying:
		narrate(voice_for(action_id))
	match action_id:
		"wash":
			for i in 3:
				var potato: Node3D = groups.Potato[i].node
				await move_food(potato,self,SINK-Vector3.UP*.044)
				await close_up(SINK)
				await stream_between(SINK+Vector3.UP*.22,SINK+Vector3.UP*.035,Color("b4dfeb"),1.2,.009)
				await move_food(potato,pot,Vector3.UP*.069+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)*.092)
		"slice": await slice_shoulder(pot)
		"paste":
			var tin := prop("TomatoPaste")
			await move_item("TomatoPaste",pot.global_position+Vector3(.1,.34,0),"زودپز")
			await close_up(water.global_position+Vector3.UP*.07)
			await slide(tin,"rotation:z",2.15,.35)
			for i in 2:
				await stream_between(tin.to_global(Vector3.UP*.1),water.global_position,Color("ae2815"),.48,.012)
				water.mesh.material.albedo_color = Color("de8125" if i==0 else "c75117eb")
			await slide(tin,"rotation:z",0.,.3)
			await return_item("TomatoPaste")
		"load":
			await pour_grains("Chickpeas",pot,0)
			await pour_grains("WhiteBeans",pot,1)
			water.position.y = .158
			await move_item("PressureCooker",BURNER,"اجاق")
			await flame(true)
			await close_up(BURNER+Vector3.UP*.18)
			sound("simmer")
			show_steam(pot,.22)
		"rest":
			await flame(false)
			steam.emitting = false
			await time_card(pot.global_position+Vector3.UP*.4,"پس از افت کامل فشار")
			for chunk in cut_meat.get_children():
				if chunk is MeshInstance3D: chunk.material_override = glaze("834125",.46)
			sound("lock")
			await slide(lid,"rotation:y",0.,.5)
			await move_food(lid,self,LID_REST)
			await scatter("Salt",Color.WHITE)
			water.mesh.material.albedo_color = Color("c75117eb")
		"soup":
			for i in 4:
				await arrange(groups.BrothBowl[i],2+floori(i/2.),-.155+.154*(i%2),-.065)
				await fill_bowl(groups.BrothBowl[i].node)
		"garnish":
			await quarter(2)
			await arrange(picked.OnionPlate,3,.144,.014)
			await arrange(picked.Sabzi,2,.145,.014)
		"peel":
			var board := prop("CuttingBoard")
			for i in 3:
				var potato: Node3D = groups.Potato[i].node
				await move_food(potato,board,Vector3.UP*.023)
				await close_up(potato.global_position+Vector3.UP*.04)
				var peeled := oval(board,Vector3.UP*.064,Vector3(.046,.038,.036),glaze("ffe4a2"))
				potato.hide()
				for j in 8:
					var strip := oval(peeled,Vector3(0,cos(j*PI/4),sin(j*PI/4))*.8,Vector3(1.04,.4,.41),glaze("a36a38"))
					strip.rotation.x = j*PI/4
				for strip in peeled.get_children():
					strip.reparent(board)
					await slide(strip,"position",Vector3(.13,.036+.003*strip.get_index(),.055*(i-1)),.15)
				await move_food(peeled,prop("MarinadeBowl"),Vector3.UP*.06+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3.)*.068)
				ingredients.append(peeled)
		"drain":
			var bowl := prop("MarinadeBowl")
			await move_food(cut_meat,bowl,Vector3.UP*.096)
			await close_up(bowl.global_position+Vector3.UP*.09)
			var pour := create_tween().set_parallel()
			for i in cooked_grains.size():
				var grain := cooked_grains[i]
				grain.reparent(bowl)
				var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.117*sqrt((i%120+.5)/120.)
				p.y = .08+.016*floori(i/120.)
				pour.tween_property(grain,"position",p,.56).set_delay(i*.005)
			await pour.finished
			ingredients.append_array(cooked_grains)
		"debone":
			for i in bones.size():
				await close_up(cut_meat.global_position+Vector3.UP*.05)
				await slide(bones[i],"position:y",.21,.45)
				await move_food(bones[i],prop("CuttingBoard"),Vector3(-.13+.045*i,.042,0))
		"mash": await pound()
		"portion":
			for i in 4:
				var unit: Dictionary = groups.MashPlate[i]
				await arrange(unit,floori(i/2.),-.14+.17*(i%2),-.051)
				var serving := mashed.duplicate() as Node3D
				serving.name = "MeatPortion%d"%i
				mashed.get_parent().add_child(serving)
				serving.scale = Vector3.ONE*.72
				if i==3: mashed.hide()
				else: mashed.scale = Vector3.ONE*pow((3-i)/4.,.333)
				await move_food(serving,unit.node,Vector3.UP*.014)
		"yogurts":
			for i in 4:
				await arrange(groups.Yogurt[i],floori(i/2.),-.018+.098*(i%2),.087)
		"pickles":
			await close_up(jar_cap.global_position)
			await slide(jar_cap,"rotation:y",PI,.35)
			await slide(jar_cap,"position",Vector3(0,.21,0),.2)
			await move_food(jar_cap,self,Vector3(19.48,.913,.27))
			for i in 4:
				var bowl: Node3D = groups.PickleDish[i].node
				await move_food(garlic.pop_back(),bowl,Vector3.UP*.037)
				await arrange(groups.PickleDish[i],floori(i/2.),-.18+.10*(i%2),.087)
		"stack_bread":
			for i in 4:
				var unit: Dictionary = groups.Bread[i]
				for label in unit.node.find_children("*","Label3D",true,false): label.hide()
				unit.node.scale = Vector3(.69,1,.69)
				await arrange(unit,2,-.09,.085,.011+.027*i)
		_:
			await super.cook(action_id)
			return
	if narrator.playing: await narrator.finished

func fill_bowl(vessel: Node3D) -> void:
	await ladle_broth(vessel,prop("PressureCooker"),water)

func ladle_broth(vessel: Node3D, pot: Node3D, liquid: Node3D) -> void:
	var spoon := prop("Ladle")
	var source := pot.global_position
	var tint := Color("c75117")
	await move_item("Ladle",source+Vector3.UP*.26,"ظرف آبگوشت")
	await slide(spoon,"position:y",liquid.global_position.y-.024,.48)
	var scoop := golden(spoon,Vector3.UP*.028,.04)
	scoop.mesh.material.albedo_color = tint
	liquid.position.y -= .032
	await slide(spoon,"position:y",source.y+.27,.35)
	await move_item("Ladle",vessel.global_position+Vector3(.035,.18,0),"بالای ظرف")
	await close_up(vessel.global_position+Vector3.UP*.05)
	await slide(spoon,"rotation:z",1.22,.34)
	scoop.queue_free()
	sound("ladle")
	var soup := golden(vessel,Vector3.UP*.014,.063)
	soup.name = "Broth"
	soup.mesh.material.albedo_color = tint
	create_tween().tween_property(soup,"position:y",.054,.86)
	await stream_between(spoon.to_global(Vector3(-.043,.032,0)),vessel.global_position+Vector3.UP*.049,tint,.86,.007)
	for i in 26:
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.054*sqrt(i/26.)
		surface_disc(soup,pos+Vector3.UP*.002,.001+i%4*.001,.0006,Color("#ffc048"))
	await slide(spoon,"rotation:z",0.,.34)
	await return_item("Ladle")

func pound() -> void:
	var plate := prop("MarinadeBowl")
	var tool := prop("Masher")
	var at := plate.global_position
	await move_item("Masher",at+Vector3.UP*.18,"کاسهٔ بزرگ")
	await visit(at+Vector3(-.21,.68,.32),at+Vector3.UP*.085,42.)
	mashed = Node3D.new()
	plate.add_child(mashed)
	mashed.position.y = .032
	mashed.scale = Vector3.ONE*.01
	var paste := glaze("ae592c",.62,0,Vector2(3,3))
	oval(mashed,Vector3.UP*.016,Vector3(.084,.023,.082),paste)
	for i in 95:
		var r := sqrt(i/95.)
		var pos := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*r*.075
		pos.y = .036-.013*r*r
		oval(mashed,pos,Vector3(.013,.006,.008),paste if i%5 else glaze("cc773f")).rotation.y = i*2.4
	for i in 10:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.033
		await slide(tool,"global_position",at+offset+Vector3.UP*.23,.19)
		await slide(tool,"global_position",at+offset+Vector3.UP*(.113-.005*i),.12)
		sound("cut")
		var t := (i+1)*.1
		for part in ingredients:
			part.scale *= maxf(.001,(1.-t)/(1.1-t))
			if i==9: part.hide()
		await slide(mashed,"scale",Vector3.ONE*t,.09)
	await slide(tool,"global_position",at+Vector3.UP*.16,.2)
	await return_item("Masher")
