extends Node2D
# 主场景协调者（批次 80，2026-12-14 架构分权重写）：
# 分权前本文件 1272 行，相机/演出/输入/HUD/海洋/遭遇编排全部挤在这里；
# 分权后只保留三件事——
#   1) 状态板：节点引用 + 全部调度器鸭子类型读写的遭遇状态（船/鲸鲨/乌贼/无尽boss/船潮）
#   2) 装配：_ready 创建各管家（RefCounted 成员，裸测试实例也自带）+ 事件调度器 + 信号接线
#   3) 门面：外部调用（VfxImpact 震屏、调度器横幅、测试直调的纯函数）一行委托给对应管家
# 管家组件在 scripts/zhu_chang_ku/：
#   HaiTu（海图纯函数）· XiangJiGuan（相机/震屏）· YanChuGuan（时停/慢放/技能镜头/瞄准）
#   ShuRuGuan（键盘/摇杆）· HudGuan（读数/状态卡/横幅/藏显）· HaiYangBuJing（无限海洋）
#   ZaoYuBianPai（鲸鲨/船/无尽/结局编排）
# 「信号向上、调用向下」：账本广播状态，Main 接线，管家只做被点名的活。

const HUAN_FANG_WU_DI_SHI_JIAN := 0.9  # （换房免伤旧口径，xu_yao_huan_fang_wu_di 纯函数仍读它）
const SHOU_JU_JIAO_BEN := preload("res://scripts/shou_ju_jiao_ben.gd")  # C 首局 10 分钟节奏脚本

# ---- 演出时间线常量：实现在 YanChuGuan，这里再导出保持 get_script_constant_map 口径（ce_ba_28 用例6）----
const JI_NENG_JING_TOU_BEI := YanChuGuan.JI_NENG_JING_TOU_BEI  # 放主动技时的拉远倍率
const ZHUAN_SHU_SHI_TING_HUAN_CHONG := YanChuGuan.ZHUAN_SHU_SHI_TING_HUAN_CHONG
const ZHUAN_SHU_JING_TOU_HUA_DONG := YanChuGuan.ZHUAN_SHU_JING_TOU_HUA_DONG
const ZHUAN_SHU_LUO_DING_TING_DUN := YanChuGuan.ZHUAN_SHU_LUO_DING_TING_DUN
const ZHUAN_SHU_HUI_FU_HOU_TING_LIU := YanChuGuan.ZHUAN_SHU_HUI_FU_HOU_TING_LIU
const ZHUAN_SHU_JING_TOU_HUI_HUA := YanChuGuan.ZHUAN_SHU_JING_TOU_HUI_HUA
const MAN_FANG_ZUI_DI_LIU_SU := YanChuGuan.MAN_FANG_ZUI_DI_LIU_SU
const SHI_TING_HUI_QU_SE := YanChuGuan.SHI_TING_HUI_QU_SE
const DA_ZHAO_SHI_YE_BEI := YanChuGuan.DA_ZHAO_SHI_YE_BEI  # 大招/专属技镜头取景倍数（技能圆直径 ×1.2）
const MIAO_ZHUN_JING_TOU_HUAN := YanChuGuan.MIAO_ZHUN_JING_TOU_HUAN
const MIAO_ZHUN_BIAN_JU := YanChuGuan.MIAO_ZHUN_BIAN_JU

# ---- 地图常量：实现在 HaiTu，再导出供旧读数口径（镜头/区域换算统一走 HaiTu）----
const DI_TU_MEI_GE := HaiTu.DI_TU_MEI_GE
const DI_TU_CHI_CUN := HaiTu.DI_TU_CHI_CUN
const QUAN_TU_LIMIT := HaiTu.QUAN_TU_LIMIT
const WAI_HAI_MING := HaiTu.WAI_HAI_MING
const DI_TU_MING := HaiTu.DI_TU_MING

