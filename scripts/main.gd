extends Node2D
# 主场景协调者：读摇杆方向，交给玩家鱼（输入层与运动层分离）
# 同时负责 3×3 大地图：相机跟随玩家，按玩家位置显示当前区域名

const DI_TU_MEI_GE := Vector2(1376.0, 768.0)  # 3×3 拼图单格尺寸（源图原生 1376×768）；无限世界的块与它同尺寸
const DI_TU_CHI_CUN := Vector2(4128.0, 2304.0)  # 祖海整图尺寸：核心九宫的边界，也是外海原点参照
const HUAN_FANG_WU_DI_SHI_JIAN := 0.9  # （换房免伤旧口径，xu_yao_huan_fang_wu_di 纯函数仍读它）
const REN_LEI_QUAN_TU_ZOOM := 0.85  # 人类战取景上限（zoom 越小看得越多）：动态取景不会比这更近
const QUAN_TU_LIMIT := Rect2(Vector2.ZERO, DI_TU_CHI_CUN)  # 九图演出/祖海内人类战的全图 limit
const WAI_HAI_MING := ["远海", "荒海", "渊海", "无尽深渊"]  # 外海分层名（按环数 1/2/3/4+）
const SHI_JIAO_MEI_JI := 0.0  # TASK-019：固定探索镜头 1.0 倍，体型增长不再被镜头拉远抵消
const SHI_JIAO_FENG_DING := 2.0  # 可见范围最多拉到 2 倍（保留旧上限语义；当前系数为 0 时恒 1.0）
const SHI_JIAO_FENG_DING_JI := 10  # Lv.10 封顶：等级无上限，镜头必须有上限，否则地图会缩成一点
const JI_QI_CHUAN_CHANGJING := preload("res://scenes/JiQiChuan.tscn")  # 人类战 Boss 蓝图
const DI_TU_PIN_JIE_YAN_CHU := preload("res://scripts/di_tu_pin_jie_yan_chu.gd")  # 人类战九图拼合演出（1A+2A）
const HUD_CENG_MING := [
	"JingYanTiao", "TiXingUI", "JiEUI", "XiaoHuaUI", "KongZhiUI",
	"ShiJianUI", "BossUI", "XiaoXiUI", "UI", "NengLiUI", "XiaoDiTuUI",
]  # 演出期间要藏的 HUD 层：名字固定，漏一个就会在超级视角里露出读数
const SHU_ZHI := preload("res://scripts/shu_zhi.gd")  # A 核心数值表
const SHOU_JU_JIAO_BEN := preload("res://scripts/shou_ju_jiao_ben.gd")  # C 首局 10 分钟节奏脚本
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")  # 鱼骨架：首领也用同一套
const FEN_YU := preload("res://data/yuzhong/fen_yu.tres")  # 鲸鲨鱼种（shi_boss = true）
const BOOS_CHU_SHENG_DIAN := Vector2(3440.0, 1920.0)  # 东南 · 远古祭坛地宫中心
const BOOS_XUN_LUO_DIAN := [
	Vector2(3000.0, 1750.0),  # 东南房间 8 内：左上
	Vector2(3850.0, 1750.0),  # 右上
	Vector2(3850.0, 2100.0),  # 右下
	Vector2(3000.0, 2100.0),  # 左下
]  # 首领只在东南祭坛房间内巡逻，不再跨九格
const BOOS_TI_SHI_SHI_JIAN := 360.0  # 第 6 分钟起提示巨影位置：给玩家留 2 分钟去挑战（首领四处游荡，位置现查）
const DI_TU_MING := [
	"西北 · 沉船锚链悬崖",
	"中北 · 微光珊瑚悬崖",
	"东北 · 浮空遗迹钟楼",
	"西侧 · 古沉船荧光溶洞",
	"正中 · 核心海山交汇大殿",
	"东侧 · 远古遗迹荧光森林",
	"西南 · 沉船宝库深渊",
	"中南 · 幽光晶洞深谷",
	"东南 · 远古祭坛地宫",
]  # 行优先：左上→中上→右上→左中→正中→右中→左下→中下→右下

@onready var yu: Yu = $Yu  # 玩家鱼实例
@onready var yu_qun: YuQun = $YuQun  # 鱼群生成器：决战期由 Main 通知停刷（只停新增，不清存量）
@onready var yao_gan: YaoGan = $UI/YaoGan  # 虚拟摇杆（只给方向，不给速度）
@onready var ti_xing_label: Label = $TiXingUI/TiXingLabel  # 体型数字（替代退役的血条）
@onready var ji_e_label: Label = $JiEUI/JiELabel  # 饥饿数字：低于 20 变红示警
@onready var ji_e_tiao: TextureProgressBar = $JiEUI/JiETiao  # 饥饿条（贴图条：空槽+填充）
@onready var xiao_hua_label: Label = $XiaoHuaUI/XiaoHuaLabel  # 消化槽读数
@onready var xiao_hua_tiao: ProgressBar = $XiaoHuaUI/XiaoHuaTiao  # 消化槽进度条
@onready var kong_zhi_dian: TextureRect = $KongZhiUI/DianMaTuBiao  # 电麻状态图标（被控制时亮）
@onready var kong_zhi_du: TextureRect = $KongZhiUI/DuYunTuBiao  # 毒晕状态图标（被控制时亮）
@onready var camera: Camera2D = $Camera2D  # 3×3 大地图相机：跟着玩家走，边界夹在地图内
@onready var shi_jian_label: Label = $ShiJianUI/ShiJianLabel  # 局内倒计时（经验条下方）
@onready var boss_label: Label = $BossUI/BossLabel  # Boss 名称（人类战才显示）
@onready var boss_tiao: TextureProgressBar = $BossUI/BossTiao  # Boss 血条（贴图条）
@onready var xiao_xi_label: Label = $XiaoXiUI/XiaoXiLabel  # 大事件横幅（降临/体型不足）
@onready var xiao_di_tu: XiaoDiTu = $XiaoDiTuUI/XiaoDiTu  # 上帝视角小地图：开局按读档透明度应用
var ji_qi_chuan: JiQiChuan = null  # 人类战机器船：生成后 Main 持有，胜利判定与血条都读它
var _jing_sha: YuNpc = null  # 祭坛首领（鲸鲨）：8 分钟内打到残血 → 机器船提前降临
var _yi_ti_shi_boos := false  # 第 6 分钟的巨影位置提示只弹一次
var yan_chu_zhong := false  # 九图拼合演出期间：锁输入 + 不吃不发招 + 暂不接管相机
var _yi_fang_jiu_tu_yan_chu := false  # 三次遭遇：九图演出只在第一艘降临前放一次
var _yan_chu_qian_qi_pao_ke_jian := true  # TASK-028：演出前装饰气泡层的可见性，结束还原
var _yan_chu_qian_she_zhi_ke_jian := true  # TASK-028：演出前设置按钮层的可见性，结束还原
var tou_ding_xue_tiao: Node2D = null  # 玩家头顶体型血条（演出时一起藏）
var dang_qian_fang_jian := 4  # 当前房间镜像（0..8）：小地图高亮用；出祖海后为 -1
var dang_qian_kuai := Vector2i(1, 1)  # 当前块（无限世界，2026-11-29）：四向无界；祖海内与房间号一一对应
var _shen_hai_di_pan: Node2D = null  # 无限深海底色层（z=-20，海图之下）
var _yuan_hai_an_ceng: Node2D = null  # 远海渐暗层（z=3，鱼之上、技能特效之下）


func _ready() -> void:
	# 相机先对准玩家再开平滑，避免开局从 (0,0) 滑过来
	camera.global_position = yu.global_position
	camera.reset_smoothing()
	camera.zoom = Vector2.ONE / _shi_jiao_bei()  # 首帧就按开局等级取景，避免 Lv.1 电鳗镜头跳变
	_gua_tou_ding_xue_tiao()  # 玩家头顶体型血条（红，跟随体型掉血）
	# 终局时间轴：阶段切换由账本广播，Main 只负责“演出”（生成船、横幅、切结算页）
	ZhangBen.jie_duan_gai_bian.connect(_on_jie_duan_gai_bian)
	ZhangBen.ju_jie_shu.connect(_on_ju_jie_shu)
	# 三次遭遇（2026-11-29）：升级瞬间检测体型门槛——达标就降临下一艘机械船
	ZhangBen.sheng_ji.connect(_on_sheng_ji_zao_yu)
	# 帮吃成长（2026-11-29）：吞鱼到档弹横幅提示（涨的是档位，技能效果即时刷新走老信号）
	ZhangBen.bang_chi_cheng_zhang.connect(_on_bang_chi_cheng_zhang)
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
	_sheng_cheng_jing_sha()
	# 无限世界（2026-11-29）：无换房、无黑场、无房间夹取；相机不设 limit，四向外海无限延伸
	dang_qian_kuai = kuai_hao(yu.global_position)
	dang_qian_fang_jian = qu_yu_pian(yu.global_position)
	_jie_chu_limit()
	camera.global_position = yu.global_position
	camera.reset_smoothing()
	_da_jian_wu_xian_hai_yang()
	yu_qun.kai_qi_wu_xian(yu)  # 鱼群切窗口制：祖海九宫照旧，外海按环数成色分块生成/回收
	var zhi_wu := get_node_or_null(^"ZhiWuQun")
	if zhi_wu != null and zhi_wu.has_method(&"kai_qi_wu_xian"):
		zhi_wu.kai_qi_wu_xian()  # 植物分块生成：外海块按块种子确定性重生成
	# 小地图透明度：读档值开局生效（设置面板拖动时另行即时推送）
	xiao_di_tu.she_tou_ming_du(CunDang.xiao_di_tu_tou_ming)


