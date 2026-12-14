class_name YuNpcZhuangTaiKu
extends RefCounted
# NPC 状态库（批次 82 第二刀，2026-12-14 从 yu_npc.gd 分权）：进化专属六状态层 + 酸蚀 +
# 无视防御直伤——jia_zhuang_tai 六状态白名单施加、独立时钟倒数、强酸 DoT 节拍、直伤出口。
# 行为在组件、状态在鱼：_zhuang_tai_sheng_yu 字典与 _qiang_suan_* 仍是 NPC 成员
# （AI 感知/行动/测试每帧读），组件经反向引用 `npc` 读写——与批次 80/81/82 同一套模式。

var npc: Node2D = null  # 反向引用 NPC 鱼（yu_npc.gd 在 _init 注入；门面 _jie 幂等补注）


func jia_zhuang_tai(ming: StringName, shi_chang: float, mu_dian := Vector2.ZERO) -> bool:
	# 六状态统一入口：直接生效 X 秒、不进控制条、受击不打断
	# boss（敌方鲸鲨/机器船）免疫全部六种；玩家鲸鲨是本类之外的玩家节点，不免疫
	if npc.si_le or not npc.is_inside_tree():
		return false
	if npc.shi_boss:
		return false
	if shi_chang <= 0.0 or not npc.ZHUANG_TAI_MING.has(ming):
		return false
	npc._zhuang_tai_sheng_yu[ming] = maxf(float(npc._zhuang_tai_sheng_yu.get(ming, 0.0)), shi_chang)
	if ming == &"mei_huo":
		npc._mei_huo_dian = mu_dian
	if ming == &"zhi_mang":
		npc._mu_biao = null  # 致盲瞬间丢失目标：要重新感知才能再锁定
	# v2 状态光环：挂头顶、随目标体型；寿命取施加时长（循环资源默认寿命会提前淡出）
	TeXiaoKu.gua_zhuang_tai(ming, npc, 1.2, {"chi_xu": shi_chang})
	return true


func you_zhuang_tai(ming: StringName) -> bool:
	# 是否处于某状态：索敌/行动/测试统一读它
	return float(npc._zhuang_tai_sheng_yu.get(ming, 0.0)) > 0.0


func zhuang_tai_sheng_yu(ming: StringName) -> float:
	# 状态剩余秒数：0 = 不在该状态
	return float(npc._zhuang_tai_sheng_yu.get(ming, 0.0))


func _zou_zhuang_tai(delta: float) -> void:
	# 六状态倒数：归零即移除；同类再施加取更长的那个，不叠成两条
	if npc._zhuang_tai_sheng_yu.is_empty():
		return
	var guo_qi: Array[StringName] = []
	for ming in npc._zhuang_tai_sheng_yu:
		var sheng := maxf(0.0, float(npc._zhuang_tai_sheng_yu[ming]) - delta)
		npc._zhuang_tai_sheng_yu[ming] = sheng
		if sheng <= 0.0:
			guo_qi.append(ming)
	for ming in guo_qi:
		npc._zhuang_tai_sheng_yu.erase(ming)
		TeXiaoKu.xia_zhuang_tai(ming, npc)  # 状态结束：头顶光环跟着撤（不留在鱼头上）


func jia_qiang_suan(shi_chang: float, mei_miao: float, bei_yao := true) -> bool:
	# 酸蚀（强酸喷吐）：持续 X 秒，每秒掉 mei_miao 级体型；期间被咬掉肉 ×2
	# 不走六状态：它可以作用在 boss 身上（boss 只免疫六种即时控制）
	# bei_yao=false：共生海葵的毒雾只掉肉+毒晕，不触发「被咬 ×2」的强酸配套弱点
	if npc.si_le or not npc.is_inside_tree():
		return false
	if shi_chang <= 0.0 or mei_miao <= 0.0:
		return false
	npc._qiang_suan_sheng_yu = maxf(npc._qiang_suan_sheng_yu, shi_chang)
	npc._qiang_suan_mei_miao = maxf(npc._qiang_suan_mei_miao, mei_miao)
	npc._qiang_suan_bei_yao = npc._qiang_suan_bei_yao or bei_yao
	return true


func qiang_suan_sheng_yu() -> float:
	# 酸蚀剩余读数：测试与表现层用
	return npc._qiang_suan_sheng_yu


func _zou_qiang_suan(delta: float) -> void:
	# 酸蚀节拍：满 1 秒掉一次肉（掉出的肉块玩家/NPC 都能捡）
	if npc._qiang_suan_sheng_yu <= 0.0:
		return
	npc._qiang_suan_ji_shi += delta
	while npc._qiang_suan_ji_shi >= 1.0 and npc._qiang_suan_sheng_yu > 0.0:
		npc._qiang_suan_ji_shi -= 1.0
		npc._qiang_suan_sheng_yu = maxf(0.0, npc._qiang_suan_sheng_yu - 1.0)
		var diao := minf(npc._qiang_suan_mei_miao, npc.tixing - npc.ZUI_XIAO_TI_XING)
		if diao > 0.0:
			npc.tixing -= diao
			npc._ying_she_ti_xing()
			npc.diao_rou(1, diao)  # 掉肉走现有流程：肉块会掉出来（批次 12：连咬零特效，白闪已删）
	if npc._qiang_suan_sheng_yu <= 0.0:
		npc._qiang_suan_mei_miao = 0.0
		npc._qiang_suan_ji_shi = 0.0
		npc._qiang_suan_bei_yao = false


func shou_zhi_jie_shang(liang: float) -> void:
	# 无视防御直伤（超压水刀/空间裂缝/等离子齐射）：直扣当前体型，
	# 不经过 shou_dao_yao_ji——跳过减伤/反甲/反毒/记仇，只保留首领败退判定
	if npc.si_le or not npc.is_inside_tree() or liang <= 0.0:
		return
	npc._jie_chu_yin_shen_npc()
	npc.tixing = maxf(npc.ZUI_XIAO_TI_XING, npc.tixing - liang)
	npc._ying_she_ti_xing()  # 批次 12：连咬零特效，直伤白闪已删
	if npc.shi_boss and npc.tixing <= npc._boos_bai_ti_xian():
		npc._bei_ji_bai()
	else:
		npc._jian_cha_yu_wang_bai_tui(null)  # TASK-026：直伤也可能把鱼王打到残血
