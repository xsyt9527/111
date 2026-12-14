extends CanvasLayer
# 批次 40（2026-12-05）连击系统：连续进食计数 + 经验倍率档位（Hungry Shark combo 式）。
# 连续吞鱼计数：4 秒内继续吃连击 +1，超窗清零；死亡/结算清零（挂账本 si_wang/ju_jie_shu）。
# 经验倍率查 DANG_WEI 档位表（写死常量便于测试断言，取「满足的最高档」），
# 由 zhang_ben.gd jia_jing_yan 统一乘算：基础 fen × 连击倍率 × 商店「贪婪消化」倍率，取整一次。
# 启用口径：只有真局（Main.tscn 本体运行）调 kai_qi() 才启用——未启用时计数与倍率全关
# （倍率恒 1.0），测试夹具 set_script 装配的假主场景与 --script 纯逻辑测试行为与旧版一致。
# HUD：屏幕中下方一枚醒目标签，随连击跳动放大回落，超窗/清零即隐（醒目但短暂）。
# 演出期间 Main._qie_huan_hud 喊 she_ke_jian 一起藏。

signal lian_ji_bian_hua(lian: int, bei_lv: float)   # 连击数/倍率变了：HUD 刷新 + 任务板「连击达到 N」推进
signal dang_wei_sheng_ji(dang: int, bei_lv: float)  # 新档位达成：Main 播横幅，珍珠小奖励在内部入账

const CHUANG_KOU := 4.0       # 连击窗口（秒）：4 秒内继续吃才续上，超窗清零（商店「连击时钟」在此基础上加）
const MEI_DANG_ZHEN_ZHU := 2  # 每达成一个新档位的珍珠小奖励（走 ZhenZhu 唯一收口入账）
const SHANG_DIAN := preload("res://scripts/shang_dian.gd")  # 批次 55：连击时钟窗口加成的纯换算（无循环依赖）
const DANG_WEI: Array = [     # 档位表 [连击数, 经验倍率]：写死便于测试断言；查表取满足的最高档
	[5, 1.1],
	[10, 1.2],
	[20, 1.3],
	[35, 1.5],
	[50, 2.0],
]

var qi_yong := false         # 启用开关：真局 kai_qi() 置真；未启用计数与倍率全关（旧测试零影响）
var dang_qian_lian := 0      # 当前连击数
var _chuang_sheng_yu := 0.0  # 连击窗口剩余秒数（>0 = 连击有效中）
var _zui_gao_dang := -1      # 本局已达成最高档位下标（同一档不重复发珍珠）
var shi_dong := false        # 测试钩子：true 时 _process 不自动走表，时间由 geng_xin 手动喂
var _biao_qian: Label = null  # HUD 标签（_ready 程序化构建）


func _ready() -> void:
	# 与账本同节奏：树暂停（升级三选一/技能时停）时连击窗口一起停表
	process_mode = Node.PROCESS_MODE_PAUSABLE
	layer = 5
	visible = false
	# 死亡/结算清零（批次 40 需求③）：账本广播；无接收者时发射零开销
	ZhangBen.si_wang.connect(chong_zhi)
	ZhangBen.ju_jie_shu.connect(func(_jie_guo: int) -> void: chong_zhi())
	_jian_hud()


func kai_qi() -> void:
	# 真局入口（Main.tscn _ready）：启用 + 复位 + 露出 HUD
	qi_yong = true
	chong_zhi()
	visible = true


func guan_bi() -> void:
	# 切场景/回主菜单：关闭并藏起（数据等下次 kai_qi 复位）
	qi_yong = false
	visible = false


func chong_zhi() -> void:
	# 清零：死亡/结算/新一局共用（档位奖励也重置，新一局重新起算）
	dang_qian_lian = 0
	_chuang_sheng_yu = 0.0
	_zui_gao_dang = -1
	_shua_xin_hud()


