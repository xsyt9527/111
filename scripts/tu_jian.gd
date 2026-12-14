extends CanvasLayer
# 图鉴（主界面入口）：抓鱼船 / 鱼 / 进化 / 主动技能 / 被动 五分类，只读展示
# 数据源：船与鱼走 .tres/动画资源；主动被动走 NengLiKu；进化走 JinHuaKu（显式注册表，导出后也能读）

const CHUAN_ZHAO_DONG_HUA := preload("res://data/donghua/chuan_zhao_4zhen.tres")
const CHUAN_DONG_HUA := preload("res://data/donghua/ji_qi_chuan_4zhen.tres")
const ZHU_CHANG_JIAO_BEN := preload("res://scripts/main.gd")  # 批次 41：读 DI_TU_MING 常量——鱼卡面标注所属海区

const TIAN_JIN_HUA_RIG := true  # 图鉴进化卡：true=骨骼动画预览，false=退回静态贴图（低配机可关）

const CHUAN_KA: Array[Dictionary] = [
	{"ming": "深水炸弹", "tu": "shen_zha_dan", "miao": "0.5 秒预警后在目标位置爆炸，半径 240。对鲸鲨伤害 ×0.8，是船开局优先打鲸鲨的手段。"},
	{"ming": "船锚横扫", "tu": "chuan_mao", "miao": "朝目标方向横扫 150°：内径 100、外径 480。命中吃 0.7 伤害并被击退 440 像素。"},
	{"ming": "探照灯扫描", "tu": "tan_zhao", "miao": "1120 长、±18° 的光锥，无伤害；被照到移速降到 55%，离开后仍残留 0.4 秒。"},
	{"ming": "鱼叉齐射", "tu": "yu_cha", "miao": "三发鱼叉间隔 0.1 秒，射程 1300，会预判 0.15 秒后的位置；单发命中 0.6 伤害。"},
]

# 船四招图鉴卡图（2026-11-26 boss_skill_cards_1024 交付；旧 16 帧合图取帧已退役）
const CHUAN_KA_TU := {
	"shen_zha_dan": preload("res://assets/sucai/chuan_ka/shen_zha_dan.png"),
	"chuan_mao": preload("res://assets/sucai/chuan_ka/chuan_mao.png"),
	"tan_zhao": preload("res://assets/sucai/chuan_ka/tan_zhao.png"),
	"yu_cha": preload("res://assets/sucai/chuan_ka/yu_cha.png"),
}

# 船四招 → v2 特效键（渔网/机械臂招式已删除，图鉴卡同步移除，不挂预览按钮）
const CHUAN_YU_LAN := {
	"深水炸弹": &"chuan_zha_dan",
	"船锚横扫": &"chuan_chuan_mao",
	"探照灯扫描": &"chuan_tan_zhao",
	"鱼叉齐射": &"chuan_yu_cha",
}

# 被动有可见触发点的 → 预览用特效键；没有表现层的被动不挂按钮
# TASK-032：有专属特效的被动一律指向自己的 bd_ 键；仍借键的只留确实无专属资源的
const BEI_DONG_YU_LAN := {
	&"ying_lin_fan_ji": &"bd_ying_lin_fan_ji",
	&"ning_jiao_tan_fu": &"bd_ning_jiao_tan_fu",
	&"ji_yin_she_lu": &"bd_ji_yin_she_lu",
	&"xie_ya_ji_dong": &"bd_xie_ya_ji_dong",
	&"duo_tou_rong_cuo": &"bd_duo_tou_rong_cuo",
	&"ming_lei_lin": &"bd_ming_lei_lin",
	&"jin_shu_chi_li": &"bd_jin_shu_chi_li",
	&"ye_cha_fan": &"bd_ye_cha_fan",
	&"hua_xiang_yi": &"bd_hua_xiang_yi",
	&"you_ling_chuan_hai": &"bd_you_ling_chuan_hai",
	&"wang_ling_gu_qu": &"bd_wang_ling_gu_qu",
	&"lie_kong_bu": &"bd_lie_kong_bu",
	&"po_jia_long_lin": &"bd_po_jia_long_lin",
	&"gong_sheng_hai_kui": &"bd_gong_sheng_hai_kui",
	&"jin_shen_ji_ma": &"bd_jin_shen_ji_ma",
	&"she_fa_pen_du": &"bd_she_fa_pen_du",
	&"shun_feng_yi": &"bd_shun_feng_yi",
	&"gu_zhi_zhong_jia": &"bd_gu_zhi_zhong_jia",
	&"lei_yan_suo_ding": &"lei_yan",
	&"you_ming_ti": &"bd_you_ming_ti",
	&"xing_zuo_yu_hui": &"bd_xing_zuo_yu_hui",
	&"bao_lie_ti_zhi": &"bd_bao_lie_ti_zhi",
	&"xian_shan_zhi_bei": &"bd_xian_shan_zhi_bei",
	&"shen_yuan_zhuang_jia": &"bd_shen_yuan_zhuang_jia",
	&"xing_yu_ling_yu": &"bd_xing_yu_ling_yu",
	&"ju_qun": &"bd_ju_qun",
	&"xing_chuan_bo_san": &"bd_xing_chuan_bo_san",
	&"ji_guang_gui_ji": &"ji_guang",
	&"dian_gan_shou_qi": &"dian_gan_shou_qi",
	&"du_ji_hu_ti": &"bd_du_ji_hu_ti",
	&"du_xian": &"bd_du_xian",
	&"xiu_lin": &"xiu_lin",
	&"bao_shi_lian_suo": &"bao_shi_lian_suo",
	&"jue_jing_fan_yao": &"bd_jue_jing_fan_yao",
	&"si_lie_chi": &"si_lie_chi",
	# 被动补全批（all_119）：通用被动专属 bd_ 键（xin_ku_id 的 bd_ 兜底解析）
	&"bei_ci_zhi_jue": &"bd_bei_ci_zhi_jue",
	&"fu_rou_you_er": &"bd_fu_rou_you_er",
	&"lie_shou_zhi_jue": &"bd_lie_shou_zhi_jue",
	&"ruan_lin": &"bd_ruan_lin",
	&"shi_fu_zhe": &"bd_shi_fu_zhe",
	&"da_wei_wang": &"bd_da_wei_wang",
	&"ling_min_wei_qi": &"bd_ling_min_wei_qi",
}
# TASK-032 新程序特效库映射表与基准宽统一收在 TeXiaoKu（战斗与图鉴共用一份，xin_ku_id 查询）

