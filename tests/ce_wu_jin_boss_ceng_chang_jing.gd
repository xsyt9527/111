extends Node2D
# 批次 48（2026-12-05）无尽 boss 层测试（场景模式，无 Main 依赖，调度器手动喂时间）
#   A 层→boss 映射：5 倍数层是 boss 层；轮换表 鲸鲨→大王乌贼→利维坦 循环（索引 (层号/5−1)%3）；
#     层系数复用船体公式 ×(1+0.25×层号)；基础珍珠掉落表对齐 ZhenZhu 常量；船型轮转不被 boss 层改写
#   B 强制触发：进 boss 层无视乌贼/利维坦等级门槛；boss 优先（船潮整段顺延）；非 boss 层照常；
#     沉船进层（真实递进）后 boss 层再触发
#   C 血量缩放：鲨=鱼种等级×层系数；贼=上限×45×层系数；坦=上限×60×等级档（层档传 0）×层系数
#   D 15 层并存：boss 优先打完 → 猎杀舰照常刷（船型不改写）；层号/横幅照旧；16 层回归普通轮转
#   E 调度挂起：boss 层遭遇挂起乌贼/利维坦/随机事件普通判定；收口后恢复进预警
#   F 奖励口径：boss 层击杀珍珠 = 基础掉落 ×1.5（int 取整）+ 挑战成功横幅
#   G 死亡/脱战：脱战清标记同层重触发（全新个体）；死亡收口清占用不再触发；重进按层重置
#   H 普通局：非无尽不触发 boss 层（塞层号也不触发）；互斥占用基线不变
#   I 源码钉死：映射函数/常量/互斥接线/横幅/血条复用
# 运行：Godot --headless --path . res://tests/ce_wu_jin_boss_ceng_chang_jing.tscn --quit-after 6000
# 纪律：禁用裸 assert()；退出码是唯一门禁语言

const WU_JIN_CHAO := preload("res://scripts/wu_jin_chao.gd")
const WU_ZEI_ZAO_YU := preload("res://scripts/wu_zei_zao_yu.gd")
const LI_WEI_TAN_DIAO_DU := preload("res://scripts/sheng_dan_diao_du.gd")
const SUI_JI_JIAO_BEN := preload("res://scripts/sui_ji_shi_jian.gd")
const CUN_LU_JING := "user://test_wu_jin_boss_ceng_cun.json"


# 假主场景：互斥标志 + 横幅接住 + 无尽造船（仿 Main._sheng_cheng_wu_jin_chuan：真船场景 + 层号注入）
class JiaZhuChang extends Node2D:
	const CHUAN := preload("res://scenes/JiQiChuan.tscn")
	var ji_qi_chuan = null
	var _jing_sha = null
	var _da_wang_wu_zei = null
	var _shen_yuan_li_wei_tan = null
	var _wu_jin_boss_ceng = null  # 批次 48：boss 层占用标志（WuJinChao 注入/收口）
	var wan_jia = null
	var zui_hou_heng_fu := ""
	var chen_hui_diao := Callable()  # 沉船转发钩子（测试注入，仿 Main._on_ji_qi_chuan_bei_ji_bai 无尽分支）
	func _xian_shi_xiao_xi(wen: String) -> void:
		zui_hou_heng_fu = wen
	func _sheng_cheng_wu_jin_chuan(ceng: int) -> void:
		if ji_qi_chuan != null and is_instance_valid(ji_qi_chuan) and ji_qi_chuan.get("si_le") != true:
			return  # 仿 Main：船在场不重复造
		var chuan: JiQiChuan = CHUAN.instantiate()
		chuan.wan_jia = wan_jia
		chuan.chuan_xing = WuJinChao.chuan_xing_for_ceng(ceng)
		chuan.wu_jin_ceng = ceng
		chuan.position = Vector2(0.0, -380.0)
		add_child(chuan)
		ji_qi_chuan = chuan
		chuan.bei_ji_bai.connect(_chuan_chen)
	func _chuan_chen() -> void:
		if chen_hui_diao.is_valid():
			chen_hui_diao.call()


var passed := 0
var failed := 0
var _wan: Yu = null
var _zhu: JiaZhuChang = null
var _lu_bei_fen := ""  # 原存档路径备份（测试完还原）


