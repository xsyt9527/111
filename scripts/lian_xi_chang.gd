extends Node2D
# 技能练习场（v0.3 配套调试场景，主菜单「练习场」进入）：
# 真 Main 战斗场景 + 全技能装备面板。
# - F1 / 左上角按钮开关技能面板；面板里点谁装谁：主动加槽（可升档）、被动叠层（可叠满）
# - 点进化专属技自动切到对应鱼种 + 进化形态（专属技运行时归属校验的正规入口）
# - 练习场专属规则：无敌、局内时钟冻结（不出机器船/不进人类战/不结算）、
#   经验冻结（不弹升级三选一打断练手）
# 跑法：主菜单按钮，或 godot --path . res://scenes/LianXiChang.tscn

const MIAN_BAN_KUAN := 560.0
const MIAN_BAN_GAO := 640.0

# —— 批次 71A（玩家实测：练习场状态继承到正常对局）：进练习场前的全量快照清单 ——
# 账本：chong_zhi 会覆盖的字段全部入表（练习场 _kai_ju 会把它们改到练习场口径）
const ZHANG_BEN_KUAI_ZHAO: Array[StringName] = [
	&"deng_ji", &"jing_yan", &"dang_qian_ti_xing",
	&"zhu_dong_zu", &"zhu_dong_dang", &"bei_dong_ceng", &"yi_xuan_neng_li",
	&"chi_yu_ji_lu", &"zui_duo_bian_hao", &"_zui_duo_ci_shu",
	&"bang_chi_tun", &"tao_zhuang_zhuang_tai", &"_tao_zhuang_hui_xue_ji",
	&"dian_ma", &"du_yun", &"du_kang", &"_du_kang_ceng", &"_du_kang_shi_jian",
	&"_du_kang_tui_ji", &"yun_xuan_ji_shi", &"kong_zhi_lei_xing",
	&"ju_nei_shi_jian", &"sheng_cun_zhong", &"bin_si_yi_chu_fa", &"bin_si_sheng_yu",
	&"jie_duan", &"jie_ju", &"yi_chen_chuan",
	&"wu_jin_zhong", &"wu_jin_ceng", &"wu_jin_ji_sha_chuan", &"wu_jin_kai_shi_shi_chang",
	&"sheng_li_bu_jiang_yi_fa", &"dang_qian_xing_tai", &"xing_tai_yi_ying_yong",
	&"dang_qian_jin_hua", &"jin_hua_ti_xing_bei", &"jin_hua_zan_huan",
	&"jin_hua_yan_chu_zhong", &"jin_hua_dong_jie", &"jin_hua_dan_chuang_zai_chang",
	&"tao_zhuang_qi_yong",
	&"ben_ju_tun_chi_shu", &"ben_ju_ji_sha_shu", &"ben_ju_diao_rou_liang",
	&"ben_ju_tun_chi_yu_zhong", &"ben_ju_tun_chi_yu_zhong_ming",
	&"mai_dian_ying_yang_qu_jian", &"mai_dian_tun_gao_ying", &"mai_dian_tun_zong",
	&"mai_dian_man_yang_zhi_si",
	&"ben_ju_sha_shou_ming", &"si_yu_shui", &"_zhi_ming_lai_yuan",
	&"ben_ju_sha_shou_ti_xing", &"ben_ju_sha_shou_chu_shi", &"ben_ju_fan_sha_kou",
	&"ben_ju_qiang_du",
	&"zhen_zhu_jing_yan_bei", &"dai_ji_qi_yong", &"shuang_bei_qi_yong", &"fu_huo_yi_yong",
]
# 玩家实例：练习场会改的数值/状态（无敌、装备后冷却表、形态应用乘过的基准数值、持续态）
const YU_KUAI_ZHAO: Array[StringName] = [
	&"wudi", &"yidong_sudu", &"zui_ba", &"zhuanxiang_ji_su", &"dang_qian_su_du",
	&"shi_jian_su_du_bei", &"shi_jian_jing_yan_bei",
	&"zhu_dong_leng_que", &"zhu_dong_chong_neng", &"_nei_bu_leng_que",
	&"_su_du_sheng_yu", &"_chong_zhuang_sheng_yu", &"_yin_shen_sheng_yu",
	&"_ni_liu_sheng_yu", &"_xuan_wo_sheng_yu", &"_kuang_bao_sheng_yu",
	&"_ying_ke_sheng_yu", &"_xue_xing_sheng_yu", &"_shui_dao_sheng_yu",
	&"_zuan_tu_sheng_yu", &"_dian_wang_sheng_yu", &"_shi_hua_qian_yao",
	&"_fu_chong_sheng_yu", &"_huan_feng_sheng_yu", &"_ji_guan_sheng_yu",
	&"_kong_que_sheng_yu", &"_ci_chang_sheng_yu", &"_lei_bao_sheng_yu",
]

