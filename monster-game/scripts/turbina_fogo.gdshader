shader_type canvas_item;

uniform float phase = 0.0;
uniform float power = 0.7;
uniform float channel = 0.0;

void fragment() {
	float d = 1.0 - UV.x;
	float y = 2.0 * UV.y - 1.0;
	float t = phase;
	float surge = 1.0 + 0.13 * sin(17.0 * t + channel) + 0.07 * sin(27.0 * t + 2.0 * channel);
	float length = min(0.873, mix(0.22, 0.83, power) * surge);
	float s = d / length;
	float tail = clamp(1.0 - s, 0.0, 1.0);
	float motion = sin(17.0 * s - 22.0 * t + channel);
	float curl = sin(10.0 * s - 14.0 * t + 1.8 * channel);
	float bend = s * (0.22 * curl + 0.085 * motion) - 0.11 * s * s;
	float width = (0.67 + 0.12 * sin(19.0 * s - 21.0 * t + channel)
		+ 0.075 * sin(43.0 * s - 37.0 * t)) * pow(tail, 0.65);
	width *= smoothstep(-0.12, 0.19, s);
	float near = abs(y - bend);
	float outer = (1.0 - smoothstep(width - .026, width + .049, near))
		* (1.0 - smoothstep(.96, 1.018, s));
	float inner = 1.0 - smoothstep(width * .72, width * .92, near);
	float bright = (1.0 - smoothstep(width * .31, width * .63, abs(y - bend * .63 - .04 * motion)))
		* (1.0 - smoothstep(.47, .87, s + .08 * sin(39.0 * s - 29.0 * t)));
	float thread = 1.0 - smoothstep(.022, .085, abs(y - bend - sin(21.0 * s - 20.0 * t + channel) * .39 * s));
	thread *= smoothstep(.28, .55, s) * (1.0 - smoothstep(.93, 1.17, s));
	thread *= max(.0, sin(32.0 * s - 26.0 * t + 3.0 * channel));
	float lick = (1.0 - smoothstep(.037, .108, abs(y - bend
		+ sin(11.0 * s - 16.0 * t + channel) * .44 * s)))
		* smoothstep(.51, .67, s) * (1.0 - smoothstep(1.01, 1.12, s));
	lick *= max(0.0, sin(15.0 * s - 15.0 * t + channel));
	float halo = (1.0 - smoothstep(width * .70, width + .24, near)) * tail * .17;
	vec3 color = mix(vec3(.02, .35, .41), vec3(.035, .87, .74), inner * (.84 + .16 * motion));
	color = mix(color, vec3(.84, 1.0, .93), bright);
	color = mix(color, vec3(.13, .89, .72), thread * (1.0 - outer));
	COLOR = vec4(color, max(outer, max(max(thread * .87, lick * .83), halo)));
}
