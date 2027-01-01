// Sillage givré de la lame : UV.x = âge (0 neuf, 1 effacé), UV.y = du manche à la pointe.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float hasard(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float bruit(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hasard(i),hasard(i+vec2(1,0)),f.x),mix(hasard(i+vec2(0,1)),hasard(i+vec2(1,1)),f.x),f.y);}
void fragment(){
	float y = UV.y;
	float n = bruit(vec2(UV.x*3.0,y*13.0));
	float a = smoothstep(UV.x*0.95,UV.x*0.95+0.12,y*0.75+n*0.35)*(1.0-smoothstep(0.75,1.0,UV.x));
	float l = y*0.9+n*0.35-UV.x*0.55;
	vec3 c = mix(vec3(0.05,0.34,0.76),vec3(0.35,0.84,1.0),smoothstep(0.20,0.42,l));
	c = mix(c,vec3(1.0),smoothstep(0.66,0.82,l));
	ALBEDO = c;
	ALPHA = a*mix(0.55,0.96,smoothstep(0.3,0.9,y));
}
