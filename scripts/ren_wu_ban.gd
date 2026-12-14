extends CanvasLayer
# 批次 40（2026-12-05）动态任务板：局内右上角紧凑挂 3 条任务（不挡视野），完成立即换新。
# 任务池 ≥6 种模板（MO_BAN_CHI 单表）：一口气吃鱼（带窗口）/无伤击杀大王乌贼/开宝箱/
# 击杀鲸鲨/击杀大王乌贼/击杀深渊利维坦/连击达到 N/收集珍珠/击沉机械船。参数动态生成：
# 目标数随玩家等级/无尽层轻微缩放（suo_fang_mu_biao 纯函数，测试直接断言），
# 窗口任务的秒数在基础值 ±3 内随机定死。
# 计数全事件驱动：吃鱼/开箱/击杀/珍珠入账/连击各已有代码路径发钩子（hooks），
# 只扫当前挂着的 ≤3 条，不轮询遍历游戏状态；唯一的定时逻辑是窗口任务到期检查
# （轻量 _process 只看钟不数数，过期把进度作废）。
# 完成奖励珍珠走 ZhenZhu 唯一收口入账，横幅交给 Main（监听 ren_wu_wan_cheng 播横幅）。
# 启用口径：只有真局（Main.tscn 本体运行）调 kai_qi() 才启用——测试夹具与纯逻辑测试零影响。
# 演出期间 Main._qie_huan_hud 喊 she_ke_jian 一起藏。

signal ren_wu_wan_cheng(ming: String, jiang_li: int)  # 任务完成：Main 播「任务完成：xxx +N珍珠」

const TONG_SHI := 3  # 同局同时挂 3 条（商店「任务加急」买断后 4 条，见 _tong_shi_tiao_shu）
const SHANG_DIAN := preload("res://scripts/shang_dian.gd")  # 批次 55：任务加急条数换算（无循环依赖）

