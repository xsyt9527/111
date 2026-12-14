extends Node2D
# 区域精英巢（批次 54，2026-12-06）：祖海九宫每海区一处固定巢穴，巢内常驻一只「区域精英鱼」。
# 精英 = 本区专属鱼（CunDang.JING_YING_YU_ZU 指定）放大 1.3~1.5× + 游速 ×1.2（批次 52 湍流同款口径）
# + 鱼王口径强化（she_jing_ying_shen_fen：不可整吞 / 不逃跑锁仇 / 残血败退）——
#   名义体型只放大到 1.3~1.5×，但配合强化口径，实际战力 ≈ 玩家在本区等级 +2（打起来要费些口）。
# 批次 55（2026-12-06）精英更显眼：
#   ① 视觉体型下限——战力体型（血量口径）不动，另设视觉放大层 ti_xing_shi_jue_bei，
#      下限 = max(绝对下限常量, 该区普通成鱼最大体型 × 1.6)（取更显眼的口径），一眼认出精英；
#   ② 常驻金色罩身光环——复用批次 51 增益环资源（bd_tan_shi_hui_fu）gen_sui 跟随，
#      mian_cd 免拦（统一内置 CD 不拦常驻光环）；精英死亡光环随停，重生新鱼重新挂。
#      增益环程序特效是触发脉冲（小碎光、周期渐隐）不够「罩身」，另叠批次 27 淡光环
#      bo_dan_guang_huan 金色罩身层（0.35 静态金环、挂本体零成本跟随、直径=体长×1.6），
#      双层同径同色，肉眼常显不闪断；死亡结算两层同收，重生新鱼双层重挂。
# 击杀：必掉珍珠 8~15 颗（ZhenZhu 唯一收口）+ CunDang.ji_sha_jing_ying 图鉴精英标记（跨局持久）；
# 现存精英全猎杀自动发 lie_sha_jing_ying 成就（+15 珍珠，发放口防重发；批次 78 起按表内区覆盖判定）。
# 巢穴进 90 秒冷却后重置精英。
# 同一时间每区最多 1 只：每巢单槽位，结构上保证（一条死的处理完才有冷却、冷却完才有重生）。
# 视觉为程序绘制占位（暗红巢环 + 卵簇，冷却期暗淡），正式美术后续批替换；
# 登场/击杀特效复用批次 51 特效元素库（bo_fan_kui &"bao_lie"）。

const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const ZHU_CHANG_JIAO_BEN := preload("res://scripts/main.gd")  # DI_TU_MEI_GE 常量（与主场景同源）

const CHAO_LENG_QUE := 90.0   # 精英被猎杀后巢穴冷却（秒），冷却结束重置精英
const TI_XING_XIA_BEI := 1.3  # 体型放大下限（精英 = 本区专属鱼放大 1.3~1.5×；战力体型=血量口径）
const TI_XING_SHANG_BEI := 1.5
const SHI_JUE_BEI_QU := 1.6        # 批次55：显眼下限口径一 = 该区普通成鱼最大体型 × 1.6
const SHI_JUE_BEI_JUE_DUI := 6.0   # 批次55：显眼下限口径二 = 绝对下限常量（小鱼区兜底）；两口径取更大
const JIA_SU_BEI := 1.2       # 游速强化倍率：鱼种游速上限 ×1.2（批次 52 湍流鱼汛同款口径）
const DI_DIAO_XIA := 8        # 击杀必掉珍珠下限（批次 53 经济结论：新增奖励克制，单件 5~15 量级）
const DI_DIAO_SHANG := 15     # 击杀必掉珍珠上限
const GUANG_HUAN_JIAN := &"bd_tan_shi_hui_fu"  # 批次55：罩身光环资源键（批次51 增益环 zeng_yi 变体同款）
const GUANG_HUAN_SE := Color(1.0, 0.85, 0.4)   # 批次55：光环金色（增益环变体同色）
const GUANG_HUAN_BEI := 1.6    # 批次55：光环直径 = 鱼实际体长（含视觉下限层）× 1.6，罩住全身、半径随体型
const GUANG_HUAN_DUAN := 8.0   # 批次55：单段光环寿命（秒）——到期前续挂，常驻持续型不闪断
const GUANG_HUAN_XU := 3.0     # 批次55：续挂阈值：剩余寿命 ≤ 此值就重挂（新段顶上旧段渐隐，无空窗）
const GUANG_HUAN_DAN_BIAN := &"jing_ying"  # 批次55：罩身淡光环 bian_hao（bo_dan_guang_huan meta 键尾缀，与被动环互不干扰）

