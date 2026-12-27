class_name SelfCheck
extends MenuPage

const LOG_LINES =  40
const EXIT_REASONS =  {0: "未知", 1: "正常退出", 2: "被信号终止", 3: "内存不足，被系统终止", 4: "Java 崩溃", 
	5: "原生崩溃", 6: "无响应", 7: "初始化失败", 8: "权限变更", 9: "资源占用过高", 10: "用户结束", 
	11: "用户强行停止", 12: "依赖进程结束", 13: "其他", 14: "被冻结", 15: "安装包状态变化", 16: "安装包更新"}

var _avatar: PlayerAvatar
var _text: RichTextLabel
var _copied: Label
var _copy_button: SlantButton


func _ready() -> void :
	_build_page("系统信息")
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = true
	_text.selection_enabled = true
	_text.tab_stops = PackedFloat32Array([200.0])
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_override("normal_font", UIStyle.font(400))
	_text.add_theme_font_size_override("normal_font_size", 18)
	_text.add_theme_font_override("bold_font", UIStyle.display())
	_text.add_theme_font_size_override("bold_font_size", 22)
	body.add_child(_text)
	_copy_button = slant_plain("Copy", "复制", SLANT_FOOT)
	_copy_button.pressed.connect(_copy)
	footer_left.add_child(_copy_button)
	slant_fit(_copy_button, [], SLANT_FOOT.x)
	slant_back()
	_copied = UIStyle.label("", 15, UIStyle.TEXT_DIM)
	_copied.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer_left.add_child(_copied)
	visible = false


func watch(avatar: PlayerAvatar) -> void :
	_avatar = avatar


func _opening() -> void :
	slant_fit(_copy_button, [], SLANT_FOOT.x)
	_copied.text = ""
	_text.text = _report()


func _copy() -> void :
	var re =  RegEx.create_from_string("\\[/?(color|b)(=[^\\]]*)?\\]")
	DisplayServer.clipboard_set(re.sub(_report(), "", true))
	_copied.text = "已复制"


