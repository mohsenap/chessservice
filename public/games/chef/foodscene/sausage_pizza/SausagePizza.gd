extends "user://foodscene/margherita/Margherita.gd"

func deliver() -> void:
	await super.deliver()
	if current.kind != "Sausage":
		return
	var first: Node3D = current.node
	var second: Node3D = batch[1].node
	await slide(second, "global_position", first.to_global(Vector3(0, 0, .044)), .3)
	for tag in second.find_children("*", "Label3D", true, false):
		tag.hide()
	# Keep both links in one coordinate system for cutting and scattering.
	for piece in second.find_children("Portion*", "Node3D", true, false):
		piece.name = "PortionSecond_" + str(piece.name)
		piece.reparent(first)

func voice_for(cue: String) -> AudioStream:
	var clip := cue
	if clip == "PizzaRocker":
		clip = "TableKnife"
	elif clip == "KetchupBottle":
		clip = "PizzaSauce"
	var path := "user://foodscene/sausage_pizza/sound/%s.mp3" % clip
	if FileAccess.file_exists(path):
		return ModelLibrary.voice(path)
	return super.voice_for(cue)
