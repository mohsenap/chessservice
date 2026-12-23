extends "user://foodscene/shared/RecipeFlow.gd"

const Props := preload("user://foodscene/chocolate_cake/PastryProps.gd")
const BENCH := Vector3(17.8,.905,-10.95)
const OVEN := Vector3(22.96,.996,-11.595)
const VOICES := "user://foodscene/chocolate_cake/sound/"
const COLORS := {"CakeFlour":Color("#eee1c8"),"CasterSugar":Color("#faf7eb"),"NaturalCocoa":Color("#704735"),"BakingSoda":Color("#e6ebe7"),"FineSalt":Color("#fffdf4"),"Water":Color(.65,.86,.96,.58),"WhiteVinegar":Color(.93,.91,.72,.68),"CakeOil":COOKING_OIL}
var layers: Array[MeshInstance3D] = []
var bottles: Array[Node3D] = []
var caption := Label.new()
var mixture: MeshInstance3D
var sponge: Node3D
var door := Node3D.new()
var display_hinge: Node3D
var guest_table: Node3D

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var oven := get_parent().get_node("PrepareKitchen/PastryDeckOven") as Node3D
	oven.add_child(door)
	door.position = Vector3(-.12,.89,.45)
	for panel: MeshInstance3D in oven.find_children("*","MeshInstance3D",true,false):
		var title := str(panel.name)
		if oven.to_local(panel.global_position).y > .85 and (title.begins_with("Door ") or title.begins_with("Heatproof door") or title.begins_with("Insulated door pull")):
			panel.reparent(door)
	super.start(food,chef,stockroom)
	build_tools()
	guest_table = service.find_child("CafeTable1",true,false) as Node3D
	if not guest_table:
		push_error("Missing CafeTable1 for chocolate cake")
		return
	var tissues := guest_table.get_node_or_null("TissueBox") as Node3D
	if tissues:
		tissues.position = Vector3(-.25,tissues.position.y,.30)
	status.get_parent().get_parent().add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.anchor_left = .15
	caption.anchor_right = .85
	caption.offset_top = -96
	caption.offset_bottom = -18
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.text_direction = Control.TEXT_DIRECTION_RTL
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",32)
	caption.add_theme_stylebox_override("normal",surface(Color("#183a3b")))
	caption.hide()

func voice_for(cue: String) -> AudioStream:
	for extension: String in [".wav",".mp3"]:
		var path := VOICES + cue + extension
		if FileAccess.file_exists(path):
			return ModelLibrary.voice(path)
	return null

func speak_step() -> void:
	if step >= steps.size():
		play_cue("finished")
	elif not current.is_empty():
		play_cue("deliver" if carrying else str(current.kind))

func play_cue(key: String) -> void:
	var clip := voice_for(key)
	if clip:
		narrate(clip)

func finish_cue() -> void:
	if narrator.playing:
		await narrator.finished

func present_pickup(unit: Dictionary) -> void:
	await finish_cue()
	play_cue(unit.kind)
	await finish_cue()
	caption.hide()

func deliver() -> void:
	caption.hide()
	await super.deliver()
	await finish_cue()

func look_in_bowl(bowl: Node3D) -> void:
	var center := bowl.global_position + Vector3.UP*.065
	var frame := camera.get_viewport().get_visible_rect().size
	var distance_scale := maxf(1.,.84*frame.y/frame.x)
	await visit(center+Vector3(.025,.49,.17)*distance_scale,center,40.)

func collection_aisle() -> float:
	return -13.6

func staging_slot(slot: int) -> Vector3:
	return BENCH + Vector3((slot%8-3.5)*.51,0,-.50+floori(slot/8.0)*.62)

func staging_approach() -> Vector3:
	return BENCH + Vector3(0,.68,-1.62)

func interaction_point() -> Vector3:
	match steps[step].Action:
		"preheat","bake","cool": return OVEN + Vector3.LEFT*.46
		"dry": return picked.Scale.node.global_position
		"mix": return picked.MixBowl.node.global_position
		"grease","fill": return picked.CakeTin.node.global_position
		"decorate": return picked.CoolingRack.node.global_position
		"refrigerate","load_cart": return picked.CakeTray.node.global_position
		_: return super.interaction_point()

