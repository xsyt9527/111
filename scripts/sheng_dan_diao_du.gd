extends Node
# 批次 47（2026-12-05）：深渊利维坦遭遇调度——架构照抄 wu_zei_zao_yu.gd（状态机 + tui_jin 收口 + 互斥），
# 口径升级为「巡猎型」：boss 先在其领海（巡猎点之间）游弋，玩家进入巡猎半径才正式开战。
# 遭遇条件（口径钉死）：
#   · 普通海区：玩家 Lv.25 起，探索期每 150~240 秒判定一次，25% 概率遭遇；
#   · 无尽模式：层数 ≥8 起（等级门槛豁免，层号即难度），同频率同概率随机出现；
#   · 每日挑战：「乌贼窥海」词缀（zeis 超频）对 boss 遭遇同样生效——判定间隔 ×0.5
#     （走 MeiRiTiaoZhan.zei_jian_ge_bei() 防御查询，普通局恒 1.0，天然隔离）。
# 互斥：船战/鲸鲨/大王乌贼/随机事件/利维坦自身 任一进行中则不判（zai_zhan_dou_zhong 全查）。
# 战斗收口：击杀 → 珍珠 20 + 无伤加成 10 + 经验 ≈4 级 + 成就「屠渊者」+18 珍珠（防重发在发放口）；
#   游走脱战/玩家死亡消退 → 空手收口无冷却（下次判定再遇全新满血个体，与乌贼口径同族）。

const LI_WEI_TAN_CHANGJING := preload("res://scenes/YuNpc.tscn")
const LI_WEI_TAN_YU_ZHONG := preload("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
const ShenYuanLiWeiTanBan := preload("res://scripts/shen_yuan_li_wei_tan.gd")

# ---------- 数值常量（批次 47 口径） ----------
const JIE_SUO_DENG_JI := 25             # 普通海区解锁等级
const WU_JIN_CENG_MIN := 8              # 无尽层数门槛：≥8 层随机出现
const PAN_DING_MIN := 150.0             # 判定间隔下限（秒）
const PAN_DING_MAX := 240.0             # 判定间隔上限（秒）
const CHU_FA_GAI_LV := 0.25             # 每次判定遭遇概率
const YU_JING_MIAO := 2.0               # 预警横幅到 boss 游弋入场的等待秒数
const SHENG_CHENG_PING := 1.0           # boss 出生点距玩家屏数（屏外）
const XUN_LIE_SHI_XIAN := 60.0          # 巡猎态限时（秒）：玩家一直不进巡猎区 → boss 游走
const JIANG_LI_JI := 4.0                # 击杀经验：≈4 级（按当前阈值）
const LENG_QUE_MIAO := 420.0            # 击杀后冷却（秒，比乌贼 360 更长）
const XUN_LIE_DIAN_JU := 850.0          # 巡猎点间距（像素）：几个海区之间的游弋跨度

# ---------- 播报文案 ----------
const WEN_YU_JING := "深渊传来低吼……巨影在其领海巡猎！"
const WEN_XIAN_SHEN := "深渊利维坦现身！"
const WEN_P2 := "深渊利维坦召唤了护卫！"
const WEN_P3 := "深渊利维坦狂暴了！"
const WEN_BAO_JI_BAI := "深渊利维坦败退深渊！"
const WEN_BAO_JI_BAI_WAN_MEI := "深渊利维坦败退深渊！完美猎杀！"

enum ZhuangTai { KONG_XIAN, YU_JING, XUN_LIE, JIN_XING }

var wan_jia: Yu = null                  # 玩家（Main 装配时注入）
var zhu_chang: Node2D = null            # 主场景（横幅 + 互斥标志挂靠）
var sui_ji_guan: Node = null            # 随机事件调度器引用（互斥查询）
var shou_dong_mo_shi := false           # 测试钩子：true 时 _process 不自动喂时间（测试手动调 tui_jin）
var shou_dong_zhao_huan := false        # 测试钩子：true 时判定必中（跳过 25% 概率，等级/层数门槛照查）
var rng := RandomNumberGenerator.new()  # 判定随机源（测试可固定种子）
var zhuang_tai: int = ZhuangTai.KONG_XIAN
var _pan_ding_ji_shi := 0.0             # 空闲态计时
var _pan_ding_jian_ge := 0.0            # 下次判定的间隔（已含每日挑战倍率）
var _yu_jing_sheng_yu := 0.0            # 预警倒计时
var _xun_lie_ji_shi := 0.0              # 巡猎态累计（限时用）
var _leng_que_sheng_yu := 0.0           # 击杀后冷却
var _li_wei_tan: Node = null            # 当前利维坦（XUN_LIE/JIN_XING 态有效）


func _ready() -> void:
	rng.randomize()
	_pan_ding_jian_ge = sui_ji_jian_ge()


func _exit_tree() -> void:
	# 批次69：控制器销毁兜底撤回任务板利维坦依赖
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"li_wei_tan", false)
	if zhu_chang != null and is_instance_valid(zhu_chang) \
			and zhu_chang.get("_shen_yuan_li_wei_tan") == _li_wei_tan:
		zhu_chang.set("_shen_yuan_li_wei_tan", null)


