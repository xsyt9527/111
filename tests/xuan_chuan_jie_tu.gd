extends Node2D
# 宣传截图场景（临时测试资产，不进门禁名单）：带窗口实跑游戏，摆 12 个宣传点逐张落盘 PNG。
# 复用 pi_ci62_xun_jian 的截图与换景手法；账本/刷鱼/boss/隐藏技全部直调 API 摆拍，不傻等自然游玩。
# 产物：D:/新游戏001/jie_tu/xuanchuan_*.png（1600×900）
# 运行：Godot --path . res://tests/xuan_chuan_jie_tu.tscn --quit-after 6000（兜底）

const SHU_CHU_MU := "D:/新游戏001/jie_tu"
const CHUANG_KUAN := 1600
const CHUANG_GAO := 900
const LIN_SHI_DANG := "user://xuanchuan_jie_tu_linshi_cundang.json"

const ZHU_JIE_CHANGJING := preload("res://scenes/ZhuJieMian.tscn")
const ZHU_CHANG_CHANGJING := preload("res://scenes/Main.tscn")
const TU_JIAN_CHANGJING := preload("res://scenes/TuJian.tscn")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const WU_ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const WU_ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const QI_YU := preload("res://data/yuzhong/qi_yu.tres")
const QIAN_XI_JIAO_BEN := preload("res://scripts/shi_jian_qian_xi.gd")