func serving_vessel() -> Dictionary:
	return picked.get("CakeTray",{})

func weight_label(kind: String) -> String:
	var amount := str(materials[kind].Amount).split(" و ")[0]
	return "%s %s" % [Inventory.NAMES.get(kind,kind),amount]

func portion(kind: String, bowl: Node3D) -> void:
	if bowl == picked.MixBowl.node:
		caption.text = weight_label(kind)
		caption.show()
	else:
		caption.hide()
	var jar: Node3D = picked[kind].node
	var origin := jar.global_position
	var lid := jar.get_node("Lid") as Node3D
	lid.reparent(self)
	await slide(lid,"global_position",origin+Vector3(.09,.009,0),.18)
	await slide(jar,"global_position",bowl.global_position+Vector3(.156,.18,0),.24)
	await slide(jar,"rotation:z",1.94,.22)
	var mouth := jar.to_global(Vector3.UP*.18)
	var landing := bowl.global_position + Vector3.UP*((.069 if mixture else .043)+.002*layers.size() if bowl == picked.MixBowl.node else .006)
	var tint: Color = COLORS[kind]
	if kind in ["Water","WhiteVinegar","CakeOil"]:
		await ribbon(mouth,landing,tint,.004,.85)
	else:
		await pour_ingredient(kind,mouth,landing,.95,tint)
	if bowl == picked.MixBowl.node:
		var layer := Props.ring(bowl,.074,.078,(.069 if mixture else .043)+.002*layers.size(),.005,Props.finish(tint))
		if kind=="CakeOil": layer.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		layers.append(layer)
	await slide(jar,"rotation:z",0.,.20)
	await slide(jar,"global_position",origin,.24)
	await slide(lid,"global_position",jar.to_global(Vector3.UP*.176),.18)
	lid.reparent(jar)

