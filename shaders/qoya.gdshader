shader_type spatial;
// Qoya: uch tomonlama tekstura, ustida mox, qishda qor.
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float tex_scale = 0.22;
uniform float moss = 0.75;
uniform float snow = 0.0;
uniform float wet = 0.0;
uniform vec3 tint : source_color = vec3(0.8, 0.78, 0.75);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 bw = pow(abs(n), vec3(5.0));
	bw /= (bw.x + bw.y + bw.z);
	vec3 c = texture(rock_tex, wp.zy * tex_scale).rgb * bw.x + texture(rock_tex, wp.xz * tex_scale).rgb * bw.y + texture(rock_tex, wp.xy * tex_scale).rgb * bw.z;
	float n1 = texture(noise_tex, wp.xz * 0.07 + wp.y * 0.05).r;
	float n2 = texture(noise_tex, wp.xz * 0.6 + wp.y * 0.4).r;
	c *= tint * mix(0.7, 1.12, n1);
	float mk = smoothstep(0.45, 0.8, n.y * 0.75 + (n1 - 0.5) * 0.9 + (n2 - 0.5) * 0.3) * moss;
	c = mix(c, vec3(0.13, 0.2, 0.06) * mix(0.7, 1.4, n2), mk);
	c *= mix(1.0, 0.7, wet);
	float sk = smoothstep(0.45, 0.75, snow * 1.4 * n.y + (n2 - 0.5) * 0.3 - 0.15) * step(0.01, snow);
	c = mix(c, vec3(0.93, 0.95, 0.98), sk);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.88, 0.95, mk), 0.5, wet * (1.0 - mk));
	SPECULAR = 0.3;
}
