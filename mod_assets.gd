class_name ModAssets
extends RefCounted

const IMAGE_EDGE =  4096
const SCENE_MAX =  40 * 1024 * 1024
const SOUND_MAX =  16 * 1024 * 1024

static var _scenes =  {}
static var _textures =  {}
static var _sounds =  {}
static var _fonts =  {}


static func clear() -> void :
	_scenes.clear()
	_textures.clear()
	_sounds.clear()
	_fonts.clear()


static func exists(file: String) -> bool:
	if file == "":
		return false
	if _textures.get(file + "#m") != null or _textures.get(file) != null:
		return true
	return FileAccess.file_exists(file.get_slice("?", 0))


static func with_cut(rel: String, cut: Variant, tol: Variant = null) -> String:
	if rel == "" or cut == null or (cut is bool and not bool(cut)) or rel.contains("?"):
		return rel
	var q =  "cut" if cut is bool or str(cut) == "auto" else "cut=" + str(cut).trim_prefix("#")
	if tol is float or tol is int:
		q += "&tol=%.3f" % float(tol)
	return rel + "?" + q


static func scene(file: String) -> PackedScene:
	if _scenes.has(file):
		return _scenes[file]
	var ps: PackedScene = null
	var bytes =  _read(file, SCENE_MAX)
	if not bytes.is_empty() and not _plain_gltf(bytes, file):
		push_warning("ModAssets: %s points at files that are not images or buffers" % file)
		bytes = PackedByteArray()
	if not bytes.is_empty():
		var doc =  GLTFDocument.new()
		var state =  GLTFState.new()
		state.base_path = file.get_base_dir()
		if doc.append_from_buffer(bytes, file.get_base_dir(), state) == OK:
			var root =  doc.generate_scene(state)
			if root != null:
				_own(root, root)
				ps = PackedScene.new()
				if ps.pack(root) != OK:
					ps = null
				root.free()
		if ps == null:
			push_warning("ModAssets: bad model %s" % file)
	_scenes[file] = ps
	return ps


static func _plain_gltf(bytes: PackedByteArray, file: String) -> bool:
	var text =  ""
	if file.get_extension().to_lower() == "gltf":
		text = bytes.get_string_from_utf8()
	else:
		if bytes.size() < 20 or bytes.decode_u32(0) != 1179937895 or bytes.decode_u32(16) != 1313821514:
			return false
		var n =  bytes.decode_u32(12)
		if 20 + n > bytes.size():
			return false
		text = bytes.slice(20, 20 + n).get_string_from_utf8()
	var doc: Variant = JSON.parse_string(text)
	if not doc is Dictionary:
		return false
	var allowed =  {"images": ["png", "jpg", "jpeg", "webp"], "buffers": ["bin"]}
	for key: String in allowed:
		var list: Variant = (doc as Dictionary).get(key, [])
		if not list is Array:
			return false
		for item: Variant in list:
			if not item is Dictionary or not (item as Dictionary).has("uri"):
				continue
			var uri =  str((item as Dictionary).uri)
			if uri.begins_with("data:"):
				continue
			var ext: Array = allowed[key]
			if not uri.get_extension().to_lower() in ext or not uri.uri_decode().get_extension().to_lower() in ext:
				return false
			var plain =  uri.uri_decode().replace("\\", "/")
			if plain.begins_with("/") or plain.contains(":") or plain.split("/").has(".."):
				return false
	return true


static func instance(file: String) -> Node3D:
	var ps =  scene(file)
	if ps == null:
		return null
	return ps.instantiate() as Node3D


static func texture(file: String, mipmaps =  true) -> Texture2D:
	var key =  file + ("#m" if mipmaps else "")
	if _textures.has(key):
		return _textures[key]
	var tex: Texture2D = null
	var img =  image(file)
	if img != null:
		if mipmaps:
			img.generate_mipmaps()
		tex = ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex


static func image(file: String) -> Image:
	var base =  file.get_slice("?", 0)
	var query =  file.get_slice("?", 1) if file.contains("?") else ""
	var bytes =  _read(base, SOUND_MAX)
	if bytes.is_empty():
		return null
	var img =  Image.new()
	var err =  FAILED
	match base.get_extension().to_lower():
		"png":
			err = img.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			err = img.load_jpg_from_buffer(bytes)
		"webp":
			err = img.load_webp_from_buffer(bytes)
	if err != OK or img.get_width() > IMAGE_EDGE or img.get_height() > IMAGE_EDGE or img.is_empty():
		push_warning("ModAssets: bad image %s" % base)
		return null
	if img.is_compressed():
		img.decompress()
	if query != "":
		cut(img, _query(query))
	if img.detect_alpha() != Image.ALPHA_NONE:
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
	return img


static func _query(q: String) -> Dictionary:
	var out =  {}
	for part in q.split("&", false):
		out[part.get_slice("=", 0).strip_edges()] = part.get_slice("=", 1).strip_edges() if part.contains("=") else ""
	return out


