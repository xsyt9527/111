extends CanvasLayer
# 批次 39（2026-12-05）珍珠商店（局外）：用珍珠买永久加成，买完入存档、开局自动生效。
# 入口：主界面「珍珠商店」按钮 / 死亡结算页「珍珠商店」按钮（FAN_HUI 按结局态自动回结算页或主界面）。
# 商品十九件（批次 39 四件 + 批次 45 扩品四件与四皮肤 + 批次 55 扩品七件：
# 矿脉感应 / 开局护盾 / 浴血重生 / 双倍珍珠卡 / 连击时钟 / 拾取磁石 / 任务加急）。
# 价格随等级递增（基础价 + 每级递增），每件封顶防膨胀；数据全在 CunDang（唯一数据源），
# 本页只做展示与调用；加成数值换算是纯静态函数（账本/弹窗/珍珠系统直接引用，测试可直接断言）。

const SHANG_PIN := [
	{
		"id": &"xue_liang", "ming": "深海体质",
		"icon": "res://assets/shang_dian_tubiao/shen_hai_ti_zhi.png",
		"miao": "开局血量（体型）+%d%%/级",
		"mei_ji": 0.10, "zui_duo": 5, "ji_chu_jia": 20, "bu_zhang": 15,
	},
	{
		"id": &"jing_yan", "ming": "贪婪消化",
		"icon": "res://assets/shang_dian_tubiao/tan_lan_xiao_hua.png",
		"miao": "经验获取 +%d%%/级",
		"mei_ji": 0.10, "zui_duo": 5, "ji_chu_jia": 15, "bu_zhang": 15,
	},
	{
		"id": &"chong_chou", "ming": "灵光一闪",
		"icon": "res://assets/shang_dian_tubiao/ling_guang_yi_shan.png",
		"miao": "每局 3 选 1 重抽次数 +1",
		"mei_ji": 1.0, "zui_duo": 2, "ji_chu_jia": 30, "bu_zhang": 60,
	},
	{
		"id": &"diao_luo", "ming": "珍珠嗅觉",
		"icon": "res://assets/shang_dian_tubiao/zhen_zhu_xiu_jue.png",
		"miao": "珍珠掉落率 +%d%%/级（乘算）",
		"mei_ji": 0.20, "zui_duo": 5, "ji_chu_jia": 10, "bu_zhang": 12,
	},
	# —— 批次 45：开局携带技偏好（消耗型囤货：等级表当库存，开局自动消耗一张，最多囤 3 张） ——
	{
		"id": &"dai_ji", "ming": "开局携带技偏好",
		"icon": "res://assets/shang_dian_tubiao/kai_ju_xie_dai_ji.png",
		"miao": "下一局首轮 3 选 1 首位必出控制系（消耗 1 张，最多囤 3 张）",
		"mei_ji": 1.0, "zui_duo": 3, "ji_chu_jia": 20, "bu_zhang": 15,
	},
	# —— 批次 45：进化倾向（随机进化命中隐藏池时偏好方向权重：无偏好 50%，Lv1 62.5%，Lv2 75%） ——
	{
		"id": &"zhu_dong_qing_xiang", "ming": "主动倾向",
		"icon": "res://assets/shang_dian_tubiao/zhu_dong_qing_xiang.png",
		"miao": "随机进化命中隐藏池时更易落在主动技（每级 +12.5%，封顶 75%）",
		"mei_ji": 0.125, "zui_duo": 2, "ji_chu_jia": 30, "bu_zhang": 30,
	},
	{
		"id": &"bei_dong_qing_xiang", "ming": "被动倾向",
		"icon": "res://assets/shang_dian_tubiao/bei_dong_qing_xiang.png",
		"miao": "随机进化命中隐藏池时更易落在被动技（每级 +12.5%，封顶 75%）",
		"mei_ji": 0.125, "zui_duo": 2, "ji_chu_jia": 30, "bu_zhang": 30,
	},
	# —— 批次 45：无尽跳层（进无尽直接从高层起步，难度与最高层记录按层号自然同步） ——
	{
		"id": &"tiao_ceng", "ming": "无尽跳层",
		"icon": "res://assets/shang_dian_tubiao/wu_jin_tiao_ceng.png",
		"miao": "无尽模式起始层数 +5/级（猎杀舰难度与最高层记录按层号算）",
		"mei_ji": 5.0, "zui_duo": 3, "ji_chu_jia": 40, "bu_zhang": 40,
	},
	# —— 批次 45：皮肤调色（买断永久解锁，玩家鱼 self_modulate 体表调色，商店/主菜单随时切换） ——
	{
		"id": &"pi_fu_rong_yan_cheng", "ming": "熔岩橙",
		"icon": "res://assets/shang_dian_tubiao/rong_yan_cheng.png",
		"miao": "体表主题色：熔岩橙（买断永久解锁）",
		"mei_ji": 1.0, "zui_duo": 1, "ji_chu_jia": 25, "bu_zhang": 0,
		"lei": &"pi_fu", "se": Color(1.0, 0.42, 0.2),
	},
	{
		"id": &"pi_fu_you_zi", "ming": "幽紫",
		"icon": "res://assets/shang_dian_tubiao/you_zi.png",
		"miao": "体表主题色：幽紫（买断永久解锁）",
		"mei_ji": 1.0, "zui_duo": 1, "ji_chu_jia": 40, "bu_zhang": 0,
		"lei": &"pi_fu", "se": Color(0.62, 0.35, 0.95),
	},
	{
		"id": &"pi_fu_fei_cui", "ming": "翡翠",
		"icon": "res://assets/shang_dian_tubiao/fei_cui.png",
		"miao": "体表主题色：翡翠（买断永久解锁）",
		"mei_ji": 1.0, "zui_duo": 1, "ji_chu_jia": 55, "bu_zhang": 0,
		"lei": &"pi_fu", "se": Color(0.2, 0.85, 0.5),
	},
	{
		"id": &"pi_fu_liu_jin", "ming": "鎏金",
		"icon": "res://assets/shang_dian_tubiao/liu_jin.png",
		"miao": "体表主题色：鎏金（买断永久解锁）",
		"mei_ji": 1.0, "zui_duo": 1, "ji_chu_jia": 80, "bu_zhang": 0,
		"lei": &"pi_fu", "se": Color(0.9, 0.72, 0.25),
	},
	# —— 批次 55：商店扩品二（参考 Hungry Shark 系商店 boost/accessory 思路，只做能干净
	#    接进现有系统的：矿产量/开局免咬/复活/珍珠翻倍/连击窗口/吸附范围/任务条数，
	#    全部走 shang_dian_deng_ji 等级表存档，旧档缺键 = 0 级不生效；lei_ming = 卡片品类角标） ——
	{
		"id": &"kuang_mai_gan_ying", "ming": "矿脉感应", "lei_ming": "永久加成",
		"icon": "res://assets/shang_dian_tubiao/kuang_mai_gan_ying.png",
		"miao": "珍珠矿产量 +1/级（开采必得，与海区集齐/每日词缀叠加）",
		"mei_ji": 1.0, "zui_duo": 3, "ji_chu_jia": 30, "bu_zhang": 20,
	},
	{
		"id": &"kai_ju_hu_dun", "ming": "开局护盾", "lei_ming": "永久加成",
		"icon": "res://assets/shang_dian_tubiao/kai_ju_hu_dun.png",
		"miao": "开局 3 秒不可被咬（每级 +3 秒，Lv2 共 6 秒）",
		"mei_ji": 3.0, "zui_duo": 2, "ji_chu_jia": 25, "bu_zhang": 25,
	},
	{
		"id": &"yu_xue_chong_sheng", "ming": "浴血重生", "lei_ming": "永久加成",
		"icon": "res://assets/shang_dian_tubiao/yu_xue_chong_sheng.png",
		"miao": "每局死亡原地复活一次：以 30% 血量重回战场（boss 局同样生效）",
		"mei_ji": 1.0, "zui_duo": 1, "ji_chu_jia": 90, "bu_zhang": 1,
	},
	{
		"id": &"shuang_bei_zhen_zhu", "ming": "双倍珍珠卡", "lei_ming": "消耗囤票",
		"icon": "res://assets/shang_dian_tubiao/shuang_bei_zhen_zhu_ka.png",
		"miao": "单局珍珠获取 ×2（消耗 1 张，最多囤 3 张，开局自动消耗）",
		"mei_ji": 1.0, "zui_duo": 3, "ji_chu_jia": 40, "bu_zhang": 20,
	},
	{
		"id": &"lian_ji_shi_zhong", "ming": "连击时钟", "lei_ming": "永久加成",
		"icon": "res://assets/shang_dian_tubiao/lian_ji_shi_zhong.png",
		"miao": "连击窗口 +0.5 秒/级（4 秒起步，满级 6 秒）",
		"mei_ji": 0.5, "zui_duo": 4, "ji_chu_jia": 20, "bu_zhang": 15,
	},
	{
		"id": &"shi_qu_ci_shi", "ming": "拾取磁石", "lei_ming": "永久加成",
		"icon": "res://assets/shang_dian_tubiao/shi_qu_ci_shi.png",
		"miao": "磁吸吸附范围 +%d%%/级（食物更快被拉进嘴圈）",
		"mei_ji": 0.10, "zui_duo": 3, "ji_chu_jia": 15, "bu_zhang": 12,
	},
	{
		"id": &"ren_wu_jia_ji", "ming": "任务加急", "lei_ming": "永久加成",
		"icon": "res://assets/shang_dian_tubiao/ren_wu_jia_ji.png",
		"miao": "任务板同局挂 4 条任务（默认 3 条，买断永久生效）",
		"mei_ji": 1.0, "zui_duo": 1, "ji_chu_jia": 50, "bu_zhang": 1,
	},
]

