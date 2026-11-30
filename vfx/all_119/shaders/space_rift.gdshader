shader_type canvas_item;

// 《深海食纪》空间裂缝 / 裂空步 屏幕折射撕裂 Shader（Godot 4.7.2）
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float open_amount : hint_range(0.0, 1.0) = 0.0;
uniform float grid_res = 64.0;
uniform vec4 edge_color : source_color = vec4(0.71, 0.36, 1.0, 1.0); // #B45CFF
uniform vec4 star_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 grid_uv = floor(UV * grid_res) / grid_res;
	vec2 p = grid_uv - vec2(0.5);
	float jag = (hash(vec2(floor(p.x * 18.0), floor(TIME * 12.0))) - 0.5) * 0.06;
	float half_w = open_amount * 0.16 * max(0.0, 1.0 - abs(p.x) * 2.3);
	float dist = abs(p.y + jag) - half_w;

	if (dist < 0.0) {
		float star = step(0.962, hash(floor(grid_uv * 48.0)));
		COLOR = mix(vec4(0.03, 0.02, 0.08, 1.0), star_color, star);
	} else if (dist < 0.035 && abs(p.x) < 0.46) {
		float hot = smoothstep(0.035, 0.0, dist);
		COLOR = mix(edge_color, vec4(1.0), hot * 0.88);
	} else if (dist < 0.12 && open_amount > 0.05) {
		vec2 warp = normalize(p + vec2(0.001)) * (0.12 - dist) * 0.12 * open_amount;
		COLOR = texture(screen_tex, SCREEN_UV + warp);
	} else {
		discard;
	}
}