func _process(delta: float) -> void:
	if shou_dong_mo_shi:
		return  # 手动模式：测试自己喂 tui_jin，断言时序精确
	if ZhangBen.jin_hua_dong_jie:
		return
	if zhu_chang != null and zhu_chang.get("yan_chu_shi_zhong"):
		return
	if _leng_que_sheng_yu > 0.0:
		_leng_que_sheng_yu = maxf(_leng_que_sheng_yu - delta, 0.0)
		return
	tui_jin(delta)


func tui_jin(miao: float) -> void:
	# 主推进（测试钩子）：预警/战斗不受互斥限制（已是自身战斗），空闲判定受互斥限制
	if zhuang_tai == ZhuangTai.JIN_XING:
		_geng_xin_jin_xing()
		return
	if zhuang_tai == ZhuangTai.XUN_LIE:
		_geng_xin_xun_lie(miao)
		return
	if zhuang_tai == ZhuangTai.YU_JING:
		_yu_jing_sheng_yu -= miao
		if _yu_jing_sheng_yu <= 0.0:
			_chu_sheng_li_wei_tan()
		return
	# 空闲态：互斥查重 + 计时判定
	if zai_zhan_dou_zhong():
		return
	_pan_ding_ji_shi += miao
	if _pan_ding_ji_shi >= _pan_ding_jian_ge:
		_pan_ding_ji_shi = 0.0
		_pan_ding_jian_ge = sui_ji_jian_ge()
		if _ke_yu() and (shou_dong_zhao_huan or rng.randf() < CHU_FA_GAI_LV):
			zhuang_tai = ZhuangTai.YU_JING
			_yu_jing_sheng_yu = YU_JING_MIAO
			_xian_shi(WEN_YU_JING)


# ---------- 遭遇条件（口径钉死：普通海区看等级；无尽看层数，等级豁免） ----------
func _ke_yu() -> bool:
	if ZhangBen.wu_jin_zhong:
		return ZhangBen.wu_jin_ceng >= WU_JIN_CENG_MIN
	return ZhangBen.deng_ji >= JIE_SUO_DENG_JI


func sui_ji_jian_ge() -> float:
	# 判定间隔（普通局 150~240 秒；每日挑战「乌贼窥海」词缀 ×0.5——boss 遭遇与乌贼遭遇同频超频）
	return rng.randf_range(PAN_DING_MIN, PAN_DING_MAX) * MeiRiTiaoZhan.zei_jian_ge_bei()