var _zhu: Node = null             # Main 场景实例
var _yu: Yu = null                # 玩家鱼

# —— 练习状态（重建账本用）：已选技能（顺序）、当前鱼种、当前专属形态 ——
var _yi_xuan: Array[StringName] = []
var _ji_yu_bian_hao := &"ao_tu_wo_niu_yu"
var _jin_hua_bian := &""          # 空 = 未进化（UI 高亮用）
var _jin_hua_form: JinHua = null  # 当前专属形态引用（重建账本时直接喂 jin_hua_wei）

var _neng_lie_biao: Array[NengLi] = []   # 全 85 条技能资源
var _zhuan_shu_biao := {}                # 专属技 bian_hao -> JinHua（点它要先换形态）
var _hang_biao := {}                     # bian_hao -> 行按钮（刷状态用）
var _mian_ban: PanelContainer = null
var _jie_shao: Label = null
var _ru_kou: Button = null  # 常驻小按钮：面板关了也能一键再开
var _wu_leng_que := false   # 无冷却开关（训练营式）：开=主动冷却表每帧清空，技能随时可放
var _wu_leng_btn: Button = null
var _wan_jia_ke_yong_yuan := {}  # 专属形态 wan_jia_ke_yong 原值（练习场临时全开，退场还原）
var _kuai_zhao := {}             # 账本快照：jian -> 进练习场前的值（容器深拷贝，退场还原）
var _yu_kuai_zhao := {}          # 玩家实例快照：jian -> 进练习场前的值
var _cun_dang_kuai_zhao := {}    # 进度档快照：tiao_shi_jie_suo_quan_bu / 开局扣票的写盘污染退场还原


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	_kuai_zhao_ru_kou()  # 批次 71A：第一件事快照，之后任何改动都能退场还原
	CunDang.tiao_shi_jie_suo_quan_bu()  # 调试全解锁：形态/图鉴随便用
	_shou_ji_neng_lie_biao()
	_kai_ju()
	_zhu = load("res://scenes/Main.tscn").instantiate()
	add_child(_zhu)
	# 等级必须在 Main 启动之后才拉高：JinHuaDanChuang._ready 开局自查
	# ke_yi_jin_hua()，先拉高会当场弹进化三选一并暂停全树
	_la_deng_ji()
	_yu = _zhu.yu
	_yu_kuai_zhao_ru_kou()  # 批次 71A：玩家实例快照（改无敌/体型缩放之前）
	_yu.wudi = true  # 练习场专用：玩家不挨真伤害（技能反弹不掉肉）
	_yu.scale = _yu._ti_xing_vector()
	_jian_mian_ban()
	ZhangBen.neng_li_zhuang_bei.connect(func(_n: NengLi, _c: int) -> void: _shua_zhuang_tai())
	_jie_shao_ti_shi("练习场就绪：F1 打开技能面板，点技能即装备")


func _exit_tree() -> void:
	_huan_yuan()


