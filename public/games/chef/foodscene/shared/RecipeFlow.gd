extends Node3D

const COOKING_OIL := Color("f6b72d6b")

const AudioDirector = preload("res://Scripts/GameAudio.gd")
@onready var game_audio: AudioDirector = get_node("/root/GameAudio")

var frying_active := false
var frying_player: AudioStreamPlayer

signal checkpoint(index: int)
signal served

var dish_name: String

var narrator: AudioStreamPlayer

const Inventory = preload("res://Scripts/KitchenInventory.gd")
const BURNER := Vector3(22.98,.938,.71)
const PERSIAN_DIGITS := "۰۱۲۳۴۵۶۷۸۹"
# Eye offsets from the item's visual center, in storage-holder coordinates.
const PICKUP_EYE := {
	"Egg": Vector3(.02,.16,-.11), "Oil": Vector3(.025,.035,.44),
	"Salt": Vector3(.015,.05,.24), "FryingPan": Vector3(0,.15,.41),
	"Plate": Vector3(0,.16,.32), "ServingTray": Vector3(0,.22,.61),
	"Fork": Vector3(.02,.24,.11),
	"TableKnife": Vector3(.02,.25,.12), "Spatula": Vector3(.02,.35,.15),
	"Bread": Vector3(.02,.26,-.21)
}
const CENTER_HEIGHT := {"Egg": .033, "Oil": .16, "Salt": .054, "FryingPan": .032}
var materials: Dictionary
var tools: Array
var inventory: Inventory
var camera: Camera3D
var steps: Array
var completed: Array[bool] = []
var picked: Dictionary = {}
var eggs: Array[Dictionary] = []
var fried: Array[Dictionary] = []
var batch: Array[Dictionary] = []
var current: Dictionary
var count := 0
var step := 0
var carrying := false
var busy := false
var status := Button.new()
var status_marquee_clip := Control.new()
var status_marquee_label := Label.new()
var status_marquee_copy := Label.new()
var status_marquee_tween: Tween
var options_button: Control
var action := Button.new()
var details := PanelContainer.new()
var details_backdrop := ColorRect.new()
var flow := VBoxContainer.new()
var gather_button := Button.new()
var hint := Label.new()
var target_arrow := Node3D.new()
var edge_arrow := Polygon2D.new()
var arrow_material := StandardMaterial3D.new()
var pulse_time := 0.0
const REACH := 1.65
var phased_collection := false
var description: String
var service: Node3D

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	narrator = game_audio.voice
	narrator.finished.connect(_welcome_finished, CONNECT_ONE_SHOT)
	dish_name = food.Name
	narrate(voice_for("welcome"))
	camera = chef
	inventory = stockroom
	service = get_parent().get_node("PrepareKitchen").service
	phased_collection = food.get("PhasedCollection",false)
	var stops := {}
	for entry in food.Flow:
		if entry.Action != "collect":
			if phased_collection:
				stops.clear()
				steps.append(entry)
			continue
		var source := inventory.storage_for(entry.Item)
		var key: Variant = source if source != null else entry.Item
		if not stops.has(key):
			var stop: Dictionary = entry.duplicate(true)
			stop.Items = []
			stop.Prompt = ""
			stops[key] = stop
			steps.append(stop)
		var stop: Dictionary = stops[key]
		stop.Items.append(entry.Item)
		stop.Prompt += (" " if not stop.Prompt.is_empty() else "") + str(entry.Prompt)
		stop.Title = "برداشت " + item_names(stop.Items)
	for entry in food.Flow:
		if entry.Action != "collect" and not phased_collection: steps.append(entry)
	materials = food.Materials
	tools = food.Tools
	completed.resize(steps.size())
	completed.fill(false)
	var hud := CanvasLayer.new()
	add_child(hud)
	var modal_layer := CanvasLayer.new()
	modal_layer.layer = 4
	add_child(modal_layer)
	description = food.Description
	var column := VBoxContainer.new()
	var action_row := HBoxContainer.new()
	options_button = get_parent().options_button
	column.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	column.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	action_row.anchor_left = 0
	action_row.anchor_right = 1
	action_row.anchor_top = 0
	action_row.anchor_bottom = 0
	var fit := func():
		column.offset_left = options_button.offset_left
		column.offset_right = options_button.offset_right
		column.offset_top = options_button.offset_bottom + 14
		column.offset_bottom = get_viewport().get_visible_rect().size.y - 14
		status.custom_minimum_size = Vector2(
			options_button.offset_right-options_button.offset_left,
			options_button.offset_bottom-options_button.offset_top
		)
		action_row.offset_left = 14
		action_row.offset_right = options_button.offset_left - 14
		action_row.offset_top = options_button.offset_top
		action_row.offset_bottom = options_button.offset_bottom
	fit.call()
	options_button.item_rect_changed.connect(fit)
	get_viewport().size_changed.connect(fit)
	column.add_theme_constant_override("separation",12)
	status.text_direction = Control.TEXT_DIRECTION_RTL
	status.text = ""
	status.clip_contents = true
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color(.04,.12,.14,.65)
	badge.set_corner_radius_all(14)
	badge.content_margin_left = 12
	badge.content_margin_right = 12
	badge.set_border_width_all(1)
	badge.border_color = Color(1,1,1,.3)
	for state in ["normal","hover","pressed","hover_pressed"]:
		status.add_theme_stylebox_override(state,badge)
	status_marquee_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_marquee_clip.offset_left = 12
	status_marquee_clip.offset_right = -12
	status_marquee_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_marquee_clip.clip_contents = true
	status.add_child(status_marquee_clip)
	status_marquee_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	status_marquee_label.text_direction = Control.TEXT_DIRECTION_RTL
	status_marquee_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	status_marquee_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_marquee_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_marquee_label.add_theme_font_size_override("font_size",20)
	status_marquee_label.add_theme_color_override("font_color",Color("#fff1d8"))
	status_marquee_label.add_theme_constant_override("outline_size",1)
	status_marquee_label.add_theme_color_override("font_outline_color",Color("#192b2d"))
	var bold_font := FontVariation.new()
	bold_font.base_font = load("res://Assets/Fonts/Vazirmatn/Vazirmatn.ttf") as Font
	bold_font.variation_embolden = .8
	status_marquee_label.add_theme_font_override("font",bold_font)
	status_marquee_clip.add_child(status_marquee_label)
	status_marquee_copy = status_marquee_label.duplicate() as Label
	status_marquee_clip.add_child(status_marquee_copy)
	status_marquee_copy.hide()
	status_marquee_clip.resized.connect(func(): call_deferred("layout_status_marquee"))
	decorate(gather_button)
	gather_button.text_direction = Control.TEXT_DIRECTION_RTL
	gather_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gather_button.custom_minimum_size = Vector2(0,76)
	gather_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gather_button.pressed.connect(advance)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text_direction = Control.TEXT_DIRECTION_RTL
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size",28)
	hint.add_theme_constant_override("outline_size",2)
	var notice := surface(Color(.055,.15,.15,.6))
	notice.set_corner_radius_all(24)
	notice.content_margin_left = 18
	notice.content_margin_right = 18
	hint.add_theme_stylebox_override("normal",notice)
	build_target_arrow(hud)
	action.custom_minimum_size = Vector2(0,76)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action.hide()
	decorate(action)
	action.pressed.connect(interact)
	action_row.add_child(action)
	action_row.add_child(gather_button)
	action_row.add_theme_constant_override("separation",0)
	hud.add_child(action_row)
	column.add_child(status)
	column.add_child(hint)
	details_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	details_backdrop.color = Color(0,0,0,.52)
	details_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	details_backdrop.hide()
	modal_layer.add_child(details_backdrop)
	modal_layer.add_child(details)
	details.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	details.layout_direction = Control.LAYOUT_DIRECTION_RTL
	details.add_theme_stylebox_override("panel",surface(Color(.06,.12,.13,.94)))
	var scroll := ScrollContainer.new()
	details.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(flow)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var layout_details := func():
		var bounds := get_viewport().get_visible_rect().size
		var width := minf(680,bounds.x-28)
		var height := minf(620,bounds.y-28)
		details.custom_minimum_size = Vector2(width,height)
		details.offset_left = -width*.5
		details.offset_right = width*.5
		details.offset_top = -height*.5
		details.offset_bottom = height*.5
		scroll.custom_minimum_size.y = height-36
	layout_details.call()
	get_viewport().size_changed.connect(layout_details)
	status.pressed.connect(func():
		details.visible = not details.visible
		details_backdrop.visible = details.visible
	)
	details.hide()
	refresh()

