extends CanvasLayer
# 升级三选一能力弹窗：听账本升级信号 → 冻结全场 → 抽 3 个能力 → 点选入账 → 恢复
# 根节点 process_mode=When Paused：全场暂停时唯我独醒（否则按钮点不动）
# 与旧卡弹窗的区别：候选来自能力池、排除所有已装备主动、50% 强制出现本局最常吃的能力、连续升级排队

const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # 批次31：五类强化清单（升级卡文案按类别映射）
const SHANG_DIAN := preload("res://scripts/shang_dian.gd")  # 批次39：局外商店「灵光一闪」重抽加成（纯换算）
# 批次 35：隐藏技卡面高亮框（256×144，透明底横幅比例）——随机三件套「抽中隐藏技」
# 提示横幅背景。3 选 1 常规卡面过滤隐藏技（NengLiChou 口径），无卡面挂点，按兜底口径挂横幅。
const SUI_JI_GAO_LIANG_TU := preload("res://assets/sucai/yin_cang_ji_yuan/sui_ji_gao_liang.png")

@export var neng_li_zu: Array[NengLi] = []  # 能力池注册表（场景里拖入 5 个 .tres，加能力零代码）

var dang_qian_san_zhang: Array[NengLi] = []  # 本次抽出的 3 个（按钮回调按序号对应）
var _rng := RandomNumberGenerator.new()  # 弹窗自己的随机源：测试不实例化弹窗，互不污染
var _dai_chu_ci_shu := 0  # 弹窗开着时又升级了几次：选完继续弹，不吞升级
# —— 批次 30：刷新 3 选 1（每局基础 1 次 + 成就加成；局内计数不存档，重开场景即复位）——
const SHUA_XIN_JI_CHU := 1                 # 每局基础刷新次数
const CHENG_JIU_JIA_CHENG_BU_ZHANG := 10   # 每解锁 10 个成就，每局刷新次数 +1
const SHUA_XIN_JIA_CHENG_SHANG_XIAN := 2   # 成就加成上限 +2（30 成就封顶，防溢出；成就总数 11 时实际最多 +1）
var _ben_ju_sheng_yu := 0  # 本局剩余刷新次数（成就加成在 _ready 按存档解锁状态推算，不新增存档字段）

@onready var ka_pian: Array = [
	$KaPianZu/Ka1,
	$KaPianZu/Ka2,
	$KaPianZu/Ka3,
]
@onready var ming_cheng: Array = [
	$KaPianZu/Ka1/KaZhong1/MingCheng,
	$KaPianZu/Ka2/KaZhong2/MingCheng,
	$KaPianZu/Ka3/KaZhong3/MingCheng,
]
@onready var miao_shu: Array = [
	$KaPianZu/Ka1/KaZhong1/MiaoShu,
	$KaPianZu/Ka2/KaZhong2/MiaoShu,
	$KaPianZu/Ka3/KaZhong3/MiaoShu,
]
@onready var tu_biao: Array = [
	$KaPianZu/Ka1/KaZhong1/TuBiao,
	$KaPianZu/Ka2/KaZhong2/TuBiao,
	$KaPianZu/Ka3/KaZhong3/TuBiao,
]
@onready var _shua_xin_an_niu: Button = $ShuaXinAnNiu  # 批次 30：刷新 3 选 1 按钮
@onready var _sui_ji_an_niu: Button = $SuiJiJinHuaAnNiu  # 批次 34：随机进化（赌狗版）按钮

# —— 批次 34：随机进化三件套（每局 1 次，独立计数，与刷新次数互不影响）——
const SUI_JI_JIN_HUA_SHU := 1        # 每局随机进化次数
var _ben_ju_jin_hua_sheng_yu := SUI_JI_JIN_HUA_SHU  # 本局剩余随机进化次数（不存档，重开场景复位）
var _dai_ji_yi_yong := false  # 批次 45：本局首轮携带技偏好已生效（开局票只在首轮 3 选 1 强制一次）