var yu = null  # RenWuBan 追踪箭头读 current_scene.yu 找玩家（随场切换更新）
var _zhen_dang_lu := ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHU_CHU_MU)
	DisplayServer.window_set_size(Vector2i(CHUANG_KUAN, CHUANG_GAO))
	DisplayServer.window_set_position(
			(DisplayServer.screen_get_size() - Vector2i(CHUANG_KUAN, CHUANG_GAO)) / 2)
	await get_tree().process_frame
	_zhen_dang_lu = CunDang.lu_jing
	CunDang.lu_jing = LIN_SHI_DANG  # 存档隔离：所有写盘落临时文件，不碰真实存档
	CunDang.qing_chu_zhong_tu()
	CunDang.sheng_li_ci_shu = 1  # 跳首局教学时间轴

	# —— 1 主界面（等氛围层动画起来再截）——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie: CanvasLayer = ZHU_JIE_CHANGJING.instantiate()
	add_child(zhu_jie)
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_01_zhu_jie_mian.png")
	zhu_jie.queue_free()
	await get_tree().process_frame

	# —— 2 局内开局（小鱼 + 鱼群 + HUD）——
	CunDang.qing_chu_zhong_tu()
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 2
	var zhu_chang = ZHU_CHANG_CHANGJING.instantiate()
	add_child(zhu_chang)
	yu = zhu_chang.get("yu")
	yu.zi_dong_yao_ji = false
	yu.wudi = true
	_duan_kai_heng_fu(zhu_chang)  # 03 补拍：NPC 互吃触发连击/任务横幅会挡住主体
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_02_ju_nei_kai_ju.png")

	# —— 3 吞鱼成长对比（同场拉高等级：体型反差 + 周围一群小鱼）——
	ZhangBen.deng_ji = 22
	ZhangBen.dang_qian_ti_xing = 22.0
	yu.scale = yu._ti_xing_vector()
	for i in 6:
		_zao_xiao_yu(zhu_chang, yu.global_position
				+ Vector2(240.0 + 70.0 * float(i), -300.0 + 110.0 * float(i % 4)), 2.0 + float(i % 3))
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_03_cheng_zhang_dui_bi.png")
	_shou_chang(zhu_chang)

	# —— 4 进化形态面板（Lv.6 三选一自动弹）——
	CunDang.qing_chu_zhong_tu()
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 6
	var zhu_er = ZHU_CHANG_CHANGJING.instantiate()
	add_child(zhu_er)
	yu = zhu_er.get("yu")
	yu.zi_dong_yao_ji = false
	yu.wudi = true
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_04_jin_hua_mian_ban.png")
	_shou_chang(zhu_er)

	# —— 5 打 boss：大王乌贼（血条缺口 + 韧性条）——
	CunDang.qing_chu_zhong_tu()
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 30
	ZhangBen.dang_qian_ti_xing = 30.0
	ZhangBen.dang_qian_jin_hua = JinHuaKu.zhao(JinHuaKu.quan_bu()[0].bian_hao)  # 免进化弹窗
	var zhu_san = ZHU_CHANG_CHANGJING.instantiate()
	add_child(zhu_san)
	yu = zhu_san.get("yu")
	yu.zi_dong_yao_ji = false
	yu.wudi = true
	yu._fu_chong_li_chang = true
	var zei = _zao_wu_zei(zhu_san, yu.global_position + Vector2(680.0, -120.0))
	zei.tixing = zei.tixing_chu_shi * 0.55  # 打到中段：血条肉眼可见缺口
	zhu_san.set("_da_wang_wu_zei", zei)
	RenWuBan.zai_chang_bian(&"wu_zei", true, zei)
	await get_tree().create_timer(1.3).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_05_da_wang_wu_zei.png")

	# —— 6 打机械船（船降临 + 炮击 + Boss 血条 + 决战横幅）——
	zei.queue_free()
	await get_tree().process_frame
	zhu_san.set("_da_wang_wu_zei", null)
	RenWuBan.zai_chang_bian(&"wu_zei", false)
	ZhangBen.kai_shi_ren_lei_zhan()  # 广播进人类战：降临机械船 + 横幅
	await get_tree().create_timer(2.6).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_06_ji_qi_chuan.png")
	_shou_chang(zhu_san)

	# —— 7 隐藏技·奇点坍缩（深紫黑全屏色层 + 黑洞吸鱼）——
	CunDang.qing_chu_zhong_tu()
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 60
	ZhangBen.dang_qian_ti_xing = 60.0
	ZhangBen.dang_qian_jin_hua = JinHuaKu.zhao(JinHuaKu.quan_bu()[0].bian_hao)
	var zhu_si = ZHU_CHANG_CHANGJING.instantiate()
	add_child(zhu_si)
	yu = zhu_si.get("yu")
	yu.zi_dong_yao_ji = false
	yu.wudi = true
	yu._fu_chong_li_chang = true
	for i in 4:
		_zao_xiao_yu(zhu_si, yu.global_position
				+ Vector2(200.0 + 160.0 * float(i), -220.0 + 140.0 * float(i % 3)), 220.0)
	var qi_dian: NengLi = NengLiKu.zhao(&"qi_dian_tan_suo")
	_zhuang_zhu_dong(qi_dian)
	print("qi_dian_fang_chu=%s" % yu.shi_fang_zhu_dong(qi_dian))
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_07_qi_dian_tan_suo.png")
	await get_tree().create_timer(2.6).timeout  # 等奇点收场

	# —— 8 大招·陨星海啸（红橙色层 + 流星 + 海啸冲击波横贯）——
	var hai_xiao: NengLi = NengLiKu.zhao(&"yun_xing_hai_xiao")
	_zhuang_zhu_dong(hai_xiao)
	print("hai_xiao_fang_chu=%s" % yu.shi_fang_zhu_dong(hai_xiao))
	await get_tree().create_timer(1.5).timeout  # 流星错峰 + 1.4 秒海啸波过屏
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_08_yun_xing_hai_xiao.png")
	_shou_chang(zhu_si)

	# —— 9 图鉴（鱼页）——
	CunDang.qing_chu_zhong_tu()
	var tu_jian: CanvasLayer = TU_JIAN_CHANGJING.instantiate()
	add_child(tu_jian)
	await get_tree().create_timer(0.6).timeout
	tu_jian.call(&"_qie_huan", &"yu")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_09_tu_jian_yu.png")
	tu_jian.queue_free()
	await get_tree().process_frame

	# —— 10 任务追踪箭头（屏缘箭头 + 距离小字 + 任务板）——
	CunDang.qing_chu_zhong_tu()
	ZhangBen.chong_zhi()
	ZhangBen.deng_ji = 12
	ZhangBen.dang_qian_ti_xing = 12.0
	ZhangBen.dang_qian_jin_hua = JinHuaKu.zhao(JinHuaKu.quan_bu()[0].bian_hao)
	var zhu_wu = ZHU_CHANG_CHANGJING.instantiate()
	add_child(zhu_wu)
	yu = zhu_wu.get("yu")
	yu.zi_dong_yao_ji = false
	yu.wudi = true
	_duan_kai_heng_fu(zhu_wu)  # 10 补拍：防连击横幅盖住箭头卖点的画面中心
	await get_tree().create_timer(1.0).timeout
	zhu_wu.call("_sheng_cheng_jing_sha")  # 祭坛首领：自带任务依赖放行 + 箭头实体引用
	var jing_sha = zhu_wu.get("_jing_sha")
	jing_sha.ai_kai_qi = false
	jing_sha.sudu = 0.0
	jing_sha.global_position = yu.global_position + Vector2(1250.0, -700.0)  # 屏外远处
	var mo_ban := {}
	for mo in RenWuBan.MO_BAN_CHI:
		if StringName(mo.get("yi_lai", &"")) == &"jing_sha":
			mo_ban = mo
			break
	if not mo_ban.is_empty():
		RenWuBan.ren_wu_zu.append(RenWuBan._jian_ren_wu(mo_ban))  # 手动上板一条「击杀鲸鲨」
		RenWuBan._shua_xin_hud()
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_10_ren_wu_zhi_jian.png")

	# —— 11 迁徙大军（两波鱼横穿屏面）——
	var qian_xi = QIAN_XI_JIAO_BEN.new()
	qian_xi.wan_jia = yu
	qian_xi.cong_zuo = true
	zhu_wu.add_child(qian_xi)
	qian_xi.shua_yi_bo()
	qian_xi.shua_yi_bo()
	await get_tree().create_timer(2.8).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_11_qian_xi_da_jun.png")
	_shou_chang(zhu_wu)

	# —— 12 每日挑战面板 ——
	CunDang.qing_chu_zhong_tu()
	var zhu_jie_er: CanvasLayer = ZHU_JIE_CHANGJING.instantiate()
	add_child(zhu_jie_er)
	await get_tree().create_timer(0.6).timeout
	zhu_jie_er.call(&"_da_kai_mei_ri_mian_ban")
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	_jie_tu(SHU_CHU_MU + "/xuanchuan_12_mei_ri_tiao_zhan.png")
	zhu_jie_er.queue_free()
	await get_tree().process_frame

	CunDang.lu_jing = _zhen_dang_lu
	print("xuan_chuan_jie_tu_wan_bi")
	get_tree().quit(0)


