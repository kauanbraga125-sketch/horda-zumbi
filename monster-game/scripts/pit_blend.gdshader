shader_type canvas_item;
render_mode unshaded;

uniform sampler2D terrain_behind : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D fog_noise : repeat_enable, filter_linear;
uniform sampler2D rim_fog_sheet : hint_default_black, repeat_disable, filter_linear;
uniform float rear_floor;
uniform float clock = 0.0;
uniform float rim_fog_frame = 0.0;

varying vec2 surface;

void vertex() {
	surface = VERTEX;
}

float read_rim_fog(vec2 uv) {
	if (uv.x <= 0.0 || uv.x >= 1.0 || uv.y <= 0.0 || uv.y >= 1.0) { return 0.0; }
	// The last filled tile repeats frame zero, so interpolation also works at the wrap.
	float frame = floor(rim_fog_frame);
	vec2 tile = vec2(416.0, 128.0);
	vec2 local = vec2(2.5) + uv * (tile - 5.0);
	vec2 sheet_size = vec2(textureSize(rim_fog_sheet, 0));
	vec2 a = vec2(mod(frame, 8.0), floor(frame / 8.0));
	vec2 b = vec2(mod(frame + 1.0, 8.0), floor((frame + 1.0) / 8.0));
	float start = texture(rim_fog_sheet, (a * tile + local) / sheet_size).r;
	float next = texture(rim_fog_sheet, (b * tile + local) / sheet_size).r;
	return mix(start, next, fract(rim_fog_frame));
}

void fragment() {
	float depth = UV.y * 314.0;
	float width = abs(dFdx(surface.x) / max(abs(dFdx(UV.x)), 0.00001));
	float x = UV.x * width;
	float world_to_uv = abs(dFdy(SCREEN_UV.y) / max(abs(dFdy(surface.y)), 0.00001));
	float rear_depth = surface.y - max(surface.y - depth, rear_floor);
	float rear_line = SCREEN_UV.y - rear_depth * world_to_uv;

	// Extend the ground strip downwards with a monotone projection. Its upper join has unit slope.
	float projection = max(0.0, rear_depth + 28.0);
	float sample_y = min(rear_depth, -28.0) + 37.0 * projection / (37.0 + projection);
	float lean = sin(x * 0.031 + rear_depth * 0.036) * smoothstep(2.0, 80.0, rear_depth);
	vec2 ground_uv = vec2(SCREEN_UV.x + lean * SCREEN_PIXEL_SIZE.x * 3.1, rear_line + sample_y * world_to_uv);
	vec3 extended_ground = texture(terrain_behind, ground_uv).rgb;

	vec2 ambient_uv = vec2(SCREEN_UV.x, rear_line - 19.0 * world_to_uv);
	vec2 spacing = vec2(SCREEN_PIXEL_SIZE.x * 15.0, 0.0);
	vec3 ambient = texture(terrain_behind, ambient_uv).rgb * 0.50
		+ (texture(terrain_behind, ambient_uv - spacing).rgb + texture(terrain_behind, ambient_uv + spacing).rgb) * 0.25;
	float dust = texture(TEXTURE, vec2(clamp(UV.x, 0.0, 1.0), clamp(rear_depth / 314.0, 0.0, 1.0))).r;
	vec3 earth = mix(vec3(0.078, 0.086, 0.116), ambient * 0.70, 0.63) * (0.55 + dust * 0.98);
	float shade = mix(1.0, 0.63, smoothstep(-10.0, 78.0, rear_depth));
	float blend_earth = smoothstep(30.0, 111.0, rear_depth + sin(x * 0.027) * 7.0);
	vec3 bottom = mix(extended_ground * shade, earth, blend_earth);

	// Keep a subdued haze below the animated fog at the mouth of the pit.
	float long_current = texture(fog_noise, vec2(x * 0.0037 - clock * 0.048, rear_depth * 0.009 + clock * 0.023)).r;
	float short_current = texture(fog_noise, vec2(x * 0.008 + clock * 0.034, rear_depth * 0.016 - clock * 0.021 + 0.38)).r;
	float shapes = smoothstep(0.17, 0.83, long_current * 0.65 + short_current * 0.35);
	float mist_line = 48.0 + (short_current - 0.50) * 34.0 + sin(x * 0.021 - clock * 0.64) * 8.0;
	float bank_mist = exp(-abs(rear_depth - mist_line) * 0.021) * (0.53 + shapes * 0.50);
	float distant_mist = smoothstep(47.0, 127.0, rear_depth) * (0.20 + long_current * 0.20);
	float tendrils = (long_current - 0.50) * 18.0;
	float density = smoothstep(7.0 + tendrils, 33.0 + tendrils, rear_depth) * min(bank_mist + distant_mist, 0.94)
		* (1.0 - smoothstep(30.0, 134.0, rear_depth)) * 0.34;
	vec3 fog_color = mix(vec3(0.41, 0.48, 0.55), ambient * 0.95 + vec3(0.12, 0.13, 0.14), 0.50);
	vec3 interior = mix(bottom, fog_color, density);

	float broken = smoothstep(1.0, 32.0, depth);
	float near_edge = x + broken * (8.0 + sin(depth * 0.22) * 2.9 + sin(depth * 0.072) * 3.9);
	float far_edge = width - x + broken * (8.0 + sin(depth * 0.20 + 1.4) * 2.8 + sin(depth * 0.11) * 3.5);
	float edge = min(near_edge, far_edge);
	float cut = smoothstep(-0.65, 0.9, edge);
	float rim = (1.0 - smoothstep(0.0, 36.0, edge)) * broken;
	interior *= 1.0 - rim * 0.22;
	float contact_shadow = (1.0 - cut) * smoothstep(-9.0, 0.0, edge) * broken * 0.32;
	float surface_ripple = sin(x * 0.047) * 5.0 + sin(x * 0.13 + 0.7) * 2.9;
	float opening = smoothstep(-31.0 + surface_ripple, -3.0 + surface_ripple, depth);
	float opacity = mix(0.60, 0.97, smoothstep(-4.0, 49.0, rear_depth));
	vec3 floor_color = mix(vec3(0.050, 0.048, 0.069), interior, cut);
	float floor_alpha = max(contact_shadow, cut * opening * opacity);

	float drift = sin(x * 0.025 - clock * 0.84) * 3.9 + sin(x * 0.073 + clock * 0.54) * 2.0;
	vec2 fog_uv = vec2((x + 21.0) / (width + 42.0), (rear_depth + 46.0 + drift) / 85.0);
	float near_lip = smoothstep(-46.0, -33.0, rear_depth) * (1.0 - smoothstep(0.0, 41.0, rear_depth));
	float fade_to_banks = smoothstep(-20.0, 23.0, min(x, width - x));
	float fog_alpha = pow(read_rim_fog(fog_uv), 0.72) * near_lip * fade_to_banks * 0.85;
	vec3 rim_fog_color = mix(vec3(0.67, 0.72, 0.77), fog_color + vec3(0.17), 0.57);
	rim_fog_color += vec3(0.04) * (1.0 - smoothstep(-17.0, 3.0, rear_depth));
	float alpha = fog_alpha + floor_alpha * (1.0 - fog_alpha);
	vec3 premultiplied = mix(floor_color * floor_alpha, rim_fog_color, fog_alpha);
	COLOR = vec4(premultiplied / max(alpha, 0.0001), alpha);
}
