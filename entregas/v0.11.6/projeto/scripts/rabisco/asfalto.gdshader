shader_type canvas_item;
render_mode unshaded;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(123.37, 57.31))) * 24557.52);
}

void fragment() {
	float span = UV.y;
	float a = COLOR.a;
	float coarse = hash(floor(UV * vec2(8.0, 4.0)));
	float grain = hash(floor(UV * vec2(39.0, 17.0)));
	vec3 stone = mix(vec3(0.086, 0.073, 0.12), vec3(0.29, 0.28, 0.32), 0.75 * grain + 0.15 * coarse);
	stone *= 1.11 - 0.32 * span;
	float dashes = smoothstep(0.11, 0.16, fract(UV.x)) * (1.0 - smoothstep(0.62, 0.67, fract(UV.x)));
	float stripe = (1.0 - smoothstep(0.037, 0.094, abs(span - 0.48))) * dashes;
	stone = mix(stone, vec3(0.94, 0.88, 0.69) * (0.78 + grain * 0.22), stripe);
	float painted = 1.0 - smoothstep(0.045, 0.145, span);
	float lower = smoothstep(0.81, 0.98, span);
	stone = mix(stone, vec3(0.22, 0.92, 0.84) * (0.76 + coarse * 0.24), painted);
	stone = mix(stone, vec3(0.04, 0.48, 0.48), lower * 0.69);
	COLOR = vec4(stone, a);
}