func _ready() -> void:
	visible = false  # 平时藏着，升级才现身
	layer = 100  # 盖住技能按钮/摇杆/其他 UI
	_rng.randomize()
	# 批次 30：本局刷新次数 = 基础 1 次 + 成就加成（按存档解锁状态自动推算，不新增存档字段；
	# 每局重置：Main 场景重载即复位，不存中途档）。批次 39：再叠加局外商店「灵光一闪」重抽加成
	# （CunDang.shang_dian_deng_ji 永久生效，每局开局重算）
	_ben_ju_sheng_yu = ben_ju_shua_xin_zong_shu(_cheng_jiu_jie_suo_shu()) \
			+ SHANG_DIAN.chong_chou_jia_cheng()
	ZhangBen.sheng_ji.connect(_on_sheng_ji)  # sheng_ji 第三家听众（玩家/经验条之后）
	ZhangBen.jin_hua_wan_cheng.connect(_on_jin_hua_wan_cheng)  # 进化选完，接着弹这一级欠下的能力
	# 策划案 v0.18 8.6：暂缓进化要立刻还账（不再让位）；演出期间欠账，演出结束才弹
	ZhangBen.jin_hua_zan_huan_wan.connect(_huan_dai_chu)
	ZhangBen.jin_hua_yan_chu_jie_shu.connect(_on_jin_hua_yan_chu_jie_shu)
	for i in ming_cheng.size():
		ming_cheng[i].pressed.connect(_on_neng_li_dian.bind(i))  # 按钮带序号回调
	_shua_xin_an_niu.pressed.connect(_on_shua_xin_dian)
	_geng_xin_shua_xin_an_niu()
	_sui_ji_an_niu.pressed.connect(_on_sui_ji_jin_hua_dian)
	_geng_xin_sui_ji_an_niu()


# —— 批次 30：刷新次数口径（纯函数可测）——

static func cheng_jiu_jia_cheng(jie_suo_shu: int) -> int:
	# 成就加成：每 CHENG_JIU_JIA_CHENG_BU_ZHANG 个已解锁成就 +1 次，封顶 SHUA_XIN_JIA_CHENG_SHANG_XIAN
	# 本作成就口径 = 形态解锁（成就页解锁判定：免费/广告/累计成就值/累计通关四种来源）
	return mini(jie_suo_shu / CHENG_JIU_JIA_CHENG_BU_ZHANG, SHUA_XIN_JIA_CHENG_SHANG_XIAN)


static func ben_ju_shua_xin_zong_shu(jie_suo_shu: int) -> int:
	# 每局刷新总次数 = 基础 + 成就加成
	return SHUA_XIN_JI_CHU + cheng_jiu_jia_cheng(jie_suo_shu)


func _cheng_jiu_jie_suo_shu() -> int:
	# 已解锁成就数 = 已解锁形态数（CunDang.shi_fou_jie_suo 买断/成就值/通关/免费统一判定）
	var shu := 0
	for xt in CunDang.suo_you_xing_tai():
		if CunDang.shi_fou_jie_suo(xt.bian_hao):
			shu += 1
	return shu


func _geng_xin_shua_xin_an_niu() -> void:
	# 刷新按钮状态：有剩余才可点；用完置灰；文字带剩余数
	_shua_xin_an_niu.text = "刷新 3 选 1（剩 %d 次）" % maxi(_ben_ju_sheng_yu, 0)
	_shua_xin_an_niu.disabled = _ben_ju_sheng_yu <= 0


func mian_fei_san_xuan_yi() -> void:
	# 批次 36 沉船宝箱：免费开一轮 3 选 1（不欠账不排队；弹窗已开/演出中不抢画面）
	if visible or ZhangBen.jin_hua_yan_chu_zhong:
		return
	_kai_shi()


# —— 批次 34：随机进化（赌狗版）——

func _geng_xin_sui_ji_an_niu() -> void:
	# 随机进化按钮状态：每局 1 次，用完置灰；金色字样与刷新按钮区分（场景里已配字体色）
	_sui_ji_an_niu.text = "随机进化 · 赌一把（剩 %d 次）" % maxi(_ben_ju_jin_hua_sheng_yu, 0)
	_sui_ji_an_niu.disabled = _ben_ju_jin_hua_sheng_yu <= 0


