class_name PadEvent
extends InputEventKey

var ids =  PackedStringArray()


static func make(list: PackedStringArray, on: bool) -> PadEvent:
	var e =  PadEvent.new()
	e.device = Gamepad.DEVICE
	e.ids = list
	e.pressed = on
	return e


static func key(code: Key, on: bool, letter =  0) -> PadEvent:
	var e =  PadEvent.new()
	e.keycode = code
	e.unicode = letter
	e.pressed = on
	return e
