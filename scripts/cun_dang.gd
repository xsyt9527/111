extends Node
# 局外存档：累计胜利次数 → 推导形态解锁；当前选择的形态；游玩设置（音量/摇杆侧边）
# 与 ZhangBen 分工：ZhangBen 管"这一局"，CunDang 管"跨局、跨启动"
# 存档用 JSON（损坏只回退默认，不向 Output 打 ERROR，不覆盖原文件）

const BAN_BEN := 1  # 存档格式版本；不兼容时整体回退默认
# 批次 45：皮肤 id 白名单（只用于读档校验）。注意：这里不能 preload 商店脚本——
# 商店脚本的静态函数引用 CunDang 全局，回指本脚本会成编译环（--script 模式下
# ce_jie_suo 直接编译 cun_dang.gd 即炸）。两表一致性由 ce_shang_dian_kuo_pin 的 A10 钉死。
const PI_FU_ID_ZU: Array[StringName] = [
	&"pi_fu_rong_yan_cheng", &"pi_fu_you_zi", &"pi_fu_fei_cui", &"pi_fu_liu_jin",
]
const JIE_JU_WEI_DING := 0  # 与 ZhangBen.JieJu.WEI_DING 对齐；--script 模式不加载 Autoload，不能直接写全局名
const JIE_JU_SHENG_LI := 1  # 与 ZhangBen.JieJu.SHENG_LI 对齐；--script 模式不加载 Autoload，不能直接写全局名
const MO_REN_LU_JING := "user://shenhaishiji_jin_du.json"
const ZHONG_TU_BAN_BEN := 1  # 中途存档格式版本；不兼容时整体作废（当没有存档处理）
const MO_REN_BIAN_HAO := &"ao_tu_wo_niu_yu"
const CHENG_JIU_MEI_CI := 10  # 每次通关（胜利）获得的成就值
# 批次 15：成就商店改版——技能商店下架，改卖形态（进化形态 + 鱼种）
# 价格按自然解锁门槛分四档：越难自然解锁的越贵；广告位形态原设计付费解锁，最贵
const XING_TAI_JIA_SHENG_LI := 20   # 胜利次数解锁的形态：最快自然解锁，最便宜
const XING_TAI_JIA_TONG_GUAN := 40  # 通关次数解锁的形态
const XING_TAI_JIA_CHENG_JIU := 60  # 累计成就值解锁的形态
const XING_TAI_JIA_GUANG_GAO := 100 # 广告位形态（TapTap SDK 未接入前商店是唯一解锁途径）
# 显式注册表：导出后 .tres 会变成 .remap/.res，运行时 DirAccess 列目录不可靠
# 试玩版全开：凹凸蜗牛鱼 + 9 种 NPC 鱼（含鲸鲨）。铜眼鱼/暗影剑鱼已删除
# 旧的 deng_long_yu/dian_yao 两份形态文件保留作历史数据，不再进入注册表
const XING_TAI_ZU := [
	preload("res://data/xingtai/ao_tu_wo_niu_yu.tres"),
	preload("res://data/xingtai/lan_yu.tres"),
	preload("res://data/xingtai/cheng_yu.tres"),
	preload("res://data/xingtai/lv_yu.tres"),
	preload("res://data/xingtai/zong_yu.tres"),
	preload("res://data/xingtai/qi_yu.tres"),
	preload("res://data/xingtai/jian_yu.tres"),
	preload("res://data/xingtai/ye_deng_long_yu.tres"),
	preload("res://data/xingtai/fen_yu.tres"),
]

var lu_jing := MO_REN_LU_JING  # 测试可换临时路径；正式运行用默认路径
var zhong_tu_lu_jing := "user://shenhaishiji_zhongtu.json"  # 中途存档路径（测试可换临时路径）
var she_zhi_lu_jing := "user://shenhaishiji_shezhi.json"  # 游玩设置路径（测试可换临时路径）
var yin_xiao_yin_liang := 1.0  # 音效音量 0.0~1.0（线性）；主界面设置面板滑条直改
var bgm_yin_liang := 1.0       # BGM 音量 0.0~1.0（线性）
var yao_gan_ce := "zuo"        # 摇杆在屏幕哪一侧："zuo"=左下（默认）/ "you"=右下；技能按钮跟着换边
var hua_zhi_feng_ge := "xiang_su"  # 画风："xiang_su"=像素（默认）/ "jing_dian"=经典2D；主界面设置切换
var sheng_li_ci_shu := 0  # 累计胜利次数（通关次数；D 通关解锁用）
var cheng_jiu_zhi := 0  # 成就值余额（可花在永久开局技能上）
var lei_ji_cheng_jiu_zhi := 0  # B1/D：历史累计获得的成就值（只增不减；成就解锁只看它）
var yong_jiu_xing_tai: Array[StringName] = []  # 已花成就值买断的形态 id（解锁后开局直接可选）
var yi_dian_liang_jin_hua: Array[StringName] = []  # 图鉴已永久点亮的进化形态 id（策划案 v0.18 8.6）
var yi_chi_yu_zhong: Array[StringName] = []  # B1：跨局已吞噬过的鱼种 id（首次吞噬多给 5 成就值）
var yi_kan_guang_gao: Array[StringName] = []  # D：已看广告解锁的广告位形态 id（SDK 未接入时不会写入）
var dang_qian_bian_hao: StringName = MO_REN_BIAN_HAO  # 已选择的形态 id
var shang_ci_xin_jie_suo: Array[XingTai] = []  # 本次结算新解锁的形态（瞬时，不存档）
var shang_ci_jie_suan: Dictionary = {}  # B2：本局结算明细（瞬时，结算页消费；不存档）
var ya_li_xiu_zheng := 0  # E2：隐藏压力修正 -2~+2（跨局持久；负=对玩家更宽松）
var you_dai_zhu_dong_bao_di := false  # E2：下局首次三选一必含 1 个进攻主动（结算时写，消耗后清）
var shou_ju_jiao_ben_yi_zhi_xing := false  # C：首局 10 分钟节奏脚本只跑一次（存档持久）
const WU_ZEI_SHOU_SHA_JIA := 15  # 批次 37：首次击杀大王乌贼的成就值奖励（只发一次）
# 批次 44（2026-12-05）：成就珍珠奖励表（写死常量）：键 = 形态成就（形态解锁即达成）
# 或新成就 id，值 = 珍珠数。达成时走 ZhenZhu 唯一收口入账 + 横幅（Main 监听 cheng_jiu_da_cheng）
const CHENG_JIU_ZHEN_ZHU := {
	&"ao_tu_wo_niu_yu": 6, &"lan_yu": 6, &"cheng_yu": 8, &"lv_yu": 8,
	&"zong_yu": 10, &"qi_yu": 10, &"jian_yu": 12, &"ye_deng_long_yu": 14, &"fen_yu": 16,
	&"tun_chi_500": 20,   # 累计吞噬 500 条鱼
	&"lian_ji_50": 15,    # 单局连击达到 50
	&"jiu_qu_da_wei": 18, # 九区十一条区域专属鱼全部吃过（批次 76 裁掉幽光晶蝶鱼后 12→11）
	&"kai_kuang_10": 12,  # 开采 10 个珍珠矿
	# 批次 47：屠渊者——击杀深渊利维坦（发放走 ling_cheng_jiu_jiang，防重发）
	&"tu_yuan_zhe": 18,
	# 批次 54：猎杀精英——九个海区精英巢的精英鱼各猎杀一次（ji_sha_jing_ying 结算触发）
	&"lie_sha_jing_ying": 15,
}
const CHENG_JIU_MING := {  # 新成就显示名（形态成就直接用形态名，查 _zhao_xing_tai）
	&"tun_chi_500": "吃满 500 条鱼",
	&"lian_ji_50": "单局连击 50",
	&"jiu_qu_da_wei": "九区特膳通吃",
	&"kai_kuang_10": "开采 10 个珍珠矿",
	&"tu_yuan_zhe": "屠渊者",
	&"lie_sha_jing_ying": "九区猎精英",
}
# 批次 66（2026-12-07）：图鉴首次收录珍珠奖励表（写死常量便于调参）：键 = 鱼种 id，值 = 珍珠数。
# 档位按鱼种 dengji（体型等级）稀有度递增：1~2 小型 4 / 3~4 中型 6 / 5~6 大型 8 / 7~8 巨型 10，
# boss（鲸鲨/大王乌贼）16，深渊利维坦（版本最高威胁 dengji 12）单独顶档 20。
# 凹凸蜗牛鱼是玩家形态不吃不收录，不入表。首次收录走 ji_tu_jian_shou_lu 唯一发放口
const TU_JIAN_SHOU_LU_ZHEN_ZHU := {
	# dengji 1~2 小型速生（2 种；批次 76 裁幽光晶蝶鱼、批次 78 再裁微光群游鱼/锚链剃刀鱼/
	# 钟楼灯诱鱼/荧光洞鲶/森林荧光鲹五条轻作用区域鱼，档位随表收缩 21→15）
	&"lan_yu": 4, &"cheng_yu": 4,
	# dengji 3~4 中型（6 种）
	&"lv_yu": 6, &"jing_ci_du_wei_yu": 6, &"mang_yan_ji_yu": 6,
	&"re_quan_pen_kou_yu": 6, &"shan_hu_du_wei_yu": 6, &"he_xin_xun_you_yu": 6,
	# dengji 5~6 大型（2 种；批次 78 裁宝库守卫鱼）
	&"zong_yu": 8, &"qi_yu": 8,
	# dengji 7~8 巨型（2 种）
	&"jian_yu": 10, &"ye_deng_long_yu": 10,
	# boss 顶档（3 种）：鲸鲨 / 大王乌贼 16；深渊利维坦 20
	&"fen_yu": 16, &"da_wang_wu_zei": 16, &"shen_yuan_li_wei_tan": 20,
}
const TUN_CHI_MU_BIAO := 500   # 累计吞噬成就阈值
const LIAN_JI_MU_BIAO := 50    # 单局连击成就阈值
const KAI_KUANG_MU_BIAO := 10  # 开矿成就阈值
const JING_YING_MU_BIAO := 9   # 祖海九宫格区数（批次 78 起：pian 越界界与巢点角向公式用；
                               # 猎杀精英成就阈值改从 JING_YING_YU_ZU 条数推导，不再用本常量）
