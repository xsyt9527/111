extends Node2D
class_name YuQun
# 鱼群生成器：持续刷新（不是每波来一批），刷新出来的鱼随局内时间越来越大（策划案 8.4 / 8.5）
# 开局：小孩鱼（1 级）为主，偶尔 2 级；每过 20 秒刷新档位 +1（原为每分钟：用户反馈升级太慢），
# 同时「最低等级鱼」占比逐档下降（0.7 → 0.2），但 1 级鱼全期保留（2026-11-14 用户反馈「后期只剩高等级鱼」）
# 野外池与鱼种注册表分离：狮子鱼等特殊鱼种按档位延后进野外抽样

const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")  # NPC 鱼蓝图
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # A 核心数值表
const SHENG_JI_BIAO := preload("res://data/shengji/sheng_ji_biao.tres")  # 隐藏成长升级曲线：与 YuNpc 同表
const YING_YANG := preload("res://scripts/ying_yang.gd")  # 隐藏营养值系统纯逻辑层（2026-11-20）
# 批次 22：饵料鱼层（er_liao_yu.gd 浮游小鱼）整链删除（用户拍板）——
# 生态死锁防护改由暗池/互吃既有成长线承担；此处不再预载饵料鱼脚本与补充常量。
const SHUA_XIN_JI_CHU := 2  # 第 0 档能刷到 2 级
const SHUA_XIN_FENG_DING := 10  # 体型上限封顶 10 级（与鱼种表最高级一致）
const DU_YU_ZUI_DI_DANG := 2  # 狮子鱼（cheng_yu）最低刷新档位：40 秒后（_dang>=2）才可抽到
const SHUA_XIN_MEI_DANG_SHI_JIAN := 20.0  # 每 20 秒刷新分布上一档（原 60 秒：升级太慢）
const ZUI_XIAO_JIAN_GE := 0.4  # 两条鱼之间的最短刷新间隔（秒）（批次 6：0.6→0.4 补密度）
const ZUI_DA_JIAN_GE := 1.2  # 最长刷新间隔（秒）（批次 6：1.8→1.2 补密度）
const LU_REN_JIAN_SHUAI := 0.8  # 每过一档，最低等级鱼占比 ×0.8
const LU_REN_ZUI_DI := 0.2  # 最低等级鱼占比下限：局末再凶，垫底档也得留口饭吃
const DA_YU_QUAN_ZHONG_ZHI_SHU := 2.0  # 非小孩鱼的权重 =（体型 / 当前上限）^2
# ---- 批次 68（玩家实测「开局刷新出来的鱼一些那么大？」）：开局发育保护 ----
# 账本 Lv.≤KAI_JU_YA_DENG_JI 的前 KAI_JU_FANG_KAI_MIAO 秒，刷新等级上限压到「玩家开局可整吞的最大档」：
# 开局统一 Lv.1 → 玩家初始体型 2.0（2 档），整吞门槛 = 体型 ÷ SHU_ZHI.TUN_CHI_BEI_LV(1.1) → floor(2.0/1.1) = 1 档；
# 即开局 60 秒内只刷 1 档小孩鱼（全可一口咬），随存活时间线性放开（KAI_JU_FANG_KAI_MIAO 秒到点回原分布），
# 之后 A12 前 2 分钟大鱼保护照旧兜底
const KAI_JU_YA_DENG_JI := 2  # 账本等级 ≤2 算开局期
const KAI_JU_WAN_JIA_TI_XING := 2.0  # 开局统一 Lv.1 的玩家初始体型（账本 kai_ju_xing_tai 口径）
const KAI_JU_FANG_KAI_MIAO := 60.0  # 开局 60 秒内线性放开到原分布
const FANG_JIAN_CHI_CUN := Vector2(1376.0, 768.0)  # 九宫格单格尺寸：记录坐标按它换算房号
const JIU_FANG_SHU := 9  # 3×3 房间总数
const FANG_JIAN_NEI_BIAN_JU := 40.0  # 记录初始落点与加载落点距房间四边的最小边距
const FANG_JIAN_WAI_BIAN_JU := 60.0  # 当前房实体允许越出房边的缓冲带（也用作出生带宽度）
const JIA_ZAI_AN_QUAN_JIAN_JU := 240.0  # 加载时与玩家的最小距离：避免换房贴脸
const XU_NI_YOU_DONG_JIAN_GE := 0.25  # 未加载房虚拟游动推进节拍（秒）
const DANG_WEI_TAO_TAI_BI_LI := 0.2  # 每档淘汰未加载房最小约 20%
const WEI_JIA_ZAI_BAO_DI_BI_LI := 0.6  # 未加载房数量保底 = 上限×0.6（最低 8）
# ---- 无限世界（2026-11-29）：祖海九宫之外四向外海分块 ----
const WAI_KUAI_MEI_KUAI_TIAO := 18  # 外海每块预置记录数（批次 6：12→18，用户反馈鱼太少）
const WAI_KUAI_CHUANG_JIAN_BAN_JING := 2  # 惰性建块半径（块，切比雪夫）：玩家走近才生成
const WAI_KUAI_BAO_LIU_BAN_JING := 3  # 外海块保留半径：玩家走远整块丢弃（祖海九宫永不丢）
const WU_XIAN_JIA_ZAI_BIAN_JU := 180.0  # 视野外扩这么多内的记录才建实体
const WU_XIAN_HUI_SHOU_BIAN_JU := 420.0  # 实体游出视野外扩这么多就写回记录（迟滞带防抖）
# ---- 批次 72（玩家实测「NPC 贴脸刷出」）：无限世界普通刷新出生带外移 ----
# 根因：出生带在视口左右边缘外 0~60px（FANG_JIAN_WAI_BIAN_JU），鱼出生点离屏边仅 60~110px，
# 玩家能看见「凭空冒鱼」。新口径：80% 走随机方向环带 [2200, 4400]（屏对角 1469 × 1.5~3），
# 20% 仍走近带（视口外 120~240px）补密度防「屏太干净」。鱼潮 ±900 / 迁徙 ±900 / boss 演出各有一套，不动；
# 九宫模式房边外移 240px 未拍板，本批不动（九宫维持原 0~60px 口径）。
const SHUA_XIN_HUAN_JIN := 2200.0   # 刷新环带内半径 ≈ 屏幕对角 × 1.5
const SHUA_XIN_HUAN_YUAN := 4400.0  # 刷新环带外半径 ≈ 屏幕对角 × 3
const SHUA_XIN_JIN_DAI_GAI_LV := 0.2  # 近带补充概率（近带 = 视口外 120~240px）
const SHUA_XIN_JIN_DAI_JIN := 120.0  # 近带内距（视口边缘外）
const SHUA_XIN_JIN_DAI_YUAN := 240.0 # 近带外距
const WU_XIAN_SHI_TI_SHANG_XIAN := 62  # 无限世界全场实体上限（批次 6：42→62，随同屏上限 50 抬）
const WU_XIAN_JIE_PAI := 0.25  # 无限世界窗口管理节拍（秒）
const QUN_YOU_TIAO_SHU := 4  # 批次 41：群游鱼一次落水的小队条数（成群刷新，单条经验低但群体密集）

@export var zuida_shuliang := 50   # 同屏 NPC 鱼数量上限（批次 6 上调 35→50：用户反馈鱼太少不够爽；性能靠 0.3 秒思考节流扛）
@export var yu_zhong_zu: Array[YuZhong]  # 鱼种注册表：检查器拖入 .tres——加新鱼不改代码
@export var lu_ren_zhan_bi := 0.7  # 第 0 档的最低等级鱼（此时即 1 级小孩鱼）占比

var _dang := 0  # 已过档数：由账本局内时钟 ÷ 20 秒换算（纯函数只认这个数）
var shua_xin_ting_zhi := false  # 决战期停刷开关：机器船降临后置 true，只停新增/补鱼，不清存量 NPC（2026-11-02 拍板）
var ya_li_xiu_zheng := 0  # E 隐藏压力修正（-2~+2）：Main 开战前从存档写回；负值=对玩家更宽松
var shi_jian_mi_du_bei := 1.0  # 批次 36：随机事件密度倍率（鱼群迁徙 ×2，结束还原 1.0；多余鱼自然消化）
var _da_yu_ji_shi := 0.0  # A11 大体型专刷计时器
var _hu_chi_ji_shi := 0.0  # A14 NPC 互吃判定的全局节拍
var fang_jian_qu := Rect2(0.0, 0.0, 4128.0, 2304.0)  # 当前房间矩形：默认整图，Main 会收窄
var _fang_jian_yu_qun: Array = []  # 九房鱼群记录：每房一个 Dictionary 数组；未加载房只有记录、不建节点
var _dang_qian_fang_jian := -1  # 当前房号 0..8；-1 表示还没接管过任何房间
var _xu_ni_you_dong_ji_shi := 0.0  # 未加载房虚拟游动累计（每 0.25 秒推进一拍）
var _an_chi_jie_suan_ji_shi := 0.0  # 暗池统计结算累计（每 30 秒推进一次区域平均等级）
# 无限世界状态（2026-11-29）：默认关闭，九房记录制门禁行为不变；Main 注入玩家后开启
var _wu_xian := false  # 无限世界模式开关
var _wu_xian_wan_jia: Node2D = null  # 跟随的玩家（贴脸保护/窗口中心都按它算）
var _wai_kuai_zu := {}  # 外海块记录：Vector2i → 记录数组（祖海仍用 _fang_jian_yu_qun）
var _dang_qian_kuai := Vector2i(1, 1)  # 玩家所在块（祖海中心开局）
var _chuang_kou_ji_shi := 0.0  # 窗口管理累计（秒）

@onready var dingshi: Timer = $Dingshi  # 定时器子节点（one_shot：每刷一条重新排程）


func _ready() -> void:
	dingshi.timeout.connect(_on_dingshi_timeout)
	# 九房记录要等 Main 注入压力修正后，由首次 qie_huan_fang_jian 惰性初始化；
	# 这里只排第一轮补鱼，不再 deferred 铺屏（开局与换房共用同一套记录加载）
	_kai_xia_yi_lun()


func _process(delta: float) -> void:
	if ZhangBen.jin_hua_dong_jie:
		return  # 进化时停（2026-11-27）：刷鱼全停（世界是静止的，这 5 秒不补鱼不互吃）
	# 只负责读档位：刷新分布随档位变化，节奏本身是持续的
	# 用账本时钟而不是自己累计：暂停、重开、终局都跟账本一致
	var shang_yi_dang := _dang
	_dang = int(ZhangBen.ju_nei_shi_jian / SHUA_XIN_MEI_DANG_SHI_JIAN)
	# 无限世界（2026-11-29）：走窗口制主循环，九房旧逻辑只在未开启时走（门禁行为不变）
	if _wu_xian:
		_zou_wu_xian(delta, shang_yi_dang)
		return
	# 九房尚未初始化（裸 YuQun 测试夹具）：只更新档位，保持旧的纯函数行为
	if _fang_jian_yu_qun.is_empty():
		if shua_xin_ting_zhi:
			_da_yu_ji_shi = 0.0
			_hu_chi_ji_shi = 0.0
			return
		_geng_xin_da_yu(delta)
		_geng_xin_hu_chi(delta)
		return
	# 记录是唯一权威：先把当前房实体状态回写，再处理其它房；停刷也要先同步再冻结
	_jia_zhu_dang_qian_fang_jian()
	_tong_bu_dang_qian_fang_jian()
	# 停刷后连加压计时也清零：决战期不再加鱼（A11/A14 都属于「刷新期系统」）
	if shua_xin_ting_zhi:
		_da_yu_ji_shi = 0.0
		_hu_chi_ji_shi = 0.0
		return
	# 档位提升：未加载房淘汰最小的约 20%，并从房边补同数量当前档新鱼
	if _dang > shang_yi_dang:
		_dang_ti_tao_tai_he_bu_di()
	_xu_ni_you_dong(delta)  # 未加载房后台虚拟游动（0.25 秒一拍）
	_geng_xin_da_yu(delta)  # A11 加压期：高营养专线（满营养鱼靠成长成为威胁）
	_geng_xin_hu_chi(delta)  # A14：每 20 秒一次全局 NPC 互吃判定
	_geng_xin_an_chi(delta)  # A 方案：暗池每 30 秒批量结算区域平均等级（提案 3.6）


