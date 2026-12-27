class_name ModFX
extends Node3D

const GROUP =  &"mod_fx"
const PROCESS =  preload("res://resources/fx/shaders/mod_fx_process.gdshader")
const DRAW_ADD =  preload("res://resources/fx/shaders/mod_fx_add.gdshader")
const DRAW_MIX =  preload("res://resources/fx/shaders/mod_fx_mix.gdshader")
const POOL_MAX =  4096
const COUNT_MAX =  2000
const TOTAL_MAX =  6000
const EMITTERS_MAX =  8
const LIFE_MAX =  120.0
const SHARDS_MAX =  16
const SCALE_MAX =  20.0
const LIGHTS =  4
const PENDING_MAX =  256
const TEX_EDGE =  64
const BUILTIN_TEX =  ["@dot", "@hard", "@ring", "@star", "@smoke", "@square"]
const EMITTER_KEYS =  ["texture", "frames", "animate", "count", "life", "speed", "spread", "gravity", "drag", "size", 
	"size_random", "color", "glow", "blend", "trail", "trail_max", "spin", "delay", "burst", "radius", "offset"]

static var defs =  {}
static var version =  0
static var _tex =  {}

var _pools =  {}
var _shards =  {}
var _version =  -1
var _pending: Array = []
var _lights: Array = []
var _light_next =  0
var played =  0


static func use_mods(d: Dictionary) -> void :
	defs = d
	version += 1


static func has(id: String) -> bool:
	return defs.has(id)


static func of(n: Node) -> ModFX:
	var tree =  n.get_tree()
	var fx =  tree.get_first_node_in_group(GROUP) as ModFX
	if fx == null:
		fx = ModFX.new()
		fx.name = "ModFX"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	return fx


static func burst(context: Node, id: String, at: Vector3, dir =  Vector3.UP, scale =  1.0, tint =  Color.WHITE) -> bool:
	if not defs.has(id):
		return false
	if Net.dedicated or context == null or not context.is_inside_tree():
		return true
	return of(context).play(id, at, dir, scale, tint)


func _ready() -> void :
	add_to_group(GROUP)
	for i in LIGHTS:
		var l =  OmniLight3D.new()
		l.name = "Light%d" % i
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append({"light": l, "t": 1.0, "time": 1.0, "e0": 0.0})
	set_process(false)
	_warm.call_deferred()


func _warm() -> void :
	if Net.dedicated:
		return
	_sync()
	for id: String in defs:
		var list: Array = (defs[id] as Dictionary).emitters
		for i in list.size():
			FXParticles.warm(_pool(id, i, list[i]))


func _sync() -> void :
	if _version == version:
		return
	_version = version
	for k: String in _pools:
		var p: GPUParticles3D = _pools[k]
		if is_instance_valid(p):
			p.queue_free()
	_pools.clear()
	for k: String in _shards:
		for row: Dictionary in _shards[k]:
			if is_instance_valid(row.node):
				(row.node as Node).queue_free()
	_shards.clear()
	_pending.clear()


func play(id: String, at: Vector3, dir =  Vector3.UP, scale =  1.0, tint =  Color.WHITE) -> bool:
	var d: Dictionary = defs.get(id, {})
	if d.is_empty():
		return false
	_sync()
	played += 1
	scale = clampf(scale, 0.05, SCALE_MAX)
	dir = dir.normalized() if dir.length_squared() > 1e-08 else Vector3.UP
	var list: Array = d.emitters
	for i in list.size():
		var e: Dictionary = list[i]
		var job =  {"e": e, "id": id, "i": i, "at": at, "dir": dir, "basis": _frame(dir), "scale": scale, 
			"tint": tint, "left": int(e.count), "t": - float(e.delay), "acc": 0.0, 
			"rate": float(e.count) / float(e.burst) if float(e.burst) > 0.0 else INF}
		if float(e.delay) <= 0.0 and float(e.burst) <= 0.0:
			_emit(job, int(e.count))
		elif _pending.size() < PENDING_MAX:
			_pending.append(job)
	if d.has("light"):
		_light(at + dir * 0.2 * scale, d.light, scale, tint)
	if str(d.get("sound", "")) != "":
		Sfx.play_point(self, at, str(d.sound), float(d.db), str(d.reach), float(d.pitch))
	set_process(true)
	return true


static func _frame(dir: Vector3) -> Basis:
	var x =  dir.cross(Vector3.FORWARD if absf(dir.y) > 0.9 else Vector3.UP).normalized()
	var z =  x.cross(dir).normalized()
	return Basis(x, dir, z)


