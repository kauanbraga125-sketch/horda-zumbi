shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 origin_uv;
uniform float radius;
uniform float desaturation;

void fragment() {
	vec2 offset = SCREEN_UV - origin_uv;
	offset.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float edge = length(offset) - radius;
	float reached = 1.0 - smoothstep(-0.025, 0.025, edge);
	vec3 rgb = texture(scene_texture, SCREEN_UV).rgb;
	float gray = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(rgb, vec3(gray), reached * desaturation), 1.0);
}
