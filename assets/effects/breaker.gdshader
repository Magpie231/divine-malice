shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
varying float height;
varying float chop;

void vertex() {
	height = UV.y;
	float x = UV.x * 10.0;
	chop = sin(x*3.3+TIME*3.1)*0.5 + sin(x*7.0-TIME*4.0)*0.3 + sin(x*19.0+TIME*5.0)*0.2;
	float arc = height*2.15;
	VERTEX.y = sin(arc)*(4.8+chop*0.42)-0.04;
	VERTEX.z = 1.28*sin(arc*1.71)-0.77-0.18*height*height+chop*0.19;
}
void fragment() {
	float veins = sin(34.0*UV.x+sin(height*12.0+TIME*3.0)+5.0*chop);
	float foam = smoothstep(0.57,0.73,height+0.09*chop+0.05*veins);
	foam = max(foam,1.0-smoothstep(0.02,0.18,height+0.06*chop));
	vec3 sea = mix(vec3(0.026,0.168,0.201),vec3(0.24,0.62,0.56),height+0.09*veins+0.11*chop);
	ALBEDO = mix(sea,vec3(0.93,0.96,0.95),foam);
	ALPHA = 0.89+0.1*foam;
}
