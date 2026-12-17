extends Node3D

const Props := preload("res://Scripts/KitchenProps.gd")
const ROLLING_SPOT := Vector3(0,0,-.10)
const PIN_REST := Vector3(.38,.04,-.16)

var stone: Node3D
var box: Node3D
var pin := Node3D.new()
var loading_peel: Node3D
var unloading_peel: Node3D
var dust: MeshInstance3D
var rounds: Array[Node3D] = []

func oval(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.
	mesh.height = 2.
	var shape := Props.part(parent,mesh,at,material)
	shape.scale = size
	return shape

func setup(oven: Node3D, bread_box: Node3D) -> void:
	stone = oven.find_child("BakingStoneSocket",true,false)
	box = bread_box
	var flour := Props.finish(Color("#fffae8"),0,Vector2(3,3))
	var dough := Props.finish(Color("#ecd4a0"),0,Vector2(2,2))
	var wood := Props.finish(Color("#c99a61"),.03,Vector2(2,12))
	oval(self,Vector3(-.57,.065,.17),Vector3(.218,.094,.142),dough)
	oval(self,Vector3(-.67,.094,.14),Vector3(.11,.074,.095),dough)
	for i in 4:
		var radius := .062+.003*(i%2)
		var ball := oval(self,Vector3(-.74+i*.153,.039,-.14),Vector3(radius,.043,radius),dough)
		rounds.append(ball)
	var bowl := Node3D.new()
	add_child(bowl)
	bowl.position = Vector3(.07,0,.24)
	Props.ring(bowl,.068,.106,.045,.09,Props.finish(Color("#517875"),.18))
	oval(bowl,Vector3.UP*.09,Vector3(.102,.034,.102),flour)
	dust = oval(self,ROLLING_SPOT+Vector3.UP*.001,Vector3(.178,.0015,.118),flour)
	dust.hide()
	add_child(pin)
	pin.position = PIN_REST
	var barrel := Props.ring(pin,.034,.034,0,.224,wood)
	barrel.rotation.z = PI/2
	for side in [-1,1]:
		var grip := Props.ring(pin,.014,.014,0,.071,wood)
		grip.rotation.z = PI/2
		grip.position.x = side*.145