func _geng_xin_da_yu(delta: float) -> void:
	# A11：第 4 分钟起按线性收紧的间隔补一条大体型；船降临前一直生效
	if _wu_xian and _dang_qian_kuai_ring() > 0:
		return  # 无限世界（2026-11-29）：高营养专线只在祖海生态圈生效，外海成色按环数静态
	if ZhangBen.ju_nei_shi_jian < da_yu_qi_dian():
		return
	_da_yu_ji_shi += delta
	var jian_ge := da_yu_jian_ge()
	var bao_xian := 0
	while _da_yu_ji_shi >= jian_ge and bao_xian < 8:
		_da_yu_ji_shi -= jian_ge
		# A 方案（提案 4A）：A11 大鱼专线改为「高营养专线」——不直接刷大体型（破坏全从小长大），
		# 而是提高这条鱼的满营养概率、营养值取上沿；威胁仍靠静默成长长出来，只是长得更快。
		_shengcheng_gao_ying_yang()
		bao_xian += 1
		if jian_ge <= 0.0:
			_da_yu_ji_shi = 0.0
			break


func _geng_xin_an_chi(delta: float) -> void:
	# 暗池统计模拟（提案 3.6）：每 30 秒对未加载房批量推进「区域平均等级」。
	# 不存个体成长过程、不实例化节点——只按登记表把全场隐藏等级整体抬升，避免玩家回头收割幼儿园。
	if _fang_jian_yu_qun.is_empty() or shua_xin_ting_zhi:
		return
	_an_chi_jie_suan_ji_shi += delta
	while _an_chi_jie_suan_ji_shi >= SHU_ZHI.AN_CHI_JIE_SUAN_JIAN_GE:
		_an_chi_jie_suan_ji_shi -= SHU_ZHI.AN_CHI_JIE_SUAN_JIAN_GE
		_an_chi_jie_suan_yi_pai()


func _an_chi_jie_suan_yi_pai() -> void:
	# 一拍结算：按局内时间取区域等级上限与收缩加压系数，对每条未加载房记录推进隐藏等级。
	# 用浮点累计字段 nei_deng_f（隐藏等级浮点），整段满 1 才写回 nei_deng/ti，避免取整丢失小数。
	var ju_miao := ZhangBen.ju_nei_shi_jian
	var shang_xian := YING_YANG.an_chi_deng_ji_shang_xian(ju_miao)
	var suo_duan := 0
	if ju_miao >= SHU_ZHI.DA_YU_JIA_YA_QI_DIAN * 2.0:
		suo_duan = 2
	elif ju_miao >= SHU_ZHI.DA_YU_JIA_YA_QI_DIAN:
		suo_duan = 1
	var zeng_liang := YING_YANG.an_chi_cheng_zhang_liang(suo_duan)
	for pian in range(JIU_FANG_SHU):
		if pian == _dang_qian_fang_jian:
			continue
		for rec in _fang_jian_yu_qun[pian]:
			var chi_huo = rec.get("node")
			if typeof(chi_huo) != TYPE_NIL and is_instance_valid(chi_huo) and not chi_huo.si_le:
				continue  # 无限世界（2026-11-29）：活实体记录的成长由实体自己走
			if bool(rec.get("man_yang", false)):
				# 满营养鱼跨区追踪（提案 3.6）：命名个体在暗池也按 20 秒/0.5 级成长，
				# 与实体 _zou_man_yang_cheng_zhang 同节拍；上限仍 min(玩家+4, 6)，首 120 秒冻结。
				if ju_miao < SHU_ZHI.MAN_YANG_DONG_JIE_SHI_JIAN:
					continue
				var wan_deng := int(ZhangBen.deng_ji)
				var man_shang := YING_YANG.man_yang_cheng_zhang_shang_xian(wan_deng)
				var jin := int(rec.get("nei_deng", 1))
				if jin >= man_shang:
					continue
				var lei := float(rec.get("man_yang_f", 0.0)) + SHU_ZHI.AN_CHI_JIE_SUAN_JIAN_GE
				while lei >= SHU_ZHI.MAN_YANG_CHENG_ZHANG_JIAN_GE and jin < man_shang:
					lei -= SHU_ZHI.MAN_YANG_CHENG_ZHANG_JIAN_GE
					jin += 1
					rec["ti"] = float(rec.get("ti", 1.0)) + SHU_ZHI.MAN_YANG_CHENG_ZHANG_MEI_CI
				rec["man_yang_f"] = lei
				rec["nei_deng"] = jin
				continue
			var nei_deng := int(rec.get("nei_deng", 1))
			if nei_deng >= shang_xian:
				continue  # 到区域上限：不随玩家等级水涨船高，出门不遇全图 boss
			var fu := float(rec.get("nei_deng_f", float(nei_deng))) + zeng_liang
			fu = minf(fu, float(shang_xian))
			rec["nei_deng_f"] = fu
			var xin_deng := int(floor(fu))
			if xin_deng > nei_deng:
				rec["nei_deng"] = xin_deng
				rec["ti"] = float(rec.get("ti", 1.0)) + float(xin_deng - nei_deng)


func da_yu_qi_dian() -> float:
	# 双重加压起点：E 正修正每档提前 30 秒（+1 → 210 秒，+2 → 180 秒）；
	# 负修正每档推迟 30 秒（-1 → 270 秒起，-2 → 300 秒起）
	return maxf(60.0, SHU_ZHI.DA_YU_JIA_YA_QI_DIAN - 30.0 * float(ya_li_xiu_zheng))


func da_yu_jian_ge() -> float:
	# A11 纯函数：25 秒线性收紧到 15 秒（到第 10 分钟）；
	# E 修正按档收紧/放宽 10%（+2 → ×0.8，-2 → ×1.2）
	var qi := da_yu_qi_dian()
	var zhong := SHU_ZHI.DA_YU_JIAN_GE_ZHONG_DIAN
	var bi := 0.0
	if zhong > qi:
		bi = clampf((ZhangBen.ju_nei_shi_jian - qi) / (zhong - qi), 0.0, 1.0)
	var jian_ge := lerpf(SHU_ZHI.DA_YU_JIAN_GE_QI_SHI, SHU_ZHI.DA_YU_JIAN_GE_MO, bi)
	return jian_ge * clampf(1.0 - 0.1 * float(ya_li_xiu_zheng), 0.8, 1.2)


func _geng_xin_hu_chi(delta: float) -> void:
	# A14：固定 20 秒节拍，和刷新档位脱钩（世界不围玩家转的支柱）
	_hu_chi_ji_shi += delta
	var bao_xian := 0
	while _hu_chi_ji_shi >= SHU_ZHI.NPC_HU_CHI_JIAN_GE and bao_xian < 4:
		_hu_chi_ji_shi -= SHU_ZHI.NPC_HU_CHI_JIAN_GE
		_hu_chi_ju_ding()
		_xu_ni_hu_chi(SHU_ZHI.NPC_HU_CHI_GAI_LV)  # 同一拍处理 8 个未加载房
		bao_xian += 1


func shua_xin_shang_xian(dang: int) -> int:
	# 刷新体型上限 = 基础 2 + 档数，封顶 10（策划案 8.4）
	# 纯函数：不读时间、不碰节点，测试可喂任意档数
	return mini(SHUA_XIN_JI_CHU + maxi(dang, 0), SHUA_XIN_FENG_DING)


func shua_xin_zui_di(_dang: int) -> int:
	# 刷新最小体型：恒为 1 级，低等级鱼全期可刷（2026-11-14 用户反馈「后期只剩高等级鱼」）
	# 参数保留：旧调用与测试仍传档位，行为不再随档位变化
	return 1


func kai_ju_shang_xian_ya_zhi(shang_xian: int, deng: int, ju_miao: float) -> int:
	# 批次 68 纯函数：开局发育保护——账本 Lv.≤KAI_JU_YA_DENG_JI 的开局期，
	# 刷新等级上限锚定「玩家开局可整吞的最大档」：开局统一 Lv.1（玩家 2 档 / 体型 2.0），
	# 整吞门槛 = 玩家体型 ÷ SHU_ZHI.TUN_CHI_BEI_LV(1.1) → floor(2.0 / 1.1) = 1 档小孩鱼；
	# 随存活时间线性放开：t=0 全压 1 档，t=KAI_JU_FANG_KAI_MIAO 起完全回原分布。
	# 开局期外原样返回（不影响中后期分布与大鱼专刷）
	if deng > KAI_JU_YA_DENG_JI:
		return shang_xian
	var ke_tun_dang := int(floorf(KAI_JU_WAN_JIA_TI_XING / SHU_ZHI.TUN_CHI_BEI_LV))
	var fang_kai := clampf(ju_miao / KAI_JU_FANG_KAI_MIAO, 0.0, 1.0)
	var ya_shang := float(ke_tun_dang) + float(maxi(shang_xian - ke_tun_dang, 0)) * fang_kai
	return mini(shang_xian, int(floorf(ya_shang)))


func lu_ren_bi_li(dang: int) -> float:
	# 最低等级鱼占比：0.7 → 0.56 → 0.45 … 每档 ×0.8，掉到 0.2 就不再降
	return maxf(LU_REN_ZUI_DI, lu_ren_zhan_bi * pow(LU_REN_JIAN_SHUAI, float(maxi(dang, 0))))


func ti_xing_quan_zhong(deng_ji: int, shang_xian: int) -> float:
	# 非小孩鱼的权重：体型越大权重越高（平方）；上限每档涨 1，分母随之变大 → 分布整体右移
	# 用「占上限的比例」而不是绝对等级，鲸鲨 10 级在哪个档都是最稀少的那一档
	return pow(float(maxi(deng_ji, 1)) / float(maxi(shang_xian, 1)), DA_YU_QUAN_ZHONG_ZHI_SHU)