func _geng_xin_kong_zhi_tu_biao() -> void:
	# 电麻/毒晕：不再用进度条——条在涨时图标渐亮；被控制（失控）时高亮脉动
	var man := maxf(ZhangBen.KONG_ZHI_SHANG_XIAN, 1.0)
	var dian := clampf(ZhangBen.dian_ma / man, 0.0, 1.0)
	var du := clampf(ZhangBen.du_yun / man, 0.0, 1.0)
	var shou_kong := ZhangBen.zai_kong_zhi()
	var mai := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.02)  # 被控制脉动亮度
	_geng_xin_zhuang_tai_ka(kong_zhi_dian, dian,
			shou_kong and ZhangBen.kong_zhi_lei_xing == &"dian_ma", mai)
	_geng_xin_zhuang_tai_ka(kong_zhi_du, du,
			shou_kong and ZhangBen.kong_zhi_lei_xing == &"du_yun", mai)


func _geng_xin_zhuang_tai_ka(ka: TextureRect, liang: float, bei_kong: bool, mai: float) -> void:
	if ka == null:
		return
	ka.visible = bei_kong or liang > 0.0
	if not ka.visible:
		return
	ka.modulate.a = mai if bei_kong else (0.3 + 0.45 * liang)


func _gua_tou_ding_xue_tiao() -> void:
	# 玩家头顶体型血条：top_level 脱离鱼的体型缩放，屏幕恒定大小；随体型（血量）掉红条
	var tiao = Node2D.new()
	tiao.set_script(load("res://scripts/tou_ding_xue_tiao.gd"))
	tiao.mu_biao = yu
	tiao.top_level = true
	tiao.z_index = 100
	add_child(tiao)
	tou_ding_xue_tiao = tiao


func _process(delta: float) -> void:
	# 大招慢放恢复中（批次 F）：按墙钟推进进度。2026-11-29 连吞连锁实锤：打击感顿帧把
	# Engine.time_scale 压到 0.02 的中转帧上，delta/time_scale 会爆冲（实测 10ms 冲 0.14 进度），
	# 坡道被提前冲完 → 镜头跟随提前接管。改用 ticks_msec 真实时间累计：顿帧/时序抖动一律免疫。
	if _man_fang_zhong:
		if get_tree().paused:
			_man_fang_shang_bi = 0  # 暂停菜单/弹窗期间不累计；回来自首帧重新起算
		else:
			var xian_zai := Time.get_ticks_msec()
			if _man_fang_shang_bi > 0:
				_man_fang_yi_yong += float(xian_zai - _man_fang_shang_bi) / 1000.0
			_man_fang_shang_bi = xian_zai
			var t := minf(_man_fang_yi_yong / _man_fang_shi_chang, 1.0)
			_she_man_fang_jin_du(1.0 - (1.0 - t) * (1.0 - t))  # 二次缓出：先快后慢
			if t >= 1.0:
				_man_fang_jie_dong()
	# 每帧只转发方向：转多快、游多快由鱼按体型自己算，Main 不掺和运动细节
	# 九图演出期间强制零输入：玩家鱼自己也会在 _process 里提前返回
		# 脱手瞄准中（E1）摇杆归指示器管：即使树没暂停（设置面板关掉后的边角情况），鱼也不能动
	yu.fang_xiang = Vector2.ZERO if (yan_chu_zhong or yu.zai_miao_zhun()) else _du_qu_fang_xiang()
	# 等级由经验条的 DengJiLabel 显示；这里只报当前体型（血量）/上限，受伤回血一眼可见
	ti_xing_label.text = "体型 %.1f/%.1f" % [ZhangBen.dang_qian_ti_xing, ZhangBen.ti_xing_shang_xian()]
	# 饥饿：账本每帧扣，这里只读不写；低于 20 变红，提醒“该找东西吃了”
	ji_e_tiao.value = ZhangBen.ji_e
	ji_e_label.text = "饥饿 %d/%d" % [int(ZhangBen.ji_e), int(ZhangBen.JI_E_SHANG_XIAN)]
	ji_e_label.modulate = Color(1.0, 0.45, 0.45) if ZhangBen.ji_e < 20.0 else Color.WHITE
	# 消化槽：第一口的进度；肚子里没东西就不显示百分比
	if yu.xiao_hua_jin_du > 0.0:
		xiao_hua_tiao.value = yu.xiao_hua_jin_du * 100.0
		xiao_hua_label.text = "消化 %d%%" % int(yu.xiao_hua_jin_du * 100.0)
	else:
		xiao_hua_tiao.value = 0.0
		xiao_hua_label.text = "消化 —"
	# 电麻/毒晕：状态图标显示（条在涨 → 渐亮；被控制 → 高亮脉动），不再用进度条/读数
	_geng_xin_kong_zhi_tu_biao()
	# 相机跟随玩家；无限世界（2026-11-29）：探索不设 limit 四向延伸，人类战临时按战区取景
	# 演出期间相机由 DiTuPinJieYanChu 接管，这里不要再每帧抢回来
	if not yan_chu_zhong:
		if _zai_ren_lei_zhan():
			# 决战取景：先恢复战区 limit，再彻底清零 offset。
			# 旧版固定 offset=(0,-260) 会让 Camera2D 绕过 limit 上移画面，向上游就看到背景外灰区；
			# 现在中心由纯函数按地图可见矩形夹取，offset 必须保持 0。
			_suo_zhan_qu()
			camera.offset = Vector2.ZERO
			# 决战直接取景（关闭平滑）：玩家/船贴地图边缘时避免相机滞后半拍露出灰边
			camera.position_smoothing_enabled = false
			_ying_yong_ren_lei_qu_zhuang()
		else:
			camera.global_position = yu.global_position
			camera.offset = Vector2.ZERO
			# 普通探索（含船沉后的收尾）解除全部 limit：把人类战借用的战区取景归还给无限世界
			_jie_chu_limit()
			camera.position_smoothing_enabled = true
			# 镜头拉远：等级越高看得越远（范围 ×(1+0.1×等级)，Lv.10 封顶 2.0×）
			# Camera2D.zoom 是放大倍数，>1 看得更少；范围 ×N 等价于 zoom ÷N
			# 专属技演出镜头（拉远/停留/滑回）在跑、或大招慢放恢复中时不抢 zoom：否则解冻当帧就被拍回基准，停留和滑回全白做（批次 F 修）
			if not _man_fang_zhong and (_yan_chu_jing_tou_tui == null or not _yan_chu_jing_tou_tui.is_valid()):
				camera.zoom = Vector2.ONE / _shi_jiao_bei()
		if not _zai_ren_lei_zhan():
			# 无限世界（2026-11-29）：块号变化才报区域名——祖海报九宫名，外海报「层 · 方向」
			var kuai := kuai_hao(yu.global_position)
			if kuai != dang_qian_kuai:
				dang_qian_kuai = kuai
				dang_qian_fang_jian = qu_yu_pian(yu.global_position) if _zai_zu_hai(kuai) else -1
				_xian_shi_xiao_xi("进入 " + qu_yu_ming(yu.global_position))
	_zou_zhen_ping(delta)  # 震屏（2026-11-27）：在上面把 offset 归零之后再抖，否则每帧被冲掉
	_zou_fang_xiang_zhen_ping(delta)  # 定向微震（2026-11-28）：同理，叠在随机震屏之后
	_geng_xin_zhong_ju_hud()


var _zhen_sheng_yu := 0.0  # 震屏剩余秒数（>0 = 正在震）
var _zhen_fu_du := 0.0  # 本次震屏起始幅度（世界像素）
var _zhen_shi_chang := 0.01  # 本次震屏总时长（算衰减比例用）


func zhen_ping(fu_du: float, shi_chang: float) -> void:
	# 震屏（2026-11-27，项目首次接入）：短促随机抖动，幅度线性衰减到 0；连着震取「更强」的那次
	if _zhen_sheng_yu <= 0.0 or fu_du * shi_chang >= _zhen_fu_du * _zhen_sheng_yu:
		_zhen_fu_du = fu_du
		_zhen_sheng_yu = shi_chang
		_zhen_shi_chang = maxf(shi_chang, 0.01)


