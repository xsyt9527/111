extends Node2D
# 珍珠矿（批次 41）：祖海九宫每海区随机刷 1~2 个的可开采节点
# 咬破/撞击开采：累计咬 KOU_KAI_CAI 口破裂，掉 DI_XIAN~SHANG_XIAN 颗珍珠走 ZhenZhu 入账；
# 破开后进冷却（当场一次性采空 → KUANG_LENGQUE 秒后重生），冷却期禁用咬击判定。
# 视觉批次 57：矿体贴图（完整/碎裂两态）优先，贴图缺失回退程序绘制（矿壳 + 珍珠簇）；开采特效走 te_xiao_ku 爆裂。

const DI_XIAN := 3.0  # 珍珠掉落下限
const SHANG_XIAN := 8.0  # 珍珠掉落上限
const KOU_KAI_CAI := 2  # 咬破所需口数（撞击开采同口径：撞一下算一口）
const KUANG_LENGQUE := 45.0  # 采空后的冷却重生时间（秒）
const KUANG_BAN_JING := 34.0  # 矿体碰撞/视觉半径（像素）
# 批次 57：矿体专属贴图（完整/碎裂两态，128px 透明底）；加载失败回退原程序绘制，不炸
const KUANG_TU := "res://assets/sucai/chang_jing/zhen_zhu_kuang.png"
const KUANG_SUI_TU := "res://assets/sucai/chang_jing/zhen_zhu_kuang_sui.png"

var yi_yao_kou := 0  # 已咬口数
var leng_que_sheng_yu := 0.0  # 冷却剩余（>0 = 采空中，不可咬）
var qiang_zhi_diao_luo := -1.0  # 测试钩子：>=0 时用这个数量替代随机掷（沿用随机事件宝箱口径）
var diao_luo_shi_jian := 0  # 最近一次开采掉的珍珠数（测试观察用）
var su_tou_zhen_zhu := false  # 开采账目是否走完（入账成功置 true）
var hai_qu_pian := -1  # 批次 44：所在海区 pian（qu_yu_wu_guan 布点写入；测试直建默认 -1 无加成）
var tixing := 2.0  # 体型当量：玩家咬击扫描取 float(get("tixing"))（yu.gd:3158），矿不参与吞食比较

var panding_qu: Area2D = null  # 咬击判定圈：_hua_kuang 建好后赋引用（@onready 取不到动态创建的子节点）
var _tie: Texture2D = null       # 批次 57：完整态贴图（null = 回退程序绘制）
var _sui_tie: Texture2D = null   # 批次 57：碎裂态贴图（null = 开采不播碎裂残骸）


func _ready() -> void:
	add_to_group(&"zhen_zhu_kuang")
	# 批次 57：矿体专属贴图（完整/碎裂两态，128px 透明底）；加载失败回退原程序绘制，不炸
	if ResourceLoader.exists(KUANG_TU):
		_tie = load(KUANG_TU) as Texture2D
	if ResourceLoader.exists(KUANG_SUI_TU):
		_sui_tie = load(KUANG_SUI_TU) as Texture2D
	_hua_kuang()


func _process(delta: float) -> void:
	geng_xin(delta)


func geng_xin(delta: float) -> void:
	# 冷却倒计时：可由 _process 驱动，测试也可手动喂 delta（时序无关原则）
	if leng_que_sheng_yu <= 0.0:
		return
	leng_que_sheng_yu = maxf(0.0, leng_que_sheng_yu - delta)
	if leng_que_sheng_yu <= 0.0:
		yi_yao_kou = 0
		visible = true
		panding_qu.monitoring = true
		panding_qu.monitorable = true


func qu_dian(_bu: String = "shen") -> Vector2:
	# 咬击契约：目标点（对准矿心咬）；部位参数与宝箱同款收下忽略
	return global_position


func shou_dao_yao_ji(_liang: float, _lai_yuan = null, _bu := "shen") -> void:
	# 咬击契约：矿不吃伤害数值，只累计口数；冷却期不受理
	if leng_que_sheng_yu > 0.0:
		return
	yi_yao_kou += 1
	if yi_yao_kou >= KOU_KAI_CAI:
		kai_cai(_lai_yuan)


