// Fennec de lumière : bord vif, cœur transparent, poils de sable qui s'effilochent vers l'arrière.
shader_type spatial;
render_mode unshaded, cull_back, world_vertex_coords, shadows_disabled;
uniform float t = 0.0;
uniform float debut = 0.0;
uniform float fin = 1.0;
varying vec3 monde;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void vertex(){monde = VERTEX;}
void fragment(){
	float bord = 1.0-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
	float n = nuage(monde.xy*4.0+monde.zx*3.0+vec2(-t*6.0,t*2.0));
	float use = smoothstep(fin-0.35,fin,t);
	if(n<use*1.1-0.05||t<debut){discard;}
	float l = 0.26+0.44*dot(normalize(NORMAL),normalize(vec3(-0.45,0.75,0.45)))+0.38*(n-0.5)+0.45*smoothstep(0.45,0.95,bord);
	float poil = bruit(vec2(monde.y*34.0+n*6.0,(monde.x+monde.z)*7.0-t*9.0));
	vec3 c = sable(l+0.34*(poil-0.5));
	ALBEDO = mix(c,vec3(1.0,0.98,0.90),1.0-smoothstep(0.02,0.10,n-use*1.1));
}
