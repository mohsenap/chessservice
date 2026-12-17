extends "user://foodscene/chocolate_cake/PastryProps.gd"

static func oval(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	var shape := part(parent,mesh,at,mat)
	shape.scale = size
	return shape

static func build(node: Node3D, kind: String, title: String) -> void:
	var steel := finish(Color("#bfd0d0"),.8)
	match kind:
		"Chicken":
			var skin := finish(Color("#f4e9dc"),0,Vector2(4,4))
			oval(node,Vector3(0,.067,0),Vector3(.158,.126,.202),skin)
			for side in [-1,1]:
				var thigh := oval(node,Vector3(side*.069,.049,.048),Vector3(.077,.078,.115),skin)
				thigh.rotation.y = side*.32
				var drum := oval(node,Vector3(side*.080,.046,.104),Vector3(.046,.044,.095),skin)
				drum.rotation.y = -side*.29
				oval(node,Vector3(side*.078,.066,-.047),Vector3(.036,.054,.088),skin)
		"Tomatoes":
			var red := finish(Color("#c94732"))
			for i in 4:
				var fruit := Node3D.new()
				node.add_child(fruit)
				fruit.position = Vector3((i%2-.5)*.047,.024,(floori(i/2.)-.5)*.047)
				oval(fruit,Vector3.ZERO,Vector3(.047,.046,.047),red)
				for k in 5:
					var leaf := oval(fruit,Vector3.UP*.021,Vector3(.005,.003,.022),finish(Color("#526537")))
					leaf.rotation.y = TAU*k/5
		"RiceBag":
			rice_sack(node)
		"MarinadeBowl":
			vessel(node,[Vector2(.001,.004),Vector2(.070,.004),Vector2(.102,.026),Vector2(.122,.091),Vector2(.123,.107),Vector2(.118,.107),Vector2(.116,.091),Vector2(.097,.03),Vector2(.066,.011),Vector2(.001,.011)],steel)
			for side in [-1,1]:
				var grip := TorusMesh.new()
				grip.inner_radius = .023
				grip.outer_radius = .029
				part(node,grip,Vector3(side*.119,.085,0),steel).scale.x = .62
		"RiceCup":
			vessel(node,[Vector2(.001,.002),Vector2(.032,.002),Vector2(.039,.072),Vector2(.036,.072),Vector2(.030,.005),Vector2(.001,.005)],steel)
		"Yogurt","Saffron","LemonJuice":
			var bottle := kind == "LemonJuice"
			var radius := .048 if kind == "Yogurt" else .059
			var height := .14 if bottle else .070
			var tint := Color("#d9c35d") if bottle else (Color("#b75b30") if kind == "Saffron" else Color("#edeee3"))
			ring(node,radius*.90,radius,height*.5,height,finish(tint))
			ring(node,radius,radius*(.42 if bottle else 1.),height+.009,.018,finish(tint))
			ring(node,radius*(.46 if bottle else 1.04),radius*(.46 if bottle else 1.04),height+.022,.011,steel).name = "Cap"
			var face := Vector3(0,height*.55,radius+.002)
			var tag := print_label(node,title,face,.00049 if kind == "Yogurt" else .00058)
			tag.modulate = Color.WHITE if kind == "Saffron" else Color("#182b37")
			tag.outline_modulate = Color("#482812") if kind == "Saffron" else Color("#fff2db")

static func rice_colander(node: Node3D) -> void:
	var steel := finish(Color("#c6d1d1"),.74)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
void fragment() {
	vec2 cell = vec2(UV.x * 136.0, UV.y * 28.0);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	if (length(fract(cell)-vec2(0.5)) < 0.27) { discard; }
	ALBEDO = vec3(0.63,0.69,0.69);
	METALLIC = 0.74;
	ROUGHNESS = 0.33;
}
"""
	var perforated := ShaderMaterial.new()
	perforated.shader = shader
	vessel(node,[Vector2(.001,.014),Vector2(.070,.014),Vector2(.103,.030),Vector2(.143,.069),Vector2(.161,.112)],perforated)
	var rim := TorusMesh.new()
	rim.inner_radius = .157
	rim.outer_radius = .163
	part(node,rim,Vector3.UP*.112,steel)
	ring(node,.066,.061,.007,.012,steel)
	for side in [-1,1]:
		var handle := TorusMesh.new()
		handle.inner_radius = .027
		handle.outer_radius = .032
		part(node,handle,Vector3(side*.162,.104,0),steel).scale.z = 1.25

static func rice_sack(node: Node3D) -> void:
	var canvas := finish(Color("#c5a67c"),0,Vector2(12,18))
	canvas.roughness = .98
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var weave := Image.create_empty(16,16,false,Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var warp := (x%4 < 2) == (y%8 < 4)
			var tone := .89 if warp else .65
			weave.set_pixel(x,y,Color(tone,tone*.96,tone*.86))
	canvas.albedo_texture = ImageTexture.create_from_image(weave)
	canvas.uv1_scale = Vector3(15,9,1)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	cloth.set_material(canvas)
	var sections := [Vector2(.004,.064),Vector2(.025,.079),Vector2(.078,.087),Vector2(.127,.081),Vector2(.150,.061),Vector2(.170,.063),Vector2(.162,.068)]
	for row in sections.size()-1:
		for i in 64:
			for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var profile: Vector2 = sections[row+corner.y]
				var u := (i+int(corner.x))/64.
				var a := u*TAU
				var r := profile.y*(1.+.035*cos(7*a+row*.16)+.021*sin(11*a))
				var lip := .003*cos(5*a) if row+corner.y >= 4 else 0.
				cloth.set_uv(Vector2(u,profile.x/.17))
				cloth.add_vertex(Vector3(r*cos(a),profile.x+lip,r*.72*sin(a)))
	cloth.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = cloth.commit()
	node.add_child(body)
	var contents := ring(node,.059,.059,.148,.004,finish(Color("#e8ddbd")))
	contents.scale.z = .72
	for i in 11:
		block(node,Vector3(.002,.006,.003),Vector3(.077,.024+.009*i,.009),canvas)
	print_label(node,"برنج",Vector3(0,.086,.065),.00034)

static func onion_crescents(board: Node3D) -> Node3D:
	var pile := Node3D.new()
	board.add_child(pile)
	pile.position.y = .022
	var flesh := finish(Color("#f4efe0"))
	for i in 12:
		var strip := SurfaceTool.new()
		strip.begin(Mesh.PRIMITIVE_TRIANGLES)
		strip.set_material(flesh)
		for j in 18:
			for k in 6:
				for corner in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
					var t := (j+int(corner.x))/18.
					var angle := lerpf(-1.39,1.39,t)
					var phi := TAU*(k+int(corner.y))/6.
					var thickness := .0034*(.15+.85*sin(PI*t))
					var radius := .024+.003*(i%4)+thickness*cos(phi)
					var normal := Vector3(cos(angle)*cos(phi),sin(phi),sin(angle)*cos(phi))
					strip.set_normal(normal)
					strip.add_vertex(Vector3(radius*cos(angle),thickness*sin(phi),radius*sin(angle)))
		var slice := MeshInstance3D.new()
		slice.mesh = strip.commit()
		pile.add_child(slice)
		slice.position = Vector3((i%3-1)*.025,.004+floori(i/3.)*.004,(i%4-1.5)*.014)
		slice.rotation.y = i*1.17
	return pile
