shader_type spatial;
render_mode cull_disabled;
// Suv: oqim (UV.y bo'ylab), ko'pik, chetda shaffof. flow = 0 bo'lsa ko'l (tinch suv).
uniform sampler2D wave_tex : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.05, 0.13, 0.13);
uniform vec3 sky_tint : source_color = vec3(0.38, 0.5, 0.6);
uniform float flow = 1.0;
uniform float alpha = 0.82;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = mix(wp.xz * 0.05, vec2(UV.x * 0.6, UV.y), step(0.01, flow));
	float sp = flow * (0.25 + COLOR.r * 0.5);
	vec3 a = texture(wave_tex, uv * vec2(1.0, 0.7) + vec2(0.0, -TIME * sp)).rgb;
	vec3 b = texture(wave_tex, uv * vec2(1.7, 1.3) + vec2(0.31, -TIME * sp * 1.6)).rgb;
	vec3 still_a = texture(wave_tex, wp.xz * 0.04 + TIME * vec2(0.008, 0.005)).rgb;
	vec3 still_b = texture(wave_tex, wp.xz * 0.09 - TIME * vec2(0.006, 0.009)).rgb;
	NORMAL_MAP = mix((still_a + still_b) * 0.5, (a + b) * 0.5, step(0.01, flow));
	NORMAL_MAP_DEPTH = mix(0.35, 0.8, step(0.01, flow));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 c = mix(tint, sky_tint, fres * mix(0.75, 0.45, step(0.01, flow)));
	// ko'pik
	float f = texture(noise_tex, vec2(UV.x * 2.2, UV.y * 0.22 - TIME * sp * 0.5)).r * 0.6 + texture(noise_tex, vec2(UV.x * 5.0 + 0.3, UV.y * 0.6 - TIME * sp * 0.9)).r * 0.4;
	float foam = smoothstep(0.66 - COLOR.r * 0.22, 0.84, f) * flow * (0.1 + COLOR.r * 0.9);
	c = mix(c, vec3(0.92, 0.96, 0.98), clamp(foam, 0.0, 0.9));
	float edge = mix(1.0, smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x), step(0.01, flow));
	ALBEDO = c;
	ALPHA = alpha * edge;
	ROUGHNESS = 0.05 + foam * 0.5;
	METALLIC = mix(0.2, 0.0, step(0.01, flow));
	SPECULAR = mix(0.7, 0.45, step(0.01, flow));
}
