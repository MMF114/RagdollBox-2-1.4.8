class_name VersionNotice
extends RefCounted

const OLD =  Color(0.95, 0.45, 0.35)


static func open(parent: Node) -> UIDialog:
	var old =  NetNews.outdated()
	var d =  UIDialog.new("发现新版本" if old else "版本信息")
	var mine =  NetNews.version()
	d.row("当前版本", mine if mine != "" else "—").auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var state =  NetNews.status_text() if NetNews.settled() else "检查中"
	d.row("状态", state, status_color())
	if NetNews.latest != "" and NetNews.status != "latest":
		d.row("最新版本", NetNews.latest).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	d.row("构建", NetBuild.label(), UIStyle.TEXT_DIM).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var note =  NetNews.note_text()
	if old and note != "":
		d.text(note, 18, UIStyle.TEXT, true)
	if old and NetNews.url != "":
		d.add_button("前往下载", func() -> void : OS.shell_open(NetNews.url), true)
	d.add_button("确定", d.dismiss, not old or NetNews.url == "")
	parent.add_child(d)
	return d


static func status_color() -> Color:
	match NetNews.status:
		"outdated":
			return OLD
		"beta", "internal", "latest":
			return Color.WHITE
	return UIStyle.TEXT_DIM
