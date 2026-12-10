shader_type canvas_item;

uniform sampler2D masks : repeat_disable, filter_linear;
uniform bool wing = false;

varying vec4 modulation;

void vertex() {
	modulation = COLOR;
}

void fragment() {
	vec3 mask = texture(masks, UV).rgb;
	vec4 paint = texture(TEXTURE, UV);
	if (wing) {
		COLOR = vec4(paint.rgb, paint.a * mask.g) * modulation;
	} else {
		vec2 p = UV * vec2(1536.0, 1024.0);
		vec2 plumage = vec2(317.0 + (p.x - 682.0) * .49, 603.0 + (p.y - 405.0) * .27);
		vec4 fur = texture(TEXTURE, plumage / vec2(1536.0, 1024.0));
		float body = mask.b * (1.0 - mask.r);
		vec3 blue = mix(vec3(.10, .111, .225), fur.rgb * vec3(.66, .68, .79), fur.a * .83);
		float lower_edge = 1.0 - texture(masks, UV + vec2(0.0, .0065)).b;
		blue = mix(blue, vec3(.065, .045, .095), lower_edge * smoothstep(605.0, 672.0, p.y));
		COLOR = paint * mask.r + vec4(blue, 1.0) * body;
	}
}