func _emit(job: Dictionary, n: int) -> void :
	var e: Dictionary = job.e
	var pool =  _pick(str(job.id), int(job.i), e, n)
	if not is_instance_valid(pool):
		return
	var s: float = job.scale
	var b: Basis = job.basis
	var cos_max =  cos(deg_to_rad(float(e.spread)))
	var speed: Vector2 = e.speed
	var life: Vector2 = e.life
	var size: Vector2 = e.size
	var tint: Color = job.tint
	var origin: Vector3 = (job.at as Vector3) + (e.offset as Vector3) * s
	var radius: float = float(e.radius) * s
	for k in n:
		var ct =  lerpf(1.0, cos_max, randf())
		var st =  sqrt(maxf(0.0, 1.0 - ct * ct))
		var ph =  randf() * TAU
		var v =  b * Vector3(cos(ph) * st, ct, sin(ph) * st) * randf_range(speed.x, speed.y) * s
		var p =  origin
		if radius > 0.0:
			p += FXParticles.unit() * pow(randf(), 1.0 / 3.0) * radius
		var sz =  randf_range(1.0 - float(e.size_random), 1.0) * s
		FXParticles.emit(pool, Transform3D(Basis.IDENTITY, p), v, tint, 
			Color(randf_range(life.x, life.y), size.x * sz, size.y * sz, randf()), FXParticles.EMIT)


func _pick(id: String, i: int, e: Dictionary, n: int) -> GPUParticles3D:
	var key =  "%s#%d" % [id, i]
	var list: Array = _shards.get(key, [])
	if list.is_empty():
		list.append({"node": _pool(id, i, e), "bursts": []})
		_shards[key] = list
	var now =  Time.get_ticks_usec() / 1000000.0
	var until =  now + (e.life as Vector2).y / maxf(Engine.time_scale, 0.05) + 0.1
	var best: Dictionary = {}
	var best_live =  1 << 30
	for row: Dictionary in list:
		var node: GPUParticles3D = row.node
		if not is_instance_valid(node):
			continue
		var live =  0
		var keep: Array = []
		for b: Array in row.bursts:
			if float(b[0]) > now:
				keep.append(b)
				live += int(b[1])
		row.bursts = keep
		if live + n <= node.amount:
			keep.append([until, n])
			return node
		if live < best_live:
			best_live = live
			best = row
	if list.size() < SHARDS_MAX:
		var fresh =  _make_pool("%s~%d" % [key, list.size()], e)
		list.append({"node": fresh, "bursts": [[until, n]]})
		return fresh
	if best.is_empty():
		return null
	(best.bursts as Array).append([until, n])
	return best.node


func _pool(id: String, i: int, e: Dictionary) -> GPUParticles3D:
	var key =  "%s#%d" % [id, i]
	var have: GPUParticles3D = _pools.get(key)
	if have != null and is_instance_valid(have):
		return have
	var p =  _make_pool(key, e)
	_pools[key] = p
	return p


func _make_pool(key: String, e: Dictionary) -> GPUParticles3D:
	var mesh =  QuadMesh.new()
	mesh.size = Vector2.ONE
	var m =  ShaderMaterial.new()
	m.shader = DRAW_MIX if str(e.blend) == "alpha" else DRAW_ADD
	m.set_shader_parameter("tex", e.tex if e.tex != null else builtin_texture("@dot"))
	m.set_shader_parameter("ramp", e.ramp)
	m.set_shader_parameter("frames", Vector2(e.frames))
	m.set_shader_parameter("animate", 1.0 if bool(e.animate) else 0.0)
	m.set_shader_parameter("energy", float(e.glow))
	m.set_shader_parameter("spin", float(e.spin))
	m.set_shader_parameter("streak", float(e.trail))
	mesh.material = m
	var amount =  clampi(int(e.count) * 3, 16, POOL_MAX)
	var p =  FXParticles.pool(self, key.validate_node_name(), amount, (e.life as Vector2).y + 0.05, PROCESS, mesh)
	if str(e.blend) == "alpha":
		p.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var pm =  FXParticles.process_of(p)
	pm.set_shader_parameter("gravity", e.gravity)
	pm.set_shader_parameter("drag", float(e.drag))
	pm.set_shader_parameter("streak", float(e.trail))
	pm.set_shader_parameter("max_streak", float(e.trail_max))
	return p


func flash(at: Vector3, color: Color, energy: float, reach: float, time: float) -> void :
	_light(at, {"color": color, "energy": energy, "range": reach, "time": time}, 1.0, Color.WHITE)
	set_process(true)


