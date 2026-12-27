



class_name ShootingTarget
extends StaticBody3D

const FACE_SHADER =  preload("res://resources/world/target_face.gdshader")

const BOARD =  Vector3(0.64, 0.64, 0.03)

const BOARD_Y =  1.35
const POST =  Vector3(0.05, 1.55, 0.05)
const POST_X =  0.22
const FOOT =  Vector3(0.08, 0.05, 0.5)
const SHEET =  0.6
const WOOD =  Color(0.55, 0.42, 0.27)


func _ready() -> void :
	set_meta("surface", "wood")
	var wood =  StandardMaterial3D.new()
	wood.albedo_color = WOOD
	wood.roughness = 0.9

	_box(BOARD, Vector3(0.0, BOARD_Y, 0.0), wood)
	WorldBuilder.add_particle_collider(self, BOARD).position = Vector3(0.0, BOARD_Y, 0.0)
	var back_z =  - (BOARD.z + POST.z) * 0.5
	for side in [-1.0, 1.0]:
		_box(POST, Vector3(side * POST_X, POST.y * 0.5, back_z), wood)
		_box(FOOT, Vector3(side * POST_X, FOOT.y * 0.5, back_z), wood)

	var face =  MeshInstance3D.new()
	face.name = "Face"
	var quad =  QuadMesh.new()
	quad.size = Vector2(SHEET, SHEET)
	var mat =  ShaderMaterial.new()
	mat.shader = FACE_SHADER
	quad.material = mat
	face.mesh = quad

	face.position = Vector3(0.0, BOARD_Y, BOARD.z * 0.5 + 0.002)
	add_child(face)


func _box(size: Vector3, pos: Vector3, mat: Material) -> void :
	var shape =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	add_child(shape)
	var mesh =  BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var mi =  MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	add_child(mi)
