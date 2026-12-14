class_name WuJinChao
extends Node
# 批次 38（2026-12-04）无尽船潮调度器：终局续玩——结局画面选「进入无尽模式」后，
# 机械船按「层」无限再临。层规则（纯函数 chuan_xing_for_ceng 拍板固定档）：
#   · 每层一艘船；3 的倍数层固定重现猎杀舰（第 3 层起），其余层四船按档案轮转（鱼叉→渔网→导弹→航母循环）
#   · 每层敌人成长：血量/伤害 ×(1+0.25×层号)（层号注入船的 wu_jin_ceng，船在 _ready/_shang_hai_bei 自算）
#   · 沉一艘进下一层：层间整备 CENG_XIU_MIAO 秒，横幅「无尽第 N 层」
# 互斥顺延：鲸鲨追击战/大王乌贼战/随机事件进行中 → 船潮整段顺延（zai_bei_zhan_yong 同口径三查）；
#   无尽船在场时 Main.ji_qi_chuan 持有它，大王乌贼/随机事件按既有规则顺延（零新增代码）。
# 死亡收口：ZhangBen.shou_shang 无尽期把结局改写 SI_WANG 并广播结算（真正结局），
#   这里等沉没演出走完盖无尽终局画面（wu_jin_jie_ju.gd：层数/击沉船数/存活时长 + CunDang 最高层数）。
# 批次 48（2026-12-05）boss 层：每 5 层固定遭遇一个 boss（鲸鲨→大王乌贼→利维坦轮换），拉出节奏峰值——
#   · 层号 %5==0 进层即强制触发（无视乌贼/利维坦等级门槛），boss 优先：船潮整段顺延到 boss 收口（波次感）；
#   · 血量按层系数缩放：沿用各 boss 现有公式 ×(1+0.25×层号)（与船潮同一条成长曲线；
#     利维坦自带层档传 0，防与层系数双重缩放）；
#   · 15 层等「boss 层 ∩ 猎杀舰层」并存口径：boss 优先、猎杀舰照常刷（chuan_xing_for_ceng 不改写，
#     boss 收口后船潮照常降临猎杀舰）；
#   · 与随机遭遇调度互斥（扩展批次 47 双向口径）：boss 层遭遇挂起大王乌贼/利维坦/随机事件的普通判定；
#   · 击杀奖励：该 boss 基础珍珠掉落 ×1.5（BOSS_JIANG_BEI，int 取整）+ 横幅「boss 层挑战成功」；
#   · 脱战（乌贼 20 秒不见/利维坦逃出）→ boss 层标记按层重置，同层重进仍会再触发；死亡收口清占用。
# 手动模式（shou_dong_mo_shi）与 tui_jin(miao) 收口同 wu_zei_zao_yu.gd 的测试口径。

const SHOU_CENG_DENG_MIAO := 2.0   # 进入无尽到第一层船降临的等待秒数（留读横幅的时间）
const CENG_XIU_MIAO := 3.0        # 层间整备秒数：沉船后喘口气，下一层船再降临
const WEN_KAI_QI := "无尽海域开启"
const WEN_CENG := "无尽第 %d 层：%s再临！"
const WEN_CHEN := "%s沉没！下一层将至……"
# 批次 48：boss 层常量（口径全部拍死，可测）
const BOSS_CENG_ZHOU_QI := 5        # 每 5 层一个 boss 层（层号 %5==0：5/10/15/…）
const BOSS_JIANG_BEI := 1.5         # boss 层击杀珍珠加成：基础掉落 ×1.5（int 取整）
const SHA_YU_ZHONG := preload("res://data/yuzhong/fen_yu.tres")
const ZEI_JIAO_BEN := preload("res://scripts/da_wang_wu_zei.gd")
const ZEI_YU_ZHONG := preload("res://data/yuzhong/da_wang_wu_zei.tres")
const LI_JIAO_BEN := preload("res://scripts/shen_yuan_li_wei_tan.gd")
const LI_YU_ZHONG := preload("res://data/yuzhong/shen_yuan_li_wei_tan.tres")
const YU_NPC_CHANGJING := preload("res://scenes/YuNpc.tscn")
const BOSS_MING: Array[String] = ["鲸鲨", "大王乌贼", "深渊利维坦"]
const BOSS_DI_DIAO: Array[int] = [15, 12, 20]  # 基础珍珠掉落（对齐 ZhenZhu.JING_SHA/WU_ZEI/LI_WEI_TAN_DI_DIAO）
const WEN_BOSS := "第 %d 层 · boss 层：%s"
const WEN_BOSS_SHENG := "boss 层挑战成功！+%d 珍珠"