# 批次 44：图鉴集齐海区奖励数值（写死）：某海区专属鱼全部吃过一次即发，永久生效
const HAI_QU_KUANG_JIA := 1      # 该区珍珠矿产量 +1 颗（zhen_zhu_kuang.gd diao_luo_shu 结算）
const HAI_QU_SHUA_YU_BEI := 3.0  # 该区专属鱼抽中权重 ×3（yu_qun.gd _chou_yu_zhong 结算）
# 批次 44：九海区专属鱼表（pian -> 鱼种 id）——与 tu_jian.gd YU_KA 的 qu 字段、
# data/yuzhong 资源 qu_yu 三方对齐，测试钉死一致
# 批次 78（2026-12-09）按用户新口径裁掉 6 条轻作用区域鱼：锚链剃刀鱼/钟楼灯诱鱼/荧光洞鲶/
# 森林荧光鲹/宝库守卫鱼（只挂精英巢驻守+集齐凑数，无任何专属行为）与微光群游鱼（仅普通群游）；
# 仅保留有强专属行为或机制耦合的 5 条：区 0/2/3/5/6 成为无鱼区（从本表移除，精英巢随之删巢）
const HAI_QU_YU_ZU := {
	1: [&"shan_hu_du_wei_yu"],
	4: [&"re_quan_pen_kou_yu", &"he_xin_xun_you_yu"],
	7: [&"jing_ci_du_wei_yu"],
	8: [&"mang_yan_ji_yu"],
}
# 批次 54：九海区精英鱼表（pian -> 该区专属鱼之一）：精英巢常驻鱼的鱼种，全部取自
# HAI_QU_YU_ZU 对应海区（测试钉死两表对齐）；体型放大 1.3~1.5×、游速 ×1.2 + 鱼王口径强化
# 批次 78：无鱼区（0/2/3/5/6）从表移除 → 精英巢删巢（jing_ying_chao 只按本表铺巢）；
# 猎杀精英成就阈值改按本表条数推导（9→4），JING_YING_MU_BIAO 只保留九宫格几何口径
const JING_YING_YU_ZU := {
	1: &"shan_hu_du_wei_yu",
	4: &"he_xin_xun_you_yu",
	7: &"jing_ci_du_wei_yu",
	8: &"mang_yan_ji_yu",
}
var yi_sha_wu_zei := false  # 批次 37：跨局是否已首次击杀大王乌贼（成就/图鉴记档）
var wu_jin_zui_gao_ceng := 0  # 批次 38：无尽模式历史最高层数（跨局持久；无尽终局画面展示）
var zhen_zhu_shu := 0  # 批次 39：珍珠余额（深海货币，跨局累计；商店消费扣减）
var shang_dian_deng_ji := {}  # 批次 39：局外商店已购等级表（商品 StringName -> 等级，永久生效入存档）
var dang_qian_pi_fu := &""  # 批次 45：当前装备的商店皮肤 id（&"" = 默认原色；解锁状态在 shang_dian_deng_ji）
# 批次 44：成就与图鉴长线闭环状态（全部跨局持久入存档）
var yi_ling_cheng_jiu: Array[StringName] = []  # 已发珍珠奖励的成就 id（跨局防重发）
var yi_ling_hai_qu: Array[int] = []            # 已领集齐奖励的海区 pian（跨局不重发）
var lei_ji_tun_chi_shu := 0                    # 跨局累计吞噬条数（成就 tun_chi_500 计数源）
var lei_ji_kai_kuang_shu := 0                  # 跨局累计开采矿数（成就 kai_kuang_10 计数源）
# 批次 46：每日挑战长线状态（全部跨局持久入存档）
var mei_ri_zui_gao_fen := {}  # 每日挑战最高分（口径：按日期字典 {"2026-12-05": 87}，各日各记不覆盖）
var last_ri_qi := ""  # 最后一次领取每日挑战奖励的日期（yyyy-MM-dd；= 今日 → 重复挑战不再发奖）
# 批次 54：已猎杀过精英的海区 pian（跨局持久）——图鉴精英标记数据源；九区全猎杀自动领 lie_sha_jing_ying
var yi_sha_jing_ying: Array[int] = []
var yi_ling_tu_jian_jiang: Array[StringName] = []  # 批次 66：已发首次收录奖励的鱼种 id（跨局防重发）

# 批次 44：成就达成/海区集齐广播——Main 监听播横幅（不在树/无监听者时零开销）
signal cheng_jiu_da_cheng(ming: String, jiang: int)
signal hai_qu_ji_qi_da_cheng(pian: int, kuang_jia: int)
signal tu_jian_shou_lu_jiang_li(ming: String, jiang: int)  # 批次 66：图鉴首次收录发奖广播（Main 播横幅）

var _xing_tai_zu: Array[XingTai] = []  # 按解锁阈值升序排好的形态表


func _init() -> void:
	# 裸实例（--script 测试）不经过 _ready，也要能先用形态表
	jia_zai_xing_tai()


func _ready() -> void:
	zai_ru()
	zai_ru_she_zhi()
	var zhang_ben := get_node_or_null("/root/ZhangBen")
	if zhang_ben != null and not zhang_ben.ju_jie_shu.is_connected(_on_ju_jie_shu):
		zhang_ben.ju_jie_shu.connect(_on_ju_jie_shu)
	# 进化完成 → 图鉴永久点亮：局内只生效一次，但图鉴记录跨局、跨启动
	if zhang_ben != null and not zhang_ben.jin_hua_wan_cheng.is_connected(_on_jin_hua_wan_cheng):
		zhang_ben.jin_hua_wan_cheng.connect(_on_jin_hua_wan_cheng)


func jia_zai_xing_tai() -> void:
	# 装载显式注册表；先按 pai_xu（玩家 0、NPC 按生态层级、首领最后），
	# 同序号再按解锁阈值与 id（选择页/解锁顺序稳定）
	_xing_tai_zu.assign(XING_TAI_ZU)
	_xing_tai_zu.sort_custom(func(a: XingTai, b: XingTai) -> bool:
		if a.pai_xu != b.pai_xu:
			return a.pai_xu < b.pai_xu
		if a.jie_suo_sheng_li_ci_shu != b.jie_suo_sheng_li_ci_shu:
			return a.jie_suo_sheng_li_ci_shu < b.jie_suo_sheng_li_ci_shu
		return String(a.bian_hao) < String(b.bian_hao)
	)


