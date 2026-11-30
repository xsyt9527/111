shader_type canvas_item;

// 《深海食纪》凝胶弹肤：挂在鱼本体 Sprite2D 上，受击时 Tween bounce_t 0 -> 1
uniform float bounce_t : hint_range(0.0, 1.0) = 0.0;
uniform vec4 gel_pink : source_color = vec4(0.96, 0.72, 0.76, 1.0); // #F6B7C1
uniform vec4 gel_cyan : source_color = vec4(0.44, 0.89, 0.82, 1.0); // #6FE3D0

void vertex() {
	float spring = sin(bounce_t * 18.0) * exp(-bounce_t * 4.5);
	VERTEX.x *= (1.0 - spring * 0.28);
	VERTEX.y *= (1.0 + spring * 0.22);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float flash = exp(-bounce_t * 6.0) * 0.55;
	vec3 tint = mix(gel_pink.rgb, gel_cyan.rgb, bounce_t);
	COLOR = vec4(mix(tex.rgb, tint, flash), tex.a);
}
