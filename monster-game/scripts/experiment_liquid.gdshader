shader_type canvas_item;
render_mode unshaded;

uniform float amount : hint_range(0.0,1.0) = 0.0;
uniform vec4 liquid : source_color = vec4(0.4, 1.0, 0.53, 1.0);
uniform float clock = 0.0;
uniform float energy : hint_range(0.0,1.0) = 0.0;

float rim_at(float x) {
	float wave = sin(x * 6.283 + clock * 3.8) + 0.39 * sin(x * 14.8 - clock * 4.5);
	return 1.0 - amount + wave * (0.010 + 0.020 * energy) * smoothstep(0.0, 0.18, amount);
}

void fragment() {
	vec2 pos = UV;
	float shoulder = smoothstep(0.0, 0.24, pos.y);
	float bottom = smoothstep(0.0, 0.112, 1.0 - pos.y);
	float width = mix(0.27, 0.49, shoulder) * mix(0.78, 1.0, bottom);
	float boundary = (1.0 - smoothstep(width - 0.018, width + 0.002, abs(pos.x - 0.5)))
		* smoothstep(0.0, 0.016, pos.y) * smoothstep(0.0, 0.02, 1.0 - pos.y);
	float surface = rim_at(pos.x);
	float wet = smoothstep(surface - 0.009, surface + 0.010, pos.y) * step(0.002, amount);
	float depth = clamp((pos.y - surface) / max(amount, 0.02), 0.0, 1.0);
	vec3 colour = mix(liquid.rgb * 1.05, liquid.rgb * 0.26, depth * 0.87);
	float meniscus = 1.0 - smoothstep(0.002, 0.025, abs(pos.y - surface));
	float swirl = pow(0.5 + 0.5 * sin(pos.y * 29.0 + sin(pos.x * 7.8 + clock * 1.5) * 2.8 - clock * 1.35), 10.0);
	float reflections = pow(max(0.0, 1.0 - abs(pos.x - 0.18) * 23.0), 1.9) * 0.22;
	reflections += pow(max(0.0, 1.0 - abs(pos.x - 0.82) * 37.0), 1.5) * 0.13;
	float bubbles = 0.0;
	for (int i = 0; i < 16; i++) {
		float n = float(i);
		float phase = fract(clock * (0.19 + mod(n, 5.0) * 0.034) + n * 0.173);
		float x = 0.13 + fract(sin(n * 15.83) * 1453.71) * 0.74 + 0.024 * sin(phase * 7.3 + n);
		float y = 1.0 - phase * amount;
		float radius = 0.012 + mod(n, 4.0) * 0.004;
		float d = length((pos - vec2(x, y)) * vec2(0.67, 1));
		bubbles += (1.0 - smoothstep(0.001, 0.005, abs(d - radius))) * sin(phase * 3.141592);
	}
	colour += meniscus * mix(liquid.rgb, vec3(1.0), 0.72) * 0.68;
	colour += liquid.rgb * (0.14 * swirl + 0.20 * energy);
	colour += mix(liquid.rgb, vec3(1.0), 0.68) * (bubbles * 0.43 + reflections);
	COLOR = vec4(colour, COLOR.a * wet * boundary * 0.88);
}