var zhu_chang: Node = null    # 主场景引用（Main._ready 注入；猎杀横幅用，缺省安全跳过）
var rng := RandomNumberGenerator.new()  # 巢穴专属掷骰（体型倍率/落点偏移/掉落量）；测试可固定种子
var qiang_zhi_diao_luo := -1.0  # 测试钩子：>=0 时掉落量直取（珍珠矿同款口径）
var qiang_zhi_ti_xing_bei := -1.0  # 测试钩子：>=0 时体型倍率直取（固定种子亦可，这个更快）
var diao_luo_shi_jian := 0  # 最近一次击杀掉落量（测试观察口）
var chao_men: Array[Dictionary] = []  # 每海区一条：{pian, dian, yin, jing_ying, leng_que_sheng_yu, guang_huan, guang_huan_sheng_yu, dan_huan}


func _ready() -> void:
	bu_shu()


func _process(delta: float) -> void:
	geng_xin(delta)


func bu_shu() -> void:
	# 布点：九宫每区一处巢（幂等可重跑：清旧再铺新）；巢点 = 海区固定点（确定性公式，不做随机）
	for chao in chao_men:
		var jiu = chao.get("jing_ying")
		if jiu != null and is_instance_valid(jiu):
			(jiu as Node).queue_free()
		var jiu_yin = chao.get("yin")
		if jiu_yin != null and is_instance_valid(jiu_yin):
			(jiu_yin as Node).queue_free()
	chao_men.clear()
	# 批次 78：只按 JING_YING_YU_ZU 现存精英区铺巢——无鱼区（0/2/3/5/6）删巢不铺（最小侵入），
	# 巢点几何仍按九宫格公式（chao_dian 用 JING_YING_MU_BIAO=9 做角向分母，位置与裁前一致）
	for pian in CunDang.JING_YING_YU_ZU:
		var yin := ChaoYin.new()
		yin.position = chao_dian(pian)
		yin.z_index = -1  # 巢穴视觉压在鱼层下面
		add_child(yin)
		chao_men.append({
			"pian": pian,
			"dian": yin.position,
			"yin": yin,
			"jing_ying": null,   # 常驻精英（YuNpc）；null = 空巢
			"leng_que_sheng_yu": 0.0,  # 巢穴冷却剩余秒数；开局即常驻（不设首冷却）
			"guang_huan": null,        # 批次55：罩身光环节点（bo_ming 返回值）；null = 未挂
			"guang_huan_sheng_yu": 0.0,  # 批次55：光环单段剩余寿命（秒）；≤GUANG_HUAN_XU 续挂
			"dan_huan": null,          # 批次55：罩身淡光环节点（bo_dan_guang_huan 常驻可见层）
		})


func geng_xin(delta: float) -> void:
	# 每帧巡巢：常驻精英活着就续挂光环、什么都不做；被猎杀（si_le）走结算 → 冷却；
	# 空巢且无冷却 → 立即重置（开局常驻）；冷却倒数归零 → 重置
	for chao in chao_men:
		var yu = chao["jing_ying"]
		if yu != null and is_instance_valid(yu) and not (yu as YuNpc).si_le:
			_geng_xin_guang_huan(chao, delta)  # 批次55：常驻光环寿命管理（到期前续挂）
			continue  # 巢内常驻：精英健在
		if yu != null and (not is_instance_valid(yu) or (yu as YuNpc).si_le):
			_ji_sha_jie_suan(chao, yu)  # 精英刚被猎杀：结算（掉珍珠/记档/横幅）后进冷却
			continue
		# 空巢：冷却中则倒数，归零或无冷却直接重置
		if float(chao["leng_que_sheng_yu"]) > 0.0:
			chao["leng_que_sheng_yu"] = maxf(0.0, float(chao["leng_que_sheng_yu"]) - delta)
			if float(chao["leng_que_sheng_yu"]) <= 0.0:
				sheng_jing_ying(chao)
		else:
			sheng_jing_ying(chao)


