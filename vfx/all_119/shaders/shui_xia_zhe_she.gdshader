shader_type canvas_item;

// 像素级水下折射波（2026-11-28，S 级大招专用）：冲击波经过的一圈海水按 pixel_snap 量化做硬边错位折射，
// 仅峰值 0.3 秒开启。与 T1 时停灰同一底层（hint_screen_texture 读屏幕像素 + filter_nearest 保硬边）。
// 用法：挂在 VfxZheSheBo 画的一块正方形上（UV 0~1 = 以波心为中心的矩形）。

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest; // 全屏像素画面（最近邻采样，不做柔化）
uniform float ban_jing : hint_range(0.0, 1.0) = 0.4; // 波前半径（0 = 波心，1 = 矩形边）
uniform float dai_kuan : hint_range(0.02, 0.5) = 0.16; // 折射波带半宽（相对矩形半宽）
uniform float qiang_du = 0.0; // 折射强度（屏幕像素）；<= 0 整张不画
uniform float kuai_px = 6.0; // 像素块边长（屏幕像素）= pixel_snap × 3
uniform float ran_se : hint_range(0.0, 1.0) = 0.14; // 波带瞬时染色强度
uniform vec4 zhu_se : source_color = vec4(0.6, 0.95, 1.0, 1.0); // 波带染色（跟大招主色）

float hsh(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 d = UV - vec2(0.5);
	float chang = length(d);
	float dist = chang * 2.0;
	// 波带：波前两侧硬边收口（smoothstep 极窄），带外一律不画
	float dai = 1.0 - smoothstep(dai_kuan * 0.55, dai_kuan, abs(dist - ban_jing));
	if (dai <= 0.001 || qiang_du <= 0.01 || chang < 0.0005) {
		discard;
	}
	vec2 dir = d / chang;
	// 像素块：同一块内偏移量一致，且量化到整块 → 硬边阶梯错位而不是连续扭曲
	vec2 kuai = floor(FRAGCOORD.xy / kuai_px);
	float pian = hsh(kuai);
	vec2 cu = floor(vec2(1.0 + pian * 1.6) * dai * qiang_du / kuai_px) * kuai_px;
	vec2 spp = SCREEN_PIXEL_SIZE;
	vec2 ping = SCREEN_UV / spp;
	vec4 src = texture(screen_tex, (ping - dir * cu) * spp);
	// 轻微色散：红通道多错半个块，海水像隔着水层看东西
	src.r = texture(screen_tex, (ping - dir * cu * 1.45) * spp).r;
	vec3 se = mix(src.rgb, zhu_se.rgb, ran_se * dai);
	COLOR = vec4(se, 1.0);
}
