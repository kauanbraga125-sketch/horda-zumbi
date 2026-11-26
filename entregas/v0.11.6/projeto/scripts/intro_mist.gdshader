shader_type canvas_item;
render_mode unshaded;

uniform sampler2D noise_map : repeat_enable, filter_linear;
uniform float age = 0.0;
uniform float wind = 0.2;

varying vec4 fog_tint;
varying float screen_x;

void vertex() {
	fog_tint = COLOR;
	screen_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	vec2 p = UV * vec2(1.83, 0.92) + vec2(screen_x * 0.0009 + age * wind, age * 0.08);
	float broad = texture(noise_map, p).r;
	float detail = texture(noise_map, p * 2.14 + vec2(0.23 - age * 0.12, broad * 0.21 - age * 0.13)).r;
	float density = smoothstep(0.24, 0.75, broad * 0.67 + detail * 0.33);
	float ridge = 0.68 + (broad - 0.5) * 0.50 + (detail - 0.5) * 0.14;
	float band = 1.0 - smoothstep(0.06, 0.34, abs(UV.y - ridge));
	float sides = smoothstep(0.0, 0.22, UV.x) * (1.0 - smoothstep(0.72, 1.0, UV.x));
	float edges = smoothstep(0.0, 0.14, UV.y) * (1.0 - smoothstep(0.81, 1.0, UV.y));
	float opacity = band * sides * edges * (0.34 + density * 0.66) * fog_tint.a;
	vec3 shade = fog_tint.rgb * mix(0.54, 1.03, smoothstep(0.19, 0.82, detail));
	COLOR = vec4(shade, opacity);
}