func ji_yi_kou() -> void:
	# 吞一口（yu.gd _chi_diao 唯一调用点）：连击 +1 并续窗；未启用静默跳过
	if not qi_yong:
		return
	dang_qian_lian += 1
	_chuang_sheng_yu = chuang_kou_shi_chang()  # 批次 55：连击时钟——窗口按商店等级加长（0~+2 秒）
	var dang := dang_wei_suo_yin(dang_qian_lian)
	if dang > _zui_gao_dang:
		_zui_gao_dang = dang
		# 高连击珍珠小奖励：每达成一个新档位 +2（入账走 ZhenZhu；不在树时静默跳过）
		var zhen := get_node_or_null("/root/ZhenZhu")
		if zhen != null:
			zhen.bi_diao(MEI_DANG_ZHEN_ZHU)
		dang_wei_sheng_ji.emit(int(DANG_WEI[dang][0]), float(DANG_WEI[dang][1]))
	lian_ji_bian_hua.emit(dang_qian_lian, dang_qian_bei_lv())
	# 批次 44：单局连击成就检查（跨局一次性珍珠奖励；不在树时静默跳过）
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		cun.jian_cha_lian_ji_cheng_jiu(dang_qian_lian)
	_shua_xin_hud()


func geng_xin(delta: float) -> void:
	# 窗口倒数：超窗清零并广播（任务板/HUD 跟着刷新）
	if not qi_yong or _chuang_sheng_yu <= 0.0:
		return
	_chuang_sheng_yu -= delta
	if _chuang_sheng_yu <= 0.0:
		_chuang_sheng_yu = 0.0
		dang_qian_lian = 0
		lian_ji_bian_hua.emit(0, 1.0)
		_shua_xin_hud()


func _process(delta: float) -> void:
	if shi_dong:
		return  # 测试钩子：时间由 geng_xin 手动喂，确定性断言
	geng_xin(delta)


func dang_qian_bei_lv() -> float:
	# 当前经验倍率：未启用/零连击恒 1.0（旧测试与不启用场景行为与旧版逐位一致）
	if not qi_yong:
		return 1.0
	return bei_lv_for(dang_qian_lian)


func she_ke_jian(ke_jian: bool) -> void:
	# Main._qie_huan_hud：演出期间随 HUD 一起藏；露出时仍受启用开关约束
	visible = qi_yong and ke_jian


# ---------- 纯静态换算（测试直接断言） ----------

static func dang_wei_suo_yin(lian: int) -> int:
	# 满足的最高档位下标（0 连击/未达 5 → -1 无档）
	var suo_yin := -1
	for i in DANG_WEI.size():
		if lian >= int(DANG_WEI[i][0]):
			suo_yin = i
	return suo_yin


static func chuang_kou_shi_chang() -> float:
	# 批次 55：连击窗口总时长（秒）= 基础 CHUANG_KOU + 商店「连击时钟」+0.5 秒/级（封顶 +2 秒）
	# 只在真局启用路径（ji_yi_kou）调用——--script 纯逻辑测试不走这里，无 Autoload 依赖风险
	return CHUANG_KOU + SHANG_DIAN.lian_ji_chuang_kou_jia()


static func bei_lv_for(lian: int) -> float:
	# 连击数 → 经验倍率：取满足的最高档；0 连击/未达 5 → 1.0
	var suo_yin := dang_wei_suo_yin(lian)
	if suo_yin < 0:
		return 1.0
	return float(DANG_WEI[suo_yin][1])


# ---------- HUD（程序化：中下方一枚标签，醒目但短暂） ----------

func _jian_hud() -> void:
	_biao_qian = Label.new()
	_biao_qian.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_biao_qian.offset_left = -180.0
	_biao_qian.offset_right = 180.0
	_biao_qian.offset_top = 150.0
	_biao_qian.offset_bottom = 196.0
	_biao_qian.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_biao_qian.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_biao_qian.add_theme_font_size_override("font_size", 30)
	_biao_qian.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_biao_qian.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.0, 0.9))
	_biao_qian.add_theme_constant_override("outline_size", 8)
	_biao_qian.visible = false
	add_child(_biao_qian)


func _shua_xin_hud() -> void:
	if _biao_qian == null:
		return
	var you_xiao := qi_yong and dang_qian_lian > 0
	_biao_qian.visible = you_xiao
	if not you_xiao:
		return
	_biao_qian.text = "连击 ×%d  经验倍率 ×%.1f" % [dang_qian_lian, bei_lv_for(dang_qian_lian)]
	# 跳动反馈：放大一下回落（醒目但短暂；不在树/无 HUD 引用时跳过）
	_biao_qian.pivot_offset = _biao_qian.size / 2.0
	_biao_qian.scale = Vector2(1.25, 1.25)
	var tiao := create_tween()
	tiao.tween_property(_biao_qian, "scale", Vector2.ONE, 0.18)
