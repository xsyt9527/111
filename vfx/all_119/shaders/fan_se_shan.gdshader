shader_type canvas_item;

// 1 帧黑白反色闪（2026-11-28，打击感中枢）：暴击 / 大招出手那一帧把画面反相成黑白负片，下一帧立即撤掉。
// 与 T1 时停灰同一底层（hint_screen_texture 读屏幕像素）。挂在盖满全屏的 ColorRect 上（CanvasLayer 1，只反世界、不反 HUD）。

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest; // 全屏像素画面
uniform float qiang_du : hint_range(0.0, 1.0) = 0.55; // 反相强度：0 = 原画面，1 = 完全负片

void fragment() {
	vec4 src = texture(screen_tex, SCREEN_UV);
	float liang = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	vec3 fan = vec3(1.0 - liang);
	COLOR = vec4(mix(src.rgb, fan, qiang_du), 1.0);
}
