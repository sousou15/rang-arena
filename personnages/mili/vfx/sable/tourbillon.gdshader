// Surfaces de révolution : 0 entonnoir qui aspire, 1 couronne de souffle, 2 trombe de tempête.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform int forme = 0;
uniform float debut = 0.0;
uniform float fin = 1.0;
uniform float rayon_bas = 0.3;
uniform float rayon_haut = 1.0;
uniform float hauteur = 2.0;
uniform float graine = 0.0;
varying float vie;
varying float devant;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p,float per){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);float a=mod(i.x,per);float b=mod(i.x+1.0,per);return mix(mix(hasard(vec2(a,i.y)),hasard(vec2(b,i.y)),f.x),mix(hasard(vec2(a,i.y+1.0)),hasard(vec2(b,i.y+1.0)),f.x),f.y);}
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void vertex(){
	vie = clamp((t-debut)/(fin-debut),0.0,1.0);
	float y = VERTEX.y;
	float r = mix(rayon_bas,rayon_haut,pow(y,1.25));
	float h = hauteur;
	float penche = 0.0;
	if(forme==1){
		float k = 1.0-pow(1.0-vie,3.0);
		r = mix(rayon_bas,rayon_haut,k)*(1.0+0.30*y);
		h *= sin(3.14159*pow(vie,0.42));
	}else{
		r *= smoothstep(0.0,0.20,vie)*(1.0-0.92*smoothstep(0.72,1.0,vie)*(forme==0?1.0:0.35));
		r *= 1.0+0.10*sin(y*8.0-t*16.0+graine);
		h *= smoothstep(0.0,0.26,vie)*(1.0-0.45*smoothstep(0.75,1.0,vie));
		penche = 0.16*hauteur*y*sin(t*5.0+y*3.0+graine);
	}
	devant = smoothstep(-0.25,0.35,dot(normalize((MODEL_MATRIX*vec4(VERTEX.x,0.0,VERTEX.z,0.0)).xyz),INV_VIEW_MATRIX[2].xyz));
	float hors = (t<debut||t>fin) ? 0.0 : 1.0;
	VERTEX = vec3(VERTEX.x*r+penche,y*h,VERTEX.z*r+penche*0.4)*hors;
}

void fragment(){
	float y = 1.0-UV.y;
	float x = UV.x;
	float a;
	float l;
	if(forme==1){
		float h = 0.30+0.70*bruit(vec2(x*22.0+graine,graine),22.0);
		float n = bruit(vec2(x*40.0,y*3.0-vie*4.0),40.0)*0.7+bruit(vec2(x*130.0,y*11.0-vie*9.0),130.0)*0.3;
		a = (1.0-smoothstep(h-0.16,h,y+0.25*(n-0.5)))*(1.0-smoothstep(0.45,1.0,vie))*smoothstep(0.20,0.45,n+0.5*(1.0-vie));
		l = 0.86-0.75*y+0.5*(n-0.5)-0.25*vie;
		a *= mix(0.94,0.66,devant);
	}else{
		float v = y*(forme==2?11.0:8.0)+x*6.0;
		float n = bruit(vec2(x*12.0-t*(forme==2?10.0:13.0)*0.95493*1.0471976+graine*3.0,v-t*3.0),12.0)*0.60+bruit(vec2(x*24.0-t*22.0,v*2.3-t*5.0),24.0)*0.40;
		float seuil = 0.36+0.34*smoothstep(0.66,1.0,vie)+0.16*pow(abs(y-0.4)*1.8,3.0);
		n += 0.16*(bruit(vec2(x*78.0-t*52.0,y*hauteur*13.0-t*9.0),78.0)-0.5); // grain emporté
		a = smoothstep(seuil,seuil+0.05,n)*mix(0.95,0.62,devant)*smoothstep(0.0,0.05,y)*(1.0-smoothstep(0.84,1.0,y));
		l = 0.10+1.35*(n-seuil)+0.28*devant+0.20*y;
	}
	ALBEDO = sable(l);
	ALPHA = a;
}