# ---------- 互斥（双向：随机事件侧也查本标志） ----------
func zai_zhan_dou_zhong() -> bool:
	if zhu_chang != null and is_instance_valid(zhu_chang):
		if zhu_chang.get("_shen_yuan_li_wei_tan") != null:
			return true
		# 批次 48：无尽 boss 层遭遇进行中——普通判定挂起（boss 层口径，互斥双向扩展）
		if zhu_chang.get("_wu_jin_boss_ceng") != null:
			return true
		if zhu_chang.get("_da_wang_wu_zei") != null:
			return true
		if zhu_chang.get("ji_qi_chuan") != null:
			return true
		if zhu_chang.get("_jing_sha") != null:
			return true
	if sui_ji_guan != null and is_instance_valid(sui_ji_guan) \
			and sui_ji_guan.has_method("zai_zhan_dou_zhong") and sui_ji_guan.zai_zhan_dou_zhong():
		return true
	return false


# ---------- 生成：屏外入场，注入巡猎点（在几个海区之间游弋） ----------
func _chu_sheng_li_wei_tan() -> void:
	if wan_jia == null or not is_instance_valid(wan_jia):
		zhuang_tai = ZhuangTai.KONG_XIAN
		return
	if zai_zhan_dou_zhong():
		zhuang_tai = ZhuangTai.KONG_XIAN  # 预警期被别的战斗抢场：让路收口
		return
	var zei: Node = LI_WEI_TAN_CHANGJING.instantiate()
	zei.set_script(ShenYuanLiWeiTanBan)
	zei.yu_zhong = LI_WEI_TAN_YU_ZHONG
	zei.wan_jia = wan_jia
	zei.xun_lie_zhong = true  # 巡猎态生成：不索敌，玩家进巡猎半径才激活
	var ping_kuan := 1152.0
	if wan_jia.get_viewport() != null:
		ping_kuan = wan_jia.get_viewport().get_visible_rect().size.x
	var fang := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
	var chusheng: Vector2 = wan_jia.global_position + fang * ping_kuan * SHENG_CHENG_PING
	zei.chu_sheng_suo_ding = true  # 普通鱼出生锁 1 级；boss 血量走 chu_sheng_xue 注入
	var ceng := ZhangBen.wu_jin_ceng if ZhangBen.wu_jin_zhong else 0
	zei.zai_ru_ti_xing(ShenYuanLiWeiTanBan.chu_sheng_xue(
			float(ZhangBen.ti_xing_shang_xian()), ZhangBen.deng_ji, ceng), 0, 0)
	var dian_zu: Array[Vector2] = [chusheng]
	dian_zu.append(chusheng + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * XUN_LIE_DIAN_JU)
	dian_zu.append(chusheng + Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * XUN_LIE_DIAN_JU)
	zei._xun_lie_dian = dian_zu
	zhu_chang.add_child(zei)
	zei.global_position = chusheng
	_li_wei_tan = zei
	zhuang_tai = ZhuangTai.XUN_LIE
	_xun_lie_ji_shi = 0.0
	zhu_chang.set("_shen_yuan_li_wei_tan", zei)
	# 批次69：利维坦现身 → 任务板放行「击杀利维坦」依赖（实体在场才上板）
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"li_wei_tan", true, zei)  # 批次72：携带实体引用供追踪箭头
	zei.ji_huo_xin_hao.connect(_on_li_wei_tan_ji_huo)
	zei.zhuan_duan_xin_hao.connect(_on_li_wei_tan_zhuan_duan)
	zei.ji_bai_xin_hao.connect(_on_li_wei_tan_ji_bai)
	zei.you_zou_xin_hao.connect(_on_li_wei_tan_you_zou)
	_xian_shi("深渊利维坦在其领海巡猎——靠近它才会被盯上！")


# ---------- 巡猎态：等玩家进巡猎区 / 限时游走 ----------
func _geng_xin_xun_lie(miao: float) -> void:
	if not _li_wei_tan_you_xiao():
		_shou_wei(0.0)
		return
	_xun_lie_ji_shi += miao
	if _xun_lie_ji_shi >= XUN_LIE_SHI_XIAN:
		_li_wei_tan.you_zou()  # 玩家一直不进巡猎区：boss 游走（无奖励无冷却）
		return


# ---------- 战斗态：收口等信号 ----------
func _geng_xin_jin_xing() -> void:
	if not _li_wei_tan_you_xiao():
		_shou_wei(0.0)