# ---------- 任务池（id 全局唯一；shi_jian 对应各计数钩子的事件类型） ----------
# ming：名称模板（%d=目标数；窗口任务带第二个 %d=窗口秒数）；ji_chu/mei_ji/mei_ceng：
# 目标缩放参数（基础 + 每级×等级 + 每层×无尽层）；jiang_li：完成奖励珍珠；
# chuang_kou>0 = 窗口任务（超窗进度作废重数）；wu_shang=true = 受伤即清零进度。
# 批次56：zui_xiao_deng_ji = 抽取门槛——玩家等级低于它时不进候选池（boss 未解锁期
# 抽到就是挂着永远做不了，体验断档）；门槛值钉死与遭遇调度常量一致（乌贼 15 / 利维坦 25）。
# 批次69（玩家实测反馈「任务要求的找不到」）：yi_lai = 依赖实体键——依赖调度实体（鲸鲨祭坛/
# 遭遇 boss/宝箱/机械船）的任务，只有实体当前在场（调度方调 zai_chang_bian 放行）才进候选池；
# 开局即在场/无实体依赖的模板（吃鱼/连击/珍珠）不标 yi_lai，开局即可上板。
# 鲸鲨开局常驻祭坛（main.gd _sheng_cheng_jing_sha 生成即放行 &"jing_sha"），任意等级可挑战，
# 不设等级门槛，仅受在场过滤约束（被击败后不再上板，防死局任务）。
const MO_BAN_CHI: Array = [
	{"id": &"chi_yu_yi_kou_qi", "ming": "一口气吃 %d 条鱼（%d 秒）", "shi_jian": &"chi_yu",
		"ji_chu": 5, "mei_ji": 0.25, "mei_ceng": 1.0, "jiang_li": 4, "chuang_kou": 12.0, "zui_xiao_deng_ji": 0},
	{"id": &"wu_shang_sha_zei", "ming": "无伤击杀 %d 只大王乌贼", "shi_jian": &"sha_zei",
		"ji_chu": 1, "mei_ji": 0.1, "mei_ceng": 0.5, "jiang_li": 5, "chuang_kou": 0.0, "wu_shang": true, "zui_xiao_deng_ji": 15,
		"yi_lai": &"wu_zei"},
	{"id": &"kai_bao_xiang", "ming": "开启 %d 个宝箱", "shi_jian": &"kai_xiang",
		"ji_chu": 2, "mei_ji": 0.2, "mei_ceng": 1.0, "jiang_li": 3, "chuang_kou": 0.0, "zui_xiao_deng_ji": 0,
		"yi_lai": &"bao_xiang"},
	{"id": &"ji_sha_jing_sha", "ming": "击杀鲸鲨", "shi_jian": &"jing_sha",
		"ji_chu": 1, "mei_ji": 0.0, "mei_ceng": 0.0, "jiang_li": 8, "chuang_kou": 0.0, "zui_xiao_deng_ji": 0,
		"yi_lai": &"jing_sha"},
	{"id": &"ji_sha_wu_zei", "ming": "击杀大王乌贼", "shi_jian": &"sha_zei",
		"ji_chu": 1, "mei_ji": 0.0, "mei_ceng": 0.0, "jiang_li": 8, "chuang_kou": 0.0, "zui_xiao_deng_ji": 15,
		"yi_lai": &"wu_zei"},
	# 批次 47：击杀深渊利维坦（巡猎型顶配 boss）
	{"id": &"ji_sha_li_wei_tan", "ming": "击杀深渊利维坦", "shi_jian": &"sha_li_wei_tan",
		"ji_chu": 1, "mei_ji": 0.0, "mei_ceng": 0.0, "jiang_li": 8, "chuang_kou": 0.0, "zui_xiao_deng_ji": 25,
		"yi_lai": &"li_wei_tan"},
	{"id": &"lian_ji_da_dao", "ming": "连击达到 %d", "shi_jian": &"lian_ji",
		"ji_chu": 5, "mei_ji": 0.3, "mei_ceng": 1.0, "jiang_li": 4, "chuang_kou": 0.0, "zui_xiao_deng_ji": 0},
	{"id": &"shou_ji_zhen_zhu", "ming": "收集 %d 颗珍珠", "shi_jian": &"zhen_zhu",
		"ji_chu": 8, "mei_ji": 0.5, "mei_ceng": 2.0, "jiang_li": 5, "chuang_kou": 0.0, "zui_xiao_deng_ji": 0},
	{"id": &"chen_ji_xie_chuan", "ming": "击沉机械船", "shi_jian": &"chen_chuan",
		"ji_chu": 1, "mei_ji": 0.0, "mei_ceng": 0.0, "jiang_li": 6, "chuang_kou": 0.0, "zui_xiao_deng_ji": 0,
		"yi_lai": &"xie_chuan"},
]


class RenWu:
	# 任务实例：模板快照 + 缩放后的目标 + 进度（一次完成即被换新）
	var mo_ban: Dictionary
	var mu_biao := 1            # 缩放后的目标数
	var jin_du := 0             # 当前进度（li_ji 任务记最高达到值）
	var chuang_kou := 0.0       # >0 = 窗口任务：首口起 chuang_kou 秒内要吃满
	var _qi_shi_shi_ke := -1.0  # 窗口起点（任务板时钟）；-1 = 还没开始计


var qi_yong := false                  # 启用开关：真局 kai_qi() 置真；未启用所有钩子静默跳过
var ren_wu_zu: Array = []             # 当前挂着的任务（RenWu，≤TONG_SHI）
var _ban_zhong := 0.0                 # 任务板时钟（只喂窗口到期检查）
var _yan_chu_cang := false            # 演出期间 Main 会喊藏
var shi_dong := false                 # 测试钩子：true 时 _process 不自动走表
var rng := RandomNumberGenerator.new()  # 抽任务随机源（测试可固定种子做确定性断言）
var zai_chang := {}                     # 批次69：依赖实体在场表（yi_lai 键 → true；调度方进出树时放行/撤回）
var zai_chang_jie_dian := {}            # 批次72：依赖实体节点表（yi_lai 键 → Node2D），追踪箭头取目标用
var _zhi_rong_qi: VBoxContainer = null  # HUD 任务行容器（_ready 程序化构建）
# ---- 批次 72（需求5）：任务目标屏幕边缘追踪箭头（贴边口径对齐 te_xiao_ku.bian_jie 52px）----
const ZHI_JIAN_BIAN_JU := 52.0      # 箭头贴屏幕边距（px）
const ZHI_JIAN_JU_LI_BI := 10.0     # 距离换算：10px = 1m（工程无现成距离显示口径，自定常量）
var _zhi_jian: Polygon2D = null     # 箭头本体（三角，尖朝目标方向）
var _zhi_jian_ju: Label = null      # 距离小字（如 850m）


