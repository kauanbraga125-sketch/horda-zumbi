shader_type canvas_item;

uniform sampler2D coverage : filter_linear, repeat_disable;

void fragment() {
	vec4 mask = texture(coverage, UV);
	vec2 size = vec2(1536.0, 1024.0);
	vec4 original = texture(TEXTURE, UV);
	vec2 p = UV * size;
	float feather_x = p.x + 154.0 - 80.0 * smoothstep(682.0, 861.0, p.x);
	vec2 feather_uv = vec2(feather_x, p.y - 17.0) / size;
	vec4 feathers = texture(TEXTURE, feather_uv);
	vec4 bronze = texture(TEXTURE, vec2(UV.x, 2.0 * 789.0 / size.y - UV.y));
	COLOR = original * mask.g + vec4(feathers.rgb * .91, feathers.a) * max(mask.r - mask.g, 0.0)
		+ bronze * max(mask.b - mask.g, 0.0);
}
