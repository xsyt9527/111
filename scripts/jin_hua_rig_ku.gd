extends RefCounted
class_name JinHuaRigKu
# 进化形态骨骼动画注册表：bian_hao → rigs/generated/*.tscn
# 30 个进化形态全部登记；没有登记的形态（未来新增的）自动回退旧序列帧逻辑。
# 数据来源：D:/新游戏001/rigs/*.json 批量产出，每条含 you_yong/ken_shi/bei_chi 三动画。

const RIG_LU := {
	# E0 组
	&"tai_sui_rou_ling_zhi_shou": "res://rigs/generated/TaiSuiRouLingZhiShou.tscn",
	&"shen_hai_shi_lai_mu_nv_wang": "res://rigs/generated/ShenHaiShiLaiMuNvWang.tscn",
	&"chao_ya_ning_jiao_pao": "res://rigs/generated/ChaoYaNingJiaoPao.tscn",
	# E1_1 组
	&"hai_shen_xun_yang_ju": "res://rigs/generated/HaiShenXunYangJu.tscn",
	&"qian_yan_lei_po_yu": "res://rigs/generated/QianYanLeiPoYu.tscn",
	&"wen_yao_zhan_wei": "res://rigs/generated/WenYaoZhanWei.tscn",
	# E1_2 组
	&"bao_lie_lin_guang_shou": "res://rigs/generated/BaoLieLinGuangShou.tscn",
	&"xing_luo_you_hun": "res://rigs/generated/XingLuoYouHun.tscn",
	&"you_ming_yin_lu_deng": "res://rigs/generated/YouMingYinLuDeng.tscn",
	# E1_3 组
	&"ci_bao_shen_yuan_chong": "res://rigs/generated/CiBaoShenYuanChong.tscn",
	&"lei_ting_hai_de_la": "res://rigs/generated/LeiTingHaiDeLa.tscn",
	&"lei_yuan_ming_she": "res://rigs/generated/LeiYuanMingShe.tscn",
	# E2_1 组
	&"kong_jian_lie_ren_yu": "res://rigs/generated/KongJianLieRenYu.tscn",
	&"po_lang_du_jiao_jiao": "res://rigs/generated/PoLangDuJiaoJiao.tscn",
	&"shen_yuan_chuan_ci_zhe": "res://rigs/generated/ShenYuanChuanCiZhe.tscn",
	# E2_2 组
	&"bei_ming_ju_kun": "res://rigs/generated/BeiMingJuKun.tscn",
	&"xing_kong_tun_xing_shou": "res://rigs/generated/XingKongTunXingShou.tscn",
	&"yuan_chu_li_wei_tan": "res://rigs/generated/YuanChuLiWeiTan.tscn",
	# E3_1 组
	&"feng_fan_xun_hai_ye_cha": "res://rigs/generated/FengFanXunHaiYeCha.tscn",
	&"lie_kong_fei_yu": "res://rigs/generated/LieKongFeiYu.tscn",
	&"you_ling_hai_dao_fan": "res://rigs/generated/YouLingHaiDaoFan.tscn",
	# E3_2 组
	&"jiu_wei_du_yu_yao": "res://rigs/generated/JiuWeiDuYuYao.tscn",
	&"mei_du_sha_du_guan": "res://rigs/generated/MeiDuShaDuGuan.tscn",
	&"shan_hu_ji_guan_shou": "res://rigs/generated/ShanHuJiGuanShou.tscn",
	# E3_3 组
	&"bi_yan_guan_xing_shou": "res://rigs/generated/BiYanGuanXingShou.tscn",
	&"ji_guang_ju_zhen_yu": "res://rigs/generated/JiGuangJuZhenYu.tscn",
	&"shen_yuan_quan_shi_zhi_yan": "res://rigs/generated/ShenYuanQuanShiZhiYan.tscn",
	# E3_4 组
	&"deng_li_zi_chuan_jia_yu": "res://rigs/generated/DengLiZiChuanJiaYu.tscn",
	&"shi_xing_ying_huo_chong": "res://rigs/generated/ShiXingYingHuoChong.tscn",
	&"zu_zhou_xing_chen_chong": "res://rigs/generated/ZuZhouXingChenChong.tscn",
}