func _ready() -> void:
	ZhangBen.process_mode = Node.PROCESS_MODE_DISABLED  # 关账本时钟：断言精确数值
	await _pao()
	YinXiang.ting_bgm()
	YinXiang.quan_ting()
	get_tree().paused = true
	print("Results: %d passed, %d failed" % [passed, failed])
	get_tree().create_timer(0.6).timeout.connect(get_tree().quit.bind(1 if failed > 0 else 0), CONNECT_ONE_SHOT)


func _dui(a: bool, ming: String) -> void:
	if a:
		passed += 1
		print("  PASS: " + ming)
	else:
		failed += 1
		print("  FAIL: " + ming)


func _xin_chao() -> Node:
	# 新船潮调度器：手动模式 + 假主场景 + 沉船转发（仿 Main 的无尽分支接线）
	var chao := WU_JIN_CHAO.new()
	chao.shou_dong_mo_shi = true
	chao.wan_jia = _wan
	chao.zhu_chang = _zhu
	add_child(chao)
	_zhu.chen_hui_diao = func() -> void:
		chao.chuan_chen_le()
	return chao


func _xin_wu_zei_tiao_du() -> Node:
	var t := WU_ZEI_ZAO_YU.new()
	t.shou_dong_mo_shi = true
	t.wan_jia = _wan
	t.zhu_chang = _zhu
	add_child(t)
	return t


func _xin_li_wei_tan_tiao_du() -> Node:
	var t := LI_WEI_TAN_DIAO_DU.new()
	t.shou_dong_mo_shi = true
	t.wan_jia = _wan
	t.zhu_chang = _zhu
	add_child(t)
	return t


func _kai(ceng: int, deng: int) -> Node:
	# 开无尽局：胜利态 + 直设层号（模拟推进/跳层）；返回新调度器（旧调度器由调用方先拆树）
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = deng
	ZhangBen.sheng_cun_zhong = true
	ZhangBen.jie_ju = ZhangBen.JieJu.SHENG_LI
	var chao := _xin_chao()
	ZhangBen.kai_shi_wu_jin()
	ZhangBen.wu_jin_ceng = ceng
	return chao


func _jie_boss() -> void:
	# 结算当前 boss 层 boss：直击到败退线（lai_yuan=null → 不带咬击珍珠，diff 断言干净）
	var boss = _zhu._wu_jin_boss_ceng
	if boss != null and is_instance_valid(boss):
		boss.shou_dao_yao_ji(99999.0)


