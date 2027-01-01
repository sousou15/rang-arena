// Glace taillée de Syro : facettes franches, cœur bleu nuit, pointe blanche.
// Chaque instance pousse, vit, puis éclate selon ses données :
// perso = (naissance, durée de pousse, mort, graine) ; couleur = (givre, courbure, tremblement, éclat interne).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled;
uniform float t = 0.0;
uniform float opacite = 0.94;
uniform float reflet = 1.0; // vitesse du reflet qui balaie la glace
uniform vec2 fele = vec2(99.0,100.0); // début et fin des fêlures avant la casse
varying vec3 local;
varying flat vec4 perso;
varying flat vec4 reglage;
varying float haut;
varying float vif;

float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}

void vertex(){
	perso = INSTANCE_CUSTOM;
	reglage = COLOR;
	float k = clamp((t-perso.x)/max(perso.y,0.01),0.0,1.0);
	// Jaillissement : dépasse sa taille puis se pose.
	float u = k-1.0;
	float pousse = t<perso.x ? 0.0 : 1.0+2.4*u*u*u+1.4*u*u;
	float fin = smoothstep(perso.z,perso.z+0.07,t);
	float large = clamp(k*2.2,0.0,1.0)*(1.0+0.16*fin);
	haut = VERTEX.y;
	local = VERTEX;
	VERTEX.y *= pousse*(1.0-fin);
	VERTEX.xz *= large*(1.0-fin);
	VERTEX.x += COLOR.g*haut*haut*pousse;
	VERTEX.x += COLOR.b*haut*sin(t*95.0+perso.w*40.0)*smoothstep(0.0,0.1,t-perso.x);
	vif = max(exp(-max(0.0,t-perso.x)*13.0),0.62*smoothstep(perso.z-0.09,perso.z,t));
}

void fragment(){
	vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(n.z<0.0){n=-n;}
	float cle = dot(n,normalize(vec3(-0.50,0.66,0.52)));
	float face = hasard(vec2(UV2.x*7.3,perso.w*91.7));
	float l = 0.20+0.44*cle+0.30*smoothstep(0.05,1.0,haut)+0.20*(face-0.5);
	// Veines et fractures prises dans la masse, décalées selon l'œil.
	vec2 q = vec2(UV.x*1.6+UV2.x*3.1,haut*5.0)+perso.w*17.0+n.xy*0.55;
	float veine = abs(bruit(q*1.7)-0.5)*2.0;
	l += 0.18*(1.0-smoothstep(0.02,0.09,veine));
	l -= 0.10*smoothstep(0.55,0.80,bruit(q*0.8+4.0));
	// Arêtes nettes.
	float bord = min(UV.x,1.0-UV.x);
	float arete = 1.0-smoothstep(0.035,0.035+fwidth(UV.x)*1.6,bord);
	l = mix(l,1.0,arete*0.82);
	// Reflet qui traverse la pièce.
	float bande = fract((haut*0.55+UV.x*0.16-t*0.95*reflet)+perso.w);
	l += 0.42*smoothstep(0.90,0.95,bande)*(1.0-smoothstep(0.95,1.0,bande));
	// Fêlures qui gagnent toute la pièce avant qu'elle n'éclate.
	float gagne = smoothstep(fele.x,fele.y,t);
	vec2 w = vec2(local.x*3.2+local.z*1.4,haut*4.6)+perso.w*9.0;
	float fente = min(abs(bruit(w*1.3)-0.5),abs(bruit(w*2.3+7.0)-0.5))*2.0;
	l = mix(l,1.0,(1.0-smoothstep(0.03,0.08,fente))*step(distance(vec2(local.x,haut),vec2(0.1,0.55)),gagne*0.95)*step(0.01,gagne));
	// Pied pris dans la neige.
	float neige = smoothstep(0.17,0.05,haut+0.09*(bruit(vec2(UV.x*6.0+UV2.x*5.0,perso.w*30.0))-0.5))*reglage.r;
	l = mix(l,0.93+0.06*cle,neige);
	l = clamp(l+0.75*vif,0.0,1.0);
	vec3 c = mix(vec3(0.010,0.060,0.230),vec3(0.020,0.240,0.620),smoothstep(0.02,0.30,l));
	c = mix(c,vec3(0.110,0.610,0.930),smoothstep(0.28,0.52,l));
	c = mix(c,vec3(0.520,0.900,1.000),smoothstep(0.50,0.74,l));
	c = mix(c,vec3(0.970,1.000,1.000),smoothstep(0.74,0.95,l));
	// Lueur prise dans le cœur de la glace.
	c += vec3(0.05,0.55,0.75)*reglage.a*(1.0-arete)*(0.35+0.65*(1.0-abs(UV.x-0.5)*2.0));
	ALBEDO = c;
	ALPHA = mix(opacite,1.0,max(arete,neige));
}
