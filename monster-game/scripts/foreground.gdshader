shader_type canvas_item;
render_mode unshaded;

uniform float scrap_clock = 0.0;
uniform float bone_clock = 0.0;

// The reserved G/B modulation pairs identify the two Scrap Jackpot passes.
// R carries the strength and A carries the ordinary sprite opacity.
varying vec4 vertex_tint;
varying vec2 surface_point;
varying flat vec4 outlined_frame;
void vertex() {
	vertex_tint = COLOR;
	surface_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	outlined_frame = CUSTOM0;
}

vec3 bronze(float value) {
	vec3 dark = vec3(0.22, 0.085, 0.070);
	vec3 amber = vec3(0.96, 0.53, 0.15);
	vec3 pale = vec3(1.0, 0.91, 0.50);
	return mix(mix(dark, amber, smoothstep(0.08, 0.56, value)), pale, smoothstep(0.54, 0.97, value));
}

bool inside_frame(vec2 uv, vec4 bounds) {
	return all(greaterThanEqual(uv, bounds.xy)) && all(lessThanEqual(uv, bounds.zw));
}

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec2 px = texel * 2.0;
	bool outlined = outlined_frame.z > outlined_frame.x && outlined_frame.w > outlined_frame.y;
	vec4 base;
	float edge;
	float inner;
	if (outlined) {
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		vec2 frame_uv_size = outlined_frame.zw - outlined_frame.xy;
		vec2 half_texel = min(texel, frame_uv_size) * 0.5;
		vec2 first = outlined_frame.xy + half_texel;
		vec2 last = outlined_frame.zw - half_texel;
		base = inside_frame(UV, outlined_frame) ? texture(TEXTURE, clamp(UV, first, last)) : vec4(0.0);
		edge = 0.0;
		if (base.a < 0.995) {
			vec2 uv_per_pixel = sqrt(dx * dx + dy * dy);
			vec2 frame_size = frame_uv_size / max(uv_per_pixel, vec2(0.000001));
			float radius = min(4.4 / (720.0 * SCREEN_PIXEL_SIZE.y), min(frame_size.x, frame_size.y) * 0.052);
			vec2 x = dx * radius;
			vec2 y = dy * radius;
			vec2 diag_a = (x + y) * 0.707107;
			vec2 diag_b = (x - y) * 0.707107;
			vec2 offsets[8] = { x, -x, y, -y, diag_a, -diag_a, diag_b, -diag_b };
			for (int tap = 0; tap < 8; tap++) {
				vec2 sample_uv = UV + offsets[tap];
				if (inside_frame(sample_uv, outlined_frame)) {
					edge = max(edge, texture(TEXTURE, clamp(sample_uv, first, last)).a);
				}
			}
			edge = smoothstep(0.23, 0.77, edge);
		}
		inner = min(texture(TEXTURE, clamp(UV + px, first, last)).a,
			texture(TEXTURE, clamp(UV - px, first, last)).a);
	} else {
		base = texture(TEXTURE, UV);
		edge = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		inner = min(texture(TEXTURE, UV + px).a, texture(TEXTURE, UV - px).a);
	}
	vec3 ink = vec3(0.075, 0.041, 0.105);
	vec3 modulate_rgb = vertex_tint.rgb;
	bool actor = distance(vertex_tint.gb, vec2(192.0, 233.0) / 255.0) < 0.007;
	bool vehicle = distance(vertex_tint.gb, vec2(162.0, 224.0) / 255.0) < 0.007;
	// The Bone Spring puppet reserves separate near and far limb tints.
	bool bone_near = distance(vertex_tint.gb, vec2(23.0, 251.0) / 255.0) < 0.0035;
	bool bone_far = distance(vertex_tint.gb, vec2(38.0, 251.0) / 255.0) < 0.0035;
	if (actor || vehicle) {
		float light = dot(base.rgb, vec3(0.26, 0.58, 0.16));
		float green = smoothstep(0.03, 0.18, base.g - base.b)
			* smoothstep(-0.035, 0.065, base.g - base.r);
		float weight = vertex_tint.r * (actor ? 0.95 * green : 1.0);
		base.rgb = mix(base.rgb, bronze(light), weight);
		if (actor) {
			float stripe = fract((surface_point.x - 0.57 * surface_point.y) * 0.009 - scrap_clock * 0.83);
			float glint = 1.0 - smoothstep(0.012, 0.057, abs(stripe - 0.5));
			float eye = smoothstep(0.10, 0.34, base.r - base.g)
				* smoothstep(0.64, 0.91, base.r) * (1.0 - smoothstep(0.19, 0.44, base.b));
			float blink = smoothstep(0.65, 0.99, sin(scrap_clock * 6.2 + surface_point.x * 0.021));
			base.rgb = mix(base.rgb, vec3(1.0, 0.96, 0.68),
				vertex_tint.r * (glint * green * 0.54 + eye * blink * 0.57));
		}
		ink = mix(ink, vec3(0.91, 0.50, 0.12), vertex_tint.r * (0.62 + 0.25 * green));
		modulate_rgb = vec3(1.0);
	} else if (bone_near || bone_far) {
		float warm = vertex_tint.r;
		float value = dot(base.rgb, vec3(0.26, 0.58, 0.16));
		float metal = smoothstep(0.045, 0.18, base.r - base.g)
			* smoothstep(0.12, 0.36, base.r - base.b) * smoothstep(0.27, 0.55, value);
		float eye = smoothstep(0.13, 0.43, base.b - base.g)
			* smoothstep(0.38, 0.80, base.b) * smoothstep(-0.1, 0.22, base.r - base.g);
		float shutter = 0.70 + 0.30 * sin(bone_clock * 9.0 + surface_point.x * 0.019);
		float sheen = 1.0 - smoothstep(0.025, 0.13,
			abs(fract((surface_point.x - surface_point.y * 0.83) * 0.009 - bone_clock * 0.62) - 0.5));
		float rim = (1.0 - inner) * smoothstep(0.07, 0.47, value);
		vec3 cool = base.rgb * vec3(0.95, 0.88, 1.055);
		cool += vec3(0.18, 0.09, 0.38) * rim;
		cool += vec3(0.15, 0.035, 0.28) * eye * shutter;
		vec3 warmed = cool * vec3(1.08, 1.01, 0.94) + vec3(0.15, 0.07, 0.018) * value;
		base.rgb = mix(cool, warmed, warm);
		base.rgb += vec3(0.32, 0.19, 0.07) * metal * (0.38 + warm * 0.62) * sheen;
		if (bone_far) { base.rgb *= vec3(0.63, 0.59, 0.76); }
		ink = mix(ink, vec3(0.42, 0.16, 0.63), bone_far ? 0.19 : 0.42);
		modulate_rgb = vec3(1.0);
	}
	vec3 fill = (base.rgb + (1.0 - inner) * 0.07) * modulate_rgb;
	if (outlined) {
		float stroke_alpha = edge * (1.0 - base.a);
		float opacity = base.a + stroke_alpha;
		vec3 black = vec3(9.0, 6.0, 11.0) / 255.0;
		COLOR = vec4((fill * base.a + black * stroke_alpha) / max(opacity, 0.0001), opacity * vertex_tint.a);
	} else {
		COLOR = vec4(mix(ink * modulate_rgb, fill, base.a), max(base.a, edge) * vertex_tint.a);
	}
}
