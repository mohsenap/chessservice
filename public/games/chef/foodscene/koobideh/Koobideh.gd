extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

# Register recipe-only stock here so installed clients need no new inventory constants.
const LABELS := {"Narenj":"دو نارنج","LambShoulder":"سردست گوسفندی","KebabButter":"کره",
	"MeatGrinder":"چرخ گوشت","KebabTray":"سینی کباب","BoxGrater":"رنده","OnionCloth":"پارچهٔ آبگیری","Onion":"چهار پیاز"}
var bulbs: Array[Dictionary] = []
var pulp: Node3D
var mince: Node3D
var dough: Node3D
var kebabs: Array[Node3D] = []
var tomatoes: Array[Node] = []
var raw := Props.finish(Color("#ba5351"),0,Vector2(3,4))
var fat := Props.finish(Color("#f7d8bd"))
var coarse: Array[Node3D] = []

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	setup_drinks(room.spare)
	fridge_shelf = room.fridge.find_child("FridgeShelf_1_L",true,false)
	fridge_door = room.fridge.find_child("FridgeDoorLeft",true,false)
	stock_citrus(room.fridge.find_child("FridgeShelf_2_L",true,false),stockroom)
	for spec in [["LambShoulder",1,0.],["KebabButter",3,0.]]:
		var shelf: Node3D = room.fridge.find_child("FridgeShelf_%d_L"%spec[1],true,false)
		var model := ModelLibrary.instantiate_model("Materials/"+str(spec[0]))
		shelf.add_child(model)
		model.position = Vector3(spec[2],.013,0)
		stockroom.register(spec[0],model,shelf,"یخچال",fridge_door)
		if spec[0]=="KebabButter": wrap_butter(model)
	var cabinet: Node3D = room.spices
	var base := cabinet.find_child("BasecabinetLeftHinge",true,false) as Node3D
	for spec in [["MeatGrinder",1,-.19],["KebabTray",1,.14],["BoxGrater",2,-.18],["OnionCloth",2,.12]]:
		var shelf := cabinet.find_child("BasecabinetShelfSocket%d"%spec[1],true,false) as Node3D
		var model := ModelLibrary.instantiate_model("Tools/"+str(spec[0]))
		shelf.add_child(model)
		model.position = Vector3(spec[2],.003,0)
		var item := stockroom.register(spec[0],model,shelf,"کابینت زیر ادویه‌ها",base)
		item.second_door = cabinet.find_child("BasecabinetRightHinge",true,false)
	# RecipeFlow.start replaces its initial detached label with a styled copy.
	var initial_label := status_marquee_copy
	super.start(food,chef,stockroom)
	if is_instance_valid(initial_label) and initial_label != status_marquee_copy and not initial_label.get_parent():
		initial_label.free()

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for k in kinds: titles.append(LABELS.get(k,Inventory.NAMES.get(k,k)))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/koobideh/sound/"+cue+".mp3")

func present_pickup(unit: Dictionary) -> void:
	if unit.kind == "Narenj" and unit.node == oranges[1]: return
	if unit.kind == "Onion" and bulbs.size() > 0: return
	if unit.kind == "Onion": bulbs.append(unit)
	if not game_audio.replaying:
		await game_audio.speak(voice_for(unit.kind))
	if narrator.playing: await narrator.finished

func deliver() -> void:
	await super.deliver()
	for unit in batch:
		if unit.kind == "Onion" and unit not in bulbs: bulbs.append(unit)

func staging_slot(slot: int) -> Vector3:
	var unit: Dictionary = batch[slot-count]
	match unit.kind:
		"MeatGrinder": return Vector3(19.72,.905,-2.62)
		"KebabTray": return Vector3(20.13,.905,-2.45)
		"OnionCloth": return Vector3(19.72,.905,-2.12)
		"Platter":
			var previous := batch.slice(0,slot-count).filter(func(u): return u.kind=="Platter")
			return Vector3(19.24+.56*(platters.size()+previous.size()),.905,2.52)
		"Onion": return Vector3(19.23,.905,-.41+.115*batch.find(unit))
		"Narenj": return Vector3(20.37,.905,1.58+.1*oranges.find(unit.node))
		"Tomatoes": return Vector3(20.19,.905,2.1)
	return Vector3(19.23+floori(slot/10.)*.47,.905,-1.67+(slot%10)*.421) if unit.kind not in ["MarinadeBowl","CuttingBoard"] else super.staging_slot(slot)