# ---- 管家组件（RefCounted 成员：声明即 new，new()/set_script() 两种装配都成立；
# 反向引用 zhu_chang 由 _init（构造路径）或门面 _jie()（set_script 夹具路径）幂等注入）----
var xiang_ji: XiangJiGuan = XiangJiGuan.new()  # 相机管家：跟随/体型取景/战区 limit/震屏
var yan_chu: YanChuGuan = YanChuGuan.new()  # 演出管家：时停/慢放/技能镜头/瞄准
var shu_ru: ShuRuGuan = ShuRuGuan.new()  # 输入管家：键盘/摇杆
var hud: HudGuan = HudGuan.new()  # HUD 管家：读数/状态卡/终局HUD/横幅/藏显
var hai_yang: HaiYangBuJing = HaiYangBuJing.new()  # 海洋布景：无限世界三层视觉
var zao_yu: ZaoYuBianPai = ZaoYuBianPai.new()  # 遭遇编排：鲸鲨/机械船/无尽船潮/结局

# ---- 玩家与世界节点（相机管家/演出管家/HUD 管家都从 zhu_chang 读它们）----
@onready var yu: Yu = $Yu  # 玩家鱼实例
@onready var yu_qun: YuQun = $YuQun  # 鱼群生成器：决战期由 Main 通知停刷（只停新增，不清存量）
@onready var yao_gan: YaoGan = $UI/YaoGan  # 虚拟摇杆（只给方向，不给速度）
@onready var ti_xing_label: Label = $TiXingUI/TiXingLabel  # 体型数字（替代退役的血条）
@onready var xiao_hua_label: Label = $XiaoHuaUI/XiaoHuaLabel  # 消化槽读数
@onready var xiao_hua_tiao: ProgressBar = $XiaoHuaUI/XiaoHuaTiao  # 消化槽进度条
@onready var kong_zhi_dian: TextureRect = $KongZhiUI/DianMaTuBiao  # 电麻状态图标（被控制时亮）
@onready var kong_zhi_du: TextureRect = $KongZhiUI/DuYunTuBiao  # 毒晕状态图标（被控制时亮）
@onready var camera: Camera2D = $Camera2D  # 3×3 大地图相机：跟着玩家走，边界夹在地图内
@onready var shi_jian_label: Label = $ShiJianUI/ShiJianLabel  # 局内倒计时（经验条下方）
@onready var boss_label: Label = $BossUI/BossLabel  # Boss 名称（人类战才显示）
@onready var boss_tiao: TextureProgressBar = $BossUI/BossTiao  # Boss 血条（贴图条）
@onready var xiao_xi_label: Label = $XiaoXiUI/XiaoXiLabel  # 大事件横幅（降临/体型不足）

# ---- 遭遇状态板：全部调度器（随机事件/乌贼/利维坦/船潮）鸭子类型读写的公共棋盘 ----
var ji_qi_chuan: JiQiChuan = null  # 人类战机器船：生成后 Main 持有，胜利判定与血条都读它
var _wu_jin_chao: Node = null  # 批次 38：无尽船潮调度器（选「进入无尽模式」才创建；结束/死亡后拆走）
var _jing_sha: YuNpc = null  # 祭坛首领（鲸鲨）：8 分钟内打到残血 → 机器船提前降临
var _da_wang_wu_zei: YuNpc = null  # 批次 37：当前大王乌贼（乌贼战进行中的互斥标志，随机事件调度器读）
# 批次 48：无尽 boss 层遭遇的 boss（WuJinChao 进 boss 层时注入、击杀/脱战收口清空；
# 互斥标志供乌贼/利维坦/随机事件调度器挂起普通判定，血条复用现成 boss 血条）
var _wu_jin_boss_ceng: YuNpc = null
var tou_ding_xue_tiao: Node2D = null  # 玩家头顶体型血条（HUD 管家创建，门面透传）
var dang_qian_fang_jian := 4  # 当前房间镜像（0..8）；出祖海后为 -1
var dang_qian_kuai := Vector2i(1, 1)  # 当前块（无限世界，2026-11-29）：四向无界；祖海内与房间号一一对应

# 大招慢放标志转发器：vfx_impact 的「慢放期间只闪不顿」让位逻辑按 mu.get("_man_fang_zhong") 读
# Main（回归坑④钉死口径），分权后状态在演出管家——属性转发保持读数口不变
var _man_fang_zhong: bool:
	get:
		return yan_chu._man_fang_zhong if yan_chu != null else false
	set(value):
		if yan_chu != null:
			yan_chu._man_fang_zhong = value


