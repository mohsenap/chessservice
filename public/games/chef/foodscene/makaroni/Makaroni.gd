extends "user://foodscene/shared/RecipeFlow.gd"

const Props := preload("user://foodscene/joojeh_kabab/KababProps.gd")
const SINK := Vector3(22.98,.93,4.43)
const SHARED_LINES := {
	"FryingPan":"fryingpan", "deliver":"deliver",
	"bring_cart":"bring_cart", "push_cart":"push_cart"
}
var onion: Node3D
var sauce: Node3D
var noodles: Node3D
var layers: Array[Node3D] = []
var water: Node3D
var steam: CPUParticles3D
var slices: Array[Node3D] = []

func voice_for(cue: String) -> AudioStream:
	if cue in ["brown","dish","load_cart","deliver_table"]:
		return null
	var voice_cue := "ServingTray" if cue in ["Platter","Tray"] else cue
	if SHARED_LINES.has(voice_cue):
		return ModelLibrary.voice("user://foodscene/sharedsounds/%s.mp3" % SHARED_LINES[voice_cue])
	return ModelLibrary.voice("user://foodscene/makaroni/sound/%s.mp3" % voice_cue)

func present_pickup(unit: Dictionary) -> void:
	if unit.kind in ["Oil","Onion","Potato","StockPot","FryingPan","PotLid","Colander"]:
		var focus: Vector3 = unit.node.global_position + Vector3.UP * .015
		var eye_direction := (camera.global_position - focus).normalized()
		await visit(camera.global_position + eye_direction * .3,focus,camera.fov)
	var clip := voice_for(unit.kind)
	if clip:
		narrate(clip)
		await narrator.finished

func interaction_point() -> Vector3:
	var kind := str(steps[step].get("Target",""))
	if picked.has(kind):
		return picked[kind].node.global_position
	return super.interaction_point()

func move_item(kind: String, point: Vector3, location: String, holder: Node3D = self) -> void:
	await transfer(picked[kind],point,location,holder)

func return_item(kind: String) -> void:
	await move_item(kind,picked[kind].desk,"میز کار")

func season(kind: String, point: Vector3, tilt: float) -> void:
	var unit: Node3D = picked[kind].node
	var cap := unit.find_child("Screw cap*",true,false) as Node3D if kind == "Oil" else null
	# Offset tall bottles so their mouth is above the food at full tilt.
	var height := .29 if kind == "Oil" else (.10 if kind == "TomatoPaste" else .139)
	await move_item(kind,point + Vector3.UP*.1 - (Vector3.UP*height).rotated(Vector3.BACK,tilt),"بالای ظرف")
	if cap: cap.hide()
	await slide(unit,"rotation:z",tilt,.35)
	game_audio.effect("pour" if kind in ["Oil","TomatoPaste"] else "shake")
	if kind == "Oil":
		var pot_oil: bool = step < steps.size() and steps[step].Action == "tahdig"
		var vessel: Node3D = picked.StockPot.node if pot_oil else picked.FryingPan.node
		var bottom := Vector3(0,.0145,0) if pot_oil else Vector3(-.096,.009,0)
		var mouth := unit.to_global(Vector3.UP*height)
		var end := vessel.to_global(bottom)
		var stream := surface_disc(self,to_local((mouth+end)*.5),.004,mouth.distance_to(end),COOKING_OIL)
		stream.global_basis = Basis(Quaternion(Vector3.UP,end.direction_to(mouth)))
		var pool := surface_disc(vessel,bottom,.115 if pot_oil else .094,.0015,COOKING_OIL)
		pool.scale = Vector3(.06,1,.06)
		if not pot_oil: frying_active = service.burner.visible
		await slide(pool,"scale",Vector3.ONE,.85)
		stream.queue_free()
	else:
		var landing := water.global_position if kind == "Salt" else sauce.to_global(Vector3.UP*.016)
		if kind in ["Turmeric","TomatoPaste"]:
			var paste := kind == "TomatoPaste"
			var coating := surface_disc(sauce,Vector3.UP*(.017 if paste else .015),.098 if paste else .072,.004,Color("#ad3822" if paste else "#efa92a"))
			coating.scale = Vector3(.04,1,.04)
			var spread := create_tween()
			spread.tween_interval(.3)
			spread.tween_property(coating,"scale",Vector3.ONE,.75)
		await pour_ingredient(kind,unit.to_global(Vector3.UP*height),landing,1.15)
	await slide(unit,"rotation:z",0.,.3)
	if cap: cap.show()
	await return_item(kind)

