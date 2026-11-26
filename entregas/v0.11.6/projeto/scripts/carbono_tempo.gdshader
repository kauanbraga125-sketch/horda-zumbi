shader_type canvas_item;
render_mode unshaded;

uniform sampler2D street : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength = 0.0;
uniform float age = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	float band = step(.92,sin(uv.y*143.0-floor(age*26.0)*1.41));
	float kick = band * strength * .0049;
	vec3 base = texture(street,uv).rgb;
	vec3 shifted = texture(street,uv + vec2(kick,0.0)).rgb;
	float luma = dot(shifted,vec3(.24,.61,.15));
	vec3 ink = mix(vec3(.068,.045,.102),vec3(.89,.94,.87),luma);
	ink += vec3(.10,-.006,.10)*band*vec3(1.0)-vec3(.008,.029,.023);
	float wave = exp(-abs(uv.y- (.30+age*.36))*37.0) * .069;
	COLOR = vec4(mix(base,ink+vec3(.4,1.0,.81)*wave,strength),1.0);
}
