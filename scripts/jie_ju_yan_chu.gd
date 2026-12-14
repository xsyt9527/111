class_name JieJuYanChu
extends CanvasLayer
# 结局画面（2026-11-29 机械船独立遭遇，批次 16 加终局航母，批次 38 加双出口）：
# 猎杀舰沉没 → 胜利 + 制作人员表。不切场景：盖一层 CanvasLayer（层级 100、常驻处理），世界在后面暂停。
# 批次 38：滚完亮两个按钮——「结束游戏（原结局）」发 guan_bi（Main 解锁世界），
# 「进入无尽模式」发 jin_ru_wu_jin（Main 收结局、解锁世界并启动无尽船潮 WuJinChao）

signal guan_bi  # 用户点了「结束游戏（原结局）」：Main 负责解锁世界、恢复刷鱼、补发沉船奖励
signal jin_ru_wu_jin  # 批次 38：用户点了「进入无尽模式」：Main 负责解锁世界 + 横幅「无尽海域开启」+ 船潮上岗

const GUN_DONG_SHI_CHANG := 14.0  # 制作人员表滚完一遍的秒数
const ZHI_ZUO_MING_DAN: Array[String] = [
	"深海食纪",
	"",
	"出品 · 新游戏001",
	"",
	"玩法与系统设计",
	"像素美术与程序特效",
	"音乐与音效设计",
	"关卡与生态数值",
	"",
	"AI 协作开发 · TRAE（GLM）",
	"",
	"特别鸣谢",
	"深海里的每一条鱼",
	"以及——屏幕前的你",
]

var _ji_xu_an_niu: Button
var _wu_jin_an_niu: Button  # 批次 38：「进入无尽模式」第二出口
var _gun_dong_tween: Tween
var _ming_dan: VBoxContainer


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_tree().paused = true
	_bo_gun_dong()


func _build() -> void:
	var gen: Control = Control.new()
	gen.name = "Gen"
	gen.set_anchors_preset(Control.PRESET_FULL_RECT)
	gen.mouse_filter = Control.MOUSE_FILTER_STOP  # 点击空白处 = 快进到结尾
	gen.gui_input.connect(_on_gen_input)
	add_child(gen)

	var hei: ColorRect = ColorRect.new()
	hei.set_anchors_preset(Control.PRESET_FULL_RECT)
	hei.color = Color(0.02, 0.04, 0.10, 0.88)
	gen.add_child(hei)

	# 胜利标题（顶部通栏，水平居中）
	_jia_hang(gen, "胜 利", 84, 96, Color(1.0, 0.92, 0.55))
	_jia_hang(gen, "四艘机械船全部沉没，深海重归寂静", 26, 208, Color(0.75, 0.88, 1.0))
	_jia_hang(gen, _zhan_ji_wen(), 22, 262, Color(0.65, 0.80, 0.75))

	# 制作人员表滚动窗：顶部 330、底部留 130 给按钮
	var chuang: Control = Control.new()
	chuang.name = "Chuang"
	chuang.anchor_left = 0.0
	chuang.anchor_right = 1.0
	chuang.anchor_top = 0.0
	chuang.anchor_bottom = 1.0
	chuang.offset_top = 330.0
	chuang.offset_bottom = -130.0
	chuang.clip_contents = true
	chuang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gen.add_child(chuang)

	_ming_dan = VBoxContainer.new()
	_ming_dan.name = "MingDan"
	_ming_dan.position = Vector2(0, 700.0)  # 从窗底起步向上滚
	chuang.add_child(_ming_dan)
	for ju in ZHI_ZUO_MING_DAN.size():
		var hang: Label = Label.new()
		hang.text = ZHI_ZUO_MING_DAN[ju]
		hang.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hang.add_theme_font_size_override("font_size", 24 if ju == 0 else 19)
		hang.add_theme_color_override("font_color",
				Color(1.0, 0.92, 0.55) if ju == 0 else Color(0.82, 0.90, 0.95))
		_ming_dan.add_child(hang)

	# 批次 38：滚完（或点击快进）后亮两个按钮——左「结束游戏（原结局）」右「进入无尽模式」
	# 原「继续遨游」单按钮拆成双出口；变量名 _ji_xu_an_niu 保留（既有测试与 Main 接线都认它）
	_ji_xu_an_niu = Button.new()
	_ji_xu_an_niu.text = "结束游戏（原结局）"
	_ji_xu_an_niu.add_theme_font_size_override("font_size", 22)
	_ji_xu_an_niu.custom_minimum_size = Vector2(260, 64)
	_ji_xu_an_niu.anchor_left = 0.5
	_ji_xu_an_niu.anchor_right = 0.5
	_ji_xu_an_niu.anchor_top = 1.0
	_ji_xu_an_niu.anchor_bottom = 1.0
	_ji_xu_an_niu.offset_left = -280.0
	_ji_xu_an_niu.offset_right = -20.0
	_ji_xu_an_niu.offset_top = -110.0
	_ji_xu_an_niu.offset_bottom = -46.0
	_ji_xu_an_niu.visible = false
	_ji_xu_an_niu.pressed.connect(_on_ji_xu)
	gen.add_child(_ji_xu_an_niu)

	_wu_jin_an_niu = Button.new()
	_wu_jin_an_niu.name = "JinRuWuJin"
	_wu_jin_an_niu.text = "进入无尽模式"
	_wu_jin_an_niu.add_theme_font_size_override("font_size", 22)
	_wu_jin_an_niu.custom_minimum_size = Vector2(260, 64)
	_wu_jin_an_niu.anchor_left = 0.5
	_wu_jin_an_niu.anchor_right = 0.5
	_wu_jin_an_niu.anchor_top = 1.0
	_wu_jin_an_niu.anchor_bottom = 1.0
	_wu_jin_an_niu.offset_left = 20.0
	_wu_jin_an_niu.offset_right = 280.0
	_wu_jin_an_niu.offset_top = -110.0
	_wu_jin_an_niu.offset_bottom = -46.0
	_wu_jin_an_niu.visible = false
	_wu_jin_an_niu.pressed.connect(_on_jin_wu_jin)
	gen.add_child(_wu_jin_an_niu)