func _light(at: Vector3, l: Dictionary, scale: float, tint: Color) -> void :
	var row: Dictionary = _lights[_light_next]
	_light_next = (_light_next + 1) % _lights.size()
	var light: OmniLight3D = row.light
	light.global_position = at
	light.light_color = (l.color as Color) * Color(tint.r, tint.g, tint.b, 1.0)
	light.omni_range = float(l.range) * scale
	light.light_energy = float(l.energy)
	light.visible = true
	row.t = 0.0
	row.time = float(l.time)
	row.e0 = float(l.energy)


func _process(dt: float) -> void :
	var busy =  false
	var i =  0
	while i < _pending.size():
		var job: Dictionary = _pending[i]
		job.t = float(job.t) + dt
		if float(job.t) < 0.0:
			busy = true
			i += 1
			continue
		var n: int = job.left
		if float(job.rate) != INF:
			job.acc = float(job.acc) + float(job.rate) * minf(dt, float(job.t))
			n = mini(int(job.acc), job.left)
			job.acc = float(job.acc) - n
		if n > 0:
			_emit(job, n)
			job.left = int(job.left) - n
		if int(job.left) <= 0:
			_pending.remove_at(i)
			continue
		busy = true
		i += 1
	for row: Dictionary in _lights:
		var light: OmniLight3D = row.light
		if not light.visible:
			continue
		row.t = float(row.t) + dt
		var k =  1.0 - float(row.t) / maxf(float(row.time), 0.001)
		if k <= 0.0:
			light.visible = false
			continue
		light.light_energy = float(row.e0) * k * k
		busy = true
	if not busy:
		set_process(false)