func narrate(clip: AudioStream) -> void:
	game_audio.speak(clip)

func _welcome_finished() -> void:
	if step == 0 and not busy and not carrying:
		speak_step()

func interaction_point() -> Vector3:
	match steps[step].Action:
		"load_cart", "deliver_table": return serving_vessel().node.global_position
		"bring_cart", "push_cart": return service.cart.global_position + Vector3.UP*.85
	return BURNER

func build_target_arrow(hud: CanvasLayer) -> void:
	add_child(target_arrow)
	target_arrow.hide()
	arrow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_material.no_depth_test = true
	arrow_material.render_priority = 100
	for head in [true,false]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = .12 if head else .045
		mesh.bottom_radius = 0.0 if head else .045
		mesh.height = .19 if head else .20
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = arrow_material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		target_arrow.add_child(part)
		part.position.y = mesh.height*.5 + (0.0 if head else .19)
	edge_arrow.polygon = PackedVector2Array([Vector2(16,0),Vector2(-12,-11),Vector2(-7,0),Vector2(-12,11)])
	hud.add_child(edge_arrow)
	edge_arrow.hide()

func can_interact() -> bool:
	if busy or details.visible or step >= steps.size() or steps[step].Action == "collect":
		return false
	var point := interaction_point()
	return camera.global_position.distance_to(point) <= REACH and camera.is_position_in_frustum(point)