func _zou_zhen_ping(delta: float) -> void:
	# 震屏每帧：offset = 随机方向 × 幅度 × 剩余比例；震完那一帧偏移已是 0，不留残偏移
	if _zhen_sheng_yu <= 0.0:
		return
	_zhen_sheng_yu = maxf(0.0, _zhen_sheng_yu - delta)
	camera.offset = Vector2.from_angle(randf() * TAU) * randf_range(0.35, 1.0) * _zhen_fu_du * (_zhen_sheng_yu / _zhen_shi_chang)


var _fang_zhen_sheng_yu := 0.0  # 定向微震剩余秒数（>0 = 正在震）
var _fang_zhen_fu_du := 0.0  # 定向微震起始幅度（世界像素）
var _fang_zhen_shi_chang := 0.01  # 定向微震总时长（算衰减比例用）
var _fang_zhen_fang := Vector2.RIGHT  # 受击方向（镜头沿这条轴来回摆）


func fang_xiang_zhen_ping(fu_du: float, shi_chang: float, fang: Vector2) -> void:
	# 定向微震（2026-11-28，打击感中枢用）：暴击 / 大招出手时镜头沿受击方向「被顶一下再弹回来」。
	# 与随机震屏（zhen_ping）分开记：两个可以同时存在，互不覆盖；VfxImpact 往上找到 Main 就调这里
	_fang_zhen_fu_du = maxf(fu_du, 0.0)
	_fang_zhen_shi_chang = maxf(shi_chang, 0.01)
	_fang_zhen_sheng_yu = _fang_zhen_shi_chang
	_fang_zhen_fang = fang.normalized() if fang.length() > 0.01 else Vector2.RIGHT


func _zou_fang_xiang_zhen_ping(delta: float) -> void:
	# 阻尼微震：幅度 = 起始幅度 × 剩余比例²（平方衰减 = 越到后面越软），沿受击方向来回摆 1.5 个来回。
	# 取负号：镜头往受击的反方向被顶开，画面上的鱼群看起来是「朝受击方向被撞了一下」；最后一帧偏移归 0
	if _fang_zhen_sheng_yu <= 0.0:
		return
	_fang_zhen_sheng_yu = maxf(0.0, _fang_zhen_sheng_yu - delta)
	var bi := _fang_zhen_sheng_yu / _fang_zhen_shi_chang
	camera.offset -= _fang_zhen_fang * sin((1.0 - bi) * PI * 3.0) * _fang_zhen_fu_du * bi * bi


func _geng_xin_zhong_ju_hud() -> void:
	# 终局 HUD：遭遇进度 + Boss 血条——只读账本与船节点，不反写状态
	# 三次遭遇（2026-11-29）：不再有倒计时（无超时判负），时间位改报沉船进度
	var qian_zhui := "人类战 " if ZhangBen.jie_duan == ZhangBen.JieDuan.REN_LEI_ZHAN else "遨游 "
	shi_jian_label.text = "%s%s · 机械船 %d/3" % [qian_zhui,
			ZhangBen.ge_shi_shi_jian(ZhangBen.ju_nei_shi_jian), ZhangBen.yi_chen_chuan]
	shi_jian_label.modulate = Color.WHITE
	var you_chuan := is_instance_valid(ji_qi_chuan) and not ji_qi_chuan.si_le
	boss_label.visible = you_chuan
	boss_tiao.visible = you_chuan
	if you_chuan:
		boss_tiao.max_value = ji_qi_chuan.zui_da_xue
		boss_tiao.value = ji_qi_chuan.xue
		boss_label.text = "%s %d/%d" % [ji_qi_chuan.chuan_ming(),
				int(ji_qi_chuan.xue), int(ji_qi_chuan.zui_da_xue)]
	# 首次逼近 Lv.5 门槛前给一次指引：鲸鲨还活着就告诉玩家东南有硬仗（顺便攒等级）
	if not _yi_ti_shi_boos and is_instance_valid(_jing_sha) and not _jing_sha.si_le \
			and ZhangBen.ju_nei_shi_jian >= BOOS_TI_SHI_SHI_JIAN:
		_yi_ti_shi_boos = true
		# 首领已固定盘踞东南房间：提示用“盘踞”，不再说它到处游荡
		_xian_shi_xiao_xi("巨影盘踞在 %s" % qu_yu_ming(_jing_sha.global_position))


func _sheng_cheng_jing_sha() -> void:
	# 祭坛首领：和普通鱼共用 YuNpc 场景，靠鱼种表的 shi_boss 标记身份
	# 四处巡逻、不随鱼群刷新、不被出屏回收——玩家得在地图上找它（或等它巡过来）
	_jing_sha = YU_NPC_CHANGJING.instantiate()
	_jing_sha.yu_zhong = FEN_YU
	_jing_sha.position = BOOS_CHU_SHENG_DIAN
	_jing_sha.xun_luo_dian.assign(BOOS_XUN_LUO_DIAN)  # 四个巡逻点：注入给首领 AI
	_jing_sha.sudu = 60.0  # 巡逻游得慢：玩家能绕到它侧面；追击速度另算（YuNpc 常量）
	# TASK-021：首领只在自己房间索敌/追击，禁止跨房贴脸
	_jing_sha.xian_ding_qu = fang_jian_qu(8)
	add_child(_jing_sha)
	_jing_sha.bei_ji_bai.connect(_on_jing_sha_bei_ji_bai)
	# 开局不再放全屏漩涡门（用户拍板：进游戏的开场特效没必要）；首领已固定盘踞东南房间


func _on_jing_sha_bei_ji_bai() -> void:
	# 鲸鲨 = 普通世界首领（2026-11-29 三次遭遇重做：不再联动「提前开战」）
	_jing_sha = null
	_xian_shi_xiao_xi("鲸鲨败退！它的领地归你了")


func _on_sheng_ji_zao_yu(_xin_deng_ji: int) -> void:
	# 三次遭遇触发器：每次升级检测体型门槛——达标且当前无船/无演出 → 降临下一艘
	if yan_chu_zhong or is_instance_valid(ji_qi_chuan):
		return
	if ZhangBen.chuan_zao_yu_ke_qi():
		ZhangBen.kai_shi_ren_lei_zhan()  # 广播 jie_duan_gai_bian → _on_jie_duan_gai_bian


func _on_bang_chi_cheng_zhang(neng: NengLi, xin_dang: int) -> void:
	# 帮吃成长到档（2026-11-29）：横幅 + 升档音效；效果与按钮档位已由老信号刷新
	YinXiang.fang(&"sheng_ji")
	_xian_shi_xiao_xi("%s 吃出感觉了：Lv.%d" % [neng.ming_zi, xin_dang])


func _on_jie_duan_gai_bian(xin_jie_duan: int) -> void:
	# 账本宣布进入人类战：第一艘放九图拼合演出（每局只此一次），后两艘直接降临
	if xin_jie_duan == ZhangBen.JieDuan.REN_LEI_ZHAN:
		if not _yi_fang_jiu_tu_yan_chu:
			_bo_fang_ren_lei_yan_chu()
		else:
			_sheng_cheng_ji_qi_chuan()
			_ying_yong_ren_lei_qu_zhuang()
			camera.reset_smoothing()
			YinXiang.fang(&"jing_bao")
			_xian_shi_xiao_xi("%s逼近！" % JiQiChuan.CHUAN_XING_MING[
					mini(ZhangBen.yi_chen_chuan, JiQiChuan.CHUAN_XING_MING.size() - 1)])


func _bo_fang_ren_lei_yan_chu() -> void:
	# 演出入口：锁玩家、藏 HUD、藏整张背景，交给 DiTuPinJieYanChu 自己跑时间轴
	if yan_chu_zhong or is_instance_valid(ji_qi_chuan):
		return
	yan_chu_zhong = true
	_yi_fang_jiu_tu_yan_chu = true  # 三次遭遇：九图演出只在第一艘前放，后两艘直接降临
	_suo_quan_tu()  # 九图演出要 zoom 到全图：先解除房间 limit，避免相机被裁在当前房
	# 先取消正在放的主动技，再锁移动/吞噬/自动咬；10 秒无敌覆盖演出 + 落地后的缓冲
	yu.she_yan_chu_kong_zhi(true)
	yu.jin_ru_wudi(10.0)
	# 整张背景与世界里的活物一起收：九块图飞入时，鱼群/植物/鲸鲨不能浮在空底色上
	$Haodi.visible = false
	$YuQun.visible = false
	$ZhiWuQun.visible = false
	if is_instance_valid(_shen_hai_di_pan):
		_shen_hai_di_pan.visible = false
	if is_instance_valid(_yuan_hai_an_ceng):
		_yuan_hai_an_ceng.visible = false  # 远海渐暗层在世界 z=3，会盖住演出拼图，必须一起藏
	if is_instance_valid(_jing_sha):
		_jing_sha.visible = false
	_qie_huan_hud(false)
	# TASK-028：黑边/标题期间装饰气泡与设置按钮不应浮在演出层上；先记原值，结束再还
	var qi_pao := get_node_or_null("QiPaoCeng") as Node2D
	if qi_pao != null:
		_yan_chu_qian_qi_pao_ke_jian = qi_pao.visible
		qi_pao.visible = false
	var she_zhi := get_node_or_null("SheZhi") as CanvasLayer
	if she_zhi != null:
		_yan_chu_qian_she_zhi_ke_jian = she_zhi.visible
		she_zhi.visible = false
	var yan_chu: DiTuPinJieYanChu = DI_TU_PIN_JIE_YAN_CHU.new()
	yan_chu.name = "DiTuPinJieYanChu"
	yan_chu.jie_shu.connect(_on_ren_lei_yan_chu_jie_shu)
	add_child(yan_chu)
	yan_chu.bo_fang(yu, camera, qu_yu_ming(yu.global_position),
			Vector2.ONE / _shi_jiao_bei())