func _kuai_zhao_ru_kou() -> void:
	# 批次 71A（玩家实测「练习场状态继承到正常对局」）：进练习场第一件事全量快照——
	# 账本字段、进度档、专属可用门都在这存，退场 _huan_yuan 统一还原，别留两套还原逻辑。
	for jian in ZHANG_BEN_KUAI_ZHAO:
		var zhi = ZhangBen.get(jian)
		_kuai_zhao[jian] = zhi.duplicate(true) if zhi is Dictionary or zhi is Array else zhi
	_cun_dang_kuai_zhao[&"sheng_li_ci_shu"] = CunDang.sheng_li_ci_shu
	_cun_dang_kuai_zhao[&"lei_ji_cheng_jiu_zhi"] = CunDang.lei_ji_cheng_jiu_zhi
	_cun_dang_kuai_zhao[&"yi_kan_guang_gao"] = (CunDang.yi_kan_guang_gao as Array).duplicate(true)
	_cun_dang_kuai_zhao[&"shang_dian_deng_ji"] = (CunDang.shang_dian_deng_ji as Dictionary).duplicate(true)


func _yu_kuai_zhao_ru_kou() -> void:
	if _yu == null or not is_instance_valid(_yu):
		return
	for jian in YU_KUAI_ZHAO:
		var zhi = _yu.get(jian)
		_yu_kuai_zhao[jian] = zhi.duplicate(true) if zhi is Dictionary or zhi is Array else zhi
	_yu_kuai_zhao[&"scale"] = _yu.scale  # 开局体型缩放一并存（练习场会改 scale）


func _fu_zhi_kuai(mu: Object, jian: StringName, zhi) -> void:
	# 快照还原赋值：容器每次给独立副本（别让还原值再被练习场残留引用共享）；
	# 类型化数组不能直接 set 普通 Array——按字段名重建同型容器。
	if jian == &"zhu_dong_zu" or jian == &"yi_xuan_neng_li":
		var lie: Array[NengLi] = []
		lie.assign(zhi)
		mu.set(jian, lie)
	elif jian == &"ben_ju_tun_chi_yu_zhong":
		var lie_sn: Array[StringName] = []
		lie_sn.assign(zhi)
		mu.set(jian, lie_sn)
	elif jian == &"ben_ju_tun_chi_yu_zhong_ming":
		var lie_s: Array[String] = []
		lie_s.assign(zhi)
		mu.set(jian, lie_s)
	elif jian == &"yi_kan_guang_gao":
		var lie_gg: Array[StringName] = []
		lie_gg.assign(zhi)
		mu.set(jian, lie_gg)
	elif zhi is Dictionary or zhi is Array:
		mu.set(jian, zhi.duplicate(true))
	else:
		mu.set(jian, zhi)


func _huan_yuan() -> void:
	# 批次 71A 退场统一还原（原「可用门还原」并入这里）：练习场的账本/进度/玩家/门
	# 全部回到进练习场前口径——回主菜单开正常对局不带练习场残留；不写中途存档。
	for jian in _kuai_zhao:
		_fu_zhi_kuai(ZhangBen, jian, _kuai_zhao[jian])
	# 进度档还原：tiao_shi_jie_suo_quan_bu 抬高的胜场/成就值/广告位、开局扣掉的商店票——
	# 内存回快照值；有过变化才写回进度档（防止盘上污染跨启动回归），这不是中途存档写盘。
	var sheng_yuan := int(_cun_dang_kuai_zhao.get(&"sheng_li_ci_shu", 0))
	var lei_yuan := int(_cun_dang_kuai_zhao.get(&"lei_ji_cheng_jiu_zhi", 0))
	var guang_yuan: Array = _cun_dang_kuai_zhao.get(&"yi_kan_guang_gao", [])
	var dian_yuan: Dictionary = _cun_dang_kuai_zhao.get(&"shang_dian_deng_ji", {})
	if CunDang.sheng_li_ci_shu != sheng_yuan or CunDang.lei_ji_cheng_jiu_zhi != lei_yuan \
			or (CunDang.yi_kan_guang_gao as Array).hash() != guang_yuan.hash() \
			or (CunDang.shang_dian_deng_ji as Dictionary).hash() != dian_yuan.hash():
		CunDang.sheng_li_ci_shu = sheng_yuan
		CunDang.lei_ji_cheng_jiu_zhi = lei_yuan
		_fu_zhi_kuai(CunDang, &"yi_kan_guang_gao", guang_yuan)
		_fu_zhi_kuai(CunDang, &"shang_dian_deng_ji", dian_yuan)
		CunDang.bao_cun()
	# 玩家实例还原（退场时 Main 子树尚未释放：字段写回进练习场前值）
	if _yu != null and is_instance_valid(_yu):
		for jian in _yu_kuai_zhao:
			_fu_zhi_kuai(_yu, jian, _yu_kuai_zhao[jian])
	# 练习场临时打开的「玩家可用」门要还原：别让试玩版门禁漏进正常对局
	for ji in _wan_jia_ke_yong_yuan.values():
		var form: JinHua = ji[0]
		if form != null:
			form.wan_jia_ke_yong = ji[1]