func zai_ru() -> void:
	# 读档：任何失败都只回退默认值，绝不写文件（避免把玩家存档改坏）
	sheng_li_ci_shu = 0
	cheng_jiu_zhi = 0
	lei_ji_cheng_jiu_zhi = 0
	ya_li_xiu_zheng = 0
	you_dai_zhu_dong_bao_di = false
	shou_ju_jiao_ben_yi_zhi_xing = false
	yi_sha_wu_zei = false
	wu_jin_zui_gao_ceng = 0
	zhen_zhu_shu = 0  # 批次 39：珍珠回默认（读档失败也绝不半途丢账）
	shang_dian_deng_ji.clear()  # 批次 39：商店等级表同步清空
	dang_qian_pi_fu = &""  # 批次 45：皮肤装备同步回默认原色
	yi_ling_cheng_jiu.clear()  # 批次 44：成就/海区奖励状态同步回默认
	yi_ling_hai_qu.clear()
	lei_ji_tun_chi_shu = 0
	lei_ji_kai_kuang_shu = 0
	mei_ri_zui_gao_fen.clear()  # 批次 46：每日挑战成绩同步回默认
	last_ri_qi = ""
	yi_sha_jing_ying.clear()  # 批次 54：精英猎杀记档同步回默认（旧档缺省空表）
	yi_ling_tu_jian_jiang.clear()  # 批次 66：图鉴收录奖励记档同步回默认（旧档缺省空表）
	yong_jiu_xing_tai.clear()
	dang_qian_bian_hao = MO_REN_BIAN_HAO
	shang_ci_xin_jie_suo.clear()
	shang_ci_jie_suan.clear()
	yi_dian_liang_jin_hua.clear()
	yi_chi_yu_zhong.clear()
	yi_kan_guang_gao.clear()
	if not FileAccess.file_exists(lu_jing):
		return
	var wen_jian := FileAccess.open(lu_jing, FileAccess.READ)
	if wen_jian == null:
		return
	var wen := wen_jian.get_as_text()
	wen_jian.close()
	# 用 JSON 实例的 parse：JSON.parse_string 解析失败会向 Output 打 ERROR，
	# 而门禁对 ERROR 零容忍；parse 只返回错误码，可静默回退
	var json := JSON.new()
	if json.parse(wen) != OK:
		return
	var shu_ju = json.data
	if not (shu_ju is Dictionary):
		return
	var ban_ben = shu_ju.get("ban_ben")
	if not _shi_shu_zi(ban_ben) or int(ban_ben) != BAN_BEN:
		return
	var ci_shu = shu_ju.get("sheng_li_ci_shu", 0)
	if _shi_shu_zi(ci_shu):
		sheng_li_ci_shu = maxi(0, int(ci_shu))
	# 成就字段缺省视为 0/空：旧存档原样可读，不因版本升级被作废
	var cheng_jiu = shu_ju.get("cheng_jiu_zhi", 0)
	if _shi_shu_zi(cheng_jiu):
		cheng_jiu_zhi = maxi(0, int(cheng_jiu))
	# 批次 15 技能商店下架：老档已购技能按旧价一次性退款（主动 30 / 被动 20），
	# 专属技不退款（它从未合法进过账本）
	var jiu_ji_neng = shu_ju.get("yong_jiu_neng_li", [])
	if jiu_ji_neng is Array:
		var tui_kuan := 0
		for id_wen in jiu_ji_neng:
			if not (id_wen is String):
				continue
			var yj_neng := NengLiKu.zhao(StringName(id_wen))
			if yj_neng != null and not yj_neng.shi_zhuan_shu():
				tui_kuan += 30 if yj_neng.shi_zhu_dong() else 20
		cheng_jiu_zhi += tui_kuan
	# 已买断形态：只认注册表里真实存在的 id（手改坏档不污染解锁表）
	var mai_duan = shu_ju.get("yong_jiu_xing_tai", [])
	if mai_duan is Array:
		for id_wen in mai_duan:
			if not (id_wen is String):
				continue
			var id := StringName(id_wen)
			if _zhao_xing_tai(id) != null and not yong_jiu_xing_tai.has(id):
				yong_jiu_xing_tai.append(id)
	# 进化图鉴点亮：放在“当前形态校验”之前读——后面未知 id 会提前 return，别把点亮一起丢掉
	# 旧档没有这个键 = 一个都没点亮；只认注册表里真实存在的 id（手改坏档不污染图鉴）
	var dian_liang = shu_ju.get("yi_dian_liang_jin_hua", [])
	if dian_liang is Array:
		for id_wen in dian_liang:
			if not (id_wen is String):
				continue
			var jh_id := StringName(id_wen)
			if JinHuaKu.zhao(jh_id) != null and not yi_dian_liang_jin_hua.has(jh_id):
				yi_dian_liang_jin_hua.append(jh_id)
	# B1/D/E 新字段：缺省时按旧档迁移（累计成就 = 当前余额 + 已花掉的形态原价）
	var lei_ji = shu_ju.get("lei_ji_cheng_jiu_zhi", null)
	if _shi_shu_zi(lei_ji):
		lei_ji_cheng_jiu_zhi = maxi(0, int(lei_ji))
	else:
		var hua_fei := 0
		for id in yong_jiu_xing_tai:
			var xt := _zhao_xing_tai(id)
			if xt != null:
				hua_fei += xing_tai_cheng_jiu_dai_jia(xt)
		lei_ji_cheng_jiu_zhi = cheng_jiu_zhi + hua_fei
	var xiu_zheng = shu_ju.get("ya_li_xiu_zheng", 0)
	if _shi_shu_zi(xiu_zheng):
		ya_li_xiu_zheng = clampi(int(xiu_zheng), -2, 2)
	you_dai_zhu_dong_bao_di = bool(shu_ju.get("you_dai_zhu_dong_bao_di", false))
	shou_ju_jiao_ben_yi_zhi_xing = bool(shu_ju.get("shou_ju_jiao_ben_yi_zhi_xing", false))
	yi_sha_wu_zei = bool(shu_ju.get("yi_sha_wu_zei", false))  # 批次 37：大王乌贼首杀记档
	var wu_jin_ceng = shu_ju.get("wu_jin_zui_gao_ceng", 0)
	if _shi_shu_zi(wu_jin_ceng):
		wu_jin_zui_gao_ceng = maxi(0, int(wu_jin_ceng))  # 批次 38：无尽最高层数（旧档缺省 0）
	# 批次 39：珍珠余额与商店等级（旧档缺省 0/空；键值都校验，手改坏档不炸）
	var zhen_zhu = shu_ju.get("zhen_zhu_shu", 0)
	if _shi_shu_zi(zhen_zhu):
		zhen_zhu_shu = maxi(0, int(zhen_zhu))
	var dian_ji = shu_ju.get("shang_dian_deng_ji", {})
	if dian_ji is Dictionary:
		for jian in dian_ji:
			if jian is String and _shi_shu_zi(dian_ji[jian]):
				shang_dian_deng_ji[StringName(jian)] = clampi(int(dian_ji[jian]), 0, 9)
	# 批次 45：当前皮肤（旧档缺省 = 默认原色；只认白名单内且已买断的皮肤 id，手改坏档回默认）
	var pi_fu_wen = shu_ju.get("dang_qian_pi_fu", "")
	if pi_fu_wen is String and pi_fu_wen != "":
		var pi_fu_id := StringName(pi_fu_wen)
		if PI_FU_ID_ZU.has(pi_fu_id) and int(shang_dian_deng_ji.get(pi_fu_id, 0)) >= 1:
			dang_qian_pi_fu = pi_fu_id
	var chi_guo = shu_ju.get("yi_chi_yu_zhong", [])
	if chi_guo is Array:
		for id_wen in chi_guo:
			if id_wen is String:
				var yz_id := StringName(id_wen)
				if not yi_chi_yu_zhong.has(yz_id):
					yi_chi_yu_zhong.append(yz_id)
	var kan_guo = shu_ju.get("yi_kan_guang_gao", [])
	if kan_guo is Array:
		for id_wen in kan_guo:
			if id_wen is String:
				var gg_id := StringName(id_wen)
				if _zhao_xing_tai(gg_id) != null and not yi_kan_guang_gao.has(gg_id):
					yi_kan_guang_gao.append(gg_id)
	# 批次 44：成就珍珠/海区集齐/跨局计数（旧档缺省 0/空；键值都校验，手改坏档不炸）
	var ling_ji = shu_ju.get("yi_ling_cheng_jiu", [])
	if ling_ji is Array:
		for id_wen in ling_ji:
			if id_wen is String and not yi_ling_cheng_jiu.has(StringName(id_wen)):
				yi_ling_cheng_jiu.append(StringName(id_wen))
	var ling_qu = shu_ju.get("yi_ling_hai_qu", [])
	if ling_qu is Array:
		for pian_wen in ling_qu:
			if _shi_shu_zi(pian_wen):
				var p := int(pian_wen)
				if p >= 0 and p < 9 and not yi_ling_hai_qu.has(p):
					yi_ling_hai_qu.append(p)
	var tun_ji = shu_ju.get("lei_ji_tun_chi_shu", 0)
	if _shi_shu_zi(tun_ji):
		lei_ji_tun_chi_shu = maxi(0, int(tun_ji))
	var kuang_ji = shu_ju.get("lei_ji_kai_kuang_shu", 0)
	if _shi_shu_zi(kuang_ji):
		lei_ji_kai_kuang_shu = maxi(0, int(kuang_ji))
	# 批次 46：每日挑战最高分/领奖日期（旧档缺省空表/空串；键值都校验，手改坏档不炸）
	var mei_ri_biao = shu_ju.get("mei_ri_zui_gao_fen", {})
	if mei_ri_biao is Dictionary:
		for jian in mei_ri_biao:
			if jian is String and _shi_shu_zi(mei_ri_biao[jian]):
				mei_ri_zui_gao_fen[jian] = maxi(0, int(mei_ri_biao[jian]))
	var ling_ri = shu_ju.get("last_ri_qi", "")
	if ling_ri is String:
		last_ri_qi = ling_ri
	# 批次 54：已猎杀精英海区（旧档缺省空表；键值都校验，手改坏档不炸、不越界）
	var sha_jing = shu_ju.get("yi_sha_jing_ying", [])
	if sha_jing is Array:
		for pian_wen in sha_jing:
			if _shi_shu_zi(pian_wen):
				var jy_p := int(pian_wen)
				if jy_p >= 0 and jy_p < JING_YING_MU_BIAO and not yi_sha_jing_ying.has(jy_p):
					yi_sha_jing_ying.append(jy_p)
	# 批次 66：已发收录奖励的鱼种（旧档缺省空表；已收录物种由发放口按 yi_chi_yu_zhong 判定不回溯）
	var shou_lu_ling = shu_ju.get("yi_ling_tu_jian_jiang", [])
	if shou_lu_ling is Array:
		for id_wen in shou_lu_ling:
			if id_wen is String and not yi_ling_tu_jian_jiang.has(StringName(id_wen)):
				yi_ling_tu_jian_jiang.append(StringName(id_wen))
	var bian_hao = shu_ju.get("dang_qian_xing_tai", "")
	if not (bian_hao is String):
		return
	var xt := _zhao_xing_tai(StringName(bian_hao))
	if xt == null:
		return  # 未知 id：保留胜场，当前形态回默认
	if not _pan_duan_jie_suo(xt, sheng_li_ci_shu, lei_ji_cheng_jiu_zhi):
		return  # 已选形态尚未解锁（广告/成就/通关任一来源）：保留胜场，当前形态回默认
	dang_qian_bian_hao = xt.bian_hao


