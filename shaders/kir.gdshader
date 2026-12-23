shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;
// Model ustidagi mox/zang qatlami (material_overlay). amount 1 → to'liq qoplangan, 0 → toza.

uniform float amount = 1.0;
uniform vec3 tint_a : source_color = vec3(0.2, 0.28, 0.1);
uniform vec3 tint_b : source_color = vec3(0.38, 0.2, 0.08);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.33;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 b = abs(wn);
	b /= (b.x + b.y + b.z);
	float n = texture(noise_tex, wp.zy * scale).r * b.x + texture(noise_tex, wp.xz * scale).r * b.y + texture(noise_tex, wp.xy * scale).r * b.z;
	float s2 = scale * 2.7;
	float n2 = texture(noise_tex, wp.zy * s2 + 0.37).r * b.x + texture(noise_tex, wp.xz * s2 + 0.37).r * b.y + texture(noise_tex, wp.xy * s2 + 0.37).r * b.z;
	float th = 1.0 - amount * 1.2;
	float a = smoothstep(th, th + 0.2, n * 0.7 + n2 * 0.3);
	ALBEDO = mix(tint_a, tint_b, smoothstep(0.35, 0.7, n2)) * mix(0.7, 1.15, n);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	ALPHA = a * 0.86 * step(0.004, amount);
}
