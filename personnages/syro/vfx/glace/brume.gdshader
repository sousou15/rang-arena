// Brume glacée dessinée, toujours face à la caméra.
// perso = (naissance, vie, taille de départ, taille de fin), couleur.rgb = dérive, couleur.a = graine (+1 : neige opaque).
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
varying float vie;
varying float graine;
varying float dense;

float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}

void vertex(){
	float a = t-INSTANCE_CUSTOM.x;
	vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	graine = fract(COLOR.a);
	dense = step(1.0,COLOR.a);
	vec3 o = MODEL_MATRIX[3].xyz+COLOR.rgb*(1.0-exp(-1.8*max(a,0.0)))/1.8;
	float e = a<0.0||a>INSTANCE_CUSTOM.y ? 0.0 : mix(INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w,1.0-(1.0-vie)*(1.0-vie));
	VERTEX = o+(INV_VIEW_MATRIX[0].xyz*(UV.x-0.5)+INV_VIEW_MATRIX[1].xyz*(0.5-UV.y))*e;
}

void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float n = nuage(p*1.5+graine*40.0+vec2(0.0,vie*0.9));
	float d = length(p)+(n-0.5)*0.95;
	float corps = 1.0-smoothstep(0.50,0.78,d);
	// Dissolution par le bruit : la brume s'effiloche au lieu de pâlir.
	float seuil = smoothstep(0.35,1.0,vie);
	float a = corps*smoothstep(seuil-0.05,seuil+0.22,n+0.30-0.35*length(p));
	float lum = 0.55-0.45*p.y+0.9*(n-0.5)-0.25*d;
	vec3 c = mix(vec3(0.30,0.56,0.82),vec3(0.66,0.88,0.98),smoothstep(0.20,0.34,lum));
	c = mix(c,vec3(0.97,1.0,1.0),smoothstep(0.50,0.62,lum));
	ALBEDO = mix(c,mix(vec3(0.72,0.86,0.96),vec3(1.0),smoothstep(0.15,0.45,lum)),dense);
	ALPHA = a*mix(0.62,0.97,dense)*smoothstep(0.0,0.10,vie);
}
