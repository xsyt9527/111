// 远海渐暗层（无限世界 2026-11-29）：
// 挂在铺满 ±10 万 px 的 1×1 白色 Sprite2D 上（z=3，鱼之上、技能特效之下），
// 按「像素到祖海中心的距离」压暗：亮圈内全透 → 半径间平滑过渡 → 圈外恒最暗。
// 越游越黑的世界感来自这里；技能特效 z>3 不被压暗，在暗中发光。
shader_type canvas_item;

uniform vec2 zhong_xin = vec2(2064.0, 1152.0);  // 祖海中心（世界坐标）
uniform float bian_jing = 200000.0;             // Sprite 覆盖的世界边长（UV → 世界坐标用）
uniform float nei_ban_jing = 2600.0;           // 亮圈半径：圈内完全不压
uniform float wai_ban_jing = 6400.0;            // 全暗半径：圈外压到 zui_da
uniform vec3 an_se = vec3(0.0, 0.008, 0.02);    // 压暗色（蓝黑）
uniform float zui_da = 0.5;                     // 最暗强度上限：留可读性

void fragment() {
	vec2 shi_jie = zhong_xin + (UV - vec2(0.5)) * bian_jing;
	float r = distance(shi_jie, zhong_xin);
	float a = smoothstep(nei_ban_jing, wai_ban_jing, r) * zui_da;
	COLOR = vec4(an_se, a);
}