func cook(operation: String) -> void:
	var bowl: Node3D = picked.MixBowl.node
	var tin: Node3D = picked.CakeTin.node
	var rack: Node3D = picked.CoolingRack.node
	caption.hide()
	if operation not in ["dry","mix"]:
		play_cue("serve" if operation == "refrigerate" else operation)
	match operation:
		"preheat":
			Props.print_label(self,"۱۷۵ °C",OVEN+Vector3(-.54,.34,0),.00065)
			get_child(-1).billboard = BaseMaterial3D.BILLBOARD_ENABLED
		"grease":
			await look_in_bowl(tin)
			await portion("CakeOil",tin)
			var brush: Node3D = picked.PastryBrush.node
			var rest := brush.global_position
			await slide(brush,"global_position",tin.global_position+Vector3.UP*.14,.35)
			await slide(brush,"rotation:x",-.68,.22)
			var tip := Vector3(0,.01,-.039)
			for i in 8:
				var angle := TAU*i/8
				await slide(brush,"rotation:y",-PI/2-angle,.12)
				var offset := brush.global_basis*tip
				var rim := Vector3(cos(angle),0,sin(angle))
				await slide(brush,"global_position",tin.global_position+rim*.084+Vector3.UP*.007-offset,.18)
				await slide(brush,"global_position",tin.global_position+rim*.094+Vector3.UP*.044-offset,.15)
				await slide(brush,"global_position",tin.global_position+Vector3.UP*.007-offset,.18)
			await slide(brush,"global_position",tin.global_position+Vector3.UP*.15,.20)
			await slide(brush,"rotation",Vector3.ZERO,.22)
			await slide(brush,"global_position",rest,.35)
			Props.ring(tin,.096,.096,.005,.001,Props.finish(Color("#a79870"),.51))
		"dry":
			await slide(bowl,"global_position",picked.Scale.node.global_position+Vector3(0,.038,-.015),.35)
			await look_in_bowl(bowl)
			play_cue(operation)
			await finish_cue()
			for kind in ["CakeFlour","CasterSugar","NaturalCocoa","BakingSoda","FineSalt"]:
				var readout := picked.Scale.node.get_child(-1) as Label3D
				readout.text = "%s ۰ گرم" % Inventory.NAMES.get(kind,kind)
				play_cue("add_"+kind)
				await portion(kind,bowl)
				readout.text = weight_label(kind)
				await finish_cue()
			clear_layers()
			mixture = Props.ring(bowl,.081,.090,.061,.012,Props.finish(Color("#977967"),0,Vector2(7,7)))
			await stir(bowl)
		"mix":
			await slide(bowl,"global_position",picked.MixBowl.desk,.36)
			await look_in_bowl(bowl)
			for kind in ["Water","CakeOil","WhiteVinegar"]:
				play_cue("add_"+kind)
				await portion(kind,bowl)
				await finish_cue()
			clear_layers()
			mixture.material_override = Props.finish(Color("#503027"))
			await stir(bowl)
		"fill":
			await look_in_bowl(tin)
			await slide(bowl,"global_position",tin.global_position+Vector3(.13,.21,0),.45)
			await slide(bowl,"rotation:z",1.32,.4)
			var filled := Props.ring(tin,.095,.096,.005,.034,Props.finish(Color("#503027")))
			filled.scale.y = .03
			var flow_tween := create_tween().set_parallel(true)
			flow_tween.tween_property(filled,"scale:y",1.,1.4)
			flow_tween.tween_property(filled,"position:y",.021,1.4)
			flow_tween.tween_property(mixture,"scale",Vector3.ONE*.01,1.4)
			await ribbon(bowl.to_global(Vector3(-.108,.104,0)),tin.global_position+Vector3.UP*.032,Color("#503027"),.011,1.4)
			mixture.queue_free()
			mixture = filled
			await slide(bowl,"rotation:z",0.,.3)
			await slide(bowl,"global_position",picked.MixBowl.desk,.4)
		"bake":
			await slide(door,"rotation:x",PI*.48,.38)
			await slide(tin,"global_position",OVEN+Vector3.LEFT*.85,.6)
			await slide(tin,"global_position",OVEN,.8)
			await slide(door,"rotation:x",0.,.38)
			await get_tree().create_timer(1.5).timeout
			mixture.queue_free()
			sponge = Node3D.new()
			tin.add_child(sponge)
			var crumb := Props.finish(Color("#503022"),0,Vector2(13,9))
			crumb.roughness = .89
			Props.vessel(sponge,[Vector2(.001,.004),Vector2(.096,.004),Vector2(.098,.047),Vector2(.095,.053),Vector2(.072,.059),Vector2(.031,.062),Vector2(.001,.063)],crumb)
		"cool":
			await slide(door,"rotation:x",PI*.48,.38)
			var mitts: Node3D = picked.OvenMitts.node
			await visit(OVEN+Vector3(-.74,.34,.23),tin.global_position,44.)
			mitts.global_rotation = tin.global_rotation
			await slide(mitts,"global_position",tin.global_position+Vector3.UP*.038,.45)
			mitts.reparent(tin)
			await slide(tin,"global_position",OVEN+Vector3.LEFT*.85,.5)
			await slide(door,"rotation:x",0.,.38)
			var lift := tin.global_position + Vector3.UP*.13
			await slide(tin,"global_position",lift,.24)
			var view_offset := Vector3(.16,.35,.47)
			await visit(lift+view_offset,lift,46.)
			var above_rack := rack.global_position+Vector3.UP*.16
			var carry := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			carry.tween_property(tin,"global_position",above_rack,1.4)
			carry.tween_property(camera,"global_position",above_rack+view_offset,1.4)
			await carry.finished
			await slide(tin,"global_position",rack.global_position+Vector3.UP*.02,.4)
			mitts.reparent(self)
			await slide(mitts,"global_position",picked.OvenMitts.desk,.35)
			await get_tree().create_timer(.8).timeout
			await slide(sponge,"global_position",rack.global_position+Vector3.UP*.12,.4)
			sponge.reparent(rack)
			await slide(tin,"global_position",picked.CakeTin.desk,.45)
			await slide(sponge,"global_position",rack.global_position+Vector3.UP*.02,.45)
		"decorate":
			await decorate_cake()
		"refrigerate":
			var tray: Node3D = picked.CakeTray.node
			await slide(sponge,"global_position",tray.global_position+Vector3.UP*.022,.5)
			sponge.reparent(tray)
			await refrigerate()
		"load_cart":
			await slide(display_hinge,"rotation:y",-1.56,.45)
			await super.cook("load_cart")
			await slide(display_hinge,"rotation:y",0.,.45)
		"bring_cart":
			var tray: Node3D = picked.CakeTray.node
			var stop := tray.global_position + Vector3.BACK*1.4
			stop.y = service.cart.global_position.y
			# Pass the oils cabinet on its left before lining up with the display.
			await service.drive(Vector3(9.20,stop.y,-6.10),camera)
			await service.drive(Vector3(9.20,stop.y,-8.70),camera)
			await service.drive(stop,camera)
		"push_cart":
			await push_cake_cart_to_guest()
		"deliver_table":
			await transfer(serving_vessel(),guest_table.to_global(Vector3(0,.761,0)),"میز مهمان",guest_table)
			await visit(guest_table.global_position+Vector3(.80,1.40,.65),picked.CakeTray.node.global_position,55.)
	await finish_cue()
	caption.hide()