func bao_cun() -> bool:
	# 写档：失败只警告不抛错（不能因为存档目录异常卡住开局）
	var wen_jian := FileAccess.open(lu_jing, FileAccess.WRITE)
	if wen_jian == null:
		push_warning("CunDang 无法写入存档: " + lu_jing)
		return false
	var mai_duan_wen := []
	for id in yong_jiu_xing_tai:
		mai_duan_wen.append(String(id))
	var jin_hua_wen := []
	for id in yi_dian_liang_jin_hua:
		jin_hua_wen.append(String(id))
	var chi_yu_wen := []
	for id in yi_chi_yu_zhong:
		chi_yu_wen.append(String(id))
	var guang_gao_wen := []
	for id in yi_kan_guang_gao:
		guang_gao_wen.append(String(id))
	var shang_dian_wen := {}  # 批次 39：商店等级表转 String 键（JSON 安全）
	for jian in shang_dian_deng_ji:
		shang_dian_wen[String(jian)] = int(shang_dian_deng_ji[jian])
	var cheng_jiu_ling_wen := []  # 批次 44：成就/海区奖励集合转 JSON 安全类型
	for id in yi_ling_cheng_jiu:
		cheng_jiu_ling_wen.append(String(id))
	var shou_lu_wen := []  # 批次 66：图鉴收录奖励记档转 JSON 安全类型
	for id in yi_ling_tu_jian_jiang:
		shou_lu_wen.append(String(id))
	wen_jian.store_string(JSON.stringify({
		"ban_ben": BAN_BEN,
		"sheng_li_ci_shu": sheng_li_ci_shu,
		"cheng_jiu_zhi": cheng_jiu_zhi,
		"lei_ji_cheng_jiu_zhi": lei_ji_cheng_jiu_zhi,
		"ya_li_xiu_zheng": ya_li_xiu_zheng,
		"you_dai_zhu_dong_bao_di": you_dai_zhu_dong_bao_di,
		"shou_ju_jiao_ben_yi_zhi_xing": shou_ju_jiao_ben_yi_zhi_xing,
		"yi_sha_wu_zei": yi_sha_wu_zei,
		"wu_jin_zui_gao_ceng": wu_jin_zui_gao_ceng,
		"zhen_zhu_shu": zhen_zhu_shu,
		"shang_dian_deng_ji": shang_dian_wen,
		"dang_qian_pi_fu": String(dang_qian_pi_fu),  # 批次 45：当前皮肤 id（空串 = 默认原色）
		"yi_ling_cheng_jiu": cheng_jiu_ling_wen,
		"yi_ling_hai_qu": yi_ling_hai_qu,
		"lei_ji_tun_chi_shu": lei_ji_tun_chi_shu,
		"lei_ji_kai_kuang_shu": lei_ji_kai_kuang_shu,
		"mei_ri_zui_gao_fen": mei_ri_zui_gao_fen,  # 批次 46：按日期字典（键已是 yyyy-MM-dd 字符串）
		"last_ri_qi": last_ri_qi,  # 批次 46：每日挑战已领标记
		"yi_sha_jing_ying": yi_sha_jing_ying,  # 批次 54：已猎杀精英的海区（旧档缺省空表）
		"yi_ling_tu_jian_jiang": shou_lu_wen,  # 批次 66：已发首次收录奖励的鱼种（旧档缺省空表）
		"yong_jiu_xing_tai": mai_duan_wen,
		"yi_dian_liang_jin_hua": jin_hua_wen,
		"yi_chi_yu_zhong": chi_yu_wen,
		"yi_kan_guang_gao": guang_gao_wen,
		"dang_qian_xing_tai": String(dang_qian_bian_hao),
	}))
	wen_jian.close()
	return true


func ji_wu_jin_zui_gao_ceng(ceng: int) -> int:
	# 批次 38：无尽最高层数入档（幂等取大：沉船进层/死亡/结束无尽三处都会调，谁先到谁先记）
	# 与 ji_wu_zei_shou_sha 同口径：边打边写盘，中途退出也不丢纪录
	wu_jin_zui_gao_ceng = maxi(wu_jin_zui_gao_ceng, maxi(ceng, 0))
	bao_cun()
	return wu_jin_zui_gao_ceng


func you_zhong_tu() -> bool:
	# 是否存在中途存档：主界面"继续游戏"按钮的显隐唯一依据（生命周期规则④）
	return FileAccess.file_exists(zhong_tu_lu_jing)


func qing_chu_zhong_tu() -> void:
	# 清除中途存档：开始新局（规则②）/ 一局打完胜胜负负（规则①）时调用
	# 文件不存在就安静返回：清档是幂等操作，调用方不用先问有没有
	if FileAccess.file_exists(zhong_tu_lu_jing):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(zhong_tu_lu_jing))


func _id_shu_zu(shu_zu) -> Array:
	# StringName 数组 → JSON 可存的 String 数组（中途存档共用）
	var jie_guo: Array = []
	if shu_zu is Array:
		for id in shu_zu:
			jie_guo.append(String(id))
	return jie_guo


func _ming_shu_zu(shu_zu) -> Array:
	# 显示名数组 → JSON 可存数组（保持与 id 数组一一对应）
	var jie_guo: Array = []
	if shu_zu is Array:
		for ming in shu_zu:
			jie_guo.append(String(ming))
	return jie_guo


func xie_zhong_tu(zhang_ben: Node = null) -> bool:
	# 中途存档写入（规则③"返回主界面并保存"）：从账本采集可序列化状态写 JSON
	# 只存可序列化字段（形态/等级/经验/主动档位/被动层数/局内时间/食谱）；
	# 鱼位置、NPC 状态不存——继续游戏后场景重新生成，属原型级行为
	# 参数默认 null：正式运行运行时查 /root/ZhangBen（--script 测试传独立实例注入）
	var zb: Node = zhang_ben
	if zb == null:
		zb = get_node_or_null("/root/ZhangBen")
	if zb == null:
		return false
	# 只在"活着且未结算"的局面可存：结局已定的中途档毫无意义（回来直接进结算）
	if int(zb.get("jie_ju")) != JIE_JU_WEI_DING or not bool(zb.get("sheng_cun_zhong")):
		return false
	var xing_tai: XingTai = zb.get("dang_qian_xing_tai")
	if xing_tai == null:
		return false  # 没装配形态的局面不可存：继续游戏无法重建外观与数值
	var zhu_dong_id: Array = []
	for neng in zb.get("zhu_dong_zu"):
		zhu_dong_id.append(String(neng.bian_hao))
	var yi_xuan_id: Array = []
	for neng in zb.get("yi_xuan_neng_li"):
		yi_xuan_id.append(String(neng.bian_hao))
	var dang_biao: Dictionary = zb.get("zhu_dong_dang")
	var dang_cun := {}
	for jian in dang_biao:
		dang_cun[String(jian)] = int(dang_biao[jian])
	var ceng_biao: Dictionary = zb.get("bei_dong_ceng")
	var ceng_cun := {}
	for jian in ceng_biao:
		ceng_cun[String(jian)] = int(ceng_biao[jian])
	var shi_pu: Dictionary = zb.get("chi_yu_ji_lu")
	var shi_pu_cun := {}
	for jian in shi_pu:
		shi_pu_cun[String(jian)] = int(shi_pu[jian])
	var wen_jian := FileAccess.open(zhong_tu_lu_jing, FileAccess.WRITE)
	if wen_jian == null:
		push_warning("CunDang 无法写入中途存档: " + zhong_tu_lu_jing)
		return false
	wen_jian.store_string(JSON.stringify({
		"ban_ben": ZHONG_TU_BAN_BEN,
		"xing_tai": String(xing_tai.bian_hao),
		"deng_ji": int(zb.get("deng_ji")),
		"jing_yan": int(zb.get("jing_yan")),
		"dang_qian_ti_xing": float(zb.get("dang_qian_ti_xing")),
		"ju_nei_shi_jian": float(zb.get("ju_nei_shi_jian")),
		# 进化形态：没进化存空串；旧档没有这个键时按未进化读（zai_ru_zhong_tu 静默跳过）
		"jin_hua": String(zb.get("dang_qian_jin_hua").bian_hao) if zb.get("dang_qian_jin_hua") != null else "",
		"zhu_dong": zhu_dong_id,
		"zhu_dong_dang": dang_cun,
		"bei_dong_ceng": ceng_cun,
		"yi_xuan": yi_xuan_id,
		"chi_yu_ji_lu": shi_pu_cun,
		# B1 局内战绩：继续游戏后结算公式仍按本局真实数据算（旧档缺这些键时按 0 读）
		"ben_ju_tun_chi_shu": int(zb.get("ben_ju_tun_chi_shu")),
		"ben_ju_ji_sha_shu": int(zb.get("ben_ju_ji_sha_shu")),
		"ben_ju_diao_rou_liang": float(zb.get("ben_ju_diao_rou_liang")),
		"ben_ju_tun_chi_yu_zhong": _id_shu_zu(zb.get("ben_ju_tun_chi_yu_zhong")),
		"ben_ju_tun_chi_yu_zhong_ming": _ming_shu_zu(zb.get("ben_ju_tun_chi_yu_zhong_ming")),
		"ben_ju_sha_shou_ming": String(zb.get("ben_ju_sha_shou_ming")),
		"ben_ju_sha_shou_ti_xing": float(zb.get("ben_ju_sha_shou_ti_xing")),
		"ben_ju_sha_shou_chu_shi": float(zb.get("ben_ju_sha_shou_chu_shi")),
		"ben_ju_fan_sha_kou": int(zb.get("ben_ju_fan_sha_kou")),
	}))
	wen_jian.close()
	return true