var shou_dong_mo_shi := false     # 手动模式：_process 不跑，测试用 tui_jin 一格一格推
var wan_jia: Yu = null            # 玩家（Main 注入；造船要挂它）
var zhu_chang: Node = null        # 主场景（Main 注入：造船/横幅/终局画面都借它的口）
var chuan: JiQiChuan = null       # 当前层的船（与 Main.ji_qi_chuan 同一引用，互斥读数复用）
var deng_yu_sheng_yu := 0.0       # 距下一层船降临的剩余秒
var _si_wang_yi_bo := false       # 死亡收口只走一次（终局画面不叠两份）
# 批次 48：boss 层遭遇状态（标记按层重置口径）
var _boss_zhan_chang: Node = null  # 当前 boss 层遭遇的 boss（进层生成、收口清空）
var _boss_zhan_chang_lei := -1     # 当前 boss 的轮换种类（BOSS_MING/BOSS_DI_DIAO 索引）
var _boss_ceng_yi_fa := 0          # 已触发 boss 遭遇的层号（0=无；脱战清零 → 同层可再触发）


func _ready() -> void:
	deng_yu_sheng_yu = SHOU_CENG_DENG_MIAO
	ZhangBen.si_wang.connect(_on_zhang_ben_si_wang)


func _exit_tree() -> void:
	# 场景拆树 / 结束无尽：断开账本死亡信号，防下一次连接重复触发
	if ZhangBen.si_wang.is_connected(_on_zhang_ben_si_wang):
		ZhangBen.si_wang.disconnect(_on_zhang_ben_si_wang)
	_shou_boss()  # 批次 48：调度器拆树时清主场景互斥标志（boss 节点随场景/结束无尽一起拆走）


func _process(delta: float) -> void:
	# 活着且未死亡才走表：进化时停/死亡收口期不推进；手动模式全靠 tui_jin
	# 批次 38：jie_ju 只挡 SI_WANG——胜利结局（SHENG_LI）期间照跑（无尽本来就是胜利后开始）
	if not ZhangBen.wu_jin_zhong or ZhangBen.jin_hua_dong_jie:
		return
	if shou_dong_mo_shi:
		return
	tui_jin(minf(delta, 0.25))


func tui_jin(miao: float) -> void:
	# 时间推进的唯一收口：死亡收口期/进化时停不走表；占用（鲸鲨/乌贼/随机事件）整段顺延；
	# 本层船在场（活着或沉没动画中）不顺延层间整备——层号推进靠沉船信号
	if not ZhangBen.wu_jin_zhong or ZhangBen.jin_hua_dong_jie or ZhangBen.jie_ju == ZhangBen.JieJu.SI_WANG:
		return  # 无尽没开 / 进化时停 / 已死（终局画面在路上）：不再来船
	# 批次 48：boss 层强制遭遇——进层先打 boss（无视等级门槛），打完才放行船潮（波次感）
	if _boss_ceng_dai_da():
		if zai_bei_zhan_yong():
			return  # 别的占用还没收口：boss 遭遇顺延（层标记已立，占用结束下一拍再触发）
		_jiang_lin_boss(ZhangBen.wu_jin_ceng)
		return
	if chuan != null and is_instance_valid(chuan) and not chuan.si_le:
		return
	if zai_bei_zhan_yong():
		return  # 鲸鲨战/乌贼战/随机事件占用：顺延（整备时长不累计，占用结束后重新起算）
	deng_yu_sheng_yu -= miao
	if deng_yu_sheng_yu <= 0.0:
		deng_yu_sheng_yu = CENG_XIU_MIAO  # 防御重置：降临后到沉船信号之间不再重复触发
		_jiang_lin_ceng(ZhangBen.wu_jin_ceng)


static func chuan_xing_for_ceng(ceng: int) -> int:
	# 层 → 船型：3 的倍数层固定重现猎杀舰（批次 38 拍板：不用随机轮次末，固定档可测）；
	# 其余层四船按档案轮转——该层之前经历过的普通层数对 4 取模（1/2/4/5 层 → 鱼0/网1/导2/航3）
	if ceng % 3 == 0:
		return JiQiChuan.CHUAN_XING_MING.size() - 1
	var pu_tong := (ceng - 1) - int(floor(float(ceng - 1) / 3.0))
	return pu_tong % 4


