# TASK-032 被动专属特效 + 主动特效替换（pixelfx 扩展）

## 任务

1. **主动名不符实 5 处替换**（A 换绑 + B 新写混合）：
   - 鱼雷冲刺：`yu.gd` 改播已烘未用的 `jn_yu_lei`（projectiles/rocket）
   - 血腥狂热 `jn_xue_xing`：healing-bloom（花开形状）→ 新写血雾狂热
   - 狂暴撕咬 `jn_kuang_bao`：holy/sunburst（神圣日芒）→ 新写狂暴爪痕爆发
   - 潜伏突袭 `jn_qian_fu`：spawn/poof（死亡烟雾）→ 新写暗影潜袭（暗雾包裹+红眼闪）
   - 幽灵齐射 `you_ling`：cannonball（炮弹炮口烟）→ 换绑幽灵弹幕类
   - 空间裂缝 `kong_jian`：energy-disc（能量盘）→ 新写空间撕裂（紫黑裂隙+白边）
2. **删除孤儿特效 3 键**：`tao_tie` / `lie_kou` / `she_hun`（宿主巨口鱼已被砍，代码 0 调用）
3. **被动专属特效（用户重点）**：
   - P0 存活的 27 条进化被动（巨口鱼 3 + 铜眼鱼 3 已随宿主退池，跳过）
   - 通用被动有触发点的 8 条：硬鳞反击、毒棘护体、毒腺、暴食连锁、绝境反咬、肾上腺、贪食回复、隐匿气息
   - 每条 = manifest 新键（`bd_` 前缀）+ pixelfx 库内换绑或新写特效 + 游戏侧触发接线
4. **管线收尾**：manifest 更新 → 重烘焙 → 重生成 `te_xiao_ku_zi_yuan.gd` → 跑测试 → Godot headless 截图验收

## 硬口径（沿用 TASK-031）

- 单档高清：normal ≤160px、full ≤256px、small ≤128px
- 尺寸跟体型：范围型 = 判定直径；贴身 = 体长 × 系数；光环挂 `-0.75 × ti_gao`
- 动画名统一 `bao`；键名 `bd_<被动拼音>`；缺资源回退旧特效不阻塞战斗
- 回退：所有新接入 `if TeXiaoKu.bo_ming(...) == null: 旧逻辑/无表现`

## 被动特效设计表（35 条）

