shader_type spatial;
// Uzoq tog'lar: balandlik va qiyalik bo'yicha o'rmon / qoya / qor.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float snow_line = 330.0;
uniform float tree_line = 210.0;
uniform float snow = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
}

void fragment() {
	vec3 n = normalize(wn);
	float n1 = texture(noise_tex, wp.xz * 0.0011).r;
	float n2 = texture(noise_tex, wp.xz * 0.0075).r;
	float n3 = texture(noise_tex, wp.xz * 0.045).r;
	float slope = 1.0 - n.y;
	vec3 forest = mix(vec3(0.08, 0.13, 0.065), vec3(0.14, 0.17, 0.07), smoothstep(0.3, 0.75, n2)) * mix(0.85, 1.1, n3);
	vec3 autumn = vec3(0.42, 0.24, 0.07);
	forest = mix(forest, autumn, smoothstep(0.55, 0.75, n3) * smoothstep(0.5, 0.3, n1) * 0.6);
	vec3 meadow = vec3(0.32, 0.31, 0.14) * mix(0.8, 1.1, n3);
	vec3 rock = mix(vec3(0.3, 0.28, 0.26), vec3(0.46, 0.43, 0.4), n2) * mix(0.8, 1.1, n3);
	float h = wp.y + (n2 - 0.5) * 90.0;
	vec3 c = mix(forest, meadow, smoothstep(tree_line - 40.0, tree_line + 30.0, h));
	c = mix(c, rock, smoothstep(0.22, 0.42, slope + (n3 - 0.5) * 0.1));
	c = mix(c, rock, smoothstep(tree_line + 20.0, tree_line + 110.0, h));
	float sl = mix(snow_line, -200.0, snow);
	float sk = smoothstep(sl - 30.0, sl + 60.0, h) * smoothstep(0.75, 0.35, slope + (n3 - 0.5) * 0.25);
	c = mix(c, vec3(0.93, 0.95, 0.99), sk);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.6, sk);
	SPECULAR = 0.2;
}