func _init() -> void:
	# 构造路径注入反向引用（set_script 夹具没有 _init，由门面 _jie() 惰性补注，两者都幂等）
	for bu_jian in [xiang_ji, yan_chu, shu_ru, hud, hai_yang, zao_yu]:
		bu_jian.zhu_chang = self


func _jie(bu_jian: RefCounted) -> RefCounted:
	# 惰性注入：保证组件的 zhu_chang 指回本主场景（new() 路径已在 _init 注入，此处幂等）。
	# 测试夹具用 set_script 装配 main.gd 时不跑 _init，门面调用先过这里补齐引用。
	if bu_jian.get("zhu_chang") == null:
		bu_jian.set("zhu_chang", self)
	return bu_jian


func _ready() -> void:
	# 相机先对准玩家再开平滑，避免开局从 (0,0) 滑过来（相机管家开局对焦）
	_jie(xiang_ji).kai_ju_dui_jing()
	_jie(hud).gua_tou_ding_xue_tiao()  # 玩家头顶体型血条（红，跟随体型掉血）
	# 终局时间轴：阶段切换由账本广播，编排层负责“演出”（生成船、横幅、切结算页）
	ZhangBen.jie_duan_gai_bian.connect(_on_jie_duan_gai_bian)
	ZhangBen.ju_jie_shu.connect(_on_ju_jie_shu)
	# 三次遭遇（2026-11-29）：升级瞬间检测体型门槛——达标就降临下一艘机械船
	ZhangBen.sheng_ji.connect(_on_sheng_ji_zao_yu)
	# 帮吃成长（2026-11-29）：吞鱼到档弹横幅提示（涨的是档位，技能效果即时刷新走老信号）
	ZhangBen.bang_chi_cheng_zhang.connect(_on_bang_chi_cheng_zhang)
	# 批次 42（2026-12-05）：技能套装新激活/升档 → 横幅「套装激活：冰渊之握 2件」
	ZhangBen.tao_zhuang_ji_huo.connect(_on_tao_zhuang_ji_huo)
	yu.zhu_dong_yi_shi_fang.connect(_yu_ji_neng_la_yuan)
	yu.miao_zhun_gai_bian.connect(_on_yu_miao_zhun_gai_bian)  # 脱手选位：进/退瞄准态（E1）  # 放主动技：通用技轻拉远 / 专属技时停演出
	YinXiang.bo_bgm(&"tan_suo")  # 局内探索曲：从选择页的深海摇篮切过来
	# E2：把跨局隐藏压力修正交给鱼群（只影响刷怪节奏/数量，不碰玩家数值与能力池）
	yu_qun.ya_li_xiu_zheng = CunDang.ya_li_xiu_zheng
	# C：首局教学时间轴（只第一局；后续局不挂脚本，零额外开销）
	if CunDang.shi_fou_shou_ju():
		var jiao_ben := SHOU_JU_JIAO_BEN.new()
		jiao_ben.name = "ShouJuJiaoBen"
		add_child(jiao_ben)
		jiao_ben.kai_shi(self)
	_jie(zao_yu).sheng_cheng_jing_sha()
	# 无限世界（2026-11-29）：无换房、无黑场、无房间夹取；相机不设 limit，四向外海无限延伸
	dang_qian_kuai = HaiTu.kuai_hao(yu.global_position)
	dang_qian_fang_jian = HaiTu.qu_yu_pian(yu.global_position)
	_jie(xiang_ji).jie_chu_limit()
	camera.global_position = yu.global_position
	camera.reset_smoothing()
	_jie(hai_yang).da_jian_wu_xian_hai_yang()
	yu_qun.kai_qi_wu_xian(yu)  # 鱼群切窗口制：祖海九宫照旧，外海按环数成色分块生成/回收
	var zhi_wu := get_node_or_null(^"ZhiWuQun")
	if zhi_wu != null and zhi_wu.has_method(&"kai_qi_wu_xian"):
		zhi_wu.kai_qi_wu_xian()  # 植物分块生成：外海块按块种子确定性重生成
	# 批次 36（2026-12-04）：随机事件调度器——账本时钟驱动，45~90 秒一掷；
	# 船战/鲸鲨战期间不触发不计时（顺延），效果全部走「标记 + 还原」
	var sui_ji: Node = preload("res://scripts/sui_ji_shi_jian.gd").new()
	sui_ji.name = "SuiJiShiJian"
	sui_ji.wan_jia = yu
	sui_ji.yu_qun_guan = yu_qun
	sui_ji.zhu_chang = self
	add_child(sui_ji)
	# 批次 37（2026-12-04）：大王乌贼遭遇调度器——中档自然 boss（Lv.15 起，2~3 分钟一判 25%）；
	# 与船战/鲸鲨战/随机事件互斥（占用顺延），败退发奖励三件套并进 5 分钟冷却，游走脱战无冷却
	var zei_guan: Node = preload("res://scripts/wu_zei_zao_yu.gd").new()
	zei_guan.name = "WuZeiZaoYu"
	zei_guan.wan_jia = yu
	zei_guan.zhu_chang = self
	zei_guan.sui_ji_guan = sui_ji
	add_child(zei_guan)
	# 批次 47（2026-12-05）：深渊利维坦遭遇调度器——巡猎型顶配 boss（Lv.25 起/无尽 ≥8 层；
	# 在几个海区之间游弋，玩家进入其巡猎半径才正式开战）；与船战/鲸鲨/乌贼/随机事件互斥
	var li_guan: Node = preload("res://scripts/sheng_dan_diao_du.gd").new()
	li_guan.name = "ShengDanDiaoDu"
	li_guan.wan_jia = yu
	li_guan.zhu_chang = self
	li_guan.sui_ji_guan = sui_ji
	add_child(li_guan)
	# 批次 41（2026-12-05）：区域专属物件管理器——珍珠矿刷点（每海区 1~2 个，
	# 咬破开采掉 3~8 颗珍珠走 ZhenZhu 入账，冷却重生）+ 热泉喷口（热泉鱼强化点）
	var kuang_guan: Node = preload("res://scripts/qu_yu_wu_guan.gd").new()
	kuang_guan.name = "QuYuWuGuan"
	add_child(kuang_guan)
	# 批次 54（2026-12-06）：区域精英巢——祖海九宫每海区一处固定巢穴，常驻一只区域精英鱼
	# （本区专属鱼放大 1.3~1.5× + 游速 ×1.2 + 鱼王口径强化）；击杀必掉珍珠 8~15 颗
	# + 图鉴精英标记，巢穴 90 秒冷却后重置；每巢单槽位，同区结构性唯一
	var chao_guan: Node = preload("res://scripts/jing_ying_chao.gd").new()
	chao_guan.name = "JingYingChao"
	chao_guan.zhu_chang = self
	add_child(chao_guan)
	# 批次 40（2026-12-05）：连击系统 + 动态任务板——只有真局（Main.tscn 本体运行，
	# scene_file_path 命中）才启用：测试夹具 set_script 装配的假主场景不启用，
	# 旧测试的经验/进度断言零影响。完成/档位横幅的监听也挂在这里。
	if scene_file_path == "res://scenes/Main.tscn":
		var lian_guan := get_node_or_null("/root/LianJi")
		if lian_guan != null:
			lian_guan.kai_qi()
			lian_guan.dang_wei_sheng_ji.connect(_on_lian_dang_wei_sheng_ji)
		var ren_wu_guan := get_node_or_null("/root/RenWuBan")
		if ren_wu_guan != null:
			ren_wu_guan.kai_qi()
			ren_wu_guan.ren_wu_wan_cheng.connect(_on_ren_wu_wan_cheng)
		# 批次 44（2026-12-05）：成就珍珠奖励 + 图鉴集齐海区奖励——横幅播报
		CunDang.cheng_jiu_da_cheng.connect(_on_cheng_jiu_da_cheng)
		CunDang.hai_qu_ji_qi_da_cheng.connect(_on_hai_qu_ji_qi)
		# 批次 66（2026-12-07）：图鉴首次收录珍珠奖励——同一横幅组件播报
		CunDang.tu_jian_shou_lu_jiang_li.connect(_on_tu_jian_shou_lu)
	# 批次 46（2026-12-05）：每日挑战短局——开局播词缀横幅；「机械提前」词缀把首艘船门槛降为 0，
	# 这里按开局门槛补一次遭遇检测：达标直接降临（普通局恒走 chuan_zao_yu_ke_qi 原门槛，不受影响）
	if MeiRiTiaoZhan.zhan_zhong:
		_on_sheng_ji_zao_yu(0)
		var ci_ming: Array[String] = []
		for id in MeiRiTiaoZhan.ci_zhui:
			ci_ming.append(str(MeiRiTiaoZhan.zhao_ci_zhui(id).get("ming", id)))
		_xian_shi_xiao_xi("每日挑战 %d 秒！词缀：%s" % [
				int(MeiRiTiaoZhan.SHI_CHANG_MIAO), " ＋ ".join(ci_ming)])


