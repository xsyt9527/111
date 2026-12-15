class_name ZaoYuBianPai
extends RefCounted
# 遭遇编排（批次 80，2026-12-14 从 main.gd 分权）：鲸鲨祭坛首领、机械船三波/无尽船潮、
# 胜负结局收放——「生成谁、谁沉了之后世界怎么变」的编排逻辑归这里。
# 遭遇状态（ji_qi_chuan/_jing_sha/_da_wang_wu_zei/_wu_jin_boss_ceng/_wu_jin_chao）留在 main：
# 它们是全部调度器（随机事件/乌贼/利维坦/船潮）鸭子类型读写的公共棋盘，main 就是战场实体。
# RefCounted 组件：main 声明成员即实例化，_init 注入 zhu_chang；节点操作走 zhu_chang。

var zhu_chang: Node2D = null  # 反向引用主场景（main.gd 在 _init 注入）

const JI_QI_CHUAN_CHANGJING := preload("res://scenes/JiQiChuan.tscn")  # 人类战 Boss 蓝图
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")  # 鱼骨架：首领也用同一套
const FEN_YU := preload("res://data/yuzhong/fen_yu.tres")  # 鲸鲨鱼种（shi_boss = true）
const BOOS_CHU_SHENG_DIAN := Vector2(3440.0, 1920.0)  # 东南 · 远古祭坛地宫中心
const BOOS_XUN_LUO_DIAN := [
	Vector2(3000.0, 1750.0),  # 东南房间 8 内：左上
	Vector2(3850.0, 1750.0),  # 右上
	Vector2(3850.0, 2100.0),  # 右下
	Vector2(3000.0, 2100.0),  # 左下
]  # 首领只在东南祭坛房间内巡逻，不再跨九格


func sheng_cheng_jing_sha() -> void:
	# 祭坛首领：和普通鱼共用 YuNpc 场景，靠鱼种表的 shi_boss 标记身份
	# 四处巡逻、不随鱼群刷新、不被出屏回收——玩家得在地图上找它（或等它巡过来）
	var jing_sha: YuNpc = YU_NPC_CHANGJING.instantiate()
	jing_sha.yu_zhong = FEN_YU
	jing_sha.zai_ru_ti_xing(25.0, 20, 0, -1.0, false)  # 批次 89（用户拍板「鲸鲨太小太弱」）：Boss 化强化——体型 25/隐藏等级 20（鱼种表 dengji=10 只作图鉴/轮换口径）
	jing_sha.position = BOOS_CHU_SHENG_DIAN
	jing_sha.xun_luo_dian.assign(BOOS_XUN_LUO_DIAN)  # 四个巡逻点：注入给首领 AI
	jing_sha.sudu = 60.0  # 巡逻游得慢：玩家能绕到它侧面；追击速度另算（YuNpc 常量）
	# TASK-021：首领只在自己房间索敌/追击，禁止跨房贴脸
	jing_sha.xian_ding_qu = HaiTu.fang_jian_qu(8)
	zhu_chang.add_child(jing_sha)
	zhu_chang._jing_sha = jing_sha
	jing_sha.bei_ji_bai.connect(jing_sha_bei_ji_bai)
	# 批次69：鲸鲨开局常驻祭坛 → 任务板放行「击杀鲸鲨」依赖（在场即可上板）
	var ren_wu69 := zhu_chang.get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"jing_sha", true, jing_sha)  # 批次72：携带实体引用供追踪箭头
	# 开局不再放全屏漩涡门（用户拍板：进游戏的开场特效没必要）；首领已固定盘踞东南房间


