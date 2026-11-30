shader_type canvas_item;

// 《深海食纪》幽冥体 / 隐匿气息：像素抖动半透明虚化 Shader
uniform float stealth_amount : hint_range(0.0, 1.0) = 0.5;
uniform vec4 mist_tint : source_color = vec4(0.09, 0.14, 0.23, 1.0); // #16243A

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = floor(FRAGCOORD.xy * 0.5);
	float checker = mod(px.x + px.y, 2.0);
	float alpha_mul = mix(1.0, mix(0.28, 0.62, checker), stealth_amount);
	COLOR = vec4(mix(tex.rgb, mist_tint.rgb, stealth_amount * 0.55), tex.a * alpha_mul);
}