func _report() -> String:
	var out =  PackedStringArray()
	out.append(_head("设备"))
	out.append(_row("系统", "%s %s" % [OS.get_name(), OS.get_version()]))
	var model =  OS.get_model_name()
	if model != "" and model != "GenericDevice":
		out.append(_row("机型", model))
	out.append(_row("处理器", "%s ×%d" % [OS.get_processor_name(), OS.get_processor_count()]))
	out.append(_row("内存占用", "%.0f MB" % (float(OS.get_static_memory_usage()) / 1048576.0)))
	out.append(_row("语言", "%s / %s" % [OS.get_locale(), Lang.current]))
	out.append(_row("版本", "%s  %s" % [NetBuild.label(), "debug" if OS.is_debug_build() else "release"]))
	out.append(_row("路径", OS.get_executable_path()))

	out.append("")
	out.append(_head("图形"))
	out.append(_row("显卡", "%s %s" % [RenderingServer.get_video_adapter_vendor(), 
		RenderingServer.get_video_adapter_name()]))
	out.append(_row("驱动", RenderingServer.get_video_adapter_api_version()))
	var render =  "%s / %s" % [RenderingServer.get_current_rendering_method(), 
		RenderingServer.get_current_rendering_driver_name()]
	var gl_note =  _gl_note()
	if gl_note != "":
		render += "  [color=#e05a4a]%s[/color]" % gl_note
	out.append(_row("渲染", render))
	out.append(_row("启动", _boot_state()))
	out.append(_row("画质", Lang.t(_preset_name())))
	out.append(_row("性能检测", _bench_state()))
	out.append(_row("身体着色器", _shader_state()))
	out.append(_row("浮点纹理", _filter_state()))
	out.append(_row("爆炸特效", _blast_state()))

	out.append("")
	out.append(_head("角色"))
	if _avatar == null:
		out.append(_row("状态", "[color=#e05a4a]%s[/color]" % Lang.t("无")))
	else:
		var r: Dictionary = _avatar.report
		out.append(_row("骨架", _ok(bool(r.skeleton), Lang.t("%d 骨骼") % int(r.bones))))
		out.append(_row("部件", _ok(int(r.parts) >= DollGeometry.PARTS.size(), 
			"%d / %d" % [int(r.parts), DollGeometry.PARTS.size()])))
		out.append(_row("动画", _ok(int(r.clips) > 0, "%d" % int(r.clips))))
		var drawn =  0
		for n in _avatar.part_names():
			var mi =  _avatar.part(n)
			if mi != null and mi.mesh != null and mi.visible and mi.mesh.get_surface_count() > 0:
				drawn += 1
		out.append(_row("可见部件", _ok(drawn > 0 and drawn >= int(r.parts), "%d" % drawn)))
		if str(r.error) != "":
			out.append(_row("错误", "[color=#e05a4a]%s[/color]" % str(r.error)))

	out.append("")
	out.append(_head("日志"))
	out.append(_row("错误", "%d" % ErrorLog.errors))
	out.append(_row("警告", "%d" % ErrorLog.warnings))
	var lines =  ErrorLog.lines()
	for i in range(maxi(0, lines.size() - LOG_LINES), lines.size()):
		var line =  lines[i].replace("[", "(").replace("]", ")")
		out.append("  [color=%s]%s[/color]" % ["#e05a4a" if line.begins_with("E") else "#9aa0a6", line])

	var exits =  CompatGuard.last_exits()
	if not exits.is_empty():
		out.append("")
		out.append(_head("上次退出"))
		for line in exits:
			out.append(_exit_line(line))

	var last =  ErrorLog.last_run()
	if not last.is_empty():
		out.append("")
		out.append(_head("上次运行"))
		for i in range(maxi(0, last.size() - LOG_LINES), last.size()):
			var line =  last[i].replace("[", "(").replace("]", ")")
			out.append("  [color=%s]%s[/color]" % ["#e05a4a" if line.begins_with("E") else "#9aa0a6", line])
	return "\n".join(out)


static func _head(t: String) -> String:
	return "[color=#ffffff][b]%s[/b][/color]" % Lang.t(t)


static func _row(k: String, v: String) -> String:
	return "  [color=#9aa0a6]%s[/color]\t%s" % [Lang.t(k), v]


static func _ok(good: bool, v: String) -> String:
	return "%s  [color=%s]%s[/color]" % [v, "#ffffff" if good else "#e05a4a", 
		Lang.t("正常" if good else "缺失")]


static func _shader_state() -> String:
	var out =  Lang.t("未检测")
	match BodyShaderCheck.result:
		BodyShaderCheck.Result.FULL:
			out = "%s  [color=#ffffff]%s[/color]" % [Lang.t("完整"), Lang.t("正常")]
		BodyShaderCheck.Result.SIMPLE:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("完整版无法绘制，已切换为简化版")
		BodyShaderCheck.Result.SPLIT:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("简化版无法绘制，已切换为分体简化版")
		BodyShaderCheck.Result.LITE:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("分体简化版无法绘制，已切换为精简分体版")
		BodyShaderCheck.Result.HAIR:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("精简分体版无法绘制，已切换为基础版（含五官和头发）")
		BodyShaderCheck.Result.FACE:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("分体简化版无法绘制，已切换为基础版（含五官）")
		BodyShaderCheck.Result.BARE:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("简化版无法绘制，已切换为基础版")
		BodyShaderCheck.Result.NONE:
			out = "[color=#e05a4a]%s[/color]" % Lang.t("身体无法绘制")
		BodyShaderCheck.Result.UNKNOWN:
			out = Lang.t("无法检测")
	if not BodyShaderCheck.failed.is_empty():
		out += "  (%s)" % ", ".join(BodyShaderCheck.failed)
	if CompatGuard.body_next >= 0:
		out += "  → %d (%s)" % [CompatGuard.body_next, Lang.t("下次启动生效")]
	if CompatGuard.body_crashes > 0:
		out += "  [color=#e05a4a]%s %d[/color]" % [Lang.t("编译时闪退"), CompatGuard.body_crashes]
	return out