const YU_KA: Array[Dictionary] = [
	{"ming": "凹凸蜗牛鱼", "id": &"ao_tu_wo_niu_yu", "path": "res://data/xingtai/ao_tu_wo_niu_yu.tres"},
	{"ming": "钻光鱼", "id": &"lan_yu", "path": "res://data/yuzhong/lan_yu.tres"},
	{"ming": "电鳗", "id": &"lv_yu", "path": "res://data/yuzhong/lv_yu.tres"},
	{"ming": "狮子鱼（蓑鲉）", "id": &"cheng_yu", "path": "res://data/yuzhong/cheng_yu.tres"},
	{"ming": "大眼金枪鱼", "id": &"zong_yu", "path": "res://data/yuzhong/zong_yu.tres"},
	{"ming": "旗鱼", "id": &"qi_yu", "path": "res://data/yuzhong/qi_yu.tres"},
	{"ming": "剑鱼", "id": &"jian_yu", "path": "res://data/yuzhong/jian_yu.tres"},
	{"ming": "灯笼鱼", "id": &"ye_deng_long_yu", "path": "res://data/yuzhong/ye_deng_long_yu.tres"},
	{"ming": "鲸鲨", "id": &"fen_yu", "path": "res://data/yuzhong/fen_yu.tres"},
	# 批次 37：中档自然 boss 登场——大王乌贼（Lv.15 起遭遇；批次 57 已换专属立绘）
	{"ming": "大王乌贼", "id": &"da_wang_wu_zei", "path": "res://data/yuzhong/da_wang_wu_zei.tres"},
	# 批次 47：深渊利维坦——巡猎型顶配 boss（Lv.25 起遭遇；视觉暂借旗鱼贴图，美术后续批）
	{"ming": "深渊利维坦", "id": &"shen_yuan_li_wei_tan", "path": "res://data/yuzhong/shen_yuan_li_wei_tan.tres"},
	# ---- 批次 41：祖海区域专属鱼（批次 76 裁幽光晶蝶鱼、批次 78 再裁锚链剃刀鱼/微光群游鱼/
	# 钟楼灯诱鱼/荧光洞鲶/森林荧光鲹/宝库守卫鱼六条轻作用鱼后剩 5 种，qu = 所属海区 pian，卡面带「区域」标注）----
	{"ming": "珊瑚毒刺鲉", "id": &"shan_hu_du_wei_yu", "path": "res://data/yuzhong/shan_hu_du_wei_yu.tres", "qu": 1,
		"miao": "珊瑚丛里的紫红毒刺：吞它扎一口（少量反伤），但分值丰厚。"},
	{"ming": "热泉喷口鱼", "id": &"re_quan_pen_kou_yu", "path": "res://data/yuzhong/re_quan_pen_kou_yu.tres", "qu": 4,
		"miao": "核心海山热泉口的赤鳞居民：泡在喷口边就浑身是劲（游速大增）。"},
	{"ming": "核心巡游鱼", "id": &"he_xin_xun_you_yu", "path": "res://data/yuzhong/he_xin_xun_you_yu.tres", "qu": 4,
		"miao": "核心大殿的中坚巡游者：钢蓝身影绕着海山巡礼，不好惹但值得吃。"},
	{"ming": "晶刺毒鲉", "id": &"jing_ci_du_wei_yu", "path": "res://data/yuzhong/jing_ci_du_wei_yu.tres", "qu": 7,
		"miao": "幽光晶洞深谷的紫晶毒刺：晶刺带毒，吞下受反伤，分值不低。"},
	{"ming": "盲眼祭鱼", "id": &"mang_yan_ji_yu", "path": "res://data/yuzhong/mang_yan_ji_yu.tres", "qu": 8,
		"miao": "远古祭坛地宫的灰白祭品：没有眼睛，靠超大感知半径与高速索敌。"},
]

# 批次69（玩家实测反馈「一些东西我都不知道是什么」）：深海异物页——场上可见的非鱼实体
# 统一登记进图鉴：宝箱 / 机械船 / 珍珠矿 / 热泉岩 / 精英巢。文案对齐各自脚本注释，
# 贴图全部复用现有美术资源（禁占位图）；非鱼种不进 TU_JIAN_SHOU_LU_ZHEN_ZHU 档位表。
const YI_WU_KA: Array[Dictionary] = [
	{"ming": "沉船宝箱", "tu": "bao_xiang", "lai": "随机事件",
		"miao": "随机事件漂来的沉船遗物：咬 3 口开箱，随机掉大量经验（≈2 级）/ 回满血 / 免费 3 选 1，开箱必掉珍珠；超时没咬开就沉走。"},
	{"ming": "机械船", "tu": "chuan", "lai": "敌对船",
		"miao": "人类战机器船：深水炸弹 / 船锚横扫 / 探照灯扫描 / 鱼叉齐射四招轮放，被咬疼了还会召唤猎手深潜者围攻。三次遭遇按沉船数换型升级，无尽模式按层出船。"},
	{"ming": "珍珠矿", "tu": "zhen_zhu_kuang", "lai": "矿点",
		"miao": "每片海区随机分布的可开采矿点：咬两下（或撞一下）破裂，掉 3~8 颗珍珠，采空后约 45 秒在原位重生。"},
	{"ming": "热泉喷口", "tu": "re_quan_yan", "lai": "地貌",
		"miao": "热泉鱼群的「老家」：热泉鱼贴着它转圈巡逻，你一靠近就被吼退并给周围热泉鱼提速——想吃它们，先把岩边的守卫引开。"},
	{"ming": "区域精英巢", "tu": "jing_ying_chao", "lai": "巢穴",
		"miao": "有精英鱼驻守的海区各一处固定巢穴，常驻一只强化精英鱼（不可整吞、残血败退）。击杀必掉 8~15 珍珠并点亮图鉴精英标记，巢穴 90 秒冷却后重置。"},
]
const YI_WU_KA_TU := {
	"bao_xiang": preload("res://assets/sucai/chang_jing/bao_xiang.png"),
	"zhen_zhu_kuang": preload("res://assets/sucai/chang_jing/zhen_zhu_kuang.png"),
	"re_quan_yan": preload("res://assets/sucai/chang_jing/re_quan_yan.png"),
	"jing_ying_chao": preload("res://assets/sucai/chang_jing/jing_ying_chao.png"),
}

