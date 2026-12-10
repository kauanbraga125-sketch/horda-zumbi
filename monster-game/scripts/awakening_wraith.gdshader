shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform float force;
uniform float flame;
uniform vec2 cell_limits = vec2(0.0, 1.0);
uniform vec2 head;
uniform vec2 claw;
uniform vec2 jaw;
uniform vec4 gesture;
uniform vec2 claw_move;
varying vec4 tint;
varying vec2 animated_uv;
varying float breath;

vec2 turn_about(vec2 point, vec2 hinge, float angle) {
	vec2 arm = point - hinge;
	float c = cos(angle);
	float s = sin(angle);
	return vec2(arm.x * c - arm.y * s, arm.x * s + arm.y * c) - arm;
}

void vertex() {
	tint = COLOR;
	vec2 p = UV;
	float drift = sin(p.y * 22.0 - clock * 5.9) * 0.0025 + sin(p.y * 59.0 - clock * 3.1) * 0.0008;
	animated_uv = vec2(clamp(p.x + drift, cell_limits.x, cell_limits.y), p.y);
	breath = 0.94 + 0.055 * sin(clock * 3.1 - p.y * 9.0 + p.x * 19.0);
	if (flame < 0.5) {
		vec2 local = VERTEX + vec2(0.49, 0.88);
		float face = 1.0 - smoothstep(0.11, 0.34, distance(local, head));
		float fingers = 1.0 - smoothstep(0.095, 0.33, distance(local, claw));
		fingers *= smoothstep(claw.y - 0.22, claw.y - 0.075, local.y);
		float mandible = 1.0 - smoothstep(0.033, 0.17, distance(local, jaw));
		vec2 hand_bend = turn_about(local, claw - vec2(0.21, -0.09), gesture.y);
		VERTEX += turn_about(local, head - vec2(0.12, -0.12), gesture.x) * face;
		VERTEX += (claw_move + hand_bend) * fingers;
		VERTEX += vec2(gesture.z * 0.25, gesture.z) * mandible;
		float tail = smoothstep(0.56, 0.98, local.y);
		VERTEX.x += gesture.w * tail * sin(local.y * 6.8 - clock * 3.2);
	}
}

void fragment() {
	vec2 p = animated_uv;
	vec4 art = texture(TEXTURE, p);
	float middle = smoothstep(0.12, 0.55, art.g);
	float bright = smoothstep(0.34, 0.84, art.g);
	vec3 jade = mix(vec3(0.035, 0.075, 0.15), vec3(0.055, 0.67, 0.49), middle);
	jade = mix(jade, vec3(0.48, 1.0, 0.79), bright);
	float violet_level = smoothstep(0.11, 0.63, max(art.r, art.b));
	vec3 violet = mix(vec3(0.08, 0.045, 0.17), vec3(0.44, 0.29, 0.79), violet_level);
	float hue = smoothstep(-0.10, 0.095, art.g - art.r);
	vec3 sheen = mix(violet, jade, mix(hue, 0.92, flame * 0.79));
	float amber = smoothstep(0.04, 0.23, art.r - art.b) * smoothstep(0.40, 0.78, art.r) * (1.0 - flame);
	sheen = mix(sheen, vec3(1.0, 0.83, 0.35), amber);
	vec2 rim_uv = p + TEXTURE_PIXEL_SIZE * vec2(2.0, -2.0);
	float nearby = texture(TEXTURE, vec2(clamp(rim_uv.x, cell_limits.x, cell_limits.y), rim_uv.y)).a;
	float rim = smoothstep(0.10, 0.43, art.a - nearby) * smoothstep(0.21, 0.65, art.a);
	sheen = mix(sheen, vec3(0.54, 1.0, 0.81), rim * (0.57 + flame * 0.25));
	sheen += vec3(0.055, 0.21, 0.135) * force * bright * (0.7 + flame * 0.3);
	float tail = mix(1.0 - smoothstep(0.79, 1.0, p.y), 1.0, flame);
	float coverage = min(art.a * (1.0 + 0.32 * smoothstep(0.25, 0.70, art.a)), 1.0);
	COLOR = vec4(sheen * tint.rgb, coverage * tint.a * breath * tail);
}