# ---------- 摆拍辅助 ----------

func _duan_kai_heng_fu(zhu_chang: Node) -> void:
	# 测试场景内临时断开连击/任务完成横幅链路（仅改运行时连接，产品代码零改动）
	var lian_tou := Callable(zhu_chang, "_on_lian_dang_wei_sheng_ji")
	if LianJi.dang_wei_sheng_ji.is_connected(lian_tou):
		LianJi.dang_wei_sheng_ji.disconnect(lian_tou)
	var ren_tou := Callable(zhu_chang, "_on_ren_wu_wan_cheng")
	if RenWuBan.ren_wu_wan_cheng.is_connected(ren_tou):
		RenWuBan.ren_wu_wan_cheng.disconnect(ren_tou)


func _zhuang_zhu_dong(neng: NengLi) -> void:
	# 直接入账主动：等同账本装配（测试省掉弹窗流程，与 ce_yin_cang_ji_chang_jing 同口径）
	ZhangBen.zhu_dong_zu.append(neng)
	ZhangBen.zhu_dong_dang[neng.bian_hao] = 1


func _zao_xiao_yu(mu_biao: Node2D, wei: Vector2, ti: float) -> Node:
	# 造一条定身小鱼摆拍（与 ce_yin_cang_ji_chang_jing._zao_yu 同手法）
	var npc = YU_NPC_CHANGJING.instantiate()
	npc.yu_zhong = QI_YU
	npc.sudu = 0.0
	npc.ai_kai_qi = false
	mu_biao.add_child(npc)
	npc.global_position = wei
	npc.tixing = ti
	npc._ying_she_ti_xing()
	return npc


func _zao_wu_zei(mu_biao: Node2D, wei: Vector2) -> Node:
	# 直造一只大王乌贼 boss（与 ce_wu_zei_chang_jing._xin_wu_zei 同手法，AI 开启追咬玩家）
	var zei = YU_NPC_CHANGJING.instantiate()
	zei.set_script(WU_ZEI_JIAO_BEN)
	zei.yu_zhong = WU_ZEI_YU_ZHONG
	zei.wan_jia = yu
	zei.zai_ru_ti_xing(WU_ZEI_JIAO_BEN.chu_sheng_xue(ZhangBen.ti_xing_shang_xian()), 15, 0)
	mu_biao.add_child(zei)
	zei.global_position = wei
	return zei


func _shou_chang(zhu_chang: Node) -> void:
	# 换景收口：拆场 + 解冻 + 关任务板 HUD（防弹窗暂停拖进下一景）
	zhu_chang.queue_free()
	yu = null
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	RenWuBan.guan_bi()


func _jie_tu(lu_jing: String) -> void:
	var tu := get_viewport().get_texture().get_image()
	if tu == null:
		push_error("截图取像失败: " + lu_jing)
		return
	tu.convert(Image.FORMAT_RGBA8)  # hdr_2d 开启时取到浮点格式，转 8bit 再落盘
	var cuo := tu.save_png(lu_jing)
	print("jie_tu %s cuo_wu=%d" % [lu_jing, cuo])
