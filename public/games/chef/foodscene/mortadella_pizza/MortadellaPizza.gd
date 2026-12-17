extends "user://foodscene/margherita/Margherita.gd"

func voice_for(cue: String) -> AudioStream:
	if cue == "finished":
		var path := "user://foodscene/mortadella_pizza/sound/finished.mp3"
		if FileAccess.file_exists(path):
			return ModelLibrary.voice(path)
	return super.voice_for(cue)
