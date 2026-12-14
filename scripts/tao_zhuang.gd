extends RefCounted
class_name TaoZhuang
# 批次 42（2026-12-05）：技能套装（流派）——已装备主动技按系（控制/伤害/辅助）计数，
# 持有同系 2 件触发小效果、3 件再叠大效果（2 件效果在 3 件时保留，逐档累积）。
# 技能三系分类映射在 te_xiao_ku.gd 的 JI_NENG_FEN_XI（TeXiaoKu.JI_NENG_FEN_XI）。
# 全部效果都接真实数值路径（不是只改表），接入点注释在各条目旁：
#   控制系「冰渊之握」  2件：控制持续时间 +30% → zhang_ben.gd kong_zhi_shi_chang（电麻/毒晕失控时长）
#                                              + yu.gd _fang_shi_hua（石化之瞳时长）
#                       3件：控制期间目标受伤 +25% → yu_npc.gd shou_dao_yao_ji 失控分支
#   伤害系「撕裂狂潮」  2件：技能伤害 +15%      → yu.gd _shang_hai_qiang_bei（伤害类结算统一乘算点）
#                       3件：技能伤害再 ×1.15    → 同上（乘算叠加，总 ×1.3225）
#   辅助系「深海共生」  2件：辅助技效果 +25%    → yu.gd _fu_zhu_bei（辅助结算统一乘算点）
#                       3件：每 20 秒回 2% 最大血 → zhang_ben.gd _tao_zhuang_hui_xun_huan（_process tick）
# 套装判定/效果读数全部是纯函数：吃「已装备主动 id 数组」或「激活档位表」，测试可直调。

const KONG_ZHI_XI := &"kong_zhi"    # 控制系（麻痹/石化/漩涡/魅惑/吸引/时停类）
const SHANG_HAI_XI := &"shang_hai"  # 伤害系（直接伤害/斩杀/毒蚀/反伤类）
const FU_ZHU_XI := &"fu_zhu"        # 辅助系（回血/护盾/加速/隐身/机动/增益类）

const XI_MING := {  # 系名（卡面/文档文案用）
	KONG_ZHI_XI: "控制系",
	SHANG_HAI_XI: "伤害系",
	FU_ZHU_XI: "辅助系",
}

# 三系套装定义表（写死常量便于测试；数值微调只动这里）
const TAO_ZHUANG_KU := {
	KONG_ZHI_XI: {
		"ming_zi": "冰渊之握",
		"xiao_2": "控制持续时间 +30%",
		"xiao_3": "控制期间目标受伤 +25%",
		"kong_zhi_shi_chang_jia": 0.30,   # 2件：控制时长加成（接入点见文件头）
		"kong_zhi_shou_shang_jia": 0.25,  # 3件：控制期间目标受伤加成（接入点见文件头）
	},
	SHANG_HAI_XI: {
		"ming_zi": "撕裂狂潮",
		"xiao_2": "技能伤害 +15%",
		"xiao_3": "技能伤害再 ×1.15",
		"shang_hai_jia": 0.15,            # 2件：技能伤害加成（接入点见文件头）
		"shang_hai_jia_3": 0.15,          # 3件：伤害再乘算倍率
	},
	FU_ZHU_XI: {
		"ming_zi": "深海共生",
		"xiao_2": "辅助技效果 +25%",
		"xiao_3": "每 20 秒回复 2% 最大血",
		"fu_zhu_jia": 0.25,               # 2件：辅助效果加成（接入点见文件头）
	},
}
const HUI_XUE_JIAN_GE := 20.0      # 辅助 3 件：回血 tick 间隔（秒）
const HUI_XUE_BI := 0.02           # 辅助 3 件：每次回最大血比例
const JIAO_BIAO_WEN := "◎ 3件套！"  # 3选1卡面角标文案（neng_li_dan_chuang._miao_shu_wen_an 拼接）


static func fen_xi(bian_hao: StringName) -> StringName:
	# 技能三系归属（未登记返回空——分类映射完整性由测试锁死，漏一条即门禁红）
	return TeXiaoKu.JI_NENG_FEN_XI.get(bian_hao, &"")


static func ji_jian_shu(zhu_dong_bian_hao: Array) -> Dictionary:
	# 按已装备主动 id 数组统计各系件数：{xi: 件数}（未登记技能不计件）
	var jie := {KONG_ZHI_XI: 0, SHANG_HAI_XI: 0, FU_ZHU_XI: 0}
	for bian in zhu_dong_bian_hao:
		var xi: StringName = fen_xi(bian)
		if xi != &"" and jie.has(xi):
			jie[xi] = int(jie[xi]) + 1
	return jie