static func _boot_state() -> String:
	var out =  Lang.t("载入 %.1f 秒") % (float(BootGuard.expected_ms()) / 1000.0)
	if BootGuard.ran > 0 and not CompatGuard.gl_chosen():
		out += "  [color=#e05a4a]%s[/color]" % (Lang.t("曾卡在启动画面，已改用%s") % Lang.t(BootGuard.level_name(BootGuard.ran)))
	return out


static func _gl_note() -> String:
	var r =  CompatGuard.gl_reason
	if CompatGuard.vk_next and CompatGuard.running_gl:
		return "Vulkan (%s)" % Lang.t("下次启动生效")
	if r == "":
		return ""
	var why =  "已选择 OpenGL"
	match r:
		"blast":
			why = "爆炸后曾闪退，已切换为 OpenGL"
		"body":
			why = "身体着色器已降级，已切换为 OpenGL"
		"user":
			why = "已选择 OpenGL"
		_:
			why = "Vulkan 启动失败，已切换为 OpenGL"
	var text =  Lang.t(why)
	if not CompatGuard.running_gl:
		text += " (%s)" % Lang.t("下次启动生效")
	return text


static func _exit_line(line: String) -> String:
	var safe =  line.replace("[", "(").replace("]", ")")
	if line.begins_with("exit "):
		var f =  line.split(" ", false)
		if f.size() >= 7:
			var when  =  Time.get_datetime_string_from_unix_time(int(f[1].to_int() / 1000) + 
				int(Time.get_time_zone_from_system().get("bias", 0)) * 60, true)
			var reason =  int(f[2])
			var bad =  reason in [2, 3, 4, 5, 6, 7, 9]
			return "  [color=%s]%s  %s  status %s  PSS %d MB  RSS %d MB[/color]" % ["#e05a4a" if bad else "#9aa0a6", 
				when , Lang.t(EXIT_REASONS.get(reason, "未知")), f[3], f[5].to_int() / 1024, f[6].to_int() / 1024]
	return "    [color=#9aa0a6]%s[/color]" % safe


static func _blast_state() -> String:
	if CompatGuard.blast_lite:
		return "[color=#e05a4a]%s[/color]  %d" % [Lang.t("爆炸后多次闪退，已切换为精简版"), CompatGuard.blast_crashes]
	if CompatGuard.blast_safe:
		return "[color=#e05a4a]%s[/color]  %d" % [Lang.t("爆炸后曾闪退，已切换为简化版"), CompatGuard.blast_crashes]
	return "%s  [color=#ffffff]%s[/color]" % [Lang.t("完整"), Lang.t("正常")]


static func _filter_state() -> String:
	match FloatFilterCheck.result:
		FloatFilterCheck.Result.FULL:
			return "R32F  [color=#ffffff]%s[/color]" % Lang.t("正常")
		FloatFilterCheck.Result.HALF:
			return "[color=#e05a4a]R16F[/color]"
		FloatFilterCheck.Result.UNKNOWN:
			return Lang.t("无法检测")
	return Lang.t("未检测")


static func _bench_state() -> String:
	var r =  DeviceBench.load_result()
	if not r.has("tier"):
		return Lang.t("未检测")
	return "%s  %s %d  %s %d (%.2f ms)" % [Lang.t(DeviceBench.TIER_NAMES[clampi(int(r.tier), 0, 3)]), 
		Lang.t("处理器"), int(r.cpu), Lang.t("显卡"), int(r.gpu), float(r.get("gpu_ms", 0.0))]


static func _preset_name() -> String:
	var i =  Graphics.preset_of()
	return Graphics.PRESET_NAMES[i] if i >= 0 else "自定义"
