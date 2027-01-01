shader_type spatial;
// Cantons d'un relief du Grand Théâtre : teinte par face (couleur de sommet),
// arêtes assombries et deux rivets de laiton à mi-hauteur.
render_mode unshaded, cull_disabled;

uniform float hauteur = 0.26;

const vec3 ARETE = vec3(0.298, 0.078, 0.149);  // #4c1426
const vec3 RIVET = vec3(1.0, 0.757, 0.369);    // #ffc15e
const vec3 BORD_RIVET = vec3(0.388, 0.125, 0.133); // #632022

void fragment() {
	vec3 c = COLOR.rgb;
	float haut = (1.0 - UV.y) * hauteur;
	float bas = UV.y * hauteur;
	float arete = min(haut, bas);
	c = mix(ARETE, c, smoothstep(0.004, 0.012, arete));
	for (int k = 0; k < 2; k++) {
		float u = k == 0 ? 0.2 : 0.8;
		float d = length(vec2(UV.x - u, (UV.y - 0.5) * hauteur));
		float w = fwidth(d);
		c = mix(c, BORD_RIVET, 1.0 - smoothstep(0.034, 0.034 + w, d));
		c = mix(c, RIVET, 1.0 - smoothstep(0.024, 0.024 + w, d));
	}
	ALBEDO = c;
}