static func cut(img: Image, o: Dictionary) -> void :
	var every =  o.has("cut_all")
	if not every and not o.has("cut"):
		return
	img.convert(Image.FORMAT_RGBA8)
	var w =  img.get_width()
	var h =  img.get_height()
	var d =  img.get_data()
	var spec =  str(o.get("cut_all" if every else "cut", ""))
	var key =  _corner_color(d, w, h) if spec == "" or spec == "auto" else Color.from_string("#" + spec.trim_prefix("#"), Color.WHITE)
	var kr =  key.r8
	var kg =  key.g8
	var kb =  key.b8
	var tol =  clampf(float(o.get("tol", "0.12")) if str(o.get("tol", "")).is_valid_float() else 0.12, 0.0, 1.0)
	var lim =  tol * 441.7
	var lim2 =  int(lim * lim)
	var soft =  maxf(lim * 0.6, 12.0)
	var soft2 =  int((lim + soft) * (lim + soft))
	if every:
		for i in range(0, d.size(), 4):
			var dr =  d[i] - kr
			var dg =  d[i + 1] - kg
			var db =  d[i + 2] - kb
			var d2 =  dr * dr + dg * dg + db * db
			if d2 <= lim2:
				d[i + 3] = 0
			elif d2 < soft2:
				d[i + 3] = mini(d[i + 3], int(255.0 * (sqrt(d2) - lim) / soft))
	else:
		var seen =  PackedByteArray()
		seen.resize(w * h)
		var stack =  PackedInt32Array()
		for x in w:
			stack.append(x)
			stack.append((h - 1) * w + x)
		for y in h:
			stack.append(y * w)
			stack.append(y * w + w - 1)
		while not stack.is_empty():
			var p: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			if seen[p] != 0:
				continue
			seen[p] = 1
			var i =  p * 4
			var dr =  d[i] - kr
			var dg =  d[i + 1] - kg
			var db =  d[i + 2] - kb
			var d2 =  dr * dr + dg * dg + db * db
			if d2 > lim2:
				if d2 < soft2:
					d[i + 3] = mini(d[i + 3], int(255.0 * (sqrt(d2) - lim) / soft))
				continue
			d[i + 3] = 0
			var x =  p % w
			if x > 0 and seen[p - 1] == 0:
				stack.append(p - 1)
			if x < w - 1 and seen[p + 1] == 0:
				stack.append(p + 1)
			if p >= w and seen[p - w] == 0:
				stack.append(p - w)
			if p < (h - 1) * w and seen[p + w] == 0:
				stack.append(p + w)
	img.set_data(w, h, false, Image.FORMAT_RGBA8, d)


static func _corner_color(d: PackedByteArray, w: int, h: int) -> Color:
	var picks =  [0, (w - 1) * 4, (h - 1) * w * 4, ((h - 1) * w + w - 1) * 4]
	var best =  0
	var best_n =  -1
	for a: int in picks:
		var n =  0
		for b: int in picks:
			if absi(d[a] - d[b]) + absi(d[a + 1] - d[b + 1]) + absi(d[a + 2] - d[b + 2]) < 24:
				n += 1
		if n > best_n:
			best_n = n
			best = a
	return Color8(d[best], d[best + 1], d[best + 2])


static func font(file: String) -> Font:
	if _fonts.has(file):
		return _fonts[file]
	var f: FontFile = null
	var bytes =  _read(file, SOUND_MAX)
	if bytes.size() > 12:
		var head =  bytes.decode_u32(0)
		if head in [256, 1330926671, 1702195828, 1179012983, 843468663]:
			f = FontFile.new()
			f.data = bytes
			f.fallbacks = [UIStyle.font(500)] as Array[Font]
		else:
			push_warning("ModAssets: bad font %s" % file)
	_fonts[file] = f
	return f


static func sound(file: String) -> AudioStream:
	if _sounds.has(file):
		return _sounds[file]
	var s: AudioStream = null
	var bytes =  _read(file, SOUND_MAX)
	if not bytes.is_empty():
		match file.get_extension().to_lower():
			"ogg":
				s = AudioStreamOggVorbis.load_from_buffer(bytes)
			"wav":
				s = AudioStreamWAV.load_from_buffer(bytes)
			"mp3":
				var m =  AudioStreamMP3.new()
				m.data = bytes
				s = m
		if s == null:
			push_warning("ModAssets: bad sound %s" % file)
	_sounds[file] = s
	return s


static func _read(file: String, cap: int) -> PackedByteArray:
	if file == "" or not FileAccess.file_exists(file):
		return PackedByteArray()
	var f =  FileAccess.open(file, FileAccess.READ)
	if f == null or f.get_length() > cap:
		return PackedByteArray()
	return f.get_buffer(f.get_length())


static func _own(node: Node, owner: Node) -> void :
	for c in node.get_children():
		if c.owner == null:
			c.owner = owner
		_own(c, owner)