func sheng_jing_ying(chao: Dictionary) -> void:
	# 重置精英：单槽位保证同区唯一（槽里还有活精英直接跳过）；
	# 体型/游速/身份三路强化，全部复用 YuNpc 现有字段，不 fork 平行类
	var jiu = chao["jing_ying"]
	if jiu != null and is_instance_valid(jiu) and not (jiu as YuNpc).si_le:
		return
	if jiu != null and is_instance_valid(jiu):
		(jiu as Node).queue_free()  # 冷却结束时上只精英还在淡出：就地清掉腾槽
	var pian := int(chao["pian"])
	var zhong := _jing_ying_yu_zhong(pian)
	if zhong == null:
		return
	var yu: YuNpc = YU_NPC_CHANGJING.instantiate()
	yu.yu_zhong = zhong
	var bei := qiang_zhi_ti_xing_bei if qiang_zhi_ti_xing_bei >= 0.0 \
			else rng.randf_range(TI_XING_XIA_BEI, TI_XING_SHANG_BEI)
	var ti := jing_ying_ti_xing(zhong.dengji, bei)
	yu.zai_ru_ti_xing(ti, int(round(ti)), 0, 0.5, false)  # 载荷注入强化体型（覆盖出生锁定，营养取固定值）
	# 批次55：视觉体型下限——血量/伤害仍按 tixing 原口径（战力不动），只放大视觉/碰撞体感
	yu.ti_xing_shi_jue_bei = shi_jue_fang_da_bei(int(zhong.dengji), bei, qu_cheng_yu_zui_da(pian))
	yu.sudu = float(zhong.sudu_fanwei.y) * JIA_SU_BEI  # 游速强化：上限 ×1.2（批次 52 湍流同款口径）
	yu.position = (chao["dian"] as Vector2) \
			+ Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(-30.0, 30.0))
	add_child(yu)
	yu.she_jing_ying_shen_fen()  # 鱼王口径身份：不可整吞 / 不逃跑锁仇 / 残血败退给肉给经验
	chao["jing_ying"] = yu
	chao["leng_que_sheng_yu"] = 0.0
	_gua_guang_huan(chao)  # 批次55：新精英登场即挂常驻金色罩身光环（重生后重新挂）
	(chao["yin"] as Node2D).call(&"she_leng_que", false)
	TeXiaoKu.bo_fan_kui(&"bao_lie", get_parent(), (chao["dian"] as Vector2), self)  # 登场演出


func _ji_sha_jie_suan(chao: Dictionary, yu) -> void:
	# 击杀结算：必掉珍珠 8~15（ZhenZhu 唯一收口）→ 图鉴精英标记（跨局持久）→ 横幅 → 巢穴进冷却
	var pian := int(chao["pian"])
	var diao := diao_luo_shu()
	diao_luo_shi_jian = diao
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen != null:
		zhen.bi_diao(diao)
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		cun.ji_sha_jing_ying(pian)
	if zhu_chang != null and zhu_chang.has_method(&"_xian_shi_xiao_xi"):
		zhu_chang.call(&"_xian_shi_xiao_xi",
				"区域精英被猎杀！珍珠 +%d，巢穴休眠 %d 秒" % [diao, int(CHAO_LENG_QUE)])
	# 淡出中的残躯不代拆（它自己的败退动画负责收尾），只清槽位引用
	chao["jing_ying"] = null
	chao["leng_que_sheng_yu"] = CHAO_LENG_QUE
	_ting_guang_huan(chao)  # 批次55：光环随精英死亡消失（重生后新鱼重新挂）
	var dan = chao.get("dan_huan")
	if dan != null and is_instance_valid(dan):
		(dan as Sprite2D).queue_free()  # 罩身淡光环层同收：残躯败退期间不再罩光环
	chao["dan_huan"] = null
	(chao["yin"] as Node2D).call(&"she_leng_que", true)
	TeXiaoKu.bo_fan_kui(&"bao_lie", get_parent(), (chao["dian"] as Vector2), null)  # 落穴演出


func diao_luo_shu() -> int:
	# 珍珠掉落量：8~15 颗；测试钩子 qiang_zhi_diao_luo >= 0 时直取（珍珠矿同款口径）
	if qiang_zhi_diao_luo >= 0.0:
		return int(qiang_zhi_diao_luo)
	return rng.randi_range(DI_DIAO_XIA, DI_DIAO_SHANG)


static func jing_ying_ti_xing(ji_deng: int, bei: float) -> float:
	# 体型放大纯函数：鱼种等级 × 倍率（倍率夹 1.3~1.5）——配鱼王强化口径即本区 +2 的战力
	return float(maxi(ji_deng, 1)) * clampf(bei, TI_XING_XIA_BEI, TI_XING_SHANG_BEI)


static func shi_jue_xia_xian(qu_zui_da: int) -> float:
	# 批次55：精英视觉体型下限 = max(绝对下限常量, 该区普通成鱼最大体型 × 1.6)——两口径取更显眼的
	# 普通鱼体型=出生等级，区内普通成鱼最大体型 = 区专属鱼表最大鱼种等级（qu_cheng_yu_zui_da）
	return maxf(SHI_JUE_BEI_JUE_DUI, SHI_JUE_BEI_QU * float(maxi(qu_zui_da, 1)))


