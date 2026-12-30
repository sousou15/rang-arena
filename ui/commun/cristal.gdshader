shader_type canvas_item;
render_mode unshaded;

// Repère local du médaillon, indépendant du format et de la taille du salon.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float aa = max(fwidth(r), 0.001);
	vec3 azur = vec3(0.19, 0.64, 1.0);
	vec3 carmin = vec3(1.0, 0.23, 0.38);
	vec3 dorure = vec3(1.0, 0.78, 0.43);
	vec3 bord = mix(dorure, p.x < 0.0 ? azur : carmin, smoothstep(0.04, 0.88, abs(p.x)));
	float hauteur = sqrt(max(0.0, 1.0 - r*r));
	float lumiere = max(0.0, dot(vec3(p, hauteur), normalize(vec3(-0.56,-0.65,0.6))));
	vec3 fond = mix(vec3(0.065,0.02,0.09), vec3(0.27,0.095,0.2), lumiere);
	fond += bord * (0.43 * pow(min(1.0,r), 12.0) * abs(p.x));
	vec2 base = (p - vec2(0.0,0.92)) / vec2(0.44,0.18);
	fond += vec3(0.77,0.19,0.76) * exp(-dot(base,base));
	// Reflet courbe et diffus limité au quadrant supérieur gauche.
	float arc = (r - 0.80) / 0.087;
	float angle = (p.x - p.y - 0.12) / 0.54;
	float d = arc*arc + angle*angle;
	fond += vec3(1.0,0.89,0.86) * (0.74*exp(-2.2*d) + 0.23*(1.0-smoothstep(0.72,1.1,d)));
	vec3 rgb = mix(fond, bord, smoothstep(0.958-aa,0.958+aa,r));
	COLOR = vec4(rgb,1.0-smoothstep(1.0-aa,1.0,r));
}
