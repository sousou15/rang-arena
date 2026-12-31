shader_type spatial;
// Lave, acide, liquide rose, peinture : nappes de couleur qui glissent selon « sens ».
render_mode unshaded, cull_back, shadows_disabled;
uniform vec4 fonce : source_color = vec4(.6, .1, .0, 1.0);
uniform vec4 moyen : source_color = vec4(1.0, .4, .05, 1.0);
uniform vec4 clair : source_color = vec4(1.0, .9, .4, 1.0);
uniform vec3 sens = vec3(0.0, -.3, 0.0);
uniform vec3 grain = vec3(9.0, 4.0, 9.0);
uniform float bulles = 0.0;
varying vec3 pl;
float h3(vec3 p){ p = fract(p * vec3(.1031,.1030,.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p){ vec3 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ pl = VERTEX; }
void fragment(){
	vec3 p = pl * grain - sens * TIME * grain;
	float f = n3(p) * .65 + n3(p * 2.3 + 5.0) * .35;
	vec3 c = mix(fonce.rgb, moyen.rgb, smoothstep(.36, .42, f));
	c = mix(c, clair.rgb, smoothstep(.60, .65, f));
	if (bulles > 0.0) {
		vec3 q = pl * 16.0 - vec3(0.0, TIME * 1.6, 0.0); vec3 i = floor(q); vec3 o = fract(q) - .5;
		float r = h3(i); float d = length(o + (vec3(h3(i + 3.0), h3(i + 7.0), h3(i + 9.0)) - .5) * .4);
		c = mix(c, clair.rgb, bulles * step(.62, r) * (1.0 - smoothstep(.17, .21, d)));
	}
	float bord = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	c = mix(c, fonce.rgb, smoothstep(.62, .8, bord) * .7);
	ALBEDO = c;
}