static func sui_ji_chou_ji(yao_zhu_dong: bool, zhu_dong_dang: Dictionary,
		bei_dong_ceng: Dictionary, rng: RandomNumberGenerator,
		qiang_zhi_yin_cang := false, jin_zhi_yin_cang := false) -> NengLi:
	# 随机技抽取（纯函数可测）：先掷 25% 命中隐藏池（5 隐藏技均匀抽；抽到已拥有的重掷，
	# 最多重掷 3 次后兜底普通池），否则普通池均匀抽（排除已拥有）。
	# 普通池空（全拥有）时兜底任意未拥有技（含隐藏）；还是没有就返回 null。
	# 主动/被动各自独立判定隐藏命中率；进化专属技永不入池。
	# 批次 45：进化倾向改判的旁路开关——qiang_zhi_yin_cang 跳过 25% 判定强制走隐藏池（重掷
	# /兜底逻辑照旧），jin_zhi_yin_cang 强制走普通池（隐藏礼迁移后回抽）；都不传 = 批次 34 行为逐位不变
	var yong_you := zhu_dong_dang if yao_zhu_dong else bei_dong_ceng
	var yin_cang: Array[NengLi] = []
	var pu_tong: Array[NengLi] = []
	for neng in (NengLiKu.ZHU_DONG if yao_zhu_dong else NengLiKu.BEI_DONG):
		if neng == null or neng.shi_zhuan_shu():
			continue
		if neng.jin_dui_sui_ji:
			yin_cang.append(neng)
		elif int(yong_you.get(neng.bian_hao, 0)) <= 0:
			pu_tong.append(neng)
	if not jin_zhi_yin_cang and (qiang_zhi_yin_cang
			or rng.randf() * 100.0 < YinCangJiKu.YIN_CANG_GAI_LV):
		for i in (YinCangJiKu.YIN_CANG_ZHONG_ZHI + 1):  # 首抽 + 3 次重掷
			if yin_cang.is_empty():
				break
			var tiao := yin_cang[rng.randi_range(0, yin_cang.size() - 1)]
			if int(yong_you.get(tiao.bian_hao, 0)) <= 0:
				return tiao  # 隐藏技不设等级：抽到已拥有的不算数，重掷
		# 5 隐藏技全都有了 → 兜底普通池（往下走）
	if not pu_tong.is_empty():
		return pu_tong[rng.randi_range(0, pu_tong.size() - 1)]
	# 普通池空：赌狗兜底任意未拥有的（含隐藏）
	for neng in (NengLiKu.ZHU_DONG if yao_zhu_dong else NengLiKu.BEI_DONG):
		if neng != null and not neng.shi_zhuan_shu() and int(yong_you.get(neng.bian_hao, 0)) <= 0:
			return neng
	return null


static func sui_ji_chou_shuang(zhu_dong_dang: Dictionary, bei_dong_ceng: Dictionary,
		rng: RandomNumberGenerator, zhu_dong_lv: int, bei_dong_lv: int) -> Array:
	# 批次 45：随机进化双抽取收口（纯函数可测）：主动/被动各抽一次（批次 34 独立 25% 隐藏判定）。
	# 购了「主动/被动倾向」（任一级数 > 0）且任一侧命中隐藏池时，用加权币
	# （qing_xiang_gai_lv：无偏好 50% → Lv1 62.5% → Lv2 75%）拍板隐藏礼最终落在主动还是被动：
	# 被改判的一侧回抽普通池（jin_zhi_yin_cang），迁移的目标侧强制隐藏（qiang_zhi_yin_cang）；
	# 双侧都中时币只保留一侧的隐藏礼。没买倾向时行为与批次 34 逐位一致。
	# 返回 [主动技, 被动技]（元素可为 null = 两池全空跳过这一件）
	var chou_zhu_dong := sui_ji_chou_ji(true, zhu_dong_dang, bei_dong_ceng, rng)
	var chou_bei_dong := sui_ji_chou_ji(false, zhu_dong_dang, bei_dong_ceng, rng)
	if zhu_dong_lv <= 0 and bei_dong_lv <= 0:
		return [chou_zhu_dong, chou_bei_dong]  # 没买倾向：批次 34 口径原样
	var zhu_zhong := chou_zhu_dong != null and chou_zhu_dong.jin_dui_sui_ji
	var bei_zhong := chou_bei_dong != null and chou_bei_dong.jin_dui_sui_ji
	if not zhu_zhong and not bei_zhong:
		return [chou_zhu_dong, chou_bei_dong]
	var gei_zhu := rng.randf() < SHANG_DIAN.qing_xiang_gai_lv(zhu_dong_lv, bei_dong_lv)
	if zhu_zhong and bei_zhong:
		# 双侧都中：加权币只保留一侧的隐藏礼，另一侧回抽普通池
		if gei_zhu:
			chou_bei_dong = sui_ji_chou_ji(false, zhu_dong_dang, bei_dong_ceng, rng, false, true)
		else:
			chou_zhu_dong = sui_ji_chou_ji(true, zhu_dong_dang, bei_dong_ceng, rng, false, true)
	elif zhu_zhong and not gei_zhu:
		# 只有主动中但币判被动：主动回抽普通池，被动强制隐藏
		chou_zhu_dong = sui_ji_chou_ji(true, zhu_dong_dang, bei_dong_ceng, rng, false, true)
		chou_bei_dong = sui_ji_chou_ji(false, zhu_dong_dang, bei_dong_ceng, rng, true, false)
	elif bei_zhong and gei_zhu:
		# 只有被动中但币判主动：被动回抽普通池，主动强制隐藏
		chou_bei_dong = sui_ji_chou_ji(false, zhu_dong_dang, bei_dong_ceng, rng, false, true)
		chou_zhu_dong = sui_ji_chou_ji(true, zhu_dong_dang, bei_dong_ceng, rng, true, false)
	return [chou_zhu_dong, chou_bei_dong]