func jing_sha_bei_ji_bai() -> void:
	# 鲸鲨 = 普通世界首领（2026-11-29 三次遭遇重做：不再联动「提前开战」）
	zhu_chang._jing_sha = null
	# 批次 40：任务板「击杀鲸鲨」事件（不在树时静默跳过）
	var ren_wu_guan := zhu_chang.get_node_or_null("/root/RenWuBan")
	if ren_wu_guan != null:
		ren_wu_guan.ji_sha_jing_sha()
		# 批次69：鲸鲨退场撤回依赖——死后不再抽「击杀鲸鲨」任务（防死局任务挂着）
		if ren_wu_guan.has_method("zai_chang_bian"):
			ren_wu_guan.zai_chang_bian(&"jing_sha", false)
	# 批次 39：鲸鲨击杀必掉大额珍珠（boss 掉落线；珍珠系统不在树时静默跳过）
	var zhen := zhu_chang.get_node_or_null("/root/ZhenZhu")
	if zhen != null:
		zhen.bi_diao(zhen.JING_SHA_DI_DIAO)
		zhu_chang._xian_shi_xiao_xi("鲸鲨败退！它的领地归你了，掉落 %d 颗珍珠" % zhen.JING_SHA_DI_DIAO)
	else:
		zhu_chang._xian_shi_xiao_xi("鲸鲨败退！它的领地归你了")


func sheng_ji_zao_yu(_xin_deng_ji: int) -> void:
	# 三次遭遇触发器：每次升级检测体型门槛——达标且当前无船 → 降临下一艘
	if is_instance_valid(zhu_chang.ji_qi_chuan):
		return
	if ZhangBen.chuan_zao_yu_ke_qi():
		ZhangBen.kai_shi_ren_lei_zhan()  # 广播 jie_duan_gai_bian → jie_duan_gai_bian_ying


func jie_duan_gai_bian_ying(xin_jie_duan: int) -> void:
	# 账本宣布进入人类战：直接降临机械船
	if xin_jie_duan == ZhangBen.JieDuan.REN_LEI_ZHAN:
		sheng_cheng_ji_qi_chuan()
		# 批次 22：降临不再瞬拍取景 + reset_smoothing——相机从探索取景平滑过渡到
		# 战区取景（船刷在玩家上方 380px，中点只偏上半屏，平滑追一瞬即到位，不跳）
		YinXiang.fang(&"jing_bao")
		zhu_chang._xian_shi_xiao_xi("%s逼近！" % JiQiChuan.CHUAN_XING_MING[
				mini(ZhangBen.yi_chen_chuan, JiQiChuan.CHUAN_XING_MING.size() - 1)])


func sheng_cheng_ji_qi_chuan() -> void:
	# 只在玩家上方生成一次；重复调用不会叠出两条船
	var yu: Yu = zhu_chang.yu
	var yu_qun: YuQun = zhu_chang.yu_qun
	if is_instance_valid(zhu_chang.ji_qi_chuan):
		return
	# 机器船降临 = 决战期开始：通知鱼群停刷，存量 NPC 保持原样（2026-11-02 拍板）
	yu_qun.ting_zhi_shua_xin()
	var ji_qi_chuan: JiQiChuan = JI_QI_CHUAN_CHANGJING.instantiate()
	ji_qi_chuan.wan_jia = yu  # 注入玩家：船不靠组名找人，测试也好塞假玩家
	# 三次遭遇（2026-11-29，批次 30 加第五艘）：船型按已沉船数递进
	# （0 鱼叉船 / 1 渔网机械船 / 2 导弹战舰 / 3 航母 / 4 猎杀舰）
	# 血量/招式/主题色全在 JiQiChuan 的船型档案里；编排层不写第二份配置
	ji_qi_chuan.chuan_xing = mini(ZhangBen.yi_chen_chuan, JiQiChuan.CHUAN_XING_XUE.size() - 1)
	# 批次18：血量不在编排层覆写——_ready() 按船型档案 × cheng_zhang_bei_lv()（降临时刻世界时间）定死，
	# Boss 血条等 UI 直接读 ji_qi_chuan.zui_da_xue 即可
	# 鲸鲨还活着：船降临后先打它 8~10 秒（玩家咬船会立刻转仇）
	var jing_sha = zhu_chang._jing_sha  # 无类型接：freed 守卫口径与原实现一致
	ji_qi_chuan.jing_sha = jing_sha if jing_sha != null and is_instance_valid(jing_sha) and not jing_sha.si_le else null
	# 批次19：直接刷在玩家身边（上方 380px），不再远点降临；入位后仍按悬停高度跟随
	ji_qi_chuan.position = yu.global_position + Vector2(0.0, -380.0)
	zhu_chang.add_child(ji_qi_chuan)
	zhu_chang.ji_qi_chuan = ji_qi_chuan
	ji_qi_chuan.bei_ji_bai.connect(ji_qi_chuan_bei_ji_bai)
	YinXiang.bo_bgm(&"jue_zhan")  # 决战曲：船降临即换，胜利/失败进结算页再切回深海摇篮
	# 批次69：机械船进场 → 任务板放行「击沉机械船」依赖
	var ren_wu69 := zhu_chang.get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"xie_chuan", true, ji_qi_chuan)  # 批次72：携带实体引用供追踪箭头