func _on_ren_lei_yan_chu_jie_shu() -> void:
	# 演出结束（自然或跳过）：交还相机/输入/HUD，显示整图背景，再让船真正落到玩家头顶
	yan_chu_zhong = false
	yu.she_yan_chu_kong_zhi(false)
	yu.fang_xiang = Vector2.ZERO
	$Haodi.visible = true
	$YuQun.visible = true
	$ZhiWuQun.visible = true
	if is_instance_valid(_shen_hai_di_pan):
		_shen_hai_di_pan.visible = true
	if is_instance_valid(_yuan_hai_an_ceng):
		_yuan_hai_an_ceng.visible = true
	if is_instance_valid(_jing_sha):
		_jing_sha.visible = true
	_qie_huan_hud(true)
	# TASK-028：还原演出期间藏起的装饰气泡与设置按钮（只还原可见性，不动流程时序）
	var qi_pao := get_node_or_null("QiPaoCeng") as Node2D
	if qi_pao != null:
		qi_pao.visible = _yan_chu_qian_qi_pao_ke_jian
	var she_zhi := get_node_or_null("SheZhi") as CanvasLayer
	if she_zhi != null:
		she_zhi.visible = _yan_chu_qian_she_zhi_ke_jian
	# 演完先恢复战区 limit 并清零 offset（旧版固定 -260 上移就是灰区根因）。
	# 先让船落位，再按玩家+船实际位置取景；若船因故不存在，取景函数会自动以玩家为中心。
	_suo_zhan_qu()
	camera.offset = Vector2.ZERO
	camera.position_smoothing_enabled = false
	_sheng_cheng_ji_qi_chuan()
	_ying_yong_ren_lei_qu_zhuang()
	camera.reset_smoothing()
	_xian_shi_xiao_xi("%s降临！" % ji_qi_chuan.chuan_ming())


func _qie_huan_hud(ke_jian: bool) -> void:
	# 演出期间藏所有读数与摇杆；头顶血条是 top_level 节点，单独藏
	for ming in HUD_CENG_MING:
		var ceng := get_node_or_null(ming) as CanvasLayer
		if ceng != null:
			ceng.visible = ke_jian
	if is_instance_valid(tou_ding_xue_tiao):
		tou_ding_xue_tiao.visible = ke_jian


func _sheng_cheng_ji_qi_chuan() -> void:
	# 只在玩家上方生成一次；重复调用不会叠出两条船
	if is_instance_valid(ji_qi_chuan):
		return
	# 机器船降临 = 决战期开始：通知鱼群停刷，存量 NPC 保持原样（2026-11-02 拍板）
	yu_qun.ting_zhi_shua_xin()
	ji_qi_chuan = JI_QI_CHUAN_CHANGJING.instantiate()
	ji_qi_chuan.wan_jia = yu  # 注入玩家：船不靠组名找人，测试也好塞假玩家
	# 三次遭遇（2026-11-29）：船型按已沉船数递进（0 鱼叉船 / 1 渔网机械船 / 2 导弹战舰）
	# 血量/招式/主题色全在 JiQiChuan 的船型档案里；Main 不写第二份配置
	ji_qi_chuan.chuan_xing = mini(ZhangBen.yi_chen_chuan, JiQiChuan.CHUAN_XING_XUE.size() - 1)
	var chuan_xue := JiQiChuan.chuan_xing_xue(ji_qi_chuan.chuan_xing)
	ji_qi_chuan.zui_da_xue = chuan_xue
	ji_qi_chuan.xue = chuan_xue
	# 鲸鲨还活着：船降临后先打它 8~10 秒（玩家咬船会立刻转仇）
	ji_qi_chuan.jing_sha = _jing_sha if is_instance_valid(_jing_sha) and not _jing_sha.si_le else null
	# 悬停高度跟船体常量走（×0.8 后为 480px），不要在 Main 里写死 600
	ji_qi_chuan.position = yu.global_position + Vector2(0.0, -JiQiChuan.XUAN_FU_GAO_DU)
	add_child(ji_qi_chuan)
	ji_qi_chuan.bei_ji_bai.connect(_on_ji_qi_chuan_bei_ji_bai)
	YinXiang.bo_bgm(&"jue_zhan")  # 决战曲：船降临即换，胜利/失败进结算页再切回深海摇篮


func _on_ji_qi_chuan_bei_ji_bai() -> void:
	# 船沉了（2026-11-29 三次遭遇）：
	# 前两艘 → 沉船奖励（+3 级）、回正常生态、恢复刷鱼、决战曲切回探索曲
	# 第三艘 → 延后给奖励，先走胜利结局画面（JieJuYanChu），关闭时再补
	var shi_di_san := ZhangBen.yi_chen_chuan >= JiQiChuan.CHUAN_XING_XUE.size() - 1
	var chuan_ming := ji_qi_chuan.chuan_ming() if is_instance_valid(ji_qi_chuan) else "机械船"
	if shi_di_san:
		ZhangBen.chen_chuan(false)  # 记沉船 + 判胜利；奖励留给结局画面关闭时
	else:
		ZhangBen.chen_chuan(true)  # 记沉船 + 直升 3 级 + 回正常生态
		yu_qun.hui_fu_shua_xin()
		YinXiang.bo_bgm(&"tan_suo")  # 决战结束回探索曲：世界还有下一艘船等着
		_xian_shi_xiao_xi("%s沉没！体型暴涨！" % chuan_ming)


func _on_ju_jie_shu(jie_guo: int) -> void:
	# 胜负已定：死亡立即切结算页（不走这里）；失败已废弃（不再有超时判负）
	# 胜利 = 第三艘沉没：留 1.2 秒看沉船动画，再盖结局画面（胜利 + 制作人员表），
	# 关闭后回海里继续自由游——世界不锁死
	if jie_guo == ZhangBen.JieJu.SI_WANG:
		return
	if jie_guo == ZhangBen.JieJu.SHENG_LI:
		_xian_shi_xiao_xi("导弹战舰沉没！深海自由了！")
		await get_tree().create_timer(1.2).timeout
		_bo_jie_ju_yan_chu()
	elif jie_guo == ZhangBen.JieJu.SHI_BAI:
		_xian_shi_xiao_xi("时间耗尽——机器船仍在头顶")
		await get_tree().create_timer(1.2).timeout
		get_tree().change_scene_to_file("res://scenes/JieSuan.tscn")


func _bo_jie_ju_yan_chu() -> void:
	# 结局画面（不切场景）：世界暂停在后面，玩家看完制作人员表点「继续遨游」
	var jie_ju := JieJuYanChu.new()
	jie_ju.name = "JieJuYanChu"
	jie_ju.guan_bi.connect(_on_jie_ju_guan_bi)
	add_child(jie_ju)


func _on_jie_ju_guan_bi() -> void:
	# 结局画面关闭：世界解锁继续自由游（饥饿/时钟照常），补发第三艘的沉船奖励
	ZhangBen.ji_xu_you()
	ZhangBen.chen_chuan_jiang_li()  # 直升 3 级：升级三选一这时才弹，不和结局画面抢屏
	yu_qun.hui_fu_shua_xin()
	YinXiang.bo_bgm(&"tan_suo")  # 胜利后的深海：回探索曲继续遨游
	camera.reset_smoothing()


func _xian_shi_xiao_xi(wen_ben: String) -> void:
	# 横幅：亮 2 秒 + 0.8 秒淡出；连续触发时后一条直接覆盖前一条的补间
	xiao_xi_label.text = wen_ben
	xiao_xi_label.visible = true
	xiao_xi_label.modulate.a = 1.0
	var bu_jian := create_tween()
	bu_jian.tween_interval(2.0)
	bu_jian.tween_property(xiao_xi_label, "modulate:a", 0.0, 0.8)
	bu_jian.tween_callback(func() -> void: xiao_xi_label.visible = false)


func _jian_pan_fang_xiang() -> Vector2:
	# PC 键盘原始方向（未归一化）；零向量 = 没按键
	var jian_pan := Vector2(
		(1.0 if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) else 0.0)
		- (1.0 if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) else 0.0),
		(1.0 if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
		- (1.0 if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) else 0.0)
	)
	return jian_pan


