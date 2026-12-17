extends "res://Scripts/KitchenProps.gd"

static func build(node: Node3D, kind: String, title: String) -> void:
	var steel := finish(Color("#c5cad0"),.86,Vector2(1,12))
	var enamel := finish(Color("#274d50"),.18)
	match kind:
		"MixBowl":
			vessel(node,[Vector2(.001,.002),Vector2(.05,.002),Vector2(.09,.04),Vector2(.118,.105),Vector2(.115,.106),Vector2(.087,.043),Vector2(.046,.008),Vector2(.001,.008)],steel)
		"CakeTin":
			vessel(node,[Vector2(.001,.001),Vector2(.10,.001),Vector2(.101,.059),Vector2(.098,.059),Vector2(.097,.004),Vector2(.001,.004)],finish(Color("#686970"),.72))
		"CakePlate":
			platter(node,Color("#a07943"))
		"CoolingRack":
			for i in 15:
				block(node,Vector3(.003,.003,.25),Vector3((i-7)*.021,.018,0),steel)
			for z in [-.115,0,.115]:
				block(node,Vector3(.30,.012,.004),Vector3(0,.01,z),steel)
		"Scale":
			block(node,Vector3(.17,.023,.20),Vector3.UP*.012,enamel)
			ring(node,.076,.076,.030,.014,steel).position.z = -.016
			print_label(node,"0 g",Vector3(0,.025,.077),.00024)
			node.get_child(-1).rotation.x = -PI/2
		"PastryBrush":
			var wood := finish(Color("#b18051"))
			var bristle := finish(Color("#cfac76"))
			block(node,Vector3(.014,.012,.12),Vector3(0,.012,.076),wood)
			block(node,Vector3(.039,.012,.028),Vector3(0,.012,.009),steel)
			for row in 3:
				for i in 17:
					var length := .035+.003*cos(i*.7)
					block(node,Vector3(.0019,.002,length),Vector3((i-8)*.0022,.009+row*.0025,-.004-length*.5),bristle)
		"Whisk":
			var head := Node3D.new()
			node.add_child(head)
			head.position = Vector3(.105,.034,0)
			head.rotation.z = PI/2
			ring(head,.013,.012,.058,.116,enamel)
			ring(head,.011,.010,.115,.014,steel)
			for i in 5:
				var loop := TorusMesh.new()
				loop.inner_radius = .030
				loop.outer_radius = .033
				var wire := part(head,loop,Vector3.UP*.165,steel)
				wire.rotation = Vector3(PI/2,i*PI/5,0)
				wire.scale.z = 1.65
		"OvenMitts":
			var fabric := finish(Color("#9c5844"),0,Vector2(14,14))
			for side in [-1,1]:
				var palm := part(node,SphereMesh.new(),Vector3(side*.135,.017,0),fabric)
				palm.scale = Vector3(.09,.033,.195)
				var thumb := part(node,SphereMesh.new(),Vector3(side*.103,.023,-.02),fabric)
				thumb.scale = Vector3(.034,.032,.082)
		_:
			var liquid := kind in ["Water","WhiteVinegar","CakeOil"]
			var radius := .041 if liquid else .054
			var colors := {"CakeFlour":"#ddbd85","CasterSugar":"#80acaa","NaturalCocoa":"#664435","BakingSoda":"#6c86af","FineSalt":"#95a48a","Water":"#a8d7e5","WhiteVinegar":"#dad1a3","CakeOil":"#d6a33f"}
			var tint := Color(colors.get(kind,"#ded2ba"))
			var shell := finish(tint,.08)
			var neck := radius*.48 if liquid else radius
			vessel(node,[Vector2(.001,.002),Vector2(radius,.002),Vector2(radius,.152),Vector2(neck,.169),Vector2(neck-.002,.169),Vector2(radius-.003,.148),Vector2(radius-.003,.005),Vector2(.001,.005)],shell)
			var lid := ring(node,neck+.002,neck+.002,.176,.015,steel)
			lid.name = "Lid"
			ring(node,radius+.001,radius+.001,.085,.066,finish(Color("#213339")))
			var words := title.split(" ",false,1)
			print_label(node,"\n".join(words),Vector3(0,.083,radius+.003),.00034)
