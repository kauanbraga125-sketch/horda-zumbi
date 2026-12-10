shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform bool rewards = false;
uniform float treasure_light = 0.0;
uniform float chest_recoil = 0.0;
uniform vec2 artwork_size = vec2(1774.0, 887.0);
uniform vec3 candles[7];
uniform int candle_count = 3;
uniform vec2 pumpkins[2];
uniform vec2 lanterns[2];
uniform vec4 cloth_roof;
uniform vec4 cloth_counter;
uniform vec4 curtain_left;
uniform vec4 curtain_right;
uniform vec2 mist_edges;

float area(vec2 point, vec4 bounds, float feather) {
	vec2 start = smoothstep(bounds.xy, bounds.xy + vec2(feather), point);
	vec2 end = 1.0 - smoothstep(bounds.zw - vec2(feather), bounds.zw, point);
	return start.x * start.y * end.x * end.y;
}

float halo(vec2 point, vec2 center, vec2 radius) {
	vec2 distance = (point - center) / radius;
	float weight = max(0.0, 1.0 - dot(distance, distance));
	return weight * weight;
}

float flutter(float phase) {
	return sin(clock * 6.8 + phase) * 0.57
		+ sin(clock * 11.7 - phase) * 0.28 + sin(clock * 18.2 + phase * 2.0) * 0.15;
}

vec2 swinging_sign(vec2 point) {
	vec2 pivot = vec2(212.0, 6.0);
	vec2 offset = point - pivot;
	float sway = 0.052 * sin(clock * 1.53) + 0.010 * sin(clock * 2.41 + 0.7);
	float s = sin(sway);
	float c = cos(sway);
	vec2 tilted = vec2(offset.x * c + offset.y * s, offset.y * c - offset.x * s);
	float influence = area(point, vec4(21.0, -28.0, 401.0, 189.0), 24.0)
		* smoothstep(2.0, 46.0, point.y);
	return (tilted - offset) * influence;
}

vec2 flame_motion(vec2 point, vec3 wick, float phase) {
	float height = wick.y - point.y;
	float tip = smoothstep(0.0, max(1.0, wick.z * 0.65), height);
	float envelope = 1.0 - smoothstep(wick.z * 0.8, wick.z * 1.65, height);
	float edge = 1.0 - smoothstep(8.0, 21.0, abs(point.x - wick.x));
	float lean = sin(clock * 7.1 + phase) * 4.1 + sin(clock * 16.6 - phase) * 2.0;
	return vec2(lean, 6.5 * flutter(phase)) * tip * envelope * edge;
}