func update_frying_audio(delta: float) -> void:
	if game_audio.replaying:
		if frying_player:
			frying_player.stop()
		return
	if frying_active and not frying_player:
		# Keep the loop local to this recipe so leaving the kitchen stops it.
		var sound := preload("res://Audio/Shared/Effects/sizzle.wav").duplicate() as AudioStreamWAV
		sound.loop_end = roundi(sound.get_length() * sound.mix_rate)
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		frying_player = AudioStreamPlayer.new()
		frying_player.stream = sound
		add_child(frying_player)
	if not frying_player:
		return
	if frying_active and not frying_player.playing:
		frying_player.volume_db = -50.0
		frying_player.play()
	if frying_player.playing:
		var level := -25.0 if game_audio.voice.playing else -17.0
		frying_player.volume_db = move_toward(frying_player.volume_db, level if frying_active else -50.0, delta * 120.0)
		if not frying_active and frying_player.volume_db <= -50.0:
			frying_player.stop()

func _process(delta: float) -> void:
	update_frying_audio(delta)
	var guiding: bool = not busy and not details.visible and step < steps.size() and steps[step].Action != "collect"
	target_arrow.visible = guiding
	edge_arrow.hide()
	if not guiding:
		action.hide()
		return
	var point := interaction_point()
	var distance := camera.global_position.distance_to(point)
	var marker_scale := clampf(distance*.12,.65,8.0)
	pulse_time = fmod(pulse_time + delta,1.4)
	var pulse := (1.0 + cos(TAU*pulse_time/1.4))*.5
	var green := Color("#19b862").lerp(Color("#a4ff70"),pulse)
	arrow_material.albedo_color = green
	target_arrow.scale = Vector3.ONE*marker_scale
	target_arrow.global_position = point + Vector3.UP*(.035 + .09*pulse)*marker_scale
	var bounds := get_viewport().get_visible_rect().size
	var local := camera.to_local(point)
	var on_screen := local.z < 0 and Rect2(Vector2.ZERO,bounds).grow(-20).has_point(camera.unproject_position(point))
	if not on_screen:
		var direction := Vector2(local.x,-local.y)
		if local.z >= 0 and absf(direction.x) < .01:
			direction.x = 1.0
		direction = direction.normalized()
		var half := (bounds*.5 - Vector2(24,24)).max(Vector2.ONE)
		var radius := 1.0/maxf(absf(direction.x)/half.x,absf(direction.y)/half.y)
		edge_arrow.position = bounds*.5 + direction*radius
		edge_arrow.rotation = direction.angle()
		edge_arrow.color = green
		edge_arrow.show()
	action.disabled = distance > REACH
	action.visible = on_screen and not action.disabled
	hint.visible = not hint.text.is_empty() and not action.visible

