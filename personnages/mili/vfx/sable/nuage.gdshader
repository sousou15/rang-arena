// Bouffée de poussière face à la caméra. perso = (naissance, vie, taille de départ, taille de fin),
// couleur.rgb = dérive, couleur.a = graine (+1 : épaisse).
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
varying float vie;
varying float graine;
varying float dense;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void vertex(){
	float a = t-INSTANCE_CUSTOM.x;
	vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	graine = fract(COLOR.a);
	dense = step(1.0,COLOR.a);
	vec3 o = MODEL_MATRIX[3].xyz+COLOR.rgb*(1.0-exp(-2.4*max(a,0.0)))/2.4;
	float e = a<0.0||a>INSTANCE_CUSTOM.y ? 0.0 : mix(INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w,1.0-(1.0-vie)*(1.0-vie));
	// Un peu avancée vers la caméra : le sol ne la coupe pas net.
	VERTEX = o+(INV_VIEW_MATRIX[0].xyz*(UV.x-0.5)+INV_VIEW_MATRIX[1].xyz*(0.5-UV.y)+INV_VIEW_MATRIX[2].xyz*0.34)*e;
}

void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float n = nuage(p*1.5+graine*40.0+vec2(vie*0.8,vie*1.1));
	float d = length(p)+(n-0.5)*1.0;
	vec2 q = vec2(p.x*0.8-p.y*0.6,p.x*0.6+p.y*0.8);
	float g = 0.6*bruit(q*11.0+graine*90.0)+0.4*bruit(p*23.0+graine*50.0)-0.5;
	float corps = 1.0-smoothstep(0.50,0.66,d+0.20*g);
	float seuil = smoothstep(0.28,1.0,vie);
	float a = corps*smoothstep(seuil-0.05,seuil+0.18,n+0.30-0.35*length(p));
	float l = 0.60-0.40*p.y+0.95*(n-0.5)-0.26*d-0.16*vie+0.22*g;
	ALBEDO = sable(l);
	ALPHA = a*mix(0.60,0.95,dense)*smoothstep(0.0,0.08,vie);
}