func _ready() -> void:
	# 与账本同节奏：树暂停（升级三选一/技能时停）时任务板时钟一起停表
	process_mode = Node.PROCESS_MODE_PAUSABLE
	layer = 5
	visible = false
	# 事件接线：autoload 初始化顺序在 project.godot 里排在 ZhangBen/ZhenZhu/LianJi 之后
	ZhenZhu.zhen_zhu_ru_zhang.connect(_on_zhen_zhu_ru_zhang)
	LianJi.lian_ji_bian_hua.connect(_on_lian_ji_bian_hua)
	ZhangBen.shou_dao_shang_hai.connect(_on_shou_dao_shang_hai)
	ZhangBen.si_wang.connect(func() -> void: _ju_zhong_chou_xin())
	ZhangBen.ju_jie_shu.connect(func(_jie_guo: int) -> void: _ju_zhong_chou_xin())
	_jian_hud()


func kai_qi() -> void:
	# 真局入口（Main.tscn _ready）：启用 + 重抽 3 条 + 露出 HUD
	qi_yong = true
	rng.randomize()
	ren_wu_zu.clear()
	_ban_zhong = 0.0
	for _i in _tong_shi_tiao_shu():
		_chou_xin_ren_wu()
	_shua_xin_hud()
	visible = not _yan_chu_cang


func guan_bi() -> void:
	# 切场景/回主菜单：关闭并藏起（任务等下次 kai_qi 重抽）
	qi_yong = false
	visible = false


func _tong_shi_tiao_shu() -> int:
	# 批次 55：任务加急——同局挂条数 3 → 4（商店「任务加急」买断永久生效；等级缺省 0 = 旧口径 3 条）
	return SHANG_DIAN.ren_wu_tong_shi_tiao_shu()


func chong_zhi() -> void:
	ren_wu_zu.clear()
	_ban_zhong = 0.0
	_shua_xin_hud()


func she_ke_jian(ke_jian: bool) -> void:
	# Main._qie_huan_hud：演出期间随 HUD 一起藏；露出时仍受启用开关约束
	_yan_chu_cang = not ke_jian
	visible = qi_yong and ke_jian


func zai_chang_bian(jian: StringName, zai: bool, jie_dian: Node = null) -> void:
	# 批次69：调度方通知依赖实体在场变化（鲸鲨生成/击败、乌贼遭遇进出、利维坦进出、
	# 宝箱刷出/开走沉走、机械船进场/沉没）——条件任务只有依赖在场才进候选池。
	# 数据方法：qi_yong 无关（放行状态跨死亡重抽保留，实体还在场就能再抽到）。
	# 批次72：放行时可选携带实体节点引用（追踪箭头取目标坐标用；撤回一律擦除两表）
	if zai:
		zai_chang[jian] = true
		if jie_dian != null:
			zai_chang_jie_dian[jian] = jie_dian
		else:
			zai_chang_jie_dian.erase(jian)
	else:
		zai_chang.erase(jian)
		zai_chang_jie_dian.erase(jian)


# ---------- 计数钩子（事件驱动：吃鱼/开箱/击杀等已有路径直接调，不轮询游戏状态） ----------