func deng_ji_gai_lv(dang: int) -> PackedFloat32Array:
	# 纯函数：某一档刷出各体型等级的概率表（下标 = 等级，0 位不用，总和 = 1）
	# 两条分支：最低等级按时间衰减占比；更高等级按权重分配
	# 2026-11-02：最低等级随档抬高（shua_xin_zui_di），低于下限的等级概率直接为 0
	var shang_xian := shua_xin_shang_xian(dang)
	var zui_di := shua_xin_zui_di(dang)
	var biao: PackedFloat32Array = []
	biao.resize(SHUA_XIN_FENG_DING + 1)  # 下标 0~10：等级 10 也要放得下
	var di_ji_bi := lu_ren_bi_li(dang)
	biao[zui_di] = di_ji_bi
	var zong := 0.0
	for d in range(zui_di + 1, shang_xian + 1):
		zong += ti_xing_quan_zhong(d, shang_xian)
	if zong <= 0.0:
		biao[zui_di] = 1.0  # 只剩最低一级可刷：全场都是这一级
		return biao
	for d in range(zui_di + 1, shang_xian + 1):
		biao[d] = (1.0 - di_ji_bi) * ti_xing_quan_zhong(d, shang_xian) / zong
	return biao


func ting_zhi_shua_xin() -> void:
	# 决战期停刷：只停后续刷新与补鱼；已经在场的鱼保持原样，继续游、继续被吃
	# 幂等：重复调用不会重置任何东西，也不会清空现有 NPC
	shua_xin_ting_zhi = true
	if is_instance_valid(dingshi):
		dingshi.stop()
	qing_chu_qi_ta_fang_ji_lu()  # TASK-026：人类战开始后玩家不再换房，清掉不可达房间的雷达记录


func hui_fu_shua_xin() -> void:
	# 决战结束复刷（2026-11-29 三次遭遇）：船沉了、结局关闭了 → 回到正常生态继续刷鱼
	# 停刷时 dingshi 被 stop 过，这里要把下一轮排程重启；九房/无限世界两条主循环共用它
	shua_xin_ting_zhi = false
	if is_instance_valid(dingshi) and dingshi.is_stopped():
		_kai_xia_yi_lun()


func qing_chu_qi_ta_fang_ji_lu() -> void:
	# 人类战开始后玩家不再换房：其它房的鱼永远碰不到——清掉它们的记录，雷达不画不可达红点
	# 当前房记录保留：停刷不清存量（2026-11-02 拍板）
	if _fang_jian_yu_qun.is_empty():
		return
	if _wu_xian:
		# 无限世界（2026-11-29）：只清无实体记录（在场鱼继续游），玩家当前块不动
		for key in _quan_kuai_ming_dan():
			if key == _dang_qian_kuai:
				continue
			var ji_lu: Array = _kuai_ji_lu_qu(key)
			for i in range(ji_lu.size() - 1, -1, -1):
				var yu = ji_lu[i].get("node")
				if typeof(yu) == TYPE_NIL:
					ji_lu.remove_at(i)
		return
	for pian in range(JIU_FANG_SHU):
		if pian == _dang_qian_fang_jian:
			continue
		_fang_jian_yu_qun[pian].clear()


func yu_wang_shu(pian: int = -1) -> int:
	# 某房的鱼王数（默认当前房）：九房记录是权威；裸夹具（测试）退回直接子节点统计
	# 只数存活的记录：当前房同步会删死鱼记录，未加载房不会被同步，按节点有效性兜底
	if _wu_xian and pian < 0:
		# 无限世界（2026-11-29）：名额按「玩家所在块」读记录（祖海/外海同口径）
		if not is_instance_valid(_wu_xian_wan_jia):
			return 0
		var ji_lu_w := _kuai_ji_lu_qu(kuai_hao(_wu_xian_wan_jia.global_position))
		var shu_w := 0
		for rec in ji_lu_w:
			var jie = rec.get("node")
			if typeof(jie) != TYPE_NIL and (not is_instance_valid(jie) or jie.si_le):
				continue
			if int(rec.get("nei_deng", 1)) >= YuNpc.YU_WANG_DENG_JI:
				shu_w += 1
		return shu_w
	var p := _dang_qian_fang_jian if pian < 0 else pian
	if p < 0 or _fang_jian_yu_qun.is_empty():
		var shu := 0
		for zi in get_children():
			if zi is YuNpc and zi.yu_wang and not zi.si_le:
				shu += 1
		return shu
	p = clampi(p, 0, JIU_FANG_SHU - 1)
	var shu := 0
	for rec in _fang_jian_yu_qun[p]:
		var yu = rec.get("node")
		# TASK-026 补丁：已 queue_free 的节点 == null 为真，不能当未加载记录继续计数
		if typeof(yu) != TYPE_NIL and (not is_instance_valid(yu) or yu.si_le):
			continue
		if int(rec.get("nei_deng", 1)) >= YuNpc.YU_WANG_DENG_JI:
			shu += 1
	return shu


func hui_xie_ji_lu(yu: YuNpc) -> void:
	# 即时回写：鱼王晋升 / 满营养静默成长后同帧就要让记录跟上，不能等下一帧同步
	if _wu_xian:
		# 无限世界（2026-11-29）：实体可能属于任意块，全表找它的记录
		var rec := _zhao_shi_ti_ji_lu(yu)
		if rec.is_empty():
			return
		rec["ti"] = yu.tixing
		rec["nei_deng"] = yu.deng_ji_nei
		rec["nei_jing_yan"] = yu.jing_yan_nei
		rec["ying_yang"] = yu.ying_yang_zhi
		rec["man_yang"] = yu.man_yang_pin
		return
	if _fang_jian_yu_qun.is_empty() or _dang_qian_fang_jian < 0:
		return
	for rec in _fang_jian_yu_qun[_dang_qian_fang_jian]:
		if rec.get("node") == yu:
			rec["ti"] = yu.tixing
			rec["nei_deng"] = yu.deng_ji_nei
			rec["nei_jing_yan"] = yu.jing_yan_nei
			rec["ying_yang"] = yu.ying_yang_zhi
			rec["man_yang"] = yu.man_yang_pin
			return


func qie_huan_fang_jian(qu: Rect2, pian: int = -1) -> void:
	# 换房：保存并释放旧房实体 → 更新房间 → 按目标房记录加载；不再清场后整批补满
	var mu_biao := pian if pian >= 0 else qu_pian(qu)
	mu_biao = clampi(mu_biao, 0, JIU_FANG_SHU - 1)
	if _fang_jian_yu_qun.is_empty():
		_chu_shi_hua_jiu_fang()
	_bao_cun_dang_qian_fang_jian()
	fang_jian_qu = fang_jian_qu_an(mu_biao)
	_dang_qian_fang_jian = mu_biao
	_da_yu_ji_shi = 0.0
	# 全局 20 秒互吃节拍跨房连续：这里不重置 _hu_chi_ji_shi
	if shua_xin_ting_zhi:
		return
	var wan_jia_wei := _zhao_wan_jia_wei()
	_jia_zai_fang_jian(mu_biao, wan_jia_wei)
	_kai_xia_yi_lun()  # Timer.start 会重排当前等待，不会叠出第二个刷新循环


func qu_pian(qu: Rect2) -> int:
	# 房间矩形 → 房号 0..8：与 Main 的行优先规则一致，越界夹到边缘格
	var ge_x := clampi(int(floor(qu.position.x / FANG_JIAN_CHI_CUN.x)), 0, 2)
	var ge_y := clampi(int(floor(qu.position.y / FANG_JIAN_CHI_CUN.y)), 0, 2)
	return ge_y * 3 + ge_x


func fang_jian_qu_an(pian: int) -> Rect2:
	# 第 pian 格的房间矩形：不依赖 Main，测试与后台模拟可直接用
	var p := clampi(pian, 0, JIU_FANG_SHU - 1)
	var ge_x := p % 3
	var ge_y := int(floor(float(p) / 3.0))
	return Rect2(Vector2(ge_x * FANG_JIAN_CHI_CUN.x, ge_y * FANG_JIAN_CHI_CUN.y), FANG_JIAN_CHI_CUN)


func fang_jian_ji_lu(pian: int) -> Array:
	# 雷达只读接口：直接返回该房内部记录数组（调用方约定不修改、不保存引用）
	var p := clampi(pian, 0, JIU_FANG_SHU - 1)
	if _fang_jian_yu_qun.is_empty():
		return []
	return _fang_jian_yu_qun[p]


func _chu_shi_hua_jiu_fang() -> void:
	# 首次惰性初始化：9 个房间各预置固定数量记录；只有记录，不建节点
	# 此时 Main 已写入 ya_li_xiu_zheng，dang_qian_shang_xian() 是最终数量
	if not _fang_jian_yu_qun.is_empty():
		return
	var shang_xian := dang_qian_shang_xian()
	_fang_jian_yu_qun.clear()
	for pian in range(JIU_FANG_SHU):
		var ji_lu: Array = []
		var qu := fang_jian_qu_an(pian)
		for i in range(shang_xian):
			# 批次 41：按房间所属海区抽鱼——区域专属鱼只落在自己的海区
			var zhong: YuZhong = _chou_yu_zhong(pian)
			if zhong == null:
				break
			var wei := _sui_ji_fang_nei_dian(qu)
			var fang := 1.0 if randf() < 0.5 else -1.0
			var su := randf_range(zhong.sudu_fanwei.x, zhong.sudu_fanwei.y)
			ji_lu.append(_xin_ji_lu(zhong, wei, fang, su))
		_fang_jian_yu_qun.append(ji_lu)


func _xin_ji_lu(zhong: YuZhong, wei: Vector2, fang: float, su: float) -> Dictionary:
	# 一条鱼记录：未加载房只有这份数据；加载成实体后 node 指回实例
	return {
		"zhong": zhong,
		"wei": wei,
		"fang": fang,
		"su": su,
		"ti": float(zhong.dengji),
		"nei_deng": zhong.dengji,
		"nei_jing_yan": 0,
		"node": null,
		"ying_yang": -1.0,  # 隐藏营养值：<0 = 该记录尚未实例化（实体出生时 roll 后回写）
		"man_yang": false,  # 满营养标记
	}


func _sui_ji_fang_nei_dian(qu: Rect2) -> Vector2:
	# 房内随机落点：四边各留 40px，避免记录一出生就贴在边界上
	return Vector2(
		randf_range(qu.position.x + FANG_JIAN_NEI_BIAN_JU, qu.end.x - FANG_JIAN_NEI_BIAN_JU),
		randf_range(qu.position.y + FANG_JIAN_NEI_BIAN_JU, qu.end.y - FANG_JIAN_NEI_BIAN_JU))


func _jia_dao_fang_nei(wei: Vector2, pian: int) -> Vector2:
	# 把坐标夹回指定房间的 40px 边距内：记录与加载落点共用
	var qu := fang_jian_qu_an(pian)
	return Vector2(
		clampf(wei.x, qu.position.x + FANG_JIAN_NEI_BIAN_JU, qu.end.x - FANG_JIAN_NEI_BIAN_JU),
		clampf(wei.y, qu.position.y + FANG_JIAN_NEI_BIAN_JU, qu.end.y - FANG_JIAN_NEI_BIAN_JU))


func _zhao_wan_jia_wei() -> Vector2:
	# 玩家当前位置：加载时按它做贴脸保护；取不到返回 INF 哨兵，加载时跳过贴脸推挤
	# （不用房间中心兜底：测试夹具在树外调用时不该被“假玩家”推得满屋跑）
	if is_inside_tree():
		var wan := get_tree().get_first_node_in_group("player") as Node2D
		if wan != null:
			return wan.global_position
	return Vector2(INF, INF)


