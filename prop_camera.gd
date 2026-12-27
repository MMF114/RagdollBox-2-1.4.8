class_name PropCamera
extends MapProp

const KIND =  "camera"
const LENS =  ["material_5", "material_6", "material_7"]
const AHEAD =  0.015


func use_icon() -> String:
	return "view"


func use(by: Node) -> void :
	var p =  by as Player
	if p == null:
		return
	if p.role == Player.Role.REMOTE:
		NetItems.view_to(p.peer, self)
	elif p.role == Player.Role.LOCAL:
		CameraView.enter(p, self)


static func eye() -> Transform3D:
	var box =  MapProp.part_box(KIND, LENS)
	var c =  box.get_center()
	return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(box.position.x - AHEAD, c.y, c.z))