func du_zhong_tu() -> Dictionary:
	# 读中途存档：任何失败都返回空字典（调用方据此当"没有存档"处理）
	# JSON 实例的 parse 静默回退：JSON.parse_string 失败会向 Output 打 ERROR，门禁零容忍
	if not FileAccess.file_exists(zhong_tu_lu_jing):
		return {}
	var wen_jian := FileAccess.open(zhong_tu_lu_jing, FileAccess.READ)
	if wen_jian == null:
		return {}
	var wen := wen_jian.get_as_text()
	wen_jian.close()
	var json := JSON.new()
	if json.parse(wen) != OK:
		return {}
	var shu_ju = json.data
	if not (shu_ju is Dictionary):
		return {}
	if int(shu_ju.get("ban_ben", -1)) != ZHONG_TU_BAN_BEN:
		return {}
	if not (shu_ju.get("xing_tai") is String) or String(shu_ju.get("xing_tai")) == "":
		return {}
	return shu_ju


# —— 游玩设置（音量 / 摇杆侧边）：独立文件，与局内存档互不干扰，清档不影响设置 ——

const SHE_ZHI_BAN_BEN := 1  # 设置格式版本；不兼容时整体回退默认


func zai_ru_she_zhi() -> void:
	# 读设置：任何失败都保持默认值，绝不写文件（与 zai_ru 同一套静默回退）
	yin_xiao_yin_liang = 1.0
	bgm_yin_liang = 1.0
	yao_gan_ce = "zuo"
	hua_zhi_feng_ge = "xiang_su"
	if not FileAccess.file_exists(she_zhi_lu_jing):
		return
	var wen_jian := FileAccess.open(she_zhi_lu_jing, FileAccess.READ)
	if wen_jian == null:
		return
	var wen := wen_jian.get_as_text()
	wen_jian.close()
	var json := JSON.new()
	if json.parse(wen) != OK:
		return
	var shu_ju = json.data
	if not (shu_ju is Dictionary):
		return
	if int(shu_ju.get("ban_ben", -1)) != SHE_ZHI_BAN_BEN:
		return
	var yin_xiao = shu_ju.get("yin_xiao", 1.0)
	if _shi_shu_zi(yin_xiao):
		yin_xiao_yin_liang = clampf(float(yin_xiao), 0.0, 1.0)
	var bgm = shu_ju.get("bgm", 1.0)
	if _shi_shu_zi(bgm):
		bgm_yin_liang = clampf(float(bgm), 0.0, 1.0)
	if String(shu_ju.get("yao_gan_ce", "zuo")) == "you":
		yao_gan_ce = "you"
	if String(shu_ju.get("hua_zhi", "xiang_su")) == "jing_dian":
		hua_zhi_feng_ge = "jing_dian"


func xie_she_zhi() -> bool:
	# 写设置：失败只警告（音量存不下来不致命，不该卡住任何流程）
	var wen_jian := FileAccess.open(she_zhi_lu_jing, FileAccess.WRITE)
	if wen_jian == null:
		push_warning("CunDang 无法写入设置: " + she_zhi_lu_jing)
		return false
	wen_jian.store_string(JSON.stringify({
		"ban_ben": SHE_ZHI_BAN_BEN,
		"yin_xiao": yin_xiao_yin_liang,
		"bgm": bgm_yin_liang,
		"yao_gan_ce": yao_gan_ce,
		"hua_zhi": hua_zhi_feng_ge,
	}))
	wen_jian.close()
	return true


func an_bian_hao_zhao_xing_tai(bian_hao: StringName) -> XingTai:
	# 按 id 查形态资源：主界面"继续游戏"重建账本形态引用用（查不到返回 null，由调用方回退）
	return _zhao_xing_tai(bian_hao)


func shi_fou_shou_ju() -> bool:
	# C：只在「0 胜 + 首局脚本没跑过」时启动教学时间轴；通关后不再触发
	return sheng_li_ci_shu == 0 and not shou_ju_jiao_ben_yi_zhi_xing


func biao_ji_shou_ju_jiao_ben() -> void:
	# C：首局脚本跑过就打标记写档；重复调用幂等
	if shou_ju_jiao_ben_yi_zhi_xing:
		return
	shou_ju_jiao_ben_yi_zhi_xing = true
	bao_cun()


func ji_wu_zei_shou_sha() -> bool:
	# 批次 37：首次击杀大王乌贼 → 成就值 +15（余额/累计同步）+ 跨局持久记档；重复击杀不再发
	if yi_sha_wu_zei:
		return false
	yi_sha_wu_zei = true
	cheng_jiu_zhi += WU_ZEI_SHOU_SHA_JIA
	lei_ji_cheng_jiu_zhi += WU_ZEI_SHOU_SHA_JIA
	bao_cun()
	return true


func qu_zhu_dong_bao_di() -> bool:
	# E2：消费「下局首次三选一必含进攻主动」欠账；消费后立刻写档，跨启动也只生效一次
	var you := you_dai_zhu_dong_bao_di
	if you:
		you_dai_zhu_dong_bao_di = false
		bao_cun()
	return you


