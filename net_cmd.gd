class_name NetCmd
extends RefCounted

const FOCUS =  1
const RUN =  2
const JUMP =  4
const CROUCH =  8
const PRONE =  16
const PRONE_TAP =  32
const FIRE =  64
const ADS =  128
const USE =  256
const RELOAD =  512
const GETUP =  1024
const KNOCK_DOWN =  2048
const KNOCK_OUT =  4096
const FLY =  8192
const INSPECT =  16384
const LAUNCH =  32768

const SIZE =  15

var seq =  0
var move =  Vector2.ZERO
var buttons =  0
var yaw =  0.0
var pitch =  0.0
var slot =  -1
var act =  0
var dance =  0


func has(bit: int) -> bool:
	return buttons & bit != 0


func focused(bit: int) -> bool:
	return buttons & FOCUS != 0 and buttons & bit != 0


static func capture(p: Player) -> NetCmd:
	var c =  NetCmd.new()
	c.yaw = p.yaw
	c.pitch = p.pitch
	c.dance = p.dance.req
	c.slot = p._pending_slot
	p._pending_slot = -1
	if p._getup_pending:
		p._getup_pending = false
		c.buttons |= GETUP
	if p._knock_pending != 0:
		c.buttons |= p._knock_pending
		p._knock_pending = 0
	if p._fly_pending:
		p._fly_pending = false
		c.buttons |= FLY
	if p.weapon != null and p.weapon.clip.begins_with("reload"):
		c.buttons |= RELOAD
	if p.weapon != null and p.weapon.is_inspecting():
		c.buttons |= INSPECT
	if p.weapon is FPToolGun:
		c.act = (p.weapon as FPToolGun).act()
	if p.weapon is FPMelee:
		c.act = (p.weapon as FPMelee).act_code
	if not p.has_focus() or (Net.is_client() and p.bleeding.dead) or Match.locked_for(p.peer):
		if TouchInput.prone_tap:
			TouchInput.prone_tap = false
		ModPlayer.apply_forced(p, c)
		if Net.active():
			c.quantize()
		return c
	c.buttons |= FOCUS
	var x =  0.0
	var z =  0.0
	if Keys.held("forward"):
		z -= 1.0
	if Keys.held("back"):
		z += 1.0
	if Keys.held("left"):
		x -= 1.0
	if Keys.held("right"):
		x += 1.0
	x += TouchInput.move.x
	z -= TouchInput.move.y
	c.move = Vector2(x, z)
	if Keys.held("sprint") or TouchInput.run:
		c.buttons |= RUN
	if Keys.held("jump") or TouchInput.jump:
		c.buttons |= JUMP
	if Keys.held("crouch") or TouchInput.crouch:
		c.buttons |= CROUCH
	if Keys.held("prone"):
		c.buttons |= PRONE
	if TouchInput.prone_tap:
		TouchInput.prone_tap = false
		c.buttons |= PRONE_TAP
	if p.use_key():
		c.buttons |= USE
	if Keys.held("launch") or TouchInput.launch:
		c.buttons |= LAUNCH
	if p.weapon != null:
		if p.weapon.trigger:
			c.buttons |= FIRE
		if p.weapon.ads:
			c.buttons |= ADS
	if p.seat != null:
		_seated(c)
		if not p.seat.chase and not p.seat.use_target().is_empty():
			c.buttons |= RUN
	ModPlayer.apply_forced(p, c)
	if Net.active():
		c.quantize()
	return c


static func _seated(c: NetCmd) -> void :
	c.buttons &= ~ (RUN | JUMP | CROUCH | PRONE | PRONE_TAP | LAUNCH)
	if Keys.held("handbrake") or TouchInput.jump:
		c.buttons |= JUMP
	if Keys.held("horn") or TouchInput.horn:
		c.buttons |= CROUCH
	if Keys.held("lights") or TouchInput.lights_tap:
		c.buttons |= PRONE
	if Gamepad.analog_steer() or (TouchInput.active and not Gamepad.active):
		c.buttons |= PRONE_TAP
	TouchInput.lights_tap = false


func quantize() -> void :
	move = Vector2(clampi(roundi(move.x * 127.0), -127, 127), clampi(roundi(move.y * 127.0), -127, 127)) / 127.0
	var wrapped =  fposmod(yaw, TAU)
	yaw = yaw - wrapped + float(roundi(wrapped / TAU * 65536.0)) / 65536.0 * TAU
	pitch = float(clampi(roundi(pitch / (PI * 0.5) * 32767.0), -32768, 32767)) / 32767.0 * PI * 0.5


func write(w: NetWriter) -> void :
	w.u32(seq)
	w.buf.put_8(clampi(roundi(move.x * 127.0), -127, 127))
	w.buf.put_8(clampi(roundi(move.y * 127.0), -127, 127))
	w.u16(buttons)
	w.u16(roundi(fposmod(yaw, TAU) / TAU * 65536.0) & 65535)
	w.s16(roundi(pitch / (PI * 0.5) * 32767.0))
	w.u8(slot + 1)
	w.u8(act)
	w.u8(dance)


static func read(r: NetReader) -> NetCmd:
	var c =  NetCmd.new()
	c.seq = r.u32()
	var mx =  r.buf.get_8() if r.left() >= 1 else 0
	var mz =  r.buf.get_8() if r.left() >= 1 else 0
	c.move = Vector2(mx, mz) / 127.0
	c.buttons = r.u16()
	c.yaw = float(r.u16()) / 65536.0 * TAU
	c.pitch = float(r.s16()) / 32767.0 * PI * 0.5
	c.slot = r.u8() - 1
	c.act = r.u8()
	c.dance = r.u8()
	return c


func copy() -> NetCmd:
	var c =  NetCmd.new()
	c.seq = seq
	c.move = move
	c.buttons = buttons
	c.yaw = yaw
	c.pitch = pitch
	c.slot = slot
	c.act = act
	c.dance = dance
	return c