func ji_qi_chuan_bei_ji_bai() -> void:
	# 船沉了（2026-11-29 三次遭遇 + 批次 16 终局航母 + 批次 30 第五艘猎杀舰 + 批次 38 无尽船潮）：
	# 无尽船 → 不走结局链：击沉计数/进层由 WuJinChao 收口，鱼群复刷 + 探索曲照常
	# 前四艘 → 沉船奖励（+3 级）、回正常生态、恢复刷鱼、决战曲切回探索曲
	# 最后一艘（猎杀舰，批次 30 顺延）→ 延后给奖励，先走胜利结局画面（JieJuYanChu），关闭时再补
	# 批次 40：任务板「击沉机械船」事件（无尽船潮也算击沉；不在树时静默跳过）
	var ren_wu_guan := zhu_chang.get_node_or_null("/root/RenWuBan")
	if ren_wu_guan != null:
		ren_wu_guan.ji_chen_chuan()
		# 批次69：船沉撤回依赖——下一艘降临前不再抽「击沉机械船」任务
		if ren_wu_guan.has_method("zai_chang_bian"):
			ren_wu_guan.zai_chang_bian(&"xie_chuan", false)
	var yu_qun: YuQun = zhu_chang.yu_qun
	if ZhangBen.wu_jin_zhong and zhu_chang._wu_jin_chao != null:
		yu_qun.hui_fu_shua_xin()
		YinXiang.bo_bgm(&"tan_suo")
		zhu_chang._wu_jin_chao.chuan_chen_le()
		return
	var shi_zui_hou := ZhangBen.yi_chen_chuan >= JiQiChuan.CHUAN_XING_XUE.size() - 1
	var ji_qi_chuan = zhu_chang.ji_qi_chuan  # 无类型接：freed 守卫口径与原实现一致
	var chuan_ming: String = ji_qi_chuan.chuan_ming() if is_instance_valid(ji_qi_chuan) else "机械船"
	if shi_zui_hou:
		ZhangBen.chen_chuan(false)  # 记沉船 + 判胜利；奖励留给结局画面关闭时
	else:
		ZhangBen.chen_chuan(true)  # 记沉船 + 直升 3 级 + 回正常生态
		yu_qun.hui_fu_shua_xin()
		YinXiang.bo_bgm(&"tan_suo")  # 决战结束回探索曲：世界还有下一艘船等着
		zhu_chang._xian_shi_xiao_xi("%s沉没！体型暴涨！" % chuan_ming)