@onready var zhen_zhu_shu_biao: Label = $ZhenZhuShu
@onready var shuo_ming: Label = $ShuoMing
@onready var ti_shi: Label = $TiShi
@onready var wang_ge: GridContainer = $GunDong/WangGe
@onready var fan_hui: Button = $FanHui
@onready var diao_shi: Button = $DiaoShi


func _ready() -> void:
	get_tree().paused = false  # 保险：从任何页面进来都不能停在半截暂停里
	fan_hui.pressed.connect(_on_fan_hui_pressed)
	diao_shi.visible = _ce_shi_mo_shi()  # 批次 62：只在明确测试模式露出（原 debug 构建全显，普通玩家路径太显眼）
	diao_shi.pressed.connect(_on_diao_shi_pressed)
	# 批次60：面板宽度自适应视口——≥1024 宽两列一屏放下（纵向滚动可达全部 19 件）；
	# 更窄视口自动单列；横向滚动在场景里已关死，永不出现横向滚动条
	wang_ge.columns = _shi_pei_lie_shu()
	get_viewport().size_changed.connect(_shi_ying_shi_kuan)
	_shua_xin()


func _ce_shi_mo_shi() -> bool:
	# 批次 62：明确测试模式 = 环境变量 CE_SHI_BAN=1 或 user args 含 --ce-shi-ban（与 neng_li_ui 同口径）
	if OS.get_environment("CE_SHI_BAN") == "1":
		return true
	return OS.get_cmdline_user_args().has("--ce-shi-ban")


