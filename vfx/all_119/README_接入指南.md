# 《深海食纪》Godot 4.7.2 全量 119 条程序化像素特效库（核心 + 补充 + 被动补全完整版）

## 1. 3 步快速接入
1. 将本文件夹整体复制到 Godot 工程目录，例如 `res://vfx/all_119/`。
2. 在任意鱼或技能脚本中直接一行调用（无需 Autoload）：
   ```gdscript
   # 一次性特效（播放完毕自动 queue_free）
   VfxManager.play_vfx(target_fish, "bd_bei_ci_zhi_jue", bite_pos)

   # 兼容旧程序键别名（jn_* / bd_* 自动双向映射）
   VfxManager.play_vfx(fish_node, "jn_yu_lei", Vector2.ZERO, fish_node.rotation)
   VfxManager.play_vfx(fish_node, "bd_ning_jiao_tan_fu")

   # 常驻循环特效（支持平滑淡出）
   var aura := VfxManager.play_vfx(fish_node, "bd_ling_min_wei_qi")
   if is_instance_valid(aura):
       aura.stop_vfx()
   ```
3. **实机画廊一键预览全部 119 条**：新建空 `Node2D` 场景，挂上 `vfx_gallery_test.gd` 按 `F6` 运行，按 `← / →` 切换、`Space` 重播。

## 2. 模块结构（共 119 条特效 + 3 个 Shader）
- `pixel_vfx_node.gd`：核心基类（像素网格对齐 + Normal/Additive 双层 + 循环淡出）
- `vfx_manager.gd`：统一入口与 119 条全量 ID 注册表
- `vfx_active_6.gd`：P0 §3 通用主动替换（6 条）
- `vfx_passive_species_a.gd`：P0 §4.1–4.5 蜗牛鱼/电鳗/旗鱼/剑鱼/蓑鲉被动（15 条）
- `vfx_passive_species_b.gd`：P0 §4.6–4.9 金枪鱼/灯笼鱼/鲸鲨/钻光鱼被动（12 条）
- `vfx_passive_generic_7.gd`：P0 §4.10 通用被动（7 条）
- `vfx_p1_generic_8.gd`：P1 §5 通用主动其余（8 条）
- `vfx_p1_species_a_13.gd`：P1 §5 蜗牛鱼/电鳗/旗鱼/剑鱼/蓑鲉主动（13 条）
- `vfx_p1_species_b_12.gd`：P1 §5 金枪鱼/灯笼鱼/鲸鲨/钻光鱼主动（12 条，含重做 `ying_ju_cheng_long`）
- `vfx_supp_p0_boss_and_passives_8.gd`：补充批 P0 机械船四招 + 借用键被动（8 条）
- `vfx_supp_p1_feedback_16.gd`：补充批 P1 通用战斗反馈（16 条）
- `vfx_supp_p1_sys_and_status_14.gd`：补充批 P1 全屏系统 + 状态光环（14 条）
- `vfx_passive_extra_8.gd`：被动补全批 通用被动专属 `bd_*`（8 条：6 条 P0 单次 + 2 条 P1 循环）
- `shaders/`：`space_rift.gdshader`（折射撕裂）、`gel_bounce.gdshader`（受击弹簧形变）、`stealth_blur.gdshader`（像素虚化暗雾）
