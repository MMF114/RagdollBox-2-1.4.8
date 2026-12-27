









class_name TouchInput
extends RefCounted



const MODE_AUTO =  0
const MODE_ON =  1
const MODE_OFF =  2




static var active =  false


static var move =  Vector2.ZERO


static var run =  false

static var jump =  false


static var crouch =  false
static var grab =  false
static var launch =  false
static var fire =  false
static var aim =  false

static var prone_tap =  false
static var fly_down =  false
static var horn =  false
static var lights_tap =  false



static var look =  Vector2.ZERO




static func take_look() -> Vector2:
	var d =  look
	look = Vector2.ZERO
	return d





static func clear() -> void :
	move = Vector2.ZERO
	run = false
	jump = false
	crouch = false
	grab = false
	launch = false
	fire = false
	aim = false
	prone_tap = false
	fly_down = false
	horn = false
	look = Vector2.ZERO



static func wanted() -> bool:
	match GameSettings.touch_mode:
		MODE_ON:
			return true
		MODE_OFF:
			return false
	return OS.has_feature("mobile")