static func zui_di_you_xian_zhu_dong(zhu_dong_zu: Array, zhu_dong_dang: Dictionary) -> NengLi:
	# 满 8 主动时随机技让位规则的「最低优先」：已满档（不再成长）里最早入组的那个；
	# 没有满档的就最早入组的（zhu_dong_zu 按入组序），保留还在成长的技能
	for neng in zhu_dong_zu:
		if neng != null and int(zhu_dong_dang.get(neng.bian_hao, 1)) >= neng.zui_da_dang:
			return neng
	return zhu_dong_zu[0] if zhu_dong_zu.size() > 0 else null


static func zui_di_you_xian_bei_dong(bei_dong_ceng: Dictionary) -> StringName:
	# 被动同理：叠层最少的最低优先（并列取遍历序第一个）；没有被动返回空 id
	var zui_xiao := 2147483647
	var zui_xiao_bian := &""
	for bian in bei_dong_ceng:
		var ceng := int(bei_dong_ceng[bian])
		if ceng < zui_xiao:
			zui_xiao = ceng
			zui_xiao_bian = bian
	return zui_xiao_bian


func _on_sui_ji_jin_hua_dian() -> void:
	# 随机进化（赌狗版）按钮回调：守卫可见 + 次数 → 扣次数 → 共享结算收口
	if not visible or _ben_ju_jin_hua_sheng_yu <= 0:
		return
	_ben_ju_jin_hua_sheng_yu -= 1
	_sui_ji_jie_suan_zhong_xin()
	_geng_xin_sui_ji_an_niu()


func sui_ji_jin_hua_jie_suan() -> bool:
	# 批次69（玩家实测反馈）：正常进化面板（JinHuaDanChuang）的随机进化入口——
	# 与升级 3 选 1 弹窗共享同一「每局 1 次」计数与同一结算收口；
	# 不判 visible（面板直开时本弹窗本来就藏着）。次数不足返回 false，调用方据此置灰。
	if _ben_ju_jin_hua_sheng_yu <= 0:
		return false
	_ben_ju_jin_hua_sheng_yu -= 1
	_sui_ji_jie_suan_zhong_xin()
	_geng_xin_sui_ji_an_niu()
	return true


func sui_ji_sheng_yu() -> int:
	# 批次69：本局剩余随机进化次数（进化面板按钮文案/置灰共用读数）
	return _ben_ju_jin_hua_sheng_yu


func _sui_ji_jie_suan_zhong_xin() -> void:
	# 随机进化结算收口：本轮直接结算为随机三件套——
	# ① 从未拥有形态随机进化一个（绕过正常链；进化特效/时钟冻结走既有进化演出收口）
	# ② 随机获得 1 个主动技 ③ 随机获得 1 个被动（池 = 全池含隐藏技，25% 命中隐藏池）
	YinXiang.fang(&"an_niu")
	# 形态：优先未点亮图鉴的（未拥有）形态；全都点亮过就从全表赌（赌狗永远有得赌）
	var wei_yong: Array[JinHua] = []
	for jh in JinHuaKu.QUAN_BU:
		if not CunDang.yi_dian_liang_jin_hua.has(jh.bian_hao):
			wei_yong.append(jh)
	var chi := wei_yong if not wei_yong.is_empty() else JinHuaKu.QUAN_BU
	var xuan_ze: JinHua = chi[_rng.randi_range(0, chi.size() - 1)]
	get_tree().paused = false  # 入账先解冻（同进化弹窗口径：演出需要时间流动）
	ZhangBen.kai_shi_jin_hua_yan_chu()  # 时钟冻结 + 免伤：既有进化结算收口（JinHuaYanChu 层自动播演出）
	ZhangBen.sui_ji_jin_hua(xuan_ze)  # 形态 + 专属技装配；图鉴点亮走 CunDang 监听广播
	# 批次 45：两抽收口进静态纯函数 sui_ji_chou_shuang（倾向改判与迁移规则见该函数注释）
	var chou := sui_ji_chou_shuang(ZhangBen.zhu_dong_dang, ZhangBen.bei_dong_ceng, _rng,
			SHANG_DIAN.qing_xiang_deng_ji(true), SHANG_DIAN.qing_xiang_deng_ji(false))
	var chou_zhu_dong: NengLi = chou[0]
	var chou_bei_dong: NengLi = chou[1]
	_sui_ji_zhuang_bei(chou_zhu_dong, true)   # 随机主动技入账（满 8 槽让位规则见 _sui_ji_zhuang_bei）
	_sui_ji_zhuang_bei(chou_bei_dong, false)  # 随机被动入账（满 8 条让位规则同口径）
	visible = false
	dang_qian_san_zhang = []
	_geng_xin_sui_ji_an_niu()
	# 批次 35：抽中隐藏技 → 高亮横幅报喜（sui_ji_gao_liang 背景，256×144 隐藏技卡面框）
	if chou_zhu_dong != null and chou_zhu_dong.jin_dui_sui_ji:
		_xian_shi_yin_cang_heng_fu(chou_zhu_dong.ming_zi)
	if chou_bei_dong != null and chou_bei_dong.jin_dui_sui_ji:
		_xian_shi_yin_cang_heng_fu(chou_bei_dong.ming_zi)
	# 演出到点解冻（期间欠下的升级三选一由 jin_hua_yan_chu_jie_shu → _huan_dai_chu 接着还）
	get_tree().create_timer(ZhangBen.jin_hua_yan_chu_shi_chang, true).timeout.connect(
		func(): ZhangBen.jie_shu_jin_hua_yan_chu())