func _bao_cun_dang_qian_fang_jian() -> void:
	# 换房保存：实体状态回写记录 → 释放实体；记录保留，下次进房按它恢复
	if _dang_qian_fang_jian < 0 or _fang_jian_yu_qun.is_empty():
		return
	var ji_lu: Array = _fang_jian_yu_qun[_dang_qian_fang_jian]
	# 1) 回写；死鱼/失效节点直接从记录删除
	for i in range(ji_lu.size() - 1, -1, -1):
		var rec: Dictionary = ji_lu[i]
		var yu = rec.get("node")
		if typeof(yu) == TYPE_NIL:
			continue  # 未加载记录（例如停刷期换房）：原样保留，不能当死鱼删掉
		# TASK-026 补丁：已 queue_free 的鱼在字典里 == null 为真、typeof 仍是 OBJECT；
		# 换房保存时必须按“已失效”删记录，否则它会被 node=null 洗成一条永久虚拟红点
		if not is_instance_valid(yu) or yu.si_le:
			ji_lu.remove_at(i)
			continue
		rec["wei"] = _jia_dao_fang_nei(yu.position, _dang_qian_fang_jian)
		rec["ti"] = yu.tixing
		rec["nei_deng"] = yu.deng_ji_nei
		rec["nei_jing_yan"] = yu.jing_yan_nei
		rec["ying_yang"] = yu.ying_yang_zhi
		rec["man_yang"] = yu.man_yang_pin
		rec["su"] = yu.sudu
		rec["fang"] = yu.fangxiang
	# 2) 释放本条房的实体，记录里的引用清空
	for rec in ji_lu:
		var yu = rec.get("node")
		if is_instance_valid(yu):
			if yu.get_parent() == self:
				remove_child(yu)
			yu.queue_free()
		rec["node"] = null
	# 3) 对账清理：只遍历 YuQun 直接子节点，绝不按 yu_npc 组全表清理
	#    Main 下的鲸鲨 Boss 与教学脚本预排布鱼不是 YuQun 子节点，不能被换房误杀
	for zi in get_children():
		if zi is YuNpc and not zi.shi_boss:
			remove_child(zi)
			zi.queue_free()


func _jia_zai_fang_jian(pian: int, wan_jia_wei: Vector2) -> void:
	# 按记录加载目标房：恢复鱼种/速度/朝向/体型/隐藏成长；离玩家 <240px 的沿远离方向推开
	var ji_lu: Array = _fang_jian_yu_qun[pian]
	for rec in ji_lu:
		var zhong = rec.get("zhong")
		if zhong == null:
			continue
		var xin_yu: YuNpc = YU_NPC_CHANGJING.instantiate()
		xin_yu.yu_zhong = zhong
		xin_yu.sudu = float(rec.get("su", 100.0))
		xin_yu.fangxiang = float(rec.get("fang", -1.0))
		var luo_dian: Vector2 = _jia_dao_fang_nei(rec.get("wei", fang_jian_qu.get_center()), pian)
		luo_dian = _an_quan_jia_zai_dian(pian, luo_dian, wan_jia_wei)
		xin_yu.position = luo_dian
		# 恢复载荷必须在 add_child 前写入：_ready 末尾会覆盖默认的体型/隐藏成长/营养
		xin_yu.zai_ru_ti_xing(float(rec.get("ti", 1.0)),
				int(rec.get("nei_deng", 1)), int(rec.get("nei_jing_yan", 0)),
				float(rec.get("ying_yang", -1.0)), bool(rec.get("man_yang", false)))
		xin_yu.you_yu_qun_guan_li = true
		add_child(xin_yu)
		rec["node"] = xin_yu
		rec["wei"] = luo_dian


func _an_quan_jia_zai_dian(pian: int, luo_dian: Vector2, wan_jia_wei: Vector2) -> Vector2:
	# 贴脸保护：先沿远离玩家方向推到 240px；被房边夹回来后仍不够远，就退到最远象限中心
	if not (is_finite(wan_jia_wei.x) and is_finite(wan_jia_wei.y)):
		return luo_dian  # 取不到玩家（树外夹具）：不做推挤
	if luo_dian.distance_to(wan_jia_wei) >= JIA_ZAI_AN_QUAN_JIAN_JU:
		return luo_dian
	var tui := luo_dian - wan_jia_wei
	if tui.length_squared() < 0.001:
		tui = Vector2.RIGHT
	var dian := _jia_dao_fang_nei(wan_jia_wei + tui.normalized() * JIA_ZAI_AN_QUAN_JIAN_JU, pian)
	if dian.distance_to(wan_jia_wei) >= JIA_ZAI_AN_QUAN_JIAN_JU:
		return dian
	# 房角兜底：1376×768 下任意玩家位置到最远象限中心都 ≥240px
	var qu := fang_jian_qu_an(pian)
	var si_ge: Array[Vector2] = [
		Vector2(qu.position.x + qu.size.x * 0.25, qu.position.y + qu.size.y * 0.25),
		Vector2(qu.position.x + qu.size.x * 0.75, qu.position.y + qu.size.y * 0.25),
		Vector2(qu.position.x + qu.size.x * 0.25, qu.position.y + qu.size.y * 0.75),
		Vector2(qu.position.x + qu.size.x * 0.75, qu.position.y + qu.size.y * 0.75),
	]
	var zui_yuan := si_ge[0]
	var zui_da := -1.0
	for ge in si_ge:
		var dian_ge := _jia_dao_fang_nei(ge, pian)
		var ju := dian_ge.distance_squared_to(wan_jia_wei)
		if ju > zui_da:
			zui_da = ju
			zui_yuan = dian_ge
	return zui_yuan


func _jia_zhu_dang_qian_fang_jian() -> void:
	# 托管鱼不再被相机出屏回收；改为夹在房间外扩 60px 的缓冲带内，越界当帧夹回并翻转
	if _dang_qian_fang_jian < 0 or _fang_jian_yu_qun.is_empty():
		return
	var bian := fang_jian_qu.grow(FANG_JIAN_WAI_BIAN_JU)
	for rec in _fang_jian_yu_qun[_dang_qian_fang_jian]:
		var yu = rec.get("node")
		if yu == null or not is_instance_valid(yu) or yu.si_le:
			continue
		var wei: Vector2 = yu.position
		if wei.x < bian.position.x:
			wei.x = bian.position.x
			yu.fangxiang = 1.0
		elif wei.x > bian.end.x:
			wei.x = bian.end.x
			yu.fangxiang = -1.0
		if wei.y < bian.position.y:
			wei.y = bian.position.y
		elif wei.y > bian.end.y:
			wei.y = bian.end.y
		if wei != yu.position:
			yu.position = wei


func _tong_bu_dang_qian_fang_jian() -> void:
	# 记录唯一权威：当前房实体每帧回写记录；被吃/失效实体直接删除记录
	if _dang_qian_fang_jian < 0 or _fang_jian_yu_qun.is_empty():
		return
	var ji_lu: Array = _fang_jian_yu_qun[_dang_qian_fang_jian]
	for i in range(ji_lu.size() - 1, -1, -1):
		var rec: Dictionary = ji_lu[i]
		var yu = rec.get("node")
		if typeof(yu) == TYPE_NIL:
			continue  # 停刷期换房只换房号不加载：记录保留，等下次加载
		# TASK-026 补丁：queue_free 后的节点在字典里 == null 为真、typeof 仍是 OBJECT。
		# 不能被上面的“未加载记录”分支吞掉，否则这条记录永远删不掉，雷达按最后位置留下红点
		if not is_instance_valid(yu) or yu.si_le:
			ji_lu.remove_at(i)
			continue
		rec["wei"] = yu.position
		rec["ti"] = yu.tixing
		rec["nei_deng"] = yu.deng_ji_nei
		rec["nei_jing_yan"] = yu.jing_yan_nei
		rec["ying_yang"] = yu.ying_yang_zhi
		rec["man_yang"] = yu.man_yang_pin
		rec["su"] = yu.sudu
		rec["fang"] = yu.fangxiang


func _on_dingshi_timeout() -> void:
	# 停刷后不再补鱼，也不重新排程：让定时器彻底安静下来
	if shua_xin_ting_zhi:
		return
	if ZhangBen.jin_hua_dong_jie:
		_kai_xia_yi_lun()  # 进化时停（2026-11-27）：这 5 秒不刷鱼，只把下一轮排到演出之后
		return
	# 持续补充：没到上限就再刷一条；满了也照常等下一轮（鱼被吃掉后马上会有新的补进来）
	if _dangqian_yu_shu() < dang_qian_shang_xian():
		_shengcheng_yi_tiao()
	_kai_xia_yi_lun()


func _kai_xia_yi_lun() -> void:
	# 随机间隔：不给玩家“整点来一波”的机械感
	# E3：压力正修正把间隔收紧（+2 → ×0.8），负修正放宽（-2 → ×1.2）
	# 批次 36：鱼群迁徙事件把间隔 ÷2（生成节奏 ×2，结束还原）
	# 批次 46：每日挑战「鱼群涌潮」密度 ×1.5 → 间隔再 ÷1.5（非挑战局恒 1.0）
	dingshi.start(randf_range(ZUI_XIAO_JIAN_GE, ZUI_DA_JIAN_GE) * shua_xin_jian_ge_bei()
			/ shi_jian_mi_du_bei / MeiRiTiaoZhan.mi_du_bei())


func dang_qian_shang_xian() -> int:
	# E3：同屏数量也随压力微调（每档 ±5 条，保底 8 条）；0 压力时仍是 35
	# 批次 36：鱼群迁徙事件把生成上限 ×2（结束还原，多余鱼自然消化）
	# 批次 46：每日挑战「鱼群涌潮」同屏上限 ×1.5（非挑战局恒 1.0）
	return maxi(8, int(round(float(zuida_shuliang + 5 * ya_li_xiu_zheng) * shi_jian_mi_du_bei
			* MeiRiTiaoZhan.mi_du_bei())))


func shua_xin_jian_ge_bei() -> float:
	# E3：普通刷新节奏倍率，0 压力恒为 1.0
	return clampf(1.0 - 0.1 * float(ya_li_xiu_zheng), 0.8, 1.2)


func _dangqian_yu_shu() -> int:
	# 只数 YuNpc 子节点（Dingshi 也是子节点，不能直接用 get_child_count）
	var shu := 0
	for zi in get_children():
		if zi is YuNpc:
			shu += 1
	return shu


func _shengcheng_yi_tiao() -> bool:
	# 生成一条鱼；没有符合当前刷新上限的鱼种时返回 false（调用方据此收手）
	# 停刷后这里是最后一道闸：任何调用路径都不会再新增鱼
	if shua_xin_ting_zhi:
		return false
	var zhong: YuZhong = _chou_yu_zhong()
	if zhong == null:
		return false
	_sheng_yu(zhong)
	return true


func _shengcheng_da_yu() -> bool:
	# A11 旧路径（保留供门禁测试与潜在回退）：无视档位概率抽「玩家等级 +2 以上」的大体型
	# A 方案下实际刷新走 _shengcheng_gao_ying_yang：出生全 1 级，威胁靠满营养成长涌现
	if shua_xin_ting_zhi or _dangqian_yu_shu() >= dang_qian_shang_xian():
		return false
	var zhong: YuZhong = _chou_da_yu_zhong()
	if zhong == null:
		return false
	_sheng_yu(zhong)
	return true


