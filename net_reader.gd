class_name NetReader
extends RefCounted

var buf =  StreamPeerBuffer.new()
var ok =  true
var data_bytes =  PackedByteArray()

static var _c: Object = Native.make(&"NetCore") if Native.net else null


func _init(data: PackedByteArray, from: int = 0) -> void :
	buf.big_endian = false
	buf.data_array = data
	data_bytes = data
	buf.seek(from)


func left() -> int:
	return buf.get_size() - buf.get_position()


func position() -> int:
	return buf.get_position()


func seek(at: int) -> void :
	buf.seek(clampi(at, 0, buf.get_size()))


func _need(n: int) -> bool:
	if not ok or left() < n:
		ok = false
		return false
	return true


func u8() -> int:
	return buf.get_u8() if _need(1) else 0


func u16() -> int:
	return buf.get_u16() if _need(2) else 0


func u32() -> int:
	return buf.get_u32() if _need(4) else 0


func s8() -> int:
	return buf.get_8() if _need(1) else 0


func angle() -> float:
	return float(u16()) / 65536.0 * TAU


func s16() -> int:
	return buf.get_16() if _need(2) else 0


func s32() -> int:
	return buf.get_32() if _need(4) else 0


func f32() -> float:
	return buf.get_float() if _need(4) else 0.0


func boolean() -> bool:
	return u8() != 0


func text() -> String:
	var n =  u16()
	if not _need(n):
		return ""
	return (buf.get_data(n)[1] as PackedByteArray).get_string_from_utf8()


func blob() -> PackedByteArray:
	var n =  u32()
	if not _need(n):
		return PackedByteArray()
	return buf.get_data(n)[1]


func raw(n: int) -> PackedByteArray:
	if not _need(n):
		return PackedByteArray()
	return buf.get_data(n)[1]


func s24() -> int:
	if not _need(3):
		return 0
	var lo =  buf.get_u16()
	var v =  lo | (buf.get_u8() << 16)
	if v >= 8388608:
		v -= 16777216
	return v


func pos() -> Vector3:
	if _c != null and ok and left() >= 9:
		var at =  buf.get_position()
		buf.seek(at + 9)
		return _c.pos_at(data_bytes, at)
	var x =  s24()
	var y =  s24()
	var z =  s24()
	return Vector3(x, y, z) / NetWriter.POS_SCALE


func rel() -> Vector3:
	if _c != null and ok and left() >= 6:
		var at =  buf.get_position()
		buf.seek(at + 6)
		return _c.rel_at(data_bytes, at)
	var x =  s16()
	var y =  s16()
	var z =  s16()
	return Vector3(x, y, z) / NetWriter.REL_SCALE


func quat() -> Quaternion:
	if not _need(6):
		return Quaternion.IDENTITY
	if _c != null:
		var at =  buf.get_position()
		buf.seek(at + 6)
		return _c.quat_at(data_bytes, at)
	var wa =  buf.get_u16()
	var wb =  buf.get_u16()
	var wd =  buf.get_u16()
	var big =  ((wa & 1) << 1) | (wb & 1)
	var rest =  [_float(wa >> 1, 32767), _float(wb >> 1, 32767), _float(wd, 65535)]
	var sq =  0.0
	for v in rest:
		sq += v * v
	var c: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var k =  0
	for i in 4:
		if i == big:
			c[i] = sqrt(maxf(0.0, 1.0 - sq))
		else:
			c[i] = rest[k]
			k += 1
	return Quaternion(c[0], c[1], c[2], c[3]).normalized()


static func _float(v: int, top: int) -> float:
	return (float(v) / top * 2.0 - 1.0) * NetWriter.QUAT_RANGE
