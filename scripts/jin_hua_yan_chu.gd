extends CanvasLayer
# 进化演出层（策划案 v0.18 8.6）：三段式逼真演出（2026-11-27 升级，参考数码宝贝/宝可梦进化 + JoJo 时停灰）
#   第零段 时停（0~5s 全程）：世界冻结（ZhangBen.jin_hua_dong_jie：野鱼/刷鱼/计时全停）+ 全屏去色成冷灰
#       （Gemini T1 着色器，只盖世界不盖 HUD），涟漪从玩家处扩散；玩家周围一圈保留原色，金白不发灰
#   第一段 聚能（0~3.0s）：鱼身发白 + 金边渐起（Yu 挂 T3 着色器）+ 玩家处上升光粒与光晕
#   第二段 亮相（3.0s）：全屏白闪（与 Yu._jin_hua_liang_xiang 换装同一帧）+ T2 爆发 + 镜头震一下 → 形态名浮现
#   第三段 落定：白光衰减、灰屏退去、名字淡出，总长 = 账本 jin_hua_yan_chu_shi_chang（5s）
# 不用 Engine.time_scale（项目从未用过，且会拖住计时器与测试）：冻结走账本开关，各系统自己读
# 玩家在这 5 秒里照常可游动且免伤（Yu.jin_ru_wudi），演出只是盖在世界之上的一张光
# 根节点 process_mode=Always：即使升级三选一在演出末尾弹出暂停，光也能自己走完
# 兼容入口 bo()：无演出标志（直连 jin_hua_wei 的测试/演示台）走旧版轻量闪屏，零回归

const HUAN_ZHUANG_SHI_KE := 3.0  # 白闪时刻：与 yu.gd 的 JIN_HUA_HUAN_ZHUANG_SHI_KE 保持一致
const HUI_QU_SE := 0.9  # 时停灰去色强度（1 = 全灰，留一成让世界还看得出层次）
const HUI_LIU_BAN_JING := 1.5  # 涟漪扩散终点的屏幕 UV 半径（铺满全屏）
const HUI_NIU_QU := 0.03  # 涟漪扭曲强度（T1 上限 0.05）

@onready var bai_shan: ColorRect = $BaiShan
@onready var fen_zhi_guang: ColorRect = $FenZhiGuang
@onready var ming_zi: Label = $MingZi

var _an_mu: ColorRect = null  # 暗幕（代码建：插到最底，平时全透明）
var _shi_jie_guang: Array[Node] = []  # 挂到世界里的临时光效（光粒/光晕），演出收尾统一释放
var _hui: ColorRect = null  # 时停灰（TeXiaoKu 懒建的全屏 ColorRect；非空 = 灰屏正在走）
var _hui_shi_jian := 0.0  # 灰屏已走秒数
var _hui_zong := 0.0  # 本场演出总长（灰屏按它在收尾前退场）


func _ready() -> void:
	_jin_zhi()  # 平时全透明：这是一张"没人进化就看不见"的图层
	ZhangBen.jin_hua_wan_cheng.connect(_on_jin_hua_wan_cheng)
	# 暗幕：建在所有兄弟节点之下（白闪/分支光/名字都压在它上面）
	_an_mu = ColorRect.new()
	_an_mu.color = Color(0.01, 0.03, 0.06, 1.0)  # 深海夜色，不是纯黑
	_an_mu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_an_mu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 建出来就是全透明：上面的 _jin_zhi() 跑在这行之前、此时暗幕还不存在，漏掉的就是它。
	# 不补这一行，暗幕默认 alpha=1，一进 Main 整个世界被盖成黑的（2026-11-27 实机复现修）
	_an_mu.modulate.a = 0.0
	add_child(_an_mu)
	move_child(_an_mu, 0)


func _exit_tree() -> void:
	# 演出层被收走（切场景/测试收卷）：灰屏挂在场景上不随层走，这里补一刀藏掉，别把下一幕盖灰
	if _hui != null and is_instance_valid(_hui):
		_hui.visible = false
		_hui = null


func _jin_zhi() -> void:
	bai_shan.modulate.a = 0.0
	fen_zhi_guang.modulate.a = 0.0
	ming_zi.modulate.a = 0.0
	if _an_mu != null:
		_an_mu.modulate.a = 0.0
	if _hui != null:
		_hui.visible = false  # 灰屏归零（2026-11-27）
		_hui = null


func _on_jin_hua_wan_cheng(jin_hua: JinHua) -> void:
	if jin_hua == null:
		return
	if ZhangBen.jin_hua_yan_chu_zhong:
		_bo_da(jin_hua)  # 真实 gameplay 路径：三段式全屏演出
	else:
		bo(jin_hua)  # 直连路径（测试/演示台）：旧版轻量闪屏