func ji_chi_yu() -> void:        _tui_jin(&"chi_yu", 1)       # 吞鱼（yu.gd _chi_diao）
func ji_kai_xiang() -> void:     _tui_jin(&"kai_xiang", 1)    # 开宝箱（shi_jian_bao_xiang.gd kai_xiang）
func ji_sha_zei() -> void:       _tui_jin(&"sha_zei", 1)      # 大王乌贼击杀（wu_zei_zao_yu.gd）
func ji_sha_jing_sha() -> void:  _tui_jin(&"jing_sha", 1)     # 鲸鲨击杀（main.gd _on_jing_sha_bei_ji_bai）
func ji_sha_li_wei_tan() -> void: _tui_jin(&"sha_li_wei_tan", 1)  # 深渊利维坦击杀（sheng_dan_diao_du.gd，批次 47）
func ji_chen_chuan() -> void:    _tui_jin(&"chen_chuan", 1)   # 机械船击沉（main.gd，无尽船潮也算）


func _on_zhen_zhu_ru_zhang(shu: int) -> void:
	# 珍珠入账广播（ZhenZhu.jia_shu 发出，含连击档位奖励的珍珠）——收集任务推进
	_tui_jin(&"zhen_zhu", shu)


func _on_lian_ji_bian_hua(lian: int, _bei_lv: float) -> void:
	# 连击广播（lian_ji.gd 发出）——「连击达到 N」任务推进（进度记最高达到值，达成不回退）
	if not qi_yong:
		return
	for ren in ren_wu_zu:
		if ren.mo_ban.shi_jian == &"lian_ji":
			ren.jin_du = maxi(ren.jin_du, lian)
	_jian_cha_wan_cheng()


func _on_shou_dao_shang_hai(_liang: float) -> void:
	# 受伤广播（ZhangBen.shou_shang 发出）——「无伤击杀」任务破功：进度清零（回血不算）
	if not qi_yong:
		return
	var dong_le := false
	for ren in ren_wu_zu:
		if bool(ren.mo_ban.get("wu_shang", false)) and ren.jin_du > 0:
			ren.jin_du = 0
			dong_le = true
	if dong_le:
		_shua_xin_hud()


func _ju_zhong_chou_xin() -> void:
	# 死亡/结算：清零重抽（死亡随即切场景重抽无感；胜利后自由游继续有任务挂）
	if not qi_yong:
		return
	ren_wu_zu.clear()
	_ban_zhong = 0.0
	for _i in _tong_shi_tiao_shu():
		_chou_xin_ren_wu()
	_shua_xin_hud()


func geng_xin(delta: float) -> void:
	# 唯一的定时逻辑：窗口任务到期检查（只看钟不数数——计数全是事件驱动）
	# 批次72：顺带刷任务目标追踪箭头（轻量：单枚取最近目标，无目标即隐藏）
	if not qi_yong:
		_yin_zhi_jian()
		return
	_geng_xin_zhi_jian()
	_ban_zhong += delta
	var dong_le := false
	for ren in ren_wu_zu:
		if ren.chuang_kou > 0.0 and ren._qi_shi_shi_ke >= 0.0 \
				and _ban_zhong - ren._qi_shi_shi_ke > ren.chuang_kou:
			ren.jin_du = 0         # 超窗：进度作废（下一口重开新窗）
			ren._qi_shi_shi_ke = -1.0
			dong_le = true
	if dong_le:
		_shua_xin_hud()


func _process(delta: float) -> void:
	if shi_dong:
		return  # 测试钩子：时间由 geng_xin 手动喂，确定性断言
	geng_xin(delta)


# ---------- 任务生成（参数动态生成 + 难度缩放） ----------

static func suo_fang_mu_biao(ji_chu: int, mei_ji: float, mei_ceng: float, deng_ji: int, ceng: int) -> int:
	# 难度轻微缩放：目标 = 基础 + 每级增量×等级 + 每层增量×无尽层（向下取整，至少 1）
	# 纯函数：测试直接断言缩放曲线
	return maxi(1, ji_chu + int(floor(mei_ji * maxf(deng_ji, 0.0))) \
			+ int(floor(mei_ceng * maxf(ceng, 0.0))))