func cook(action_id: String) -> void:
	if action_id not in ["grate","squeeze","grind","regrind","knead","rest","retrieve","thread","butter","drinks","halve"]:
		await super.cook(action_id)
		if action_id in ["load_cart","deliver_table"]: await serve_drinks(action_id=="load_cart")
		return
	narrate(voice_for(action_id))
	match action_id:
		"grate": await grate()
		"squeeze": await wring()
		"grind": await grind(false)
		"regrind": await grind(true)
		"knead": await knead()
		"rest":
			cover = surface_disc(prop("MarinadeBowl"),Vector3.UP*.109,.12,.004,Color("#c1cecf"))
			await chill(true)
		"retrieve":
			await time_card(fridge_shelf.global_position+Vector3(0,.24,.34),"۲ ساعت بعد")
			await chill(false)
			cover.hide()
		"thread":
			await move_item("Tomatoes",SINK,"سینک")
			await stream_between(SINK+Vector3.UP*.22,SINK+Vector3.UP*.04,Color("#b4d9e3"),.64)
			await return_item("Tomatoes")
			await thread_food()
		"butter": await melt_butter()
		"drinks": await fill_drinks()
		"halve": await halve_oranges()
	if narrator.playing: await narrator.finished

func grate() -> void:
	var cloth := prop("OnionCloth")
	var bowl := prop("MarinadeBowl")
	var at := bowl.global_position
	await move_item("BoxGrater",at+Vector3(0,.044,-.035),"داخل کاسه")
	await close_up(at+Vector3.UP*.09)
	pulp = Node3D.new()
	bowl.add_child(pulp)
	pulp.position.y = .035
	var pale := Props.finish(Color("#f4e3d3"))
	for i in bulbs.size():
		var bulb: Node3D = bulbs[i].node
		var original := bulb.scale
		await slide(bulb,"global_position",at+Vector3(0,.21,.048),.52)
		for j in 6:
			var offset := .012+.033*bulb.scale.x/original.x
			await slide(bulb,"global_position",at+Vector3(0,.105,offset),.23)
			game_audio.effect("place")
			bulb.scale = original*pow((6.-j)/7.,.6)
			for k in 12:
				var a := (i*72+j*12+k)*2.4
				var r := .078*sqrt((k+.5)/12.)
				var height := .013*i+.002*j+.012*(1.-r/.078)
				Props.oval(pulp,Vector3(r*cos(a),height,r*sin(a)),Vector3(.028,.017,.016),pale).rotation.y = a
			await slide(bulb,"global_position",at+Vector3(0,.21,offset),.17)
		bulb.hide()
	await return_item("BoxGrater")
	await move_item("MarinadeBowl",cloth.global_position+Vector3(-.12,.18,0),"بالای دستمال")
	await close_up(cloth.global_position+Vector3.UP*.09)
	await slide(bowl,"rotation:z",-1.32,.56)
	pulp.reparent(cloth)
	pulp.rotation = Vector3.ZERO
	await slide(pulp,"position",Vector3.UP*.014,.52)
	await slide(bowl,"rotation:z",0.,.39)
	await return_item("MarinadeBowl")