func _xian_shi_yin_cang_heng_fu(ming_zi: String) -> void:
	# 批次 35：「抽中隐藏技」提示横幅——sui_ji_gao_liang 高亮框为背景（动态建节点，
	# 不加场景结构；挂本 CanvasLayer，演出中/暂停下都能动）。2.4 秒后淡出自毁。
	if has_node("YinCangHengFu"):
		return  # 同拍两件都中只报一条，避免横幅叠影
	var heng_fu := TextureRect.new()
	heng_fu.name = "YinCangHengFu"
	heng_fu.texture = SUI_JI_GAO_LIANG_TU
	heng_fu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heng_fu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	heng_fu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heng_fu)
	var zi_ti := Label.new()
	zi_ti.text = "★ 抽中隐藏技：%s！" % ming_zi
	zi_ti.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zi_ti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zi_ti.add_theme_font_size_override("font_size", 26)
	zi_ti.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	zi_ti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heng_fu.add_child(zi_ti)
	heng_fu.size = Vector2(512.0, 288.0)
	heng_fu.position = Vector2((1280.0 - heng_fu.size.x) * 0.5, 220.0)  # 弹窗基准 1280×720（BanDi 口径）
	heng_fu.modulate.a = 0.0
	var jin: Tween = heng_fu.create_tween()
	jin.tween_property(heng_fu, "modulate:a", 1.0, 0.25)
	jin.tween_interval(2.0)
	jin.tween_property(heng_fu, "modulate:a", 0.0, 0.35)
	jin.tween_callback(heng_fu.queue_free)


func _sui_ji_zhuang_bei(neng: NengLi, yao_zhu_dong: bool) -> NengLi:
	# 随机技入账：满 8 个时替换最低优先技能（沿用「获得技能走账本统一处理」的口径）；
	# 隐藏技不设等级（zui_da_dang=1），已在账上的由 sui_ji_chou_ji 重掷兜底；
	# 批次 45：抽取与装备分离（倾向改判/迁移要重抽，先抽纯结果最后统一入账，避免重复扣位）；
	# 批次 35 返回本次装备的技（供「抽中隐藏技」横幅判定），两池全空返回 null
	if neng == null:
		return null  # 两池全空（理论边界）：这一件跳过，另外两件照常结算
	if yao_zhu_dong and ZhangBen.zhu_dong_zu.size() >= 8 \
			and int(ZhangBen.zhu_dong_dang.get(neng.bian_hao, 0)) <= 0:
		var rang_wei := zui_di_you_xian_zhu_dong(ZhangBen.zhu_dong_zu, ZhangBen.zhu_dong_dang)
		if rang_wei != null:
			ZhangBen.xie_zai_zhu_dong(rang_wei)
	elif not yao_zhu_dong and ZhangBen.bei_dong_ceng.size() >= 8 \
			and int(ZhangBen.bei_dong_ceng.get(neng.bian_hao, 0)) <= 0:
		var rang_bei := zui_di_you_xian_bei_dong(ZhangBen.bei_dong_ceng)
		if rang_bei != &"":
			ZhangBen.xie_zai_bei_dong(rang_bei)
	ZhangBen.xuan_neng_li(neng)
	return neng