func _du_qu_fang_xiang() -> Vector2:
	# PC 键盘控制：WASD/方向键全构建生效（键盘优先覆盖摇杆，松开回落摇杆）；手机版无键盘不受影响
	var jian_pan := _jian_pan_fang_xiang()
	if jian_pan.length() > 0.0:
		return jian_pan.normalized()  # 键盘优先：按下时覆盖摇杆，松开回到摇杆
	return yao_gan.fang_xiang


func _du_qu_tui_du() -> float:
	# 输入力度 0~1（批次 E1 脱手瞄准分档，2026-11-27）：键盘没有力度概念，按了就是满力 1；
	# 摇杆 = 摇杆头偏移 ÷ 底板半径（轻推小、推满 1）。只在瞄准态由落点指示器读
	return 1.0 if _jian_pan_fang_xiang() != Vector2.ZERO else yao_gan.tui_du()


func _shi_jiao_bei() -> float:
	# 可见范围倍率：TASK-019 起 SHI_JIAO_MEI_JI=0，结果恒 1.0（固定探索镜头）
	# 公式保留：未来若恢复逐级拉远，只改系数即可；camera.zoom = 1.0 / _shi_jiao_bei()
	return minf(1.0 + SHI_JIAO_MEI_JI * mini(ZhangBen.deng_ji, SHI_JIAO_FENG_DING_JI), SHI_JIAO_FENG_DING)


const JI_NENG_JING_TOU_BEI := 0.72  # 放主动技时的拉远倍率（zoom 越小看得越多，0.72 ≈ 视野 ×1.4）
const YAN_CHU_JING_TOU_BEI := 0.6   # （已弃用，2026-11-27）专属技旧固定拉远倍率；现按技能圆直径算，见 zhuan_shu_jing_tou_bei
var _ji_neng_jing_tou_tui: Tween = null  # 技能镜头补间：连续放招先杀旧的，避免两条抢 zoom
var _yan_chu_jing_tou_tui: Tween = null  # 专属技演出镜头补间（与通用技分开管）


func _yu_ji_neng_la_yuan(neng: NengLi) -> void:
	# 技能释放镜头。专属技：时停演出（全场冻结→拉远→解冻让特效演）；通用技：轻量拉远。
	# 船战不介入：船战有专属取景（_ying_yong_ren_lei_qu_zhuang），别抢它的 zoom。
	if is_instance_valid(ji_qi_chuan):
		return
	if neng.suoshu_xing_tai != &"":
		_zhuan_shu_shi_ting(neng)
		return
	var ji := Vector2.ONE / _shi_jiao_bei()  # 基准 zoom：探索镜头的恒定值
	if _ji_neng_jing_tou_tui != null and _ji_neng_jing_tou_tui.is_valid():
		_ji_neng_jing_tou_tui.kill()
	_ji_neng_jing_tou_tui = create_tween()
	_ji_neng_jing_tou_tui.tween_property(camera, "zoom", ji * JI_NENG_JING_TOU_BEI, 0.18) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ji_neng_jing_tou_tui.tween_interval(0.9)
	_ji_neng_jing_tou_tui.tween_property(camera, "zoom", ji, 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func zhuan_shu_jing_tou_bei(neng: NengLi, shi_kou: Vector2 = Vector2.ZERO) -> float:
	# 专属技镜头倍率（纯函数，批次 3 2026-11-30 按用户口径改）：画面短边装下「技能圆直径 × DA_ZHAO_SHI_YE_BEI」，
	# 即 短边 ÷ zoom ≥ 直径 × 1.2 → zoom = 短边 ÷ (直径 × 1.2)；只拉远不拉近（算出来不比基准小就不动）。
	# zoom 越小看得越多；技能圆直径走 yu.ji_neng_ban_jing 唯一入口（身位/体长下限都已算好）
	var chuang := shi_kou
	if chuang.x <= 0.0 or chuang.y <= 0.0:
		chuang = camera.get_viewport().get_visible_rect().size
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var zhi_jing := yu.ji_neng_ban_jing(neng, dang) * 2.0
	return minf(1.0 / _shi_jiao_bei(), minf(chuang.x, chuang.y) / maxf(zhi_jing * DA_ZHAO_SHI_YE_BEI, 1.0))


var _shi_ting_hui_tui: Tween = null  # 时停灰补间（专属技用；与镜头补间分开管）
const SHI_TING_HUI_QU_SE := 0.85  # 专属技时停灰去色强度（比进化略浅：技能马上要放，别压掉特效颜色）


func _kai_shi_ting_hui() -> void:
	# 时停灰进场（Gemini T1，2026-11-27）：涟漪从玩家屏幕位置铺开，玩家周围一圈保留原色；树是暂停的，补间走 PROCESS
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju == null:
		return
	var cai := ju.material as ShaderMaterial
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	cai.set_shader_parameter(&"ripple_center", TeXiaoKu.shi_ting_hui_ju_biao(self, yu.global_position))
	cai.set_shader_parameter(&"keep_px", maxf(90.0, TeXiaoKu.ti_kuan(yu) * 1.2 * TeXiaoKu.shi_ting_hui_bian_huan_bei(self)))
	cai.set_shader_parameter(&"ripple_strength", 0.03)
	cai.set_shader_parameter(&"ripple_radius", 0.0)
	# 灰屏已经亮着（E1 脱手瞄准松手 → 紧接着进专属技时停）：去色强度不回零，从当前值补到目标——
	# 不然这里清零再升，两段时停之间会白闪一下
	if not (ju.visible and float(cai.get_shader_parameter(&"desat_amount")) > 0.01):
		cai.set_shader_parameter(&"desat_amount", 0.0)
	ju.visible = true
	_shi_ting_hui_tui = create_tween()
	_shi_ting_hui_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_shi_ting_hui_tui.tween_property(cai, "shader_parameter/ripple_radius", 1.5, 0.6)
	_shi_ting_hui_tui.parallel().tween_property(cai, "shader_parameter/desat_amount", SHI_TING_HUI_QU_SE, 0.2) \
			.set_trans(Tween.TRANS_SINE)


func _tui_shi_ting_hui() -> void:
	# 时停灰退场：解冻的同时 0.3 秒退净去色，整张藏掉（涟漪扭曲当场归零）
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju == null:
		return
	var cai := ju.material as ShaderMaterial
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	cai.set_shader_parameter(&"ripple_strength", 0.0)
	_shi_ting_hui_tui = create_tween()
	_shi_ting_hui_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_shi_ting_hui_tui.tween_property(cai, "shader_parameter/desat_amount", 0.0, 0.3) \
			.set_trans(Tween.TRANS_QUAD)
	_shi_ting_hui_tui.tween_callback(ju.hide)


const ZHUAN_SHU_SHI_TING_HUAN_CHONG := 0.8  # 脱手技松手后的专属技时停：镜头到位 → 解冻之间的缓冲（秒，批次 E2）
const ZHUAN_SHU_JING_TOU_HUA_DONG := 1.2  # 大招演出：定格后镜头滑到技能圆 2 倍视野的时长（秒，批次 F）
const ZHUAN_SHU_LUO_DING_TING_DUN := 0.3  # 大招演出：镜头落定后的停顿（秒，批次 F）
const ZHUAN_SHU_HUI_FU_HOU_TING_LIU := 0.5  # 大招演出：时间恢复正常后镜头在外面再停多久（秒，批次 F）
const ZHUAN_SHU_JING_TOU_HUI_HUA := 0.6  # 大招演出：镜头滑回基准的时长（秒，批次 F）
const MAN_FANG_ZUI_DI_LIU_SU := 0.02  # 慢放起点：不取绝对 0（留一丝流动，玩家能看出时间在爬回来）
var _man_fang_zhong := false  # 大招慢放恢复中（Engine.time_scale 不等于 1 的唯一时段）
var _man_fang_yi_yong := 0.0  # 慢放已走过的真实时间（秒）
var _man_fang_shang_bi := 0  # 慢放墙钟锚（Time.get_ticks_msec）；0 = 待起算/刚暂停，防顿帧中转帧爆冲
var _man_fang_shi_chang := 1.0  # 本发的慢放恢复时长（秒）
var _man_fang_hui_qi_dian := 0.0  # 慢放开始那一刻的时停灰去色强度（灰屏从这里按进度退净）
var _da_zhao_yan_chu_jie_dian: VfxYanChu.YanChuJieDian = null  # 大招三拍演出节点（批次 2：蓄力/冲击/余韵）


func _zhuan_shu_shi_ting(neng: NengLi) -> void:
	if not neng.ke_xuan_wei:
		_zhuan_shu_da_zhao_yan_chu(neng)
		return
	# 专属技时停演出（2026-11-27 加时停灰；批次 E2 加缓冲；批次 F 起只给脱手技用）：出手的瞬间全场时间冻结 + 全屏去色成冷灰 → 0.35 秒镜头拉远
	# （倍率按技能圆直径算，画面装得下直径 ×2）→ 镜头到位后再静止 0.8 秒 → 解冻：灰屏退去、技能真正“放”出来
	# → 镜头在外面停 1.2 秒 → 滑回基准。非脱手专属技走 _zhuan_shu_da_zhao_yan_chu 的大招时间线
	get_tree().paused = true
	_kai_shi_ting_hui()
	var ji := Vector2.ONE / _shi_jiao_bei()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = create_tween()
	_yan_chu_jing_tou_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)  # 暂停中照跑
	_yan_chu_jing_tou_tui.tween_property(camera, "zoom", ji * zhuan_shu_jing_tou_bei(neng), 0.35) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_yan_chu_jing_tou_tui.tween_interval(ZHUAN_SHU_SHI_TING_HUAN_CHONG)  # E2：镜头到位后画面静止 0.8 秒再恢复时间流
	_yan_chu_jing_tou_tui.tween_callback(_zhuan_shu_jie_dong.bind(neng))