@onready var fan_hui: Button = $FanHui
@onready var wang_ge: GridContainer = $GunDong/WangGe
@onready var an_niu: Array[Button] = [$FenLei/Chuan, $FenLei/Yu, $FenLei/JinHua, $FenLei/ZhuDong, $FenLei/BeiDong, $FenLei/YiWu]
@onready var xiang_qing_zhe: Control = $XiangQingZhe
@onready var xq_biao_ti: Label = $XiangQingZhe/MianBan/Lie/BiaoTi
@onready var xq_fu_biao_ti: Label = $XiangQingZhe/MianBan/Lie/FuBiaoTi
@onready var xq_zheng_wen: Label = $XiangQingZhe/MianBan/Lie/ZhengWen
@onready var xq_guan_bi: Button = $XiangQingZhe/MianBan/Lie/GuanBi

var _dang_qian := &"chuan"
var _dian_liang: Dictionary = {}  # 已点亮的进化 id 集合：进图鉴时读一次，不逐卡查存档

# —— 特效预览（TASK-031）：图鉴内直接播 pixelfx v2，不必进局升级抽卡 ——
var _yu_lan_zhe: Control  # 全屏遮罩（懒建：第一次点预览按钮才建）
var _yu_lan_tai: Node2D  # 舞台：特效全部播在这上面
var _yu_lan_huan: Line2D  # 椭圆参照环：宽度 = 当前目标像素宽
var _yu_lan_biao_ti: Label
var _yu_lan_ti_shi: Label
var _yu_lan_kuan_wen: Label
var _yu_lan_hua: HSlider
var _yu_lan_key: StringName = &""
var _yu_lan_kuan := 320.0  # 目标像素宽：拖动滑杆 80~560 演示体型缩放
var _yu_lan_ci := 0  # 重播令牌：旧定时器发现令牌变了就闭嘴，不叠播


func _ready() -> void:
	get_tree().paused = false
	_dian_liang = _du_dian_liang()  # 先读存档再建卡：灰显/点亮一次算好
	fan_hui.pressed.connect(_on_fan_hui_pressed)
	xiang_qing_zhe.visible = false  # 详情遮罩平时藏着
	xq_guan_bi.pressed.connect(_guan_xiang_qing)
	var biao: Array[StringName] = [&"chuan", &"yu", &"jin_hua", &"zhu_dong", &"bei_dong", &"yi_wu"]
	for i in range(an_niu.size()):
		var id := biao[i]
		an_niu[i].pressed.connect(func() -> void: _qie_huan(id))
	_qie_huan(&"chuan")


func _du_dian_liang() -> Dictionary:
	# 从局外存档读已点亮集合：图鉴是只读页，不写档；测试/独立场景没有 CunDang 时全部按未点亮
	var jie_guo := {}
	var cun_dang := get_node_or_null("/root/CunDang")
	if cun_dang == null:
		return jie_guo
	for id in cun_dang.yi_dian_liang_ming_dan():
		jie_guo[id] = true
	return jie_guo


func _qie_huan(id: StringName) -> void:
	_dang_qian = id
	_guan_xiang_qing()  # 切分类先收详情：别让上一类的形态介绍挂在新列表上
	var biao: Array[StringName] = [&"chuan", &"yu", &"jin_hua", &"zhu_dong", &"bei_dong", &"yi_wu"]
	for i in range(an_niu.size()):
		an_niu[i].button_pressed = biao[i] == id
		an_niu[i].modulate = Color.WHITE if biao[i] == id else Color(0.72, 0.8, 0.9)
	for zi in wang_ge.get_children():
		wang_ge.remove_child(zi)
		zi.queue_free()
	match id:
		&"chuan":
			_tian_chuan()
		&"yu":
			_tian_yu()
		&"jin_hua":
			_tian_jin_hua()
		&"zhu_dong":
			_tian_neng_li(true)
		&"bei_dong":
			_tian_neng_li(false)
		&"yi_wu":
			_tian_yi_wu()


func _tian_yi_wu() -> void:
	# 批次69：深海异物页——场上可见的非鱼实体统一登记（宝箱/机械船/矿点/地貌/巢穴）；
	# 结构对齐鱼页卡面（名称/一句话介绍/副标题），贴图全部现有美术资源，无预览无收录奖励
	wang_ge.columns = 4
	for ka in YI_WU_KA:
		var tu: Texture2D = null
		if ka["tu"] == "chuan":
			tu = CHUAN_DONG_HUA.get_frame_texture(&"dong", 0)  # 机械船 4 帧动画首帧
		else:
			tu = YI_WU_KA_TU[String(ka["tu"])]
		_jia_ka(String(ka["ming"]), "深海异物 · " + String(ka["lai"]), String(ka["miao"]),
				tu, Color(0.98, 0.78, 0.5))


func _tian_chuan() -> void:
	wang_ge.columns = 4
	for ka in CHUAN_KA:
		var tu: Texture2D = null
		if ka["tu"] == "chuan":
			tu = CHUAN_DONG_HUA.get_frame_texture(&"dong", 0)
		elif CHUAN_KA_TU.has(ka["tu"]):
			tu = CHUAN_KA_TU[ka["tu"]]  # 2026-11-26 boss skill cards 专属卡图
		else:
			tu = CHUAN_ZHAO_DONG_HUA.get_frame_texture(StringName(ka["tu"]), 0)
		# 现存四招挂特效预览：点按钮直接播，不必开船进局等 CD
		var yu_lan_key: StringName = StringName(CHUAN_YU_LAN.get(String(ka["ming"]), ""))
		_jia_ka(String(ka["ming"]), "抓鱼船 · 攻击方式", String(ka["miao"]), tu,
				Color(0.55, 0.85, 1.0), {}, false, yu_lan_key)


