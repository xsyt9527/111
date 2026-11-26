# TASK-032 实现报告：被动专属特效 + 主动特效替换

- 任务：pixelfx 特效扩展与替换（用户 2026-11-25 拍板：A+B 混合、被动全做、孤儿删、截图验收）
- 实现日期：2026-11-26
- 基线：`d3aebb2`（开工前全量存档）
- 管线：`tools/texiao/geng_xin_manifest_032.py`（清单增删改）→ `hong_bei_texiao_v2.py` 重烘焙 → `te_xiao_ku_zi_yuan.gd` 重生成

## 一、主动特效替换（6 处）

| 键 | 原特效 | 现特效 | 说明 |
|---|---|---|---|
| jn_yu_lei | 烘了未接线（游戏播 fb_tun_shui 水花） | projectiles/rocket（已烘） | `yu.gd` 鱼雷冲刺起手改接，名实相符 |
| jn_xue_xing | nature/healing-bloom（治疗花开） | **新写** status/blood-mist | 血雾上涌+血珠盘旋，符合「血腥狂热」 |
| jn_kuang_bao | holy/sunburst（神圣日芒） | **新写** melee/rage-claw | 三连爪痕+狂暴白闪，符合「狂暴撕咬」 |
| jn_qian_fu | spawn/poof（死亡烟雾） | **新写** shadow/ambush-veil | 暗影裹身+红眼闪，符合「潜伏突袭」 |
| you_ling | projectiles/cannonball（炮口火药烟） | arcane/arcane-missiles（换绑） | 幽蓝紫弹幕齐射 |
| kong_jian | projectiles/energy-disc（能量盘） | **新写** shadow/rift-tear | 紫黑裂隙撕开+白边+合拢金闪 |

## 二、孤儿特效删除（3 键）

`tao_tie` / `lie_kou` / `she_hun` 从 manifest、资源目录、资源表删除（宿主巨口鱼素材已在 2026-11-25 删除，代码 0 调用）。

## 三、被动专属特效（32 新键 + 4 借键登记）

**新写 pixelfx 特效 14 个**（`src/fx/`，全部过 `check.mjs`）：
nature/gel-bounce、arcane/dna-spiral、lightning/head-regrow、fire/ghost-trail、
spawn/bone-reform、arcane/blink-step、impacts/armor-crack、nature/anemone-puff、
shadow/dark-veil、arcane/star-veil、nature/mountain-guard、arcane/swarm-link、
shadow/dim-veil、impacts/scale-reflect

**换绑 18 个**（库内现成 + 调色）：泄压机动→water-jet、鸣雷鳞→energy-core、金属斥力→force-field、
滑翔翼/顺风翼/肾上腺→haste、幽灵船骸→grasping-hands、破甲龙鳞→armor-crack、
近身即麻→emp-blast、蛇发喷毒→acid-splash、骨质重甲→shield-block、
星座余晖→star-veil、爆裂体质→crit-hit、深渊装甲→force-field、星域领域→black-hole、
星传播散→spore-burst、毒棘护体→thorns、毒腺→toxic-puddle、绝境反咬→crit-hit、贪食回复→healing-bloom

**借已有键 4 个**：电感受器/锈鳞→jn_dian_gan、暴食连锁→fb_lian_suo、撕裂齿→fb_chi_rou

### 接线点

- `te_xiao_ku.gd`：新增 `BEI_DONG_KU`（36 条）+ `bo_bei_dong()` + `bei_dong_key()` + `aur_ma_chong()`
- `yu.gd`（16 条）：凝胶弹肤、泄压机动、鸣雷鳞、多头容错、金属斥力、夜叉帆、滑翔翼、
  幽灵船骸、亡灵骨躯、裂空步、破甲龙鳞、毒棘护体、硬鳞反击、毒腺、绝境反咬、贪食回复、
  肾上腺/隐匿气息（脉冲）、裂空步（受击）
- `zhuan_shu_ku/fen_yu.gd`：仙山之背（脉冲）、深渊装甲、星域领域
- `zhuan_shu_ku/lan_yu.gd`：聚群（脉冲）、星传播散
- `zhuan_shu_ku/ye_deng_long_yu.gd`：幽冥体（脉冲）、星座余晖、爆裂体质
- `zhuan_shu_ku/zong_yu.gd`：顺风翼（脉冲）、骨质重甲、雷眼锁定
- `neng_li_dan_chuang.gd`：基因摄录（选卡瞬间，暂停中 ALWAYS 播）
- `tu_jian.gd`：被动预览表全部升级到 bd_ 键

## 四、回退

所有新接入保持 `if TeXiaoKu.bo_bei_dong(...) == null: 旧逻辑`；`SHI_YONG_V2=false` 一键回退。

## 五、验收

- `check.mjs`：18 个新写特效全过
- 烘焙：114 套（85 - 3 孤儿 + 32 新键）8.06MB
- 测试：4275 passed / 0 failed（ce_shu_ju 2204、ce_panding 1563、ce_zhang_ben 249、ce_jie_suo 140、
  ce_ying_yang 55、ce_bian_jie 25、ce_zhan_dou 20、ce_ying_yang_yun_xing 11、ce_yao_gan 8）
- 截图：`tools/texiao/jietu_032/` 38 张 + `jietu_032_huizong.png` 汇总