func interact() -> void:
	if can_interact():
		advance()

func voice_for(cue: String) -> AudioStream:
	return null

func speak_step() -> void:
	var cue := "finished"
	if step < steps.size():
		var instruction: Dictionary = steps[step]
		cue = str(instruction.get("Item",instruction.Action))
		if not carrying and instruction.get("Items",[]).size() > 1:
			var keys: Array = instruction.Items.duplicate()
			keys.sort()
			var path := "user://foodscene/sharedsounds/" + "_".join(keys) + ".mp3"
			if FileAccess.file_exists(path):
				narrate(ModelLibrary.voice(path))
				return
		if carrying: cue = "deliver_eggs" if current.kind == "Egg" else "deliver"
	narrate(voice_for(cue))

func surface(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(12)
	box.set_content_margin_all(10)
	return box

func decorate(button: Button) -> void:
	const MenuIcon = preload("res://Scenes/MenuIcon.gd")
	button.icon = MenuIcon.make(MenuIcon.ACTION)
	button.add_theme_constant_override("icon_max_width",42)
	button.add_theme_constant_override("h_separation",12)
	button.layout_direction = Control.LAYOUT_DIRECTION_RTL
	button.custom_minimum_size.y = 80
	button.add_theme_font_size_override("font_size",32)
	var colors := {"normal":"#21574f","hover":"#306d5e","pressed":"#153f39","disabled":"#374b49"}
	for state in colors:
		var box := surface(Color(colors[state]))
		box.bg_color.a = .6
		box.set_corner_radius_all(20)
		box.set_border_width_all(2)
		box.border_color = Color("#d7b87d") if state != "disabled" else Color("#86918a")
		box.content_margin_left = 20
		box.content_margin_right = 20
		box.shadow_color = Color(0,0,0,.32)
		box.shadow_size = 3
		box.shadow_offset = Vector2(0,2)
		button.add_theme_stylebox_override(state,box)

func line_of_flow(value: String, color: Color) -> void:
	var line := Label.new()
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.modulate = color
	flow.add_child(line)

func item_names(kinds: Array) -> String:
	var names := PackedStringArray()
	for kind in kinds:
		names.append(Inventory.NAMES.get(kind,kind))
	return "، ".join(names)

func persian_number(value: int) -> String:
	var result := ""
	for digit in str(value):
		result += PERSIAN_DIGITS.substr(int(digit),1)
	return result

func update_status_marquee(text: String) -> void:
	status_marquee_label.text = text
	status_marquee_copy.text = text
	status_marquee_label.reset_size()
	status_marquee_copy.reset_size()
	call_deferred("layout_status_marquee")

func layout_status_marquee() -> void:
	if not is_instance_valid(status_marquee_clip):
		return
	var available_width := status_marquee_clip.size.x
	var text_width := status_marquee_label.get_minimum_size().x
	if available_width <= 0 or text_width <= 0:
		return
	if status_marquee_tween and status_marquee_tween.is_running():
		status_marquee_tween.kill()
	status_marquee_label.size = Vector2(text_width,status_marquee_clip.size.y)
	status_marquee_copy.size = status_marquee_label.size
	if text_width <= available_width:
		status_marquee_label.position = Vector2((available_width-text_width)*.5,0)
		status_marquee_copy.hide()
		return
	status_marquee_copy.show()
	var spacing := text_width + 24.0
	status_marquee_tween = create_tween().set_loops()
	status_marquee_tween.tween_method(
		Callable(self,"set_status_marquee_offset").bind(spacing),
		0.0,spacing,spacing/45.0
	).set_trans(Tween.TRANS_LINEAR)

func set_status_marquee_offset(offset: float, spacing: float) -> void:
	status_marquee_label.position = Vector2(offset,0)
	status_marquee_copy.position = Vector2(offset-spacing,0)

func reserve_stop(kinds: Array) -> void:
	batch.clear()
	for kind in kinds:
		var quantity := int(materials.get(kind,{}).get("Units",1))
		var units := inventory.take_units(kind,quantity)
		if units.size() != quantity:
			for unit in batch: unit.available = true
			batch.clear()
			return
		batch.append_array(units)
		if kind == "Egg": eggs = units
	current = batch[0]

func refresh() -> void:
	var caption := ""
	if step < steps.size() and steps[step].Action == "collect":
		var kinds: Array = steps[step].Items
		if current.is_empty(): reserve_stop(kinds)
		var title := item_names(kinds)
		caption = title + (" رو روی میز ببر" if carrying else " رو بردار")
		if current.is_empty(): caption = title + " در دسترس نیست"
	elif step < steps.size():
		caption = steps[step].Title
	action.text = caption
	action.hide()
	gather_button.disabled = current.is_empty()
	gather_button.visible = step < steps.size() and steps[step].Action == "collect" and not gather_button.disabled
	gather_button.text = caption
	hint.hide()
	action.disabled = false
	var status_title := "سرو شد"
	var progress_step := steps.size()
	var gathering := false
	if step < steps.size():
		gathering = steps[step].Action == "collect"
		status_title = str(steps[step].Title)
		progress_step = step+1
	update_status_marquee("%s  •  %s  •  %s از %s" % [
		dish_name,status_title,persian_number(progress_step),persian_number(steps.size())
	])
	if step < steps.size():
		hint.text = caption if gathering and current.is_empty() else ""
		hint.visible = not hint.text.is_empty()
	else:
		hint.text = "نوش جان!"
		hint.show()
	for child in flow.get_children():
		flow.remove_child(child)
		child.queue_free()
	line_of_flow(description,Color.WHITE)
	if phased_collection:
		for i in steps.size():
			add_step_card(i)
		return
	for phase in [true,false]:
		line_of_flow("۱   گردآوری مواد و وسایل" if phase else "۲   پخت و سرو",Color("#ffd090"))
		for i in steps.size():
			if (steps[i].Action == "collect") != phase: continue
			add_step_card(i)

func add_step_card(index: int) -> void:
	var active := index == step
	var card := PanelContainer.new()
	var background := surface(Color("#20544e") if active else Color("#1a3033"))
	if active:
		background.border_width_right = 4
		background.border_color = Color("#80e9bc")
	card.add_theme_stylebox_override("panel",background)
	flow.add_child(card)
	var row := HBoxContainer.new()
	card.add_child(row)
	row.add_theme_constant_override("separation",14)
	var badge := Label.new()
	badge.text = "✓" if completed[index] else str(index+1)
	badge.custom_minimum_size.x = 32
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.modulate = Color("#8be5c2") if active or completed[index] else Color("#abc0bf")
	row.add_child(badge)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(content)
	var title := Label.new()
	title.text = str(steps[index].Title)
	title.add_theme_font_size_override("font_size",19)
	content.add_child(title)
	if active:
		var instruction := Label.new()
		instruction.text = "مرحلهٔ فعلی  •  " + str(steps[index].get("Prompt",""))
		instruction.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		instruction.modulate = Color("#c1f2df")
		content.add_child(instruction)

func _input(event: InputEvent) -> void:
	if details.visible and (event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.pressed and not details.get_global_rect().has_point(event.position) and not status.get_global_rect().has_point(event.position):
			details.hide()
			details_backdrop.hide()
			get_viewport().set_input_as_handled()

func pour_ingredient(kind: String, mouth: Vector3, landing: Vector3, seconds: float, ingredient_color := Color.TRANSPARENT) -> void:
	var paste := kind in ["TomatoPaste","KetchupBottle"]
	var grain := SphereMesh.new()
	grain.radius = .008 if paste else .0021
	grain.height = grain.radius * (3.4 if paste else 1.65)
	grain.radial_segments = 8
	grain.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ingredient_color if ingredient_color.a > 0 else Color("#ad3822" if paste else Inventory.SPICES[kind])
	if kind == "Oil":
		mat.albedo_color = COOKING_OIL
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = .36 if paste else .85
	grain.material = mat
	var stream := MultiMesh.new()
	stream.transform_format = MultiMesh.TRANSFORM_3D
	stream.mesh = grain
	stream.instance_count = 32 if paste else 56
	var effect := MultiMeshInstance3D.new()
	effect.multimesh = stream
	add_child(effect)
	effect.global_position = mouth
	var fall := effect.to_local(landing)
	var animate := func(time: float):
		for i in stream.instance_count:
			var age := (time - .65*i/(stream.instance_count-1))/.35
			var t := clampf(age,0.,1.)
			var angle := i*2.39996
			var spread := (.006 if paste else .039)*sqrt(fmod(i*.618,1.0))
			var offset := Vector3(cos(angle),0,sin(angle))*spread
			var pos := (fall+offset)*t
			pos.y = fall.y*t*t
			var scale_factor := 1.0 if age >= 0 and age < 1 else .0001
			stream.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),pos))
	animate.call(0.)
	var pour := create_tween()
	pour.tween_method(animate,0.,1.,seconds)
	await pour.finished
	effect.queue_free()