func _process(delta: float) -> void:
	# 大招慢放恢复（批次 F）：墙钟推进进度（演出管家内部自带暂停豁免）
	_jie(yan_chu).zou_man_fang(delta)
	# 每帧只转发方向：转多快、游多快由鱼按体型自己算，Main 不掺和运动细节
	# 脱手瞄准中（E1）摇杆归指示器管：即使树没暂停（设置面板关掉后的边角情况），鱼也不能动
	yu.fang_xiang = Vector2.ZERO if yu.zai_miao_zhun() else shu_ru.du_qu_fang_xiang()
	_jie(hud).geng_xin()  # 体型读数 + 消化槽 + 电麻/毒晕状态卡
	# 相机跟随玩家；无限世界（2026-11-29）：探索不设 limit 四向延伸，人类战临时按战区取景；
	# 震屏/定向微震叠在相机分支之后（相机管家内部保证 offset 先归零再抖）
	_jie(xiang_ji).geng_xin(delta, yan_chu)
	_jie(hud).geng_xin_zhong_ju_hud()  # 终局 HUD：遭遇进度 + Boss 血条


func _exit_tree() -> void:
	# 慢放恢复到一半被切场景/回主菜单：时间流速必须带走，不然下个场景整个是慢的
	_jie(yan_chu).man_fang_jie_su()
	# 批次 40：切场景把任务板/连击 HUD 收起来（局外菜单/结算页不残留；数据由系统复位）
	var ren_wu_ceng := get_node_or_null("/root/RenWuBan")
	if ren_wu_ceng != null and ren_wu_ceng.has_method("guan_bi"):
		ren_wu_ceng.call("guan_bi")
	var lian_ceng := get_node_or_null("/root/LianJi")
	if lian_ceng != null and lian_ceng.has_method("guan_bi"):
		lian_ceng.call("guan_bi")