func _pao() -> void:
	# —— 场地：玩家（wudi 免接触伤）+ 假主场景；存档换临时路径（珍珠入账/最高层随打随写）——
	_lu_bei_fen = CunDang.lu_jing
	CunDang.lu_jing = CUN_LU_JING
	CunDang.wu_jin_zui_gao_ceng = 0
	ZhangBen.chong_zhi()
	_wan = load("res://scenes/Yu.tscn").instantiate()
	_wan.position = Vector2(400.0, 400.0)
	_wan.zi_dong_yao_ji = false
	_wan.wudi = true  # 接触伤免疫；死亡走 ZhangBen.shou_shang 直扣不受影响
	_wan._fu_chong_li_chang = true
	add_child(_wan)
	await get_tree().physics_frame
	_wan.scale = _wan._ti_xing_vector()
	_zhu = JiaZhuChang.new()
	_zhu.name = "JiaZhuChang"
	_zhu.wan_jia = _wan
	add_child(_zhu)

	# ================= A：层 → boss 轮换映射（纯函数） =================
	_dui(WuJinChao.boss_zhong_lei_for_ceng(1) == -1, "A1：第 1 层非 boss 层")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(2) == -1, "A2：第 2 层非 boss 层")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(3) == -1, "A3：第 3 层（猎杀舰层）非 boss 层")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(4) == -1, "A4：第 4 层非 boss 层")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(5) == 0, "A5：第 5 层 = 鲸鲨（轮换表头）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(10) == 1, "A6：第 10 层 = 大王乌贼")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(15) == 2, "A7：第 15 层 = 深渊利维坦")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(20) == 0, "A8：第 20 层回轮换表头（鲸鲨）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(25) == 1, "A9：第 25 层 = 大王乌贼（循环）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(30) == 2, "A10：第 30 层 = 利维坦（循环）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(45) == 2, "A11：第 45 层 = 利维坦（9%3 取模稳定）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(50) == 0, "A12：第 50 层 = 鲸鲨（10%3 取模稳定）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(100) == 1, "A13：第 100 层 = 大王乌贼（20%3=2 → (20-1)%3=1）")
	_dui(WuJinChao.boss_zhong_lei_for_ceng(0) == -1 and WuJinChao.boss_zhong_lei_for_ceng(-5) == -1,
			"A14：层号 ≤0 防御口径非 boss 层")
	_dui(absf(WuJinChao.boss_ceng_xue_bei(5) - 2.25) < 0.0001, "A15：boss 层层系数 = ×2.25（复用船体公式）")
	_dui(absf(WuJinChao.boss_ceng_xue_bei(15) - 4.75) < 0.0001, "A16：第 15 层层系数 = ×4.75")
	_dui(absf(WuJinChao.boss_ceng_xue_bei(1) - 1.25) < 0.0001, "A17：第 1 层层系数 = ×1.25")
	_dui(WuJinChao.BOSS_DI_DIAO == [15, 12, 20], "A18：基础珍珠掉落表 = 鲨15/贼12/坦20（对齐 ZhenZhu 常量）")
	_dui(WuJinChao.BOSS_MING == ["鲸鲨", "大王乌贼", "深渊利维坦"], "A19：轮换表顺序钉死（鲨→贼→坦）")
	_dui(WuJinChao.chuan_xing_for_ceng(15) == 4, "A20：boss 层不改写船型轮转（第 15 层仍 = 猎杀舰）")

	# ================= B：进 boss 层强制触发（无视等级门槛）+ F：奖励 ×1.5 =================
	var chao_b := _kai(5, 1)  # Lv.1 起局：乌贼 15 级/利维坦 25 级门槛全部无视
	chao_b.tui_jin(0.1)
	_dui(_zhu._wu_jin_boss_ceng != null and is_instance_valid(_zhu._wu_jin_boss_ceng),
			"B1：第 5 层进层即 boss 降临（强制触发）")
	var boss_b: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(boss_b.yu_zhong.bian_hao == &"fen_yu", "B2：第 5 层轮换表头 = 鲸鲨（无视任何等级门槛）")
	_dui(_zhu.zui_hou_heng_fu == "第 5 层 · boss 层：鲸鲨", "B3：进层横幅「第 X 层 · boss 层：XXX」")
	_dui(boss_b.zhuang_tai == YuNpc.ZhuangTai.ZHUI_ZHU, "B4：强制遭遇入场即追击（不摆巡逻架势）")
	chao_b.tui_jin(99.0)
	_dui(_zhu.ji_qi_chuan == null, "B5：boss 优先——船潮整段顺延不降临")
	var zhen_qian := ZhenZhu.du_shu()
	_jie_boss()
	_dui(_zhu._wu_jin_boss_ceng == null, "B6：击杀收口清 boss 层占用标志")
	_dui(ZhenZhu.du_shu() - zhen_qian == 22, "F1：鲸鲨 boss 层奖励 = 15 ×1.5 = 22 珍珠（int 取整）")
	_dui(_zhu.zui_hou_heng_fu == "boss 层挑战成功！+22 珍珠", "F2：挑战成功横幅（鲸鲨档）")
	ZhangBen.wu_jin_ceng = 10
	chao_b.tui_jin(0.1)
	var zei_b: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(zei_b != null and zei_b.yu_zhong.bian_hao == &"da_wang_wu_zei",
			"B7：第 10 层 = 大王乌贼（Lv.1 无视乌贼 15 级门槛）")
	_dui(_zhu.zui_hou_heng_fu == "第 10 层 · boss 层：大王乌贼", "B8：第 10 层横幅")
	zhen_qian = ZhenZhu.du_shu()
	_jie_boss()
	_dui(ZhenZhu.du_shu() - zhen_qian == 18, "F3：乌贼 boss 层奖励 = 12 ×1.5 = 18 珍珠")
	ZhangBen.wu_jin_ceng = 15
	chao_b.tui_jin(0.1)
	var li_b: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(li_b != null and li_b.yu_zhong.bian_hao == &"shen_yuan_li_wei_tan",
			"B9：第 15 层 = 深渊利维坦（Lv.1 无视 25 级门槛）")
	_dui(_zhu.zui_hou_heng_fu == "第 15 层 · boss 层：深渊利维坦", "B10：第 15 层横幅")
	_dui(li_b.xun_lie_zhong == false, "B11：boss 层利维坦直接开战（不走巡猎遭遇口径）")
	_jie_boss()
	ZhangBen.wu_jin_ceng = 6
	chao_b.tui_jin(0.1)
	_dui(_zhu._wu_jin_boss_ceng == null, "B12：非 5 倍数层不触发 boss 遭遇")
	chao_b.tui_jin(3.1)
	_dui(_zhu.ji_qi_chuan != null and _zhu.ji_qi_chuan.chuan_xing == WuJinChao.chuan_xing_for_ceng(6),
			"B13：非 boss 层船潮照常降临（层 6 原船型）")
	_zhu.ji_qi_chuan.shou_dao_yao_ji(99999.0)
	await get_tree().create_timer(2.15).timeout
	_dui(ZhangBen.wu_jin_ceng == 7, "B14：沉船进层（真实递进）到层 7")
	chao_b.queue_free()
	_zhu.chen_hui_diao = Callable()
	await get_tree().process_frame

	# ================= C：血量按层系数缩放 =================
	var chao_c := _kai(5, 1)
	chao_c.tui_jin(0.1)
	var sha_c: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(sha_c != null and absf(sha_c.tixing - 10.0 * 2.25) < 0.0001,
			"C1：第 5 层鲸鲨体型 = 鱼种等级 10 ×2.25（血/伤全随体型口径）")
	_jie_boss()
	ZhangBen.wu_jin_ceng = 10
	ZhangBen.deng_ji = 20
	chao_c.tui_jin(0.1)
	var zei_c: YuNpc = _zhu._wu_jin_boss_ceng
	var shang_xian_c := ZhangBen.ti_xing_shang_xian()
	_dui(zei_c != null and absf(zei_c.tixing - shang_xian_c * 45.0 * 3.5) < 0.0001,
			"C2：第 10 层乌贼血池 = 上限 ×45 ×3.5（现有公式 ×层系数）")
	_jie_boss()
	ZhangBen.wu_jin_ceng = 15
	ZhangBen.deng_ji = 1
	chao_c.tui_jin(0.1)
	var li_c: YuNpc = _zhu._wu_jin_boss_ceng
	var shang_xian_1 := ZhangBen.ti_xing_shang_xian()
	_dui(li_c != null and absf(li_c.tixing - shang_xian_1 * 60.0 * 4.75) < 0.0001,
			"C3：第 15 层利维坦血池 = 上限 ×60 ×4.75（层档传 0 防双重缩放）")
	_dui(li_c != null and absf(li_c.tixing_chu_shi - li_c.tixing) < 0.0001,
			"C4：boss 血池口径 tixing_chu_shi 与 tixing 同步快照")
	_jie_boss()
	ZhangBen.wu_jin_ceng = 20
	chao_c.tui_jin(0.1)
	var sha_c2: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(sha_c2 != null and absf(sha_c2.tixing - 10.0 * 6.0) < 0.0001,
			"C5：第 20 层鲸鲨体型 = 10 ×6.0（层系数随层走）")
	chao_c.queue_free()
	await get_tree().process_frame

	# ================= D：15 层「boss 层 ∩ 猎杀舰层」并存口径 =================
	var chao_d := _kai(15, 1)
	chao_d.tui_jin(0.1)
	_dui(_zhu._wu_jin_boss_ceng != null, "D1：第 15 层 boss 降临（利维坦）")
	chao_d.tui_jin(99.0)
	_dui(_zhu.ji_qi_chuan == null, "D2：boss 优先——猎杀舰层也先打 boss（船潮顺延）")
	var zhen_qian_d := ZhenZhu.du_shu()
	_jie_boss()
	_dui(ZhenZhu.du_shu() - zhen_qian_d == 30, "F4：利维坦 boss 层奖励 = 20 ×1.5 = 30 珍珠")
	_dui(_zhu.zui_hou_heng_fu == "boss 层挑战成功！+30 珍珠", "F5：挑战成功横幅（利维坦档）")
	chao_d.tui_jin(3.1)
	_dui(_zhu.ji_qi_chuan != null and _zhu.ji_qi_chuan.chuan_xing == 4,
			"D3：boss 收口后猎杀舰照常刷（第 15 层船型不改写）")
	_dui(_zhu.zui_hou_heng_fu == "无尽第 15 层：猎杀舰再临！", "D4：船潮层横幅照旧")
	_dui(_zhu.ji_qi_chuan.wu_jin_ceng == 15, "D5：船体层号照常注入（船成长不受 boss 层影响）")
	_zhu.ji_qi_chuan.shou_dao_yao_ji(99999.0)
	await get_tree().create_timer(2.15).timeout
	chao_d.tui_jin(3.1)
	_dui(_zhu.ji_qi_chuan != null and _zhu.ji_qi_chuan.chuan_xing == WuJinChao.chuan_xing_for_ceng(16),
			"D6：第 16 层回归普通船型轮转（boss 层不留痕）")
	if _zhu.ji_qi_chuan != null and is_instance_valid(_zhu.ji_qi_chuan):
		_zhu.ji_qi_chuan.free()  # 测试清场：拆掉第 16 层船（活船残留会污染后续组互斥断言）
	_zhu.ji_qi_chuan = null
	chao_d.queue_free()
	_zhu.chen_hui_diao = Callable()
	await get_tree().process_frame

	# ================= E：遭遇调度挂起/恢复 =================
	var chao_e := _kai(10, 20)  # Lv.20：乌贼门槛过线，恢复后判定可走通
	var wu_zei_e := _xin_wu_zei_tiao_du()
	wu_zei_e.shou_dong_zhao_huan = true
	wu_zei_e._ji_shi_miao = 9999.0
	var li_e := _xin_li_wei_tan_tiao_du()
	li_e.shou_dong_zhao_huan = true
	li_e._pan_ding_ji_shi = 9999.0
	chao_e.tui_jin(0.1)
	_dui(_zhu._wu_jin_boss_ceng != null, "E1：第 10 层 boss 层遭遇进行中")
	wu_zei_e.tui_jin(9999.0)
	_dui(wu_zei_e.zhuang_tai == wu_zei_e.ZhuangTai.KONG_XIAN, "E2：乌贼调度普通判定挂起（空手）")
	li_e.tui_jin(9999.0)
	_dui(li_e.zhuang_tai == li_e.ZhuangTai.KONG_XIAN, "E3：利维坦调度普通判定挂起（空手）")
	_dui(wu_zei_e.zai_zhan_dou_zhong(), "E4：乌贼互斥判据认 boss 层占用")
	_dui(li_e.zai_zhan_dou_zhong(), "E5：利维坦互斥判据认 boss 层占用")
	var shi_e := SUI_JI_JIAO_BEN.new()
	shi_e.zhu_chang = _zhu
	_dui(shi_e.zai_zhan_dou_zhong(), "E6：随机事件判据认 boss 层占用（互斥双向扩展）")
	shi_e.free()
	_jie_boss()
	wu_zei_e.tui_jin(9999.0)
	_dui(wu_zei_e.zhuang_tai == wu_zei_e.ZhuangTai.YU_JING, "E7：boss 收口后乌贼判定恢复（进预警）")
	li_e.tui_jin(9999.0)
	_dui(li_e.zhuang_tai == li_e.ZhuangTai.YU_JING, "E8：boss 收口后利维坦判定恢复（进预警）")
	chao_e.queue_free()
	wu_zei_e.queue_free()
	li_e.queue_free()
	await get_tree().process_frame

	# ================= G：死亡/脱战后同层重触发 =================
	var chao_g := _kai(10, 1)
	chao_g.tui_jin(0.1)
	var zei_g1: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(zei_g1 != null, "G1：第 10 层 boss 层遭遇进行中（脱战口径前置）")
	zei_g1.you_zou()  # 乌贼 20 秒不见口径：脱战
	_dui(_zhu._wu_jin_boss_ceng == null, "G2：脱战清 boss 层占用（标记按层重置）")
	chao_g.tui_jin(0.1)
	var zei_g2: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(zei_g2 != null and zei_g2 != zei_g1 and is_instance_valid(zei_g2),
			"G3：脱战后同层重触发——全新个体再降临")
	_jie_boss()
	ZhangBen.wu_jin_ceng = 15
	chao_g.tui_jin(0.1)
	var li_g1: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(li_g1 != null and li_g1.yu_zhong.bian_hao == &"shen_yuan_li_wei_tan",
			"G4：第 15 层利维坦降临（利维坦脱战口径前置）")
	li_g1.you_zou()
	_dui(_zhu._wu_jin_boss_ceng == null, "G5：利维坦脱战清占用")
	chao_g.tui_jin(0.1)
	var li_g2: YuNpc = _zhu._wu_jin_boss_ceng
	_dui(li_g2 != null and li_g2 != li_g1, "G6：利维坦脱战后同层重触发")
	_jie_boss()
	ZhangBen.dang_qian_ti_xing = 0.5
	ZhangBen.fu_huo_yi_yong = true  # 批次 77：真档已购浴血重生会原地复活拦致死口，按本局已用屏蔽，不碰真档
	ZhangBen.shou_shang(1.0)
	_dui(ZhangBen.jie_ju == ZhangBen.JieJu.SI_WANG, "G7：死亡改写 SI_WANG（原口径）")
	_dui(_zhu._wu_jin_boss_ceng == null, "G8：死亡收口清 boss 层占用")
	chao_g.tui_jin(99.0)
	_dui(_zhu._wu_jin_boss_ceng == null and _zhu.ji_qi_chuan == null,
			"G9：死亡后不再触发 boss/船潮（SI_WANG 守门）")
	ZhangBen.fu_huo_yi_yong = false  # 屏蔽还原：后续段不再有致死口
	await get_tree().create_timer(1.4).timeout
	var zhong_ju_g := _zhu.get_node_or_null("WuJinJieJu")
	if zhong_ju_g != null:
		zhong_ju_g.free()
	get_tree().paused = false
	chao_g.queue_free()
	await get_tree().process_frame
	var chao_g2 := _kai(5, 1)
	chao_g2.tui_jin(0.1)
	_dui(_zhu._wu_jin_boss_ceng != null, "G10：重进无尽后 boss 层再触发（标记按层重置，从零起算）")
	chao_g2.queue_free()
	await get_tree().process_frame

	# ================= H：普通局（非无尽）不受影响 =================
	ZhangBen.chong_zhi()
	var chao_h := _xin_chao()
	chao_h.tui_jin(99.0)
	_dui(_zhu._wu_jin_boss_ceng == null and _zhu.ji_qi_chuan == null, "H1：普通局不触发 boss 层/船潮")
	ZhangBen.wu_jin_ceng = 5  # 塞 boss 层号但无尽没开
	chao_h.tui_jin(99.0)
	_dui(_zhu._wu_jin_boss_ceng == null and _zhu.ji_qi_chuan == null, "H2：非无尽塞 boss 层号也不触发")
	_dui(chao_h.zai_bei_zhan_yong() == false, "H3：互斥占用基线不变（无 boss 层占用）")
	chao_h.queue_free()
	await get_tree().process_frame

	# ================= I：源码钉死 =================
	var chao_wen := FileAccess.get_file_as_string("res://scripts/wu_jin_chao.gd")
	_dui(chao_wen.contains("static func boss_zhong_lei_for_ceng"), "I1：层→boss 轮换映射函数钉死")
	_dui(chao_wen.contains("const BOSS_CENG_ZHOU_QI := 5"), "I2：每 5 层 boss 层钉死")
	_dui(chao_wen.contains("const BOSS_JIANG_BEI := 1.5"), "I3：奖励加成 ×1.5 钉死")
	_dui(chao_wen.contains("第 %d 层 · boss 层：%s"), "I4：进 boss 层横幅钉死")
	_dui(chao_wen.contains("boss 层挑战成功"), "I5：挑战成功横幅钉死")
	_dui(chao_wen.contains("_wu_jin_boss_ceng"), "I6：boss 层占用标志钉死")
	_dui(chao_wen.contains("static func boss_ceng_xue_bei"), "I7：层系数复用船体公式钉死")
	_dui(FileAccess.get_file_as_string("res://scripts/wu_zei_zao_yu.gd").contains("_wu_jin_boss_ceng"),
			"I8：乌贼调度互斥接线钉死")
	_dui(FileAccess.get_file_as_string("res://scripts/sheng_dan_diao_du.gd").contains("_wu_jin_boss_ceng"),
			"I9：利维坦调度互斥接线钉死")
	_dui(FileAccess.get_file_as_string("res://scripts/sui_ji_shi_jian.gd").contains("_wu_jin_boss_ceng"),
			"I10：随机事件互斥接线钉死")
	var main_wen := FileAccess.get_file_as_string("res://scripts/main.gd")
	_dui(main_wen.contains("var _wu_jin_boss_ceng"), "I11：Main boss 层收口字段钉死（批次80 仍是 Main 状态板字段）")
	# 批次 80 分权：boss 血条复用接线（you_boss_ceng）挪进 HUD 管家 hud_guan.gd
	var hud_wen := FileAccess.get_file_as_string("res://scripts/zhu_chang_ku/hud_guan.gd")
	_dui(hud_wen.contains("you_boss_ceng"), "I12：boss 血条复用接线钉死——批次80 实现在 hud_guan.gd")

	# —— 还原：存档路径 + 临时档删除（下一轮门禁从头记）——
	ZhangBen.chong_zhi()
	CunDang.lu_jing = _lu_bei_fen
	var quan_lu := ProjectSettings.globalize_path(CUN_LU_JING)
	if FileAccess.file_exists(CUN_LU_JING):
		DirAccess.remove_absolute(quan_lu)