static func ji_huo_dang(jian_shu: int) -> int:
	# 套装档位：0=未激活 / 2=两件小效果 / 3=三件大小双效果
	if jian_shu >= 3:
		return 3
	if jian_shu >= 2:
		return 2
	return 0


static func ji_huo_tao_zhuang(zhu_dong_bian_hao: Array) -> Dictionary:
	# 套装判定主入口：{xi: {"ming_zi": String, "dang": 2|3}}（未达 2 件的系不出现）
	var jie: Dictionary = {}
	var jian: Dictionary = ji_jian_shu(zhu_dong_bian_hao)
	for xi in jian:
		var dang := ji_huo_dang(int(jian[xi]))
		if dang >= 2:
			jie[xi] = {"ming_zi": String(TAO_ZHUANG_KU[xi]["ming_zi"]), "dang": dang}
	return jie


static func dang_of(ji_huo: Dictionary, xi: StringName) -> int:
	# 激活表里某系当前档位（没激活 = 0）
	var xiang: Dictionary = ji_huo.get(xi, {})
	return int(xiang.get("dang", 0))


static func kong_zhi_shi_chang_bei(ji_huo: Dictionary) -> float:
	# 控制套装 2 件：控制持续时间倍率（1.0 = 无套装，接入点 zhang_ben.gd kong_zhi_shi_chang）
	if dang_of(ji_huo, KONG_ZHI_XI) >= 2:
		return 1.0 + float(TAO_ZHUANG_KU[KONG_ZHI_XI]["kong_zhi_shi_chang_jia"])
	return 1.0


static func kong_zhi_shou_shang_bei(ji_huo: Dictionary) -> float:
	# 控制套装 3 件：控制期间目标受伤倍率（接入点 yu_npc.gd shou_dao_yao_ji）
	if dang_of(ji_huo, KONG_ZHI_XI) >= 3:
		return 1.0 + float(TAO_ZHUANG_KU[KONG_ZHI_XI]["kong_zhi_shou_shang_jia"])
	return 1.0


static func shang_hai_bei(ji_huo: Dictionary) -> float:
	# 伤害套装：2 件 ×1.15，3 件再 ×1.15（乘算 = ×1.3225；接入点 yu.gd _shang_hai_qiang_bei）
	var bei := 1.0
	var dang := dang_of(ji_huo, SHANG_HAI_XI)
	if dang >= 2:
		bei *= 1.0 + float(TAO_ZHUANG_KU[SHANG_HAI_XI]["shang_hai_jia"])
	if dang >= 3:
		bei *= 1.0 + float(TAO_ZHUANG_KU[SHANG_HAI_XI]["shang_hai_jia_3"])
	return bei


static func fu_zhu_bei(ji_huo: Dictionary) -> float:
	# 辅助套装 2 件：辅助技效果倍率（接入点 yu.gd _fu_zhu_bei）
	if dang_of(ji_huo, FU_ZHU_XI) >= 2:
		return 1.0 + float(TAO_ZHUANG_KU[FU_ZHU_XI]["fu_zhu_jia"])
	return 1.0


static func jiao_biao_wen(bian_hao: StringName, zhu_dong_bian_hao: Array) -> String:
	# 3选1卡面角标：玩家已持该技所属系 2 件、这张卡又是同系 → 选它就凑满 3 件（已满 3 件不再提示）
	var xi := fen_xi(bian_hao)
	if xi == &"":
		return ""
	var jian: Dictionary = ji_jian_shu(zhu_dong_bian_hao)
	if ji_huo_dang(int(jian.get(xi, 0))) == 2:
		return JIAO_BIAO_WEN
	return ""


# 批次59：B4 套装图标（128×128）——激活横幅配图；缺图回退纯文字横幅（调用侧 ResourceLoader 守卫）
const TU_BIAO_LU := {
	KONG_ZHI_XI: "res://assets/tubiao/tao_zhuang/bing_yuan_zhi_wo.png",
	SHANG_HAI_XI: "res://assets/tubiao/tao_zhuang/si_lie_kuang_chao.png",
	FU_ZHU_XI: "res://assets/tubiao/tao_zhuang/shen_hai_gong_sheng.png",
}


static func tu_biao_lu(xi: StringName) -> String:
	# 套装图标资源路径（未登记系返回空串）
	return String(TU_BIAO_LU.get(xi, ""))


static func xi_of_ming(ming: String) -> StringName:
	# 套装名反查系 id（激活广播载荷只带 ming_zi；查不到返回空 = 横幅不配图）
	for xi in TAO_ZHUANG_KU:
		if String(TAO_ZHUANG_KU[xi]["ming_zi"]) == ming:
			return xi
	return &""