func _shengcheng_gao_ying_yang() -> bool:
	# A11 高营养专线（提案 4A）：从普通池抽鱼种，注入「强制满营养 + 营养上沿」出生。
	# 同屏满营养唯一（提案 3.2）：已有满营养成长鱼时不再叠加，本拍跳过——这是全图威胁的稀缺性闸门。
	if shua_xin_ting_zhi or _dangqian_yu_shu() >= dang_qian_shang_xian():
		return false
	if not YING_YANG.man_yang_tong_ping_ke_sheng(_tong_ping_man_yang_shu()):
		return false
	var zhong: YuZhong = _chou_yu_zhong()
	if zhong == null:
		return false
	_sheng_yu(zhong, {"qiang_zhi_man_yang": true, "qiang_zhi_ying_yang_shang_xian": true})
	return true


func _tong_ping_man_yang_shu() -> int:
	# 同屏满营养成长鱼计数：当前房实体 + 其余房登记表里的满营养标记（全图唯一口径）
	var shu := 0
	for zi in get_children():
		if zi is YuNpc and zi.man_yang_pin and not zi.si_le:
			shu += 1
	for pian in range(JIU_FANG_SHU):
		if pian == _dang_qian_fang_jian:
			continue
		for rec in _fang_jian_yu_qun[pian]:
			var man_huo = rec.get("node")
			if typeof(man_huo) != TYPE_NIL and is_instance_valid(man_huo) and not man_huo.si_le:
				continue  # 活实体已由上面的子节点统计，不重复计数
			if rec.get("man_yang", false):
				shu += 1
	return shu


func _sheng_yu(zhong: YuZhong, zai_he: Dictionary = {}) -> void:
	# 生成入口（批次 41）：群游鱼（te_xing = qun_you）首条落水后立刻补足同种小队——
	# 成群刷新、群体密集；上限/停刷兜底照常生效，补刷的鱼不带注入载荷
	_sheng_yu_dan(zhong, zai_he)
	if zhong != null and zhong.te_xing == &"qun_you" and not shua_xin_ting_zhi:
		for _i in range(maxi(QUN_YOU_TIAO_SHU - 1, 0)):
			if _dangqian_yu_shu() >= dang_qian_shang_xian():
				return
			_sheng_yu_dan(zhong, {})


func _sheng_yu_dan(zhong: YuZhong, zai_he: Dictionary = {}) -> void:
	# 生成一条指定鱼种的 NPC：普通刷新与高营养专刷共用；生成后统一登记记录
	# zai_he：生成前注入的字段载荷（如 A11 强制满营养），必须在 add_child 前写入供 _ready 读取
	var xin_yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	xin_yu.yu_zhong = zhong  # 数据注入必须在 add_child 前：_ready 要读它
	if _wu_xian:
		# 无限世界（2026-11-29）：出生带跟着视野走（祖海/外海都从画面外游入）；
		# 外海按环数直接成体（不锁出生级），祖海保持出生锁 1 级的温和口径
		var ring := _dang_qian_kuai_ring()
		var wai_deng := -1
		if ring > 0:
			var fan := wai_hai_deng_ji_fan_wei(ring)
			wai_deng = randi_range(maxi(fan.x, int(zhong.dengji)), fan.y)
			xin_yu.chu_sheng_suo_ding = false
			xin_yu.zai_ru_ti_xing(float(wai_deng), wai_deng, 0, -1.0, false)
		else:
			xin_yu.chu_sheng_suo_ding = true
		for key in zai_he.keys():
			xin_yu.set(key, zai_he[key])
		xin_yu.sudu = randf_range(zhong.sudu_fanwei.x, zhong.sudu_fanwei.y)
		var shi := _shi_jiao_fan_wei()
		# 批次 72：出生带外移——80% 随机方向环带 [2200, 4400]（从远处游进来，消除出生即贴脸），
		# 20% 走视口外近带（120~240px，保持左右两侧进鱼口径）补密度
		var zhong_xin := shi.get_center()
		if _wu_xian_wan_jia != null and is_instance_valid(_wu_xian_wan_jia):
			zhong_xin = _wu_xian_wan_jia.global_position
		if randf() < SHUA_XIN_JIN_DAI_GAI_LV:
			var gao := randf_range(shi.position.y + FANG_JIAN_WAI_BIAN_JU, shi.end.y - FANG_JIAN_WAI_BIAN_JU)
			var tui := randf_range(SHUA_XIN_JIN_DAI_JIN, SHUA_XIN_JIN_DAI_YUAN)
			if randf() < 0.5:
				xin_yu.fangxiang = 1.0
				xin_yu.position = Vector2(shi.position.x - tui, gao)
			else:
				xin_yu.fangxiang = -1.0
				xin_yu.position = Vector2(shi.end.x + tui, gao)
		else:
			var huan_fang := Vector2.RIGHT.rotated(randf() * TAU)
			var huan_ju := randf_range(SHUA_XIN_HUAN_JIN, SHUA_XIN_HUAN_YUAN)
			xin_yu.position = zhong_xin + huan_fang * huan_ju
			var ru_fang := zhong_xin - xin_yu.position
			xin_yu.fangxiang = 1.0 if ru_fang.x > 0.0 else -1.0  # 贴图朝向玩家：从环带游进来
		xin_yu.you_yu_qun_guan_li = true
		add_child(xin_yu)
		var rec := _xin_ji_lu(zhong, xin_yu.position, xin_yu.fangxiang, xin_yu.sudu)
		if wai_deng > 0:
			rec["ti"] = float(wai_deng)
			rec["nei_deng"] = wai_deng
		rec["node"] = xin_yu
		_bao_zheng_kuai(kuai_hao(xin_yu.position)).append(rec)
		return
	# A 方案出生锁 1 级（提案 4A）：刷新只定鱼种+营养，体型交给成长系统涌现；首领不受锁
	xin_yu.chu_sheng_suo_ding = true
	for key in zai_he.keys():
		xin_yu.set(key, zai_he[key])
	xin_yu.sudu = randf_range(zhong.sudu_fanwei.x, zhong.sudu_fanwei.y)
	var qu := fang_jian_qu
	# 出生带：房间左右边缘外 0~60px；相机 limit 裁掉房外部分，画面上仍是“从屏幕边游入”
	var gao := randf_range(qu.position.y + FANG_JIAN_WAI_BIAN_JU, qu.end.y - FANG_JIAN_WAI_BIAN_JU)
	var tui := randf_range(0.0, FANG_JIAN_WAI_BIAN_JU)
	if randf() < 0.5:
		xin_yu.fangxiang = 1.0  # 从左边进，向右游
		xin_yu.position = Vector2(qu.position.x - tui, gao)
	else:
		xin_yu.fangxiang = -1.0  # 从右边进，向左游
		xin_yu.position = Vector2(qu.end.x + tui, gao)
	xin_yu.you_yu_qun_guan_li = true  # 由鱼群按房间边界管理，关闭相机出屏回收
	add_child(xin_yu)  # 进树：触发 NPC 的 _ready
	# 统一登记记录：Dingshi 补鱼、A11 专刷都必须走这里，禁止绕过
	if _fang_jian_yu_qun.is_empty() or _dang_qian_fang_jian < 0:
		return
	var rec := _xin_ji_lu(zhong, xin_yu.position, xin_yu.fangxiang, xin_yu.sudu)
	rec["node"] = xin_yu
	_fang_jian_yu_qun[_dang_qian_fang_jian].append(rec)


func _chou_da_yu_zhong() -> YuZhong:
	# A11：从「≥ 玩家 +2 级」里按等级加权抽（越大越可能），体型不够时返回 null
	# A12 保护期同样约束大体型专刷：前 120 秒不刷 ≥ 玩家 +3 的大鱼（= 只能刷 +2）
	var zui_di := ZhangBen.deng_ji + SHU_ZHI.DA_YU_CHA_JI
	var zui_gao := SHUA_XIN_FENG_DING
	if ZhangBen.ju_nei_shi_jian < SHU_ZHI.BAO_HU_SHI_JIAN:
		zui_gao = ZhangBen.deng_ji + SHU_ZHI.BAO_HU_CHA_JI - 1
	var ke_xuan: Array[YuZhong] = []
	var zong := 0.0
	for z in yu_zhong_zu:
		if z == null or z.dengji < zui_di or z.dengji > zui_gao:
			continue
		if not _zai_chou_yu_pai(z, _dang):
			continue  # A11 同样排除退池鱼种：否则 Lv.9 空档会抽到暗影剑鱼
		if not _qu_yu_ke_shua(z, _dang_qian_qu_pian()):
			continue  # 批次 41：区域专属鱼不进 A11 大鱼专线（只在所属海区普通刷新）
		ke_xuan.append(z)
		zong += float(z.dengji)
	if ke_xuan.is_empty() or zong <= 0.0:
		return null
	var dian := randf() * zong
	for z in ke_xuan:
		dian -= float(z.dengji)
		if dian <= 0.0:
			return z
	return ke_xuan.back()


func _hu_chi_ju_ding() -> void:
	# A14：全局扫一遍，每条鱼找「半径 140px 内、体型 ≥ 自己 1.1 倍」的最近目标，
	# 35% 概率直接吞掉（走 YuNpc._tun_diao：吃方拿隐藏经验，被吃方正常死亡/放毒）
	var yu_men: Array[YuNpc] = []
	for zi in get_children():
		if zi is YuNpc and not zi.si_le:
			yu_men.append(zi)
	for i in yu_men.size():
		var chi_zhe := yu_men[i]
		if chi_zhe.si_le:
			continue
		var zui_xiao: YuNpc = null
		var zui_ti := INF
		var zui_ju := INF
		for j in yu_men.size():
			if i == j:
				continue
			var mu := yu_men[j]
			if mu.si_le:
				continue
			if mu.yu_wang:
				continue  # TASK-026：鱼王不参与 NPC 互吃（只能被玩家打到败退）
			if chi_zhe.tixing < mu.tixing * SHU_ZHI.TUN_CHI_BEI_LV:
				continue
			var ju := chi_zhe.global_position.distance_to(mu.global_position)
			if ju > SHU_ZHI.NPC_HU_CHI_BAN_JING:
				continue
			# 体型最小优先、距离次之：留下来的小鱼先被吃掉，不占场景（与未加载房同口径）
			if mu.tixing < zui_ti - 0.0001:
				zui_ti = mu.tixing
				zui_ju = ju
				zui_xiao = mu
			elif absf(mu.tixing - zui_ti) <= 0.0001 and ju < zui_ju:
				zui_ju = ju
				zui_xiao = mu
		if zui_xiao == null:
			continue
		if randf() >= SHU_ZHI.NPC_HU_CHI_GAI_LV:
			continue
		chi_zhe._tun_diao(zui_xiao)


func _xu_ni_you_dong(delta: float) -> void:
	# 未加载房轻量模拟：0.25 秒推进一拍；只改记录字典，不实例化任何节点
	_xu_ni_you_dong_ji_shi += delta
	var bao_xian := 0
	while _xu_ni_you_dong_ji_shi >= XU_NI_YOU_DONG_JIAN_GE and bao_xian < 8:
		_xu_ni_you_dong_ji_shi -= XU_NI_YOU_DONG_JIAN_GE
		_xu_ni_you_dong_yi_pai(XU_NI_YOU_DONG_JIAN_GE)
		bao_xian += 1


