shader_type canvas_item;

uniform float scene_time = 0.0;
uniform float blackout = 0.0;
uniform float bell_age = -20.0;
uniform vec2 lantern_ages = vec2(-20.0);
uniform vec4 lantern_centers = vec4(1186.0, 384.0, 1849.0, 386.0);
uniform vec2 clock_center = vec2(1604.0, 181.0);
varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

vec3 lantern_light(vec3 source, vec2 delta, float age) {
	float glass_width = mix(16.0, 10.5, clamp((delta.y + 17.0) / 34.0, 0.0, 1.0));
	float panel = (1.0 - smoothstep(glass_width - 2.5, glass_width + 0.5, abs(delta.x))) *
		(1.0 - smoothstep(16.5, 19.5, abs(delta.y)));
	float spill = 1.0 - smoothstep(0.35, 1.0, length(delta / vec2(103.0, 100.0)));
	float reflection = 1.0 - smoothstep(0.2, 1.0, length((delta - vec2(0.0, 237.0)) / vec2(46.0, 68.0)));
	float amber = smoothstep(0.032, 0.46, source.r - source.b);
	float flicker = smoothstep(-0.66, -0.05, age) * (1.0 - smoothstep(0.0, 0.08, age)) *
		(0.53 + 0.47 * sin(age * 88.0));
	float gone = smoothstep(0.0, 0.18, age);
	vec3 rgb = source * (1.0 - (0.30 * flicker + 0.94 * gone) * panel);
	rgb *= 1.0 - gone * amber * max(0.47 * spill, 0.64 * reflection) * (1.0 - panel);
	return rgb;
}

void fragment() {
	vec2 uv = UV;
	float puddles = smoothstep(0.82, 0.94, uv.y);
	uv.x += puddles * 0.0011 * sin(uv.y * 540.0 + scene_time * 4.0) * sin(uv.x * 50.0 - scene_time);
	vec4 art = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	vec2 point = UV / TEXTURE_PIXEL_SIZE;
	vec3 lit = lantern_light(art.rgb, point - lantern_centers.xy, lantern_ages.x);
	lit = lantern_light(lit, point - lantern_centers.zw, lantern_ages.y);
	float warm = smoothstep(0.045, 0.29, lit.r - lit.b);
	float sequence = smoothstep(0.04, 0.65, UV.x);
	float off = smoothstep(sequence * 0.51, 0.46 + sequence * 0.51, blackout);
	vec3 moonlight = vec3(0.79, 0.88, 1.02);
	vec3 night = lit * moonlight * mix(0.77, 0.18, warm);
	vec3 city = mix(lit, night, off);
	float distance_from_clock = distance(point, clock_center);
	float dial = 1.0 - smoothstep(13.1, 15.2, distance_from_clock);
	float old_hands = 1.0 - smoothstep(10.1, 11.7, distance_from_clock);
	vec3 inner_face = texture(TEXTURE, (clock_center + vec2(6.0, 4.0)) * TEXTURE_PIXEL_SIZE).rgb;
	vec3 face = mix(lit, inner_face, old_hands);
	float strike = exp(-max(bell_age, 0.0) * 4.3) * step(0.0, bell_age);
	float cold = smoothstep(-0.05, 0.36, bell_age);
	float ticks = dot(face, vec3(0.28, 0.51, 0.21));
	vec3 moon_clock = vec3(0.53, 0.84, 0.96) * (0.18 + 0.98 * ticks + 0.34 * strike);
	city = mix(city, mix(face, moon_clock, cold), dial);
	vec2 aperture = (point - (clock_center + vec2(0.0, 89.0))) / vec2(14.0, 37.0);
	float window = (1.0 - smoothstep(0.38, 1.0, length(aperture))) * warm;
	city += lit * window * (0.55 * cold + strike * (0.85 + 0.29 * sin(bell_age * 25.0)));
	vec3 texture_detail = mix(art.rgb, inner_face, dial * old_hands);
	COLOR = vec4(city * texture_detail, art.a) * sprite_tint;
}