static func zhao_mo_ban(id: StringName) -> Dictionary:
	# 按模板 id 取模板（测试/调试用；认不出回第一条）
	for mo in MO_BAN_CHI:
		if mo.id == id:
			return mo
	return MO_BAN_CHI[0]


static func ren_wu_ming(ren) -> String:
	# 任务名：窗口任务带秒数，其余只带目标数；无 %d 占位符的模板（击杀鲸鲨等）原样返回
	var ming := String(ren.mo_ban.ming)
	if not ming.contains("%d"):
		return ming
	if ren.chuang_kou > 0.0:
		return ming % [ren.mu_biao, int(round(ren.chuang_kou))]
	return ming % [ren.mu_biao]


func _jian_ren_wu(mo_ban: Dictionary) -> RenWu:
	# 构造任务实例（不挂载）：目标按生成时刻的等级/层缩放；窗口秒数随机定死
	var ren := RenWu.new()
	ren.mo_ban = mo_ban
	ren.mu_biao = suo_fang_mu_biao(int(mo_ban.ji_chu), float(mo_ban.mei_ji), float(mo_ban.mei_ceng),
			ZhangBen.deng_ji, ZhangBen.wu_jin_ceng)
	if float(mo_ban.chuang_kou) > 0.0:
		ren.chuang_kou = maxf(6.0, float(mo_ban.chuang_kou) + rng.randf_range(-3.0, 3.0))
	return ren


func _chou_xin_ren_wu() -> RenWu:
	# 从池子里抽一条「与当前活跃不重复」的模板并挂到末尾（完成换新也走这里）
	var xian_zai := {}
	for ren in ren_wu_zu:
		xian_zai[ren.mo_ban.id] = true
	var ren := _jian_ren_wu(_chou_mo_ban(xian_zai))
	ren_wu_zu.append(ren)
	return ren


func _chou_mo_ban(xian_zai: Dictionary) -> Dictionary:
	# 抽模板：排除 xian_zai 里的 id + 批次56 排除等级未达门槛的 boss 模板（乌贼 15 / 利维坦 25，
	# 见 MO_BAN_CHI.zui_xiao_deng_ji）——低级玩家抽到就是挂着做不了；
	# 批次69 再排除依赖实体不在场的条件模板（yi_lai 键不在 zai_chang 表 = 调度实体还没出现，
	# 玩家「任务要求的找不到」——实体出现前不上板占槽）；池被抽空兜底回第一条（无依赖，永可抽）
	var hou_xuan: Array = []
	for mo in MO_BAN_CHI:
		if xian_zai.has(mo.id):
			continue
		if ZhangBen.deng_ji < int(mo.get("zui_xiao_deng_ji", 0)):
			continue  # 批次56：boss 未解锁期不进候选池（普通局与无尽 boss 层不冲突：boss 层强制触发不走这里）
		var yi_lai: StringName = mo.get("yi_lai", &"")
		if yi_lai != &"" and not zai_chang.has(yi_lai):
			continue  # 批次69：依赖实体不在场不上板（鲸鲨/乌贼/利维坦/宝箱/机械船）
		hou_xuan.append(mo)
	if hou_xuan.is_empty():
		return MO_BAN_CHI[0]
	return hou_xuan[rng.randi_range(0, hou_xuan.size() - 1)]


# ---------- 推进与完成（只扫挂着的 ≤3 条） ----------

func _tui_jin(shi_jian: StringName, bu_chang: int) -> void:
	if not qi_yong or ren_wu_zu.is_empty():
		return
	for ren in ren_wu_zu:
		if ren.mo_ban.shi_jian != shi_jian:
			continue
		if ren.chuang_kou > 0.0:
			# 一口气窗口：事件来了先判到期——超窗的旧进度作废，本次事件重开新窗
			if ren._qi_shi_shi_ke >= 0.0 and _ban_zhong - ren._qi_shi_shi_ke > ren.chuang_kou:
				ren.jin_du = 0
			if ren._qi_shi_shi_ke < 0.0:
				ren._qi_shi_shi_ke = _ban_zhong
		ren.jin_du += bu_chang
	_jian_cha_wan_cheng()