static func shi_jue_fang_da_bei(ji_deng: int, bei: float, qu_zui_da: int) -> float:
	# 批次55：视觉放大倍率 = 显眼下限 ÷ 战力体型（≥1）——战力体型=血量口径不动，
	# 精英战力仍是批次54「区等级+2」；放大层只改视觉与碰撞体感（yu_npc._ying_she_ti_xing 乘它）
	var zhan_li := maxf(jing_ying_ti_xing(ji_deng, bei), 0.1)
	return maxf(shi_jue_xia_xian(qu_zui_da) / zhan_li, 1.0)


func qu_cheng_yu_zui_da(pian: int) -> int:
	# 批次55：该区普通成鱼最大体型 = 区专属鱼表（CunDang.HAI_QU_YU_ZU）里最大鱼种等级
	var zui_da := 1
	for id in CunDang.HAI_QU_YU_ZU.get(pian, []):
		var zhong := load("res://data/yuzhong/%s.tres" % id) as YuZhong
		if zhong != null:
			zui_da = maxi(zui_da, int(zhong.dengji))
	return zui_da


func _geng_xin_guang_huan(chao: Dictionary, delta: float) -> void:
	# 批次55：常驻光环寿命管理——单段 GUANG_HUAN_DUAN 秒，剩余 ≤GUANG_HUAN_XU 就续挂，
	# 新段顶上、旧段渐隐（bo_ming 走 mian_cd 免拦，统一内置 CD 不拦常驻光环，不闪断）
	chao["guang_huan_sheng_yu"] = maxf(0.0, float(chao["guang_huan_sheng_yu"]) - delta)
	if float(chao["guang_huan_sheng_yu"]) > GUANG_HUAN_XU:
		return
	_gua_guang_huan(chao)


func _gua_guang_huan(chao: Dictionary) -> void:
	# 批次55：给精英挂常驻金色罩身光环——复用批次51 增益环资源（bd_tan_shi_hui_fu），
	# gen_sui 跟随（罩身路径）：光环每帧贴着精英走；xun_huan 循环播放成持续型。
	# 半径随体型：直径 = 鱼实际体长（含视觉下限放大层）× GUANG_HUAN_BEI，颜色金色。
	var yu = chao["jing_ying"]
	if yu == null or not is_instance_valid(yu) or (yu as YuNpc).si_le:
		return
	_ting_guang_huan(chao)  # 旧段先平滑停掉再挂新段（续挂交替无空窗）
	var fx := TeXiaoKu.bo_ming(GUANG_HUAN_JIAN, get_parent(), (yu as Node2D).global_position,
			(yu as Node2D).ti_chang() * GUANG_HUAN_BEI, {
				"gen_sui": yu,           # 罩身跟随：光环贴着精英走
				"xun_huan": true,        # 循环播放：常驻持续型
				"chi_xu": GUANG_HUAN_DUAN,
				"tint": GUANG_HUAN_SE,   # 批次55：金色
				&"mian_cd": true,        # 批次55：免拦口径（参考 bo_bei_dong）——统一 CD 别把常驻光环拦掉
			})
	chao["guang_huan"] = fx
	chao["guang_huan_sheng_yu"] = GUANG_HUAN_DUAN
	# 淡光环罩身可见层：增益环程序特效是脉冲碎光，常驻「罩住全身」的观感靠这层
	# （批次27 静态金环、挂本体零成本跟随、直径=体长×GUANG_HUAN_BEI 与上层同径）；
	# chi_miao=GUANG_HUAN_DUAN > 续挂间隔（DUAN-XU=5s）+0.4s 淡出余量，续期只重置计时器
	# 不重建节点，常驻不闪断；重复调用同 bian_hao 自动续期（bo_dan_guang_huan 内置）。
	var dan := TeXiaoKu.bo_dan_guang_huan(yu as Node2D, GUANG_HUAN_DAN_BIAN, GUANG_HUAN_DUAN,
			(yu as Node2D).ti_chang() * GUANG_HUAN_BEI)
	if dan != null:
		# 染金（保留正在进行的淡入 alpha 通道）：rgb 固化、a 仍由淡入/淡出补间驱动
		dan.modulate = Color(GUANG_HUAN_SE.r, GUANG_HUAN_SE.g, GUANG_HUAN_SE.b, dan.modulate.a)
	chao["dan_huan"] = dan


