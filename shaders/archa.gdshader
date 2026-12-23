shader_type spatial;
render_mode cull_disabled;
// Archa ignabargi: shaffof shox kartalari, shamolda yengil tebranadi.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(0.85, 1.0, 0.8);
uniform float snow = 0.0;
varying float tip;
varying float hgt;

void vertex() {
	tip = COLOR.a;
	hgt = VERTEX.y;
	vec3 ipos = MODEL_MATRIX[3].xyz;
	float ph = ipos.x * 0.31 + ipos.z * 0.17;
	float w = sin(TIME * 1.1 + ph + VERTEX.y * 5.0);
	VERTEX.y += w * 0.0035 * tip;
	VERTEX.x += sin(TIME * 0.6 + ph) * 0.006 * VERTEX.y * VERTEX.y;
}

void fragment() {
	float lod = max(textureQueryLod(albedo_tex, UV).x, 0.0);
	vec4 t = texture(albedo_tex, UV);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 c = t.rgb * COLOR.rgb * tint * 1.25;
	c = mix(c, vec3(0.9, 0.93, 0.97), snow * 0.7 * smoothstep(0.2, 0.8, tip));
	ALBEDO = c;
	ALPHA = clamp(t.a * (1.0 + lod * 0.5), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = mix(0.3, 0.1, clamp(lod / 3.5, 0.0, 1.0));
	ROUGHNESS = 0.82;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.1, 0.14, 0.05);
}