func ju_jie_shu_ying(jie_guo: int) -> void:
	# 胜负已定：死亡立即切结算页（不走这里）；失败已废弃（不再有超时判负）
	# 胜利 = 最后一艘（猎杀舰，批次 30 由航母顺延）沉没：留 1.2 秒看沉船动画，再盖结局画面
	#（胜利 + 制作人员表），关闭后回海里继续自由游——世界不锁死
	if jie_guo == ZhangBen.JieJu.SI_WANG:
		return
	if jie_guo == ZhangBen.JieJu.SHENG_LI:
		zhu_chang._xian_shi_xiao_xi("猎杀舰沉没！深海自由了！")
		await zhu_chang.get_tree().create_timer(1.2).timeout
		bo_jie_ju_yan_chu()
	elif jie_guo == ZhangBen.JieJu.SHI_BAI:
		# 批次 46：挑战短局时间到 → 挑战横幅；普通局保持原文案（两者同样切结算页）
		zhu_chang._xian_shi_xiao_xi("每日挑战时间到，看结算！" if MeiRiTiaoZhan.zhan_zhong
				else "时间耗尽——机器船仍在头顶")
		await zhu_chang.get_tree().create_timer(1.2).timeout
		zhu_chang.get_tree().change_scene_to_file("res://scenes/JieSuan.tscn")


func bo_jie_ju_yan_chu() -> void:
	# 结局画面（不切场景）：世界暂停在后面，玩家看完制作人员表点「结束游戏 / 进入无尽模式」
	var jie_ju := JieJuYanChu.new()
	jie_ju.name = "JieJuYanChu"
	jie_ju.guan_bi.connect(jie_ju_guan_bi)
	jie_ju.jin_ru_wu_jin.connect(jie_ju_jin_wu_jin)  # 批次 38：第二出口
	zhu_chang.add_child(jie_ju)


func jie_ju_guan_bi() -> void:
	# 结局画面关闭（结束游戏）：世界解锁继续自由游（时钟照常），补发最后一艘的沉船奖励
	ZhangBen.ji_xu_you()
	ZhangBen.sheng_li_bu_jiang_li()  # 直升 3 级：升级三选一这时才弹；批次 38 起只补发一次
	zhu_chang.yu_qun.hui_fu_shua_xin()
	YinXiang.bo_bgm(&"tan_suo")  # 胜利后的深海：回探索曲继续遨游
	zhu_chang.camera.reset_smoothing()


func jie_ju_jin_wu_jin() -> void:
	# 批次 38 进入无尽模式：结局收起、回探索状态（解锁 + 补发奖励与「结束游戏」同款）、
	# 横幅「无尽海域开启」、船潮调度器上岗（第一层船 SHOU_CENG_DENG_MIAO 秒后降临）
	if zhu_chang._wu_jin_chao != null:
		return  # 已在无尽（结束无尽回结局画面又点了进来）：不重复启动、统计不重置
	ZhangBen.ji_xu_you()
	ZhangBen.sheng_li_bu_jiang_li()
	ZhangBen.kai_shi_wu_jin()  # 无尽状态：层号 1 起，死亡时账本把结局改写成 SI_WANG 走真正结算
	zhu_chang.yu_qun.hui_fu_shua_xin()
	YinXiang.bo_bgm(&"tan_suo")
	zhu_chang.camera.reset_smoothing()
	zhu_chang._xian_shi_xiao_xi(WuJinChao.WEN_KAI_QI)
	var chao: Node = load("res://scripts/wu_jin_chao.gd").new()
	chao.name = "WuJinChao"
	chao.wan_jia = zhu_chang.yu
	chao.zhu_chang = zhu_chang
	zhu_chang.add_child(chao)
	zhu_chang._wu_jin_chao = chao


