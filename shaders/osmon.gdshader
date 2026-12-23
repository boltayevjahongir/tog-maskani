shader_type sky;
// Osmon: balandlik bo'yicha rang, quyosh/oy gardishi va shafaq, yulduzlar, suzuvchi bulutlar.
uniform vec3 top_color : source_color = vec3(0.2, 0.42, 0.8);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 ground_color : source_color = vec3(0.3, 0.33, 0.36);
uniform vec3 sun_dir = vec3(0.5, 0.5, 0.5);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.75);
uniform float sun_power = 1.0;
uniform vec3 moon_dir = vec3(-0.5, 0.5, -0.5);
uniform float moon_power = 0.0;
uniform float stars = 0.0;
uniform float cover = 0.45;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_dark : source_color = vec3(0.55, 0.6, 0.7);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D star_tex : filter_linear, repeat_enable;

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = d.y;
	vec3 col = mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.5));
	if (up < 0.0) {
		col = mix(horizon_color, ground_color, clamp(-up * 5.0, 0.0, 1.0));
	}
	// quyosh atrofidagi shafaq va gardish
	float sd = clamp(dot(d, normalize(sun_dir)), 0.0, 1.0);
	col += sun_color * sun_power * (pow(sd, 6.0) * 0.22 + pow(sd, 60.0) * 0.5) * smoothstep(-0.25, 0.1, up + 0.2);
	float disk = smoothstep(0.99955, 0.9998, sd);
	// yulduzlar
	if (stars > 0.001 && up > 0.0) {
		vec2 suv = vec2(atan(d.x, d.z) / 6.2831853 + 0.5, acos(up) / 3.14159265);
		float st = texture(star_tex, suv * vec2(4.0, 2.0)).r;
		col += vec3(0.85, 0.9, 1.0) * st * stars * smoothstep(0.0, 0.25, up) * 1.6;
	}
	// oy
	float md = clamp(dot(d, normalize(moon_dir)), 0.0, 1.0);
	col += vec3(0.75, 0.82, 1.0) * moon_power * (smoothstep(0.9993, 0.9996, md) * 1.6 + pow(md, 40.0) * 0.12);
	// bulutlar: tekislikka proyeksiya, ikki qatlam shovqin
	if (up > 0.015 && !AT_CUBEMAP_PASS) {
		vec2 uv = d.xz / (up + 0.14);
		vec2 w = TIME * vec2(0.0035, 0.0012);
		float n = texture(noise_tex, uv * 0.11 + w).r * 0.62 + texture(noise_tex, uv * 0.31 + w * 2.3 + vec2(0.4, 0.7)).r * 0.38;
		float a = smoothstep(1.0 - cover, 1.0 - cover + 0.28, n) * smoothstep(0.015, 0.22, up);
		vec2 off = normalize(sun_dir).xz * 0.035;
		float n2 = texture(noise_tex, (uv + off) * 0.11 + w).r * 0.62 + texture(noise_tex, (uv + off) * 0.31 + w * 2.3 + vec2(0.4, 0.7)).r * 0.38;
		float lit = clamp(0.5 + (n - n2) * 4.0, 0.0, 1.0);
		vec3 cc = mix(cloud_dark, cloud_lit, lit);
		cc += sun_color * sun_power * pow(sd, 8.0) * 0.5;
		col = mix(col, cc, a * 0.92);
		disk *= 1.0 - a;
	}
	col += sun_color * sun_power * disk * 6.0;
	COLOR = col;
}
