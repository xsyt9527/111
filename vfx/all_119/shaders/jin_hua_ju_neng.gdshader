shader_type canvas_item;

// 2026-11-27 进化聚能·鱼身轮廓（T3，Gemini 出品）：挂在鱼的 AnimatedSprite2D 上
// white_out 越高鱼身越白；rim_* 控制边缘描边光；全部为 0 时与原图一致

uniform float white_out : hint_range(0.0, 1.0) = 0.0; // 范围 0~1，鱼身发白强度（0 为原图，1 为近纯白剪影）
uniform vec4 rim_color : source_color = vec4(1.0, 0.92, 0.52, 1.0); // RGBA，边缘描边光颜色
uniform float rim_width : hint_range(0.0, 4.0) = 1.5; // 范围 0~4，边缘描边宽度（像素）
uniform float rim_intensity : hint_range(0.0, 1.0) = 0.0; // 范围 0~1，边缘描边光亮度

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * rim_width;

	float max_a = 0.0;
	float min_a = 1.0;
	if (rim_width > 0.001 && rim_intensity > 0.001) {
		float a1 = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
		float a2 = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
		float a3 = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		float a4 = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
		float a5 = texture(TEXTURE, UV + vec2(px.x, px.y)).a;
		float a6 = texture(TEXTURE, UV + vec2(-px.x, px.y)).a;
		float a7 = texture(TEXTURE, UV + vec2(px.x, -px.y)).a;
		float a8 = texture(TEXTURE, UV + vec2(-px.x, -px.y)).a;
		max_a = max(max(max(a1, a2), max(a3, a4)), max(max(a5, a6), max(a7, a8)));
		min_a = min(min(min(a1, a2), min(a3, a4)), min(min(a5, a6), min(a7, a8)));
	}

	float outer_rim = step(base.a, 0.05) * smoothstep(0.1, 0.5, max_a) * rim_intensity;
	float inner_rim = step(0.05, base.a) * (1.0 - smoothstep(0.1, 0.5, min_a)) * rim_intensity * 0.45;

	vec3 whitened = mix(base.rgb, vec3(0.95, 0.97, 1.0), white_out * 0.92);
	vec3 body_rgb = mix(whitened, rim_color.rgb, inner_rim);

	if (outer_rim > 0.001) {
		COLOR = vec4(rim_color.rgb, outer_rim * rim_color.a);
	} else {
		COLOR = vec4(body_rgb, base.a);
	}
}
