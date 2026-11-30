# TASK-031 进化形态骨骼动画接入

## 目标
把 rigs/ 下 30 个进化形态的骨骼动画（you_yong / ken_shi / bei_chi）接入游戏：
1. 玩家局内进化后：骨骼动画替换 6 帧序列帧外观；吃一口播 ken_shi，被吃掉播 bei_chi
2. 进化三选一弹窗：三张分支卡显示动态骨骼预览
3. 图鉴进化页：已点亮形态卡显示动态骨骼预览（未点亮保持灰剪影，防剧透）

## 实现
- 新增 `scripts/jin_hua_rig_ku.gd`（JinHuaRigKu）：30 个 bian_hao → rig 场景注册表（懒加载缓存）
- 新增 `scripts/yu_rig_ying_ling.gd`（YuRigYingLing）：骨骼显示层，每帧镜像 AnimatedSprite2D 的
  翻转/染色/旋转/缩放；动画映射 you→you_yong、chi→ken_shi、bei→bei_chi；静态 `jian_ui()` 供 UI 卡面
- `scenes/Yu.tscn`：根下加 `YuRig` 节点（Node2D + 上述脚本），与 $AnimatedSprite2D 并列
- `scripts/yu.gd`：4 个钩子
  - `ying_yong_xing_tai` → `_geng_xin_jin_hua_rig(&"")`（基础形态回退序列帧）
  - `_ying_yong_jin_hua` → `_geng_xin_jin_hua_rig(jin_hua.bian_hao)`（进化切 rig）
  - `_tun_chi_maichong` → `rig.bo_chi()`（吃一口）
  - `_si_wang` → 先播 `bei_chi` 0.55 秒再切结算（被吃掉看得见）
- `scripts/jin_hua_dan_chuang.gd`：`_bu_rig()` 给分支卡挂骨骼预览
- `scripts/tu_jian.gd`：`_bu_ka_rig()` 给已点亮进化卡挂骨骼预览（开关 `TIAN_JIN_HUA_RIG`）

## 回退与兼容
- 任何形态没有 rig / 场景加载失败 → 自动保留原序列帧外观，行为与接入前一致
- 不改变任何数值/碰撞/吞噬逻辑；只替换“看起来是什么”

## 验证
- `tests/rig_jie_ru_jian_cha.gd`：30 个注册项全部可加载、每个 rig 含三动画、YuRig 节点就位、jian_ui 可用
- `tests/yu_rig_yanshi.tscn`：局内外观视觉验证（移动/吃/被吃三段）
