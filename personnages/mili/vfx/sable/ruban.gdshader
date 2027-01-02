// Ruban de vent et de sable : UV.x le long du trajet, UV.y en travers.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float debut = 0.0;
uniform float passage = 0.4;  // temps pour parcourir le trajet
uniform float traine = 0.6;   // longueur visible, en part du trajet
uniform float longueur = 3.0; // mètres, pour garder des filaments réguliers
uniform float densite = 1.0;  // 0 filaments de vent, 1 nappe de sable
uniform float graine = 0.0;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void fragment(){
	float a = (t-debut)/passage;
	float tete = a*(1.0+traine);
	float r = (tete-UV.x)/traine; // 0 à la tête, 1 au bout de la traîne
	if(r<0.0||r>1.0||a<0.0){discard;}
	float x = UV.x*longueur;
	float y = abs(UV.y*2.0-1.0);
	float large = smoothstep(0.0,0.16,r)*(1.0-0.75*smoothstep(0.35,1.0,r));
	float n = bruit(vec2(x*1.5-t*9.0+graine*17.0,UV.y*9.0+graine*5.0))*0.62+bruit(vec2(x*3.6-t*15.0,UV.y*21.0+graine*9.0))*0.38;
	float corps = 1.0-smoothstep(large*0.72,large,y+(n-0.5)*0.55);
	float fil = smoothstep(mix(0.50,0.24,densite)+0.34*r,mix(0.60,0.42,densite)+0.34*r,n);
	float l = 0.34+0.62*(1.0-y/max(large,0.05))*(0.55+0.45*n)+0.34*(n-0.5)-0.28*r-0.30*smoothstep(0.25,0.95,1.0-UV.y)*step(0.5,1.0-UV.y);
	ALBEDO = sable(l+0.18*(1.0-smoothstep(0.0,0.22,r)));
	ALPHA = corps*fil*mix(0.78,0.96,densite)*(1.0-smoothstep(0.72,1.0,r));
}