func refrigerate() -> void:
	var display := get_parent().get_node("PrepareKitchen/PastryDisplay") as Node3D
	var top: Node3D
	for shelf: Node3D in display.find_children("Chilled shelf*","MeshInstance3D",true,false):
		if not top or shelf.global_position.y > top.global_position.y:
			top = shelf
	display_hinge = Node3D.new()
	display.add_child(display_hinge)
	display_hinge.position = Vector3(-.89,0,.37)
	for panel: MeshInstance3D in display.find_children("*","MeshInstance3D",true,false):
		if panel.position.x < 0 and (str(panel.name).begins_with("Glass display door") or str(panel.name).begins_with("Door pull") or str(panel.name).begins_with("Door meeting stile")):
			panel.reparent(display_hinge)
	var landing := top.global_position + Vector3(-.43,.011,0)
	await transfer(picked.CakeTray,landing+Vector3.BACK*.74,"جلوی یخچال ویترینی")
	await visit(landing+Vector3(.24,.24,1.25),landing,52.)
	await slide(display_hinge,"rotation:y",-1.56,.45)
	await slide(picked.CakeTray.node,"global_position",landing,.65)
	inventory.move(picked.CakeTray,top,"یخچال ویترینی")
	await slide(display_hinge,"rotation:y",0.,.45)

func push_cake_cart_to_guest() -> void:
	var table := guest_table
	var portal: Dictionary = service.portals[1]
	var doorway: Vector3 = portal.world
	var approach := doorway + Vector3(1.7,0,0)
	await service.drive(approach,camera)
	while float(portal.open) < .99:
		await get_tree().process_frame
	await service.drive(doorway-Vector3(2.4,0,0),camera)
	var distance := float(table.get_meta("radius"))+.80
	var parking := table.global_position+Vector3(0,0,distance)
	await service.drive(Vector3(parking.x,parking.y,doorway.z),camera)
	await service.drive(parking,camera)

func stir(bowl: Node3D) -> void:
	caption.text = "با همزن دستی گلوله‌های کاکائو را باز کن." if steps[step].Action == "dry" else "فقط تا ناپدید شدن رگه‌های آرد هم بزن."
	play_cue("stir_dry" if steps[step].Action == "dry" else "mix")
	var whisk: Node3D = picked.Whisk.node
	await slide(whisk,"global_position",bowl.global_position+Vector3(.075,.075,0),.28)
	var i := 0
	while i < 12 or narrator.playing:
		var angle := TAU*i/6
		await slide(whisk,"global_position",bowl.global_position+Vector3(.063+.022*cos(angle),.074,.022*sin(angle)),.065)
		i += 1
	await slide(whisk,"global_position",picked.Whisk.desk,.3)

func clear_layers() -> void:
	for layer in layers:
		layer.queue_free()
	layers.clear()