func _jian_cha_wan_cheng() -> void:
	# 完成判定 + 立即换新：先摘掉完成的任务换上新任务，再发奖励——奖励珍珠的
	# 入账广播（zhen_zhu_ru_zhang）只会打到场上新任务上，不会回灌已完成的任务
	# （否则「收集珍珠」任务会自己吃自己的奖励，无限递归爆栈）。
	# 奖励珍珠走 ZhenZhu 唯一收口；横幅交给 Main（ren_wu_wan_cheng）。
	var wan_le: Array = []  # [名称, 奖励数]
	for i in ren_wu_zu.size():
		var ren = ren_wu_zu[i]
		if ren.jin_du >= ren.mu_biao:
			wan_le.append([ren_wu_ming(ren), int(ren.mo_ban.jiang_li)])
			# 换新：避开场上**其余**活跃模板（批次 71A 修正：排除集不含刚完成的自己——
			# 批次 69 在场过滤把无依赖模板池压到恰 3 条后，旧口径候选必空 → 兜底同款 →
			# 3 槽挂出重复任务；现在刚完成的槽位先补场上没有的模板，池枯才走兜底同款重数）
			var xian_zai := {}
			for qi_ta in ren_wu_zu:
				if qi_ta != ren:
					xian_zai[qi_ta.mo_ban.id] = true
			ren_wu_zu[i] = _jian_ren_wu(_chou_mo_ban(xian_zai))
	if wan_le.is_empty():
		return
	var jiang_he := 0
	for ji in wan_le:
		jiang_he += int(ji[1])
		ren_wu_wan_cheng.emit(String(ji[0]), int(ji[1]))
	# 多条同帧完成合并一笔入账；珍珠系统不在树（--script 纯逻辑测试）时静默跳过
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen != null and jiang_he > 0:
		zhen.bi_diao(jiang_he)
	_shua_xin_hud()


# ---------- HUD（程序化：右上角紧凑面板，不挡视野） ----------

func _jian_hud() -> void:
	# 右上角半透明深底圆角面板：256 宽 ≈ 1/5 屏，Boss 条（y≥216）与白名条之上留空
	# 批次 62：下缘 44 的「设置」按钮与任务板之间原只剩 10px，视觉上贴死——
	# 面板整体下移 10px（上缘 64 = 按钮 +20px 间距），下缘 196 仍让出 Boss 条（y≥216）
	var mian := PanelContainer.new()
	mian.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mian.offset_left = -270.0
	mian.offset_top = 64.0
	mian.offset_right = -14.0
	mian.offset_bottom = 196.0
	var yang := StyleBoxFlat.new()
	yang.bg_color = Color(0.02, 0.09, 0.14, 0.55)
	yang.set_corner_radius_all(8)
	yang.content_margin_left = 10.0
	yang.content_margin_right = 10.0
	yang.content_margin_top = 8.0
	yang.content_margin_bottom = 8.0
	mian.add_theme_stylebox_override("panel", yang)
	add_child(mian)
	_zhi_rong_qi = VBoxContainer.new()
	_zhi_rong_qi.add_theme_constant_override("separation", 4)
	mian.add_child(_zhi_rong_qi)
	# 批次72：任务目标追踪箭头（Node2D/Label 直接挂 CanvasLayer，position 即屏幕坐标，
	# 不进 _zhi_rong_qi 容器、不受 _shua_xin_hud 重建影响）
	_zhi_jian = Polygon2D.new()
	_zhi_jian.polygon = PackedVector2Array([
		Vector2(16.0, 0.0), Vector2(-10.0, 10.0), Vector2(-6.0, 0.0), Vector2(-10.0, -10.0),
	])
	_zhi_jian.color = Color(1.0, 0.85, 0.3, 0.95)
	_zhi_jian.visible = false
	_zhi_jian.z_index = 50
	add_child(_zhi_jian)
	_zhi_jian_ju = Label.new()
	_zhi_jian_ju.add_theme_font_size_override("font_size", 12)
	_zhi_jian_ju.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_zhi_jian_ju.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
	_zhi_jian_ju.add_theme_constant_override("outline_size", 3)
	_zhi_jian_ju.visible = false
	add_child(_zhi_jian_ju)