func _shi_pei_lie_shu() -> int:
	# 批次60：视口宽 ≥1024 → 两列；更窄 → 单列（纯查视口，供 _ready 与窗口缩放回调共用）
	return 2 if get_viewport().get_visible_rect().size.x >= 1024.0 else 1


func _shi_ying_shi_kuan() -> void:
	# 批次60：窗口尺寸变化时重算列数（GridContainer 会按 columns 自动重排卡片）
	wang_ge.columns = _shi_pei_lie_shu()


# ---------- 纯静态换算（账本/弹窗/珍珠系统引用；测试直接断言） ----------

static func _jia_zai_tu_biao(id: StringName) -> Texture2D:
	# 商品图标加载唯一入口：路径缺失/文件不存在/加载失败一律返回 null（回退纯文字）
	var lu_jing := str(zhao_shang_pin(id).get("icon", ""))
	if lu_jing == "" or not ResourceLoader.exists(lu_jing):
		return null
	return load(lu_jing) as Texture2D


static func zhao_shang_pin(id: StringName) -> Dictionary:
	# 按 id 找商品定义；认不出返回空表（坏档/改名防御）
	for shang_pin in SHANG_PIN:
		if shang_pin.id == id:
			return shang_pin
	return {}


static func dang_qian_deng_ji(id: StringName) -> int:
	# 已购等级：读 CunDang 等级表（唯一数据源）；缺省 0
	return int(CunDang.shang_dian_deng_ji.get(id, 0))


