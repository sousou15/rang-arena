// Éclats de glace projetés : perso = (naissance, vie, rotation, graine), couleur.rgb = vitesse, couleur.a = pesanteur.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, shadows_disabled;
uniform float t = 0.0;
uniform float sol = 0.0;
varying float ton;
varying float brille;

void vertex(){
	float a = t-INSTANCE_CUSTOM.x;
	float vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 l = VERTEX-o;
	float g = a*INSTANCE_CUSTOM.z;
	float s = INSTANCE_CUSTOM.w*6.283;
	vec3 axe = normalize(vec3(cos(s),0.6*sin(s*3.0),sin(s)));
	float cg = cos(g);
	float sg = sin(g);
	l = l*cg+cross(axe,l)*sg+axe*dot(axe,l)*(1.0-cg);
	float frein = (1.0-exp(-1.5*a))/1.5;
	vec3 p = o+COLOR.rgb*frein;
	p.y -= 0.5*COLOR.a*a*a;
	p.y = max(p.y,sol+0.03);
	float taille = a<0.0 ? 0.0 : (1.0-smoothstep(0.62,1.0,vie));
	VERTEX = p+l*taille;
	ton = 0.5+0.5*sin(g*1.3+s*5.0);
	brille = exp(-a*5.0);
}

void fragment(){
	vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(n.z<0.0){n=-n;}
	float l = 0.30+0.55*dot(n,normalize(vec3(-0.50,0.66,0.52)))+0.25*ton+0.5*brille;
	vec3 c = mix(vec3(0.02,0.20,0.55),vec3(0.14,0.64,0.94),smoothstep(0.10,0.45,l));
	c = mix(c,vec3(0.60,0.93,1.0),smoothstep(0.45,0.70,l));
	ALBEDO = mix(c,vec3(1.0),smoothstep(0.72,0.92,l));
}