func _tian_yu() -> void:
	wang_ge.columns = 4
	for ka in YU_KA:
		# NPC 走 YuZhong，玩家蜗牛鱼走 XingTai：bian_hao/ming_zi/tie_tu 同名 duck-type 访问
		var yz: Resource = load(String(ka["path"]))
		var tu: Texture2D = yz.get("tie_tu") if yz != null else null
		# 批次 71：序列帧美术到位——鱼卡面改用游动动画首帧（对齐机械船卡 CHUAN_DONG_HUA 首帧口径），
		# YU_KA 的 path 指向 tres、tres 换动画贴图后图鉴自动跟随；无动画/缺帧（XingTai 老数据）回退 tie_tu
		var ka_dong: SpriteFrames = yz.get("dong_hua") if yz != null else null
		if ka_dong is SpriteFrames and (ka_dong as SpriteFrames).has_animation(&"you") \
				and (ka_dong as SpriteFrames).get_frame_count(&"you") > 0:
			var shou_zhen_71: Texture2D = (ka_dong as SpriteFrames).get_frame_texture(&"you", 0)
			if shou_zhen_71 != null:
				tu = shou_zhen_71
		# 批次 78：微光群游鱼已裁（轻作用区域鱼），成群版卡面特殊位随卡移除；
		# 成群立绘资产保留在 assets 目录防回滚
		# 有进化分支的鱼：直接把三分支名字写在卡上，和「进化」分类互相呼应
		var fen_zhi := _jin_hua_fen_zhi_wen(ka["id"])
		var jian_jie := ""
		if yz != null and yz.get("miao_shu") != null:
			jian_jie = String(yz.get("miao_shu"))  # 玩家形态（XingTai）自带一句话介绍
		# 批次 41：注册表里带 miao 的卡（区域专属鱼）直接用注册表文案
		if jian_jie == "" and ka.has("miao"):
			jian_jie = String(ka["miao"])
		var miao := jian_jie if jian_jie != "" else "介绍待补充"
		if fen_zhi != "":
			if miao != "":
				miao += "\n"
			miao += "进化分支：" + fen_zhi
		# 批次 41：区域专属鱼的副标题带「区域」标注——图鉴里一眼看出它属于哪片海
		var fu_ming := "鱼 · 图鉴"
		var qu := int(ka.get("qu", -1))
		if qu >= 0 and qu < ZHU_CHANG_JIAO_BEN.DI_TU_MING.size():
			fu_ming = "鱼 · 图鉴 · 区域：%s" % ZHU_CHANG_JIAO_BEN.DI_TU_MING[qu]
		# 批次 54：图鉴精英标记——本区精英鱼的卡面带「精英已猎杀 / 精英巢驻守中」；
		# 数据源 CunDang.JING_YING_YU_ZU + yi_sha_jing_ying（跨局持久），测试/独立场景无 CunDang 时静默跳过
		if qu >= 0:
			var cun_dang := get_node_or_null("/root/CunDang")
			if cun_dang != null and StringName(cun_dang.JING_YING_YU_ZU.get(qu, &"")) == ka["id"]:
				fu_ming += " · 精英巢：%s" % ("已猎杀" if cun_dang.yi_sha_jing_ying.has(qu) else "驻守中")
		# 批次 66：图鉴收录奖励角标——「收录可领 +N 珍珠 / 收录奖励已领 +N 珍珠」。
		# 数额按 CunDang.TU_JIAN_SHOU_LU_ZHEN_ZHU 档位；已领口径 = 已发奖（yi_ling_tu_jian_jiang）
		# 或旧档已收录（yi_chi_yu_zhong，不回溯）；测试/独立场景无 CunDang 时按未收录显示
		var tu_cun_66 := get_node_or_null("/root/CunDang")
		var jiang_66: int = int(tu_cun_66.TU_JIAN_SHOU_LU_ZHEN_ZHU.get(ka["id"], 0)) if tu_cun_66 != null else 0
		if jiang_66 > 0:
			var yi_ling_66: bool = tu_cun_66.yi_ling_tu_jian_jiang.has(ka["id"]) \
					or tu_cun_66.yi_chi_yu_zhong.has(ka["id"])
			fu_ming += " · " + (("收录奖励已领 +%d 珍珠" % jiang_66) if yi_ling_66
					else ("收录可领 +%d 珍珠" % jiang_66))
		_jia_ka(String(ka["ming"]), fu_ming, miao, tu, Color(0.6, 0.95, 0.75))


func _tian_jin_hua() -> void:
	# 进化分类：一行 = 一条鱼的 3 条分支（东方 / 西方 / 异化），就是策划案里的分支树
	# 玩家凹凸蜗牛鱼排最前（玩家最关心；注册表按策划案顺序把玩家放最后）
	# 点亮规则（策划案 v0.18 8.6）：局内进化过 → 永久点亮；没点亮 → 灰剪影 + ？？？
	wang_ge.columns = 3
	var fen_zu := JinHuaKu.an_ji_yu()
	var shun_xu: Array = []
	for id in fen_zu:
		if id == &"ao_tu_wo_niu_yu":
			shun_xu.push_front(id)
		else:
			shun_xu.append(id)
	for id in shun_xu:
		for jin_hua in fen_zu[id]:
			var liang: bool = _dian_liang.has(jin_hua.bian_hao)
			if not liang:
				_jia_ka("？？？", "未点亮 · 局内进化后永久点亮",
						"在局内 Lv.6 进化成该形态，图鉴卡会永久点亮。", jin_hua.tie_tu,
						Color(0.45, 0.5, 0.58), _xiang_qing_shu_ju(jin_hua, false), true)
				continue
			var miao: String = jin_hua.miao_shu
			if jin_hua.wan_jia_ke_yong:
				miao += "\n可选进化：选中该鱼种后 Lv.6 三选一 · 全数值 ×1.5"
			_jia_ka(jin_hua.ming_zi, "%s · %s" % [jin_hua.ji_yu_ming, jin_hua.fen_zhi_ming()],
					miao, jin_hua.tie_tu, jin_hua.fen_zhi_se(),
					_xiang_qing_shu_ju(jin_hua, true), false)
			_bu_ka_rig(jin_hua)  # 点亮的进化卡：换上骨骼动画预览（you_yong 循环）


