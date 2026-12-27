










class_name MapTextures
extends RefCounted

const DIR =  "res://resources/world/textures/"
const NAMES =  ["stone", "brick", "plaster", "roof", "wood", "metal", "tile", "grass", "sand", "ground", "dirt", "fence", "road", 
	"asphalt", "concrete", "cmu", "ceiling", "carpet", "fabric", "corrugated", "goods", "carton", "bottles"]




const SURFACE =  {"wood": "wood", "metal": "metal", "fence": "wood", "corrugated": "metal", "carpet": "fabric", "fabric": "fabric"}
const SOFT_GROUND =  ["grass", "ground", "sand", "dirt"]
const GRAIN =  ["wood", "fence"]
const ROUGH =  {"ground": 0.95, "dirt": 0.96, "road": 0.9, "fence": 0.88, "asphalt": 0.93, "concrete": 0.88, "cmu": 0.9, 
	"ceiling": 0.95, "carpet": 1.0, "fabric": 0.97}

static var _textures =  {}
static var _materials =  {}


static func normal_texture(tex_name: String) -> Texture2D:
	var key =  tex_name + "|n"
	if _textures.has(key):
		return _textures[key]
	var path =  DIR + "map_%s_n.png" % tex_name
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_textures[key] = t
	return t


static func texture(tex_name: String) -> Texture2D:
	if _textures.has(tex_name):
		return _textures[tex_name]
	var path =  DIR + "map_%s.png" % tex_name
	var t: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if t == null:
		push_warning("MapTextures: %s is missing -- run tools/bake_map_textures.py" % path)
	_textures[tex_name] = t
	return t




static func for_object(obj: Dictionary, assets: Dictionary, vertex_colors =  false) -> Dictionary:
	var custom =  _custom_url(obj, assets)
	var tex_name =  str(obj.get("tex", ""))
	if not NAMES.has(tex_name):
		tex_name = "ground" if obj.get("groundTexture", false) else ""
	var opacity =  clampf(MapBuilder.num_of(obj.get("opacity"), 1.0), 0.0, 1.0)
	var see_through =  MapBuilder.flag(obj.get("transparent"), false) or opacity < 1.0
	var tinted =  custom == "" and str(obj.get("tex", "")) == ""
	var color =  Color.WHITE
	if tinted:
		color = MapBuilder.color_of(obj.get("color"), Color("#ffffff") if tex_name != "" else Color("#c5c9cf"))
	elif obj.get("tint") != null:
		color = MapBuilder.color_of(obj.get("tint"), Color.WHITE)
	var rough =  MapBuilder.num_of(obj.get("roughness"), float(ROUGH.get(tex_name, 0.82)))
	var metal =  MapBuilder.num_of(obj.get("metalness"), 0.0)
	var world =  maxf(MapBuilder.num_of(obj.get("texWorld"), 0.0), 0.0) if tex_name != "" and custom == "" else 0.0
	var emissive =  MapBuilder.color_of(obj.get("emissive"), Color.BLACK)
	var glow =  clampf(MapBuilder.num_of(obj.get("emissiveIntensity"), 1.0), 0.0, 16.0)
	var lit =  emissive != Color.BLACK and glow > 0.0
	if vertex_colors and custom == "" and not see_through and not lit:
		var vkey =  "vc|%s|%.3f|%.3f|%.3f" % [tex_name, rough, metal, world]
		if not _materials.has(vkey):
			var vm =  StandardMaterial3D.new()
			vm.vertex_color_use_as_albedo = true
			vm.vertex_color_is_srgb = true
			vm.roughness = rough
			vm.metallic = metal
			vm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if tex_name != "":
				vm.albedo_texture = texture(tex_name)
				var vn =  normal_texture(tex_name)
				if vn != null:
					vm.normal_enabled = true
					vm.normal_texture = vn
				if world > 0.0:
					vm.uv1_triplanar = true
					vm.uv1_world_triplanar = true
					vm.uv1_triplanar_sharpness = 8.0
					vm.uv1_scale = Vector3.ONE / world
			_materials[vkey] = vm
		return {"key": vkey, "material": _materials[vkey], "color": color}
	var key =  "%s|%s|%s|%.3f|%.3f|%.3f|%s|%.3f" % [tex_name, str(custom.hash()) if custom != "" else "", 
		color.to_html(), opacity if see_through else 1.0, rough, metal, see_through, world]
	if lit:
		key += "|%s|%.3f" % [emissive.to_html(false), glow]
	if _materials.has(key):
		return {"key": key, "material": _materials[key]}

	var m =  StandardMaterial3D.new()
	m.albedo_color = Color(color, opacity if see_through else 1.0)
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var t: Texture2D = _data_url_texture(custom) if custom != "" else (texture(tex_name) if tex_name != "" else null)
	if t != null:
		m.albedo_texture = t
	var nt: Texture2D = normal_texture(tex_name) if custom == "" and tex_name != "" else null
	if nt != null:
		m.normal_enabled = true
		m.normal_texture = nt
	if world > 0.0:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE / world
	if lit:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = glow
	if see_through:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if opacity <= 0.02:
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_materials[key] = m
	return {"key": key, "material": m}


