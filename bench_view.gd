class_name BenchView
extends VBoxContainer

signal finished(result: Dictionary)

const GAP =  40.0
const MEASURED =  ["处理器", "显卡", "内存", "档次"]
const PICKED =  ["画质", "血液质量", "全精度人偶数", "物理模拟人偶数"]

var result: Dictionary = {}
var _meter: UIMeter
var _vals: Dictionary = {}
var _bench: DeviceBench


func _init(width: float = 760.0) -> void :
	add_theme_constant_override("separation", 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(width, 0)
	_meter = UIMeter.new()
	_meter.color = UIDialog.METER
	_meter.custom_minimum_size = Vector2(width, 14)
	add_child(_meter)
	var cols =  HBoxContainer.new()
	cols.add_theme_constant_override("separation", int(GAP))
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cols)
	var w =  (width - GAP) * 0.5
	cols.add_child(_table("检测结果", MEASURED, w, Color.WHITE))
	cols.add_child(_table("推荐设置", PICKED, w, Color.WHITE))


func _ready() -> void :
	_meter.set_value(0.0, true)


func run() -> void :
	if _bench != null:
		return
	result = {}
	for k in _vals:
		(_vals[k] as Label).text = "—"
	_meter.busy = true
	_meter.set_value(0.0, true)
	_bench = DeviceBench.new()
	_bench.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_bench)
	_bench.progress.connect( func(f: float) -> void : _meter.set_value(f))
	_bench.done.connect(_on_done)
	_bench.start()


func cancel() -> void :
	if _bench == null:
		return
	remove_child(_bench)
	_bench.queue_free()
	_bench = null
	_meter.busy = false


func running() -> bool:
	return _bench != null


func _on_done(r: Dictionary) -> void :
	result = r
	_meter.busy = false
	_meter.set_value(1.0)
	_value("处理器", str(int(r.cpu)))
	_value("显卡", str(int(r.gpu)))
	_value("内存", ("%.1f GB" % float(r.ram)) if float(r.ram) > 0.0 else "—")
	_value("档次", Lang.t(DeviceBench.TIER_NAMES[int(r.tier)]))
	_value("画质", Lang.t(Graphics.PRESET_NAMES[int(r.preset)]))
	_value("血液质量", Lang.t(BloodFX.PRESET_NAMES[int(r.blood)]))
	_value("全精度人偶数", str(int(r.detailed)))
	_value("物理模拟人偶数", str(int(r.live)))
	_bench.queue_free()
	_bench = null
	finished.emit(r)


func _value(key: String, text: String) -> void :
	(_vals[key] as Label).text = text


func _table(title: String, keys: Array, width: float, color: Color) -> VBoxContainer:
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(width, 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(UIStyle.label(title, 16, UIStyle.TEXT_DIM, 700))
	col.add_child(UIStyle.rule())
	for k in keys:
		var r =  HBoxContainer.new()
		r.add_theme_constant_override("separation", 16)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(r)
		r.add_child(UIStyle.label(str(k), 19, UIStyle.TEXT_DIM))
		var v =  UIStyle.label("—", 19, color, 700)
		v.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(v)
		_vals[k] = v
	return col