func jie_suan_ben_ju(jie_guo: int, zhang_ben = null) -> Dictionary:
	# B1/B2/B3：每局结束都入账——死亡/失败也拿保底（不再只有胜利才有成就值）
	# zhang_ben 可传账本节点或字典（--script 测试用字典喂数据）；默认查 /root/ZhangBen
	var zb = zhang_ben
	if zb == null:
		zb = get_node_or_null("/root/ZhangBen")
	if zb == null:
		return {}
	var dang_ji := int(_qu(zb, "deng_ji", 0))
	var ji_sha := int(_qu(zb, "ben_ju_ji_sha_shu", 0))
	var tun_chi := int(_qu(zb, "ben_ju_tun_chi_shu", 0))
	var diao_rou := float(_qu(zb, "ben_ju_diao_rou_liang", 0.0))
	var miao := maxf(0.0, float(_qu(zb, "ju_nei_shi_jian", 0.0)))
	var fen := int(floor(miao / 60.0))
	var tong_guan := 50 if jie_guo == JIE_JU_SHENG_LI else 0
	var qiang_du := _ji_suan_qiang_du(zb)
	# 首次吞噬新鱼种：跨局集合求差，每局限计 5 个（之后仍记入图鉴/持久集合，只是不再计费）
	var xin_id: Array[StringName] = []
	var xin_ming: Array[String] = []
	var tun_ids = _qu(zb, "ben_ju_tun_chi_yu_zhong", [])
	var tun_ming = _qu(zb, "ben_ju_tun_chi_yu_zhong_ming", [])
	if tun_ids is Array:
		for i in tun_ids.size():
			var yz_id := StringName(str(tun_ids[i]))
			if yz_id == &"" or yi_chi_yu_zhong.has(yz_id):
				continue
			xin_id.append(yz_id)
			var ming := String(yz_id)
			if tun_ming is Array and i < tun_ming.size():
				ming = str(tun_ming[i])
			xin_ming.append(ming)
	var ji_fei := mini(xin_id.size(), 5)
	var cheng_jiu := 10 + dang_ji * 2 + ji_sha + fen * 2 + tong_guan + ji_fei * 5
	# 明细（结算页 B2③ 逐条展示）
	var ming_xi: Array[String] = []
	ming_xi.append("参战保底 +10")
	ming_xi.append("体型 Lv.%d +%d" % [dang_ji, dang_ji * 2])
	ming_xi.append("击杀 %d +%d" % [ji_sha, ji_sha])
	ming_xi.append("存活 %d 分钟 +%d" % [fen, fen * 2])
	if tong_guan > 0:
		ming_xi.append("击沉机器船 +50")
	if ji_fei > 0:
		ming_xi.append("首次吞噬新鱼种 %d ×5 +%d" % [ji_fei, ji_fei * 5])
	# 入账：余额与累计同时加；持久集合记录本局所有新鱼种（计费只取前 5）
	cheng_jiu_zhi += cheng_jiu
	lei_ji_cheng_jiu_zhi += cheng_jiu
	for yz_id in xin_id:
		if not yi_chi_yu_zhong.has(yz_id):
			yi_chi_yu_zhong.append(yz_id)
	var jiu_sheng := sheng_li_ci_shu
	var jiu_lei := lei_ji_cheng_jiu_zhi - cheng_jiu
	var jie_suo_qian := {}
	for xt in _xing_tai_zu:
		jie_suo_qian[xt.bian_hao] = _pan_duan_jie_suo(xt, jiu_sheng, jiu_lei)
	if jie_guo == JIE_JU_SHENG_LI:
		sheng_li_ci_shu += 1
		ya_li_xiu_zheng = mini(2, ya_li_xiu_zheng + 1)  # E2：通关者下局压力 +
	elif qiang_du >= 10:
		ya_li_xiu_zheng = maxi(-2, ya_li_xiu_zheng - 1)  # E2：构筑成形仍死亡 → 下局宽松
	else:
		you_dai_zhu_dong_bao_di = true  # E2：构筑没成形 → 下局首次三选一保底进攻主动
	# D：扫一遍新跨过门槛的形态（成就/通关两种来源；广告位只认已看广告集合）
	var xin_jie_suo: Array[XingTai] = []
	for xt in _xing_tai_zu:
		if not bool(jie_suo_qian.get(xt.bian_hao, false)) and shi_fou_jie_suo(xt.bian_hao):
			xin_jie_suo.append(xt)
	shang_ci_xin_jie_suo.assign(xin_jie_suo)
	# 批次 44：形态解锁成就 → 珍珠奖励（表写死 CHENG_JIU_ZHEN_ZHU；防重发在发放口兜底）
	for xt in xin_jie_suo:
		var jiang: int = int(CHENG_JIU_ZHEN_ZHU.get(xt.bian_hao, 0))
		if jiang > 0:
			ling_cheng_jiu_jiang(xt.bian_hao, jiang)
	# B2③：最近可购形态差额（余额+本局之后看）
	var dui_huan := _zui_jin_dui_huan()
	var jie_suan := {
		"jie_guo": jie_guo,
		"deng_ji": dang_ji,
		"ji_sha": ji_sha,
		"tun_chi": tun_chi,
		"diao_rou": diao_rou,
		"sheng_cun": miao,
		"sheng_cun_min": fen,
		"qiang_du": qiang_du,
		"cheng_jiu": cheng_jiu,
		"ming_xi": ming_xi,
		"lei_ji": lei_ji_cheng_jiu_zhi,
		"yu_e": cheng_jiu_zhi,
		"xin_yu_zhong": xin_ming,
		"xin_jie_suo": xin_jie_suo,
		"sha_shou_ming": str(_qu(zb, "ben_ju_sha_shou_ming", "")),
		"sha_shou_sheng_yu": int(round(float(_qu(zb, "ben_ju_sha_shou_chu_shi", 0.0)) / maxf(float(_qu(zb, "ben_ju_sha_shou_ti_xing", 0.0)), 0.001) * 100.0)) if float(_qu(zb, "ben_ju_sha_shou_chu_shi", 0.0)) > 0.0 else 0,
		"fan_sha_kou": int(_qu(zb, "ben_ju_fan_sha_kou", 0)),
		"dui_huan_ming": str(dui_huan.get("ming", "")),
		"dui_huan_cha": int(dui_huan.get("cha", 0)),
		"tong_guan_ci_shu": sheng_li_ci_shu,
	}
	# 击杀者剩余比例按「当前体型 / 初始体型」算：上面直接按账本函数口径重算，避免 UI 再推
	jie_suan["sha_shou_sheng_yu"] = _sha_shou_sheng_yu_bi(zb)
	shang_ci_jie_suan = jie_suan
	bao_cun()
	return jie_suan


func _sha_shou_sheng_yu_bi(zb) -> int:
	# B2 文案 X%：击杀者当前体型 / 出场体型（无记录时 0）
	var chu := float(_qu(zb, "ben_ju_sha_shou_chu_shi", 0.0))
	var dang := float(_qu(zb, "ben_ju_sha_shou_ti_xing", 0.0))
	if chu <= 0.0:
		return 0
	return int(round(clampf(dang / chu, 0.0, 1.0) * 100.0))


func _ji_suan_qiang_du(zb) -> int:
	# E1：强度 = 主动技数 ×3 + 被动总档位 ×2 + 专属技持有 ×4 + 最终体型等级
	var zhu_dong = _qu(zb, "zhu_dong_zu", [])
	var zhu_dong_shu: int = zhu_dong.size() if zhu_dong is Array else 0
	var bei_dong_dang := 0
	var ceng = _qu(zb, "bei_dong_ceng", {})
	if ceng is Dictionary:
		for jian in ceng:
			bei_dong_dang += int(ceng[jian])
	var zhuan_shu := 0
	var yi_jing := {}
	var yi_xuan = _qu(zb, "yi_xuan_neng_li", [])
	if yi_xuan is Array:
		for neng in yi_xuan:
			if neng != null and neng.shi_zhuan_shu() and not yi_jing.has(neng.bian_hao):
				yi_jing[neng.bian_hao] = true
				zhuan_shu += 1
	return zhu_dong_shu * 3 + bei_dong_dang * 2 + zhuan_shu * 4 + int(_qu(zb, "deng_ji", 0))


func _zui_jin_dui_huan() -> Dictionary:
	# B2③：在所有未解锁（也没买断）的形态里，找差额绝对值最小的一项
	var ming := ""
	var cha := 0
	var zui_cha := 1 << 30
	for xt in _xing_tai_zu:
		if shi_fou_jie_suo(xt.bian_hao):
			continue
		var dai := xing_tai_cheng_jiu_dai_jia(xt)
		var cha_zhi := dai - cheng_jiu_zhi
		if absi(cha_zhi) < zui_cha:
			zui_cha = absi(cha_zhi)
			ming = xt.ming_zi
			cha = cha_zhi
	return {"ming": ming, "cha": cha}


func _qu(zb, jian: String, mo_ren = null):
	# 统一取值：账本节点 / 测试字典都能读；Node.get 读不到时给默认值
	if zb is Dictionary:
		return zb.get(jian, mo_ren)
	if zb is Object:
		var zhi = zb.get(jian)
		return mo_ren if zhi == null else zhi
	return mo_ren


func ji_lu_sheng_li() -> Array[XingTai]:
	# 兼容旧调用：按当前账本状态记一次胜利（B1 公式在 jie_suan_ben_ju；无账本时给保底 10）
	var jie_guo := {}
	# 裸实例（--script 测试）不在场景树里：绝对路径 get_node 会报 ERROR，
	# 直接走无账本保底分支，别让门禁被 ERROR 污染
	if is_inside_tree():
		jie_guo = jie_suan_ben_ju(JIE_JU_SHENG_LI)
	if jie_guo.is_empty():
		_ji_sheng_bao_di()
	return shang_ci_xin_jie_suo


func _ji_sheng_bao_di() -> void:
	# 无账本保底：胜场 +1，余额与累计成就各 +10（不叠加 B1 胜利的击沉机器船 +50）
	# 解锁差集按 D 的四类来源重算，让 --script 旧测试也能看到真实的新解锁提示
	var jiu_sheng := sheng_li_ci_shu
	var jiu_lei := lei_ji_cheng_jiu_zhi
	sheng_li_ci_shu += 1
	cheng_jiu_zhi += CHENG_JIU_MEI_CI
	lei_ji_cheng_jiu_zhi += CHENG_JIU_MEI_CI
	var xin_jie_suo: Array[XingTai] = []
	for xt in _xing_tai_zu:
		if not _pan_duan_jie_suo(xt, jiu_sheng, jiu_lei) and _pan_duan_jie_suo(xt, sheng_li_ci_shu, lei_ji_cheng_jiu_zhi):
			xin_jie_suo.append(xt)
	shang_ci_xin_jie_suo.assign(xin_jie_suo)
	bao_cun()


func get_xin_jie_suo() -> Array[XingTai]:
	var jie_guo: Array[XingTai] = []
	jie_guo.assign(shang_ci_xin_jie_suo)
	return jie_guo


func qu_xin_jie_suo() -> Array[XingTai]:
	# 结算页消费一次解锁提示；消费后清空，死亡/失败不会显示上一局残留
	var jie_guo: Array[XingTai] = []
	jie_guo.assign(shang_ci_xin_jie_suo)
	shang_ci_xin_jie_suo.clear()
	return jie_guo


func shi_fou_jie_suo(bian_hao: StringName) -> bool:
	# 成就商店买断的形态也算解锁（批次 15：花成就值购买，开局直接可选）
	if yong_jiu_xing_tai.has(bian_hao):
		return true
	var xt := _zhao_xing_tai(bian_hao)
	if xt == null:
		return false
	return _pan_duan_jie_suo(xt, sheng_li_ci_shu, lei_ji_cheng_jiu_zhi)


func _pan_duan_jie_suo(xt: XingTai, sheng: int, lei_ji: int) -> bool:
	# D 解锁分派：默认免费 / 广告 / 累计成就值 / 累计通关
	match xt.jie_suo_fang_shi:
		"mian":
			return true
		"guang_gao":
			return yi_kan_guang_gao.has(xt.bian_hao)
		"cheng_jiu":
			return lei_ji >= xt.jie_suo_can_shu
		"tong_guan":
			return sheng >= xt.jie_suo_can_shu
	# 旧数据/未知方式：退回旧字段的胜场阈值（保证旧 .tres 行为不变）
	return sheng >= xt.jie_suo_sheng_li_ci_shu


