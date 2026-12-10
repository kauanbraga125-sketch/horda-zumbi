shader_type canvas_item;
render_mode unshaded;
varying vec4 ink;
void vertex() { ink = COLOR; }
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float lightness = dot(pixel.rgb, vec3(.299, .587, .114));
	vec3 light = mix(ink.rgb * .25, min(ink.rgb * .87 + vec3(.48), vec3(1.0)), smoothstep(.04, .93, lightness));
	float scan = .84 + .16 * sin(FRAGCOORD.y * 1.85);
	COLOR = vec4(light * scan, pixel.a * ink.a * scan);
}