func slide(node: Node3D, property: String, value: Variant, seconds: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(node,property,value,seconds)
	await tween.finished

func visit(eye: Vector3, focus: Vector3, fov := 75.0) -> void:
	var target := Transform3D(Basis.IDENTITY,eye).looking_at(focus,Vector3.UP)
	var duration := clampf(camera.global_position.distance_to(eye)/6,.4,2.8)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(camera,"global_transform",target,duration)
	tween.tween_property(camera,"fov",fov,duration)
	await tween.finished

func advance() -> void:
	if busy or step == steps.size():
		return
	if current.is_empty() and steps[step].Action == "collect":
		refresh()
		return
	if narrator.finished.is_connected(_welcome_finished):
		narrator.finished.disconnect(_welcome_finished)
	narrator.stop()
	busy = true
	gather_button.disabled = true
	action.disabled = true
	gather_button.hide()
	action.hide()
	hint.hide()
	if current.is_empty():
		await cook(steps[step].Action)
		completed[step] = true
		step += 1
	elif carrying:
		await deliver()
		current = {}
		count += 1 if steps[step].Items == ["Egg"] else batch.size()
		batch.clear()
		completed[step] = true
		step += 1
		carrying = false
	else:
		await collect()
		carrying = true
	if not carrying:
		checkpoint.emit(step)
	if step == steps.size():
		served.emit()
	if step < steps.size() and steps[step].Action != "collect":
		var focus := interaction_point() + Vector3.UP*.10
		var direction := camera.global_position.direction_to(focus)
		if direction.cross(Vector3.UP).length_squared() > .00001:
			var turn := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			var facing := Basis.looking_at(direction).get_rotation_quaternion()
			turn.tween_property(camera,"quaternion",facing,.55)
			await turn.finished
	busy = false
	refresh()
	speak_step()

func announce_open(cue: String) -> void:
	game_audio.say(cue)

func collection_aisle() -> float:
	return 4.8 if current.kind == "Bread" else -4.8

func collect() -> void:
	var prop: Node3D = current.node
	var focus := prop.global_position
	var south: bool = current.kind == "Bread"
	await visit(Vector3(camera.position.x,1.58,collection_aisle()),focus)
	var front := Vector3.BACK
	if current.opener:
		front = current.opener.get_parent_node_3d().global_basis.z.normalized()
	elif south:
		front = Vector3.FORWARD
	var wall_cabinet := current.opener != null and str(current.opener.name).begins_with("Wallcabinet")
	var approach := focus + front * 1.15
	approach.y = focus.y+.09 if wall_cabinet else 1.48
	var bread_cabinet: bool = current.opener != null and current.opener.name == &"BreadCabinetDoor"
	if bread_cabinet:
		var cabinet: Node3D = current.holder
		var center := cabinet.to_global(Vector3(0,1.05,.12))
		await visit(cabinet.to_global(Vector3(.35,1.26,2.1)),center,57.)
	else:
		await visit(approach,focus)
	var opener: Node3D = current.opener
	var property := "position:z" if current.drawer else "rotation:y"
	var rest := 0.0
	if opener:
		game_audio.effect("drawer" if current.drawer else "open")
		announce_open("drawer_open" if current.drawer else "open")
		rest = opener.get_indexed(property)
		if current.has("second_door"):
			await slide(current.second_door,"rotation:y",1.48,.25)
		await slide(opener,property,rest + (.43 if current.drawer else (1.48 if str(opener.name).ends_with("Right") else -1.48)),.4)
	var center_height: float = CENTER_HEIGHT.get(current.kind,.015)
	focus = prop.global_position + Vector3.UP * center_height
	var offset: Vector3 = PICKUP_EYE.get(current.kind,Vector3(.02,.16,.40))
	if current.kind == "Egg":
		focus = current.holder.to_global(Vector3(0,.047,0))
		offset *= 2.6
	elif current.kind in ["Oil","Salt"]:
		var shelf: Node3D = current.holder
		var shelf_center := shelf.global_position + Vector3.UP*center_height
		await visit(shelf_center + front*.82 + Vector3.UP*.11,shelf_center,49.)
		await get_tree().create_timer(.65).timeout
	if current.drawer and current.kind == "PizzaRocker":
		offset = Vector3(0,.61,.32)
		await visit(focus + front * offset.z + Vector3.UP * offset.y, focus, 51.)
	elif current.drawer and current.kind == "Teaspoon":
		offset = Vector3(0,.52,.45)
		await visit(focus+front*.45+Vector3.UP*.52,focus,57.)
	elif current.kind in ["Saffron","LemonJuice"]:
		focus = prop.to_global(Vector3(0,.055,.047))
		await visit(focus+front*.39+Vector3.UP*.025,focus,47.)
	elif bread_cabinet:
		offset = Vector3(.14,.08,.75)
		await visit(focus + current.holder.global_basis.orthonormalized() * offset,focus,50.)
	elif wall_cabinet:
		await visit(focus+front*.86+Vector3.UP*.06,focus,54.)
	else:
		await visit(focus + current.holder.global_basis.orthonormalized() * offset,focus,48.)
	await get_tree().create_timer(.75).timeout
	var hold_distance := maxf(.22,offset.length())
	var spread := .075 if steps[step].Items.size() == 1 else .27
	for i in batch.size():
		var unit := batch[i]
		var point: Vector3 = unit.node.global_position
		if i > 0 and unit.kind != "Egg":
			await visit(point + front*(.86 if wall_cabinet else .48) + Vector3.UP*(.06 if wall_cabinet else .23),point,57.)
		await present_pickup(unit)
		inventory.move(unit,camera,"دست آشپز")
		if i == 0 and unit.kind in ["Egg","Bread"]:
			inventory.label(unit.node,"تخم مرغ" if unit.kind == "Egg" else Inventory.NAMES.Bread,.085)
		var x := (i-(batch.size()-1)*.5)*spread
		await slide(unit.node,"position",Vector3(x,-.09,-maxf(hold_distance,batch.size()*spread)),.32)
	game_audio.effect("place")
	await visit(approach,focus,58.)
	if opener:
		game_audio.effect("drawer" if current.drawer else "close")
		await slide(opener,property,rest,.3)
		if current.has("second_door"):
			await slide(current.second_door,"rotation:y",0.,.25)
		if narrator.playing:
			await narrator.finished

func present_pickup(_unit: Dictionary) -> void:
	pass

func staging_slot(slot: int) -> Vector3:
	return Vector3(20.40-floori(slot/10.0)*.62,.905,-2.3+(slot%10)*.49)

func staging_approach() -> Vector3:
	return Vector3(21.75,1.58,4.8 if current.kind == "Bread" else -4.8)

func deliver() -> void:
	var target := staging_slot(count)
	await visit(staging_approach(),target)
	await visit(target + Vector3(.44,.38,.13),target + Vector3.UP*.06,55.)
	var group := batch
	var placement := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in group.size():
		var unit: Dictionary = group[i]
		inventory.move(unit,self,"میز کار")
		var slot := count+i
		unit.desk = staging_slot(slot)
		if current.kind == "Egg": unit.desk = target + Vector3(0,0,i*.08)
		if not picked.has(unit.kind): picked[unit.kind] = unit
		placement.tween_property(unit.node,"global_position",unit.desk,.45)
		placement.tween_property(unit.node,"rotation",Vector3.ZERO,.45)
	await placement.finished
	game_audio.effect("place")
	picked[current.kind] = current

func transfer(entry: Dictionary, target: Vector3, location: String, holder: Node3D = self) -> void:
	var prop: Node3D = entry.node
	# Translate the camera and prop by the same displacement on every leg.
	# This preserves their framing all the way between the table and burner.
	var center := Vector3.UP * float(CENTER_HEIGHT.get(entry.kind,.035))
	var eye_offset := Vector3(-.21,.48,.35)
	if entry.kind in ["ServingTray","Plate","Platter"]:
		eye_offset *= 1.18
	await visit(prop.global_position + center + eye_offset,prop.global_position + center,53.)
	for waypoint in [prop.global_position + Vector3.UP*.17, target + Vector3.UP*.17, target]:
		var duration := clampf(prop.global_position.distance_to(waypoint)/1.8,.22,2.2)
		var motion := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		motion.tween_property(prop,"global_position",waypoint,duration)
		motion.tween_property(camera,"global_position",waypoint + center + eye_offset,duration)
		await motion.finished
	inventory.move(entry,holder,location)
	game_audio.effect("metal" if entry.kind in ["Spatula","FryingPan"] else "place")

func serving_vessel() -> Dictionary:
	return picked.get("Platter",picked.get("Plate",{}))

func cook(action: String) -> void:
	await serve_course(action)

func serve_course(action: String) -> void:
	var tray: Node3D = serving_vessel().node
	match action:
		"bring_cart":
			await service.drive(Vector3(15,0,4.5),camera)
			await service.drive(Vector3(21.72,0,4.5),camera)
			await service.drive(Vector3(21.72,0,tray.global_position.z),camera)
		"load_cart":
			var cart: Node3D = service.cart
			await transfer(serving_vessel(),cart.to_global(Vector3(0,.841,0)),"طبقهٔ بالای چرخ",cart)
			await slide(tray,"rotation:y",0.,.35)
		"push_cart":
			await service.drive(Vector3(21.72,0,4.5),camera)
			await service.drive(Vector3(16,0,4.5),camera)
			await service.drive(Vector3(11,0,0),camera)
			await service.drive(service.doorway + Vector3(1.7,0,0),camera)
			while service.aperture < .99:
				await get_tree().process_frame
			await service.drive(service.doorway - Vector3(2.4,0,0),camera)
			var table: Node3D = service.tables[int(steps[step].TableSeats)]
			var parking_distance := float(table.get_meta("radius"))+.80
			var parking := table.global_position + Vector3(parking_distance,0,0)
			# Stay between the two rows until aligned with the clear side of the table.
			await service.drive(Vector3(parking.x,parking.y,service.doorway.z),camera)
			await service.drive(parking,camera)
		"deliver_table":
			var table: Node3D = service.tables[int(steps[step].TableSeats)]
			await transfer(serving_vessel(),table.to_global(Vector3(0,.761,0)),"میز مهمان",table)
			await visit(table.global_position + Vector3(.80,1.40,.65),tray.global_position,55.)