func _xu_ni_you_dong_yi_pai(bu_chang: float) -> void:
	if _fang_jian_yu_qun.is_empty():
		return
	for pian in range(JIU_FANG_SHU):
		# 无限世界（2026-11-29）：当前块也可能有无实体记录、别的块也可能有实体；
		# 统一按「记录有没有活实体」判定——旧模式下等价于只跳过当前房
		var ji_lu: Array = _fang_jian_yu_qun[pian]
		var qu := fang_jian_qu_an(pian)
		var nei := qu.grow(-FANG_JIAN_NEI_BIAN_JU)
		for i in range(ji_lu.size()):
			var rec: Dictionary = ji_lu[i]
			var huo = rec.get("node")
			if typeof(huo) != TYPE_NIL and is_instance_valid(huo) and not huo.si_le:
				continue  # 有实体：游动交给实体 AI，记录由同步回写
			var wei: Vector2 = rec.get("wei", qu.get_center())
			var fang: float = float(rec.get("fang", -1.0))
			var su: float = float(rec.get("su", 100.0))
			var mu_biao = _xu_ni_zhao_xiao_yu(ji_lu, i)
			if mu_biao != null:
				# 感知范围内有更小的鱼：朝它靠近（保持“大鱼吃小鱼”的生态感）
				var cha: Vector2 = mu_biao.get("wei", wei) - wei
				if cha.length_squared() > 0.001:
					wei += cha.normalized() * su * bu_chang
					fang = 1.0 if cha.x >= 0.0 else -1.0
			else:
				wei.x += fang * su * bu_chang
			# 碰房边反弹：记录始终留在房内 40px 边距
			if wei.x < nei.position.x:
				wei.x = nei.position.x
				fang = 1.0
			elif wei.x > nei.end.x:
				wei.x = nei.end.x
				fang = -1.0
			wei.y = clampf(wei.y, nei.position.y, nei.end.y)
			rec["wei"] = wei
			rec["fang"] = fang


func _xu_ni_zhao_xiao_yu(ji_lu: Array, zi_index: int):
	# 在感知半径内找“最近的更小鱼”；没找到返回 null
	var rec: Dictionary = ji_lu[zi_index]
	var zi_ti := float(rec.get("ti", 1.0))
	var gan := maxf(80.0, zi_ti * SHU_ZHI.NPC_GAN_ZHI_MEI_TI)
	var zui_jin: Dictionary = {}
	var zui_ju := gan
	for j in range(ji_lu.size()):
		if j == zi_index:
			continue
		var mu: Dictionary = ji_lu[j]
		if float(mu.get("ti", 1.0)) >= zi_ti:
			continue  # 只追更小的
		var ju: float = (mu.get("wei", Vector2.ZERO) as Vector2).distance_to(rec.get("wei", Vector2.ZERO))
		if ju <= zui_ju:
			zui_ju = ju
			zui_jin = mu
	return zui_jin if not zui_jin.is_empty() else null


func _xu_ni_hu_chi(gai_lv := -1.0) -> void:
	# 未加载房虚拟互吃：同房 140px、体型 ≥ 对方 ×1.1、35% 概率；优先吃最小的
	if _fang_jian_yu_qun.is_empty():
		return
	if gai_lv < 0.0:
		gai_lv = SHU_ZHI.NPC_HU_CHI_GAI_LV
	for pian in range(JIU_FANG_SHU):
		if pian == _dang_qian_fang_jian:
			continue
		var ji_lu: Array = _fang_jian_yu_qun[pian]
		var i := 0
		while i < ji_lu.size():
			var chi: Dictionary = ji_lu[i]
			var chi_huo = chi.get("node")
			if typeof(chi_huo) != TYPE_NIL and is_instance_valid(chi_huo) and not chi_huo.si_le:
				i += 1  # 无限世界（2026-11-29）：有实体的记录交给实体互吃，这里只动纯记录
				continue
			var zui_xiao_idx := -1
			var zui_ti := INF
			var zui_ju := INF
			for j in range(ji_lu.size()):
				if j == i:
					continue
				var mu: Dictionary = ji_lu[j]
				var mu_huo = mu.get("node")
				if typeof(mu_huo) != TYPE_NIL and is_instance_valid(mu_huo) and not mu_huo.si_le:
					continue  # 活实体记录不做虚拟猎物：实体有自己的互吃判定
				if int(mu.get("nei_deng", 1)) >= YuNpc.YU_WANG_DENG_JI:
					continue  # TASK-026：鱼王不参与虚拟互吃
				if float(chi.get("ti", 1.0)) < float(mu.get("ti", 1.0)) * SHU_ZHI.TUN_CHI_BEI_LV:
					continue
				var ju: float = (mu.get("wei", Vector2.ZERO) as Vector2).distance_to(
						chi.get("wei", Vector2.ZERO))
				if ju > SHU_ZHI.NPC_HU_CHI_BAN_JING:
					continue
				# 体型最小优先、距离次之：小鱼先被吃掉，不占场景
				if float(mu.get("ti", 1.0)) < zui_ti - 0.0001:
					zui_ti = float(mu.get("ti", 1.0))
					zui_ju = ju
					zui_xiao_idx = j
				elif absf(float(mu.get("ti", 1.0)) - zui_ti) <= 0.0001 and ju < zui_ju:
					zui_ju = ju
					zui_xiao_idx = j
			if zui_xiao_idx >= 0 and randf() < gai_lv:
				_xu_ni_chi_diao(chi, ji_lu[zui_xiao_idx], pian)
				ji_lu.remove_at(zui_xiao_idx)
				if zui_xiao_idx < i:
					i -= 1  # 被吃的是前面的记录：游标回退一格
			i += 1


func _xu_ni_chi_diao(chi: Dictionary, mu: Dictionary, pian: int) -> void:
	# 虚拟吃：吃方按被吃方鱼种分值加隐藏经验，按同一张升级表可能连升体型
	# TASK-026：隐藏等级跨 10 晋升鱼王（+2 体型）；该房名额满则停在 9 级并保留溢出经验
	var zhong = mu.get("zhong")
	if zhong != null:
		chi["nei_jing_yan"] = int(chi.get("nei_jing_yan", 0)) + int(zhong.fenzhi)
	while int(chi.get("nei_jing_yan", 0)) >= _sheng_ji_yu_zhi_nei(int(chi.get("nei_deng", 1))):
		var jiu_deng := int(chi.get("nei_deng", 1))
		var xin_deng := jiu_deng + 1
		if jiu_deng < YuNpc.YU_WANG_DENG_JI and xin_deng >= YuNpc.YU_WANG_DENG_JI \
				and yu_wang_shu(pian) >= YuNpc.YU_WANG_MEI_FANG_SHANG_XIAN:
			break  # 名额满：停在 9 级，经验留着
		var yu_zhi := _sheng_ji_yu_zhi_nei(jiu_deng)
		chi["nei_jing_yan"] = int(chi.get("nei_jing_yan", 0)) - yu_zhi
		chi["nei_deng"] = xin_deng
		var ti_jia := 1.0
		if jiu_deng < YuNpc.YU_WANG_DENG_JI and xin_deng >= YuNpc.YU_WANG_DENG_JI:
			ti_jia += YuNpc.YU_WANG_TI_XING_JIA  # 跨阈值只加一次
		chi["ti"] = float(chi.get("ti", 1.0)) + ti_jia


func _sheng_ji_yu_zhi_nei(nei_deng: int) -> int:
	# 与 YuNpc._sheng_ji_yu_zhi 同表同公式：虚拟成长与实体成长不出现两套曲线
	return ceili(SHENG_JI_BIAO.ji_chu * pow(SHENG_JI_BIAO.zeng_zhang, maxi(nei_deng, 0)))


func _dang_ti_tao_tai_he_bu_di() -> void:
	# 每档：未加载房淘汰最小的约 20%，补同数量当前档新鱼；再按 60% 保底补齐，防止灭绝
	if _fang_jian_yu_qun.is_empty():
		return
	var bao_di := maxi(8, int(float(dang_qian_shang_xian()) * WEI_JIA_ZAI_BAO_DI_BI_LI))
	for pian in range(JIU_FANG_SHU):
		if pian == _dang_qian_fang_jian:
			continue  # 当前房走 Dingshi 节奏，不在这里整批换
		var ji_lu: Array = _fang_jian_yu_qun[pian]
		# 无限世界（2026-11-29）：有活实体的记录是场上的鱼，档位淘汰只从纯记录里挑
		var ke_tao: Array[int] = []
		for idx in range(ji_lu.size()):
			var tao_huo = ji_lu[idx].get("node")
			if typeof(tao_huo) != TYPE_NIL and is_instance_valid(tao_huo) and not tao_huo.si_le:
				continue
			ke_tao.append(idx)
		var tao := 0
		if not ke_tao.is_empty():
			tao = maxi(1, int(floor(float(ke_tao.size()) * DANG_WEI_TAO_TAI_BI_LI)))
			var pai: Array[int] = []
			pai.assign(ke_tao)
			pai.sort_custom(func(a, b): return float(ji_lu[a]["ti"]) < float(ji_lu[b]["ti"]))
			var shan := {}
			for k in range(tao):
				shan[pai[k]] = true
			var xin: Array = []
			for idx in range(ji_lu.size()):
				if not shan.has(idx):
					xin.append(ji_lu[idx])
			_fang_jian_yu_qun[pian] = xin
			ji_lu = xin
		for k in range(tao):
			_tian_ji_lu_dang_qian(pian)
		while ji_lu.size() < bao_di:
			if not _tian_ji_lu_dang_qian(pian):
				break  # 没有可刷鱼种：停止补齐，等下个档位再试


func _tian_ji_lu_dang_qian(pian: int) -> bool:
	# 从房边补一条当前档新记录：左/右边缘内 40px，朝向房内
	# 批次 41：这里补的是「pian 号海区」的记录，抽鱼必须按该海区的专属池走
	var zhong: YuZhong = _chou_yu_zhong(pian)
	if zhong == null:
		return false
	var qu := fang_jian_qu_an(pian)
	var x := qu.position.x + FANG_JIAN_NEI_BIAN_JU
	if randf() < 0.5:
		x = qu.end.x - FANG_JIAN_NEI_BIAN_JU
	var y := randf_range(qu.position.y + FANG_JIAN_NEI_BIAN_JU, qu.end.y - FANG_JIAN_NEI_BIAN_JU)
	var fang := 1.0 if x <= qu.get_center().x else -1.0
	var su := randf_range(zhong.sudu_fanwei.x, zhong.sudu_fanwei.y)
	_fang_jian_yu_qun[pian].append(_xin_ji_lu(zhong, Vector2(x, y), fang, su))
	return true


func _zai_chou_yu_pai(zhong: YuZhong, dang: int) -> bool:
	# 野外抽样集合判定：狮子鱼在最低两档（40 秒前）不出现
	if zhong == null:
		return false
	if zhong.bian_hao == &"cheng_yu" and dang < DU_YU_ZUI_DI_DANG:
		return false
	return true