# ================= 门面：镜头与震屏（实现：XiangJiGuan） =================

func zhen_ping(fu_du: float, shi_chang: float) -> void:
	# 震屏（2026-11-27）：VfxImpact 打击感中枢沿树向上找到 Main 调这里
	_jie(xiang_ji).zhen_ping(fu_du, shi_chang)


func _zou_zhen_ping(delta: float) -> void:
	_jie(xiang_ji).zou_zhen_ping(delta)


func fang_xiang_zhen_ping(fu_du: float, shi_chang: float, fang: Vector2) -> void:
	# 定向微震（2026-11-28）：暴击 / 大招出手时镜头沿受击方向「被顶一下再弹回来」
	_jie(xiang_ji).fang_xiang_zhen_ping(fu_du, shi_chang, fang)


func _zou_fang_xiang_zhen_ping(delta: float) -> void:
	_jie(xiang_ji).zou_fang_xiang_zhen_ping(delta)


func _shi_jiao_bei() -> float:
	# 批次 68 体型口径取景倍率（纯函数，无头测试直调）
	return XiangJiGuan.shi_jiao_bei()


func _zai_ren_lei_zhan() -> bool:
	return _jie(xiang_ji)._zai_ren_lei_zhan()


func _zhan_qu() -> Rect2:
	return _jie(xiang_ji).zhan_qu()