func _bu_ka_rig(jin_hua: JinHua) -> void:
	# 上图鉴卡面动态预览：刚建的卡（wang_ge 最后一个孩子）里塞 rig，静态贴图让位
	if not TIAN_JIN_HUA_RIG:
		return
	var ka := wang_ge.get_child(wang_ge.get_child_count() - 1)
	var kuang := _zhao_tu_kuang(ka)
	if kuang == null:
		return
	var kuan := kuang.custom_minimum_size.x
	if kuan <= 1.0:
		kuan = 248.0
	var biao := YuRigYingLing.jian_ui(jin_hua.bian_hao, kuan)
	if biao == null:
		return  # 没有 rig 的形态：保留静态贴图兜底
	biao.name = "YuRig"
	kuang.texture = null
	kuang.add_child(biao)
	await get_tree().process_frame
	biao.position = kuang.size * 0.5


func _zhao_tu_kuang(node: Node) -> TextureRect:
	# 找卡里的卡图区：_jia_ka 固定结构 PanelContainer>VBox>TextureRect 第一个
	if node is TextureRect:
		return node as TextureRect
	for zi in node.get_children():
		var r := _zhao_tu_kuang(zi)
		if r != null:
			return r
	return null


func _jin_hua_fen_zhi_wen(yu_zhong_id: StringName) -> String:
	# 某鱼种的三条分支名（「鱼」分类卡面用）；没有进化的鱼返回空串
	var zu: Array = JinHuaKu.an_ji_yu().get(yu_zhong_id, [])
	var ming: Array[String] = []
	for jin_hua in zu:
		ming.append(jin_hua.ming_zi)
	return " / ".join(ming)


func _fen_zhi_se(jin_hua: JinHua) -> Color:
	# 分支配色：统一取 JinHua 资源方法（与进化弹窗/演出同一份，不再各写一套）
	return jin_hua.fen_zhi_se()


func _xiang_qing_shu_ju(jin_hua: JinHua, liang: bool) -> Dictionary:
	# 详情面板要显示的全部内容：点卡时直接取这份，不再反查资源
	if jin_hua == null:
		return {}
	if not liang:
		return {
			"biao_ti": "？？？",
			"fu_biao_ti": "尚未点亮的进化形态",
			"zheng_wen": "在局内升到 Lv.6 并选择这条分支完成进化后，这张图鉴会永久点亮。\n\n图鉴进度：%d / %d" % [
					_dian_liang.size(), JinHuaKu.quan_bu().size()],
			"yan_se": Color(0.62, 0.7, 0.8),
		}
	var wen := "基础鱼种：%s\n分支：%s\n\n%s\n\n" % [
			jin_hua.ji_yu_ming, jin_hua.fen_zhi_ming(), jin_hua.miao_shu]
	wen += "专属主动：%s\n" % _neng_li_wen(jin_hua.zhuan_shu_zhu_dong)
	wen += "专属被动：%s\n" % _neng_li_wen(jin_hua.zhuan_shu_bei_dong)
	wen += "\n局内规则：选中该鱼种后 Lv.6 三选一 · 每局一次 · 全数值 ×1.5"
	return {
		"biao_ti": jin_hua.ming_zi,
		"fu_biao_ti": "%s · %s" % [jin_hua.ji_yu_ming, jin_hua.fen_zhi_ming()],
		"zheng_wen": wen,
		"yan_se": jin_hua.fen_zhi_se(),
	}


func _neng_li_wen(neng: NengLi) -> String:
	# 专属技能槽：内容没填时明确写“待定”，不假装已实装
	if neng == null:
		return "待定（槽位已留，填表即生效）"
	return "%s —— %s" % [neng.ming_zi, neng.miao_shu]


func _kai_xiang_qing(shu_ju: Dictionary) -> void:
	if shu_ju.is_empty():
		return
	xq_biao_ti.text = String(shu_ju.get("biao_ti", ""))
	xq_biao_ti.add_theme_color_override("font_color", shu_ju.get("yan_se", Color.WHITE))
	xq_fu_biao_ti.text = String(shu_ju.get("fu_biao_ti", ""))
	xq_zheng_wen.text = String(shu_ju.get("zheng_wen", ""))
	xiang_qing_zhe.visible = true
	YinXiang.fang(&"an_niu")


func _guan_xiang_qing() -> void:
	xiang_qing_zhe.visible = false


# 批次 57：隐藏技卡专属图标（10 张，bian_hao ↔ 文件名对号；加载失败回退现状空白，不炸）
const YIN_CANG_KA_TU := {
	&"bu_si_xuan_gui": "res://assets/tubiao/yin_cang/bu_si_xuan_gui.png",
	&"qi_dian_tan_suo": "res://assets/tubiao/yin_cang/qi_dian_tan_suo.png",
	&"wan_yu_chao_zong": "res://assets/tubiao/yin_cang/wan_yu_chao_zong.png",
	&"shi_zhi_hui_you": "res://assets/tubiao/yin_cang/shi_zhi_hui_you.png",
	&"yun_xing_hai_xiao": "res://assets/tubiao/yin_cang/yun_xing_hai_xiao.png",
	&"tun_shi_lun_hui": "res://assets/tubiao/yin_cang/tun_shi_lun_hui.png",
	&"kong_jian_lie_xi": "res://assets/tubiao/yin_cang/kong_jian_lie_xi.png",
	&"sheng_tai_ba_zhu": "res://assets/tubiao/yin_cang/sheng_tai_ba_zhu.png",
	&"shen_yuan_ning_shi": "res://assets/tubiao/yin_cang/shen_yuan_ning_shi.png",
	&"shen_hai_ya_qiang": "res://assets/tubiao/yin_cang/shen_hai_ya_qiang.png",
}


static func _yin_cang_tu(bian_hao: StringName) -> Texture2D:
	var lu_jing := String(YIN_CANG_KA_TU.get(bian_hao, ""))
	if lu_jing == "" or not ResourceLoader.exists(lu_jing):
		return null
	return load(lu_jing) as Texture2D