func _zhuan_shu_da_zhao_yan_chu(neng: NengLi) -> void:
	# 专属技大招演出（批次 F，2026-11-27 按用户定的时间线；脱手技不走这里）：
	# 出手瞬间全场冻结 + 时停灰 → 1.2 秒镜头滑到装下技能圆 2 倍 → 落定停顿 0.3 秒 → 解冻并慢放恢复
	# 暂停期间玩家、鱼群、特效全停 = 玩家锁住；解冻后玩家和世界一起从慢到快恢复
	_man_fang_jie_su()  # 上一发还在慢放恢复中就又放了大招：先把时间流速结清，再进新的定格
	get_tree().paused = true
	_kai_shi_ting_hui()
	_da_zhao_yan_chu_qi_dong(neng)  # 批次 2 三拍演出：蓄力拍从进定格起播（节点 process_mode=ALWAYS，暂停期间照演）
	var ji := Vector2.ONE / _shi_jiao_bei()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = create_tween()
	_yan_chu_jing_tou_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_yan_chu_jing_tou_tui.tween_property(camera, "zoom", ji * zhuan_shu_jing_tou_bei(neng), ZHUAN_SHU_JING_TOU_HUA_DONG) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_yan_chu_jing_tou_tui.tween_interval(ZHUAN_SHU_LUO_DING_TING_DUN)
	_yan_chu_jing_tou_tui.tween_callback(_zhuan_shu_man_fang.bind(neng))


func _zhuan_shu_man_fang(neng: NengLi) -> void:
	# 镜头落定、停顿结束：解冻，时间流速从最低点开始爬回正常（技能特效就在这一刻放出来）
	get_tree().paused = false
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju != null:
		var cai := ju.material as ShaderMaterial
		cai.set_shader_parameter(&"ripple_strength", 0.0)
		_man_fang_hui_qi_dian = float(cai.get_shader_parameter(&"desat_amount"))
	else:
		_man_fang_hui_qi_dian = 0.0
	_man_fang_shi_chang = maxf(neng.yan_chu_shi_chang, 0.05)  # 资源没填/填错也不至于一帧跳完
	_man_fang_yi_yong = 0.0
	_man_fang_shang_bi = 0  # 墙钟锚待起算：解冻首帧开始记
	_man_fang_zhong = true
	_she_man_fang_jin_du(0.0)
	_da_zhao_da_ji(neng)


func _da_zhao_yan_chu_qi_dong(neng: NengLi) -> void:
	# 批次 2 三拍演出：施法点 = 玩家位置。总时长按「定格 1.5s ÷ 0.6（蓄力段占比）」反推，
	# 冲击拍（phase 0.58~0.62）正好压在解冻那一刻；余韵拍节点自己乘 time_scale 跟坡道。
	# 镜头时间线一行不动（ce_miao_zhun 钉死区），vfx_impact 的让位逻辑也不碰。
	if _da_zhao_yan_chu_jie_dian != null and is_instance_valid(_da_zhao_yan_chu_jie_dian):
		_da_zhao_yan_chu_jie_dian.queue_free()  # 上一发余韵没演完又放大招：旧的当场散
	_da_zhao_yan_chu_jie_dian = null
	if neng == null or not is_instance_valid(yu):
		return
	var pei: Dictionary = VfxYanChu.DA_ZHAO_YAN_CHU_BIAO.get(neng.bian_hao, {})
	var shi_chang := (ZHUAN_SHU_JING_TOU_HUA_DONG + ZHUAN_SHU_LUO_DING_TING_DUN) / 0.6
	_da_zhao_yan_chu_jie_dian = VfxYanChu.qi_dong(self, yu.global_position,
			pei.get("se_ban", VfxYanChu.se_ban_shui()), pei.get("yang_shi", {}), shi_chang)


func _da_zhao_da_ji(neng: NengLi) -> void:
	# 大招解冻这一刻交给打击感中枢（2026-11-28）：1 帧反色闪 + 沿朝向的阻尼微震 + 4 帧顿帧兜底
	# （慢放起点本就是 0.02，这里的顿帧与它同值，不会把慢放顶掉）
	if neng == null or not is_instance_valid(yu):
		return
	VfxImpact.da_ji(self, 2, Vector2.RIGHT.rotated(yu.dang_qian_jiao), &"ji_neng")  # 批次 3：闪白按「技能」归类


func _she_man_fang_jin_du(jin_du: float) -> void:
	# 慢放进度 0→1：时间流速和时停灰按同一个进度走（灰屏跟着时间同步退）
	Engine.time_scale = lerpf(MAN_FANG_ZUI_DI_LIU_SU, 1.0, jin_du)
	if is_instance_valid(yu):
		yu.xu_ying_an_jin_du_tui(jin_du)  # 替身镇场：大招替身跟时停灰用同一个进度退场（2026-11-28）
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju == null:
		return
	var cai := ju.material as ShaderMaterial
	cai.set_shader_parameter(&"desat_amount", _man_fang_hui_qi_dian * (1.0 - jin_du))
	ju.visible = jin_du < 1.0


func _man_fang_jie_dong() -> void:
	# 慢放爬完：时间完全正常、灰屏退净 → 镜头在外面再停 0.5 秒 → 0.6 秒滑回基准
	_man_fang_jie_su()
	var ji := Vector2.ONE / _shi_jiao_bei()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = create_tween()
	_yan_chu_jing_tou_tui.tween_interval(ZHUAN_SHU_HUI_FU_HOU_TING_LIU)
	_yan_chu_jing_tou_tui.tween_property(camera, "zoom", ji, ZHUAN_SHU_JING_TOU_HUI_HUA) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _man_fang_jie_su() -> void:
	# 当场结清慢放：时间流速归 1、灰屏归零（新大招 / 进瞄准 / 离开场景时调，绝不能把慢放漏给后面的画面）
	if not _man_fang_zhong:
		return
	_man_fang_zhong = false
	_man_fang_shang_bi = 0
	Engine.time_scale = 1.0
	if is_instance_valid(yu):
		yu.san_xu_ying_zhen_chang()  # 替身镇场：慢放被打断，替身当场散，不漏给后面的画面（2026-11-28）
	if _shi_ting_hui_tui != null and _shi_ting_hui_tui.is_valid():
		_shi_ting_hui_tui.kill()
	var ju := TeXiaoKu.shi_ting_hui_ju()
	if ju != null:
		ju.material.set_shader_parameter(&"desat_amount", 0.0)
		ju.hide()


func _exit_tree() -> void:
	# 慢放恢复到一半被切场景/回主菜单：时间流速必须带走，不然下个场景整个是慢的
	if _man_fang_zhong:
		_man_fang_zhong = false
		Engine.time_scale = 1.0