func bo(jin_hua: JinHua) -> void:
	# 轻量演出：公开入口，测试可直接调用（不依赖等真实信号）
	if jin_hua == null:
		return
	_jin_zhi()
	_qing_shi_jie_guang()
	# 白闪：一帧亮起，0.35 秒退干净——先"晃眼"再上主题色
	bai_shan.modulate.a = 0.85
	var bai := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	bai.tween_property(bai_shan, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	# 分支光：东方金 / 西方紫 / 异化青，铺满全屏后随演出一起淡出
	var guang := jin_hua.fen_zhi_guang_se()
	fen_zhi_guang.color = Color(guang.r, guang.g, guang.b, 1.0)
	fen_zhi_guang.modulate.a = guang.a
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fen_zhi_guang, "modulate:a", 0.0, ZhangBen.jin_hua_yan_chu_shi_chang) \
			.set_trans(Tween.TRANS_QUAD)
	# 形态名浮现：0.2 秒亮起 → 停留 1 秒 → 0.5 秒淡出
	_bu_ming_zi(jin_hua)
	var ming := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	ming.tween_property(ming_zi, "modulate:a", 1.0, 0.2)
	ming.tween_interval(1.0)
	ming.tween_property(ming_zi, "modulate:a", 0.0, 0.5)


func _bo_da(jin_hua: JinHua) -> void:
	# 三段式逼真演出：暗幕聚能 → 白闪亮相 → 落定。名字与分支光开场即可见（测试契约）
	if jin_hua == null:
		return
	_jin_zhi()
	_qing_shi_jie_guang()
	var zong := ZhangBen.jin_hua_yan_chu_shi_chang
	# 开场即可见：分支光 0.3 起步（>0，测试读完再爬升）；名字文本就位但透明
	var guang := jin_hua.fen_zhi_guang_se()
	fen_zhi_guang.color = Color(guang.r, guang.g, guang.b, 1.0)
	fen_zhi_guang.modulate.a = guang.a * 0.3
	_bu_ming_zi(jin_hua)
	# 第零段 时停灰（2026-11-27）：涟漪从玩家处铺开，之后每帧由 _process 跟着玩家走
	_kai_hui(zong)
	# 第一段 聚能：暗幕轻压 + 分支光渐起 + 玩家处上升光粒/光晕（鱼身发白由 Yu 挂 T3 着色器）
	var ju := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	ju.tween_property(_an_mu, "modulate:a", 0.22, 0.45).set_trans(Tween.TRANS_SINE)
	ju.parallel().tween_property(fen_zhi_guang, "modulate:a", guang.a, HUAN_ZHUANG_SHI_KE) \
			.set_trans(Tween.TRANS_SINE)
	_bu_shi_jie_guang(jin_hua, zong)
	# 第二段 亮相：HUAN_ZHUANG_SHI_KE 时全屏白闪（Yu 在同一帧换装），名字浮现
	var liang := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	liang.tween_interval(HUAN_ZHUANG_SHI_KE)
	liang.tween_callback(_bai_shan_bo)
	liang.tween_property(ming_zi, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_QUAD)
	liang.tween_interval(1.0)
	liang.tween_property(ming_zi, "modulate:a", 0.0, 0.5)
	# 第三段 落定：白闪衰减、分支光收一半再淡出、暗幕抬起，演出结束整层归零
	var luo := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	luo.tween_interval(HUAN_ZHUANG_SHI_KE)
	luo.tween_callback(_bai_shan_luo.bind(zong - HUAN_ZHUANG_SHI_KE))


func _bai_shan_bo() -> void:
	# 白闪起：亮到 0.9（Yu 同帧换装，modulate 顶到 2.2 白）+ 镜头震一下（2026-11-27）
	bai_shan.modulate.a = 0.9
	var zhu := get_parent()
	if zhu != null and zhu.has_method(&"zhen_ping"):
		zhu.call(&"zhen_ping", 9.0, 0.28)


func _kai_hui(zong: float) -> void:
	# 时停灰开场：拿全屏 ColorRect，计时归零；真正的参数每帧在 _process 里按时间算
	_hui = TeXiaoKu.shi_ting_hui_ju()
	_hui_shi_jian = 0.0
	_hui_zong = zong


