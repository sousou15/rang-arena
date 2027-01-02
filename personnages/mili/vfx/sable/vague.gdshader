// Vague de sable qui déferle : UV.x en largeur, UV.y du pied (0) à la crête (1).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float t = 0.0;
uniform float debut = 0.0;
uniform float fin = 1.0;
uniform float graine = 0.0;
uniform float haut = 1.0;
varying float vie;
varying float pli;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void vertex(){
	vie = clamp((t-debut)/(fin-debut),0.0,1.0);
	float leve = smoothstep(0.0,0.22,vie)*(1.0-0.80*smoothstep(0.70,1.0,vie));
	float x = UV.x*6.0+graine*11.0;
	pli = bruit(vec2(x,t*3.0))*0.6+bruit(vec2(x*2.3,t*5.0+4.0))*0.4;
	float v = UV.y;
	VERTEX.y *= haut*leve*(0.72+0.56*pli)*(1.0-0.35*pow(abs(UV.x*2.0-1.0),3.0));
	VERTEX.z += 0.30*(pli-0.5)*v+0.10*sin(t*12.0+UV.x*9.0)*v*v;
	VERTEX.z -= 0.55*smoothstep(0.70,1.0,vie)*v;
	if(t<debut||t>fin){VERTEX=vec3(0.0);}
}

void fragment(){
	float v = UV.y;
	float n = bruit(vec2(UV.x*9.0+graine*7.0+0.8*v,v*3.4-t*5.5))*0.58+bruit(vec2(UV.x*23.0+graine*3.0+1.6*v,v*7.0-t*10.0))*0.42;
	float cote = abs(UV.x*2.0-1.0);
	float bord = smoothstep(0.74,1.0,cote+0.45*(n-0.5));
	float crete = smoothstep(0.66,1.0,v+0.55*(n-0.5));
	float use = smoothstep(0.62,1.0,vie);
	float a = (1.0-bord)*(1.0-smoothstep(0.35,0.75,crete*(0.4+0.9*n)))*step(use*1.05,n+0.28*(1.0-v)+0.02);
	float stries = smoothstep(0.40,0.66,bruit(vec2(UV.x*15.0+2.2*v+graine,v*1.6-t*4.0)));
	float l = 0.16+0.58*v*v+0.34*stries+0.30*(n-0.5)+(FRONT_FACING?0.0:-0.20);
	l = mix(l,0.90,smoothstep(0.66,0.95,v+0.5*(n-0.5))*0.65);
	ALBEDO = sable(l);
	ALPHA = a*0.97;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
}