func _dang_qian_qu_pian() -> int:
	# 批次 41：当前所在海区 pian（0..8 行优先九宫格）；外海/未接管返回 -1——
	# 区域专属鱼是祖海九宫的土著，外海与未初始化状态一律抽不到
	if _wu_xian:
		if _shi_he_xin(_dang_qian_kuai):
			return _dang_qian_kuai.y * 3 + _dang_qian_kuai.x
		return -1
	return _dang_qian_fang_jian


func _qu_yu_ke_shua(zhong: YuZhong, pian: int) -> bool:
	# 批次 41：区域专属鱼只在所属海区出现（qu_yu < 0 = 全域通用鱼种）
	if zhong == null:
		return false
	if zhong.qu_yu < 0:
		return true
	return pian >= 0 and zhong.qu_yu == pian


func _qu_yu_shua_yu_bei(zhong: YuZhong, pian: int) -> float:
	# 批次 44：图鉴集齐该海区 → 本区专属鱼抽中权重 ×CunDang.HAI_QU_SHUA_YU_BEI（其余恒 1.0）
	# 抽鱼路径（_chou_yu_zhong 加权与去加权两处）乘同一系数，概率分布才会真的偏斜
	if zhong == null or pian < 0 or zhong.qu_yu != pian:
		return 1.0
	var cun := get_node_or_null("/root/CunDang")
	if cun == null or not cun.yi_ling_hai_qu.has(pian):
		return 1.0
	return float(cun.HAI_QU_SHUA_YU_BEI)


func _chou_yu_zhong(pian := -1) -> YuZhong:
	# 按当前档位的概率表抽一条：同等级的鱼等分该等级的概率
	# 批次 41：pian >= 0 = 为指定海区抽鱼（九房预置/记录补齐用）；-1 = 抽当前所在海区
	# 某等级暂时没有鱼种（比如 Lv.8/9 还没做）时，那份概率自动摊给其它等级，不会崩、不会刷空
	var mu_pian := _dang_qian_qu_pian() if pian < 0 else pian
	var shang_xian := shua_xin_shang_xian(_dang)
	var zui_di := shua_xin_zui_di(_dang)
	# A12 前 2 分钟保护：不刷 ≥ 玩家 +3 级的大体型（上限压到玩家 +2）
	if ZhangBen.ju_nei_shi_jian < SHU_ZHI.BAO_HU_SHI_JIAN:
		shang_xian = mini(shang_xian, ZhangBen.deng_ji + SHU_ZHI.BAO_HU_CHA_JI - 1)
	# 批次 68：开局发育保护——Lv.≤2 的前 60 秒把上限压到「开局可整吞的最大档（1 档）」，随存活时间线性放开
	shang_xian = kai_ju_shang_xian_ya_zhi(shang_xian, ZhangBen.deng_ji, ZhangBen.ju_nei_shi_jian)
	var biao := deng_ji_gai_lv(_dang)
	var mei_ji_shu := {}  # 等级 → 该等级有几条鱼
	for z in yu_zhong_zu:
		if z == null or z.dengji < zui_di or z.dengji > shang_xian:
			continue
		if not _zai_chou_yu_pai(z, _dang):
			continue
		if not _qu_yu_ke_shua(z, mu_pian):
			continue  # 区域专属鱼只进所属海区的抽鱼池
		mei_ji_shu[z.dengji] = mei_ji_shu.get(z.dengji, 0) + 1
	if mei_ji_shu.is_empty():
		return null  # 数据表里没有够小的鱼：这一轮刷不出来
	var zong := 0.0
	for z in yu_zhong_zu:
		if z == null or z.dengji < zui_di or z.dengji > shang_xian:
			continue
		if not _zai_chou_yu_pai(z, _dang):
			continue
		if not _qu_yu_ke_shua(z, mu_pian):
			continue
		zong += biao[z.dengji] / float(mei_ji_shu[z.dengji]) * _qu_yu_shua_yu_bei(z, mu_pian)
	if zong <= 0.0:
		return null
	var dian := randf() * zong
	for z in yu_zhong_zu:
		if z == null or z.dengji < zui_di or z.dengji > shang_xian:
			continue
		if not _zai_chou_yu_pai(z, _dang):
			continue
		if not _qu_yu_ke_shua(z, mu_pian):
			continue
		dian -= biao[z.dengji] / float(mei_ji_shu[z.dengji]) * _qu_yu_shua_yu_bei(z, mu_pian)
		if dian <= 0.0:
			return z
	return null


func _shi_jiao_fan_wei() -> Rect2:
	# 相机在世界里的可视矩形；用 get_screen_center_position() 才能算上 limit 与平滑
	var pingmu := get_viewport_rect().size
	var shi_jiao := get_viewport().get_camera_2d()
	if shi_jiao != null:
		return Rect2(shi_jiao.get_screen_center_position() - pingmu * 0.5, pingmu)
	return Rect2(Vector2.ZERO, pingmu)


# ============================================================================
# 无限世界（2026-11-29）：祖海九宫之外四向外海分块生成
# 祖海（核心九宫）保持温和生态（出生锁 1 级 + 时间档位 + 暗池成长）；
# 外海块按「环数」定成色——离出生点越远鱼越大越凶；出生点与固定物留在原点。
# ============================================================================

func kai_qi_wu_xian(wan_jia: Node2D) -> void:
	# Main 开局注入玩家：祖海九宫照旧预置记录，随后按窗口管理实体进出
	_wu_xian = true
	_wu_xian_wan_jia = wan_jia
	if _fang_jian_yu_qun.is_empty():
		_chu_shi_hua_jiu_fang()
	_guan_li_chuang_kou()


static func kuai_hao(wei: Vector2) -> Vector2i:
	# 世界坐标 → 块号：与房间尺寸同款换算，四个方向不设限
	return Vector2i(int(floor(wei.x / FANG_JIAN_CHI_CUN.x)), int(floor(wei.y / FANG_JIAN_CHI_CUN.y)))


func kuai_rect(key: Vector2i) -> Rect2:
	# 块号 → 世界矩形：外海块与祖海房间同一套尺寸
	return Rect2(Vector2(float(key.x) * FANG_JIAN_CHI_CUN.x, float(key.y) * FANG_JIAN_CHI_CUN.y), FANG_JIAN_CHI_CUN)


static func _shi_he_xin(key: Vector2i) -> bool:
	# 是否祖海核心九宫（0..2 × 0..2）
	return key.x >= 0 and key.x <= 2 and key.y >= 0 and key.y <= 2


static func kuai_ring(key: Vector2i) -> int:
	# 距祖海核心的环数（切比雪夫）：0 = 祖海内，1 = 紧贴祖海，越大越远
	var dx := 0
	if key.x < 0:
		dx = -key.x
	elif key.x > 2:
		dx = key.x - 2
	var dy := 0
	if key.y < 0:
		dy = -key.y
	elif key.y > 2:
		dy = key.y - 2
	return maxi(dx, dy)


static func wai_hai_deng_ji_fan_wei(ring: int) -> Vector2i:
	# 外海成色区间：环 1 → 1~3 级，环 2 → 3~5，环 3 → 5~7，环 4 → 7~9，环 5+ → 9~10
	var di := clampi(2 * maxi(ring, 1) - 1, 1, 9)
	var gao := clampi(2 * maxi(ring, 1) + 1, 2, 10)
	return Vector2i(di, gao)


func _dang_qian_kuai_ring() -> int:
	return kuai_ring(_dang_qian_kuai)


func wai_kuai_ji_lu(key: Vector2i) -> Array:
	# 测试只读接口：某个外海块的记录数组
	return _wai_kuai_zu.get(key, [])


func wai_kuai_shu() -> int:
	# 测试只读接口：当前保留的外海块数
	return _wai_kuai_zu.size()


func _zou_wu_xian(delta: float, shang_yi_dang: int) -> void:
	# 无限世界主循环：窗口按节拍管理实体进出，记录每帧回写；祖海档位生态照常运转
	_chuang_kou_ji_shi += delta
	var bao_xian := 0
	while _chuang_kou_ji_shi >= WU_XIAN_JIE_PAI and bao_xian < 4:
		_chuang_kou_ji_shi -= WU_XIAN_JIE_PAI
		_guan_li_chuang_kou()
		bao_xian += 1
	_tong_bu_shi_ti()  # 记录是唯一权威：每帧回写 + 清死鱼
	if shua_xin_ting_zhi:
		_da_yu_ji_shi = 0.0
		_hu_chi_ji_shi = 0.0
		return
	if _dang > shang_yi_dang:
		_dang_ti_tao_tai_he_bu_di()  # 祖海温和生态的档位刷新照常（有实体的记录不碰）
	_xu_ni_you_dong(delta)  # 祖海无实体记录的虚拟游动（外海记录静态，靠近时再活）
	_xu_ni_hu_chi_wai_kuai()  # 外海块的虚拟互吃（世界不围玩家转）
	if _dang_qian_kuai_ring() == 0:
		_geng_xin_da_yu(delta)  # A11 高营养专线只在祖海生态圈生效
	_geng_xin_an_chi(delta)  # 暗池成长只推进祖海记录（外海成色是静态的）
	_geng_xin_hu_chi(delta)  # 实体互吃：全场实体统一判定


func _guan_li_chuang_kou() -> void:
	# 窗口管理一拍：玩家块号 → 惰性建外海块 → 丢弃走远的外海块 → 实体贴视野进出
	if not is_instance_valid(_wu_xian_wan_jia):
		return
	_dang_qian_kuai = kuai_hao(_wu_xian_wan_jia.global_position)
	if _shi_he_xin(_dang_qian_kuai):
		_dang_qian_fang_jian = _dang_qian_kuai.y * 3 + _dang_qian_kuai.x
	else:
		_dang_qian_fang_jian = -1  # 祖海外：无限世界，无房间高亮
	fang_jian_qu = kuai_rect(_dang_qian_kuai)  # 批次 22：饵料鱼层已删，此字段保留给 A 方案旧接口用当前块矩形
	var shi_jiao := _shi_jiao_fan_wei()
	# 1) 惰性建块：玩家周围半径 2 的外海块按环数成色预置记录
	for dy in range(-WAI_KUAI_CHUANG_JIAN_BAN_JING, WAI_KUAI_CHUANG_JIAN_BAN_JING + 1):
		for dx in range(-WAI_KUAI_CHUANG_JIAN_BAN_JING, WAI_KUAI_CHUANG_JIAN_BAN_JING + 1):
			var key := _dang_qian_kuai + Vector2i(dx, dy)
			if _shi_he_xin(key) or _wai_kuai_zu.has(key):
				continue
			_chu_jian_wai_kuai(key)
	# 2) 弃块：超出保留半径的外海块整块丢弃（重访时按新随机重新生成；祖海九宫永不丢）
	for key in _wai_kuai_zu.keys():
		if maxi(absi(key.x - _dang_qian_kuai.x), absi(key.y - _dang_qian_kuai.y)) > WAI_KUAI_BAO_LIU_BAN_JING:
			_wai_kuai_zu.erase(key)
	# 3) 实体进出：加载圈紧贴视野外沿、回收圈更远一圈（迟滞带防抖）；记录在哪块归哪块管
	var jia_zai_qu := shi_jiao.grow(WU_XIAN_JIA_ZAI_BIAN_JU)
	var hui_shou_qu := shi_jiao.grow(WU_XIAN_HUI_SHOU_BIAN_JU)
	for key in _quan_kuai_ming_dan():
		var ji_lu: Array = _kuai_ji_lu_qu(key)
		for i in range(ji_lu.size() - 1, -1, -1):
			var rec: Dictionary = ji_lu[i]
			var yu = rec.get("node")
			if typeof(yu) == TYPE_NIL:
				if _dangqian_yu_shu() < int(WU_XIAN_SHI_TI_SHANG_XIAN * shi_jian_mi_du_bei) \
						and jia_zai_qu.has_point(rec.get("wei", Vector2.INF)):
					_shi_ti_hua(rec)
				continue
			if not is_instance_valid(yu) or yu.si_le:
				ji_lu.remove_at(i)  # 死鱼/失效：清记录（实体自己会退场）
				continue
			if not hui_shou_qu.has_point(yu.position):
				_xie_hui_shi_ti(rec)  # 游出回收圈：写回记录、释放实体