func _process(delta: float) -> void:
	# 时停灰逐帧驱动（演出层是 Always，三选一弹窗暂停时也能走完）：
	#   0~0.45s 去色升满；涟漪 0.7s 铺满、扭曲 0.8s 内收平；收尾前 0.6s 去色退干净
	#   涟漪中心 = 玩家屏幕位置（玩家游走灰圈跟着走）；中心保留原色的半径随体长，换装后放大罩住 T2 爆发
	if _hui == null:
		return
	if not is_instance_valid(_hui):
		_hui = null
		return
	_hui_shi_jian += delta
	var t := _hui_shi_jian
	var wan := get_tree().get_first_node_in_group("player") as Node2D
	var zhong := Vector2(0.5, 0.5)
	var bao := 90.0
	if wan != null and is_instance_valid(wan):
		zhong = TeXiaoKu.shi_ting_hui_ju_biao(self, wan.global_position)
		var bei := 2.2 if t >= HUAN_ZHUANG_SHI_KE else 1.0
		bao = maxf(90.0, TeXiaoKu.ti_kuan(wan) * bei * TeXiaoKu.shi_ting_hui_bian_huan_bei(self))
	var jin := clampf(t / 0.45, 0.0, 1.0)
	var tui := clampf((t - (_hui_zong - 0.6)) / 0.6, 0.0, 1.0)
	TeXiaoKu.shi_ting_hui_she(_hui, HUI_QU_SE * jin * (1.0 - tui),
			clampf(t / 0.7, 0.0, HUI_LIU_BAN_JING) * HUI_LIU_BAN_JING,
			HUI_NIU_QU * (1.0 - clampf((t - 0.2) / 0.6, 0.0, 1.0)), zhong, bao)
	if tui >= 1.0:
		_hui.visible = false
		_hui = null


func _bai_shan_luo(sheng: float) -> void:
	# 白闪落 + 收尾：白光 0.5s 退、分支光先收一半再淡出、暗幕抬起；最后整层归零
	var luo := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	luo.tween_property(bai_shan, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_QUAD)
	luo.parallel().tween_property(fen_zhi_guang, "modulate:a", 0.0, maxf(0.1, sheng - 0.3)) \
			.set_trans(Tween.TRANS_QUAD).set_delay(0.4)
	luo.parallel().tween_property(_an_mu, "modulate:a", 0.0, maxf(0.1, sheng - 0.2)) \
			.set_trans(Tween.TRANS_QUAD).set_delay(0.6)
	luo.tween_interval(maxf(0.1, sheng))
	luo.tween_callback(_jin_zhi)


func _bu_ming_zi(jin_hua: JinHua) -> void:
	# 形态名与分支配色：文本开场就位（测试立即读），透明度交给各段 tween
	ming_zi.text = "进化 · " + jin_hua.ming_zi
	ming_zi.add_theme_color_override("font_color", jin_hua.fen_zhi_se())


func _bu_shi_jie_guang(jin_hua: JinHua, zong: float) -> void:
	# 聚能段的世界光效：玩家脚下径向光晕 + 上升光粒。挂到玩家父节点（世界坐标随鱼走），
	# 演出结束统一释放（_qing_shi_jie_guang）；测试收卷时层被 free，光效由父节点随场清
	var wan_jia := get_tree().get_first_node_in_group("player")
	if wan_jia == null or not is_instance_valid(wan_jia) or wan_jia.get_parent() == null:
		return
	var se := jin_hua.fen_zhi_guang_se()
	# 径向光晕：白心金晕，加色混合，随体型放大
	var tian := Gradient.new()
	tian.set_color(0, Color(1.0, 0.97, 0.85, 0.85))
	tian.set_color(1, Color(se.r, se.g, se.b, 0.0))
	var tie := GradientTexture2D.new()
	tie.gradient = tian
	tie.fill = GradientTexture2D.FILL_RADIAL
	tie.fill_from = Vector2(0.5, 0.5)
	tie.fill_to = Vector2(0.5, 0.0)
	tie.width = 256
	tie.height = 256
	var yun := Sprite2D.new()
	yun.texture = tie
	yun.material = CanvasItemMaterial.new()
	(yun.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	yun.global_position = wan_jia.global_position
	yun.scale = Vector2.ONE * maxf(1.5, wan_jia.scale.x * 3.0)
	wan_jia.get_parent().add_child(yun)
	_shi_jie_guang.append(yun)
	# 上升光粒：从鱼身处向上飘的小光点（聚能感的主要来源）
	var li := CPUParticles2D.new()
	li.amount = 26
	li.lifetime = 1.3
	li.one_shot = false
	li.emitting = true
	li.direction = Vector2.UP
	li.spread = 28.0
	li.gravity = Vector2(0, -220)
	li.initial_velocity_min = 60.0
	li.initial_velocity_max = 160.0
	li.scale_amount_min = 2.0
	li.scale_amount_max = 5.0
	li.color = Color(1.0, 0.95, 0.8, 0.9)
	li.global_position = wan_jia.global_position
	wan_jia.get_parent().add_child(li)
	_shi_jie_guang.append(li)
	# 演出结束停发并释放（tween 挂本层：层常驻，回调一定可达；释放前再验一遍有效性）
	var shou := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	shou.tween_interval(zong)
	shou.tween_callback(_qing_shi_jie_guang)


func _qing_shi_jie_guang() -> void:
	# 释放世界光效：先停发再排队释放（光粒可能正飘着，直接 queue_free 即可）
	for guang in _shi_jie_guang:
		if guang != null and is_instance_valid(guang):
			if guang is CPUParticles2D:
				(guang as CPUParticles2D).emitting = false
			guang.queue_free()
	_shi_jie_guang.clear()
