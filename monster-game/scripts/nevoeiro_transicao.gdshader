shader_type canvas_item;
render_mode unshaded;

uniform sampler2D smoke : repeat_enable, filter_linear;
uniform float phase = 0.0;
uniform vec2 source = vec2(0.34, 0.64);

void fragment() {
	vec2 uv = UV;
	vec2 delta = (uv - source) * vec2(1.0, 0.74);
	vec2 flow = normalize(delta + vec2(0.001)) * (phase * 0.19);
	float coarse = texture(smoke, uv * vec2(2.9, 2.3) - flow).r;
	float fine = texture(smoke, uv * vec2(5.2, 5.7) - flow * 1.8 + vec2(0.18, 0.24)).r;
	float clouds = 0.67 * coarse + 0.33 * fine;
	float wave = clamp(length(delta) * 0.94 + (clouds - 0.5) * 0.35, 0.0, 1.0);
	float in_time = 0.025 + 0.26 * wave;
	float out_time = 0.66 + 0.14 * (1.0 - wave) + 0.065 * (fine - 0.5);
	float bank = smoothstep(in_time, in_time + 0.16, phase);
	bank *= (1.0 - smoothstep(out_time, out_time + 0.20, phase))
		* (1.0 - smoothstep(0.93, 1.0, phase));
	float covered = smoothstep(0.27, 0.40, phase)
		* (1.0 - smoothstep(0.67, 0.80, phase));
	float shade = 0.56 + 0.37 * smoothstep(0.16, 0.89, clouds);
	COLOR = vec4(vec3(shade) * vec3(1.014, 1.0, 0.986), max(bank * 0.94, covered));
}