static func zui_da_deng_ji(id: StringName) -> int:
	# 封顶级数：防膨胀（商品表唯一出口）
	var shang_pin := zhao_shang_pin(id)
	if shang_pin.is_empty():
		return 0
	return int(shang_pin.zui_duo)


static func jia_ge(id: StringName) -> int:
	# 下一级价格 = 基础价 + 每级递增 × 当前等级（等级越高越贵）
	var shang_pin := zhao_shang_pin(id)
	if shang_pin.is_empty():
		return 0
	return int(shang_pin.ji_chu_jia) + int(shang_pin.bu_zhang) * dang_qian_deng_ji(id)


static func shi_fou_man_ji(id: StringName) -> bool:
	# 已到封顶：不能再买
	return dang_qian_deng_ji(id) >= zui_da_deng_ji(id)


static func jia_cheng_zhi(id: StringName, deng_ji: int) -> float:
	# 加成数值 = 每级加成 × min(等级, 封顶)——纯换算入口（账本开局与珍珠掉率都走这）
	var shang_pin := zhao_shang_pin(id)
	if shang_pin.is_empty():
		return 0.0
	return float(shang_pin.mei_ji) * mini(maxi(deng_ji, 0), int(shang_pin.zui_duo))


static func xue_liang_jia_cheng() -> float:
	# 开局血量加成（0~0.5）：账本 kai_ju_xing_tai 用
	return jia_cheng_zhi(&"xue_liang", dang_qian_deng_ji(&"xue_liang"))


static func jing_yan_jia_cheng() -> float:
	# 经验获取加成（0~0.5）：账本 jia_jing_yan 用
	return jia_cheng_zhi(&"jing_yan", dang_qian_deng_ji(&"jing_yan"))


static func chong_chou_jia_cheng() -> int:
	# 每局 3 选 1 重抽次数加成（0~2）：NengLiDanChuang._ready 用
	return int(jia_cheng_zhi(&"chong_chou", dang_qian_deng_ji(&"chong_chou")))


static func diao_luo_jia_cheng() -> float:
	# 珍珠掉落率加成（0~1.0，乘算进掉率）：ZhenZhu 用
	return jia_cheng_zhi(&"diao_luo", dang_qian_deng_ji(&"diao_luo"))


static func gou_mai(id: StringName) -> bool:
	# 购买唯一入口：校验（商品存在/未封顶/珍珠够）→ 扣珍珠 → 升级 → 立即写盘（退出重进不丢）
	var shang_pin := zhao_shang_pin(id)
	if shang_pin.is_empty() or shi_fou_man_ji(id):
		return false
	var jia := jia_ge(id)
	if CunDang.zhen_zhu_shu < jia:
		return false
	CunDang.zhen_zhu_shu -= jia
	var xin_deng_ji: int = dang_qian_deng_ji(id) + 1
	CunDang.shang_dian_deng_ji[id] = xin_deng_ji
	if shi_pi_fu(id):
		CunDang.dang_qian_pi_fu = id  # 批次 45：皮肤买断即穿上，之后商店/主菜单随时切换
	CunDang.bao_cun()
	return true


# ---------- 批次 45：扩品换算（皮肤 / 开局携带 / 进化倾向 / 无尽跳层；测试直接断言） ----------

static func shi_pi_fu(id: StringName) -> bool:
	# 是否皮肤类商品（lei = &"pi_fu"：买断一次性，解锁后可切换；普通加成商品没有 lei 字段）
	return zhao_shang_pin(id).get("lei", &"") == &"pi_fu"


static func pi_fu_se(id: StringName) -> Color:
	# 皮肤主题色（纯查表换算；未知 id / 非皮肤返回纯白 = 不染色）
	if not shi_pi_fu(id):
		return Color.WHITE
	return zhao_shang_pin(id).se


