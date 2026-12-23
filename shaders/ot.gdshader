shader_type spatial;
render_mode cull_disabled;
// O't: shamolda tebranadi, uzoqda kichrayib yo'qoladi.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 base_col : source_color = vec3(0.15, 0.21, 0.07);
uniform vec3 tip_col : source_color = vec3(0.4, 0.49, 0.17);
uniform vec3 dry_col : source_color = vec3(0.5, 0.43, 0.2);
uniform float fade_from = 26.0;
uniform float fade_to = 36.0;
uniform float snow = 0.0;
varying float hgt;
varying float tint;

void vertex() {
	hgt = UV.y;
	vec3 ipos = MODEL_MATRIX[3].xyz;
	float w = texture(noise_tex, ipos.xz * 0.018 + TIME * vec2(0.035, 0.02)).r - 0.5;
	float g = sin(TIME * 1.9 + ipos.x * 0.8 + ipos.z * 1.1);
	float k = hgt * hgt;
	VERTEX.x += (w * 0.55 + g * 0.035) * k;
	VERTEX.z += (w * 0.35) * k;
	float fade = 1.0 - smoothstep(fade_from, fade_to, distance(ipos, CAMERA_POSITION_WORLD));
	VERTEX.y *= fade;
	VERTEX.xz *= mix(0.3, 1.0, fade);
	tint = texture(noise_tex, ipos.xz * 0.011).r;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec3 tip = mix(tip_col, dry_col, smoothstep(0.4, 0.72, tint) * 0.75);
	vec3 c = mix(base_col, tip, hgt);
	c = mix(c, vec3(0.9, 0.93, 0.97), snow * smoothstep(0.3, 1.0, hgt) * 0.8);
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
	BACKLIGHT = vec3(0.22, 0.26, 0.08);
}