# ---------- 批次 72（需求5）：任务目标屏幕边缘追踪箭头 ----------

func _yin_zhi_jian() -> void:
	if _zhi_jian != null:
		_zhi_jian.visible = false
	if _zhi_jian_ju != null:
		_zhi_jian_ju.visible = false


func _zhao_wan_jia() -> Node2D:
	# 玩家鱼：主场景（Main）的 yu 属性；测试场景可提供同名属性喂箭头
	var chang_jing := get_tree().current_scene
	if chang_jing == null:
		return null
	var wang = chang_jing.get("yu")
	if wang is Node2D and is_instance_valid(wang) and wang.is_inside_tree():
		return wang
	return null


func _zui_jin_yi_lai_jian(wan_jia: Node2D) -> StringName:
	# 活跃任务里的依赖键中挑「目标最近」的一枚（在场 + 实体引用有效才参与）
	var zui_jin := &""
	var zui_ju := INF
	for ren in ren_wu_zu:
		var yi: StringName = ren.mo_ban.get("yi_lai", &"")
		if yi == &"" or not zai_chang_jie_dian.has(yi):
			continue
		var jie_qu = zai_chang_jie_dian.get(yi)  # 批次72：先无类型取（freed 实例赋给类型化变量会报脚本报错断链）
		if jie_qu == null or not is_instance_valid(jie_qu) or not jie_qu.is_inside_tree():
			continue  # 引用失效（实体已释放）：静默跳过，箭头自动让位其他目标或隐藏
		var jie: Node = jie_qu
		var ju: float = jie.global_position.distance_to(wan_jia.global_position)
		if ju < zui_ju:
			zui_ju = ju
			zui_jin = yi
	return zui_jin


func _geng_xin_zhi_jian() -> void:
	if _zhi_jian == null or _zhi_jian_ju == null:
		return
	var wan_jia := _zhao_wan_jia()
	if wan_jia == null:
		_yin_zhi_jian()
		return
	var jian := _zui_jin_yi_lai_jian(wan_jia)
	if jian == &"":
		_yin_zhi_jian()
		return
	var mu_biao: Node2D = zai_chang_jie_dian[jian]
	var chao: Vector2 = mu_biao.global_position - wan_jia.global_position
	var ju_li := chao.length()
	var shi_kou := get_viewport().get_visible_rect().size
	var wei := shi_kou * 0.5
	# 贴边定位（te_xiao_ku.bian_jie 同口径：按方向主轴贴 52px 边距）
	if absf(chao.x) >= absf(chao.y):
		wei.x = ZHI_JIAN_BIAN_JU if chao.x < 0.0 else shi_kou.x - ZHI_JIAN_BIAN_JU
	else:
		wei.y = ZHI_JIAN_BIAN_JU if chao.y < 0.0 else shi_kou.y - ZHI_JIAN_BIAN_JU
	_zhi_jian.visible = true
	_zhi_jian.position = wei
	_zhi_jian.rotation = chao.angle()
	_zhi_jian_ju.visible = true
	_zhi_jian_ju.text = "%dm" % int(round(ju_li / ZHI_JIAN_JU_LI_BI))
	_zhi_jian_ju.position = wei + Vector2(-24.0, -36.0)


func _shua_xin_hud() -> void:
	if _zhi_rong_qi == null:
		return
	for xing in _zhi_rong_qi.get_children():
		xing.queue_free()
	if not qi_yong:
		return
	for ren in ren_wu_zu:
		var hang := Label.new()
		hang.add_theme_font_size_override("font_size", 12)
		hang.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		hang.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.6))
		hang.add_theme_constant_override("outline_size", 3)
		hang.text = "◦ %s   %d/%d" % [ren_wu_ming(ren), ren.jin_du, ren.mu_biao]
		_zhi_rong_qi.add_child(hang)