# ---------------------------------------------------------------- 开局与账本重建

func _kai_ju() -> void:
	# 只装配形态，不拉等级——等级拉高必须在 Main 启动之后（弹窗开局自查会暂停全树）
	var xt := _zhao_xing_tai(_ji_yu_bian_hao)
	ZhangBen.chong_zhi()
	if xt != null:
		ZhangBen.kai_ju_xing_tai(xt)
	else:
		ZhangBen.kai_ju_xing_tai(ZhangBen.MO_REN_XING_TAI)


func _la_deng_ji() -> void:
	# 练习场等级：够进化资格（Lv.6 门），体型上限也够大，技能测试不受体型门限制
	ZhangBen.deng_ji = 8
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()


func _chong_jian() -> void:
	# 按练习状态重建账本：chong_zhi 会清掉一切 → 开局 → 重装非专属 → 专属形态 jin_hua_wei
	_kai_ju()
	_la_deng_ji()
	_gui_wei_wan_jia_ji_zhun()
	for bian in _yi_xuan:
		if _zhuan_shu_biao.has(bian):
			continue  # 专属由 jin_hua_wei 统一装，这里跳过（否则换鱼种时归属校验挡下）
		var n := _zhao_neng(bian)
		if n != null:
			ZhangBen.xuan_neng_li(n)
	if _jin_hua_form != null:
		if not ZhangBen.jin_hua_wei(_jin_hua_form):
			push_warning("练习场：jin_hua_wei 失败 form=%s ke_yi=%s wan_jia=%s yu_zhong=%s/%s" % [
				_jin_hua_form.bian_hao, ZhangBen.ke_yi_jin_hua(), _jin_hua_form.wan_jia_ke_yong,
				_jin_hua_form.ji_yu_bian_hao, ZhangBen.dang_qian_yu_zhong()])
	if _yu != null:
		for bian in [&"_su_du_sheng_yu", &"_chong_zhuang_sheng_yu", &"_yin_shen_sheng_yu",
				&"_ni_liu_sheng_yu", &"_xuan_wo_sheng_yu", &"_kuang_bao_sheng_yu",
				&"_ying_ke_sheng_yu", &"_xue_xing_sheng_yu", &"_shui_dao_sheng_yu",
				&"_zuan_tu_sheng_yu", &"_dian_wang_sheng_yu", &"_shi_hua_qian_yao",
				&"_fu_chong_sheng_yu", &"_huan_feng_sheng_yu", &"_ji_guan_sheng_yu",
				&"_kong_que_sheng_yu", &"_ci_chang_sheng_yu", &"_lei_bao_sheng_yu"]:
			_yu.set(bian, 0.0)  # 清上一形态残留的持续态：别让旧技能的「正在施放」挡住新技能
		TeXiaoKu.qing_shen_shang(_yu)  # #12：上一形态挂在身上的循环特效（跟随光环/幻影残光）一并收掉
		_yu.scale = _yu._ti_xing_vector()
	_shua_zhuang_tai()


