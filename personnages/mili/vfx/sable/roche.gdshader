// Grès taillé. perso = (naissance, vie, rotation, graine). couleur.rgb = vitesse, couleur.a = pesanteur ;
// pose = 1 : la pièce suit le repère donné par le script, fissures allumées.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
uniform float t = 0.0;
uniform float pose = 0.0;
uniform float ardeur = 0.0;
varying float ton;
varying float chaud;
varying vec3 local;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
float nuage(vec2 p){return 0.55*bruit(p)+0.28*bruit(p*2.1+3.7)+0.17*bruit(p*4.3+9.1);}
// Sable : indigo dans l'ombre, ambre, doré, crème au cœur.
vec3 sable(float l){vec3 c=mix(vec3(0.24,0.15,0.30),vec3(0.68,0.40,0.18),smoothstep(0.02,0.24,l));c=mix(c,vec3(0.95,0.70,0.39),smoothstep(0.24,0.48,l));c=mix(c,vec3(0.97,0.85,0.64),smoothstep(0.48,0.72,l));return mix(c,vec3(1.0,0.97,0.88),smoothstep(0.80,0.98,l));}

void vertex(){
	float a = t-INSTANCE_CUSTOM.x;
	float vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 l = VERTEX-o;
	local = (inverse(MODEL_MATRIX)*vec4(VERTEX,1.0)).xyz*3.0+INSTANCE_CUSTOM.w*20.0;
	ton = INSTANCE_CUSTOM.w;
	if(pose>0.5){
		float k = clamp(a/0.16,0.0,1.0);
		float e = a<0.0 ? 0.0 : (1.0+0.35*sin(3.1416*k))*k*(1.0-smoothstep(0.86,1.0,vie));
		VERTEX = o+l*e;
		chaud = ardeur*(1.0-0.75*smoothstep(0.30,0.85,vie))+1.2*exp(-max(a,0.0)*7.0);
	}else{
		float g = a*INSTANCE_CUSTOM.z;
		float s = INSTANCE_CUSTOM.w*6.283;
		vec3 axe = normalize(vec3(cos(s),0.6*sin(s*3.0),sin(s)));
		l = l*cos(g)+cross(axe,l)*sin(g)+axe*dot(axe,l)*(1.0-cos(g));
		vec3 p = o+COLOR.rgb*(1.0-exp(-1.5*max(a,0.0)))/1.5;
		p.y = max(p.y-0.5*COLOR.a*a*a,0.04);
		VERTEX = p+l*(a<0.0 ? 0.0 : 1.0-smoothstep(0.62,1.0,vie));
		chaud = ardeur*exp(-max(a,0.0)*3.0);
	}
}

void fragment(){
	vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(n.z<0.0){n=-n;}
	float l = 0.34+0.58*dot(n,normalize(vec3(-0.50,0.66,0.52)))+0.16*(bruit(local.xy*2.0+local.z)-0.5)+0.14*(ton-0.5);
	vec3 c = mix(vec3(0.30,0.13,0.14),vec3(0.66,0.28,0.13),smoothstep(0.08,0.38,l));
	c = mix(c,vec3(0.90,0.52,0.25),smoothstep(0.38,0.66,l));
	c = mix(c,vec3(1.0,0.80,0.52),smoothstep(0.70,0.95,l));
	float f = abs(bruit(local.xy*1.7+local.z*1.3)-0.5);
	float fissure = 1.0-smoothstep(0.018,0.060,f);
	c = mix(c,mix(vec3(0.20,0.07,0.06),vec3(1.0,0.78,0.30),clamp(chaud,0.0,1.0)),fissure);
	c += vec3(0.85,0.36,0.06)*chaud*(1.0-smoothstep(0.02,0.16,f))*0.55;
	ALBEDO = c;
}