func jie_suo_ti_shi(xt: XingTai) -> String:
	# 选择页锁定卡文案：按 D 的解锁来源给一句人话
	if xt == null:
		return ""
	match xt.jie_suo_fang_shi:
		"guang_gao":
			return "看广告解锁（敬请期待）"
		"cheng_jiu":
			return "累计成就值 %d 解锁（当前 %d）" % [xt.jie_suo_can_shu, lei_ji_cheng_jiu_zhi]
		"tong_guan":
			return "累计通关 %d 次解锁（当前 %d）" % [xt.jie_suo_can_shu, sheng_li_ci_shu]
	return "胜利 %d 次解锁（当前 %d 次）" % [xt.jie_suo_sheng_li_ci_shu, sheng_li_ci_shu]


func shi_fou_guang_gao_jie_suo(bian_hao: StringName) -> bool:
	# 广告位判定：D 规定 TapTap SDK 未接入前置灰；这里只提供数据钩子
	return yi_kan_guang_gao.has(bian_hao)


func ke_xuan_xing_tai() -> Array[XingTai]:
	var jie_guo: Array[XingTai] = []
	for xt in _xing_tai_zu:
		if shi_fou_jie_suo(xt.bian_hao):
			jie_guo.append(xt)
	return jie_guo


func suo_you_xing_tai() -> Array[XingTai]:
	var jie_guo: Array[XingTai] = []
	jie_guo.assign(_xing_tai_zu)
	return jie_guo


func dang_qian_xing_tai() -> XingTai:
	var xt := _zhao_xing_tai(dang_qian_bian_hao)
	if xt == null or not shi_fou_jie_suo(dang_qian_bian_hao):
		return _zhao_xing_tai(MO_REN_BIAN_HAO)
	return xt


func xuan_ze(bian_hao: StringName) -> bool:
	# 选择形态：未知或未解锁一律拒绝；成功才写档
	if not shi_fou_jie_suo(bian_hao):
		return false
	dang_qian_bian_hao = bian_hao
	bao_cun()
	return true


func tiao_shi_jie_suo_quan_bu() -> void:
	# 仅编辑器调试按钮：按 D 的三种来源全部满足，解锁全部形态
	# 成就来源抬高「累计成就」而不是余额：不会凭空多出可消费的成就值
	var zui_gao_sheng := 0
	var zui_gao_lei := 0
	for xt in _xing_tai_zu:
		zui_gao_sheng = maxi(zui_gao_sheng, xt.jie_suo_sheng_li_ci_shu)
		if xt.jie_suo_fang_shi == "tong_guan":
			zui_gao_sheng = maxi(zui_gao_sheng, xt.jie_suo_can_shu)
		elif xt.jie_suo_fang_shi == "cheng_jiu":
			zui_gao_lei = maxi(zui_gao_lei, xt.jie_suo_can_shu)
		elif xt.jie_suo_fang_shi == "guang_gao" and not yi_kan_guang_gao.has(xt.bian_hao):
			yi_kan_guang_gao.append(xt.bian_hao)
	sheng_li_ci_shu = maxi(sheng_li_ci_shu, zui_gao_sheng)
	lei_ji_cheng_jiu_zhi = maxi(lei_ji_cheng_jiu_zhi, zui_gao_lei)
	bao_cun()


func tiao_shi_qing_chu_jin_du() -> void:
	# 仅编辑器调试按钮：进度归零、当前形态回默认、成就一并清空（调试口径一致）
	sheng_li_ci_shu = 0
	cheng_jiu_zhi = 0
	lei_ji_cheng_jiu_zhi = 0
	ya_li_xiu_zheng = 0
	you_dai_zhu_dong_bao_di = false
	shou_ju_jiao_ben_yi_zhi_xing = false
	yi_sha_wu_zei = false
	wu_jin_zui_gao_ceng = 0  # 批次 38：无尽最高层数也属进度，清进度一并清掉
	zhen_zhu_shu = 0  # 批次 39：珍珠与商店等级同属进度，清进度一并清掉
	shang_dian_deng_ji.clear()
	dang_qian_pi_fu = &""  # 批次 45：皮肤解锁随等级表清空，装备一并回默认原色
	yong_jiu_xing_tai.clear()
	dang_qian_bian_hao = MO_REN_BIAN_HAO
	shang_ci_xin_jie_suo.clear()
	shang_ci_jie_suan.clear()
	yi_dian_liang_jin_hua.clear()  # 图鉴点亮也算进度：清进度一并清掉
	yi_chi_yu_zhong.clear()
	yi_kan_guang_gao.clear()
	yi_ling_cheng_jiu.clear()  # 批次 44：成就珍珠/海区奖励属进度，清进度一并清掉
	yi_ling_hai_qu.clear()
	lei_ji_tun_chi_shu = 0
	lei_ji_kai_kuang_shu = 0
	mei_ri_zui_gao_fen.clear()  # 批次 46：每日挑战成绩属进度，清进度一并清掉
	last_ri_qi = ""
	yi_sha_jing_ying.clear()  # 批次 54：精英猎杀记档属进度，清进度一并清掉
	yi_ling_tu_jian_jiang.clear()  # 批次 66：图鉴收录奖励属进度，清进度一并清掉（重收录可再领）
	bao_cun()


# —— 成就商店（批次 15 改版）：通关得成就值，花成就值买断形态（进化形态 + 鱼种）——

func xing_tai_cheng_jiu_dai_jia(xt: XingTai) -> int:
	# 价格按自然解锁门槛分四档：越难自然解锁的越贵；广告位形态原设计付费解锁，最贵
	if xt == null:
		return 0
	match xt.jie_suo_fang_shi:
		"tong_guan":
			return XING_TAI_JIA_TONG_GUAN
		"cheng_jiu":
			return XING_TAI_JIA_CHENG_JIU
		"guang_gao":
			return XING_TAI_JIA_GUANG_GAO
	return XING_TAI_JIA_SHENG_LI  # "sheng_li" 及缺省：最快自然解锁，最便宜


func you_yong_jiu_xing_tai(bian_hao: StringName) -> bool:
	return yong_jiu_xing_tai.has(bian_hao)


func jie_suo_xing_tai_yong_jiu(bian_hao: StringName) -> bool:
	# 成就商店买形态唯一入口：校验存在/未解锁/未买断/余额，扣分写档；失败不改任何状态
	# 买断即 shi_fou_jie_suo 为真 → 形态选择页直接可选
	var xt := _zhao_xing_tai(bian_hao)
	if xt == null or shi_fou_jie_suo(bian_hao):
		return false
	var dai_jia := xing_tai_cheng_jiu_dai_jia(xt)
	if cheng_jiu_zhi < dai_jia:
		return false
	cheng_jiu_zhi -= dai_jia
	yong_jiu_xing_tai.append(bian_hao)
	bao_cun()
	return true


func tiao_shi_jia_cheng_jiu(shu_liang: int) -> void:
	# 仅编辑器调试按钮：给成就值试玩成就页（导出包不出现）
	cheng_jiu_zhi = maxi(0, cheng_jiu_zhi + shu_liang)
	bao_cun()


func chong_zhi_cheng_jiu() -> void:
	# 成就页「重置成就」：清空已买断的形态，并把花掉的成就值按原价退回。
	# 结算口径 = 已用掉的 + 还没用的：重置只清买断形态，不动玩家的成就值总额。
	# 先遍历形态算返还、再清列表——顺序反了就只能退回 0。
	# 胜场、当前形态、图鉴点亮、中途存档都不动——那些属于“进度/选角”，不是成就账本。
	var tui_hui := 0
	for id in yong_jiu_xing_tai:
		var xt := _zhao_xing_tai(id)
		if xt != null:
			tui_hui += xing_tai_cheng_jiu_dai_jia(xt)
	cheng_jiu_zhi += tui_hui
	yong_jiu_xing_tai.clear()
	bao_cun()


func _on_jin_hua_wan_cheng(jin_hua: JinHua) -> void:
	# 局内进化完成：图鉴永久点亮并立刻写档（玩家直接关游戏也不丢记录）
	if jin_hua != null:
		dian_liang_jin_hua(jin_hua.bian_hao)


# —— 图鉴点亮：进化过一次即永久解锁图鉴卡（局内仍是每局一次） ——

func dian_liang_jin_hua(bian_hao: StringName) -> bool:
	# 点亮唯一入口：未知 id 拒绝、重复调用幂等（返回 false = 本来就没亮/不是合法形态）
	if JinHuaKu.zhao(bian_hao) == null or yi_dian_liang_jin_hua.has(bian_hao):
		return false
	yi_dian_liang_jin_hua.append(bian_hao)
	bao_cun()
	return true


func shi_fou_dian_liang(bian_hao: StringName) -> bool:
	return yi_dian_liang_jin_hua.has(bian_hao)


# —— 批次 44：成就珍珠奖励 + 图鉴集齐海区奖励（长线目标闭环） ——

func ling_cheng_jiu_jiang(id: StringName, jiang: int) -> bool:
	# 成就珍珠奖励唯一发放口：已发不重发（yi_ling_cheng_jiu 跨局持久）；
	# 入账走 ZhenZhu 唯一收口；珍珠系统不在树（--script 纯逻辑测试）时不标记不发放，
	# 下次达成再试——保证「标记」与「入账」同发不脱节
	if jiang <= 0 or yi_ling_cheng_jiu.has(id):
		return false
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen == null:
		return false
	yi_ling_cheng_jiu.append(id)
	zhen.jia_shu(jiang)
	cheng_jiu_da_cheng.emit(_cheng_jiu_ming(id), jiang)
	bao_cun()
	return true