# 每形态原画不透明内容占比（alpha>0 包围盒宽 ÷ 1024 画布宽，2026-11-27 逐张实测）
# rig 缩放按此值标定（此前统一 0.86，实测 0.83~0.99，导致部分形态渲染偏大/偏小、
# 吃/被吃判定区与外观对不上）。未登记的新形态回退 MO_REN_BI。
const MO_REN_BI := 0.86
const NEI_RONG_BI_BIAO := {
	&"tai_sui_rou_ling_zhi_shou": 0.831,
	&"shen_hai_shi_lai_mu_nv_wang": 0.921,
	&"chao_ya_ning_jiao_pao": 0.966,
	&"hai_shen_xun_yang_ju": 0.91,
	&"qian_yan_lei_po_yu": 0.971,
	&"wen_yao_zhan_wei": 0.843,
	&"bao_lie_lin_guang_shou": 0.946,
	&"xing_luo_you_hun": 0.871,
	&"you_ming_yin_lu_deng": 0.971,
	&"ci_bao_shen_yuan_chong": 0.972,
	&"lei_ting_hai_de_la": 0.961,
	&"lei_yuan_ming_she": 0.921,
	&"kong_jian_lie_ren_yu": 0.988,
	&"po_lang_du_jiao_jiao": 0.98,
	&"shen_yuan_chuan_ci_zhe": 0.983,
	&"bei_ming_ju_kun": 0.956,
	&"xing_kong_tun_xing_shou": 0.955,
	&"yuan_chu_li_wei_tan": 0.951,
	&"feng_fan_xun_hai_ye_cha": 0.964,
	&"lie_kong_fei_yu": 0.976,
	&"you_ling_hai_dao_fan": 0.938,
	&"jiu_wei_du_yu_yao": 0.896,
	&"mei_du_sha_du_guan": 0.931,
	&"shan_hu_ji_guan_shou": 0.886,
	&"bi_yan_guan_xing_shou": 0.894,
	&"ji_guang_ju_zhen_yu": 0.931,
	&"shen_yuan_quan_shi_zhi_yan": 0.904,
	&"deng_li_zi_chuan_jia_yu": 0.984,
	&"shi_xing_ying_huo_chong": 0.865,
	&"zu_zhou_xing_chen_chong": 0.98,
}


static func nei_rong_bi(bian_hao: StringName) -> float:
	# 该形态原画内容占比（识图实测）：没登记的回退默认 0.86
	return NEI_RONG_BI_BIAO.get(bian_hao, MO_REN_BI)

