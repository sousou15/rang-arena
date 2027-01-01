// Givre qui gagne le sol. forme : 0 disque, 1 croix de cinq cases, 2 crevasse en étoile, 3 œil du fossoyeur, 4 chemin.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform int forme = 0;
uniform float debut = 0.0;
uniform float fin = 2.0;
uniform float vitesse = 6.0;
uniform float rayon = 1.5;
uniform vec2 taille = vec2(4.0);
uniform float graine = 0.0;

float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
vec2 hasard2(vec2 p){return vec2(hasard(p),hasard(p+37.7));}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
// Distance à la frontière des plaques (fissures nettes).
vec2 plaques(vec2 x){
	vec2 n=floor(x);vec2 f=fract(x);vec2 mg=vec2(0.0);vec2 mr=vec2(0.0);float md=8.0;
	for(int j=-1;j<=1;j++){for(int i=-1;i<=1;i++){vec2 g=vec2(float(i),float(j));vec2 r=g+hasard2(n+g)-f;float d=dot(r,r);if(d<md){md=d;mr=r;mg=g;}}}
	md=8.0;
	for(int j=-2;j<=2;j++){for(int i=-2;i<=2;i++){vec2 g=mg+vec2(float(i),float(j));vec2 r=g+hasard2(n+g)-f;if(dot(mr-r,mr-r)>0.00001){md=min(md,dot(0.5*(mr+r),normalize(r-mr)));}}}
	return vec2(md,hasard(n+mg+5.0));
}
float trait(float d,float e){return 1.0-smoothstep(e,e+fwidth(d)*1.5+0.006,abs(d));}

void fragment(){
	vec2 p = (UV-0.5)*taille;
	float a = t-debut;
	if(a<0.0||t>fin){discard;}
	float n = bruit(p*3.2+graine*9.0)*0.6+bruit(p*8.5+graine*5.0)*0.4;
	float d = length(p);
	float front = a*vitesse;
	float masque = 0.0;
	float bord = 0.0;
	if(forme==1){
		vec2 c = floor(p+0.5);
		vec2 q = abs(p-c);
		float dedans = 0.485-max(q.x,q.y);
		float case_ok = step(abs(c.x)+abs(c.y),1.5);
		masque = case_ok*step(0.0,dedans);
		bord = case_ok*(1.0-smoothstep(0.030,0.055,dedans))*step(0.0,dedans);
	}else if(forme==4){
		float x = p.x+taille.x*0.5; // avance le long du chemin
		d = x;
		float l = 0.20+0.16*n+0.08*sin(x*7.0+graine*9.0);
		masque = 1.0-smoothstep(l-0.03,l,abs(p.y+0.10*sin(x*3.1+graine*5.0)));
	}else{
		float r = rayon*(0.82+0.36*n);
		if(forme==2){
			float g = atan(p.y,p.x);
			r = rayon*(0.55+0.75*pow(abs(sin(g*3.5+graine*6.0+sin(g*2.0)*0.8)),3.0)*(0.7+0.6*bruit(vec2(g*2.0,graine))));
		}
		masque = 1.0-smoothstep(r-0.05,r,d);
		bord = masque*(1.0-smoothstep(0.05,0.13,r-d))*0.8;
	}
	float pris = 1.0-smoothstep(front-0.16,front,d+(n-0.5)*0.55);
	float lisere = pris*smoothstep(front-0.42,front-0.10,d+(n-0.5)*0.55); // front blanc qui avance
	vec2 v = plaques(p*2.6+graine*13.0);
	float fissure = 1.0-smoothstep(0.018,0.05,v.x);
	float fin_grain = bruit(p*22.0+graine*3.0);
	float l = 0.30+0.28*v.y+0.34*(n-0.5)+0.20*step(0.62,fin_grain);
	l = mix(l,0.02,(1.0-smoothstep(0.045,0.085,v.x))*0.55);
	l = mix(l,1.0,max(fissure,max(bord,lisere)));
	vec3 c = mix(vec3(0.02,0.16,0.46),vec3(0.12,0.56,0.88),smoothstep(0.04,0.34,l));
	c = mix(c,vec3(0.58,0.90,1.0),smoothstep(0.34,0.62,l));
	c = mix(c,vec3(1.0),smoothstep(0.66,0.90,l));
	float alpha = masque*pris*mix(0.84,1.0,max(fissure,bord));
	if(forme==3){ // l'œil de la pelle, gravé dans la glace
		vec2 q = p/rayon;
		float ouvre = smoothstep(0.10,0.45,a);
		float h = 0.52*ouvre+0.001;
		float R = (0.72*0.72+h*h)/(2.0*h);
		float am = max(length(q-vec2(0.0,R-h)),length(q+vec2(0.0,R-h)))-R;
		float oeil = trait(am,0.028);
		float iris = trait(length(q)-0.235*ouvre,0.030)*step(am,0.0);
		float pup = (1.0-smoothstep(0.10,0.12,length(q)))*ouvre;
		float g = atan(q.x,abs(q.y)+0.0001);
		float rais = step(0.64,length(q))*(1.0-step(0.86,length(q)))*trait(sin(g*7.0)*0.10*length(q),0.016)*step(abs(g),1.15)*ouvre;
		float cercle = trait(length(q)-0.95,0.022)+trait(length(q)-0.89,0.008);
		float signe = clamp(oeil+iris+pup+rais+cercle,0.0,1.0)*step(d,front);
		c = mix(c*0.62,vec3(0.90,1.0,1.0),signe);
		c += vec3(0.0,0.45,0.60)*exp(-abs(am)*9.0)*ouvre*0.5;
		alpha = max(alpha*0.96,signe);
	}
	// Le givre se brise et disparaît plaque par plaque.
	float reste = smoothstep(fin-0.55,fin-0.08,t);
	alpha *= step(reste,v.y*0.72+0.28*n+0.001);
	ALBEDO = c;
	ALPHA = alpha;
}