func _gui_wei_wan_jia_ji_zhun() -> void:
	# #3 练习场越跑越快（2026-11-27 实测）：chong_zhi 只清账本不清玩家，而每次重建都走
	# jin_hua_wei → _ying_yong_jin_hua 把速度/嘴巴/转向各乘一次进化倍率——换 5 次形态就是 1.5⁵ 倍。
	# 所以进化前先把玩家数值归回「开局形态基准」（与 Yu._ready 同一条路径），倍率只会乘一次。
	# 换鱼种时基准本身也变（不同形态移速不同），同样靠这一步落到新鱼种的基准上。
	if _yu == null or not is_instance_valid(_yu):
		return
	var xt := ZhangBen.dang_qian_xing_tai
	if xt == null:
		xt = _zhao_xing_tai(_ji_yu_bian_hao)
	if xt == null:
		return
	var jing := _yu.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var fan_zhuan := jing.flip_h if jing != null else false  # 朝向是操作状态，不该被换形态重置成朝右
	_yu.ying_yong_xing_tai(xt)
	if jing != null:
		jing.flip_h = fan_zhuan


func _zhao_xing_tai(yu_zhong: StringName) -> XingTai:
	# 按鱼种 id 找可开局形态
	for xt in CunDang.suo_you_xing_tai():
		if xt.yu_zhong_bian_hao() == yu_zhong:
			return xt
	return null


func _shou_ji_neng_lie_biao() -> void:
	# 扫 data/nengli 全部 .tres；主动排前、被动排后；顺手建专属技→进化形态反查表
	var lu_lie := DirAccess.get_files_at("res://data/nengli")
	for lu in lu_lie:
		if not lu.ends_with(".tres"):
			continue
		var n: NengLi = load("res://data/nengli/" + lu)
		if n != null:
			_neng_lie_biao.append(n)
	_neng_lie_biao.sort_custom(func(a: NengLi, b: NengLi) -> bool:
		if a.shi_zhu_dong() != b.shi_zhu_dong():
			return a.shi_zhu_dong()
		return a.ming_zi < b.ming_zi)
	for form in JinHuaKu.quan_bu():
		if form.zhuan_shu_zhu_dong != null:
			_zhuan_shu_biao[form.zhuan_shu_zhu_dong.bian_hao] = form
		if form.zhuan_shu_bei_dong != null:
			_zhuan_shu_biao[form.zhuan_shu_bei_dong.bian_hao] = form
		# 试玩版门禁（NPC 分支只进图鉴）在练习场里临时全开：练完 _exit_tree 还原
		if not _wan_jia_ke_yong_yuan.has(form.bian_hao):
			_wan_jia_ke_yong_yuan[form.bian_hao] = [form, form.wan_jia_ke_yong]
		form.wan_jia_ke_yong = true


func _zhao_neng(bian: StringName) -> NengLi:
	for n in _neng_lie_biao:
		if n.bian_hao == bian:
			return n
	return null


# ---------------------------------------------------------------- 装备交互

func _dian_ji_neng(n: NengLi) -> void:
	if n == null:
		return
	if _zhuan_shu_biao.has(n.bian_hao):
		# 专属技：切到它绑定的鱼种 + 进化形态；专属选择替换（同局一次进化是游戏规则）
		var form: JinHua = _zhuan_shu_biao[n.bian_hao]
		_ji_yu_bian_hao = form.ji_yu_bian_hao
		_jin_hua_bian = form.bian_hao
		_jin_hua_form = form
		var bao_liu: Array[StringName] = []
		for b in _yi_xuan:
			if not _zhuan_shu_biao.has(b):
				bao_liu.append(b)  # 换形态时旧专属被顶掉，通用技保留
		bao_liu.append(n.bian_hao)
		_yi_xuan = bao_liu
		_chong_jian()
		_jie_shao_ti_shi("已切换形态：%s（专属主/被动已装配）" % form.ming_zi)
		return
	# 通用技：直接入账；每次点击都记进序列（重建时逐次重放=完整保留档位/层数，满档自动静默）
	_yi_xuan.append(n.bian_hao)
	ZhangBen.xuan_neng_li(n)
	if ZhangBen.zhuang_lei(n.bian_hao) or ZhangBen.dang_qian_bei_dong_ceng(n.bian_hao) > 0:
		var du := ZhangBen.dang_qian_zhu_dong_dang(n.bian_hao) if n.shi_zhu_dong() \
				else ZhangBen.dang_qian_bei_dong_ceng(n.bian_hao)
		_jie_shao_ti_shi("%s：当前 %d/%d %s" % [n.ming_zi, du, n.zui_da_dang,
				"档" if n.shi_zhu_dong() else "层"])
	else:
		_jie_shao_ti_shi("%s：已满档/层" % n.ming_zi)