func sheng_cheng_wu_jin_chuan(ceng: int) -> void:
	# 批次 38 无尽船潮：按层生成一艘船——船型由 WuJinChao 层规则定，层号注入给船自算成长倍率。
	# 引用照旧挂 main.ji_qi_chuan：Boss 血条、船战取景、乌贼/随机事件互斥全部复用既有读数，不另开一套
	var yu: Yu = zhu_chang.yu
	var yu_qun: YuQun = zhu_chang.yu_qun
	if is_instance_valid(zhu_chang.ji_qi_chuan):
		return
	yu_qun.ting_zhi_shua_xin()  # 无尽船在场 = 决战期：停刷（沉船收口处复刷）
	var ji_qi_chuan: JiQiChuan = JI_QI_CHUAN_CHANGJING.instantiate()
	ji_qi_chuan.wan_jia = yu
	ji_qi_chuan.chuan_xing = WuJinChao.chuan_xing_for_ceng(ceng)  # 层 → 船型（3 倍数层出猎杀舰）
	ji_qi_chuan.wu_jin_ceng = ceng  # 层号注入：血量/伤害 ×(1+0.25×层号) 船在 _ready 自算
	var jing_sha = zhu_chang._jing_sha  # 无类型接：freed 守卫口径与原实现一致
	ji_qi_chuan.jing_sha = jing_sha if jing_sha != null and is_instance_valid(jing_sha) and not jing_sha.si_le else null
	ji_qi_chuan.position = yu.global_position + Vector2(0.0, -380.0)
	zhu_chang.add_child(ji_qi_chuan)
	zhu_chang.ji_qi_chuan = ji_qi_chuan
	ji_qi_chuan.bei_ji_bai.connect(ji_qi_chuan_bei_ji_bai)
	YinXiang.fang(&"jing_bao")
	YinXiang.bo_bgm(&"jue_zhan")
	# 批次69：无尽层船进场 → 任务板放行「击沉机械船」依赖
	var ren_wu69 := zhu_chang.get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"xie_chuan", true, ji_qi_chuan)  # 批次72：携带实体引用供追踪箭头


func jie_shu_wu_jin() -> void:
	# 批次 38：暂停菜单「结束无尽」——拆船、停船潮、回普通结局画面。
	# 数据不丢：最高层数已随打随记入档；结束无尽再进结局画面，奖励补发标记防重复 +3
	if not ZhangBen.wu_jin_zhong:
		return
	ZhangBen.wu_jin_zhong = false
	CunDang.ji_wu_jin_zui_gao_ceng(ZhangBen.wu_jin_ceng)  # 收口补记（幂等取大）
	var chao = zhu_chang._wu_jin_chao  # 无类型接：freed 守卫口径与原实现一致
	if chao != null and is_instance_valid(chao):
		chao.queue_free()
	zhu_chang._wu_jin_chao = null
	if is_instance_valid(zhu_chang.ji_qi_chuan):
		zhu_chang.ji_qi_chuan.queue_free()  # 无尽船随模式一起拆走（不走沉没演出，避免误触发沉船收口）
	zhu_chang.ji_qi_chuan = null
	# 批次69：船被拆走撤回「击沉机械船」依赖
	var ren_wu69 := zhu_chang.get_node_or_null("/root/RenWuBan")
	if ren_wu69 != null and ren_wu69.has_method("zai_chang_bian"):
		ren_wu69.zai_chang_bian(&"xie_chuan", false)
	var boss_ceng = zhu_chang._wu_jin_boss_ceng  # 无类型接：同 freed 守卫口径
	if boss_ceng != null and is_instance_valid(boss_ceng):
		boss_ceng.queue_free()  # 批次 48：boss 层遭遇的 boss 随模式一起拆走
	zhu_chang._wu_jin_boss_ceng = null
	zhu_chang.yu_qun.hui_fu_shua_xin()
	YinXiang.bo_bgm(&"tan_suo")
	zhu_chang.camera.reset_smoothing()
	var mian_ban := zhu_chang.get_node_or_null("SheZhi")
	if mian_ban != null and mian_ban.has_method("_on_ji_xu_an_niu"):
		mian_ban.call("_on_ji_xu_an_niu")  # 收起设置面板（含本面板的暂停解冻）
	zhu_chang.get_tree().paused = false  # 暂停菜单里点出来：先解冻，结局画面自己会再暂停
	bo_jie_ju_yan_chu()  # 回普通结局画面（可再选结束游戏或重新进入无尽）
