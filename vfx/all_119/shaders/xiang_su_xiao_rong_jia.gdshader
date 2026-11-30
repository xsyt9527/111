shader_type canvas_item;
render_mode blend_add;

// 像素蚀刻消散 · 叠亮层版（2026-11-28）：与 xiang_su_xiao_rong.gdshader 同算法，
// 多一个 blend_add（等价于原来的 CanvasItemMaterial.BLEND_MODE_ADD），挂在 PixelVfxNode 的叠亮子层上。

instance uniform float xiao_rong : hint_range(0.0, 1.0) = 0.0;
instance uniform float kuai_px = 6.0;
instance uniform vec2 kuai_zhong_zi = vec2(0.0);

float hsh(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	if (xiao_rong > 0.001) {
		vec2 kuai = floor(FRAGCOORD.xy / kuai_px) + kuai_zhong_zi;
		if (hsh(kuai) < xiao_rong) {
			discard;
		}
	}
}