func _suo_zhan_qu() -> void:
	_jie(xiang_ji).suo_zhan_qu()


func _jie_chu_limit() -> void:
	_jie(xiang_ji).jie_chu_limit()


# ================= 门面：演出（实现：YanChuGuan） =================

func _yu_ji_neng_la_yuan(neng: NengLi) -> void:
	_jie(yan_chu)._yu_ji_neng_la_yuan(neng)


func _on_yu_miao_zhun_gai_bian(neng: NengLi, kai: bool) -> void:
	_jie(yan_chu)._on_yu_miao_zhun_gai_bian(neng, kai)


func zhuan_shu_jing_tou_bei(neng: NengLi, shi_kou: Vector2 = Vector2.ZERO) -> float:
	return _jie(yan_chu).zhuan_shu_jing_tou_bei(neng, shi_kou)


func miao_zhun_jing_tou_bei(neng: NengLi, shi_kou: Vector2 = Vector2.ZERO) -> float:
	return _jie(yan_chu).miao_zhun_jing_tou_bei(neng, shi_kou)


func _kai_shi_ting_hui() -> void:
	_jie(yan_chu)._kai_shi_ting_hui()


func _tui_shi_ting_hui() -> void:
	_jie(yan_chu)._tui_shi_ting_hui()


func _zhuan_shu_jie_dong(neng: NengLi = null) -> void:
	_jie(yan_chu)._zhuan_shu_jie_dong(neng)


func _da_zhao_da_ji(neng: NengLi) -> void:
	_jie(yan_chu)._da_zhao_da_ji(neng)


func _man_fang_jie_su() -> void:
	_jie(yan_chu).man_fang_jie_su()


# ================= 门面：输入（实现：ShuRuGuan） =================

func _jian_pan_fang_xiang() -> Vector2:
	return _jie(shu_ru).jian_pan_fang_xiang()


func _du_qu_fang_xiang() -> Vector2:
	return _jie(shu_ru).du_qu_fang_xiang()


func _du_qu_tui_du() -> float:
	return _jie(shu_ru).du_qu_tui_du()


# ================= 门面：HUD（实现：HudGuan） =================

func _xian_shi_xiao_xi(wen_ben: String, tu: Texture2D = null) -> void:
	# 大事件横幅：调度器/编排层全走这个口（has_method 鸭子调用兼容）
	_jie(hud).xian_shi_xiao_xi(wen_ben, tu)


func _qie_huan_hud(ke_jian: bool) -> void:
	# 演出期间藏显全部 HUD（进化演出等外部系统调）
	_jie(hud).qie_huan_hud(ke_jian)


func _geng_xin_zhong_ju_hud() -> void:
	_jie(hud).geng_xin_zhong_ju_hud()


func _geng_xin_kong_zhi_tu_biao() -> void:
	_jie(hud).geng_xin_kong_zhi_tu_biao()


# ---- 横幅事件处理器（信号在 _ready 接线，展示归 HudGuan）----

func _on_bang_chi_cheng_zhang(neng: NengLi, xin_dang: int) -> void:
	_jie(hud).bang_chi_cheng_zhang_heng_fu(neng, xin_dang)


func _on_tao_zhuang_ji_huo(xin_xi: Dictionary) -> void:
	_jie(hud).tao_zhuang_ji_huo_heng_fu(xin_xi)


func _on_lian_dang_wei_sheng_ji(dang: int, bei_lv: float) -> void:
	_jie(hud).lian_dang_wei_sheng_ji_heng_fu(dang, bei_lv)


func _on_ren_wu_wan_cheng(ming: String, jiang_li: int) -> void:
	_jie(hud).ren_wu_wan_cheng_heng_fu(ming, jiang_li)


func _on_cheng_jiu_da_cheng(ming: String, jiang: int) -> void:
	_jie(hud).cheng_jiu_da_cheng_heng_fu(ming, jiang)