func _tian_neng_li(zhu_dong: bool) -> void:
	wang_ge.columns = 4
	for neng in NengLiKu.quan_bu():
		if neng.shi_zhu_dong() != zhu_dong:
			continue
		var lei := "主动技能" if zhu_dong else "被动能力"
		if zhu_dong:
			lei += " · 冷却 %.1f 秒" % neng.leng_que
		else:
			lei += " · 最多 %d 层" % neng.zui_da_dang
		# 主动全走注册表；被动只给“有可见触发点”的那些挂预览（没有表现层的被动不装按钮）
		var yu_lan_key: StringName = &""
		if zhu_dong:
			yu_lan_key = TeXiaoKu.ji_neng_key(neng.bian_hao)
		else:
			yu_lan_key = BEI_DONG_YU_LAN.get(neng.bian_hao, &"")
		# 批次 57：隐藏技卡 tu_biao 空位补专属图标（查不到/加载失败回退原空白，不炸）
		var ka_tu: Texture2D = neng.tu_biao
		if ka_tu == null:
			ka_tu = _yin_cang_tu(neng.bian_hao)
		_jia_ka(neng.ming_zi, lei, neng.miao_shu, ka_tu,
				Color(1.0, 0.82, 0.45) if zhu_dong else Color(0.65, 0.8, 1.0),
				{}, false, yu_lan_key)


func _jia_ka(ti_ming: String, fu_ming: String, miao: String,
		tu: Texture2D, qiang_diao: Color, xiang_qing: Dictionary = {},
		tu_hui := false, yu_lan_key: StringName = &"") -> void:
	# 一张卡：图 + 标题 + 分类小字 + 介绍；太长的介绍自动换行，卡片高度自适应
	# 传了 xiang_qing 就可点：点击弹详情（进化分类用）；tu_hui = 未点亮，贴图压暗成剪影
	# yu_lan_key 非空 → 卡底加「预览特效」按钮：图鉴里直接播 v2 特效，不必进局升级抽卡
	var ka := PanelContainer.new()
	ka.custom_minimum_size = Vector2(272, 0)
	var yang_shi := StyleBoxFlat.new()
	yang_shi.bg_color = Color(0.045, 0.11, 0.18, 0.9)
	yang_shi.set_corner_radius_all(10)
	yang_shi.set_border_width_all(1)
	yang_shi.border_color = Color(0.25, 0.45, 0.6, 0.55)
	yang_shi.content_margin_left = 10
	yang_shi.content_margin_right = 10
	yang_shi.content_margin_top = 10
	yang_shi.content_margin_bottom = 10
	ka.add_theme_stylebox_override("panel", yang_shi)
	wang_ge.add_child(ka)

	var lie := VBoxContainer.new()
	lie.add_theme_constant_override("separation", 6)
	lie.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 子控件不抢点击：整张卡统一收 gui_input
	ka.add_child(lie)

	var tu_kuang := TextureRect.new()
	tu_kuang.custom_minimum_size = Vector2(248, 150)
	tu_kuang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tu_kuang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tu_kuang.texture = tu
	if tu_hui:
		tu_kuang.modulate = Color(0.28, 0.34, 0.42, 0.9)  # 灰剪影：看得出轮廓，看不出细节
	lie.add_child(tu_kuang)

	var ming := Label.new()
	ming.text = ti_ming
	ming.add_theme_font_size_override("font_size", 21)
	ming.add_theme_color_override("font_color", qiang_diao)
	lie.add_child(ming)

	var fu := Label.new()
	fu.text = fu_ming
	# 批次 70：鱼页副标题带「区域：xxx · 精英巢：xxx · 收录可领 +N 珍珠」可达 30+ 字，
	# 无 autowrap 时 Label 最小宽 ≈ 整行文本宽（~500px）会把卡片撑爆，4 列网格横出 1160 可视区
	# （horizontal_scroll_mode=0 被裁，玩家截图第三张卡裁一半）。换行后卡片统一回 272px 最小宽。
	fu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fu.add_theme_font_size_override("font_size", 14)
	fu.add_theme_color_override("font_color", Color(0.6, 0.7, 0.82))
	lie.add_child(fu)

	var jie_shao := Label.new()
	jie_shao.text = miao
	jie_shao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	jie_shao.add_theme_font_size_override("font_size", 15)
	jie_shao.add_theme_color_override("font_color", Color(0.82, 0.88, 0.95))
	jie_shao.custom_minimum_size = Vector2(248, 72)
	lie.add_child(jie_shao)

	if String(yu_lan_key) != "" and (TeXiaoKu.you(yu_lan_key) or _xin_ku_you(yu_lan_key)):
		# 预览按钮：有 v2 资源或命中 TASK-032 新程序特效库都挂；子控件默认 STOP，父容器 IGNORE 不影响它收点击
		var yu_lan := Button.new()
		yu_lan.text = "预览特效 ＞"
		yu_lan.custom_minimum_size = Vector2(0, 36)
		yu_lan.add_theme_font_size_override("font_size", 16)
		yu_lan.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
		yu_lan.pressed.connect(_on_yu_lan_pressed.bind(yu_lan_key, ti_ming))
		lie.add_child(yu_lan)

	if not xiang_qing.is_empty():
		# 可点卡：底部给一行“查看详情”，点击整张卡（含图/字）都算
		var dian := Label.new()
		dian.text = "查看详情 ＞"
		dian.add_theme_font_size_override("font_size", 13)
		dian.add_theme_color_override("font_color", Color(0.55, 0.78, 0.95))
		dian.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lie.add_child(dian)
		for zi in lie.get_children():
			zi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ka.mouse_filter = Control.MOUSE_FILTER_STOP
		ka.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		ka.gui_input.connect(_on_ka_gui_input.bind(xiang_qing))


func _on_ka_gui_input(shi_jian: InputEvent, shu_ju: Dictionary) -> void:
	# 只认左键按下：滚轮/右键交给 ScrollContainer 照常滚，不吞事件
	if shi_jian is InputEventMouseButton and shi_jian.pressed \
			and shi_jian.button_index == MOUSE_BUTTON_LEFT:
		_kai_xiang_qing(shu_ju)


