shader_type canvas_item;
render_mode unshaded;

uniform sampler2D mist_noise : repeat_enable, filter_linear;
uniform float clock;
uniform float opacity;
uniform float flare;
uniform float spread;

void fragment() {
	vec2 p = UV;
	float swell = texture(mist_noise, vec2(p.x * 1.75 - clock * 0.19, p.y * 0.9 + clock * 0.07)).r;
	float flow = texture(mist_noise, vec2(p.x * 3.9 - clock * 0.28, p.y * 1.65 + swell * 0.31)).r;
	float floor_fog = smoothstep(0.12, 0.83, p.y) * (1.0 - smoothstep(0.94, 1.0, p.y));
	float ribbon_y = 0.59 + 0.12 * sin(p.x * 9.0 - clock * 1.25) + (swell - 0.5) * 0.18;
	float ribbon = exp(-pow((p.y - ribbon_y) * 10.0, 2.0)) * smoothstep(0.26, 0.84, flow);
	float high_fog = smoothstep(0.51, 0.89, swell) * exp(-pow((p.y - 0.37) * 3.35, 2.0));
	float mask = 1.0 - smoothstep(spread, spread + 0.23, p.x);
	vec3 color = mix(vec3(0.12, 0.09, 0.27), vec3(0.045, 0.58, 0.49), smoothstep(0.33, 0.81, flow));
	color = mix(color, vec3(0.19, 0.99, 0.72), ribbon * (0.43 + flare * 0.34));
	float density = floor_fog * (0.14 + flow * 0.32) + ribbon * (0.66 + flare * 0.30) + high_fog * 0.19;
	COLOR = vec4(color, density * mask * opacity);
}
