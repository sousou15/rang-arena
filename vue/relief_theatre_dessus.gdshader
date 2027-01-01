shader_type spatial;
// Dessus d'un relief du Grand Théâtre : dégradé de bois rouge, filet de laiton
// intérieur (91 %), arête sombre et motif doré posé à plat, tourné vers la
// caméra (droit à l'écran, aplati comme dans la maquette).
render_mode unshaded, cull_disabled;

uniform sampler2D motif : source_color, filter_linear_mipmap, repeat_disable;
uniform float sin_elevation = 0.52;
// Largeur à l'écran de l'image du motif (256 px), en unités du monde.
uniform float largeur_motif = 0.86;
uniform float aplatissement = 0.67;

const vec3 HAUT = vec3(0.714, 0.337, 0.192);   // #b65631
const vec3 BAS = vec3(0.447, 0.145, 0.208);    // #722535
const vec3 ARETE = vec3(0.298, 0.078, 0.149);  // #4c1426
const vec3 LAITON = vec3(1.0, 0.725, 0.341);   // #ffb957

void fragment() {
	vec2 uv = UV;
	// Repère de l'écran : x vers la droite, y vers le bas.
	float droite = (uv.x - uv.y + 1.0) * 0.5;
	float bas = (uv.x + uv.y) * 0.5;
	float t = clamp((0.35 * droite + bas) / 1.35, 0.0, 1.0);
	vec3 c = mix(HAUT, BAS, t);
	float ecart = max(abs(uv.x - 0.5), abs(uv.y - 0.5));
	float large = fwidth(ecart);
	c = mix(c, LAITON, (1.0 - smoothstep(0.0, 0.006 + large, abs(ecart - 0.455))) * 0.95);
	c = mix(c, ARETE, smoothstep(0.5 - 0.012 - large, 0.5 - 0.004, ecart));
	vec2 ecran = vec2(uv.x - uv.y, (uv.x + uv.y - 1.0) * sin_elevation) / sqrt(2.0);
	vec2 m = vec2(0.5) + vec2(ecran.x, ecran.y / aplatissement) / largeur_motif;
	if (all(greaterThanEqual(m, vec2(0.0))) && all(lessThanEqual(m, vec2(1.0)))) {
		vec4 d = texture(motif, m);
		c = mix(c, d.rgb, d.a);
	}
	ALBEDO = c;
}
