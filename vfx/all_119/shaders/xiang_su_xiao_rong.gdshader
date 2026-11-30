shader_type canvas_item;

// 像素蚀刻消散（2026-11-28）：按屏幕像素块逐格抠掉正在淡出的程序特效，替代纯 alpha 淡出的「发灰」。
// 挂在 PixelVfxNode 本体（普通混合）上；xiao_rong = 0 时逐像素原样输出，画面不变。
// instance uniform：全项目共用一份材质，每个节点各写各的参数（不新增材质实例）。

instance uniform float xiao_rong : hint_range(0.0, 1.0) = 0.0; // 已消散比例 0~1：块哈希低于它的像素块整块抠掉
instance uniform float kuai_px = 6.0; // 像素块边长（屏幕像素）= pixel_snap × 3
instance uniform vec2 kuai_zhong_zi = vec2(0.0); // 每个节点各不相同的块哈希种子（避免所有特效同一帧碎在同一格）

float hsh(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// 只做抠块，不写 COLOR：顶点色（含 alpha）原样往下走
	if (xiao_rong > 0.001) {
		vec2 kuai = floor(FRAGCOORD.xy / kuai_px) + kuai_zhong_zi;
		if (hsh(kuai) < xiao_rong) {
			discard;
		}
	}
}
