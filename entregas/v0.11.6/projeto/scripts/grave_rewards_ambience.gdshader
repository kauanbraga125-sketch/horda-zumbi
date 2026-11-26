shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float unlock_light = 0.0;

const vec2 SIZE = vec2(1855.0, 848.0);
const vec3 WICKS[8] = vec3[8](
	vec3(472.0, 535.0, 23.0), vec3(487.0, 546.0, 12.0), vec3(504.0, 488.0, 26.0),
	vec3(925.0, 514.0, 24.0), vec3(959.0, 485.0, 26.0), vec3(1363.0, 558.0, 18.0),
	vec3(1385.0, 541.0, 24.0), vec3(1409.0, 568.0, 12.0)
);

float halo(vec2 at, vec2 center, vec2 radius) {
	vec2 relative = (at - center) / radius;
	float intensity = max(0.0, 1.0 - dot(relative, relative));
	return intensity * intensity;
}

float flicker(float offset) {
	return sin(clock * 7.1 + offset) * 0.54 + sin(clock * 12.9 - offset) * 0.28
		+ sin(clock * 18.8 + offset) * 0.18;
}

float hash_noise(vec2 point) {
	vec3 n = fract(vec3(point.xyx) * 0.1031);
	n += dot(n, n.yzx + 33.33);
	return fract((n.x + n.y) * n.z);
}

float mist(vec2 point) {
	vec2 cell = floor(point);
	vec2 t = fract(point);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(hash_noise(cell), hash_noise(cell + vec2(1.0, 0.0)), t.x),
		mix(hash_noise(cell + vec2(0.0, 1.0)), hash_noise(cell + vec2(1.0)), t.x), t.y);
}

void fragment() {
	vec2 at = UV * SIZE;
	vec2 sample_at = at;
	float warmth = 0.0;
	float embers = 0.0;
	if (at.y > 375.0 && at.y < 665.0) {
		for (int i = 0; i < 8; i++) {
			vec3 wick = WICKS[i];
			if (abs(at.x - wick.x) > 106.0) {
				continue;
			}
			float phase = float(i) * 2.35;
			float height = wick.y - at.y;
			float flex = smoothstep(0.0, wick.z * 0.55, height)
				* (1.0 - smoothstep(wick.z * 0.86, wick.z * 1.62, height));
			flex *= 1.0 - smoothstep(4.0, 14.0, abs(at.x - wick.x));
			sample_at += vec2(4.3 * sin(clock * 7.3 + phase), 5.3 * flicker(phase)) * flex;
			warmth += halo(at, wick.xy + vec2(0.0, 22.0), vec2(106.0, 128.0)) * (0.12 + flicker(phase) * 0.28);
			float life = fract(clock * 0.59 + phase * 0.41);
			vec2 spark = wick.xy + vec2(sin(life * 5.8 + phase) * (5.0 + 15.0 * life),
				-18.0 - life * 59.0);
			embers += halo(at, spark, vec2(3.0, 4.5)) * sin(life * 3.14159);
		}
	}
	vec3 rgb = texture(TEXTURE, sample_at / SIZE).rgb;
	warmth += halo(at, vec2(287.0, 316.0), vec2(77.0, 110.0)) * flicker(0.8) * 0.24;
	warmth += halo(at, vec2(1562.0, 314.0), vec2(81.0, 109.0)) * flicker(4.2) * 0.24;
	rgb *= 1.0 + 0.68 * warmth;
	rgb += vec3(0.43, 0.18, 0.029) * warmth * 0.28;
	rgb += embers * vec3(1.0, 0.64, 0.23) * 0.78;

	if (at.y > 250.0 && at.y < 625.0) {
		float distance = 371.0 + sin(at.x * 0.011 - clock * 0.66) * 33.0;
		float bank = 1.0 - smoothstep(20.0, 122.0, abs(at.y - distance));
		float washed = smoothstep(0.21, 0.73, rgb.b - rgb.r);
		float pattern = mist(vec2(at.x * 0.005 - clock * 0.31, (at.y - distance) * 0.038));
		rgb = mix(rgb, vec3(0.10, 0.67, 0.74), pattern * bank * washed * 0.55);

		float ground = 557.0 + sin(at.x * 0.008 + clock * 0.76) * 31.0;
		float vapor = 1.0 - smoothstep(12.0, 68.0, abs(at.y - ground));
		float stream = mist(vec2(at.x * 0.011 - clock * 0.72, (at.y - ground) * 0.04));
		float limit = 1.0 - smoothstep(569.0, 605.0, at.y);
		rgb = mix(rgb, vec3(0.29, 0.85, 0.78), smoothstep(0.35, 1.0, stream) * vapor * limit * 0.32);
	}

	float signal = halo(at, vec2(700.0, 237.0), vec2(114.0, 128.0))
		+ halo(at, vec2(1139.0, 235.0), vec2(114.0, 128.0));
	rgb += vec3(0.18, 0.66, 0.44) * signal * unlock_light * 0.49;
	COLOR = vec4(clamp(rgb, 0.0, 1.0), 1.0);
}