func _on_fan_hui_pressed() -> void:
	YinXiang.fang(&"an_niu")
	get_tree().change_scene_to_file("res://scenes/ZhuJieMian.tscn")


func _jian_yu_lan() -> void:
	# 懒建全屏预览遮罩：半透明黑底 + 中央舞台 + 目标像素宽滑杆 + 重播/关闭
	# 舞台在 CanvasLayer 坐标系里，不受世界相机影响；全屏技也按普通尺寸播（图鉴只看表现）
	if _yu_lan_zhe != null:
		return
	_yu_lan_zhe = Control.new()
	_yu_lan_zhe.name = "TeXiaoYuLan"
	_yu_lan_zhe.mouse_filter = Control.MOUSE_FILTER_STOP  # 盖住底下的卡片/滚动
	_yu_lan_zhe.visible = false
	add_child(_yu_lan_zhe)
	_yu_lan_zhe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_yu_lan_zhe.move_to_front()

	var di := ColorRect.new()
	di.color = Color(0.01, 0.035, 0.06, 0.92)
	di.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 背板不吃事件，交给遮罩统一拦
	_yu_lan_zhe.add_child(di)
	di.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_yu_lan_biao_ti = Label.new()
	_yu_lan_biao_ti.position = Vector2(48, 26)
	_yu_lan_biao_ti.add_theme_font_size_override("font_size", 30)
	_yu_lan_biao_ti.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
	_yu_lan_zhe.add_child(_yu_lan_biao_ti)

	_yu_lan_ti_shi = Label.new()
	_yu_lan_ti_shi.position = Vector2(48, 72)
	_yu_lan_ti_shi.add_theme_font_size_override("font_size", 16)
	_yu_lan_ti_shi.add_theme_color_override("font_color", Color(0.6, 0.75, 0.88))
	_yu_lan_ti_shi.text = "拖动滑杆：特效随目标像素宽等比放大 · 自动循环预览"
	_yu_lan_zhe.add_child(_yu_lan_ti_shi)

	var guan := Button.new()
	guan.text = "关闭预览"
	guan.add_theme_font_size_override("font_size", 17)
	guan.anchor_left = 1.0
	guan.anchor_right = 1.0
	guan.offset_left = -184.0
	guan.offset_right = -24.0
	guan.offset_top = 26.0
	guan.offset_bottom = 72.0
	guan.pressed.connect(_guan_yu_lan)
	_yu_lan_zhe.add_child(guan)

	_yu_lan_tai = Node2D.new()
	_yu_lan_tai.name = "WuTai"
	_yu_lan_tai.position = Vector2(640, 300)
	_yu_lan_zhe.add_child(_yu_lan_tai)

	_yu_lan_huan = Line2D.new()
	_yu_lan_huan.width = 2.0
	_yu_lan_huan.default_color = Color(0.35, 0.65, 0.85, 0.4)
	_yu_lan_huan.z_index = -1  # 环在特效下面，当尺子用
	_yu_lan_huan.closed = true
	_yu_lan_tai.add_child(_yu_lan_huan)

	var kuan_biao := Label.new()
	kuan_biao.text = "特效目标宽"
	kuan_biao.add_theme_font_size_override("font_size", 16)
	kuan_biao.add_theme_color_override("font_color", Color(0.7, 0.82, 0.94))
	kuan_biao.anchor_left = 0.5
	kuan_biao.anchor_right = 0.5
	kuan_biao.anchor_top = 1.0
	kuan_biao.anchor_bottom = 1.0
	kuan_biao.offset_left = -316.0
	kuan_biao.offset_right = -206.0
	kuan_biao.offset_top = -97.0
	kuan_biao.offset_bottom = -66.0
	_yu_lan_zhe.add_child(kuan_biao)

	_yu_lan_hua = HSlider.new()
	_yu_lan_hua.min_value = 80.0
	_yu_lan_hua.max_value = 560.0
	_yu_lan_hua.step = 10.0
	_yu_lan_hua.value = _yu_lan_kuan
	_yu_lan_hua.anchor_left = 0.5
	_yu_lan_hua.anchor_right = 0.5
	_yu_lan_hua.anchor_top = 1.0
	_yu_lan_hua.anchor_bottom = 1.0
	_yu_lan_hua.offset_left = -196.0
	_yu_lan_hua.offset_right = 196.0
	_yu_lan_hua.offset_top = -100.0
	_yu_lan_hua.offset_bottom = -66.0
	_yu_lan_hua.value_changed.connect(_on_yu_lan_chi_cun)
	_yu_lan_zhe.add_child(_yu_lan_hua)

	_yu_lan_kuan_wen = Label.new()
	_yu_lan_kuan_wen.text = "%d px" % int(_yu_lan_kuan)
	_yu_lan_kuan_wen.add_theme_font_size_override("font_size", 16)
	_yu_lan_kuan_wen.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	_yu_lan_kuan_wen.anchor_left = 0.5
	_yu_lan_kuan_wen.anchor_right = 0.5
	_yu_lan_kuan_wen.anchor_top = 1.0
	_yu_lan_kuan_wen.anchor_bottom = 1.0
	_yu_lan_kuan_wen.offset_left = 206.0
	_yu_lan_kuan_wen.offset_right = 320.0
	_yu_lan_kuan_wen.offset_top = -97.0
	_yu_lan_kuan_wen.offset_bottom = -66.0
	_yu_lan_zhe.add_child(_yu_lan_kuan_wen)

	var chong := Button.new()
	chong.text = "重播"
	chong.add_theme_font_size_override("font_size", 16)
	chong.anchor_left = 0.5
	chong.anchor_right = 0.5
	chong.anchor_top = 1.0
	chong.anchor_bottom = 1.0
	chong.offset_left = -80.0
	chong.offset_right = 80.0
	chong.offset_top = -60.0
	chong.offset_bottom = -16.0
	chong.pressed.connect(_chong_bo_yu_lan)
	_yu_lan_zhe.add_child(chong)