func _on_tu_jian_shou_lu(ming: String, jiang: int) -> void:
	_jie(hud).tu_jian_shou_lu_heng_fu(ming, jiang)


func _on_hai_qu_ji_qi(pian: int, kuang_jia: int) -> void:
	_jie(hud).hai_qu_ji_qi_heng_fu(pian, kuang_jia)


# ================= 门面：海图（实现：HaiTu 静态） =================

static func kuai_hao(wei: Vector2) -> Vector2i:
	return HaiTu.kuai_hao(wei)


func fang_jian_qu(pian: int) -> Rect2:
	return HaiTu.fang_jian_qu(pian)


func qu_yu_pian(shijie_wei: Vector2) -> int:
	return HaiTu.qu_yu_pian(shijie_wei)


func qu_yu_ming(weizhi: Vector2) -> String:
	return HaiTu.qu_yu_ming(weizhi)


func wai_hai_ceng_ming(weizhi: Vector2) -> String:
	return HaiTu.wai_hai_ceng_ming(weizhi)


func wai_hai_huan_shu(weizhi: Vector2) -> int:
	return HaiTu.wai_hai_huan_shu(weizhi)


func ren_lei_qu_zhuang(wan_jia_wei: Vector2, chuan_wei: Vector2, wan_jia_ti_xing_bei: float,
		shi_kou_chi_cun: Vector2, di_tu_qu: Rect2 = HaiTu.QUAN_TU_LIMIT) -> Dictionary:
	# 人类战取景纯函数（无头测试直调；几何实现在 HaiTu）
	return HaiTu.ren_lei_qu_zhuang(wan_jia_wei, chuan_wei, wan_jia_ti_xing_bei, shi_kou_chi_cun, di_tu_qu)


func xu_yao_huan_fang_wu_di(dang_qian_wu_di: bool, sheng_yu: float) -> bool:
	# 换房免伤不截短更长保护：无敌剩余 ≥0.9 秒就原样保留，否则（含无无敌）重开 0.9 秒
	# （换房黑场已随无限世界上线退役，此纯函数保留给门禁回归）
	return not dang_qian_wu_di or sheng_yu < HUAN_FANG_WU_DI_SHI_JIAN


# ================= 门面：遭遇编排（实现：ZaoYuBianPai） =================

func _on_sheng_ji_zao_yu(_xin_deng_ji: int) -> void:
	_jie(zao_yu).sheng_ji_zao_yu(_xin_deng_ji)


func _on_jie_duan_gai_bian(xin_jie_duan: int) -> void:
	_jie(zao_yu).jie_duan_gai_bian_ying(xin_jie_duan)


func _on_ju_jie_shu(jie_guo: int) -> void:
	_jie(zao_yu).ju_jie_shu_ying(jie_guo)


func _on_jing_sha_bei_ji_bai() -> void:
	_jie(zao_yu).jing_sha_bei_ji_bai()


func _on_ji_qi_chuan_bei_ji_bai() -> void:
	_jie(zao_yu).ji_qi_chuan_bei_ji_bai()


func _sheng_cheng_jing_sha() -> void:
	_jie(zao_yu).sheng_cheng_jing_sha()


func _sheng_cheng_ji_qi_chuan() -> void:
	_jie(zao_yu).sheng_cheng_ji_qi_chuan()


func _sheng_cheng_wu_jin_chuan(ceng: int) -> void:
	# 批次 38：无尽船潮调度器按层点名造船（has_method 鸭子调用兼容）
	_jie(zao_yu).sheng_cheng_wu_jin_chuan(ceng)


func jie_shu_wu_jin() -> void:
	# 批次 38：暂停菜单「结束无尽」入口
	_jie(zao_yu).jie_shu_wu_jin()


func _bo_jie_ju_yan_chu() -> void:
	_jie(zao_yu).bo_jie_ju_yan_chu()


func _on_jie_ju_guan_bi() -> void:
	_jie(zao_yu).jie_ju_guan_bi()


func _on_jie_ju_jin_wu_jin() -> void:
	_jie(zao_yu).jie_ju_jin_wu_jin()