float hash_noise(vec2 cell) {
	vec3 q = fract(vec3(cell.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float mist_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = fract(point);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_noise(cell), hash_noise(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_noise(cell + vec2(0.0, 1.0)), hash_noise(cell + vec2(1.0)), f.x),
		f.y);
}

void fragment() {
	vec2 point = UV * artwork_size;
	vec2 sample_at = point;
	if (point.x < 401.0 && point.y < 189.0) {
		sample_at += swinging_sign(point);
	}
	float roof = area(point, cloth_roof, 25.0);
	float front = area(point, cloth_counter, 33.0)
		* smoothstep(cloth_counter.y, cloth_counter.y + 62.0, point.y);
	float curtains = max(area(point, curtain_left, 31.0), area(point, curtain_right, 31.0));
	float flex = front + curtains * 0.76 + roof * 0.47;
	if (rewards && flex > 0.0) {
		vec3 fabric = texture(TEXTURE, UV).rgb;
		flex *= smoothstep(0.02, 0.15, fabric.b - fabric.g);
	}
	float sweep = sin(point.x * 0.023 + point.y * 0.019 - clock * 3.1);
	float ripple = sin(point.y * 0.037 - point.x * 0.013 + clock * 2.45);
	sample_at += vec2(sweep * 11.0 + ripple * 3.0, ripple * 3.8) * flex;
	float cloth_light = (sweep * 0.10 + ripple * 0.055) * flex;
	if (rewards && abs(chest_recoil) > 0.01) {
		float chest = area(point, vec4(528.0, 311.0, 829.0, 557.0), 28.0);
		sample_at += vec2(chest_recoil, abs(chest_recoil) * 0.27) * chest;
	}
	for (int i = 0; i < candle_count; i++) {
		vec3 wick = candles[i];
		if (abs(point.x - wick.x) < 22.0 && point.y < wick.y && point.y > wick.y - wick.z * 1.65) {
			sample_at += flame_motion(point, wick, float(i) * 2.35);
		}
	}
	vec4 art = texture(TEXTURE, clamp(sample_at / artwork_size, vec2(0.0), vec2(1.0)));
	vec3 rgb = art.rgb * (1.0 + cloth_light);

	float light = 0.0;
	if (point.x < 411.0 && point.y < 186.0) {
		light += halo(sample_at, vec2(64.0, 134.0), vec2(37.0, 41.0)) * flutter(1.3) * 0.18;
		light += halo(sample_at, vec2(359.0, 134.0), vec2(38.0, 43.0)) * flutter(4.2) * 0.18;
	}
	float embers = 0.0;
	for (int i = 0; i < candle_count; i++) {
		float phase = float(i) * 2.35;
		vec2 flame = candles[i].xy - vec2(0.0, candles[i].z * 0.4);
		light += halo(point, flame, vec2(28.0, 49.0)) * flutter(phase) * 0.19;
		float age = fract(clock * 0.65 + float(i) * 0.37);
		vec2 ember = flame + vec2(sin(age * 7.0 + phase) * (2.0 + age * 14.0), -13.0 - age * 45.0);
		embers += halo(point, ember, vec2(2.6, 4.0)) * sin(age * 3.14159) * 0.7;
	}
	for (int i = 0; i < 2; i++) {
		float phase = float(i) * 2.0;
		float pulse = sin(clock * 2.75 + phase) * 0.66 + flutter(phase + 4.2) * 0.34;
		float warmth = halo(point, pumpkins[i], vec2(108.0, 88.0));
		light += warmth * pulse * 0.37;
		light += halo(point, lanterns[i], vec2(58.0, 74.0)) * flutter(1.8 + phase) * 0.21;
	}
	float warm_ink = smoothstep(0.04, 0.55, art.r - art.b);
	rgb *= 1.0 + light * (0.36 + 0.64 * warm_ink);
	rgb += vec3(0.22, 0.09, 0.018) * light * (0.18 + 0.60 * warm_ink);
	rgb += vec3(1.0, 0.61, 0.18) * embers;

	float side = max(1.0 - smoothstep(mist_edges.x - 55.0, mist_edges.x, point.x),
		smoothstep(mist_edges.y, mist_edges.y + 43.0, point.x));
	if (side > 0.003 && point.y > 320.0 && point.y < 712.0) {
		float high = 455.0 + 23.0 * sin(point.x * 0.010 - clock * 0.65);
		float low = 602.0 + 27.0 * sin(point.x * 0.013 + clock * 0.96);
		float far_bank = 1.0 - smoothstep(21.0, 116.0, abs(point.y - high));
		float near_bank = 1.0 - smoothstep(8.0, 79.0, abs(point.y - low));
		float far_pattern = mist_noise(vec2(point.x * 0.006 - clock * 0.24, (point.y - high) * 0.035));
		float near_pattern = mist_noise(vec2(point.x * 0.009 + clock * 0.60, (point.y - low) * 0.045));
		float far = smoothstep(0.27, 0.89, far_pattern) * far_bank;
		float near = smoothstep(0.29, 0.85, near_pattern) * near_bank;
		rgb = mix(rgb, vec3(0.15, 0.76, 0.82), far * side * 0.42);
		rgb = mix(rgb, vec3(0.29, 0.92, 0.86), near * side * 0.54);
	}
	if (rewards) {
		float spill = halo(point, vec2(685.0, 450.0), vec2(161.0, 124.0));
		rgb += vec3(0.032, 0.36, 0.60) * spill * treasure_light * (0.84 + 0.16 * sin(clock * 3.07));
		float crypt = area(point, vec4(966.0, 351.0, 1586.0, 525.0), 42.0);
		if (crypt > 0.0) {
			float drift = mist_noise(vec2(point.x * 0.011 - clock * 0.39, point.y * 0.039 + clock * 0.12));
			rgb = mix(rgb, vec3(0.21, 0.79, 0.81), smoothstep(0.39, 0.91, drift) * crypt * 0.28);
		}
	}
	COLOR = vec4(clamp(rgb, 0.0, 1.0), art.a);
}