func kai_cai(_shui = null) -> void:
	# 破裂开采：掷 3~8 颗珍珠入账 → 爆裂特效 → 进冷却消失
	var shu := diao_luo_shu()
	diao_luo_shi_jian = shu
	ZhenZhu.jia_shu(shu)
	# 批次 44：跨局开矿计数（成就 kai_kuang_10；不在树时静默跳过）
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		cun.ji_lei_ji_kai_kuang(1)
	su_tou_zhen_zhu = true
	if get_parent() != null:
		TeXiaoKu.bo_fan_kui(&"bao_lie", get_parent(), global_position, self)
	# 批次 57：碎裂态——先换碎裂贴图，并在原地留一具 0.6 秒淡出的碎裂残骸（矿体本体契约不变：立即隐藏）
	if _sui_tie != null and get_parent() != null:
		var can_hai := Sprite2D.new()
		can_hai.texture = _sui_tie
		can_hai.scale = Vector2.ONE * (2.0 * KUANG_BAN_JING / float(_sui_tie.get_width()))
		can_hai.global_position = global_position
		can_hai.z_index = z_index - 1
		get_parent().add_child(can_hai)
		var tui := can_hai.create_tween()
		tui.tween_property(can_hai, "modulate:a", 0.0, 0.6)
		tui.tween_callback(can_hai.queue_free)
	leng_que_sheng_yu = KUANG_LENGQUE
	visible = false
	panding_qu.monitoring = false
	panding_qu.monitorable = false


func diao_luo_shu() -> int:
	# 珍珠掉落量：3~8 颗；测试钩子 qiang_zhi_diao_luo >= 0 时直取（宝箱同款口径）
	# 批次 44：图鉴集齐所在海区 → 产量 +1（CunDang.HAI_QU_KUANG_JIA，yi_ling_hai_qu 判定）
	# 批次 46：每日挑战「矿脉丰收」产量 ×2（非挑战局恒 1.0，四舍五入后与原值逐位一致）
	# 批次 55：商店「矿脉感应」产量 +1/级（0~3，与海区集齐/每日词缀叠加；补批次 53 一致性缺口）
	var jia := 0
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		if hai_qu_pian >= 0 and cun.yi_ling_hai_qu.has(hai_qu_pian):
			jia = int(cun.HAI_QU_KUANG_JIA)
		var deng_biao = cun.get("shang_dian_deng_ji")
		if deng_biao is Dictionary:
			jia += mini(int(deng_biao.get(&"kuang_mai_gan_ying", 0)), 3)  # 封顶 3 与商品表 zui_duo 同步
	var ji_shu := 0
	if qiang_zhi_diao_luo >= 0.0:
		ji_shu = int(qiang_zhi_diao_luo) + jia
	else:
		ji_shu = randi_range(int(DI_XIAN), int(SHANG_XIAN)) + jia
	return int(round(float(ji_shu) * MeiRiTiaoZhan.kuang_chan_bei()))


func _hua_kuang() -> void:
	# 批次 57：贴图优先（完整态）——128px 原图缩放对齐原占位直径 2×KUANG_BAN_JING=68px；
	# 贴图缺失回退原程序绘制（深灰矿壳 + 珍珠簇）
	if _tie != null:
		var tie := Sprite2D.new()
		tie.name = "KuangTie"
		tie.texture = _tie
		tie.scale = Vector2.ONE * (2.0 * KUANG_BAN_JING / float(_tie.get_width()))
		tie.z_index = -2
		add_child(tie)
	else:
		var kuang_ke := Polygon2D.new()
		kuang_ke.name = "KuangKe"
		kuang_ke.polygon = _yuan_ding(Vector2.ZERO, KUANG_BAN_JING, 14)
		kuang_ke.color = Color(0.32, 0.34, 0.38)
		kuang_ke.z_index = -2
		add_child(kuang_ke)
		var zhen_zhu := Polygon2D.new()
		zhen_zhu.name = "ZhenZhuShan"
		zhen_zhu.polygon = _yuan_ding(Vector2(0, -KUANG_BAN_JING * 0.35), KUANG_BAN_JING * 0.45, 12)
		zhen_zhu.color = Color(0.95, 0.93, 0.88, 0.95)
		zhen_zhu.z_index = -1
		add_child(zhen_zhu)
		var ya_kou := Polygon2D.new()
		ya_kou.name = "YaKou"
		ya_kou.polygon = _yuan_ding(Vector2.ZERO, KUANG_BAN_JING * 0.55, 10)
		ya_kou.color = Color(0.18, 0.2, 0.24)
		ya_kou.z_index = -1
		add_child(ya_kou)
	var qu := Area2D.new()
	qu.name = "PandingQu"
	qu.collision_layer = 2  # 咬击层：玩家的嘴圈只咬第 2 层（与宝箱同契约）
	qu.collision_mask = 0
	qu.monitoring = false
	panding_qu = qu
	add_child(qu)
	var xing := CollisionShape2D.new()
	xing.name = "XingZhuang"
	var yuan := CircleShape2D.new()
	yuan.radius = KUANG_BAN_JING + 12.0
	xing.shape = yuan
	qu.add_child(xing)


func _yuan_ding(zhong_xin: Vector2, ban_jing: float, shu: int) -> PackedVector2Array:
	# 画圆：宝箱同款，够圆即可
	var ding: PackedVector2Array = []
	for i in shu:
		var jiao := TAU * float(i) / float(shu)
		ding.append(zhong_xin + Vector2(cos(jiao), sin(jiao)) * ban_jing)
	return ding