static func shi_fou_yi_gou_pi_fu(id: StringName) -> bool:
	# 皮肤是否已买断：复用商店等级表（皮肤 zui_duo=1，等级 1 = 已拥有），存档路径与批次 39 完全同轨
	return dang_qian_deng_ji(id) >= 1


static func pi_fu_dang_qian_id() -> StringName:
	# 当前装备的皮肤 id（&"" = 默认原色；CunDang 唯一数据源）
	return CunDang.dang_qian_pi_fu


static func pi_fu_dang_qian_se() -> Color:
	# 当前皮肤主题色：玩家鱼 self_modulate 调色路径的唯一取值口
	return pi_fu_se(pi_fu_dang_qian_id())


# ---------- 批次61：B6 贴图级皮肤（四套形态序列条 + 进化形态十色色板染色） ----------

# 批次61：四套皮肤十色色板——逐张取自 assets/sucai/pi_fu/fu_<id>_se_ban.png 的
# 十个色块圆点（512×512，首块圆心 ≈(256,56)、向下间距 48px，按需求文档 §4 顺序采样）：
# 1 暗基色 / 2 基色 / 3 亮基色 / 4 高光色 / 5 纹样主色 / 6 纹样辅色 /
# 7 发光色 / 8 发光辅助色 / 9 描边深色 / 10 鳍膜半透色。
# 键 = 美术素材 id（皮肤商品 id 去掉 pi_fu_ 前缀，与序列条文件名同源）
const PI_FU_SE_BAN := {
	&"rong_yan_cheng": [
		Color(0.094, 0.063, 0.055), Color(0.220, 0.125, 0.094), Color(0.463, 0.180, 0.118),
		Color(0.922, 0.361, 0.188), Color(1.000, 0.420, 0.200), Color(0.769, 0.173, 0.094),
		Color(1.000, 0.702, 0.420), Color(1.000, 0.949, 0.722), Color(0.071, 0.039, 0.039),
		Color(1.000, 0.463, 0.227),
	],
	&"you_zi": [
		Color(0.063, 0.039, 0.118), Color(0.212, 0.102, 0.384), Color(0.620, 0.349, 0.949),
		Color(0.839, 0.690, 1.000), Color(0.698, 0.439, 1.000), Color(0.416, 0.518, 0.961),
		Color(0.788, 0.941, 1.000), Color(0.957, 0.980, 1.000), Color(0.055, 0.031, 0.102),
		Color(0.580, 0.361, 0.933),
	],
	&"fei_cui": [
		Color(0.055, 0.188, 0.141), Color(0.110, 0.447, 0.306), Color(0.200, 0.851, 0.498),
		Color(0.737, 0.965, 0.839), Color(0.086, 0.573, 0.361), Color(0.408, 0.910, 0.675),
		Color(0.910, 0.784, 0.471), Color(1.000, 0.933, 0.690), Color(0.039, 0.118, 0.094),
		Color(0.306, 0.839, 0.596),
	],
	&"liu_jin": [
		Color(0.306, 0.196, 0.071), Color(0.898, 0.718, 0.251), Color(0.988, 0.878, 0.463),
		Color(1.000, 0.973, 0.878), Color(0.933, 0.596, 0.165), Color(0.965, 0.949, 0.910),
		Color(1.000, 0.953, 0.769), Color(1.000, 0.847, 0.400), Color(0.141, 0.086, 0.039),
		Color(0.949, 0.792, 0.361),
	],
}


static func pi_fu_mei_shu_id(id: StringName) -> StringName:
	# 皮肤商品 id → 美术素材 id（pi_fu_rong_yan_cheng → rong_yan_cheng，与 B6 交付图同名）
	var zi := String(id)
	if zi.begins_with("pi_fu_"):
		return StringName(zi.substr(6))
	return &""


static func pi_fu_se_ban(id: StringName) -> Array:
	# 当前皮肤十色色板（纯查表换算；无皮肤 / 未知皮肤返回空数组 = 不染 rig）
	return PI_FU_SE_BAN.get(pi_fu_mei_shu_id(id), [])