static func boss_zhong_lei_for_ceng(ceng: int) -> int:
	# 批次 48：层 → boss 层轮换（拍死固定档）：层号 %5==0 是 boss 层；
	# 轮换表 鲸鲨→大王乌贼→利维坦 循环，索引 = (层号/5 − 1) % 3——第 5 层从表头鲸鲨起轮
	# （5/10/15 → 鲨/贼/坦，20 起循环）；非 boss 层（含层号 ≤0）返回 -1
	if ceng <= 0 or ceng % BOSS_CENG_ZHOU_QI != 0:
		return -1
	return (int(floor(float(ceng) / float(BOSS_CENG_ZHOU_QI))) - 1) % 3


static func boss_ceng_xue_bei(ceng: int) -> float:
	# 批次 48：boss 层血量层系数——与船潮同一条成长曲线 ×(1+0.25×层号)（复用船体公式）
	return JiQiChuan.wu_jin_cheng_zhang_bei_lv(ceng)


func _jiang_lin_ceng(ceng: int) -> void:
	# 一层降临：横幅 + 造船（Main 造、引用照旧挂 Main.ji_qi_chuan 供血条/互斥/取景复用）
	if chuan != null and is_instance_valid(chuan) and not chuan.si_le:
		return
	if zai_bei_zhan_yong():
		deng_yu_sheng_yu = 0.0  # 插队占用：到点被抢 → 下一拍立即再试
		return
	var bian_hao := chuan_xing_for_ceng(ceng)
	_xian_shi(WEN_CENG % [ceng, JiQiChuan.CHUAN_XING_MING[bian_hao]])
	if zhu_chang != null and zhu_chang.has_method("_sheng_cheng_wu_jin_chuan"):
		zhu_chang.call("_sheng_cheng_wu_jin_chuan", ceng)
		chuan = zhu_chang.get("ji_qi_chuan")


func _boss_ceng_dai_da() -> bool:
	# 批次 48：boss 层待触发口径——当前层是 boss 层、本层还没触发过、场上没有活船
	# （进层时船必已收口；标记按层独立，脱战清零后同层可再触发）
	if ZhangBen.wu_jin_ceng <= 0 or _boss_ceng_yi_fa == ZhangBen.wu_jin_ceng:
		return false
	if boss_zhong_lei_for_ceng(ZhangBen.wu_jin_ceng) < 0:
		return false
	if chuan != null and is_instance_valid(chuan) and not chuan.si_le:
		return false
	return true


func _jiang_lin_boss(ceng: int) -> void:
	# 批次 48：进 boss 层——强制生成轮换 boss（无视乌贼/利维坦等级门槛），挂占用标志 + 横幅
	var lei := boss_zhong_lei_for_ceng(ceng)
	if lei < 0:
		return
	_boss_ceng_yi_fa = ceng  # 先立标记：boss 层每层只触发一次（脱战收口清零重触发）
	var boss := _zao_boss(lei, ceng)
	if boss == null:
		return
	_boss_zhan_chang = boss
	_boss_zhan_chang_lei = lei
	if zhu_chang != null and is_instance_valid(zhu_chang):
		zhu_chang.set("_wu_jin_boss_ceng", boss)  # 互斥标志：乌贼/利维坦/随机事件的普通判定挂起
	_xian_shi(WEN_BOSS % [ceng, BOSS_MING[lei]])
	# 批次58：C4 boss 层登场专属演出（8 帧美术图集屏中播放；you() 守卫，缺图回退纯文字横幅）。
	if TeXiaoKu.you(&"bian_boss_ceng_deng_chang"):
		TeXiaoKu.bo_jie_mian(&"boss_ceng_deng_chang")