# 每形态判定区实测表（2026-11-27 逐张识图，1024x1024 原画坐标，鱼头统一朝右）：
#   zui        = 嘴部位置（右缘内容带 alpha 质心）——吃/咬判定区应挪到这里，不是画布中心
#   zhong      = 身体 alpha 质心——被吃区中心（装饰会拉偏，比包围盒中心更贴躯干）
#   qu_gan_gao = 躯干厚度（质心 ±12% 宽度带逐列内容高度中位数）——被吃区半径依据，
#                用躯干而不用包围盒：翅膀/金环/飘带不该挨打
# 未登记的新形态回退默认值（嘴在中心 = 旧行为）
const PAN_DING_MO_REN := {&"zui": Vector2(512, 512), &"zhong": Vector2(512, 512), &"qu_gan_gao": 460.0}
const PAN_DING_BIAO := {
	&"bao_lie_lin_guang_shou": {&"zui": Vector2(976, 390), &"zhong": Vector2(566, 487), &"qu_gan_gao": 512},
	&"bei_ming_ju_kun": {&"zui": Vector2(983, 469), &"zhong": Vector2(478, 503), &"qu_gan_gao": 576},
	&"bi_yan_guan_xing_shou": {&"zui": Vector2(932, 465), &"zhong": Vector2(527, 516), &"qu_gan_gao": 453},
	&"chao_ya_ning_jiao_pao": {&"zui": Vector2(991, 524), &"zhong": Vector2(572, 510), &"qu_gan_gao": 506},
	&"ci_bao_shen_yuan_chong": {&"zui": Vector2(996, 551), &"zhong": Vector2(526, 527), &"qu_gan_gao": 460},
	&"deng_li_zi_chuan_jia_yu": {&"zui": Vector2(917, 514), &"zhong": Vector2(445, 464), &"qu_gan_gao": 447},
	&"feng_fan_xun_hai_ye_cha": {&"zui": Vector2(973, 612), &"zhong": Vector2(503, 561), &"qu_gan_gao": 740},
	&"hai_shen_xun_yang_ju": {&"zui": Vector2(960, 477), &"zhong": Vector2(563, 514), &"qu_gan_gao": 588},
	&"ji_guang_ju_zhen_yu": {&"zui": Vector2(975, 452), &"zhong": Vector2(489, 496), &"qu_gan_gao": 778},
	&"jiu_wei_du_yu_yao": {&"zui": Vector2(945, 455), &"zhong": Vector2(490, 517), &"qu_gan_gao": 435},
	&"kong_jian_lie_ren_yu": {&"zui": Vector2(991, 361), &"zhong": Vector2(450, 520), &"qu_gan_gao": 533},
	&"lei_ting_hai_de_la": {&"zui": Vector2(986, 459), &"zhong": Vector2(532, 555), &"qu_gan_gao": 522},
	&"lei_yuan_ming_she": {&"zui": Vector2(965, 478), &"zhong": Vector2(534, 488), &"qu_gan_gao": 481},
	&"lie_kong_fei_yu": {&"zui": Vector2(1001, 519), &"zhong": Vector2(545, 495), &"qu_gan_gao": 527},
	&"mei_du_sha_du_guan": {&"zui": Vector2(947, 440), &"zhong": Vector2(559, 541), &"qu_gan_gao": 695},
	&"po_lang_du_jiao_jiao": {&"zui": Vector2(991, 470), &"zhong": Vector2(491, 542), &"qu_gan_gao": 532},
	&"qian_yan_lei_po_yu": {&"zui": Vector2(988, 531), &"zhong": Vector2(545, 517), &"qu_gan_gao": 504},
	&"shan_hu_ji_guan_shou": {&"zui": Vector2(935, 503), &"zhong": Vector2(527, 559), &"qu_gan_gao": 648},
	&"shen_hai_shi_lai_mu_nv_wang": {&"zui": Vector2(965, 319), &"zhong": Vector2(509, 489), &"qu_gan_gao": 586},
	&"shen_yuan_chuan_ci_zhe": {&"zui": Vector2(920, 490), &"zhong": Vector2(421, 505), &"qu_gan_gao": 604},
	&"shen_yuan_quan_shi_zhi_yan": {&"zui": Vector2(941, 326), &"zhong": Vector2(515, 487), &"qu_gan_gao": 685},
	&"shi_xing_ying_huo_chong": {&"zui": Vector2(919, 405), &"zhong": Vector2(536, 488), &"qu_gan_gao": 405},
	&"tai_sui_rou_ling_zhi_shou": {&"zui": Vector2(896, 465), &"zhong": Vector2(538, 500), &"qu_gan_gao": 543},
	&"wen_yao_zhan_wei": {&"zui": Vector2(935, 450), &"zhong": Vector2(515, 508), &"qu_gan_gao": 597},
	&"xing_kong_tun_xing_shou": {&"zui": Vector2(983, 474), &"zhong": Vector2(515, 482), &"qu_gan_gao": 461},
	&"xing_luo_you_hun": {&"zui": Vector2(919, 317), &"zhong": Vector2(528, 493), &"qu_gan_gao": 496},
	&"you_ling_hai_dao_fan": {&"zui": Vector2(965, 496), &"zhong": Vector2(597, 549), &"qu_gan_gao": 642},
	&"you_ming_yin_lu_deng": {&"zui": Vector2(991, 441), &"zhong": Vector2(487, 524), &"qu_gan_gao": 540},
	&"yuan_chu_li_wei_tan": {&"zui": Vector2(981, 457), &"zhong": Vector2(548, 511), &"qu_gan_gao": 456},
	&"zu_zhou_xing_chen_chong": {&"zui": Vector2(999, 437), &"zhong": Vector2(494, 494), &"qu_gan_gao": 525},
}


static func pan_ding(bian_hao: StringName) -> Dictionary:
	# 该形态判定区实测数据：没登记的回退默认（嘴=中心，即旧行为）
	return PAN_DING_BIAO.get(bian_hao, PAN_DING_MO_REN)

# 场景缓存：首次用到才 load（避免常驻 30 个场景实例）
static var _chang_jing_huan_cun := {}


static func you(bian_hao: StringName) -> bool:
	# 这个进化形态有没有骨骼 rig
	return RIG_LU.has(bian_hao)


static func chang_jing(bian_hao: StringName) -> PackedScene:
	# 取 rig 场景（没有返回 null）；load 失败也返回 null，调用方回退序列帧
	if not RIG_LU.has(bian_hao):
		return null
	if _chang_jing_huan_cun.has(bian_hao):
		return _chang_jing_huan_cun[bian_hao] as PackedScene
	var lu: String = RIG_LU[bian_hao]
	var ps := load(lu) as PackedScene
	if ps == null:
		push_warning("JinHuaRigKu: rig 场景加载失败 " + lu)
		return null
	_chang_jing_huan_cun[bian_hao] = ps
	return ps


static func quan_bu() -> Dictionary:
	# 只读副本：调试/测试用
	return RIG_LU.duplicate()
