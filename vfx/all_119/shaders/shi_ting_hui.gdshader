shader_type canvas_item;

// 2026-11-27 时停画风（T1，Gemini 出品）：全屏去色成冷灰调 + 边缘径向涟漪
// 用法：挂在盖满全屏的 ColorRect 上；desat_amount / ripple_strength 为 0 时画面不变

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest; // 读取全屏像素画面（最近邻采样保留像素锐利度）
uniform float desat_amount : hint_range(0.0, 1.0) = 0.0; // 范围 0~1，全屏去色强度（0 为原色，1 为全灰蓝调）
uniform vec2 ripple_center = vec2(0.5, 0.5); // 范围 0~1，涟漪扩散中心（屏幕 UV 坐标）
uniform float ripple_radius : hint_range(0.0, 1.5) = 0.0; // 范围 0~1.5，进场涟漪当前扩散半径
uniform float ripple_strength : hint_range(0.0, 0.05) = 0.0; // 范围 0~0.05，画面边缘与涟漪扭曲强度
uniform vec4 tint_color : source_color = vec4(0.76, 0.84, 0.94, 1.0); // RGBA，去色后的冷灰蓝着色色
uniform float keep_px : hint_range(0.0, 2000.0) = 0.0; // 范围 0~2000，涟漪中心保留原色的半径（屏幕像素；0 = 全屏都灰）

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 delta = uv - ripple_center;
	float dist = length(delta);
	vec2 dir = dist > 0.0001 ? (delta / dist) : vec2(0.0);

	// 边缘径向波纹权重（中心不动，越靠边缘越明显）
	float edge_mask = smoothstep(0.18, 0.72, dist);
	// 进场扩散涟漪波带
	float ring_band = exp(-pow((dist - ripple_radius) * 14.0, 2.0)) * sin((dist - ripple_radius) * 52.0);
	float edge_wave = sin(dist * 36.0 - ripple_radius * 12.0) * edge_mask * 0.35;

	vec2 sample_uv = clamp(uv + dir * (ring_band + edge_wave) * ripple_strength, vec2(0.0), vec2(1.0));
	vec4 src = texture(screen_tex, sample_uv);

	float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gray_tinted = vec3(luma) * tint_color.rgb;
	vec3 out_rgb = mix(src.rgb, gray_tinted, desat_amount);

	// 中心保留原色（2026-11-27）：时停里主角不发灰——聚能发白的鱼身、金边、爆发光保持金白
	if (keep_px > 0.0) {
		float px_dist = length(delta / SCREEN_PIXEL_SIZE);
		float keep = 1.0 - smoothstep(keep_px * 0.7, keep_px, px_dist);
		out_rgb = mix(out_rgb, src.rgb, keep);
	}

	COLOR = vec4(out_rgb, src.a);
}
