extends "user://foodscene/margherita/Margherita.gd"

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	for unit in stockroom.items.values():
		if unit.kind == "RoastBeef":
			fill_beef_bowl(unit.node)
	super.start(food, chef, stockroom)

func fill_beef_bowl(bowl: Node3D) -> void:
	var strips := bowl.find_children("Portion*", "Node3D", true, false)
	if strips.is_empty():
		return
	for i in range(strips.size(), 36):
		var strip := strips[i % strips.size()].duplicate() as Node3D
		strip.name = "PortionExtra%d" % i
		var angle := i * 2.39996
		var radius := .0155 * sqrt(i % 12 + .5)
		var height := .046 + floori(i / 12.0) * .009
		strip.position = Vector3(radius * cos(angle), height, radius * sin(angle))
		strip.rotation.y = angle
		bowl.add_child(strip)

func voice_for(cue: String) -> AudioStream:
	var clip := cue
	if clip == "PizzaRocker":
		clip = "TableKnife"
	elif clip == "KetchupBottle":
		clip = "PizzaSauce"
	var path := "user://foodscene/roastbeef_pizza/sound/%s.mp3" % clip
	if FileAccess.file_exists(path):
		return ModelLibrary.voice(path)
	return super.voice_for(cue)