func _jia_hang(gen: Control, wen: String, zi_hao: int, ding_bu: float, yan: Color) -> void:
	# 顶部通栏居中标签：锚点横贯全宽，offset_top 定纵向位置
	var hang: Label = Label.new()
	hang.text = wen
	hang.anchor_left = 0.0
	hang.anchor_right = 1.0
	hang.offset_top = ding_bu
	hang.offset_bottom = ding_bu + float(zi_hao) + 8.0
	hang.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hang.add_theme_font_size_override("font_size", zi_hao)
	hang.add_theme_color_override("font_color", yan)
	gen.add_child(hang)


func _zhan_ji_wen() -> String:
	return "击沉 3/3 · 等级 Lv.%d · 本局吞噬 %d 条" % [
		ZhangBen.deng_ji, ZhangBen.ben_ju_tun_chi_shu]


func _bo_gun_dong() -> void:
	# 名单从窗底滚到顶：滚完（或用户点击快进）后亮出「继续遨游」
	if _ming_dan == null:
		_tiao_guo()
		return
	_gun_dong_tween = create_tween()
	_gun_dong_tween.set_trans(Tween.TRANS_LINEAR)
	_gun_dong_tween.tween_property(_ming_dan, "position:y",
			-_ming_dan.get_combined_minimum_size().y, GUN_DONG_SHI_CHANG)
	_gun_dong_tween.finished.connect(_tiao_guo)


func _tiao_guo() -> void:
	# 快进/滚完：直接停表，亮出「结束游戏 / 进入无尽模式」双按钮
	if _gun_dong_tween != null and _gun_dong_tween.is_valid():
		_gun_dong_tween.kill()
	if _ji_xu_an_niu != null and is_instance_valid(_ji_xu_an_niu):
		_ji_xu_an_niu.visible = true
		_ji_xu_an_niu.grab_focus()
	if _wu_jin_an_niu != null and is_instance_valid(_wu_jin_an_niu):
		_wu_jin_an_niu.visible = true  # 批次 38：第二出口同步亮出


func _on_gen_input(shi_jian: InputEvent) -> void:
	if shi_jian is InputEventMouseButton and shi_jian.pressed:
		_tiao_guo()


func _on_ji_xu() -> void:
	# 「结束游戏（原结局）」：走原胜利结局收尾（Main 解锁世界 + 补发奖励 + 世界继续自由游）
	YinXiang.fang(&"an_niu")
	guan_bi.emit()
	get_tree().paused = false
	queue_free()


func _on_jin_wu_jin() -> void:
	# 批次 38：「进入无尽模式」——结局收起，Main 解锁世界并启动无尽船潮（世界照样先解锁）
	YinXiang.fang(&"an_niu")
	jin_ru_wu_jin.emit()
	get_tree().paused = false
	queue_free()