func _quan_kuai_ming_dan() -> Array[Vector2i]:
	# 全部在册块号：祖海九宫 + 外海字典
	var men: Array[Vector2i] = []
	for pian in range(JIU_FANG_SHU):
		men.append(Vector2i(pian % 3, pian / 3))
	men.append_array(_wai_kuai_zu.keys())
	return men


func _kuai_ji_lu_qu(key: Vector2i) -> Array:
	# 块号 → 记录数组（只读语义：外海块不存在时返回临时空数组，别往里 append）
	if _shi_he_xin(key):
		return _fang_jian_yu_qun[key.y * 3 + key.x]
	return _wai_kuai_zu.get(key, [])


func _bao_zheng_kuai(key: Vector2i) -> Array:
	# 块号 → 记录数组（可写语义：外海块不存在就先按环数生成）
	if _shi_he_xin(key):
		return _fang_jian_yu_qun[key.y * 3 + key.x]
	if not _wai_kuai_zu.has(key):
		_chu_jian_wai_kuai(key)
	return _wai_kuai_zu[key]


func _fu_gai_kuai(qu: Rect2) -> Array[Vector2i]:
	# 与矩形相交的全部块号
	var qi := kuai_hao(qu.position)
	var mo := kuai_hao(qu.end)
	var men: Array[Vector2i] = []
	for y in range(qi.y, mo.y + 1):
		for x in range(qi.x, mo.x + 1):
			men.append(Vector2i(x, y))
	return men


func _chu_jian_wai_kuai(key: Vector2i) -> void:
	# 外海块成色：按环数定等级区间，越远越大越凶；只建记录，实体等窗口加载
	var fan := wai_hai_deng_ji_fan_wei(kuai_ring(key))
	var ji_lu: Array = []
	var qu := kuai_rect(key)
	for i in range(WAI_KUAI_MEI_KUAI_TIAO):
		var zhong := _chou_wai_hai_zhong(fan.y)
		if zhong == null:
			break
		var deng := randi_range(maxi(fan.x, int(zhong.dengji)), fan.y)
		var rec := _xin_ji_lu(zhong, _sui_ji_fang_nei_dian(qu),
				1.0 if randf() < 0.5 else -1.0,
				randf_range(zhong.sudu_fanwei.x, zhong.sudu_fanwei.y))
		rec["ti"] = float(deng)
		rec["nei_deng"] = deng
		ji_lu.append(rec)
	_wai_kuai_zu[key] = ji_lu


func _chou_wai_hai_zhong(zui_gao: int) -> YuZhong:
	# 外海鱼种：从上限往下 4 级里抽，等级越高权重越大（远处是猛兽的领地）
	# 批次 41：区域专属鱼是祖海九宫的土著，外海一律不出现
	var ke_xuan: Array[YuZhong] = []
	var zong := 0.0
	for z in yu_zhong_zu:
		if z == null or z.dengji > zui_gao or z.dengji < maxi(1, zui_gao - 4):
			continue
		if z.qu_yu >= 0:
			continue
		ke_xuan.append(z)
		zong += pow(float(z.dengji), 1.5)
	if ke_xuan.is_empty() or zong <= 0.0:
		return null
	var dian := randf() * zong
	for z in ke_xuan:
		dian -= pow(float(z.dengji), 1.5)
		if dian <= 0.0:
			return z
	return ke_xuan.back()


func _shi_ti_hua(rec: Dictionary) -> void:
	# 记录 → 实体：按记录恢复鱼种/速度/朝向/体型/隐藏成长；贴脸记录沿远离方向推开
	var zhong = rec.get("zhong")
	if zhong == null:
		return
	var xin_yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	xin_yu.yu_zhong = zhong
	xin_yu.sudu = float(rec.get("su", 100.0))
	xin_yu.fangxiang = float(rec.get("fang", -1.0))
	var luo_dian := _tui_kai_wan_jia(rec.get("wei", fang_jian_qu.get_center()))
	xin_yu.position = luo_dian
	xin_yu.zai_ru_ti_xing(float(rec.get("ti", 1.0)),
			int(rec.get("nei_deng", 1)), int(rec.get("nei_jing_yan", 0)),
			float(rec.get("ying_yang", -1.0)), bool(rec.get("man_yang", false)))
	xin_yu.you_yu_qun_guan_li = true
	add_child(xin_yu)
	rec["node"] = xin_yu
	rec["wei"] = luo_dian


func _tui_kai_wan_jia(luo: Vector2) -> Vector2:
	# 贴脸保护（无房间可夹版）：离玩家不足 240px 的落点沿远离方向推到 240px
	if not is_instance_valid(_wu_xian_wan_jia):
		return luo
	var tui := luo - _wu_xian_wan_jia.global_position
	if tui.length() >= JIA_ZAI_AN_QUAN_JIAN_JU:
		return luo
	if tui.length_squared() < 0.001:
		tui = Vector2.RIGHT
	return _wu_xian_wan_jia.global_position + tui.normalized() * JIA_ZAI_AN_QUAN_JIAN_JU


func _xie_hui_shi_ti(rec: Dictionary) -> void:
	# 实体 → 记录：回写全部状态字段并释放节点（记录保留，窗口再回来时恢复）
	var yu = rec.get("node")
	if typeof(yu) == TYPE_NIL:
		return
	if not is_instance_valid(yu):
		rec["node"] = null
		return
	if yu.si_le:
		return  # 死鱼交给同步清理
	rec["wei"] = yu.position
	rec["ti"] = yu.tixing
	rec["nei_deng"] = yu.deng_ji_nei
	rec["nei_jing_yan"] = yu.jing_yan_nei
	rec["ying_yang"] = yu.ying_yang_zhi
	rec["man_yang"] = yu.man_yang_pin
	rec["su"] = yu.sudu
	rec["fang"] = yu.fangxiang
	rec["node"] = null
	if yu.get_parent() == self:
		remove_child(yu)
	yu.queue_free()


func _tong_bu_shi_ti() -> void:
	# 每帧同步：视野附近各块的有实体记录回写状态、清死鱼；跨块迁移的记录归入新块
	if not is_instance_valid(_wu_xian_wan_jia):
		return
	var fang_wei := _shi_jiao_fan_wei().grow(WU_XIAN_HUI_SHOU_BIAN_JU + 400.0)
	for key in _fu_gai_kuai(fang_wei):
		var ji_lu: Array = _kuai_ji_lu_qu(key)
		for i in range(ji_lu.size() - 1, -1, -1):
			var rec: Dictionary = ji_lu[i]
			var yu = rec.get("node")
			if typeof(yu) == TYPE_NIL:
				continue
			if not is_instance_valid(yu) or yu.si_le:
				ji_lu.remove_at(i)
				continue
			rec["wei"] = yu.position
			rec["ti"] = yu.tixing
			rec["nei_deng"] = yu.deng_ji_nei
			rec["nei_jing_yan"] = yu.jing_yan_nei
			rec["ying_yang"] = yu.ying_yang_zhi
			rec["man_yang"] = yu.man_yang_pin
			rec["su"] = yu.sudu
			rec["fang"] = yu.fangxiang
			_jia_zhu_dao_kuai(yu, key)  # 家块外扩 60px 缓冲带：越界夹回并翻转
			var xin_kuai := kuai_hao(yu.position)
			if xin_kuai != key:
				ji_lu.remove_at(i)
				_bao_zheng_kuai(xin_kuai).append(rec)


func _jia_zhu_dao_kuai(yu: YuNpc, key: Vector2i) -> void:
	# 无限世界版边界夹取：托管鱼留在自己家块外扩 60px 的缓冲带内（与祖海房间规则同款）
	var bian := kuai_rect(key).grow(FANG_JIAN_WAI_BIAN_JU)
	var wei: Vector2 = yu.position
	if wei.x < bian.position.x:
		wei.x = bian.position.x
		yu.fangxiang = 1.0
	elif wei.x > bian.end.x:
		wei.x = bian.end.x
		yu.fangxiang = -1.0
	if wei.y < bian.position.y:
		wei.y = bian.position.y
	elif wei.y > bian.end.y:
		wei.y = bian.end.y
	if wei != yu.position:
		yu.position = wei


func _xu_ni_hu_chi_wai_kuai() -> void:
	# 外海块虚拟互吃：与 A14 实体互吃同口径（140px / 1.1 倍 / 35%），按块内记录结算
	if _wai_kuai_zu.is_empty():
		return
	for key in _wai_kuai_zu.keys():
		var ji_lu: Array = _wai_kuai_zu[key]
		var i := 0
		while i < ji_lu.size():
			var chi: Dictionary = ji_lu[i]
			var chi_huo = chi.get("node")
			if typeof(chi_huo) != TYPE_NIL and is_instance_valid(chi_huo) and not chi_huo.si_le:
				i += 1
				continue
			var zui_xiao_idx := -1
			var zui_ti := INF
			for j in range(ji_lu.size()):
				if j == i:
					continue
				var mu: Dictionary = ji_lu[j]
				var mu_huo = mu.get("node")
				if typeof(mu_huo) != TYPE_NIL and is_instance_valid(mu_huo) and not mu_huo.si_le:
					continue
				if float(chi.get("ti", 1.0)) < float(mu.get("ti", 1.0)) * SHU_ZHI.TUN_CHI_BEI_LV:
					continue
				var ju: float = (mu.get("wei", Vector2.ZERO) as Vector2).distance_to(
						chi.get("wei", Vector2.ZERO))
				if ju > SHU_ZHI.NPC_HU_CHI_BAN_JING:
					continue
				if float(mu.get("ti", 1.0)) < zui_ti - 0.0001:
					zui_ti = float(mu.get("ti", 1.0))
					zui_xiao_idx = j
			if zui_xiao_idx >= 0 and randf() < SHU_ZHI.NPC_HU_CHI_GAI_LV:
				_xu_ni_chi_diao(chi, ji_lu[zui_xiao_idx], -1)
				ji_lu.remove_at(zui_xiao_idx)
				if zui_xiao_idx < i:
					i -= 1
			i += 1


func _zhao_shi_ti_ji_lu(yu: Node) -> Dictionary:
	# 全表找某实体的记录（即时回写用）：按块扫，找不到返回空字典
	for key in _quan_kuai_ming_dan():
		for rec in _kuai_ji_lu_qu(key):
			if rec.get("node") == yu:
				return rec
	return {}
