extends "user://foodscene/shared/RecipeFlow.gd"

const Station := preload("user://foodscene/bake_bread/BreadStation.gd")
@onready var bench: Station = get_parent().get_node("PrepareKitchen").bakery
var loaves: Array[Node3D] = []

func interaction_point() -> Vector3:
	match steps[step].Action:
		"bake": return handle_center(bench.loading_peel)
		"box": return handle_center(bench.unloading_peel)
		"flour", "roll": return bench.to_global(Station.ROLLING_SPOT)
	return super.interaction_point()

func handle_center(peel: Node3D) -> Vector3:
	var handle := peel.find_child("Beech handle*",true,false) as MeshInstance3D
	return handle.to_global(handle.get_aabb().get_center())

func frame_work(point: Vector3) -> void:
	await visit(point+Vector3(.32,.54,-.58),point,52.)

const AISLE_Z := 4.22
var tool: Node3D
var rack_pose: Transform3D
var blade_center: Vector3
var grip: Vector3
var tracking_peel := false
const FOLLOW_OFFSET := Vector3(.66,.88,-1.05)

func _process(delta: float) -> void:
	super._process(delta)
	if tracking_peel:
		var focus := tool.to_global(grip)
		camera.global_position = focus + FOLLOW_OFFSET
		camera.look_at(focus,Vector3.UP)

func voice_for(cue: String) -> AudioStream:
	if cue == "roll":
		cue = "roll_first" if int(steps[step].Portion)==1 else "roll_second"
	return ModelLibrary.voice("user://foodscene/bake_bread/sound/%s.mp3" % cue)

func pick_up_peel(peel: Node3D, blade_name: String) -> void:
	tool = peel
	rack_pose = tool.global_transform
	var blade := tool.find_child(blade_name,true,false) as MeshInstance3D
	blade_center = tool.to_local(blade.to_global(blade.get_aabb().get_center()))
	# Both peels run from the handle butt at local Y=0 toward the blade.
	grip = tool.to_local(handle_center(tool)) * .16
	var focus := tool.to_global(grip)
	await visit(focus + FOLLOW_OFFSET,focus,66.)
	tracking_peel = true
	var pickup := tool.global_position
	await slide(tool,"global_position",Vector3(pickup.x,.28,AISLE_Z),.65)
	# The original model points along local +Y. Lay its blade toward the oven.
	await slide(tool,"global_rotation",Vector3(PI/2,0,0),.48)

func move_blade(point: Vector3, seconds: float) -> void:
	await slide(tool,"global_position",point-tool.global_basis*blade_center,seconds)

func cross_aisle(target: Vector3) -> void:
	var start := tool.to_global(blade_center)
	var height := maxf(1.30,maxf(start.y,target.y))
	await move_blade(Vector3(start.x,height,AISLE_Z),.50)
	await move_blade(Vector3(target.x,height,AISLE_Z),.58)
	await move_blade(target,.50)

func rack_peel() -> void:
	await move_blade(Vector3(rack_pose.origin.x,1.30,AISLE_Z),.55)
	await slide(tool,"global_rotation",rack_pose.basis.get_euler(),.45)
	await slide(tool,"global_transform",rack_pose,.65)
	tracking_peel = false

func mouth_for(point: Vector3) -> Vector3:
	return Vector3(point.x,point.y+.035,AISLE_Z)

func view_box() -> void:
	var focus := bench.box.global_position+Vector3.UP*.13
	await visit(focus+Vector3(-.62,.65,-.66),focus,50.)

func cook(action_id: String) -> void:
	var spot := bench.to_global(Station.ROLLING_SPOT)
	match action_id:
		"flour":
			await frame_work(spot)
			bench.dust.show()
			bench.dust.scale.x = .015
			await slide(bench.dust,"scale:x",.178,.55)
		"roll":
			var i := int(steps[step].Portion)-1
			var ball := bench.rounds[i]
			await frame_work(spot)
			await slide(ball,"global_position",spot+Vector3.UP*.04,.40)
			await slide(bench.pin,"global_position",spot+Vector3(0,.097,-.058),.32)
			for stroke in 4:
				var progress := (stroke+1)/4.
				var height := lerpf(.043,.008,progress)
				var roll := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
				roll.tween_property(ball,"scale",Vector3(lerpf(.063,.134,progress),height,lerpf(.063,.083,progress)),.38)
				roll.tween_property(ball,"global_position",spot+Vector3.UP*height,.38)
				roll.tween_property(bench.pin,"global_position",spot+Vector3(0,.034+2*height,.062 if stroke%2==0 else -.062),.38)
				roll.tween_property(bench.pin,"rotation:x",PI if stroke%2==0 else 0.,.38)
				await roll.finished
			await slide(bench.pin,"position",Station.PIN_REST,.32)
			await slide(ball,"position",Vector3(-.25+i*.30,.009,.085),.32)
		"bake":
			await pick_up_peel(bench.loading_peel,"Bread paddle")
			for i in 2:
				var ball := bench.rounds[i]
				var stone_point := bench.stone.global_position+Vector3((i-.5)*.34,.009,0)
				var mouth := mouth_for(stone_point)
				await cross_aisle(ball.global_position)
				ball.reparent(tool)
				await slide(ball,"global_position",tool.to_global(blade_center)+Vector3.UP*.012,.16)
				await cross_aisle(mouth)
				await move_blade(stone_point,.72)
				ball.reparent(bench.stone)
				await move_blade(mouth,.60)
				await slide(ball,"global_position",stone_point,.20)
			await rack_peel()
			await get_tree().create_timer(1.2).timeout
			for ball in bench.rounds.slice(0,2):
				var bread := inventory.model("Materials/Bread",bench.stone,ball.position-Vector3.UP*.008)
				ball.hide()
				loaves.append(bread)
		"box":
			var height := .012
			for unit in inventory.items.values():
				if unit.kind == "Bread" and unit.holder == bench.box:
					height = maxf(height,unit.node.position.y+.026)
			await pick_up_peel(bench.unloading_peel,"Turning blade")
			for loaf in loaves:
				var mouth := mouth_for(loaf.global_position)
				await cross_aisle(mouth)
				await move_blade(loaf.global_position,.65)
				loaf.reparent(tool)
				await slide(loaf,"global_position",tool.to_global(blade_center)+Vector3.UP*.008,.16)
				await move_blade(mouth,.7)
				var landing := bench.box.to_global(Vector3.UP*height)
				# Clear the oven front before passing its left side.
				await move_blade(Vector3(landing.x,1.30,AISLE_Z),.65)
				await move_blade(landing+Vector3.UP*.12,.72)
				loaf.reparent(bench.box)
				await move_blade(landing+Vector3(0,.12,-.36),.35)
				await slide(loaf,"position",Vector3.UP*height,.36)
				inventory.register("Bread",loaf,bench.box,"جعبهٔ نان کنار تنور")
				height += .026
				await move_blade(Vector3(landing.x,1.30,AISLE_Z),.52)
			await rack_peel()
			await view_box()