func _ting_guang_huan(chao: Dictionary) -> void:
	# 批次55：停掉并清引用——精英死亡结算时调，光环随之消失；
	# 精英残躯 queue_free 后跟随容器也会因目标失效自动回收（双保险）
	var guang = chao.get("guang_huan")
	if guang != null and is_instance_valid(guang):
		if guang.has_method(&"stop_vfx"):
			guang.stop_vfx()  # 新库循环光环：平滑淡出后自毁
		else:
			guang.queue_free()  # 旧贴图路径节点没有 stop_vfx：直接释放
	chao["guang_huan"] = null
	chao["guang_huan_sheng_yu"] = 0.0


func _jing_ying_yu_zhong(pian: int) -> YuZhong:
	# 精英鱼种：CunDang.JING_YING_YU_ZU 指定（每区一条，全部来自该区专属鱼表）
	if not CunDang.JING_YING_YU_ZU.has(pian):
		return null
	var lu_jing := "res://data/yuzhong/%s.tres" % CunDang.JING_YING_YU_ZU[pian]
	return load(lu_jing) as YuZhong


func chao_dian(pian: int) -> Vector2:
	# 海区固定巢点：区中心 + 确定性角向偏移（与热泉喷口同风格但不重合，边界内收）；
	# 角向分母恒为九宫格区数 9（批次 78：裁区删巢后保留巢的位置仍与裁前一致）
	var qu := _hai_qu_ju(pian)
	var a := TAU * float(pian) / float(CunDang.JING_YING_MU_BIAO)
	return qu.get_center() + Vector2(cos(a) * 300.0, sin(a) * 130.0)


func _hai_qu_ju(pian: int) -> Rect2:
	# 九宫格第 pian 格矩形：行优先（main.gd fang_jian_qu 同口径，独立脚本不回头依赖场景节点）
	var ge_x := clampi(pian, 0, 8) % 3
	var ge_y := int(floor(float(clampi(pian, 0, 8)) / 3.0))
	var ge := ZHU_CHANG_JIAO_BEN.DI_TU_MEI_GE as Vector2
	return Rect2(Vector2(float(ge_x) * ge.x, float(ge_y) * ge.y), ge)


func _hai_qu_pian(wei: Vector2) -> int:
	# 世界坐标落在哪一格（main.gd qu_yu_pian 同口径）：同区唯一断言用
	return clampi(int(floor(wei.x / (ZHU_CHANG_JIAO_BEN.DI_TU_MEI_GE as Vector2).x)), 0, 2) \
			+ clampi(int(floor(wei.y / (ZHU_CHANG_JIAO_BEN.DI_TU_MEI_GE as Vector2).y)), 0, 2) * 3


# —— 巢穴占位视觉（批次 54）：暗红巢环 + 卵簇；冷却期暗淡，冷却结束回亮 ——

class ChaoYin extends Node2D:
	const BAN_JING := 40.0  # 巢环半径
	# 批次 57：巢穴专属贴图（128px 透明底，缩放对齐原占位直径 2×BAN_JING=80px）；
	# 加载失败回退原程序绘制，不炸
	const CHAO_TU := "res://assets/sucai/chang_jing/jing_ying_chao.png"
	const LENG_QUE_AN := Color(0.45, 0.45, 0.45)  # 冷却期暗淡（modulate 调暗即可）

	var leng_que := false
	var _tie: Texture2D = null

	func _init() -> void:
		if ResourceLoader.exists(CHAO_TU):
			_tie = load(CHAO_TU) as Texture2D

	func _draw() -> void:
		# 批次 57：贴图优先；缺失回退原程序绘制
		if _tie != null:
			var s := 2.0 * BAN_JING / float(_tie.get_width())
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
			draw_texture(_tie, Vector2(-_tie.get_width() / 2.0, -_tie.get_height() / 2.0))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var huan_se := Color(0.5, 0.16, 0.2, 0.3) if leng_que else Color(0.9, 0.3, 0.3, 0.55)
		var zhu_se := Color(0.42, 0.18, 0.22, 0.55) if leng_que else Color(0.88, 0.42, 0.28, 0.75)
		draw_arc(Vector2.ZERO, BAN_JING, 0.0, TAU, 40, huan_se, 6.0, true)
		draw_circle(Vector2.ZERO, 13.0, Color(0.2, 0.09, 0.11, 0.85))
		for i in 6:
			var jiao := TAU * float(i) / 6.0 + 0.3
			draw_circle(Vector2(cos(jiao), sin(jiao)) * 24.0, 6.0, zhu_se)

	func she_leng_que(shi_fou: bool) -> void:
		# 冷却状态切换：贴图态 modulate 调暗；程序态换暗色重绘
		if leng_que == shi_fou:
			return
		leng_que = shi_fou
		if _tie != null:
			modulate = LENG_QUE_AN if leng_que else Color.WHITE
		queue_redraw()
