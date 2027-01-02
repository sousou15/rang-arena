// Sable au sol. forme : 0 auréole balayée, 1 piste qui avance, 2 cases exactes de la zone.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform int forme = 0;
uniform float debut = 0.0;
uniform float fin = 2.0;
uniform float vitesse = 6.0;
uniform float rayon = 1.2;
uniform vec2 taille = vec2(4.0);
uniform float graine = 0.0;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void fragment(){
	vec2 p = (UV-0.5)*taille;
	float a = t-debut;
	if(a<0.0||t>fin){discard;}
	float n = nuage(p*2.6+graine*9.0);
	float masque;
	float rides;
	float d;
	if(forme==0){
		d = length(p);
		float g = atan(p.y,p.x);
		masque = 1.0-smoothstep(rayon*0.72,rayon,d+0.55*(n-0.5)*rayon);
		rides = sin(d*19.0-a*7.0*exp(-a*2.0)+2.4*n+1.2*sin(g*3.0+graine*6.0));
	}else if(forme==1){
		d = p.x+taille.x*0.5;
		float l = taille.y*(0.30+0.22*n);
		masque = (1.0-smoothstep(l*0.7,l,abs(p.y)))*smoothstep(0.0,0.25,d)*smoothstep(0.0,0.3,taille.x-d);
		rides = sin(d*15.0-a*9.0*exp(-a*1.5)+2.0*n+1.2*cos(p.y*5.0));
	}else{
		d = p.x+0.5;
		vec2 q = abs(fract(p+0.5)-0.5); // bord net des cases atteintes
		float e = max(q.x,q.y);
		masque = 1.0-smoothstep(0.455,0.485,e);
		rides = sin(p.x*13.0-a*10.0*exp(-a*1.4)+2.6*n+1.4*cos(p.y*4.0));
	}
	float front = a*vitesse;
	float pris = 1.0-smoothstep(front-0.25,front,d+(n-0.5)*0.5);
	float lisere = pris*smoothstep(front-0.55,front-0.10,d+(n-0.5)*0.5);
	float l = 0.44+0.30*rides*0.6+0.45*(n-0.5)+0.40*lisere;
	float reste = smoothstep(fin-0.60,fin-0.05,t);
	float grain = bruit(p*34.0+graine);
	ALBEDO = sable(l);
	ALPHA = masque*pris*0.86*smoothstep(reste*1.05-0.05,reste*1.05+0.02,0.25+0.55*n+0.2*grain)*(0.80+0.20*grain);
}