func _on_shua_xin_dian() -> void:
	# 刷新 3 选 1：消耗一次本局刷新 → 重新随机抽 3 张（排除与上轮完全相同的组合，可选口径）
	if not visible or _ben_ju_sheng_yu <= 0:
		return
	_ben_ju_sheng_yu -= 1
	YinXiang.fang(&"an_niu")
	var ke_xuan := NengLiChou.ke_xuan_chi(neng_li_zu, ZhangBen.zhu_dong_dang, ZhangBen.bei_dong_ceng)
	var qiang_zhi := NengLiChou.shi_fou_qiang_zhi(_rng)
	var xin_zu := NengLiChou.chou_san_zhang(ke_xuan, ZhangBen.zui_duo_bian_hao, qiang_zhi, _rng,
			ZhangBen.zhu_dong_dang, ZhangBen.bei_dong_ceng)  # 批次31：升级项优先
	# E2 保底与首轮同口径（保底已消耗则不会重复触发）
	if CunDang.you_dai_zhu_dong_bao_di and NengLiChou.you_jin_gong(ke_xuan):
		CunDang.qu_zhu_dong_bao_di()
		xin_zu = NengLiChou.qiang_zhi_jin_gong(xin_zu, ke_xuan)
	# 排除已出现的组合：与上轮完全一致就重抽，最多 6 次（池太小抽不出新组合就认了）
	var chou_ci := 0
	while _tong_yi_zu(xin_zu, dang_qian_san_zhang) and chou_ci < 6:
		qiang_zhi = NengLiChou.shi_fou_qiang_zhi(_rng)
		xin_zu = NengLiChou.chou_san_zhang(ke_xuan, ZhangBen.zui_duo_bian_hao, qiang_zhi, _rng,
				ZhangBen.zhu_dong_dang, ZhangBen.bei_dong_ceng)  # 批次31：刷新后同样升级项优先
		chou_ci += 1
	dang_qian_san_zhang = xin_zu
	_xie_ti_shi(qiang_zhi, ke_xuan)
	for i in ka_pian.size():
		if i < dang_qian_san_zhang.size():
			ka_pian[i].visible = true
			var neng := dang_qian_san_zhang[i]
			ming_cheng[i].text = _ka_mian_ming_cheng(neng)  # 批次31：升级卡叫「<技能名> · 升级」
			miao_shu[i].text = _miao_shu_wen_an(neng)
			tu_biao[i].texture = neng.tu_biao
			tu_biao[i].visible = neng.tu_biao != null  # 没图的旧能力：整块隐藏，卡片自动收高
		else:
			ka_pian[i].visible = false  # 候选不足 3 个：藏掉多余卡位
	_geng_xin_shua_xin_an_niu()


func _tong_yi_zu(a: Array[NengLi], b: Array[NengLi]) -> bool:
	# 两组三选一是否完全一致（按序号比 bian_hao）：刷新重随机要排除的「已出现的组合」
	if a.size() != b.size() or b.is_empty():
		return false
	for i in a.size():
		if (a[i] as NengLi).bian_hao != (b[i] as NengLi).bian_hao:
			return false
	return true


func _huan_dai_chu() -> void:
	# 还一轮欠账：弹窗已开 / 无欠账 → 什么都不做（剩余欠账由选完后的回调接着还）
	if _dai_chu_ci_shu <= 0 or visible:
		return
	_dai_chu_ci_shu -= 1  # 这一弹就是还账：不清掉的话选完能力会以为还欠一轮，再弹一次
	_kai_shi()


func _on_sheng_ji(_xin_deng_ji: int) -> void:
	# 升级了：弹窗还开着就排队，选完再弹；否则立刻开下一轮
	# 6 级优先让位给进化三选一（同一级欠一次能力选择，先记在排队数里，进化选完补弹）
	# 已点了「稍后再选」：不让位，立刻照常弹——否则暂缓期间升级三选一永久卡住
	if ZhangBen.jin_hua_dan_chuang_zai_chang and ZhangBen.ke_yi_jin_hua() \
			and not ZhangBen.jin_hua_zan_huan:
		_dai_chu_ci_shu += 1
		return
	if ZhangBen.jin_hua_yan_chu_zhong:
		_dai_chu_ci_shu += 1  # 演出中不弹窗（会暂停盖住演出），演出结束再还
		return
	if visible:
		_dai_chu_ci_shu += 1
		return
	_kai_shi()


func _on_jin_hua_wan_cheng(_jin_hua: JinHua) -> void:
	# 进化选完：把 6 级欠下的那一轮三选一补上（没有欠账就什么都不做）
	# 演出中先欠着：1.7 秒后 jin_hua_yan_chu_jie_shu 到了再弹，别让暂停盖住演出
	if ZhangBen.jin_hua_yan_chu_zhong:
		return
	_huan_dai_chu()


func _on_jin_hua_yan_chu_jie_shu(_jin_hua: JinHua) -> void:
	# 进化演出结束：这时才补弹演出期间欠下的升级三选一
	_huan_dai_chu()


