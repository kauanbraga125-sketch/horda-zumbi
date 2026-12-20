shader_type canvas_item;
render_mode unshaded;

uniform sampler2D world_pass : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D mist_noise : repeat_enable, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float age = 0.0;
uniform float scan = 0.0;
uniform vec2 deck_y = vec2(0.85,0.85);
uniform float negative = 0.0;
uniform float underworld = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 scene = texture(world_pass,uv).rgb;
	float tone = dot(scene,vec3(0.26,0.61,0.13));
	tone = mix(tone,1.0-tone,negative);
	tone = clamp((tone-0.50)*1.07 + 0.50,0.025,0.94);
	float f1 = texture(mist_noise,uv*vec2(1.98,2.84)+vec2(age*0.045,0.14)).r;
	float f2 = texture(mist_noise,uv*vec2(2.93,5.6)+vec2(-age*0.068,age*0.013)).r;
	float f3 = texture(mist_noise,uv*vec2(3.4,7.2)+vec2(age*0.092,-age*0.021)).r;
	float distant_fog = 0.11+0.25*smoothstep(0.24,0.91,0.61*f1+0.39*f2);
	float depth = uv.y-mix(deck_y.x,deck_y.y,uv.x);
	// The contact band follows the actual projected deck, including any grade.
	float wisps = (f3-0.5)*0.045+(f1-0.5)*0.030;
	float verge = smoothstep(-0.055,0.082,depth+wisps);
	float blanket = verge*(0.51+0.22*f2) + 0.25*smoothstep(0.015,0.119,depth);
	float airborne = mix(tone,mix(0.77,0.62,underworld),distant_fog);
	float fogged = mix(airborne,mix(0.79,0.69,underworld),clamp(blanket,0.0,0.95));
	float line = exp(-abs(uv.y-mix(0.87,0.09,clamp(scan,0.0,1.0)))*158.0);
	float ripple = sin(uv.y*760.0-age*16.0)*0.008;
	float painted = fogged+ripple+0.118*line*smoothstep(0.015,0.27,scan)*(1.0-smoothstep(0.73,1.0,scan));
	vec3 chroma = mix(vec3(.079,.024,.126),vec3(.93,.958,.87),painted);
	float error = smoothstep(.53,.96, sin(uv.y*121.0+age*14.0))*line;
	chroma += vec3(.21,-.035,.13)*error;
	COLOR = vec4(mix(scene,mix(vec3(painted),chroma,negative),amount),1.0);
}
