extends "user://foodscene/shared/FryerMeals.gd"

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	# Lengthen the stocked links and their tray together. Reparenting preserves world scale.
	for unit in stockroom.items.values():
		if unit.kind == "BeefFrank":
			var tray: Node3D = unit.holder
			tray.scale.x = 2.1
			tray.position.x = .10
			break
	super.start(food,chef,stockroom)
	var table: Node3D = service.tables[2]
	table.get_node("TableSalt").position = Vector3(.20,.761,.32)
	table.get_node("TissueBox").position = Vector3(-.14,.761,.36)
	for setting in table.get_children():
		if setting.is_in_group("dining_place_settings"):
			setting.hide()

func voice_for(cue: String) -> AudioStream:
	# The first tool's clip names both items in this drawer.
	if cue == "FryerTongs":
		return null
	if cue == "deliver" and batch.size() > 1:
		return super.voice_for("deliver_group")
	return super.voice_for(cue)
