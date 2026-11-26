shader_type canvas_item;
render_mode unshaded;
uniform sampler2D cleaned : filter_linear, repeat_disable;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 uv=UV;
 float n=noise(uv*8.0)*0.6+noise(uv*25.0)*0.3+noise(uv*80.0)*0.1;
 float clean=texture(cleaned,uv).r;
 float alpha=1.0-smoothstep(0.22,0.8,clean);
 float edge=1.0-smoothstep(0.426,0.506,max(abs(uv.x-0.5),abs(uv.y-0.5)) + (n-0.5)*0.075);
 float striation=noise(uv*vec2(52.0,15.0)+vec2(2.3,1.4));
 vec3 soil=mix(vec3(0.19,0.15,0.195),vec3(0.44,0.32,0.27),n);
 float moss=smoothstep(0.62,0.87,noise(uv*13.0+vec2(3.2,1.7)))*0.48;
 soil=mix(soil,vec3(0.21,0.31,0.19),moss);
 soil *= 0.85 + (1.0 - uv.y) * 0.17 + striation * 0.20;
 COLOR=vec4(soil,alpha*edge);
}