func surface_disc(parent: Node3D, at: Vector3, radius: float, height: float, tint: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if tint.a < 1.:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = .16
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	node.position = at
	return node

func show_steam(pot: Node3D, at_height: float) -> void:
	if not steam:
		steam = CPUParticles3D.new()
		steam.amount = 12
		steam.lifetime = .85
		steam.direction = Vector3.UP
		steam.spread = 18
		steam.gravity = Vector3(0,.15,0)
		steam.initial_velocity_min = .09
		steam.initial_velocity_max = .14
		steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		steam.emission_sphere_radius = .038
		var puff := SphereMesh.new()
		puff.radius = .009
		puff.height = .018
		puff.radial_segments = 8
		puff.rings = 4
		var mist := StandardMaterial3D.new()
		mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.albedo_color = Color(.92,.94,.96,.25)
		puff.material = mist
		steam.mesh = puff
		pot.add_child(steam)
	steam.position.y = at_height
	steam.emitting = true

func move_food(node: Node3D, parent: Node3D, local_point: Vector3, resting_scale := Vector3.ZERO, frame_landing := true) -> void:
	var end := parent.to_global(local_point)
	if frame_landing:
		await visit(end+Vector3(-.34,.42,.31),end,55.)
	node.reparent(parent)
	await slide(node,"position",local_point+Vector3.UP*.10,.42)
	var landing := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	landing.tween_property(node,"position",local_point,.33)
	if resting_scale != Vector3.ZERO:
		landing.tween_property(node,"quaternion",Quaternion.IDENTITY,.33)
		landing.tween_property(node,"scale",resting_scale,.33)
	await landing.finished

func flame(on: bool) -> void:
	game_audio.effect("burner" if on else "click")
	await slide(service.dial,"rotation:z",1.15 if on else 0.,.35)
	service.burner.visible = on
	if not on: frying_active = false

func cook(action_id: String) -> void:
	var pan: Node3D = picked.FryingPan.node
	var pot: Node3D = picked.StockPot.node
	var board: Node3D = picked.CuttingBoard.node
	var colander: Node3D = picked.Colander.node
	var platter: Node3D = picked.Platter.node
	match action_id:
		"chop":
			for kind in ["Onion","Potato"]:
				var cutting := board.to_global(Vector3(-.055 if kind == "Onion" else .055,.017,0))
				await move_item(kind,cutting,"تختهٔ برش")
				var knife: Node3D = picked.TableKnife.node
				await move_item("TableKnife",cutting + Vector3.UP*.13,"تختهٔ برش")
				await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.28)
				var edge: Vector3 = knife.global_basis * Vector3(knife.get_meta("cutting_edge"))
				for stroke in 3:
					var contact := cutting+Vector3((stroke-1)*.012,.001,0)-edge
					await slide(knife,"global_position",contact+Vector3.UP*.085,.16)
					await slide(knife,"global_position",contact,.20)
					game_audio.effect("place")
				await slide(knife,"global_position",knife.global_position+Vector3.UP*.10,.16)
				await slide(knife,"global_rotation",Vector3.ZERO,.25)
				picked[kind].node.hide()
				if kind == "Onion":
					onion = Props.onion_crescents(board)
					onion.position.x = -.055
				else:
					for i in 5:
						slices.append(surface_disc(board,Vector3(.045,.018+i*.009,0),.038,.008,Color("#efce82")))
			await return_item("TableKnife")
		"saute":
			await flame(true)
			await slide(pan,"rotation:y",PI,.4)
			await move_item("FryingPan",BURNER-Vector3(.096,0,0),"اجاق")
			await season("Oil",BURNER,-1.95)
			await move_food(onion,pan,Vector3(-.096,.027,0))
		"brown":
			await move_item("GroundBeef",BURNER+Vector3.UP*.14,"بالای تابه")
			await slide(picked.GroundBeef.node,"rotation:z",1.6,.4)
			picked.GroundBeef.node.hide()
			sauce = inventory.model("Prepared/MeatSauce",pan,Vector3(-.096,.031,0))
			for i in 4:
				await slide(pan,"rotation:x",.10 if i%2==0 else -.10,.18)
			await slide(pan,"rotation:x",0.,.16)
		"sauce":
			for kind in ["Turmeric","BlackPepper","Paprika","Cumin","TomatoPaste"]:
				await season(kind,BURNER,1.9)
			await visit(BURNER+Vector3(-.24,.42,.17),BURNER,50.)
			for angle in [.16,-.16,.10,0.]:
				await slide(pan,"rotation:x",angle,.18)
			var red := StandardMaterial3D.new()
			red.albedo_color = Color("#ad3822")
			for meat in sauce.find_children("*","MeshInstance3D",true,false):
				meat.material_override = red
			await flame(false)
			await move_item("FryingPan",picked.FryingPan.desk,"میز کار")
		"boil":
			await move_item("StockPot",SINK,"سینک")
			water = surface_disc(pot,Vector3.UP*.012,.113,.004,Color("#80b6c1"))
			game_audio.effect("pour")
			await slide(water,"position:y",.12,1.2)
			await move_item("StockPot",BURNER,"اجاق")
			await season("Salt",BURNER+Vector3.UP*.13,2.1)
			await flame(true)
			show_steam(pot,.13)
		"pasta":
			await move_item("Spaghetti",BURNER+Vector3.UP*.22,"قابلمه")
			var carton: Node3D = picked.Spaghetti.node
			carton.get_node("EndCap").hide()
			await slide(carton,"rotation:z",-1.05,.5)
			var strands := carton.find_child("Visible dry durum strands",true,false) as Node3D
			if strands:
				strands.reparent(self)
				await slide(strands,"global_position",pot.to_global(Vector3.UP*.13),.65)
				strands.hide()
			picked.Spaghetti.node.hide()
			noodles = inventory.model("Prepared/BoiledSpaghetti",pot,Vector3.UP*.119)
			noodles.scale = Vector3(1.44,1.10,2.06)
			await slide(noodles,"rotation:y",1.5,1.2)
		"drain":
			steam.emitting = false
			await flame(false)
			await move_item("Colander",SINK,"سینک")
			await move_item("StockPot",SINK+Vector3(-.12,.21,0),"بالای آبکش")
			await slide(pot,"rotation:z",-1.32,.55)
			game_audio.effect("pour")
			water.hide()
			await move_food(noodles,colander,Vector3.UP*.035,Vector3(.88,.97,1.25))
			await slide(pot,"rotation:z",0.,.4)
			await move_item("StockPot",BURNER,"اجاق")
		"tahdig":
			await season("Oil",BURNER+Vector3.UP*.09,-1.95)
			var center := pot.to_global(Vector3.UP*.075)
			await visit(center+Vector3(-.045,.64,.065),center,44.)
			for i in slices.size():
				var a := i*TAU/slices.size()
				await move_food(slices[i],pot,Vector3(.066*cos(a),.020,.066*sin(a)),Vector3.ZERO,false)
		"layer":
			for portion in 2:
				for kind in ["Colander","FryingPan"]:
					var container: Node3D = picked[kind].node
					var food := noodles if kind=="Colander" else sauce
					await move_item(kind,BURNER+Vector3(-.145,.25,0),"بالای قابلمه")
					await slide(container,"rotation:z",-1.05 if kind=="Colander" else .95,.42)
					var layer := food
					if portion==0:
						layer = food.duplicate() as Node3D
						food.get_parent().add_child(layer)
						food.scale.y *= .5
						layer.scale.y *= .5
					var thickness := Vector3(1.44,1.0,2.06) if kind=="Colander" else Vector3(1.03,1.6,1.03)
					var heights := [.024,.064,.089,.133]
					await move_food(layer,pot,Vector3.UP*float(heights[layers.size()]),thickness)
					layers.append(layer)
					if kind=="FryingPan": onion.hide()
					await slide(container,"rotation:z",0.,.4)
					await return_item(kind)
		"steam":
			await flame(true)
			await move_item("PotLid",pot.to_global(Vector3.UP*.163),"در قابلمه",pot)
			await visit(BURNER+Vector3(-.48,.46,.32),BURNER+Vector3.UP*.15,52.)
			show_steam(pot,.19)
			await slide(service.dial,"rotation:z",.45,.4)
			await get_tree().create_timer(1.8).timeout
		"dish":
			steam.emitting = false
			await flame(false)
			await return_item("PotLid")
			for layer in layers: layer.hide()
			for slice in slices: slice.hide()
			var serving := inventory.model("Prepared/Makaroni",pot,Vector3.UP*.11)
			serving.scale = Vector3(1.44,1.30,2.06)
			var dest := platter.to_global(Vector3.UP*.025)
			await move_item("StockPot",dest+Vector3.UP*.24,"بالای دیس")
			await slide(pot,"rotation:z",PI,.85)
			serving.reparent(platter)
			var settle := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			settle.tween_property(serving,"position",Vector3.UP*.023,.52)
			settle.tween_property(serving,"quaternion",Quaternion.IDENTITY,.52)
			settle.tween_property(serving,"scale",Vector3(2.40,2.05,2.30),.52)
			await settle.finished
			# The inverted bottom layer lands golden-side up on the noodle mound.
			var topping := [Vector3(-.078,.114,0),Vector3(.078,.106,0),Vector3(.034,.115,.057),Vector3(-.034,.105,-.057),Vector3(.034,.11,-.057)]
			var crisp := StandardMaterial3D.new()
			crisp.albedo_color = Color("#d79a45")
			var release := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			for i in slices.size():
				var slice := slices[i] as MeshInstance3D
				slice.reparent(platter)
				slice.material_override = crisp
				slice.show()
				release.tween_property(slice,"position",topping[i],.4)
				release.tween_property(slice,"quaternion",Quaternion.IDENTITY,.4)
			await release.finished
			await slide(pot,"rotation:z",0.,.55)
			await return_item("StockPot")
			await visit(dest+Vector3(-.15,.59,.22),dest+Vector3.UP*.055,50.)
		_:
			await super.cook(action_id)
