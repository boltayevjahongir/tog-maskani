shader_type spatial;
// Tog' yeri: maysa / o'rmon tuprog'i / qoya (qiyalik bo'yicha), so'qmoq, tosh maydon, xazon, mox, nam, qor.
// COLOR: r - so'qmoq, g - tosh maydon, b - irmoq o'zani, a - xazon miqdori.
uniform sampler2D grass_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pave_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_map : filter_linear, repeat_disable;   // R xazon, G mox (tozalanadi)
uniform vec4 dirt_rect = vec4(0.0, 0.0, 1.0, 1.0);          // x0, z0, eni, bo'yi (m)
uniform float leaves = 1.0;      // xazon (tozalanganda kamayadi)
uniform float wet = 0.0;         // yomg'irdan keyingi namlik
uniform float snow = 0.0;        // qor qoplami
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	float n1 = texture(noise_tex, p * 0.011).r;
	float n2 = texture(noise_tex, p * 0.09 + vec2(0.37, 0.11)).r;
	float n3 = texture(noise_tex, p * 0.41 + vec2(0.13, 0.71)).r;
	vec3 g = texture(grass_tex, p * 0.21).rgb;
	g = mix(g, texture(grass_tex, p * 0.047).rgb, 0.4);
	g *= mix(vec3(0.36, 0.45, 0.24), vec3(0.56, 0.54, 0.3), n1);      // kuzgi sarg'ish maysa
	vec3 d = texture(dirt_tex, p * 0.19).rgb * vec3(0.74, 0.62, 0.5);
	vec3 nrm = normalize(wn);
	vec3 bw = pow(abs(nrm), vec3(5.0));
	bw /= (bw.x + bw.y + bw.z);
	vec3 rk = texture(rock_tex, wp.zy * 0.11).rgb * bw.x + texture(rock_tex, wp.xz * 0.11).rgb * bw.y + texture(rock_tex, wp.xy * 0.11).rgb * bw.z;
	rk = mix(vec3(dot(rk, vec3(0.33))), rk, 0.5) * vec3(0.6, 0.56, 0.52) * mix(0.6, 1.1, n2) * mix(0.8, 1.05, n3);
	float slope = 1.0 - nrm.y;
	float rock_k = smoothstep(0.2, 0.36, slope + (n2 - 0.5) * 0.14);
	float forest = smoothstep(0.3, 0.7, UV.x + (n2 - 0.5) * 0.35);
	vec3 c = mix(g, d, forest * 0.75);
	c = mix(c, rk, rock_k);
	float rough = mix(0.95, 0.82, rock_k);
	// so'qmoq: shag'al va tuproq
	float pk = smoothstep(0.3, 0.7, COLOR.r + (n2 - 0.5) * 0.45);
	vec3 pc = texture(path_tex, p * 0.3).rgb * vec3(0.86, 0.8, 0.72);
	pc = mix(pc, d * 1.25, smoothstep(0.5, 0.8, n2) * 0.3) * mix(0.9, 1.04, n3);
	c = mix(c, pc, pk);
	// tosh maydon va ustidagi mox
	float pv = smoothstep(0.35, 0.6, COLOR.g + (n2 - 0.5) * 0.25);
	vec3 pvc = texture(pave_tex, p * 0.27).rgb * mix(0.8, 1.05, n1);
	vec2 duv = (p - dirt_rect.xy) / dirt_rect.zw;
	vec3 dm = vec3(0.0);
	if (duv.x > 0.0 && duv.x < 1.0 && duv.y > 0.0 && duv.y < 1.0) {
		dm = texture(dirt_map, duv).rgb;
	}
	float mk = smoothstep(0.1, 0.46, dm.g + (n3 - 0.5) * 0.22);
	vec3 mossc = mix(pvc * vec3(0.4, 0.52, 0.2), texture(grass_tex, p * 0.9).rgb * vec3(0.3, 0.4, 0.15), 0.4) * mix(0.62, 1.0, n3);
	float joint = smoothstep(0.42, 0.2, dot(texture(pave_tex, p * 0.27).rgb, vec3(0.33)));
	pvc = mix(pvc * mix(1.12, 0.78, smoothstep(0.0, 0.25, dm.g)), mossc, clamp(mk * 0.93 + joint * smoothstep(0.03, 0.3, dm.g) * 0.6, 0.0, 0.96));
	c = mix(c, pvc, pv);
	rough = mix(rough, 0.8, pv);
	// xazon
	float lk = smoothstep(0.56, 0.8, COLOR.a * 0.9 + (n2 - 0.5) * 0.7 + (n3 - 0.5) * 0.25) * leaves * (1.0 - rock_k) * (1.0 - pk * 0.75) * (1.0 - pv);
	vec3 lf = texture(leaf_tex, p * 0.38).rgb;
	lf = mix(vec3(dot(lf, vec3(0.3, 0.5, 0.2))), lf, 0.62) * vec3(0.78, 0.66, 0.56) * mix(0.7, 1.0, n1);
	c = mix(c, lf, lk * 0.9);
	// tozalanadigan xazon qatlami (so'qmoq va hovli ustida)
	float dl = dm.r * 2.0;
	float lk2 = smoothstep(0.16, 0.5, dl + (n3 - 0.5) * 0.3 + (n2 - 0.5) * 0.16);
	vec3 lf2 = texture(leaf_tex, p * 0.47 + vec2(0.31, 0.57)).rgb * vec3(0.9, 0.74, 0.58) * mix(0.72, 1.08, n3) * mix(1.0, 1.22, smoothstep(1.0, 1.9, dl));
	c = mix(c, lf2, lk2 * 0.96);
	rough = mix(rough, 0.9, lk2);
	// irmoq bo'yi: nam tosh va loy
	float wk = COLOR.b;
	c = mix(c, rk * 0.55, smoothstep(0.35, 0.9, wk));
	rough = mix(rough, 0.35, smoothstep(0.3, 0.9, wk));
	// yomg'ir namligi
	c *= mix(1.0, 0.72, wet);
	rough = mix(rough, 0.42, wet * (0.4 + 0.6 * pv));
	// qor: tekis joylarda ko'proq
	float sk = smoothstep(0.35, 0.75, snow * 1.5 * nrm.y * nrm.y + (n2 - 0.5) * 0.35 - 0.2) * step(0.01, snow);
	c = mix(c, vec3(0.93, 0.95, 0.98), sk);
	rough = mix(rough, 0.65, sk);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
