class_name WuJinJieJu
extends CanvasLayer
# 批次 38 无尽终局画面：无尽中死亡 = 真正结局（胜利结局画面的变体）。
# ZhangBen.shou_shang 已把结局改写 SI_WANG 并广播结算（成就/战绩照常入账）；
# 这里盖层展示本次无尽统计：止步层数 / 击沉机械船数 / 无尽存活时长，
# 以及 CunDang 跨局最高层数（死亡时已随打随记写入存档）。
# 「查看结算」→ 解冻 → 切结算页（玩家照常重开/换形态/回主界面）。

signal cha_kan_jie_suan  # 按下「查看结算」：本类自己切场景，信号留给测试监听

const JIE_SUAN_CHANGJING := "res://scenes/JieSuan.tscn"

var ceng := 0                # 止步层数（WuJinChao 注入）
var ji_sha_chuan := 0        # 本次无尽击沉机械船数
var wu_jin_shi_chang := 0.0  # 无尽存活时长（秒 = 局内时钟差）


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	get_tree().paused = true  # 世界冻结：终局画面盖住残局
	YinXiang.fang(&"si_wang")  # 死亡低音（结算页会再播页面音，这里先给终局定调）


func _build() -> void:
	var gen: Control = Control.new()
	gen.name = "Gen"
	gen.set_anchors_preset(Control.PRESET_FULL_RECT)
	gen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(gen)

	var hei: ColorRect = ColorRect.new()
	hei.set_anchors_preset(Control.PRESET_FULL_RECT)
	hei.color = Color(0.02, 0.04, 0.10, 0.9)
	gen.add_child(hei)

	# 顶部通栏：标题 + 统计行（结构仿 JieJuYanChu，标题文案换成无尽终局）
	_jia_hang(gen, "无尽终局", 72, 88, Color(1.0, 0.55, 0.45))
	_jia_hang(gen, "无尽海域收回了它的猎手", 24, 190, Color(0.75, 0.88, 1.0))
	_jia_hang(gen, "止步无尽第 %d 层 ｜ 击沉机械船 %d 艘" % [ceng, ji_sha_chuan],
			24, 238, Color(0.90, 0.90, 0.90))
	_jia_hang(gen, "无尽存活 %s ｜ 历史最高：第 %d 层" % [
			ZhangBen.ge_shi_shi_jian(wu_jin_shi_chang), CunDang.wu_jin_zui_gao_ceng],
			20, 286, Color(0.65, 0.80, 0.75))

	# 「查看结算」按钮（底部居中，仿原结局按钮锚点）
	var an_niu := Button.new()
	an_niu.name = "ChaKanJieSuan"
	an_niu.text = "查看结算"
	an_niu.add_theme_font_size_override("font_size", 26)
	an_niu.custom_minimum_size = Vector2(260, 64)
	an_niu.anchor_left = 0.5
	an_niu.anchor_right = 0.5
	an_niu.anchor_top = 1.0
	an_niu.anchor_bottom = 1.0
	an_niu.offset_left = -130.0
	an_niu.offset_right = 130.0
	an_niu.offset_top = -110.0
	an_niu.offset_bottom = -46.0
	an_niu.pressed.connect(_on_cha_kan)
	gen.add_child(an_niu)


func _jia_hang(gen: Control, wen: String, zi_hao: int, ding_bu: float, yan: Color) -> void:
	# 顶部通栏居中标签：与 JieJuYanChu._jia_hang 同一份写法（变体口径）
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


func _on_cha_kan() -> void:
	# 解冻 → 切结算页：死亡结算（战绩/成就）已由 ZhangBen 广播时入账，页面照常展示
	YinXiang.fang(&"an_niu")
	cha_kan_jie_suan.emit()
	get_tree().paused = false
	get_tree().change_scene_to_file(JIE_SUAN_CHANGJING)
