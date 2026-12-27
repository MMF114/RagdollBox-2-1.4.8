class_name NetWriter
extends RefCounted

const POS_SCALE =  1000.0
const POS_LIMIT =  8388607
const QUAT_RANGE =  0.70710678
const REL_SCALE =  10000.0

var buf =  StreamPeerBuffer.new()

static var _c: Object = Native.make(&"NetCore") if Native.net else null


func _init(type: int = -1) -> void :
	buf.big_endian = false
	if type >= 0:
		buf.put_u8(type)


func size() -> int:
	return buf.get_size()


func bytes() -> PackedByteArray:
	return buf.data_array


func u8(v: int) -> void :
	buf.put_u8(v)


func u16(v: int) -> void :
	buf.put_u16(v)


func u32(v: int) -> void :
	buf.put_u32(v)


func s8(v: int) -> void :
	buf.put_8(clampi(v, -128, 127))


func angle(v: float) -> void :
	buf.put_u16(roundi(fposmod(v, TAU) / TAU * 65536.0) & 65535)


func s16(v: int) -> void :
	buf.put_16(clampi(v, -32768, 32767))


func s32(v: int) -> void :
	buf.put_32(v)


func f32(v: float) -> void :
	buf.put_float(v)


func boolean(v: bool) -> void :
	buf.put_u8(1 if v else 0)


func text(v: String) -> void :
	var b =  v.to_utf8_buffer()
	buf.put_u16(mini(b.size(), 65535))
	buf.put_data(b.slice(0, 65535))


func blob(v: PackedByteArray) -> void :
	buf.put_u32(v.size())
	buf.put_data(v)


func raw(v: PackedByteArray) -> void :
	buf.put_data(v)


func s24(v: int) -> void :
	var c =  clampi(v, - POS_LIMIT, POS_LIMIT)
	if c < 0:
		c += 16777216
	buf.put_u16(c & 65535)
	buf.put_u8((c >> 16) & 255)


func pos(v: Vector3) -> void :
	if _c != null:
		buf.put_data(_c.pos(v))
		return
	s24(roundi(v.x * POS_SCALE))
	s24(roundi(v.y * POS_SCALE))
	s24(roundi(v.z * POS_SCALE))


func rel(v: Vector3) -> void :
	if _c != null:
		buf.put_data(_c.rel(v))
		return
	s16(roundi(v.x * REL_SCALE))
	s16(roundi(v.y * REL_SCALE))
	s16(roundi(v.z * REL_SCALE))


func quat(q: Quaternion) -> void :
	if _c != null:
		buf.put_data(_c.quat(q))
		return
	var n =  q.normalized()
	var c =  [n.x, n.y, n.z, n.w]
	var big =  0
	for i in range(1, 4):
		if absf(c[i]) > absf(c[big]):
			big = i
	var flip =  -1.0 if c[big] < 0.0 else 1.0
	var rest: Array[float] = []
	for i in 4:
		if i != big:
			rest.append(c[i] * flip)
	var a =  _unit(rest[0], 32767)
	var b =  _unit(rest[1], 32767)
	var d =  _unit(rest[2], 65535)
	buf.put_u16((a << 1) | ((big >> 1) & 1))
	buf.put_u16((b << 1) | (big & 1))
	buf.put_u16(d)


static func _unit(x: float, top: int) -> int:
	return clampi(roundi((clampf(x / QUAT_RANGE, -1.0, 1.0) * 0.5 + 0.5) * top), 0, top)
