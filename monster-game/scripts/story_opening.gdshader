shader_type canvas_item;
render_mode unshaded;

uniform sampler2D illustration : source_color, filter_linear, repeat_disable;
uniform float age = 0.0;
uniform float view_aspect = 1.77778;
uniform float opacity = 0.0;
uniform vec3 panel_light = vec3(1.0, 0.34, 0.29);

float glow_at(vec2 point, vec2 center, vec2 spread) {
	vec2 offset = (point - center) / spread;
	return exp(-dot(offset, offset));
}

float toll(float at, float decay) {
	float since = age - at;
	return step(0.0, since) * exp(-max(since, 0.0) * decay);
}

void fragment() {
	const vec3 ink = vec3(0.0431, 0.0314, 0.0824);
	const float aspect = 1672.0 / 941.0;
	vec2 fit = vec2(max(1.0, view_aspect / aspect), max(1.0, aspect / view_aspect));
	vec2 point = (UV - vec2(0.5)) * fit + vec2(0.5);
	vec2 picture = clamp(point, vec2(0.0), vec2(1.0));
	float second = step(0.280, picture.x);
	float third = step(0.717, picture.x);
	vec3 shot = vec3(1.0 - second, second - third, third);
	float light = dot(panel_light, shot);
	float center_x = dot(vec3(0.140, 0.498, 0.858), shot);
	vec2 center = vec2(center_x, 0.49);
	vec2 sample_uv = mix(picture, center, 0.031 * light * smoothstep(0.0, 14.0, age));
	float bell = toll(3.83, 2.2);
	float bell_area = glow_at(picture, vec2(0.174, 0.254), vec2(0.027, 0.060));
	sample_uv.x += sin((age - 3.83) * 13.0) * bell * bell_area * 0.0082;
	vec3 art = texture(illustration, sample_uv).rgb;
	art = mix(vec3(dot(art, vec3(0.27, 0.55, 0.18))) * vec3(0.71, 0.72, 0.99), art, light);
	art *= light;
	float distant = toll(2.87, 2.8) + toll(11.03, 2.1);
	float window_light = glow_at(picture, vec2(0.892, 0.284), vec2(0.025, 0.058));
	art += vec3(0.48, 0.24, 0.08) * (bell * bell_area * 0.55 + distant * window_light * 0.68);
	art += vec3(0.16, 0.34, 0.30) * glow_at(picture, vec2(0.616, 0.297), vec2(0.041, 0.068))
		* shot.y * light * (0.13 + 0.11 * sin(age * 2.2));
	float current = picture.x * 12.0 - age * 0.60;
	float waves = 0.6 + 0.19 * sin(current) + 0.19 * sin(current * 1.91 + picture.y * 13.0);
	float crest = 0.80 + 0.025 * sin(current * 0.91);
	float height = (picture.y - crest) / 0.092;
	float mist = exp(-height * height) * waves;
	art = mix(art, vec3(0.49, 0.45, 0.73), mist * (0.07 + 0.19 * light));
	float seam = min(abs(point.x - 0.280), abs(point.x - 0.717));
	art = mix(ink, art, smoothstep(0.0016, 0.0033, seam));
	vec2 bounds = min(point, 1.0 - point);
	vec2 frame_edges = smoothstep(vec2(0.0), vec2(0.040), bounds);
	vec2 padding = smoothstep(vec2(1.004), vec2(1.12), fit);
	float inside = step(0.0, min(bounds.x, bounds.y));
	float frame = inside * mix(1.0, frame_edges.x, padding.x) * mix(1.0, frame_edges.y, padding.y);
	art = mix(ink, art, frame);
	float shade = max((1.0 - smoothstep(0.0, 0.19, UV.y)) * 0.62,
		smoothstep(0.69, 1.0, UV.y) * 0.92);
	COLOR = vec4(mix(ink, art, opacity * (1.0 - shade)), 1.0);
}