static func pi_fu_xu_lie_tiao_lu(id: StringName, xing_tai_bian_hao: StringName) -> String:
	# 皮肤形态序列条 res 路径：fu_<皮肤素材id>_<形态id>.png（B6 交付图零重命名接线）。
	# 只拼路径不 load——缺图判断归调用方（ResourceLoader.exists 守卫，同批次 57/58 口径）
	var mei := pi_fu_mei_shu_id(id)
	if mei == &"" or xing_tai_bian_hao == &"":
		return ""
	return "res://assets/sucai/pi_fu/fu_%s_%s.png" % [mei, xing_tai_bian_hao]


static func shi_yong_pi_fu(id: StringName) -> bool:
	# 切换当前皮肤唯一入口：空 id = 换回默认原色；指定皮肤必须已买断；成功才写档
	if id != &"" and not shi_fou_yi_gou_pi_fu(id):
		return false
	CunDang.dang_qian_pi_fu = id
	CunDang.bao_cun()
	return true


static func dai_ji_sheng_yu_pian() -> int:
	# 开局携带技偏好：囤票张数（等级表当库存：买一张 +1、开局消耗 -1，封顶 3 张）
	return dang_qian_deng_ji(&"dai_ji")


static func qing_xiang_deng_ji(yao_zhu_dong: bool) -> int:
	# 进化倾向已购等级（主动/被动各自独立 0~2）
	return dang_qian_deng_ji(&"zhu_dong_qing_xiang" if yao_zhu_dong else &"bei_dong_qing_xiang")


static func qing_xiang_gai_lv(zhu_dong_lv: int, bei_dong_lv: int) -> float:
	# 随机进化命中隐藏池后，隐藏礼落在主动技的概率（纯换算）：
	# 无偏好 50%（10 条隐藏技主动被动对半）；「主动/被动倾向」每级 ±12.5%（Lv2 = 75%），
	# 双边都买互相抵消；钳制 [25%, 75%] 防极端
	return clampf(0.5 + 0.125 * float(zhu_dong_lv - bei_dong_lv), 0.25, 0.75)


static func tiao_ceng_jia_ceng(deng_ji: int) -> int:
	# 无尽跳层起始层数加成（纯换算）：每级 +5 层，封顶按商品表 zui_duo=3（+15）；kai_shi_wu_jin 用
	return 5 * mini(maxi(deng_ji, 0), zui_da_deng_ji(&"tiao_ceng"))


# ---------- 批次 55：商店扩品二换算（矿感应 / 护盾 / 复活 / 双倍卡 / 连击钟 / 磁石 / 任务加急） ----------

static func kuang_mai_jia_cheng() -> int:
	# 矿脉感应：矿产量 +1/级（0~3）：zhen_zhu_kuang.diao_luo_shu 用（补批次 53 一致性缺口）
	return int(jia_cheng_zhi(&"kuang_mai_gan_ying", dang_qian_deng_ji(&"kuang_mai_gan_ying")))


static func kai_ju_hu_dun_miao() -> float:
	# 开局护盾：开局免咬时长（0~6 秒）：yu.gd _ready 开局 jin_ru_wudi 用
	return jia_cheng_zhi(&"kai_ju_hu_dun", dang_qian_deng_ji(&"kai_ju_hu_dun"))


static func yu_xue_chong_sheng_yi_gou() -> bool:
	# 浴血重生：是否已购（1 级买断）：zhang_ben.shou_shang 致死拦截用
	return dang_qian_deng_ji(&"yu_xue_chong_sheng") >= 1


static func shuang_bei_sheng_yu_pian() -> int:
	# 双倍珍珠卡：囤票张数（等级表当库存，同 dai_ji 口径：买 +1、开局消耗 -1，封顶 3 张）
	return dang_qian_deng_ji(&"shuang_bei_zhen_zhu")


static func lian_ji_chuang_kou_jia() -> float:
	# 连击时钟：连击窗口加成秒数（0~2）：lian_ji.gd chuang_kou_shi_chang 用
	return jia_cheng_zhi(&"lian_ji_shi_zhong", dang_qian_deng_ji(&"lian_ji_shi_zhong"))


static func shi_qu_ci_shi_bei() -> float:
	# 拾取磁石：磁吸圈范围倍率（1.0~1.3，与电感受器层数加成乘算）：yu.gd _geng_xin_chi_qu_ban_jing 用
	return 1.0 + jia_cheng_zhi(&"shi_qu_ci_shi", dang_qian_deng_ji(&"shi_qu_ci_shi"))