func _zhuan_shu_jie_dong(neng: NengLi = null) -> void:
	# 镜头就位：恢复时间流，技能特效继续演；镜头在外面停 1.2 秒后 0.45 秒滑回基准
	get_tree().paused = false
	_tui_shi_ting_hui()
	var ji := Vector2.ONE / _shi_jiao_bei()
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = create_tween()
	_da_zhao_da_ji(neng)  # 脱手大招解冻：同样交给打击感中枢（2026-11-28）
	_yan_chu_jing_tou_tui.tween_interval(1.2)
	_yan_chu_jing_tou_tui.tween_property(camera, "zoom", ji, 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


# ---- 脱手选位瞄准（批次 E1，2026-11-27）----
var _miao_zhun_qi: MiaoZhunZhiShiQi = null  # 落点指示器（懒建一个挂在 Main 下；不进瞄准就藏着）
const MIAO_ZHUN_JING_TOU_HUAN := 0.3  # 进/出瞄准时镜头滑动时长（秒）
const MIAO_ZHUN_BIAN_JU := 1.15  # 瞄准取景：射程圈外再留 15% 边距


func _on_yu_miao_zhun_gai_bian(neng: NengLi, kai: bool) -> void:
	# 瞄准开始：世界真时停（不封顶，停到玩家松手或取消为止）+ 时停灰 + 镜头拉到看得见整个射程圈 + 指示器。
	# 瞄准结束（松手释放或再按取消）：藏指示器、解冻、灰屏退场、镜头滑回。
	# 松手释放那一下紧接着还会进专属技时停——它在同一次调用里重新接管暂停/灰屏/镜头，中间不出帧，不会闪
	if kai:
		_man_fang_jie_su()  # 大招慢放恢复到一半又进瞄准：先把时间流速结清，瞄准时停才接得上
		get_tree().paused = true
		_kai_shi_ting_hui()
		_jing_tou_hua_dong(Vector2.ONE / _shi_jiao_bei() * miao_zhun_jing_tou_bei(neng), MIAO_ZHUN_JING_TOU_HUAN)
		if _miao_zhun_qi == null:
			_miao_zhun_qi = MiaoZhunZhiShiQi.new()
			add_child(_miao_zhun_qi)
		_miao_zhun_qi.kai(self, yu, neng)
	else:
		if _miao_zhun_qi != null:
			_miao_zhun_qi.guan()
		get_tree().paused = false
		_tui_shi_ting_hui()
		_jing_tou_hua_dong(Vector2.ONE / _shi_jiao_bei(), MIAO_ZHUN_JING_TOU_HUAN)
	# 技能面板暂停中必须醒着，按钮文案才刷新、「再按技能键取消」才点得动（测试夹具里可能没有这个节点）
	var ji_neng_mian_ban := get_node_or_null(^"NengLiUI")
	if ji_neng_mian_ban != null and ji_neng_mian_ban.has_method(&"she_miao_zhong_mian_ban"):
		ji_neng_mian_ban.she_miao_zhong_mian_ban(kai)


func miao_zhun_jing_tou_bei(neng: NengLi, shi_kou: Vector2 = Vector2.ZERO) -> float:
	# 瞄准镜头倍率（纯函数）：画面短边要装下整个射程圈（半径 = 射程 + 指示器圈半径），再留边距；
	# 只拉远不拉近。zoom 越小看得越多
	var chuang := shi_kou
	if chuang.x <= 0.0 or chuang.y <= 0.0:
		chuang = camera.get_viewport().get_visible_rect().size
	var dang := maxi(ZhangBen.dang_qian_zhu_dong_dang(neng.bian_hao), 1)
	var zhi_jing := (yu.miao_zhun_she_cheng(neng, dang) + yu.miao_zhun_ban_jing(neng, dang)) * 2.0
	return minf(1.0 / _shi_jiao_bei(), minf(chuang.x, chuang.y) / maxf(zhi_jing * MIAO_ZHUN_BIAN_JU, 1.0))


func _jing_tou_hua_dong(mu_biao: Vector2, shi_chang: float) -> void:
	# 把镜头滑到指定倍率（树暂停时也要走）；接管同一个「演出镜头」补间
	if _yan_chu_jing_tou_tui != null and _yan_chu_jing_tou_tui.is_valid():
		_yan_chu_jing_tou_tui.kill()
	_yan_chu_jing_tou_tui = create_tween()
	_yan_chu_jing_tou_tui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_yan_chu_jing_tou_tui.tween_property(camera, "zoom", mu_biao, shi_chang) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func qu_yu_ming(weizhi: Vector2) -> String:
	# 区域名（无限世界，2026-11-29）：祖海九宫报原房名；外海按环数分层 + 八方向
	var ge_x := int(floor(weizhi.x / DI_TU_MEI_GE.x))
	var ge_y := int(floor(weizhi.y / DI_TU_MEI_GE.y))
	if ge_x >= 0 and ge_x <= 2 and ge_y >= 0 and ge_y <= 2:
		return DI_TU_MING[ge_y * 3 + ge_x]
	return "%s · %s" % [wai_hai_ceng_ming(weizhi), _ba_fang_wei(ge_x - 1, ge_y - 1)]


func wai_hai_ceng_ming(weizhi: Vector2) -> String:
	# 外海层名：环 1 远海 / 环 2 荒海 / 环 3 渊海 / 环 4+ 无尽深渊
	var ring := wai_hai_huan_shu(weizhi)
	return WAI_HAI_MING[mini(maxi(ring, 1), WAI_HAI_MING.size()) - 1]


func wai_hai_huan_shu(weizhi: Vector2) -> int:
	# 世界坐标 → 距祖海核心的环数（与 YuQun.kuai_ring 同口径）
	return YuQun.kuai_ring(YuQun.kuai_hao(weizhi))


func _ba_fang_wei(dx: int, dy: int) -> String:
	# 八方向名（y 向下为南）；轴向占优给四正向，否则给斜向
	if absi(dx) >= 2 * absi(dy):
		return "东" if dx > 0 else "西"
	if absi(dy) >= 2 * absi(dx):
		return "南" if dy > 0 else "北"
	var zhong := ("东" if dx > 0 else "西") + ("南" if dy > 0 else "北")
	return zhong


static func kuai_hao(wei: Vector2) -> Vector2i:
	# 世界坐标 → 块号（与 YuQun 同口径）
	return Vector2i(int(floor(wei.x / DI_TU_MEI_GE.x)), int(floor(wei.y / DI_TU_MEI_GE.y)))


static func _zai_zu_hai(kuai: Vector2i) -> bool:
	# 是否祖海核心九宫
	return kuai.x >= 0 and kuai.x <= 2 and kuai.y >= 0 and kuai.y <= 2


func fang_jian_qu(pian: int) -> Rect2:
	# 九宫格第 pian 格的矩形：行优先，越界夹到 0..8
	var p := clampi(pian, 0, 8)
	var ge_x := p % 3
	var ge_y := int(floor(float(p) / 3.0))
	return Rect2(Vector2(ge_x * DI_TU_MEI_GE.x, ge_y * DI_TU_MEI_GE.y), DI_TU_MEI_GE)


func qu_yu_pian(shijie_wei: Vector2) -> int:
	# 世界坐标落在哪一格：与 DiTuPinJieYanChu.wan_jia_pian 同规则（格边界归右下格）
	var ge_x := clampi(int(floor(shijie_wei.x / DI_TU_MEI_GE.x)), 0, 2)
	var ge_y := clampi(int(floor(shijie_wei.y / DI_TU_MEI_GE.y)), 0, 2)
	return ge_y * 3 + ge_x


func _jie_chu_limit() -> void:
	# 无限世界（2026-11-29）：探索解除全部相机 limit——四向外海随便游
	camera.limit_left = -10000000
	camera.limit_top = -10000000
	camera.limit_right = 10000000
	camera.limit_bottom = 10000000


func _suo_zhan_qu() -> void:
	# 人类战战区 limit：玩家在祖海内用全图；在外海时以玩家为中心虚拟一块同尺寸战区
	var qu := _zhan_qu()
	camera.limit_left = int(qu.position.x)
	camera.limit_top = int(qu.position.y)
	camera.limit_right = int(qu.end.x)
	camera.limit_bottom = int(qu.end.y)


func _zhan_qu() -> Rect2:
	# 战区矩形（纯读）：外海开战时战区跟着玩家走，演出/取景同源，不会露灰区
	if yu == null or not is_inside_tree():
		return QUAN_TU_LIMIT
	var wei := yu.global_position
	if wei.x >= 0.0 and wei.x <= DI_TU_CHI_CUN.x and wei.y >= 0.0 and wei.y <= DI_TU_CHI_CUN.y:
		return QUAN_TU_LIMIT
	return Rect2(wei - DI_TU_CHI_CUN * 0.5, DI_TU_CHI_CUN)


func _suo_quan_tu() -> void:
	# 九图演出专用：舞台是祖海拼图，limit 恒用全图；不要在这里改 zoom/offset
	camera.limit_left = int(QUAN_TU_LIMIT.position.x)
	camera.limit_top = int(QUAN_TU_LIMIT.position.y)
	camera.limit_right = int(QUAN_TU_LIMIT.end.x)
	camera.limit_bottom = int(QUAN_TU_LIMIT.end.y)


func ren_lei_qu_zhuang(wan_jia_wei: Vector2, chuan_wei: Vector2, wan_jia_ti_chang: float,
		chuan_ban_jing: float, shi_kou_chi_cun: Vector2,
		di_tu_qu: Rect2 = QUAN_TU_LIMIT) -> Dictionary:
	# 人类战取景纯函数：只算中心与 zoom，不读写节点状态（无头测试可直接调用）。
	# Camera2D.zoom 是放大倍数：越小看得越多；可见世界矩形 = 视口尺寸 ÷ zoom。
	# 旧版固定 offset + 固定 zoom 会绕过 limit：中心必须按“可见矩形”夹在地图内。
	var zhong_xin := (wan_jia_wei + chuan_wei) * 0.5  # 期望中心：玩家与船的中点
	# 横向需求：玩家体长 ×1.15、船体直径 +160 边距、双方水平错位 + 半个玩家体长
	var xu_qiu_kuan := maxf(maxf(wan_jia_ti_chang * 1.15, chuan_ban_jing * 2.0 + 160.0),
			absf(chuan_wei.x - wan_jia_wei.x) + wan_jia_ti_chang * 0.5)
	# 纵向需求：双方纵向距离 + 玩家体长 ×0.6 + 船体直径 + 240 上下边距
	var xu_qiu_gao := absf(chuan_wei.y - wan_jia_wei.y) + wan_jia_ti_chang * 0.6 \
			+ chuan_ban_jing * 2.0 + 240.0
	# 视口装下需求所需 zoom；0.85 是取景上限（数字更大等于看得更少，船战不需要）
	var shi_pei_zoom := minf(minf(shi_kou_chi_cun.x / xu_qiu_kuan, shi_kou_chi_cun.y / xu_qiu_gao),
			REN_LEI_QUAN_TU_ZOOM)
	# zoom 下限：可见矩形不能超过地图，否则中心怎么夹都会露灰区；+0.01 留 1% 余量
	var xia_zoom := maxf(shi_kou_chi_cun.x / di_tu_qu.size.x,
			shi_kou_chi_cun.y / di_tu_qu.size.y) + 0.01
	# 最低 0.36 是观感下限（再远鱼会太小）；超大视口下 xia_zoom 更高，优先保证不露灰区
	var zoom := clampf(shi_pei_zoom, maxf(0.36, xia_zoom), REN_LEI_QUAN_TU_ZOOM)
	# 用最终 zoom 反推可见矩形半宽/半高，把中心夹进地图：整块可见矩形都落在 QUAN_TU_LIMIT 内
	var ban_kuan := shi_kou_chi_cun.x / (2.0 * zoom)
	var ban_gao := shi_kou_chi_cun.y / (2.0 * zoom)
	zhong_xin.x = clampf(zhong_xin.x, di_tu_qu.position.x + ban_kuan, di_tu_qu.end.x - ban_kuan)
	zhong_xin.y = clampf(zhong_xin.y, di_tu_qu.position.y + ban_gao, di_tu_qu.end.y - ban_gao)
	return {"zhong_xin": zhong_xin, "zoom": zoom}


func _ying_yong_ren_lei_qu_zhuang() -> void:
	# 运行时胶水：读玩家/船/视口，调用纯函数并落到 Camera2D；船未生成时先以玩家为中心
	var wan_jia_wei := yu.global_position
	var chuan_wei := wan_jia_wei
	var chuan_ban_jing := 0.0
	if is_instance_valid(ji_qi_chuan):
		chuan_wei = ji_qi_chuan.global_position
		chuan_ban_jing = ji_qi_chuan.chuan_ti_ban_jing()
	var wan_jia_ti_chang := 160.0  # 读不到/异常时回退：保证取景不会因 0 体长缩成一团
	if is_instance_valid(yu):
		var ce_ti_chang := yu.ti_chang()
		if ce_ti_chang > 0.0:
			wan_jia_ti_chang = ce_ti_chang
	var shi_kou := get_viewport_rect().size
	if shi_kou.x <= 0.0 or shi_kou.y <= 0.0:
		shi_kou = Vector2(1280.0, 720.0)  # 无头/尚未布局时的兜底视口
	var qu_zhuang := ren_lei_qu_zhuang(wan_jia_wei, chuan_wei, wan_jia_ti_chang,
			chuan_ban_jing, shi_kou, _zhan_qu())
	var zhong_xin: Vector2 = qu_zhuang["zhong_xin"]
	var zoom: float = qu_zhuang["zoom"]
	camera.global_position = zhong_xin
	camera.zoom = Vector2.ONE * zoom


const WU_XIAN_DI_SE := Color(0.016, 0.039, 0.078)  # 外海深海底色（取海图边缘深蓝水的近似值）
const WU_XIAN_AN_SE := Color(0.0, 0.008, 0.02)  # 远海渐暗色（压向蓝黑，鱼影仍可辨认）
const WU_XIAN_AN_ZUI_DA := 0.5  # 最远处压暗上限：留可读性（技能特效 z>3 在暗层之上，越黑越亮）
const WU_XIAN_AN_NEI_BAN_JING := 2600.0  # 祖海亮圈半径（覆盖九宫大部分，边缘开始入戏）
const WU_XIAN_AN_WAI_BAN_JING := 6400.0  # 全暗半径：约祖海外 2~3 块彻底入夜
const WU_XIAN_DI_PAN_BAN_JING := 100000.0  # 底色/暗层铺展半径：远超实际可游范围，杜绝露底
const DA_ZHAO_SHI_YE_BEI := 1.2  # 批次 3（2026-11-30）：大招/专属技镜头取景倍数——技能圆直径 ×1.2（原 2 倍太远）
const WAI_HAI_ZHUANG_SHI_SHU := 200  # 批次 3：外海装饰元素数量（岩石/沙斑/海草）
const WAI_HAI_ZHUANG_SHI_BAN_JING := 12000.0  # 批次 3：外海装饰铺展半径（像素）


func _da_jian_wu_xian_hai_yang() -> void:
	# 无限世界视觉（2026-11-29）：三层叠出海的纵深——
	# 1) 深海底色（z=-20）：铺满 ±10 万 px 的纯色，海图（z=-10）浮在它上面；
	# 2) 远海渐暗（z=3）：以祖海中心为圆心，2600px 内全亮 → 6400px 压到最暗，
	#    之外恒暗——越游越黑，鱼在 z=0 被压暗而技能特效（z>3）在暗中发光。
	var bai_tu := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	bai_tu.set_pixel(0, 0, Color.WHITE)
	var di_pan := Sprite2D.new()
	di_pan.name = "ShenHaiDiPan"
	di_pan.texture = ImageTexture.create_from_image(bai_tu)
	di_pan.modulate = WU_XIAN_DI_SE
	di_pan.centered = false
	di_pan.position = DI_TU_CHI_CUN * 0.5 - Vector2.ONE * WU_XIAN_DI_PAN_BAN_JING
	di_pan.scale = Vector2.ONE * (WU_XIAN_DI_PAN_BAN_JING * 2.0)
	di_pan.z_index = -20
	add_child(di_pan)
	_shen_hai_di_pan = di_pan
	# 渐暗层：着色器按「点到祖海中心的距离」算透明度，一层搞定内亮外暗
	var an_ceng := Sprite2D.new()
	an_ceng.name = "YuanHaiAnCeng"
	an_ceng.texture = ImageTexture.create_from_image(bai_tu)
	an_ceng.centered = false
	an_ceng.position = DI_TU_CHI_CUN * 0.5 - Vector2.ONE * WU_XIAN_DI_PAN_BAN_JING
	an_ceng.scale = Vector2.ONE * (WU_XIAN_DI_PAN_BAN_JING * 2.0)
	an_ceng.z_index = 3
	var cai_zhi := ShaderMaterial.new()
	cai_zhi.shader = preload("res://shaders/yuan_hai_an_ceng.gdshader")
	cai_zhi.set_shader_parameter("zhong_xin", DI_TU_CHI_CUN * 0.5)
	cai_zhi.set_shader_parameter("bian_jing", WU_XIAN_DI_PAN_BAN_JING * 2.0)
	cai_zhi.set_shader_parameter("nei_ban_jing", WU_XIAN_AN_NEI_BAN_JING)
	cai_zhi.set_shader_parameter("wai_ban_jing", WU_XIAN_AN_WAI_BAN_JING)
	cai_zhi.set_shader_parameter("an_se", Vector3(WU_XIAN_AN_SE.r, WU_XIAN_AN_SE.g, WU_XIAN_AN_SE.b))
	cai_zhi.set_shader_parameter("zui_da", WU_XIAN_AN_ZUI_DA)
	an_ceng.material = cai_zhi
	add_child(an_ceng)
	_yuan_hai_an_ceng = an_ceng
	# 批次 3（2026-11-30）：外海装饰层（z=-15）——九宫外撒确定性排布的岩石/沙斑/海草，
	# 用户反馈「外面的无限世界是没有背景的」：纯色底盘太空，加点读得出轮廓的海底静物
	var wai_hai := VfxWaiHai.new()
	wai_hai.name = "WaiHaiZhuangShi"
	wai_hai.jiu_gong = Rect2(Vector2.ZERO, DI_TU_CHI_CUN)
	wai_hai.zui_da_ban_jing = WAI_HAI_ZHUANG_SHI_BAN_JING
	add_child(wai_hai)


func _zai_ren_lei_zhan() -> bool:
	# 船已生成且未沉：人类战相机特例；结算前 1.2 秒船已沉，会回到普通取景
	return is_instance_valid(ji_qi_chuan) and not ji_qi_chuan.si_le


func xu_yao_huan_fang_wu_di(dang_qian_wu_di: bool, sheng_yu: float) -> bool:
	# 换房免伤不截短更长保护：无敌剩余 ≥0.9 秒就原样保留，否则（含无无敌）重开 0.9 秒
	# （换房黑场已随无限世界上线退役，此纯函数保留给门禁回归）
	return not dang_qian_wu_di or sheng_yu < HUAN_FANG_WU_DI_SHI_JIAN