func _qing_kong() -> void:
	# 全部卸下：回初始鱼种、无进化、无技能
	_yi_xuan.clear()
	_jin_hua_bian = &""
	_jin_hua_form = null
	_ji_yu_bian_hao = &"ao_tu_wo_niu_yu"
	_chong_jian()
	_jie_shao_ti_shi("已清空全部技能，回到初始形态")


func _qing_leng_que() -> void:
	if _yu != null:
		_yu.zhu_dong_leng_que.clear()
		_jie_shao_ti_shi("全部主动冷却已清零")


func _qie_wu_leng_que() -> void:
	# 训练营式无冷却：开启后 _process 每帧清空主动冷却表，技能随时可放（专属主动同表同享）
	_wu_leng_que = not _wu_leng_que
	if _wu_leng_btn != null:
		_wu_leng_btn.text = "无冷却：开"
		_wu_leng_btn.modulate = Color(1.0, 0.9, 0.5)
	if _wu_leng_que and _yu != null:
		_yu.zhu_dong_leng_que.clear()
	_jie_shao_ti_shi("无冷却：%s" % ("开——所有主动技能随时可放" if _wu_leng_que else "关——冷却恢复正常"))


func _ti_xing_hui_man() -> void:
	ZhangBen.dang_qian_ti_xing = ZhangBen.ti_xing_shang_xian()
	ZhangBen.ti_xing_bian_hua.emit(ZhangBen.dang_qian_ti_xing, ZhangBen.ti_xing_shang_xian())


# ---------------------------------------------------------------- 练习场专属规则（每帧）

func _process(_delta: float) -> void:
	# 冻结比赛流：时钟归零（不出机器船/不进人类战/不结算）、经验清零（不弹升级三选一）；
	# 这些是练习场和真对局的唯一差别
	ZhangBen.ju_nei_shi_jian = 0.0
	ZhangBen.jing_yan = 0
	# 无冷却（训练营式）：冷却表每帧清空——yu 每帧只对表内条目倒数，clear 即全部就绪
	if _wu_leng_que and _yu != null and is_instance_valid(_yu):
		_yu.zhu_dong_leng_que.clear()


# ---------------------------------------------------------------- 面板 UI

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			_qie_mian_ban()
		elif event.keycode == KEY_ESCAPE and _mian_ban != null and _mian_ban.visible:
			_qie_mian_ban()


func _qie_mian_ban() -> void:
	if _mian_ban == null:
		return
	_mian_ban.visible = not _mian_ban.visible
	if _mian_ban.visible:
		_shua_zhuang_tai()