static func ren_wu_tong_shi_tiao_shu() -> int:
	# 任务加急：任务板同局挂条数（3 或 4，买断生效）：ren_wu_ban.gd kai_qi/重抽用
	return 3 + (1 if dang_qian_deng_ji(&"ren_wu_jia_ji") >= 1 else 0)


# ---------- 页面 UI ----------

func _shua_xin() -> void:
	zhen_zhu_shu_biao.text = "珍珠：%d" % CunDang.zhen_zhu_shu
	shuo_ming.text = "吃鱼、开宝箱、猎杀与击杀 boss 掉珍珠；珍珠买的加成永久生效，开局自动装上。皮肤买断可切换，携带票/双倍珍珠卡等囤票开局自动消耗。"
	for zi in wang_ge.get_children():
		wang_ge.remove_child(zi)
		zi.queue_free()
	for shang_pin in SHANG_PIN:
		_jia_ka(shang_pin)


func _jia_ka(shang_pin: Dictionary) -> void:
	var id: StringName = shang_pin.id
	var ka := PanelContainer.new()
	# 批次60：卡片不再吃 500 最小宽（长文案会把右列推出画框引发横滚）——两列平分滚动区
	# 全宽，横向永不溢出；文案靠 zhuang 自动换行收纳
	ka.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var yang_shi := StyleBoxFlat.new()
	yang_shi.bg_color = Color(0.05, 0.12, 0.2, 0.92)
	yang_shi.set_corner_radius_all(10)
	yang_shi.set_border_width_all(1)
	yang_shi.border_color = Color(0.55, 0.75, 0.95, 0.5)
	yang_shi.content_margin_left = 12
	yang_shi.content_margin_right = 12
	yang_shi.content_margin_top = 10
	yang_shi.content_margin_bottom = 10
	ka.add_theme_stylebox_override("panel", yang_shi)
	wang_ge.add_child(ka)

	var lie := VBoxContainer.new()
	lie.add_theme_constant_override("separation", 4)
	ka.add_child(lie)

	# 批次 57：商品图标（icon 路径字段；加载失败回退纯文字，卡片结构不炸）
	var ming := Label.new()
	ming.text = str(shang_pin.ming)
	ming.add_theme_font_size_override("font_size", 22)
	ming.add_theme_color_override("font_color", Color(0.65, 0.85, 1.0))
	var tu_biao := _jia_zai_tu_biao(id)
	if tu_biao == null:
		lie.add_child(ming)  # 无图标 → 纯文字（与旧版结构一致）
	else:
		var tou_xiang := HBoxContainer.new()  # 有图标 → 图标+名字横排（首子节点，子节点总数不变）
		tou_xiang.add_theme_constant_override("separation", 10)
		lie.add_child(tou_xiang)
		var tu := TextureRect.new()
		tu.texture = tu_biao
		tu.custom_minimum_size = Vector2(56, 56)
		tu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tu.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tou_xiang.add_child(tu)
		tou_xiang.add_child(ming)
		ming.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# 批次 55：品类角标（lei_ming，可选字段：消耗囤票 / 永久加成）——沿用现有卡片样式，
	# 只在名字下挂一枚小字标签；老商品无该字段不渲染（卡片子节点数不变）
	if shang_pin.has("lei_ming"):
		var lei_biao := Label.new()
		lei_biao.text = str(shang_pin.lei_ming)
		lei_biao.add_theme_font_size_override("font_size", 12)
		lei_biao.add_theme_color_override("font_color", Color(0.55, 0.72, 0.95))
		lie.add_child(lei_biao)

	var deng_ji := dang_qian_deng_ji(id)
	var man_ji := shi_fou_man_ji(id)
	var zhuang := Label.new()
	var jia: String = shang_pin.miao
	if jia.contains("%d"):
		jia = jia % int(round(float(shang_pin.mei_ji) * 100.0))
	if shi_pi_fu(id):
		# 批次 45：皮肤卡——加一块主题色色块预览（同一卡片样式，走同一列购买/使用流程）
		var se_kuai := ColorRect.new()
		se_kuai.color = pi_fu_se(id)
		se_kuai.custom_minimum_size = Vector2(0, 12)
		lie.add_child(se_kuai)
		zhuang.text = "已拥有 · 可随时切换" if shi_fou_yi_gou_pi_fu(id) else str(shang_pin.miao)
	else:
		zhuang.text = "%s（Lv.%d / %d）" % [jia, deng_ji, int(shang_pin.zui_duo)]
	zhuang.add_theme_font_size_override("font_size", 15)
	zhuang.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # 批次60：长文案换行收纳，不撑宽卡片
	zhuang.add_theme_color_override("font_color",
			Color(0.45, 0.95, 0.6) if man_ji or (shi_pi_fu(id) and shi_fou_yi_gou_pi_fu(id))
			else Color(0.7, 0.78, 0.9))
	lie.add_child(zhuang)

	var an_niu := Button.new()
	an_niu.custom_minimum_size = Vector2(0, 34)
	an_niu.add_theme_font_size_override("font_size", 16)
	if shi_pi_fu(id):
		# 批次 45：皮肤卡按钮——未拥有 = 买断购买，已拥有 = 切换/使用中
		if shi_fou_yi_gou_pi_fu(id):
			if pi_fu_dang_qian_id() == id:
				an_niu.text = "使用中"
				an_niu.disabled = true
				an_niu.modulate = Color(0.65, 1.0, 0.7)
			else:
				an_niu.text = "使用"
				an_niu.pressed.connect(_on_pi_fu_shi_yong_dian.bind(id))
		else:
			an_niu.text = "购买皮肤（%d 珍珠）" % jia_ge(id)
			an_niu.disabled = CunDang.zhen_zhu_shu < jia_ge(id)
			an_niu.pressed.connect(_on_gou_mai_dian.bind(id))
	elif man_ji:
		an_niu.text = "已满级"
		an_niu.disabled = true
		an_niu.modulate = Color(0.65, 1.0, 0.7)
	else:
		an_niu.text = "购买 Lv.%d（%d 珍珠）" % [deng_ji + 1, jia_ge(id)]
		an_niu.disabled = CunDang.zhen_zhu_shu < jia_ge(id)
		an_niu.pressed.connect(_on_gou_mai_dian.bind(id))
	lie.add_child(an_niu)


