// Surfaces de révolution : 0 blizzard en spirale, 1 rideau de choc, 2 colonne de lumière froide.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform int forme = 0;
uniform float debut = 0.0;
uniform float fin = 1.0;
uniform float rayon_bas = 0.6;
uniform float rayon_haut = 1.2;
uniform float hauteur = 2.5;
uniform float tours = 1.0;
uniform float graine = 0.0;
varying float vie;
varying float devant; // 1 du côté de la caméra, 0 derrière

float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p,float per){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);float a=mod(i.x,per);float b=mod(i.x+1.0,per);return mix(mix(hasard(vec2(a,i.y)),hasard(vec2(b,i.y)),f.x),mix(hasard(vec2(a,i.y+1.0)),hasard(vec2(b,i.y+1.0)),f.x),f.y);}

void vertex(){
	vie = clamp((t-debut)/(fin-debut),0.0,1.0);
	float y = VERTEX.y;
	float r = mix(rayon_bas,rayon_haut,pow(y,1.3));
	float h = hauteur;
	if(forme==0){
		r *= smoothstep(0.0,0.25,vie)*(1.0+0.9*smoothstep(0.78,1.0,vie));
		r *= 1.0+0.09*sin(y*7.0-t*11.0);
		h *= smoothstep(0.0,0.35,vie);
	}else if(forme==1){
		float k = 1.0-pow(1.0-vie,3.0);
		r = mix(rayon_bas,rayon_haut,k)*(1.0+0.14*y);
		h *= sin(3.14159*pow(vie,0.45));
	}else{
		r *= (1.0-0.75*smoothstep(0.35,1.0,vie))*smoothstep(0.0,0.08,vie);
		h *= smoothstep(0.0,0.16,vie);
	}
	devant = smoothstep(-0.25,0.35,dot(normalize((MODEL_MATRIX*vec4(VERTEX.x,0.0,VERTEX.z,0.0)).xyz),INV_VIEW_MATRIX[2].xyz));
	float hors = (t<debut||t>fin) ? 0.0 : 1.0;
	VERTEX = vec3(VERTEX.x*r,y*h,VERTEX.z*r)*hors;
}

void fragment(){
	float y = 1.0-UV.y;
	float x = UV.x;
	float a;
	vec3 c;
	if(forme==0){
		float s = x*6.0*tours-t*8.0;
		float v = y*15.0+x*6.0-t*2.0; // rubans fins qui montent en vis
		float n = bruit(vec2(s+graine,v),6.0*tours)*0.58+bruit(vec2(s*2.0+graine,v*2.1),12.0*tours)*0.42;
		float seuil = 0.44+0.30*smoothstep(0.72,1.0,vie)+0.22*pow(abs(y-0.45)*1.9,3.0);
		a = smoothstep(seuil,seuil+0.05,n);
		c = mix(vec3(0.36,0.66,0.90),vec3(0.74,0.92,1.0),smoothstep(seuil+0.05,seuil+0.10,n));
		c = mix(c,vec3(1.0),smoothstep(seuil+0.16,seuil+0.20,n));
		a *= mix(0.92,0.50,devant)*smoothstep(0.0,0.06,y)*(1.0-smoothstep(0.86,1.0,y));
	}else if(forme==1){
		// Aiguilles de givre soulevées par l'onde, chacune à sa hauteur.
		float h = 0.0;
		float f = 0.0;
		for(int i=0;i<2;i++){
			float k = i==0 ? 46.0 : 27.0;
			float g = x*k+graine*7.0;
			float r = hasard(vec2(mod(floor(g),k),float(i)+floor(graine)));
			float e = (0.25+0.75*r)*(1.0-abs(fract(g)-0.5)*1.55);
			if(e>h){h=e;f=step(0.5,fract(g));}
		}
		a = (1.0-smoothstep(h-0.02,h+0.01,y))*(1.0-smoothstep(0.50,1.0,vie));
		float l = 1.0-y/max(h,0.01);
		c = mix(vec3(0.05,0.36,0.80),vec3(0.30,0.78,1.0),f);
		c = mix(c,vec3(1.0),max(smoothstep(0.55,0.95,l),1.0-smoothstep(0.02,0.07,h-y)));
		a *= mix(0.95,0.72,devant);
	}else{
		float n = bruit(vec2(x*26.0+graine,y*1.2-t*3.5),26.0);
		float raie = smoothstep(0.48,0.70,n);
		a = mix(1.0,0.16,devant)*(0.16+0.62*raie)*(1.0-smoothstep(0.25,1.0,y))*(1.0-smoothstep(0.55,1.0,vie));
		c = mix(vec3(0.25,0.72,1.0),vec3(0.95,1.0,1.0),raie);
	}
	ALBEDO = c;
	ALPHA = a;
}