static func for_model(d: Dictionary, assets: Dictionary) -> StandardMaterial3D:
	var url =  str(d.get("map", "")) if d.get("map") is String else ""
	if url != "" and not url.begins_with("data:image/") and assets.get(url) is Dictionary:
		url = str((assets[url] as Dictionary).get("url", ""))
	if not url.begins_with("data:image/"):
		url = ""
	var tex_name =  str(d.get("tex", ""))
	if not NAMES.has(tex_name):
		tex_name = ""
	var tile =  maxf(MapBuilder.num_of(d.get("texTile"), 2.0), 0.05)
	var color =  MapBuilder.color_of(d.get("color"), Color.WHITE) if tex_name == "" else Color.WHITE
	var opacity =  clampf(MapBuilder.num_of(d.get("opacity"), 1.0), 0.0, 1.0)
	var see_through =  MapBuilder.flag(d.get("transparent"), false)
	var rough =  clampf(MapBuilder.num_of(d.get("roughness"), 0.82), 0.0, 1.0)
	var metal =  clampf(MapBuilder.num_of(d.get("metalness"), 0.0), 0.0, 1.0)
	var emissive =  MapBuilder.color_of(d.get("emissive"), Color.BLACK)
	var glow =  MapBuilder.num_of(d.get("emissiveIntensity"), 1.0)
	var side =  int(MapBuilder.num_of(d.get("side"), 0.0))
	var key =  "model|%s|%s|%.3f|%s|%.3f|%.3f|%s|%.3f|%d|%s|%.3f" % [str(url.hash()) if url != "" else "", 
		color.to_html(), opacity, see_through, rough, metal, emissive.to_html(false), glow, side, tex_name, tile]
	if _materials.has(key):
		return _materials[key]
	var m =  StandardMaterial3D.new()
	m.albedo_color = Color(color, opacity if see_through else 1.0)
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if tex_name != "":
		m.albedo_texture = texture(tex_name)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE / tile
	elif url != "":
		m.albedo_texture = _data_url_texture(url)
	if emissive != Color.BLACK and glow > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = glow
	if see_through:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if side == 2:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif side == 1:
		m.cull_mode = BaseMaterial3D.CULL_FRONT
	_materials[key] = m
	return m


static func ground_of(obj: Dictionary) -> String:
	var t =  str(obj.get("tex", ""))
	return t if t in SOFT_GROUND else ""


static func surface_of(obj: Dictionary) -> String:
	var forced =  str(obj.get("surface", ""))
	if forced in SurfaceAudio.SURFACES:
		return forced
	if MapBuilder.num_of(obj.get("metalness"), 0.0) > 0.45:
		return "metal"
	return SURFACE.get(str(obj.get("tex", "")), "concrete")




static func plain(color: Color, rough: float, metal: float = 0.0, tex_name: String = "") -> StandardMaterial3D:
	var key =  "plain|%s|%.3f|%.3f|%s" % [color.to_html(), rough, metal, tex_name]
	if _materials.has(key):
		return _materials[key]
	var m =  StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if tex_name != "":
		m.albedo_texture = texture(tex_name)
	_materials[key] = m
	return m


static func _custom_url(obj: Dictionary, assets: Dictionary) -> String:
	var raw =  ""
	var asset_key =  str(obj.get("texAsset", ""))
	if asset_key != "" and assets.get(asset_key) is Dictionary:
		raw = str((assets[asset_key] as Dictionary).get("url", ""))
	if raw == "":
		raw = str(obj.get("customTex", ""))


	return raw if raw.begins_with("data:image/") else ""


static func _data_url_texture(url: String) -> Texture2D:
	var key =  "url|%d" % url.hash()
	if _textures.has(key):
		return _textures[key]
	var comma =  url.find(",")
	var img =  Image.new()
	var err =  ERR_INVALID_DATA
	if comma > 0:
		var bytes =  Marshalls.base64_to_raw(url.substr(comma + 1))
		var head =  url.substr(0, comma)
		if head.contains("png"):
			err = img.load_png_from_buffer(bytes)
		elif head.contains("jpeg") or head.contains("jpg"):
			err = img.load_jpg_from_buffer(bytes)
		elif head.contains("webp"):
			err = img.load_webp_from_buffer(bytes)
	var t: Texture2D = null
	if err == OK:
		img.generate_mipmaps()
		t = ImageTexture.create_from_image(img)
	_textures[key] = t
	return t