func _li_wei_tan_you_xiao() -> bool:
	return _li_wei_tan != null and is_instance_valid(_li_wei_tan) \
			and not _li_wei_tan.si_le and _li_wei_tan.is_inside_tree()


# ---------- 激活：玩家进入巡猎区，正式开战 ----------
func _on_li_wei_tan_ji_huo() -> void:
	zhuang_tai = ZhuangTai.JIN_XING
	_xian_shi(WEN_XIAN_SHEN)


# ---------- 转阶段播报（P2 召唤 / P3 狂暴） ----------
func _on_li_wei_tan_zhuan_duan(duan: int) -> void:
	if duan == 1:
		_xian_shi(WEN_P2)
	elif duan == 2:
		_xian_shi(WEN_P3)


# ---------- 击杀收口：珍珠 + 无伤加成 + 经验 + 成就（防重发在发放口） ----------
func _on_li_wei_tan_ji_bai() -> void:
	var ren_wu := get_node_or_null("/root/RenWuBan")
	if ren_wu != null:
		ren_wu.ji_sha_li_wei_tan()  # 任务板击杀钩子（未启用时静默跳过）
	var cun := get_node_or_null("/root/CunDang")
	if cun != null:
		cun.ling_cheng_jiu_jiang(&"tu_yuan_zhe", int(cun.CHENG_JIU_ZHEN_ZHU[&"tu_yuan_zhe"]))
	ZhangBen.jia_jing_yan(int(JIANG_LI_JI * float(ZhangBen.dangqian_yuzhi())))
	var zhen := get_node_or_null("/root/ZhenZhu")
	var zhen_wen := ""
	var wan_mei := false
	if zhen != null:
		wan_mei = _li_wei_tan != null and is_instance_valid(_li_wei_tan) \
				and not bool(_li_wei_tan.get("_ben_ti_ming_zhong"))
		var diao := int(zhen.LI_WEI_TAN_DI_DIAO) + (int(zhen.LI_WEI_TAN_WU_SHANG_JIA) if wan_mei else 0)
		zhen.bi_diao(diao)
		zhen_wen = "，+%d 珍珠" % diao
	_xian_shi((WEN_BAO_JI_BAI_WAN_MEI if wan_mei else WEN_BAO_JI_BAI) + zhen_wen)
	_shou_wei(LENG_QUE_MIAO)


# ---------- 游走收口：空手（无奖励无冷却） ----------
func _on_li_wei_tan_you_zou() -> void:
	_shou_wei(0.0)


func _shou_wei(leng_que: float) -> void:
	if _li_wei_tan != null and is_instance_valid(_li_wei_tan):
		_li_wei_tan.ji_huo_xin_hao.disconnect(_on_li_wei_tan_ji_huo)
		_li_wei_tan.zhuan_duan_xin_hao.disconnect(_on_li_wei_tan_zhuan_duan)
		_li_wei_tan.ji_bai_xin_hao.disconnect(_on_li_wei_tan_ji_bai)
		_li_wei_tan.you_zou_xin_hao.disconnect(_on_li_wei_tan_you_zou)
	_li_wei_tan = null
	# 批次69：利维坦离场（击杀/游走）撤回任务板依赖——重抽期间不再出利维坦任务
	var ren_wu69 := get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"li_wei_tan", false)
	if zhu_chang != null and is_instance_valid(zhu_chang) \
			and zhu_chang.get("_shen_yuan_li_wei_tan") != null:
		zhu_chang.set("_shen_yuan_li_wei_tan", null)
	zhuang_tai = ZhuangTai.KONG_XIAN
	_leng_que_sheng_yu = leng_que
	_pan_ding_ji_shi = 0.0
	_pan_ding_jian_ge = sui_ji_jian_ge()


func _xian_shi(wen: String) -> void:
	if zhu_chang != null and is_instance_valid(zhu_chang) and zhu_chang.has_method("_xian_shi_xiao_xi"):
		zhu_chang._xian_shi_xiao_xi(wen)
	else:
		print(wen)
