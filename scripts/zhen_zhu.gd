extends Node
# 批次 39（2026-12-05）珍珠货币（深海硬通货）：吃鱼/随机事件/boss 掉落，跨局累计进存档。
# 余额与商店等级全存 CunDang（唯一数据源），本 autoload 只管掉落判定与记账收口：
#   吃鱼：普通鱼基础 2%；精英（高营养/满营养）+4%；大鱼（体型 ≥ 玩家上限）+6%，封顶 30%；
#         再乘商店「珍珠嗅觉」加成（1 + 0.2×级）。
#   事件：沉船宝箱开箱必掉 +3；突发猎杀击杀必掉 +5。
#   boss：鲸鲨击杀必掉 +15；大王乌贼击杀必掉 +12（奖励三件套加一项）；
#         乌贼战中被玩家咬中每口 5%（遭遇相关掉落，乘同一加成）。
# 掉率/数量全部走静态纯函数（测试直接断言）；余额读写走 CunDang，写盘沿用 ji_wu_zei_shou_sha
# 的「边打边写盘」口径：中途退出也不丢珍珠。

const CHI_YU_JI_CHU := 0.02   # 普通鱼掉珍珠基础概率（~2%）
const JING_YING_JIA := 0.04   # 精英鱼（高营养/满营养）额外概率
const DA_YU_JIA := 0.06       # 大鱼（体型 ≥ 玩家上限）额外概率
const CHI_YU_FENG_DING := 0.50  # 吃鱼单次掉率封顶（基础+加成乘算后再封顶，防膨胀）
const JING_SHA_DI_DIAO := 15  # 鲸鲨击杀必掉（大额）
const WU_ZEI_DI_DIAO := 12    # 大王乌贼击杀必掉（大额）
const WU_ZEI_YAO_GAI_LV := 0.05  # 乌贼战每咬中一口的掉珍珠概率（遭遇相关掉落）
# 批次 47：深渊利维坦击杀必掉 +20；无伤击杀（利维坦本体从未命中玩家）额外 +10
const LI_WEI_TAN_DI_DIAO := 20
const LI_WEI_TAN_WU_SHANG_JIA := 10
const BAO_XIANG_DI_DIAO := 3  # 沉船宝箱开箱必掉
const LIE_SHA_DI_DIAO := 5    # 突发猎杀奖励必掉

# 批次 40：入账广播——任务板「收集珍珠」据此推进（事件驱动，无监听者时零开销）
signal zhen_zhu_ru_zhang(shu: int)

const SHANG_DIAN := preload("res://scripts/shang_dian.gd")  # 珍珠嗅觉加成的纯换算（无循环依赖）

var rng := RandomNumberGenerator.new()  # 掉落随机源（测试可固定种子做确定性断言）


# ---------- 纯静态换算（测试直接断言） ----------

static func chi_yu_gai_lv(jing_ying: bool, da_yu: bool, jia_bei := 1.0) -> float:
	# 吃鱼掉率 = 基础 + 精英 + 大鱼，乘商店加成倍率后封顶 50%
	var gai_lv := CHI_YU_JI_CHU
	if jing_ying:
		gai_lv += JING_YING_JIA
	if da_yu:
		gai_lv += DA_YU_JIA
	return minf(gai_lv * maxf(jia_bei, 0.0), CHI_YU_FENG_DING)


static func diao_luo_jia_bei() -> float:
	# 商店「珍珠嗅觉」加成倍率：1 + 0.2×级（0~2.0）
	# 批次 46：每日挑战「珍珠雨」再乘 ×2（纯静态无树依赖；非挑战局恒 1.0，行为不变）
	return (1.0 + SHANG_DIAN.diao_luo_jia_cheng()) * MeiRiTiaoZhan.zhen_zhu_diao_bei()


# ---------- 余额记账（唯一收口：CunDang 承载，边打边写盘） ----------

func du_shu() -> int:
	return CunDang.zhen_zhu_shu


func jia_shu(shu: int) -> int:
	# 入账：必掉与概率掉都走这；负数拒绝（没有扣珍珠的局内路径，商店购买走 shang_dian.gou_mai）
	if shu <= 0:
		return CunDang.zhen_zhu_shu
	# 批次 55：双倍珍珠卡——开局消耗一张票后本局珍珠获取 ×2（账本快照置位；重开一局自动失效）
	if ZhangBen.shuang_bei_qi_yong:
		shu *= 2
	CunDang.zhen_zhu_shu += shu
	CunDang.bao_cun()
	zhen_zhu_ru_zhang.emit(shu)  # 批次 40：入账广播（任务板「收集珍珠」计数源）
	return CunDang.zhen_zhu_shu


# ---------- 掉落判定 ----------

func bi_diao(shu: int) -> int:
	# 必掉（boss/事件奖励固定额）：直接入账并返回入账后的余额
	return jia_shu(shu)


func chi_yu_diao_luo(jing_ying: bool, da_yu: bool) -> int:
	# 吃鱼概率掉：命中掉 1 颗；未命中不动账
	if rng.randf() < chi_yu_gai_lv(jing_ying, da_yu, diao_luo_jia_bei()):
		return jia_shu(1)
	return CunDang.zhen_zhu_shu


func wu_zei_yao_diao() -> int:
	# 乌贼战被咬中一口（遭遇相关掉落）：5% × 商店加成，命中掉 1 颗
	if rng.randf() < minf(WU_ZEI_YAO_GAI_LV * diao_luo_jia_bei(), 0.5):
		return jia_shu(1)
	return CunDang.zhen_zhu_shu