func _zao_boss(lei: int, ceng: int) -> Node2D:
	# 批次 48：造 boss 层 boss——生成口径照抄各调度器/主场景，血量按层系数缩放（口径写明）：
	#   鲸鲨   鱼种等级 ×层系数（体型口径：血/伤全随体型）；
	#   乌贼   玩家上限 ×45（现有公式）×层系数（血池口径）；
	#   利维坦 玩家上限 ×60×等级档（现有公式，自带层档传 0 防与层系数双重缩放）×层系数（血池口径）。
	# 位置照船潮口径：玩家前方一船距（强制遭遇即见即打）。
	if zhu_chang == null or not is_instance_valid(zhu_chang) \
			or wan_jia == null or not is_instance_valid(wan_jia):
		return null
	var bei := boss_ceng_xue_bei(ceng)
	var boss: Node2D = null
	if lei == 0:
		boss = YU_NPC_CHANGJING.instantiate()
		boss.yu_zhong = SHA_YU_ZHONG
		boss.sudu = 60.0  # 与祭坛鲨同款巡游底速（追击速度走 YuNpc 常量）
		boss.zai_ru_ti_xing(float(SHA_YU_ZHONG.dengji) * bei, maxi(ZhangBen.deng_ji, 1), 0)
		boss.zhuang_tai = YuNpc.ZhuangTai.ZHUI_ZHU  # 强制遭遇：入场即追击（不摆祭坛巡逻架势）
	elif lei == 1:
		boss = YU_NPC_CHANGJING.instantiate()
		boss.set_script(ZEI_JIAO_BEN)
		boss.yu_zhong = ZEI_YU_ZHONG
		boss.wan_jia = wan_jia
		boss.zai_ru_ti_xing(ZEI_JIAO_BEN.chu_sheng_xue(float(ZhangBen.ti_xing_shang_xian())) * bei,
				maxi(ZhangBen.deng_ji, 1), 0)
	else:
		boss = YU_NPC_CHANGJING.instantiate()
		boss.set_script(LI_JIAO_BEN)
		boss.yu_zhong = LI_YU_ZHONG
		boss.wan_jia = wan_jia
		boss.chu_sheng_suo_ding = true  # 与利维坦调度器同口径：出生锁档；boss 身份随鱼种不被锁
		boss.zai_ru_ti_xing(LI_JIAO_BEN.chu_sheng_xue(
				float(ZhangBen.ti_xing_shang_xian()), ZhangBen.deng_ji, 0) * bei, 0, 0)
	zhu_chang.add_child(boss)
	boss.global_position = wan_jia.global_position + Vector2(0.0, -380.0)
	if lei == 0:
		boss.bei_ji_bai.connect(_on_boss_ji_bai)
	else:
		boss.ji_bai_xin_hao.connect(_on_boss_ji_bai)
		boss.you_zou_xin_hao.connect(_on_boss_you_zou)
	return boss


func _on_boss_ji_bai() -> void:
	# 批次 48：boss 层击杀收口——珍珠 = 该 boss 基础掉落 ×1.5（BOSS_JIANG_BEI，int 取整）+ 挑战成功横幅
	var jiang := 0
	if _boss_zhan_chang_lei >= 0 and _boss_zhan_chang_lei < BOSS_DI_DIAO.size():
		jiang = int(float(BOSS_DI_DIAO[_boss_zhan_chang_lei]) * BOSS_JIANG_BEI)
	var zhen := get_node_or_null("/root/ZhenZhu")
	if zhen != null and jiang > 0:
		zhen.bi_diao(jiang)
	_xian_shi(WEN_BOSS_SHENG % jiang)
	_shou_boss()


func _on_boss_you_zou() -> void:
	# 批次 48：脱战收口（乌贼 20 秒不见/利维坦逃出巡猎区）——boss 层标记按层重置，
	# 同层重进仍会再触发（强制遭遇：不打完 boss 不放行船潮）
	_shou_boss()
	_boss_ceng_yi_fa = 0


func _shou_boss() -> void:
	# 批次 48：boss 层遭遇收口——断信号、清引用、清主场景互斥标志（boss 节点自走淡出/消退）
	if _boss_zhan_chang != null and is_instance_valid(_boss_zhan_chang):
		if _boss_zhan_chang_lei == 0:
			if _boss_zhan_chang.bei_ji_bai.is_connected(_on_boss_ji_bai):
				_boss_zhan_chang.bei_ji_bai.disconnect(_on_boss_ji_bai)
		else:
			if _boss_zhan_chang.ji_bai_xin_hao.is_connected(_on_boss_ji_bai):
				_boss_zhan_chang.ji_bai_xin_hao.disconnect(_on_boss_ji_bai)
			if _boss_zhan_chang.you_zou_xin_hao.is_connected(_on_boss_you_zou):
				_boss_zhan_chang.you_zou_xin_hao.disconnect(_on_boss_you_zou)
	_boss_zhan_chang = null
	_boss_zhan_chang_lei = -1
	if zhu_chang != null and is_instance_valid(zhu_chang):
		zhu_chang.set("_wu_jin_boss_ceng", null)