func _on_gou_mai_dian(id: StringName) -> void:
	var jiu_jia := jia_ge(id)
	if not gou_mai(id):
		ti_shi.text = "珍珠不足：还差 %d" % [jiu_jia - CunDang.zhen_zhu_shu]
		ti_shi.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
		return
	YinXiang.fang(&"an_niu")
	if shi_pi_fu(id):
		ti_shi.text = "购买成功：解锁皮肤「%s」并已穿上（-%d 珍珠）" % [str(zhao_shang_pin(id).ming), jiu_jia]
	else:
		ti_shi.text = "购买成功：%s 升到 Lv.%d（-%d 珍珠）" \
				% [str(zhao_shang_pin(id).ming), dang_qian_deng_ji(id), jiu_jia]
	ti_shi.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	_shua_xin()


func _on_pi_fu_shi_yong_dian(id: StringName) -> void:
	# 批次 45：皮肤切换按钮——只有已买断的皮肤能切；切换成功给绿色横幅反馈并整列刷新
	if not shi_fou_yi_gou_pi_fu(id):
		return
	YinXiang.fang(&"an_niu")
	if shi_yong_pi_fu(id):
		ti_shi.text = "已切换皮肤：%s" % str(zhao_shang_pin(id).ming)
		ti_shi.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
		_shua_xin()


func _on_diao_shi_pressed() -> void:
	# 仅编辑器：快速攒珍珠试玩（导出包不显示这个按钮）
	CunDang.zhen_zhu_shu += 50
	CunDang.bao_cun()
	_shua_xin()


func _on_fan_hui_pressed() -> void:
	# 返回：结算态（刚打完一局）回结算页，否则回主界面
	YinXiang.fang(&"an_niu")
	if ZhangBen.jie_ju != ZhangBen.JieJu.WEI_DING:
		get_tree().change_scene_to_file("res://scenes/JieSuan.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ZhuJieMian.tscn")
