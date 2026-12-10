shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;

float halo(vec2 point, vec2 center, vec2 scale) {
	vec2 offset = (point - center) / scale;
	float v = max(0.0, 1.0 - dot(offset, offset));
	return v * v;
}

void fragment() {
	vec2 point = UV * vec2(1870.0, 841.0);
	vec2 sample_at = point;
	float flicker = 0.59 * sin(clock * 8.3) + 0.28 * sin(clock * 12.1) + 0.13 * sin(clock * 19.4);
	float wick = halo(point, vec2(1823.0, 417.0), vec2(14.0, 23.0));
	sample_at += wick * vec2(3.4 * sin(clock * 7.1), 4.6 * flicker);
	vec3 art = texture(TEXTURE, sample_at / vec2(1870.0, 841.0)).rgb;
	float amber = halo(point, vec2(1190.0, 68.0), vec2(145.0, 192.0)) * (0.22 + 0.19 * flicker);
	amber += halo(point, vec2(1823.0, 423.0), vec2(75.0, 106.0)) * (0.19 + flicker * 0.19);
	art += vec3(0.24, 0.118, 0.021) * amber;
	float embers = 0.0;
	for (int i = 0; i < 3; i++) {
		float t = fract(clock * 0.62 + float(i) * 0.37);
		vec2 spark = vec2(1823.0 + sin(t * 8.0 + float(i)) * (3.0 + 14.0 * t), 405.0 - 60.0 * t);
		embers += halo(point, spark, vec2(2.7, 5.3)) * sin(t * 3.14159);
	}
	art += vec3(0.92, 0.54, 0.21) * embers * 0.62;
	for (int i = 0; i < 3; i++) {
		float band = float(i);
		vec2 bottle = i == 2 ? vec2(1010.0, 439.0) : vec2(47.0, 369.0 + 194.0 * band);
		float tint = halo(point, bottle, vec2(51.0, 65.0)) * (0.27 + 0.15 * sin(clock * 2.5 + band * 1.4));
		art += vec3(0.042, 0.31, 0.18) * tint;
		for (int j = 0; j < 4; j++) {
			float t = fract(clock * 0.43 + float(j) * 0.28 + band * 0.31);
			vec2 bubble = bottle + vec2(sin(t * 8.0 + float(j) * 1.97) * 19.0, 19.0 - 60.0 * t);
			art += vec3(0.28, 0.73, 0.46) * halo(point, bubble, vec2(4.0 - float(j) * 0.59))
				* sin(3.14159 * t) * 0.58;
		}
	}
	COLOR = vec4(clamp(art, 0.0, 1.0), 1.0);
}