func _jian_mian_ban() -> void:
	var ceng := CanvasLayer.new()
	ceng.layer = 95
	add_child(ceng)

	# 常驻小按钮：面板关了也能一键再开
	_ru_kou = Button.new()
	_ru_kou.text = "技能练习 (F1)"
	_ru_kou.position = Vector2(12.0, 60.0)
	_ru_kou.size = Vector2(130.0, 36.0)
	_ru_kou.pressed.connect(_qie_mian_ban)
	ceng.add_child(_ru_kou)

	# 无冷却开关（训练营式）：常驻在入口下方，面板关着也能随时切
	_wu_leng_btn = Button.new()
	_wu_leng_btn.text = "无冷却：关"
	_wu_leng_btn.position = Vector2(12.0, 102.0)
	_wu_leng_btn.size = Vector2(130.0, 36.0)
	_wu_leng_btn.pressed.connect(_qie_wu_leng_que)
	ceng.add_child(_wu_leng_btn)

	var bao := PanelContainer.new()
	bao.name = "JiNengMianBan"
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.06, 0.09, 0.13, 0.94)
	ks.set_corner_radius_all(10)
	ks.set_content_margin_all(12.0)
	bao.add_theme_stylebox_override("panel", ks)
	bao.position = Vector2(150.0, 60.0)
	bao.custom_minimum_size = Vector2(MIAN_BAN_KUAN, MIAN_BAN_GAO)
	bao.visible = false
	ceng.add_child(bao)
	_mian_ban = bao

	var lie := VBoxContainer.new()
	lie.add_theme_constant_override("separation", 8)
	bao.add_child(lie)

	var biao := Label.new()
	biao.text = "技能练习 · 点谁装谁（再点=升档/叠层）"
	biao.add_theme_font_size_override(&"font_size", 20)
	biao.add_theme_color_override(&"font_color", Color(1.0, 0.9, 0.5))
	lie.add_child(biao)
	_jie_shao = Label.new()
	_jie_shao.add_theme_font_size_override(&"font_size", 14)
	_jie_shao.add_theme_color_override(&"font_color", Color(0.75, 0.85, 0.95))
	_jie_shao.custom_minimum_size = Vector2(MIAN_BAN_KUAN - 24.0, 22.0)
	_jie_shao.text = "…"
	lie.add_child(_jie_shao)

	var gun := ScrollContainer.new()
	gun.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gun.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lie.add_child(gun)
	var dan := VBoxContainer.new()
	dan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dan.add_theme_constant_override("separation", 4)
	gun.add_child(dan)

	for n in _neng_lie_biao:
		var hang := Button.new()
		hang.alignment = HORIZONTAL_ALIGNMENT_LEFT
		hang.add_theme_font_size_override(&"font_size", 15)
		hang.tooltip_text = n.miao_shu
		hang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hang.pressed.connect(_dian_ji_neng.bind(n))
		dan.add_child(hang)
		_hang_biao[n.bian_hao] = hang

	var an_zu := HBoxContainer.new()
	an_zu.add_theme_constant_override("separation", 8)
	lie.add_child(an_zu)
	for pei in [["清空技能", _qing_kong], ["清空冷却", _qing_leng_que],
			["体型回满", _ti_xing_hui_man], ["回主菜单", _hui_zhu_jie_mian],
			["关闭 (F1)", _qie_mian_ban]]:
		var an := Button.new()
		an.text = pei[0]
		an.custom_minimum_size = Vector2(0, 34)
		an.pressed.connect(pei[1])
		an_zu.add_child(an)
	_shua_zhuang_tai()


func _hui_zhu_jie_mian() -> void:
	# 不写中途存档直接回菜单：练习场的账本改动只活在本次会话里
	get_tree().change_scene_to_file("res://scenes/ZhuJieMian.tscn")


func _shua_zhuang_tai() -> void:
	# 行按钮刷新：名称 + 类型标 + 当前档/层；专属技另加形态名
	for bian in _hang_biao:
		var n := _zhao_neng(bian)
		if n == null:
			continue
		var qian := "【主】" if n.shi_zhu_dong() else "【被】"
		var wei := ""
		if _zhuan_shu_biao.has(bian):
			wei = "◆" + String(_zhuan_shu_biao[bian].ming_zi)
		var du := ZhangBen.dang_qian_zhu_dong_dang(bian) if n.shi_zhu_dong() \
				else ZhangBen.dang_qian_bei_dong_ceng(bian)
		var dan_wen := ""
		if du > 0:
			dan_wen = "  ×%d/%d" % [du, n.zui_da_dang]
		var hang: Button = _hang_biao[bian]
		hang.text = "%s%s%s%s" % [qian, n.ming_zi, dan_wen, ("  " + wei) if wei != "" else ""]
		hang.modulate = Color(1.0, 0.95, 0.6) if du > 0 else Color.WHITE


func _jie_shao_ti_shi(wen: String) -> void:
	if _jie_shao != null:
		_jie_shao.text = wen
	print("[练习场] ", wen)