func fold_linen(mesh: MeshInstance3D, amount: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		for j in 20:
			for corner: Vector2 in [Vector2.ZERO,Vector2.DOWN,Vector2.RIGHT,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
				var u := (i+corner.x)/10.-1.
				var v := (j+corner.y)/10.-1.
				var r := maxf(absf(u),absf(v))
				var angle := atan2(v,u)
				var flat := Vector3(.119*u,.006,.112*v)
				var radius := .061*sin(PI*r*.94)+.006*r*(1.+cos(10*angle))
				var height := .006+.116*r*r+.038*absf(u*v)
				var folded := Vector3(radius*cos(angle),height,radius*sin(angle))
				surface.set_color(Color("#187574") if i in [1,18] else Color("#fff5df"))
				surface.add_vertex(flat.lerp(folded,amount))
	surface.generate_normals()
	mesh.mesh = surface.commit()

func wring() -> void:
	var cloth := prop("OnionCloth")
	await close_up(cloth.global_position)
	for child in cloth.get_children():
		if child != pulp: child.hide()
	var linen := MeshInstance3D.new()
	cloth.add_child(linen)
	var fabric := Props.finish(Color.WHITE)
	fabric.vertex_color_use_as_albedo = true
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	linen.material_override = fabric
	var gather := create_tween().set_parallel()
	gather.tween_method(func(t: float): fold_linen(linen,t),0.,1.,.92)
	gather.tween_property(pulp,"position:y",.029,.92)
	gather.tween_property(pulp,"scale",Vector3(.55,.75,.55),.92)
	await gather.finished
	await move_item("OnionCloth",SINK+Vector3.UP*.16,"بالای سینک")
	await close_up(cloth.global_position)
	for i in 3:
		await slide(cloth,"rotation:y",float(i+1)*1.3,.32)
		await slide(cloth,"scale",cloth.scale*Vector3(.91,1.03,.91),.17)
		await stream_between(cloth.global_position,SINK,Color("#dce3a2"),.42,.004-i*.001)
	await slide(cloth,"rotation:y",0.,.3)
	await return_item("OnionCloth")
	await slide(cloth,"scale",Vector3.ONE,.31)
	var unfold := create_tween()
	unfold.tween_method(func(t: float): fold_linen(linen,t),1.,0.,.73)
	await unfold.finished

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

func knead() -> void:
	var bowl := prop("MarinadeBowl")
	await move_food(pulp,bowl,Vector3.UP*.078,Vector3.ONE)
	var spices := Node3D.new()
	bowl.add_child(spices)
	for spec in [["Salt","#fff8ee"],["BlackPepper","#392b22"],["Paprika","#cf4821"],["Sumac","#823441"]]:
		await add_to_bowl(spec[0],Color(spec[1]),true)
		for i in 24:
			var a := spices.get_child_count()*2.4
			var r := .065*sqrt((i+1.)/24.)
			Props.oval(spices,Vector3(r*cos(a),.096,r*sin(a)),Vector3(.006,.004,.006),Props.finish(Color(spec[1])))
	await close_up(bowl.global_position+Vector3.UP*.06)
	dough = Node3D.new()
	bowl.add_child(dough)
	dough.position.y=.054
	Props.oval(dough,Vector3.ZERO,Vector3(.181,.082,.173),raw)
	for i in 240:
		var a := i*2.4
		var r := sqrt((i+.5)/240.)
		Props.oval(dough,Vector3(.0905*r*cos(a),.041*sqrt(1.-r*r),.0865*r*sin(a)),Vector3(.006,.003,.004),fat if i%6 else Props.finish(Color("#632e24")))
	dough.hide()
	for i in 10:
		if i == 3:
			for layer in [pulp,mince,spices]: layer.hide()
			dough.show()
		var mass := dough if i>=3 else mince
		await slide(mass,"scale",Vector3(1.09,.73,1.07),.19)
		await slide(mass,"rotation:y",mass.rotation.y+.78,.16)
		await slide(mass,"scale",Vector3(.81,1.18,.92),.21)
	await slide(dough,"scale",Vector3.ONE,.22)

func thread_food() -> void:

	var grill := grill_socket.get_parent_node_3d()
	grill_yaw = grill.global_rotation.y
	var bars := grill.find_children("Steel skewer*","MeshInstance3D",true,false)
	var grips := grill.find_children("Skewer grip*","MeshInstance3D",true,false)
	var tray := prop("KebabTray")
	tomatoes = prop("Tomatoes").get_children()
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

		axis.global_rotation = Vector3.ZERO
		var work := tray.to_global(Vector3((i-2)*.069,.062,0))
		await slide(axis,"global_position",work+Vector3.UP*.13,.47)
		await slide(axis,"global_position",work,.24)
		await visit(work+Vector3(-.2,.46,.32),work,49.)
		if i == 4:
			for j in 4:
				var fruit := tomatoes[j] as Node3D
				fruit.reparent(axis)
				await slide(fruit,"position",Vector3(0,0,-.35),.24)
				await slide(fruit,"position",Vector3(0,0,.087-j*.058),.27)
			await slide(axis,"global_position",work-Vector3.UP*.018,.21)
			continue
		var meat := Node3D.new()
		axis.add_child(meat)
		kebabs.append(meat)
		meat.global_position = dough.global_position
		var core := Props.oval(meat,Vector3.ZERO,Vector3(.048,.028,.298),raw)
		core.scale = Vector3(.076,.063,.078)
		await slide(dough,"scale",Vector3.ONE*pow(maxf(.001,(3-i)/4.),.333),.26)
		await slide(meat,"position",Vector3.ZERO,.38)
		await slide(core,"scale",Vector3(.046,.025,.296),.55)
		for j in 12:
			var taper := .81 if j in [0,11] else 1.
			var ridge := Props.oval(meat,Vector3(0,0,(j-5.5)*.023),Vector3(.051*taper,.033*taper,.036),raw)
			ridge.rotation.y = .09*sin(j*2.7)
			await get_tree().create_timer(.046).timeout
		await slide(axis,"global_position",work-Vector3.UP*.018,.21)
	dough.hide()

func grill_food() -> void:
	var grill := grill_socket.get_parent_node_3d()
	grill.add_child(grill_flames)
	var gas := Props.finish(Color("#2978e8"))
	gas.emission_enabled = true
	gas.emission = Color("#237bff")
	for i in 5:
		for j in 8:
			var jet := Props.ring(grill_flames,.014,.003,0,.062,gas)
			jet.position = Vector3(grill.to_local(skewer_slots[i]).x,.876,(j-3.5)*.064)
	game_audio.effect("burner")
	var focus := skewer_slots[2]
	await visit(focus+Vector3(-.52,.62,.48),focus,48.)
	for i in 5:
		await slide(skewers[i],"global_position",skewer_slots[i]+Vector3.UP*.14,.5)
		await slide(skewers[i],"global_rotation:y",grill_yaw,.28)
		await slide(skewers[i],"global_position",skewer_slots[i],.28)
	var toast := Props.finish(Color("#aa532c"),0,Vector2(3,5))
	var roast := Props.finish(Color("#8d4023"),0,Vector2(4,6))
	var charred := Props.finish(Color("#4b221a"))
	for turn in 4:
		for i in 5:
			await slide(skewers[i],"rotation:z",skewers[i].rotation.z+PI,.28)
			if i==4:
				for fruit in tomatoes:
					Props.oval(fruit,Vector3(.021*cos(turn*1.57),.021*sin(turn*1.57),0),Vector3(.009,.009,.021),charred)
			else:
				for rib in kebabs[i].get_children():
					rib.material_override = toast if turn<2 else roast
				if turn == 2:
					for j in 11:
						for side in [-1,1]:
							Props.oval(kebabs[i],Vector3(0,.012*side,(j-5)*.023),Vector3(.034,.004,.004),charred).rotation.y=.11*sin(j)
	grill_flames.hide()
	game_audio.effect("click")
	await close_up(focus)
	# Clean the raw skewer tray before using it for cooked meat.
	await move_item("KebabTray",SINK,"سینک")
	await stream_between(SINK+Vector3.UP*.27,SINK+Vector3.UP*.02,Color("#b4d9e3"),.83,.012)
	await return_item("KebabTray")

var grill_yaw: float
var soda: Node3D
var doogh: Node3D
var glasses: Array[Node3D] = []
var saucepan: Node3D
var melted: MeshInstance3D
var wrapper: Node3D

func setup_drinks(counter: Node3D) -> void:
	soda = get_parent().get_node("PrepareKitchen").find_child("SodaFountain",true,false)
	soda.reparent(counter)
	soda.position = Vector3(.048,.91,.35)
	doogh = soda.duplicate() as Node3D
	soda.get_parent().add_child(doogh)
	doogh.name = "DooghFountain"
	doogh.position.x -= .34
	var enamel := Props.finish(Color("#137b91"),.24)
	for child in doogh.get_children():
		if child is Label3D: child.text = "دوغ"
		elif child.name.begins_with("Glass"): child.hide()
		elif child is MeshInstance3D and child.position.y > .19 and child.position.z < 0:
			child.material_override = enamel
	setup_tray(counter)

func interaction_point() -> Vector3:
	if steps[step].Action == "drinks": return soda.global_position
	return super.interaction_point()

func fill_drinks() -> void:
	await visit(soda.to_global(Vector3(0,.55,1.06)),soda.to_global(Vector3(0,.17,.08)),56.)
	for i in 4:
		var station := doogh if i<2 else soda
		var glass := glasses[i]
		var home := glass.position
		await slide(glass,"global_position",station.to_global(Vector3(0,.054,.25)),.46)
		await slide(glass,"global_position",station.to_global(Vector3(0,.042,.085)),.61)
		var liquid := Props.finish(Color("#faf8e9" if i<2 else "#522012"))
		var stream := Props.ring(station,.005,.005,.161,.216,liquid)
		stream.position.z = .085
		var drink := Props.ring(glass,.024,.035,.012,.139,liquid)
		drink.scale.y = .02
		game_audio.effect("pour")
		var fill := create_tween().set_parallel()
		fill.tween_property(drink,"scale:y",1.,1.24)
		fill.tween_property(drink,"position:y",.081,1.24)
		await fill.finished
		stream.queue_free()
		Props.ring(glass,.035,.035,.152,.005,Props.finish(Color("#ffffff" if i<2 else "#d7ab77")))
		await slide(glass,"global_position",station.to_global(Vector3(0,.054,.25)),.31)
		await slide(glass,"position",home,.55)

var oranges: Array[Node3D] = []
var halves: Array[Node3D] = []
var peel := Props.finish(Color("#ff9322"),0,Vector2(7,6))

func stock_citrus(shelf: Node3D, stockroom: Inventory) -> void:
	for i in 2:
		var fruit := Props.group(shelf,Vector3((i-.5)*.09,.013,.08))
		Props.oval(fruit,Vector3.UP*.033,Vector3(.069,.066,.069),peel)
		Props.ring(fruit,.006,.003,.066,.004,Props.finish(Color("#648136")))
		oranges.append(fruit)
		stockroom.register("Narenj",fruit,shelf,"یخچال",fridge_door)

func half_orange(board: Node3D, point: Vector3) -> Node3D:
	var fruit := Props.group(board,point)
	var pith := Props.finish(Color("#fff0bd"))
	var flesh := Props.finish(Color("#ffaf29"),0,Vector2(4,4))
	Props.vessel(fruit,[Vector2(.001,0),Vector2(.012,.002),Vector2(.023,.009),Vector2(.031,.02),Vector2(.034,.033),Vector2(.001,.033)],peel)
	Props.ring(fruit,.031,.031,.033,.001,pith)
	Props.ring(fruit,.028,.028,.034,.001,flesh)
	for j in 5:
		Props.block(fruit,Vector3(.056,.0008,.001),Vector3.UP*.0346,pith).rotation.y = j*PI/5
	Props.ring(fruit,.003,.003,.035,.001,pith)
	halves.append(fruit)
	return fruit

func halve_oranges() -> void:
	var board := prop("CuttingBoard")
	var knife := prop("TableKnife")
	var focus := board.global_position+Vector3.UP*.022
	await move_item("TableKnife",focus+Vector3.UP*.13,"تختهٔ برش")
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.25)
	var edge: Vector3 = knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	await close_up(focus)
	for i in 2:
		var point := Vector3(0,.022,(i-.5)*.096)
		await move_food(oranges[i],board,point,Vector3.ONE,false)
		var contact := board.to_global(point)-edge
		await slide(knife,"global_position",contact+Vector3.UP*.10,.27)
		await slide(knife,"global_position",contact,.28)
		game_audio.effect("place")
		oranges[i].hide()
		for j in 2:
			var side := 2*j-1
			var half := half_orange(board,point+Vector3(.034*side,.034,0))
			half.rotation.z = side*PI/2
			var open := create_tween().set_parallel()
			open.tween_property(half,"rotation:z",0.,.39)
			open.tween_property(half,"position",point+Vector3.RIGHT*.054*side,.39)
		await slide(knife,"global_position",contact+Vector3.UP*.12,.43)
	await slide(knife,"global_rotation",Vector3.ZERO,.21)
	await return_item("TableKnife")
	for i in 2:
		var dish: Node3D = platters[i].node
		for j in 2:
			await move_food(halves[2*i+j],dish,Vector3(-.15,.027,-.091+.069*j),Vector3.ONE)
		await close_up(dish.global_position)

var drink_tray: Node3D
var lower_shelf: Vector3

func setup_tray(counter: Node3D) -> void:
	drink_tray = Props.group(counter,Vector3(.386,.91,.39))
	var steel := Props.finish(Color("#c3d5d9"),.72)
	Props.block(drink_tray,Vector3(.27,.009,.246),Vector3.UP*.0045,steel)
	for side in [-1,1]:
		Props.block(drink_tray,Vector3(.005,.021,.246),Vector3(.132*side,.011,0),steel)
		Props.block(drink_tray,Vector3(.26,.021,.005),Vector3(0,.011,.12*side),steel)
		Props.block(drink_tray,Vector3(.031,.013,.09),Vector3(.148*side,.019,0),Props.finish(Color("#176368")))
	for i in 4:
		var glass := soda.get_node("Glass%d"%i) as Node3D
		glass.reparent(drink_tray)
		glass.position = Vector3((i%2-.5)*.106,.009,(floori(i/2.)-.5)*.106)
		glasses.append(glass)

func serve_drinks(on_cart: bool) -> void:
	var cart: Node3D = service.cart
	var approach := Vector3(0,0,.49)
	if on_cart:
		var low := INF
		for shelf: MeshInstance3D in cart.find_children("Walnut shelf*","MeshInstance3D",true,false):
			var bounds := (cart.global_transform.affine_inverse()*shelf.global_transform)*shelf.get_aabb()
			if bounds.end.y < low:
				low = bounds.end.y
				lower_shelf = Vector3(bounds.get_center().x,low,bounds.get_center().z)
		await close_up(drink_tray.global_position)
		await slide(drink_tray,"position:y",1.17,.35)
		drink_tray.reparent(cart)
		await visit(cart.to_global(lower_shelf+Vector3(.38,.28,1.12)),cart.to_global(lower_shelf+Vector3.UP*.12),49.)
		await slide(drink_tray,"position",lower_shelf+approach+Vector3.UP*.03,.94)
		await slide(drink_tray,"rotation:y",0.,.22)
		await slide(drink_tray,"position",lower_shelf+Vector3.UP*.03,.58)
		await slide(drink_tray,"position",lower_shelf,.18)
		return
	await visit(cart.to_global(lower_shelf+Vector3(.38,.28,1.12)),cart.to_global(lower_shelf+Vector3.UP*.12),49.)
	await slide(drink_tray,"position",lower_shelf+approach,.57)
	await slide(drink_tray,"position",Vector3.UP*.841+approach,.42)
	await slide(drink_tray,"position",Vector3.UP*.841,.46)
	for i in 4:
		var side := 1 if i%2 else -1
		await move_food(glasses[i],service.tables[4],Vector3(.31*side,.761,.24 if i<2 else -.24),Vector3.ONE)


func wrap_butter(model: Node3D) -> void:
	wrapper = Props.group(model,Vector3.ZERO)
	var paper := Props.finish(Color("#fff7db"))
	var ink := Props.finish(Color("#154c50"))
	Props.block(wrapper,Vector3(.079,.034,.051),Vector3.UP*.016,paper)
	Props.block(wrapper,Vector3(.055,.035,.052),Vector3.UP*.016,ink)
	for side in [-1,1]:
		Props.block(wrapper,Vector3(.002,.036,.053),Vector3(.025*side,.016,0),fat)
		for flap in [-1,1]:
			var fold := Props.block(wrapper,Vector3(.001,.019,.049),Vector3(.040*side,.016+.007*flap,0),paper)
			fold.rotation.x = flap*.14
	Props.print_label(wrapper,"کره",Vector3(0,.016,.027),.00029)
	Props.print_label(wrapper,"کره حیوانی",Vector3(0,.035,0),.00015).rotation.x = -PI/2

func melt_butter() -> void:
	var tray := prop("KebabTray")
	await close_up(tray.global_position)
	for i in 5:
		var at := tray.to_global(Vector3((i-2)*.069,.043,0))
		await slide(skewers[i],"global_position",at+Vector3.UP*.17,.58)
		await slide(skewers[i],"global_rotation:y",0.,.26)
		await slide(skewers[i],"global_position",at,.28)
	steam.emitting = false
	await flame(false)
	await return_item("PotLid")
	await return_item("StockPot")
	saucepan = Props.group(self,BURNER+Vector3.UP*.22)
	var steel := Props.finish(Color("#b6c5cc"),.72)
	Props.vessel(saucepan,[Vector2(.001,0),Vector2(.067,0),Vector2(.074,.009),Vector2(.074,.069),Vector2(.07,.069),Vector2(.07,.008),Vector2(.001,.008)],steel)
	Props.block(saucepan,Vector3(.126,.017,.024),Vector3(-.132,.052,0),Props.finish(Color("#303c40")))
	await close_up(BURNER+Vector3.UP*.074)
	await slide(saucepan,"global_position",BURNER,.46)
	await move_item("KebabButter",BURNER+Vector3.UP*.154,"بالای قابلمه")
	await slide(wrapper,"scale:x",1.56,.36)
	await slide(wrapper,"position:x",-.13,.44)
	wrapper.hide()
	await slide(prop("KebabButter"),"global_position",BURNER+Vector3.UP*.01,.36)
	await flame(true)
	melted = surface_disc(saucepan,Vector3.UP*.012,.065,.008,Color("#ffc833"))
	melted.scale = Vector3(.12,1,.12)
	var heat := create_tween().set_parallel()
	heat.tween_property(melted,"scale",Vector3.ONE,1.9)
	heat.tween_property(prop("KebabButter"),"scale",Vector3.ONE*.01,1.9)
	await heat.finished
	prop("KebabButter").hide()
	await flame(false)

func glaze() -> void:
	var glazed := Props.finish(Color("#ad5727"),0,Vector2(4,6))
	glazed.roughness = .17
	for i in 4:
		var target := kebabs[i].global_position+Vector3.UP*.018
		if i%2==0: await close_up(target+Vector3.UP*.055)
		await slide(saucepan,"global_position",target+Vector3(-.089,.154,0),.55)
		await slide(saucepan,"rotation:z",-1.13,.37)
		game_audio.effect("pour")
		var pour := create_tween().set_parallel()
		pour.tween_property(melted,"scale:y",.76-i*.24,.84)
		pour.tween_property(saucepan,"global_position:x",target.x+.008,.84)
		for j in 4:
			var end := target+Vector3.RIGHT*(j-1.5)*.03
			await stream_between(saucepan.to_global(Vector3(.07,.069,0)),end,Color("#ffcc44"),.21,.003)
		for rib in kebabs[i].get_children().slice(0,13): rib.material_override = glazed
		await slide(saucepan,"rotation:z",0.,.31)
	melted.hide()
	await slide(saucepan,"global_position",BURNER,.71)


func plate_food() -> void:
	var other := grain_pile.duplicate() as Node3D
	grain_pile.get_parent().add_child(other)
	for i in 2:
		var dish: Node3D = platters[i].node
		await move_food(grain_pile if i==0 else other,dish,Vector3(-.04,.025,-.054),Vector3(1.13,1.14,.65))
		for j in range(i,slices.size(),2):
			slices[j].material_override=Props.finish(Color("#c78432"))
			await move_food(slices[j],dish,Vector3(.097,.034+floori(j/2.)*.006,-.079+floori(j/2.)*.022),Vector3(.71,1,.71),false)
		await visit(dish.global_position+Vector3(-.12,.62,.32),dish.global_position,48.)
		for j in 2:
			var k := i*2+j
			var axis := skewers[k]
			var land := dish.to_global(Vector3(0,.043,.024+j*.054))
			await slide(axis,"global_position",land+Vector3.UP*.12,.52)
			await slide(axis,"rotation:y",PI/2,.27)
			await slide(axis,"global_position",land,.21)
			kebabs[k].reparent(dish)
			await slide(axis,"global_position",land+Vector3.RIGHT*.5,.41)
			await slide(axis,"rotation:y",grill_yaw,.39)
			await slide(axis,"global_position",skewer_slots[k],.52)
		for j in 2:
			var fruit := tomatoes[3-i*2-j] as Node3D
			await slide(fruit,"position",Vector3(0,0,-.35),.21)
			await move_food(fruit,dish,Vector3(.151,.049,-.067+j*.054),Vector3.ONE,false)
		await close_up(dish.global_position)
	await glaze()
	await slide(skewers[4],"global_position",skewer_slots[4]+Vector3.UP*.15,.59)
	await slide(skewers[4],"global_rotation:y",grill_yaw,.3)
	await slide(skewers[4],"global_position",skewer_slots[4],.2)
