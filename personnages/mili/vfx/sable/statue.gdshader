// Silhouette de sable tirée de la pose exacte du combattant.
// sens = 1 : elle se défait, emportée par le vent ; sens = -1 : elle se recompose.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
uniform float t = 0.0;
uniform float debut = 0.0;
uniform float fin = 0.4;
uniform float sens = 1.0;
uniform vec3 vent = vec3(1.0,0.2,0.0);
uniform float pied = 0.0;
varying vec3 monde;
varying float part;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void vertex(){
	float k = clamp((t-debut)/(fin-debut),0.0,1.0);
	if(sens<0.0){k=1.0-k;}
	float h = (VERTEX.y-pied)/2.1;
	float n = nuage(VERTEX.xy*3.0+VERTEX.zx*2.0);
	// La tête part la première, les pieds en dernier.
	part = clamp(k*1.9-(1.0-h)*0.75-0.35*n,0.0,1.0);
	monde = VERTEX;
	VERTEX += vent*part*part*1.3+vec3(0.0,0.30*part*n,0.0)+normalize(NORMAL)*0.06*part;
	if(t<debut||t>fin){VERTEX=vec3(0.0);}
}
void fragment(){
	float n = bruit(monde.xy*13.0+monde.zx*9.0)*0.6+bruit(monde.yz*31.0+monde.xx*17.0)*0.4;
	if(n<part*1.15-0.02){discard;}
	vec3 no = normalize(NORMAL);
	float l = 0.42+0.40*dot(no,normalize(vec3(-0.45,0.70,0.50)))+0.34*(n-0.5)+0.45*part;
	float strie = smoothstep(0.55,0.75,bruit(vec2(monde.y*26.0+monde.x*5.0,monde.z*4.0)));
	ALBEDO = sable(l+0.14*strie);
}