func _dai_ji_qiang_zhi_kong_zhi(ke_xuan: Array[NengLi]) -> void:
	# 批次 45：开局携带技偏好收口——三张里已有控制系就换到首位（「首张必刷偏好系」），
	# 没有就从候选池补一张顶掉首位；三张与候选池都没有控制系（全满档被排除的极端局）就落空
	for i in dang_qian_san_zhang.size():
		if SHU_ZHI.KONG_ZHI_LEI.has((dang_qian_san_zhang[i] as NengLi).bian_hao):
			if i > 0:
				var huan := dang_qian_san_zhang[0]
				dang_qian_san_zhang[0] = dang_qian_san_zhang[i]
				dang_qian_san_zhang[i] = huan
			return
	for neng in ke_xuan:
		if SHU_ZHI.KONG_ZHI_LEI.has(neng.bian_hao):
			if not dang_qian_san_zhang.is_empty():
				dang_qian_san_zhang[0] = neng
			return


func _kai_shi() -> void:
	# 开一轮三选一：先算候选（未满档能力：主动可升档、被动可叠层）→ 50% 决定强制项 → 抽 3 个
	var ke_xuan := NengLiChou.ke_xuan_chi(neng_li_zu, ZhangBen.zhu_dong_dang, ZhangBen.bei_dong_ceng)
	var qiang_zhi := NengLiChou.shi_fou_qiang_zhi(_rng)
	dang_qian_san_zhang = NengLiChou.chou_san_zhang(
			ke_xuan, ZhangBen.zui_duo_bian_hao, qiang_zhi, _rng,
			ZhangBen.zhu_dong_dang, ZhangBen.bei_dong_ceng)  # 批次31：升级项优先
	# E2 保底：上局构筑没成形就死了 → 本局首次三选一必含 1 个进攻主动
	if CunDang.you_dai_zhu_dong_bao_di and NengLiChou.you_jin_gong(ke_xuan):
		CunDang.qu_zhu_dong_bao_di()
		dang_qian_san_zhang = NengLiChou.qiang_zhi_jin_gong(dang_qian_san_zhang, ke_xuan)
	# 批次 45：开局携带技偏好——本局首轮 3 选 1 首位必出控制系（kai_ju_xing_tai 已消耗一张票；
	# 候选池没有控制系的极端局效果落空，票照常算已用；只在本局第一次开弹窗时强制）
	if ZhangBen.dai_ji_qi_yong and not _dai_ji_yi_yong:
		_dai_ji_yi_yong = true
		_dai_ji_qiang_zhi_kong_zhi(ke_xuan)
	if dang_qian_san_zhang.is_empty():
		# 0 候选：绝不留在暂停里（防死锁）；还有排队的升级就继续尝试
		visible = false
		if _dai_chu_ci_shu > 0:
			_dai_chu_ci_shu -= 1
			_kai_shi()
		else:
			get_tree().paused = false
		return
	_xie_ti_shi(qiang_zhi, ke_xuan)
	for i in ka_pian.size():
		if i < dang_qian_san_zhang.size():
			ka_pian[i].visible = true
			var neng := dang_qian_san_zhang[i]
			ming_cheng[i].text = _ka_mian_ming_cheng(neng)  # 批次31：升级卡叫「<技能名> · 升级」
			miao_shu[i].text = _miao_shu_wen_an(neng)
			tu_biao[i].texture = neng.tu_biao
			tu_biao[i].visible = neng.tu_biao != null  # 没图的旧能力：整块隐藏，卡片自动收高
		else:
			ka_pian[i].visible = false  # 候选不足 3 个：藏掉多余卡位
	get_tree().paused = true  # 引擎级暂停：玩家/鱼群/Timer 全停
	TeXiaoKu.san_xuan()  # v2 三选一登场：红/蓝/绿三根光柱立在卡片位（界面层，暂停中也播）
	visible = true
	YinXiang.fang(&"tan_chuang")  # 弹窗音：升级琶音（账本侧）之后紧跟“请做选择”


func _on_neng_li_dian(i: int) -> void:
	# 点了第 i 个能力：入账 → 藏起来 → 有排队就继续弹，没有就解冻
	if i < 0 or i >= dang_qian_san_zhang.size():
		return
	var neng := dang_qian_san_zhang[i]
	YinXiang.fang(&"an_niu")
	ZhangBen.xuan_neng_li(neng)  # 主动替换/被动叠层都由账本统一处理
	# 基因摄录（被动）：选卡获得能力的瞬间，DNA 双螺旋在鱼身上亮起（TASK-032）
	# 弹窗暂停中也要能播完：拿到节点切 PROCESS_MODE_ALWAYS（世界特效默认继承暂停）
	if ZhangBen.bei_dong_zhi(&"ji_yin_she_lu") > 1.0:
		var wan_jia = get_tree().get_first_node_in_group(&"player")
		if wan_jia != null and is_instance_valid(wan_jia):
			var fx := TeXiaoKu.bo_bei_dong(&"ji_yin_she_lu", wan_jia)
			if fx != null:
				fx.process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	dang_qian_san_zhang = []
	if _dai_chu_ci_shu > 0:
		_dai_chu_ci_shu -= 1
		_kai_shi()  # 保持暂停，直接弹下一轮
		return
	get_tree().paused = false


