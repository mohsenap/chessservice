extends "user://foodscene/joojeh_kabab/KababProps.gd"

static func baguette(parent: Node3D) -> Node3D:
	var bun := group(parent,Vector3.ZERO)
	var crust := finish(Color("#db9c53"),0,Vector2(7,3))
	for side in [-1,1]:
		var half := oval(bun,Vector3(0,.025,side*.022),Vector3(.205,.050,.054),crust)
		half.rotation.x = side*.22
		oval(bun,Vector3(0,.036,side*.016),Vector3(.192,.030,.037),finish(Color("#f6db9d")))
	for i in 18:
		oval(bun,Vector3((i%9-4)*.018,.048,(1 if i<9 else -1)*.025),Vector3(.004,.002,.003),finish(Color("#f9e3b2")))
	return bun

static func pickle_jar(shelf: Node3D) -> Node3D:
	var jar := group(shelf,Vector3(.28,.013,.12))
	var glass := finish(Color(.82,.96,.93,.20))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .12
	vessel(jar,[Vector2(.001,.002),Vector2(.055,.002),Vector2(.062,.014),Vector2(.062,.123),Vector2(.055,.135),Vector2(.054,.153),Vector2(.051,.153),Vector2(.052,.135),Vector2(.059,.121),Vector2(.059,.014),Vector2(.001,.008)],glass)
	var brine := finish(Color(.65,.76,.30,.23))
	brine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	brine.render_priority = -1
	brine.roughness = .16
	ring(jar,.057,.058,.068,.117,brine)
	var cap := ring(jar,.057,.057,.155,.014,finish(Color("#596539"),.6))
	cap.name = "Lid"
	var skin := finish(Color("#748442"),0,Vector2(7,4))
	var bumps := finish(Color("#586e34"))
	for i in 6:
		var angle := i*TAU/5.
		var at := Vector3(.034*cos(angle),.070,.034*sin(angle)) if i<5 else Vector3(0,.075,0)
		var pickle := group(jar,at)
		pickle.name = "Pickle%d" % i
		pickle.rotation.z = PI/2+.065*sin(angle)
		oval(pickle,Vector3.ZERO,Vector3(.111,.023,.025),skin)
		for j in 17:
			var t := (j-8)/9.
			var r := sqrt(1.-t*t)
			oval(pickle,Vector3(.053*t,.011*r*cos(j*2.4),.012*r*sin(j*2.4)),Vector3(.004,.003,.003),bumps)
	return jar

static func frank(parent: Node3D) -> Node3D:
	var root := group(parent,Vector3.ZERO)
	var body := group(root,Vector3.UP*.018)
	var skin := finish(Color("#b9674e"))
	skin.roughness = .32
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(skin)
	for row in 32:
		for side in 20:
			for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				var t := (row+corner.x)/32.
				var angle := TAU*(side+corner.y)/20.
				var x := (t-.5)*.178
				var cap := clampf((absf(x)-.071)/.018,0,1)
				var radius := .017*sqrt(1.-cap*cap)
				var bow := .012*(1.-pow(2.*t-1.,2))
				surface.set_uv(Vector2(t,(side+corner.y)/20.))
				surface.set_normal(Vector3(signf(x)*cap,cos(angle)*sqrt(1.-cap*cap),sin(angle)*sqrt(1.-cap*cap)).normalized())
				surface.add_vertex(Vector3(x,radius*cos(angle),bow+radius*sin(angle)))
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	body.add_child(mesh)
	for end in [-1,1]:
		oval(body,Vector3(end*.090,0,0),Vector3(.006,.007,.007),finish(Color("#97563d")))
	return root

static func meat_tray(shelf: Node3D, at: Vector3) -> Node3D:
	var tray := group(shelf,at)
	var steel := finish(Color("#c5d0cf"),.67)
	block(tray,Vector3(.218,.006,.160),Vector3.UP*.003,steel)
	for side in [-1,1]:
		block(tray,Vector3(.218,.013,.005),Vector3(0,.009,side*.078),steel)
		block(tray,Vector3(.005,.013,.160),Vector3(side*.107,.009,0),steel)
	return tray

