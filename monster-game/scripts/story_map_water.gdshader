shader_type canvas_item;
render_mode unshaded;

uniform sampler2D landscape : source_color, filter_linear, repeat_disable;
uniform sampler2D river_mask : filter_linear, repeat_disable;
uniform float age = 0.0;

float fog(vec2 uv, vec2 center, vec2 extent) {
	vec2 offset = (uv - center) / extent;
	float waves = 0.68 + 0.18 * sin(38.0 * uv.x - 0.70 * age + 19.0 * uv.y);
	return exp(-dot(offset, offset)) * waves;
}

void fragment() {
	vec2 uv = UV;
	float water = texture(river_mask, uv).r;
	float stream = uv.y * 155.0 + uv.x * 61.0 - age * 6.1;
	vec2 ripple = vec2(cos(stream) * 0.0018, sin(stream * 0.68 + uv.x * 19.0) * 0.0014);
	vec3 paint = texture(landscape, uv + ripple * water).rgb;
	float gleam = sin(stream) * 0.50 + sin(uv.y * 88.0 + uv.x * 122.0 - age * 3.7) * 0.50;
	paint += vec3(0.055, 0.13, 0.17) * (gleam + 0.18) * water;
	float drift = sin(age * 0.31) * 0.026;
	float mist = 0.08 * fog(uv, vec2(0.12 + drift, 0.76), vec2(0.17, 0.078));
	mist += 0.075 * fog(uv, vec2(0.91 - drift, 0.87), vec2(0.19, 0.095));
	mist += 0.058 * fog(uv, vec2(0.13 - drift, 0.24), vec2(0.15, 0.032));
	float giro = cos(age * 0.174);
	float faixa = 0.028 * sin(uv.x * 13.0 - age * 0.49);
	mist += 0.28 * fog(uv, vec2(0.81 + giro*0.21, 0.925 + faixa), vec2(0.42, 0.083));
	mist += 0.14 * fog(uv, vec2(0.10 - giro*0.12, 0.88 - faixa), vec2(0.24, 0.065));
	mist += 0.105 * fog(uv, vec2(0.57 + 0.19 * drift, 0.16 + faixa), vec2(0.48, 0.032));
	paint = mix(paint, vec3(0.57, 0.46, 0.86), mist);
	vec2 moon_uv = (uv - vec2(0.218, 0.073)) / vec2(0.046, 0.078);
	paint += vec3(0.075, 0.058, 0.142) * exp(-dot(moon_uv, moon_uv)) * (0.70 + 0.22 * sin(age * 1.4));
	COLOR = vec4(paint, 1.0);
}