func _xie_ti_shi(qiang_zhi: bool, ke_xuan: Array[NengLi]) -> void:
	# 顶部提示：本局最常吃哪种有能力鱼 + 本次是否锁定它
	# 锁定 id 被排除出候选池（已装备的主动）时不显示「已锁定」——落空的锁定只是没锁上
	var wen := ""
	if ZhangBen.zui_duo_bian_hao != &"":
		var zui_duo := _zhao_neng(ZhangBen.zui_duo_bian_hao)
		if zui_duo != null:
			wen = "本局最常吃：%s（50%% 概率出现）" % zui_duo.ming_zi
		else:
			wen = "本局最常吃的能力已不在池中"
	else:
		wen = "本局还没吃过带能力的鱼"
	if qiang_zhi and ZhangBen.zui_duo_bian_hao != &"":
		var suo_ding := false
		for neng in ke_xuan:
			if neng.bian_hao == ZhangBen.zui_duo_bian_hao:
				suo_ding = true  # 锁定的最常吃确实在候选池里才叫锁定；已装备被排除时不谎报
				break
		if suo_ding:
			wen += " · 本次已锁定"
	$TiShi.text = wen


func _miao_shu_wen_an(neng: NengLi) -> String:
	# 卡面：说明 + 来源 + 类型提示（被动叠层 / 主动冷却）
	var wen := neng.miao_shu
	var jiao_biao := TaoZhuang.jiao_biao_wen(neng.bian_hao, ZhangBen.zhu_dong_bian_hao_lie())
	if jiao_biao != "":
		wen += "\n" + jiao_biao  # 批次 42：同系已持 2 件，选这张就凑满 3 件套（套装角标提示）
	if _shi_sheng_ji_ka(neng):
		wen += "\n" + _sheng_ji_qiang_hua_wen(neng)  # 批次31：升级卡写明本次强化的方向
	if neng.lai_yuan != "":
		wen += "\n来源：" + neng.lai_yuan
	if neng.shi_zhu_dong():
		var dang := ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao)
		if dang > 0:
			wen += "\n主动 · 升到 %d/%d 档" % [dang + 1, neng.zui_da_dang]  # 已装备：这是升档卡
		else:
			wen += "\n主动 · 冷却 %.1f 秒" % neng.leng_que
	else:
		var ceng := ZhangBen.dang_qian_bei_dong_ceng(neng.bian_hao)
		wen += "\n被动 · 当前 ×%d → ×%d" % [ceng, ceng + 1]
	return wen


func _shi_sheng_ji_ka(neng: NengLi) -> bool:
	# 批次31：升级卡判定 = 已拥有（主动已装档 / 被动已叠层）且未满——候选池本身只给未满的
	if neng.shi_zhu_dong():
		return ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao) > 0
	return ZhangBen.dang_qian_bei_dong_ceng(neng.bian_hao) > 0


func _ka_mian_ming_cheng(neng: NengLi) -> String:
	# 批次31：升级是唯一渠道——已拥有的技能再抽到就标「<技能名> · 升级」，一眼分清新卡与升档
	if _shi_sheng_ji_ka(neng):
		return "%s · 升级" % neng.ming_zi
	return neng.ming_zi


func _sheng_ji_qiang_hua_wen(neng: NengLi) -> String:
	# 批次31：按功能五类写升级强化方向（与 yu.gd 结算一一对应）；未归类技能没有专属强化，兜底提示仍有档位成长
	if SHU_ZHI.KONG_ZHI_LEI.has(neng.bian_hao):
		return "升级强化：控制充能 +1（可连放更多次再进冷却）"
	if SHU_ZHI.FAN_WEI_LEI.has(neng.bian_hao):
		return "升级强化：触发间隔每级 ×0.8（范围节奏更快）"
	if SHU_ZHI.SHANG_HAI_LEI.has(neng.bian_hao):
		return "升级强化：伤害每级 ×1.1"
	if SHU_ZHI.WEI_YI_LEI.has(neng.bian_hao):
		return "升级强化：冷却每级 ×0.85（下限基础冷却 ×0.4）"
	if SHU_ZHI.FU_ZHU_LEI.has(neng.bian_hao):
		return "升级强化：增益数值每级 ×1.15（时长不变）"
	return "升级强化：按档位表数值成长"


func _zhao_neng(bian_hao: StringName) -> NengLi:
	# 从能力池按 id 反查 Resource（提示行显示名字用）
	for neng in neng_li_zu:
		if neng != null and neng.bian_hao == bian_hao:
			return neng
	return null