func ribbon(mouth: Vector3, landing: Vector3, tint: Color, radius: float, seconds: float) -> void:
	var direction := mouth-landing
	var mat := Props.finish(tint)
	if tint.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var stream := Props.ring(self,radius*.76,radius,0,direction.length(),mat)
	stream.global_position = (mouth+landing)*.5
	stream.global_basis = Basis(Quaternion(Vector3.UP,direction.normalized()))
	stream.scale = Vector3(.1,1,.1)
	var flow_tween := create_tween()
	flow_tween.tween_property(stream,"scale",Vector3.ONE,seconds*.15)
	flow_tween.tween_interval(seconds*.70)
	flow_tween.tween_property(stream,"scale",Vector3(.06,1,.06),seconds*.15)
	await flow_tween.finished
	stream.queue_free()

func build_tools() -> void:
	for i in 2:
		var bottle := Node3D.new()
		add_child(bottle)
		bottles.append(bottle)
		bottle.global_position = BENCH + Vector3(.43+.1*i,0,.39)
		var tint := Color("#683825") if i == 0 else Color("#ffefd1")
		var body := Props.finish(tint)
		var cap := Props.finish(Color("#b9815c") if i == 0 else Color("#d7b77f"))
		Props.ring(bottle,.028,.029,.054,.108,body)
		Props.ring(bottle,.029,.015,.118,.020,body)
		Props.ring(bottle,.018,.018,.132,.011,cap)
		Props.ring(bottle,.012,.002,.155,.036,cap)

func decorate_cake() -> void:
	await look_in_bowl(sponge)
	for i in bottles.size():
		var bottle := bottles[i]
		var rest := bottle.global_position
		var tint := Color("#382019") if i == 0 else Color("#fff1d7")
		var icing := Props.finish(tint)
		await slide(bottle,"global_position",sponge.global_position+Vector3(.09,.27,0),.35)
		await slide(bottle,"rotation:z",PI,.35)
		var center := Vector3(-.037 if i == 0 else .035,0,0)
		var pattern := PackedVector3Array()
		for j in 169:
			var angle := TAU*j/28
			var fraction := minf(1.,j/140.)
			var offset: Vector3
			if i == 0:
				offset = Vector3(.026*pow(sin(angle),3),0,-.00165*(13*cos(angle)-5*cos(2*angle)-2*cos(3*angle)-cos(4*angle)))
			else:
				var radius := .019+.008*cos(5*angle)
				offset = Vector3(radius*cos(angle),0,radius*sin(angle))
			pattern.append(center+fraction*offset)
		await pipe_stroke(bottle,pattern,icing,.004)
		for stripe in 2:
			var line := PackedVector3Array()
			for j in 25:
				var t := j/24.
				line.append(Vector3(lerpf(-.051,.051,t),0,(1 if i == 0 else -1)*(.040+.010*stripe+.004*sin(TAU*t))))
			await pipe_stroke(bottle,line,icing,.002)
		bottle.scale = Vector3.ONE
		await slide(bottle,"global_position",bottle.global_position+Vector3.UP*.06,.2)
		await slide(bottle,"rotation:z",0.,.3)
		await slide(bottle,"global_position",rest,.35)

func pipe_stroke(bottle: Node3D, points: PackedVector3Array, icing: Material, radius: float) -> void:
	var previous := Vector3.ZERO
	for j in points.size():
		var point := points[j]
		point.y = .064-.008*point.length()/.096
		var target := sponge.to_global(point)+Vector3.UP*.174
		await slide(bottle,"global_position",target,.20 if j == 0 else .016)
		if j > 0:
			var segment := point-previous
			var bead := Props.ring(sponge,radius,radius,0,segment.length()+.001,icing)
			bead.position = (point+previous)*.5
			bead.basis = Basis(Quaternion(Vector3.UP,segment.normalized()))
		bottle.scale = Vector3(.91,1,.91)
		previous = point
	bottle.scale = Vector3.ONE
	await slide(bottle,"global_position",bottle.global_position+Vector3.UP*.025,.10)