func _bo_yu_lan(key: StringName, ming: String) -> void:
	# 开预览：记下键与标题，滑杆尺寸沿用上次
	if _yu_lan_zhe == null:
		_jian_yu_lan()
	_yu_lan_key = key
	_yu_lan_biao_ti.text = "特效预览 · %s" % ming
	_yu_lan_zhe.visible = true
	_yu_lan_zhe.move_to_front()
	_geng_xin_yu_lan_huan()
	_chong_bo_yu_lan()


func _guan_yu_lan() -> void:
	# 关预览：令牌 +1 让排队中的自动重播全部作废，再清舞台
	_yu_lan_ci += 1
	_yu_lan_key = &""
	if _yu_lan_zhe != null:
		_yu_lan_zhe.visible = false
		_qing_yu_lan_tai()


func _qing_yu_lan_tai() -> void:
	# 只清 v2 特效节点；参照环不是 xiang_su_te_xiao 组成员，留着下次继续当尺子
	if _yu_lan_tai == null:
		return
	for zi in _yu_lan_tai.get_children():
		if zi.is_in_group(&"xiang_su_te_xiao"):
			zi.queue_free()


func _geng_xin_yu_lan_huan() -> void:
	# 椭圆环：宽 = 目标像素宽，高 = 0.42 倍（多数特效横向铺开），给“随体型变大”一把尺子
	if _yu_lan_huan == null:
		return
	var dian := PackedVector2Array()
	var ban := maxf(_yu_lan_kuan, 1.0) * 0.5
	for i in 48:
		var jiao := TAU * float(i) / 48.0
		dian.append(Vector2(cos(jiao) * ban, sin(jiao) * ban * 0.42))
	_yu_lan_huan.points = dian


func _on_yu_lan_chi_cun(zhi: float) -> void:
	# 滑杆每动一步：更新环 + 字，并立刻按新宽度重播——所见即所得
	_yu_lan_kuan = zhi
	if _yu_lan_kuan_wen != null:
		_yu_lan_kuan_wen.text = "%d px" % int(zhi)
	_geng_xin_yu_lan_huan()
	_chong_bo_yu_lan()


func _chong_bo_yu_lan() -> void:
	# 播一帧预览：优先播 TASK-032 新程序特效库，库里没有再回退旧 v2 烘焙资源
	if _yu_lan_zhe == null or not _yu_lan_zhe.visible:
		return
	_yu_lan_ci += 1
	_qing_yu_lan_tai()
	if String(_yu_lan_key) == "":
		return
	var xin_fx := _bo_xin_ku_yu_lan()
	if xin_fx != null:
		_yu_lan_pai_cheng(xin_fx.loop, xin_fx.duration, "新程序特效 %s" % xin_fx.vfx_id)
		return
	var fx := TeXiaoKu.bo_ming(_yu_lan_key, _yu_lan_tai, _yu_lan_tai.global_position,
			_yu_lan_kuan, {"chi_xu": 0.0}) as AnimatedSprite2D
	if fx == null:
		_yu_lan_ti_shi.text = "资源缺失：%s" % _yu_lan_key
		return
	var shi := float(fx.sprite_frames.get_frame_count(&"bao")) \
			/ maxf(fx.sprite_frames.get_animation_speed(&"bao"), 1.0)
	_yu_lan_pai_cheng(fx.sprite_frames.get_animation_loop(&"bao"), shi,
			"拖动滑杆：特效随目标像素宽等比放大")


func _xin_ku_you(key: StringName) -> bool:
	# 该预览键能否落到 TASK-032 新程序特效库：能落到就给预览按钮
	return TeXiaoKu.xin_ku_id(key) != ""


func _bo_xin_ku_yu_lan() -> PixelVfxNode:
	# 新库播放：id 由 TeXiaoKu.xin_ku_id 统一解析；库内无此 id 返回 null 走旧资源
	var xin_id := TeXiaoKu.xin_ku_id(_yu_lan_key)
	if xin_id == "":
		return null
	var fx := VfxManager.play_vfx(_yu_lan_tai, xin_id, Vector2.ZERO, 0.0, 1.0)
	if fx == null:
		return null
	# 缩放归一：滑杆宽就是目标宽，覆盖库内设计系数（与战斗口径一致）
	var suo := _yu_lan_kuan / TeXiaoKu.XIN_KU_JI_ZHUN
	fx.effect_scale = suo
	fx.scale = Vector2.ONE * suo
	if fx == null:
		return null
	fx.add_to_group(&"xiang_su_te_xiao")  # 关预览时与旧特效节点一起被清掉
	return fx


func _yu_lan_pai_cheng(xun_huan: bool, shi: float, qian_zhui: String) -> void:
	# 预览排程：单次播完停半秒再重播；循环播两轮再重播（确保看到完整节奏）
	_yu_lan_ti_shi.text = "%s · %s · 自动循环预览" % [qian_zhui, "循环" if xun_huan else "单次"]
	var deng := shi * 2.0 + 0.2 if xun_huan else shi + 0.5
	var shu := get_tree()
	if shu == null:
		return
	var ci := _yu_lan_ci
	var ruan: WeakRef = weakref(self)
	shu.create_timer(maxf(deng, 0.6)).timeout.connect(func() -> void:
		var zhu = ruan.get_ref()
		if zhu != null and is_instance_valid(zhu):
			zhu._zi_dong_chong_bo(ci))


func _zi_dong_chong_bo(ci: int) -> void:
	# 定时器回来时先验令牌：换过技能/关过预览/拖过滑杆，这次就作废
	if _yu_lan_zhe != null and _yu_lan_zhe.visible and _yu_lan_ci == ci:
		_chong_bo_yu_lan()


func _on_yu_lan_pressed(key: StringName, ming: String) -> void:
	YinXiang.fang(&"an_niu")
	_bo_yu_lan(key, ming)


func _unhandled_input(shi_jian: InputEvent) -> void:
	# Esc 也能关：手机上关按钮，桌面上顺手按 Esc
	if _yu_lan_zhe != null and _yu_lan_zhe.visible \
			and shi_jian.is_action_pressed(&"ui_cancel"):
		_guan_yu_lan()
		get_viewport().set_input_as_handled()
