// Grains étirés par leur vitesse. perso = (naissance, vie, taille, graine), couleur.rgb = vitesse, couleur.a = pesanteur.
shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 centre = vec3(0.0);
uniform float rotation = 0.0;
uniform float aspire = 0.0;
varying float vie;
varying float ton;

vec3 place(vec3 o,vec3 v,float a,float g,float s){
	vec3 p = o+v*(1.0-exp(-1.3*a))/1.3;
	p.y = max(p.y-0.5*g*a*a,0.03);
	if(rotation!=0.0){
		float k = rotation*a*(0.7+0.6*s);
		vec2 q = (p.xz-centre.xz)*exp(-aspire*a);
		p.xz = centre.xz+vec2(q.x*cos(k)-q.y*sin(k),q.x*sin(k)+q.y*cos(k));
	}
	return p;
}

void vertex(){
	float a = max(t-INSTANCE_CUSTOM.x,0.0);
	vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	ton = INSTANCE_CUSTOM.w;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 p = place(o,COLOR.rgb,a,COLOR.a,ton);
	vec3 av = place(o,COLOR.rgb,max(a-0.035,0.0),COLOR.a,ton);
	vec3 axe = p-av;
	float l = length(axe);
	vec3 oeil = INV_VIEW_MATRIX[2].xyz;
	vec3 long = l>0.0005 ? axe/l : vec3(0.0,1.0,0.0);
	vec3 large = normalize(cross(long,oeil)+vec3(0.00001));
	float e = 0.62*((t<INSTANCE_CUSTOM.x||t>INSTANCE_CUSTOM.x+INSTANCE_CUSTOM.y) ? 0.0 : INSTANCE_CUSTOM.z*(1.0-smoothstep(0.55,1.0,vie)));
	VERTEX = p+large*(UV.x-0.5)*e+long*(0.5-UV.y)*(e+l*1.7*step(0.0001,e));
}

void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float d = length(p);
	vec3 c = mix(vec3(0.86,0.50,0.18),vec3(1.0,0.84,0.52),step(0.35,ton));
	ALBEDO = mix(c,vec3(1.0,0.95,0.80),0.8*step(0.86,ton)+0.30*(1.0-d));
	ALPHA = 1.0-smoothstep(0.55,0.95,d);
}