| 被动 id | 中文名 | 触发点 | 方案 | pixelfx id / 新写 | 调色 |
|---|---|---|---|---|---|
| ning_jiao_tan_fu | 凝胶弹肤 | 被咬减伤结算 | 新写 | nature/gel-bounce（新） | 肉粉+青绿 |
| ji_yin_she_lu | 基因摄录 | 升级选卡获得能力 | 新写 | arcane/dna-spiral（新） | 青绿+紫+金 |
| xie_ya_ji_dong | 泄压机动 | 超压水刀释放后 | 换绑 | water/water-jet 反向 | 青蓝白 |
| duo_tou_rong_cuo | 多头容错 | 被咬掉肉 3s 窗口 | 新写 | lightning/head-regrow（新） | 青蓝+紫 |
| ming_lei_lin | 鸣雷鳞 | 电系触发 | 换绑 | scifi/force-field | electric |
| jin_shu_chi_li | 金属斥力 | 船招命中减伤 | 换绑 | scifi/energy-core | 银紫 |
| ye_cha_fan | 夜叉帆 | 高速转向 | 新写 | fire/ghost-trail（新） | 紫+珊瑚红 |
| hua_xiang_yi | 滑翔翼 | 跃水滑翔 | 换绑 | status/haste | 青绿 |
| you_ling_chuan_hai | 幽灵船骸 | 被咬 25% 概率 | 换绑 | shadow/grasping-hands | 幽蓝+紫 |
| wang_ling_gu_qu | 亡灵骨躯 | 致命咬保命 | 新写 | spawn/bone-reform（新） | 骨白+幽蓝 |
| lie_kong_bu | 裂空步 | 受击瞬移 | 新写 | arcane/blink-step（新） | 青蓝+紫 |
| po_jia_long_lin | 破甲龙鳞 | 对大目标咬/被大目标咬 | 新写 | impacts/armor-crack（新） | 青绿+金 |
| gong_sheng_hai_kui | 共生海葵 | 每 4s 毒雾 | 新写 | nature/anemone-puff（新） | 珊瑚粉+毒绿 |
| jin_shen_ji_ma | 近身即麻 | 每 1s 近身毒电 | 换绑 | scifi/emp-blast small | 毒绿+青蓝 |
| she_fa_pen_du | 蛇发喷毒 | 受击喷毒 | 换绑 | nature/acid-splash | 毒绿+紫 |
| shun_feng_yi | 顺风翼 | 常驻顺风 | 换绑 | status/haste 循环 | 白+青绿 |
| gu_zhi_zhong_jia | 骨质重甲 | 被咬减伤+反伤 | 换绑 | impacts/shield-block | 奶油白 |
| lei_yan_suo_ding | 雷眼锁定 | 锁定最远目标 | 沿用 | 已有 lei_yan（ui/exclamation 紫） | — |
| you_ming_ti | 幽冥体 | 常驻暗雾 | 新写 | shadow/dark-veil（新） | 深蓝+幽绿 |
| xing_zuo_yu_hui | 星座余晖 | 破隐 1s 无敌 | 新写 | arcane/star-veil（新） | 星蓝+金 |
| bao_lie_ti_zhi | 爆裂体质 | 被咬 30% 概率 | 换绑 | impacts/crit-hit | 白+青绿 |
| xian_shan_zhi_bei | 仙山之背 | 常驻减伤+挡击 | 新写 | nature/mountain-guard（新） | 墨蓝+金 |
| shen_yuan_zhuang_jia | 深渊装甲 | 小体型攻击者弹开 | 换绑 | scifi/force-field | 墨蓝+星蓝 |
| xing_yu_ling_yu | 星域领域 | 吞星 5s 暗场 | 换绑 | shadow/black-hole | 星蓝+紫 |
| ju_qun | 聚群 | 同种近距加成 | 新写 | arcane/swarm-link（新） | 金+青绿 |
| xing_chuan_bo_san | 星传播散 | 孢子死亡 | 换绑 | nature/spore-burst | 紫+毒绿+星蓝 |
| ji_guang_gui_ji | 极光轨迹 | 齐射后 3s 轨迹 | 沿用 | 已有 ji_guang（weather/aurora） | — |
| ying_lin_fan_ji | 硬鳞反击 | 弹伤时 | 新写 | impacts/scale-reflect（新） | 钢白+青 |
| du_ji_hu_ti | 毒棘护体 | 咬人者中毒 | 换绑 | nature/thorns | poison |
| du_xian | 毒腺 | NPC 蓑鲉咬人反馈 | 换绑 | nature/toxic-puddle | poison |
| bao_shi_lian_suo | 暴食连锁 | 窗口期咬伤 | 沿用 | 已有 fb_lian_suo（combo 金字） | — |
| jue_jing_fan_yao | 绝境反咬 | 濒死反击 | 换绑 | impacts/crit-hit | 血红 |
| shen_shang_xian | 肾上腺 | 低血加速 | 换绑 | status/haste | 血红 |
| tan_shi_hui_fu | 贪食回复 | 进食回复 | 换绑 | nature/healing-bloom | heal |
| yin_ni_qi_xi | 隐匿气息 | 被感知降低 | 新写 | shadow/dim-veil（新） | 暗灰蓝 |

> 新写 14 个：gel-bounce、dna-spiral、ghost-trail、bone-reform、blink-step、armor-crack、anemone-puff、
> dark-veil、star-veil、mountain-guard、swarm-link、scale-reflect、dim-veil + 主动 4 个（blood-mist、
> rage-claw、ambush-veil、rift-tear）。换绑 17 个直接进 manifest。沿用 3 个已有键。

## 主动替换表（5 条）

| 键 | 现状 | 新方案 |
|---|---|---|
| jn_yu_lei | 已烘未接 | 接线（yu.gd 冲刺起手改播 jn_yu_lei） |
| jn_xue_xing | healing-bloom 血色 | 新写 status/blood-mist（血雾上涌+红粒） |
| jn_kuang_bao | sunburst 血色 | 新写 melee/rage-claw（爪痕三连斩+红爆） |
| jn_qian_fu | poof 绿色 | 新写 shadow/ambush-veil（暗影包裹+红眼闪现） |
| you_ling | cannonball 蓝 | 换绑 arcane/arcane-missiles（幽蓝弹幕） |
| kong_jian | energy-disc 阴影 | 新写 shadow/rift-tear（紫黑裂隙+白边撕开） |

## 验收

- `node tools/check.mjs <新写 id>` 全绿；渲染 contact sheet 给用户看
- 重烘焙后 `ce_shu_ju` 全过；42 主动 + 27+8 被动键全在资源表
- Godot headless 截图（yan_shou_jie_tu 工具）对比替换前后