func chuan_chen_le() -> void:
	# 沉船收口（Main._on_ji_qi_chuan_bei_ji_bai 转发）：记击沉、最高层数随打随入档、进下一层
	if not ZhangBen.wu_jin_zhong:
		return
	var chuan_ming := "机械船"
	if chuan != null and is_instance_valid(chuan):
		chuan_ming = chuan.chuan_ming()
	chuan = null
	ZhangBen.wu_jin_ji_sha_chuan += 1
	CunDang.ji_wu_jin_zui_gao_ceng(ZhangBen.wu_jin_ceng)  # 边打边记：中途结束/掉线也不丢纪录
	ZhangBen.wu_jin_ceng += 1
	deng_yu_sheng_yu = CENG_XIU_MIAO
	_xian_shi(WEN_CHEN % chuan_ming)


func zai_bei_zhan_yong() -> bool:
	# 互斥顺延（批次 38）：鲸鲨追击战/大王乌贼战/随机事件进行中 → 船潮整段顺延。
	# 与 wu_zei_zao_yu.zai_zhan_dou_zhong 同一套读数（zhu_chang 上的占用标志 + 调度器节点），
	# 全走 .get() 取字段：测试的假占用对象（无字段的裸节点）也能被认账
	if zhu_chang == null or not is_instance_valid(zhu_chang):
		return false
	var sha = zhu_chang.get("_jing_sha")
	if sha != null and is_instance_valid(sha) and sha.get("si_le") != true \
			and sha.get("zhuang_tai") == YuNpc.ZhuangTai.ZHUI_ZHU:
		return true
	var zei = zhu_chang.get("_da_wang_wu_zei")
	if zei != null and is_instance_valid(zei) and zei.get("si_le") != true:
		return true
	# 批次 48：boss 层遭遇进行中（本调度器追踪 + 主场景标志双保险）→ 船潮整段顺延（boss 优先）
	if _boss_zhan_chang != null and is_instance_valid(_boss_zhan_chang) \
			and _boss_zhan_chang.get("si_le") != true:
		return true
	var boss_ceng = zhu_chang.get("_wu_jin_boss_ceng")
	if boss_ceng != null and is_instance_valid(boss_ceng) and boss_ceng.get("si_le") != true:
		return true
	var shi_jian = zhu_chang.get_node_or_null("SuiJiShiJian")
	if shi_jian != null and shi_jian.get("zhuang_tai") != null \
			and int(shi_jian.get("zhuang_tai")) == 1:  # SuiJiShiJian.ZhuangTai.JIN_XING
		return true
	return false


func _on_zhang_ben_si_wang() -> void:
	# 无尽死亡 = 真正结局：结局已由 ZhangBen.shou_shang 改写 SI_WANG 并广播结算，
	# 这里等沉没演出走完（bei_chi 0.55 秒 + 缓冲），再盖无尽终局画面
	if not ZhangBen.wu_jin_zhong or _si_wang_yi_bo:
		return
	_si_wang_yi_bo = true
	chuan = null  # 肇事船留在场上当背景，调度器不再推进
	_shou_boss()  # 批次 48：死亡收口清 boss 层占用（boss 留场当背景；同层不再重触发）
	CunDang.ji_wu_jin_zui_gao_ceng(ZhangBen.wu_jin_ceng)  # 最高层数写入存档（幂等取大）
	await get_tree().create_timer(1.2).timeout
	if not ZhangBen.wu_jin_zhong:
		return  # 死亡瞬间被「结束无尽」收走：不再盖终局画面
	if zhu_chang == null or not is_instance_valid(zhu_chang):
		return
	var zhong_ju := WuJinJieJu.new()
	zhong_ju.name = "WuJinJieJu"
	zhong_ju.ceng = ZhangBen.wu_jin_ceng
	zhong_ju.ji_sha_chuan = ZhangBen.wu_jin_ji_sha_chuan
	zhong_ju.wu_jin_shi_chang = ZhangBen.ju_nei_shi_jian - ZhangBen.wu_jin_kai_shi_shi_chang
	zhu_chang.add_child(zhong_ju)


func _xian_shi(wen: String) -> void:
	# 横幅借 Main 的口（_xian_shi_xiao_xi）：测试的假主场景实现同名方法即可收数
	if zhu_chang != null and zhu_chang.has_method("_xian_shi_xiao_xi"):
		zhu_chang.call("_xian_shi_xiao_xi", wen)
