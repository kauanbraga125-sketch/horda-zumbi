shader_type canvas_item;
render_mode unshaded;

uniform float tinta = 1.0;
uniform float brilho = 0.0;

void fragment() {
	vec4 base = COLOR;
	float luz = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	vec3 tinta_cor = mix(vec3(0.045, 0.32, 0.33), vec3(0.54, 1.0, 0.86), smoothstep(0.045, 0.79, luz));
	vec3 color = mix(base.rgb, tinta_cor, tinta);
	COLOR = vec4(mix(color, vec3(0.68, 1.0, 0.91), brilho * 0.57), base.a);
}