func ji_sha_jing_ying(pian: int) -> bool:
	# 批次 54：精英被猎杀记档唯一入口（跨局持久，图鉴精英标记数据源）。
	# 首次记档返回 true；同区重复猎杀返回 false（不掉档，掉珍珠照常——巢穴会冷却重生）。
	# 现存精英全部猎杀 → 自动领 lie_sha_jing_ying 成就（发放口 ling_cheng_jiu_jiang 自带防重发）。
	# 批次 78：无鱼区（表外 pian）拒绝记档——旧档残留的裁区记录不顶数，成就按表内区覆盖判定
	if pian < 0 or pian >= JING_YING_MU_BIAO or not JING_YING_YU_ZU.has(pian) \
			or yi_sha_jing_ying.has(pian):
		return false
	yi_sha_jing_ying.append(pian)
	bao_cun()
	if _jing_ying_quan_sha():
		ling_cheng_jiu_jiang(&"lie_sha_jing_ying", int(CHENG_JIU_ZHEN_ZHU[&"lie_sha_jing_ying"]))
	return true


func _jing_ying_quan_sha() -> bool:
	# 批次 78：猎杀精英成就判定按 JING_YING_YU_ZU 现存精英区覆盖推导——
	# 旧档里已裁区（0/2/3/5/6）的猎杀残留不参与计数，防止成就提前误发
	for pian in JING_YING_YU_ZU:
		if not yi_sha_jing_ying.has(pian):
			return false
	return true


func _cheng_jiu_ming(id: StringName) -> String:
	# 成就显示名：新成就查名表；形态成就用形态名
	if CHENG_JIU_MING.has(id):
		return String(CHENG_JIU_MING[id])
	var xt := _zhao_xing_tai(id)
	return xt.ming_zi if xt != null else String(id)


func jian_cha_lian_ji_cheng_jiu(lian: int) -> bool:
	# 单局连击成就（lian_ji.gd ji_yi_kou 广播后调用；防重发在发放口兜底）
	if lian < LIAN_JI_MU_BIAO:
		return false
	return ling_cheng_jiu_jiang(&"lian_ji_50", int(CHENG_JIU_ZHEN_ZHU[&"lian_ji_50"]))


func ji_yu_zhong_tun_shi(yu_zhong_id: StringName) -> void:
	# 局内吞鱼实时入账（yu.gd _chi_diao 调用）：跨局吞噬计数 + 海区集齐/九区通吃检查
	lei_ji_tun_chi_shu += 1
	_jian_cha_ji_shu_cheng_jiu()
	jian_cha_hai_qu_ji_qi()
	if _jiu_qu_da_wei_yi_man(_chi_guo_he_ji()):
		ling_cheng_jiu_jiang(&"jiu_qu_da_wei", int(CHENG_JIU_ZHEN_ZHU[&"jiu_qu_da_wei"]))
	ji_tu_jian_shou_lu(yu_zhong_id)  # 批次 66：图鉴首次收录珍珠奖励（收录瞬间一次性发放；防重发在发放口）


func ji_tu_jian_shou_lu(yu_zhong_id: StringName) -> bool:
	# 批次 66：图鉴首次收录珍珠奖励唯一发放口。吃鱼收录走 ji_yu_zhong_tun_shi，boss 击败收录走
	# 鲸鲨/大王乌贼/深渊利维坦击杀口——都汇到本方法，防重发双保险：已发奖（yi_ling_tu_jian_jiang）
	# 或旧档已收录（yi_chi_yu_zhong）不回溯；珍珠系统不在树（--script 纯逻辑测试）时不标记不发放
	var jiang := int(TU_JIAN_SHOU_LU_ZHEN_ZHU.get(yu_zhong_id, 0))
	if yu_zhong_id == &"" or jiang <= 0:
		return false
	if yi_ling_tu_jian_jiang.has(yu_zhong_id) or yi_chi_yu_zhong.has(yu_zhong_id):
		return false
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen == null:
		return false
	yi_ling_tu_jian_jiang.append(yu_zhong_id)
	zhen.jia_shu(jiang)  # 入账即写盘（jia_shu 内部 bao_cun），「标记」与「入账」同发不脱节
	tu_jian_shou_lu_jiang_li.emit(_yu_zhong_ming(yu_zhong_id), jiang)
	return true


func _yu_zhong_ming(yu_zhong_id: StringName) -> String:
	# 收录横幅用鱼种显示名：按 id 加载鱼种资源（查不到回退 id 本名）
	var zhong := load("res://data/yuzhong/%s.tres" % yu_zhong_id) as YuZhong
	return zhong.ming_zi if zhong != null else String(yu_zhong_id)


func ji_lei_ji_kai_kuang(shu: int) -> void:
	# 局内开采矿实时入账（zhen_zhu_kuang.gd kai_cai 调用）
	lei_ji_kai_kuang_shu += maxi(shu, 0)
	_jian_cha_ji_shu_cheng_jiu()


func _jian_cha_ji_shu_cheng_jiu() -> void:
	# 计数型成就检查：吃满 500 条鱼 / 开采 10 个珍珠矿（计数内存累加，发放/结算时落盘）
	if lei_ji_tun_chi_shu >= TUN_CHI_MU_BIAO:
		ling_cheng_jiu_jiang(&"tun_chi_500", int(CHENG_JIU_ZHEN_ZHU[&"tun_chi_500"]))
	if lei_ji_kai_kuang_shu >= KAI_KUANG_MU_BIAO:
		ling_cheng_jiu_jiang(&"kai_kuang_10", int(CHENG_JIU_ZHEN_ZHU[&"kai_kuang_10"]))


func _chi_guo_he_ji() -> Dictionary:
	# 吃过鱼种合集 = 跨局档 yi_chi_yu_zhong ∪ 本局 ZhangBen.ben_ju_tun_chi_yu_zhong
	# （图鉴解锁口径：局内吃过立刻算，结算才归档跨局集合）
	var he_ji := {}
	for id in yi_chi_yu_zhong:
		he_ji[id] = true
	var zb := get_node_or_null("/root/ZhangBen")
	if zb != null:
		var ben = zb.get("ben_ju_tun_chi_yu_zhong")
		if ben is Array:
			for id in ben:
				he_ji[StringName(id)] = true
	return he_ji


func _jiu_qu_da_wei_yi_man(he_ji: Dictionary) -> bool:
	# 九区通吃成就：九个海区的十一条专属鱼全部吃过（批次 76 裁掉幽光晶蝶鱼后 12→11）
	for pian in HAI_QU_YU_ZU:
		for id in HAI_QU_YU_ZU[pian]:
			if not he_ji.has(id):
				return false
	return true


func shi_fou_hai_qu_ji_qi(pian: int, he_ji: Dictionary = {}) -> bool:
	# 该海区全部专属鱼都吃过（he_ji 缺省 = 只看跨局档；局内检查传合集）
	var ming_dan: Array = HAI_QU_YU_ZU.get(pian, [])
	for id in ming_dan:
		if not he_ji.has(id):
			return false
	return not ming_dan.is_empty()


func jian_cha_hai_qu_ji_qi() -> Array[int]:
	# 图鉴集齐海区检查 → 发永久加成（该区矿产量 +HAI_QU_KUANG_JIA、专属鱼权重 ×HAI_QU_SHUA_YU_BEI）
	# 返回本次新集齐的海区（空 = 没有新发）；重复检查不重发（yi_ling_hai_qu 跨局持久）
	var he_ji := _chi_guo_he_ji()
	var xin: Array[int] = []
	for pian in range(9):
		if yi_ling_hai_qu.has(pian):
			continue
		if not shi_fou_hai_qu_ji_qi(pian, he_ji):
			continue
		yi_ling_hai_qu.append(pian)
		xin.append(pian)
	if xin.is_empty():
		return xin
	bao_cun()
	for pian in xin:
		hai_qu_ji_qi_da_cheng.emit(pian, HAI_QU_KUANG_JIA)
	return xin


func yi_dian_liang_ming_dan() -> Array[StringName]:
	# 只读副本：图鉴按它决定灰显，外部别直接改内部数组
	var jie_guo: Array[StringName] = []
	jie_guo.assign(yi_dian_liang_jin_hua)
	return jie_guo


func _on_ju_jie_shu(jie_guo: int) -> void:
	# 一局打完（胜/负/死）都走 B1 结算入账；中途存档随即作废
	# 成就/解锁/压力修正都在 jie_suan_ben_ju 里一次写完并落盘
	qing_chu_zhong_tu()
	jie_suan_ben_ju(jie_guo)


func _zhao_xing_tai(bian_hao: StringName) -> XingTai:
	for xt in _xing_tai_zu:
		if xt.bian_hao == bian_hao:
			return xt
	return null


func _shi_shu_zi(zhi) -> bool:
	# JSON 的数字统一是 float，不能只认 TYPE_INT
	var lei_xing := typeof(zhi)
	return lei_xing == TYPE_INT or lei_xing == TYPE_FLOAT