static func skimmer(parent: Node3D) -> Node3D:
	var tool := group(parent,Vector3.ZERO)
	var steel := finish(Color("#d1d8da"),.75)
	var perforations := Shader.new()
	perforations.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec2 sheet;
void vertex() { sheet = VERTEX.xz; }
void fragment() {
	if (length(sheet) < 0.071 && length(fract(sheet / 0.012 + 0.5) - 0.5) < 0.30) discard;
	ALBEDO = vec3(0.75,0.81,0.83);
	METALLIC = 0.75;
	ROUGHNESS = 0.27;
}
"""
	var metal := ShaderMaterial.new()
	metal.shader = perforations
	vessel(tool,[Vector2(.0001,.004),Vector2(.044,.005),Vector2(.066,.010),Vector2(.080,.019)],metal)
	block(tool,Vector3(.014,.007,.19),Vector3(0,.019,-.16),steel)
	block(tool,Vector3(.022,.014,.078),Vector3(0,.019,-.258),finish(Color("#35464a")))
	return tool

static func tongs(parent: Node3D) -> Node3D:
	var tool := group(parent,Vector3.ZERO)
	var steel := finish(Color("#cbd3d5"),.76)
	var grip := finish(Color("#394949"))
	for side in [-1,1]:
		var jaw := group(tool,Vector3(-.18,0,0))
		jaw.name = "JawLeft" if side < 0 else "JawRight"
		jaw.rotation.y = -side*.20
		block(jaw,Vector3(.17,.010,.006),Vector3(.085,0,0),steel)
		block(jaw,Vector3(.064,.015,.012),Vector3(.056,0,0),grip)
		oval(jaw,Vector3(.18,0,0),Vector3(.044,.019,.012),steel)
	var hinge := ring(tool,.010,.010,0,.014,steel)
	hinge.position.x = -.18
	return tool

static func sausage_casing(link: Node3D) -> void:
	var skin := finish(Color("#bd7659"),0,Vector2(4,2))
	skin.roughness = .36
	var casing := CylinderMesh.new()
	casing.height = .011
	casing.top_radius = .0183
	casing.bottom_radius = .0183
	casing.cap_top = false
	casing.cap_bottom = false
	for slice: Node3D in link.find_children("Portion*","Node3D",true,false):
		var x := slice.position.x
		slice.position.z += .007*(1.-pow(x/.061,2))
		part(slice,casing,Vector3.ZERO,skin).rotation.z = PI/2
		if absf(x) > .058:
			oval(slice,Vector3(signf(x)*.005,0,0),Vector3(.017,.036,.036),skin)
			oval(slice,Vector3(signf(x)*.014,0,0),Vector3(.006,.007,.007),skin)

static func drum(parent: Node3D, at: Vector3) -> Node3D:
	var meat := group(parent,at)
	oval(meat,Vector3(.039,.017,0),Vector3(.079,.025,.025),finish(Color("#eacba4")))
	oval(meat,Vector3(0,.027,0),Vector3(.094,.057,.066),finish(Color("#e0a195")))
	return meat

static func coat(meat: Node3D) -> void:
	var crumb := finish(Color("#e2ca9c"),0,Vector2(7,7))
	meat.get_child(1).material_override = crumb
	for i in 58:
		var y := 1.-2.*(i+.5)/58.
		var r := sqrt(1.-y*y)
		var flake := oval(meat,Vector3(.046*r*cos(i*2.4),.027+.027*y,.032*r*sin(i*2.4)),Vector3(.011,.008,.013),crumb)
		flake.rotation.z = i*1.6

static func brown(meat: Node3D) -> void:
	var gold := finish(Color("#c17c37"),0,Vector2(8,8))
	var toast := finish(Color("#a96226"),0,Vector2(8,8))
	for i in range(1,meat.get_child_count()):
		meat.get_child(i).material_override = toast if i%5==0 else gold