static func builtin_texture(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var img =  Image.create(TEX_EDGE, TEX_EDGE, true, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = null
	if name == "@smoke":
		noise = FastNoiseLite.new()
		noise.seed = 11
		noise.frequency = 0.09
		noise.fractal_octaves = 4
	for y in TEX_EDGE:
		for x in TEX_EDGE:
			var u =  (x + 0.5) / TEX_EDGE * 2.0 - 1.0
			var v =  (y + 0.5) / TEX_EDGE * 2.0 - 1.0
			var r =  sqrt(u * u + v * v)
			var a =  0.0
			match name:
				"@hard":
					a = 1.0 - smoothstep(0.78, 0.95, r)
				"@ring":
					a = exp( - pow((r - 0.68) / 0.13, 2.0))
				"@star":
					var arms =  maxf(exp( - absf(u) * 9.0) * exp( - absf(v) * 1.6), exp( - absf(v) * 9.0) * exp( - absf(u) * 1.6))
					a = clampf(arms + exp( - r * r * 18.0), 0.0, 1.0) * (1.0 - smoothstep(0.9, 1.0, r))
				"@smoke":
					var n =  noise.get_noise_2d(x, y) * 0.5 + 0.5
					a = clampf((1.0 - smoothstep(0.2, 1.0, r)) * (0.45 + n * 0.9), 0.0, 1.0)
				"@square":
					a = 1.0 if maxf(absf(u), absf(v)) < 0.9 else 0.0
				_:
					a = pow(maxf(0.0, 1.0 - r), 1.6)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	var tex =  ImageTexture.create_from_image(img)
	_tex[name] = tex
	return tex


static func _range(v: Variant, fallback: Vector2, lo: float, hi: float) -> Variant:
	if v == null:
		return fallback
	if v is float or v is int:
		return Vector2(clampf(float(v), lo, hi), clampf(float(v), lo, hi))
	if v is Array and (v as Array).size() == 2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
		var a =  clampf(float(v[0]), lo, hi)
		var b =  clampf(float(v[1]), lo, hi)
		return Vector2(minf(a, b), maxf(a, b))
	return null


static func _pair(v: Variant, fallback: Vector2, lo: float, hi: float) -> Variant:
	if v == null:
		return fallback
	if v is float or v is int:
		return Vector2(clampf(float(v), lo, hi), clampf(float(v), lo, hi))
	if v is Array and (v as Array).size() == 2 and (v[0] is float or v[0] is int) and (v[1] is float or v[1] is int):
		return Vector2(clampf(float(v[0]), lo, hi), clampf(float(v[1]), lo, hi))
	return null


static func _num(v: Variant, fallback: float, lo: float, hi: float) -> Variant:
	if v == null:
		return fallback
	if v is float or v is int:
		return clampf(float(v), lo, hi)
	return null


static func color(v: Variant) -> Variant:
	if v is String:
		var s =  (v as String).strip_edges()
		if Color.html_is_valid(s):
			return Color.html(s)
		return null
	if v is Array and ((v as Array).size() == 3 or (v as Array).size() == 4):
		var c =  Color(1, 1, 1, 1)
		for i in (v as Array).size():
			if not (v[i] is float or v[i] is int):
				return null
			c[i] = maxf(0.0, float(v[i]))
		return c
	if v is Dictionary and (v as Dictionary).has("r"):
		var d: Dictionary = v
		return Color(float(d.get("r", 1.0)), float(d.get("g", 1.0)), float(d.get("b", 1.0)), float(d.get("a", 1.0)))
	return null


static func ramp(list: Variant) -> Variant:
	var cols: Array[Color] = []
	if list == null:
		cols = [Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
	elif list is String or (list is Array and (list as Array).size() > 0 and (list[0] is float or list[0] is int)):
		var c: Variant = color(list)
		if c == null:
			return null
		cols = [c, c]
	elif list is Array and (list as Array).size() > 0:
		for x: Variant in list:
			var c: Variant = color(x)
			if c == null:
				return null
			cols.append(c)
		if cols.size() == 1:
			cols.append(cols[0])
	else:
		return null
	var g =  Gradient.new()
	var offsets =  PackedFloat32Array()
	var colors =  PackedColorArray()
	for i in cols.size():
		offsets.append(float(i) / float(cols.size() - 1))
		colors.append(cols[i])
	g.offsets = offsets
	g.colors = colors
	var t =  GradientTexture1D.new()
	t.gradient = g
	t.width = 64
	t.use_hdr = true
	return t


static func parse(p: ModPack, rel: String, src: Dictionary, sound_ok: Callable) -> Dictionary:
	var dir =  rel.get_base_dir()
	var out =  {"emitters": [], "sound": "", "db": 0.0, "pitch": 1.0, "reach": "hit", "name": ModContent.text(src.get("name", ""))}
	var list: Variant = src.get("particles", [])
	if list is Dictionary:
		list = [list]
	if not list is Array or (list as Array).size() > EMITTERS_MAX:
		return _bad(p, rel, Lang.t("particles 必须是列表，最多 %d 组") % EMITTERS_MAX)
	var total =  0
	for raw: Variant in list:
		if not raw is Dictionary:
			return _bad(p, rel, Lang.t("particles 中的每一组必须是对象"))
		var e =  _emitter(p, rel, dir, raw)
		if e.is_empty():
			return {}
		total += int(e.count)
		(out.emitters as Array).append(e)
	if total > TOTAL_MAX:
		return _bad(p, rel, Lang.t("粒子总数 %d 超过上限 %d") % [total, TOTAL_MAX])
	for key: String in src:
		var v: Variant = src[key]
		match key:
			"id", "name", "particles":
				pass
			"light":
				if not v is Dictionary:
					return _bad(p, rel, "light = {color, energy, range, time}")
				var c: Variant = color((v as Dictionary).get("color", "#ffffff"))
				var en: Variant = _num((v as Dictionary).get("energy"), 4.0, 0.0, 100.0)
				var rg: Variant = _num((v as Dictionary).get("range"), 5.0, 0.1, 60.0)
				var tm: Variant = _num((v as Dictionary).get("time"), 0.3, 0.02, 10.0)
				if c == null or en == null or rg == null or tm == null:
					return _bad(p, rel, "light = {color, energy, range, time}")
				out.light = {"color": c, "energy": en, "range": rg, "time": tm}
			"sound":
				if not sound_ok.call(str(v)):
					return _bad(p, rel, Lang.t("未找到音效「%s」") % str(v))
				out.sound = str(v)
			"db", "volume":
				var d: Variant = _num(v, 0.0, -40.0, 20.0)
				if d == null:
					return _bad(p, rel, Lang.t("%s 必须是数字") % key)
				out.db = d
			"pitch":
				var d: Variant = _num(v, 1.0, 0.1, 4.0)
				if d == null:
					return _bad(p, rel, Lang.t("%s 必须是数字") % key)
				out.pitch = d
			"reach":
				if not Sfx.RANGES.has(str(v)):
					return _bad(p, rel, "reach = %s" % "/".join(Sfx.RANGES.keys()))
				out.reach = str(v)
			_:
				p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
	if (out.emitters as Array).is_empty() and not out.has("light") and out.sound == "":
		return _bad(p, rel, Lang.t("特效内容为空（需要 particles、light 或 sound）"))
	return out


static func _bad(p: ModPack, rel: String, text: String) -> Dictionary:
	p.error("%s: %s" % [rel, text])
	return {}


static func _emitter(p: ModPack, rel: String, dir: String, src: Dictionary) -> Dictionary:
	var e =  {}
	for key: String in src:
		if not EMITTER_KEYS.has(key):
			p.warn(Lang.t("%s：未知字段 %s") % [rel, key])
	var tex_name =  str(src.get("texture", "@dot"))
	if tex_name.begins_with("@"):
		if not BUILTIN_TEX.has(tex_name):
			return _bad(p, rel, Lang.t("可用的内置贴图：%s") % ", ".join(BUILTIN_TEX))
		e.tex = builtin_texture(tex_name)
	else:
		var file =  p.path(dir.path_join(tex_name))
		if file == "" or not FileAccess.file_exists(file):
			return _bad(p, rel, Lang.t("未找到贴图 %s") % tex_name)
		e.tex = ModAssets.texture(file)
		if e.tex == null:
			return _bad(p, rel, Lang.t("无法读取贴图：%s") % tex_name)
	var frames: Variant = src.get("frames", [1, 1])
	if not (frames is Array and (frames as Array).size() == 2 and (frames[0] is float or frames[0] is int)
			and (frames[1] is float or frames[1] is int) and int(frames[0]) >= 1 and int(frames[1]) >= 1
			and int(frames[0]) <= 16 and int(frames[1]) <= 16):
		return _bad(p, rel, "frames = [1..16, 1..16]")
	e.frames = Vector2i(int(frames[0]), int(frames[1]))
	e.animate = bool(src.get("animate", e.frames.x * e.frames.y > 1))
	var count: Variant = _num(src.get("count"), 20.0, 1.0, COUNT_MAX)
	if count == null:
		return _bad(p, rel, "count = 1..%d" % COUNT_MAX)
	e.count = int(count)
	var checks =  [
		["life", _range(src.get("life"), Vector2(0.5, 1.0), 0.02, LIFE_MAX), "life = [min, max]"], 
		["speed", _range(src.get("speed"), Vector2(1.0, 3.0), 0.0, 300.0), "speed = [min, max]"], 
		["size", _pair(src.get("size"), Vector2(0.2, 0.2), 0.0, 50.0), "size = [start, end]"], 
		["spread", _num(src.get("spread"), 180.0, 0.0, 180.0), "spread = 0..180"], 
		["drag", _num(src.get("drag"), 0.0, 0.0, 50.0), "drag = 0..50"], 
		["size_random", _num(src.get("size_random"), 0.0, 0.0, 1.0), "size_random = 0..1"], 
		["glow", _num(src.get("glow"), 1.0, 0.0, 64.0), "glow = 0..64"], 
		["trail", _num(src.get("trail"), 0.0, 0.0, 1.0), "trail = 0..1"], 
		["trail_max", _num(src.get("trail_max"), 2.0, 0.01, 20.0), "trail_max = 0.01..20"], 
		["spin", _num(src.get("spin"), 0.0, -30.0, 30.0), "spin = -30..30"], 
		["delay", _num(src.get("delay"), 0.0, 0.0, 10.0), "delay = 0..10"], 
		["burst", _num(src.get("burst"), 0.0, 0.0, 10.0), "burst = 0..10"], 
		["radius", _num(src.get("radius"), 0.0, 0.0, 20.0), "radius = 0..20"], 
	]
	for c: Array in checks:
		if c[1] == null:
			return _bad(p, rel, c[2])
		e[c[0]] = c[1]
	var g: Variant = src.get("gravity", 0.0)
	if g is float or g is int:
		e.gravity = Vector3(0.0, clampf(float(g), -100.0, 100.0), 0.0)
	elif g is Array and (g as Array).size() == 3:
		var v: Variant = ModApi.vec(g)
		if v == null:
			return _bad(p, rel, "gravity = y | [x, y, z]")
		e.gravity = (v as Vector3).limit_length(100.0)
	else:
		return _bad(p, rel, "gravity = y | [x, y, z]")
	var off: Variant = ModApi.vec(src.get("offset", [0, 0, 0]))
	if off == null:
		return _bad(p, rel, "offset = [x, y, z]")
	e.offset = (off as Vector3).limit_length(50.0)
	var blend =  str(src.get("blend", "add"))
	if blend != "add" and blend != "alpha":
		return _bad(p, rel, "blend = add | alpha")
	e.blend = blend
	var r: Variant = ramp(src.get("color"))
	if r == null:
		return _bad(p, rel, Lang.t("color 必须是颜色或颜色列表（\"#ff8800\"、\"#ff880080\"、[1, 0.5, 0, 1]）"))
	e.ramp = r
	return e
