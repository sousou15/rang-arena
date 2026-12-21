shader_type canvas_item;

uniform float niveau : hint_range(0.0, 1.0) = 1.0;
uniform vec2 taille_px = vec2(820.0, 931.0);
uniform vec2 centre_px = vec2(403.0, 565.0);
uniform float rayon_px = 280.0;
uniform float haut_px = 325.0;
uniform vec4 couleur_liquide : source_color = vec4(0.8, 0.15, 0.9, 1.0);
uniform vec4 couleur_clair : source_color = vec4(0.95, 0.45, 1.0, 1.0);
uniform vec4 couleur_vide : source_color = vec4(0.3, 0.3, 0.34, 0.6);
uniform sampler2D bruit : repeat_enable, filter_linear;

void fragment() {
	vec2 p = UV * taille_px;
	if (distance(p, centre_px) > rayon_px || p.y < haut_px) {
		COLOR = vec4(0.0);
	} else {
		float bas = centre_px.y + rayon_px;
		float surface = mix(bas, haut_px - 12.0, niveau);
		float amplitude = smoothstep(0.0, 0.08, niveau)
			* (1.0 - smoothstep(0.92, 1.0, niveau));
		surface += (
			sin(p.x * 0.03 + TIME * 2.0) * 7.0
			+ sin(p.x * 0.017 - TIME * 1.3) * 5.0
		) * amplitude;
		if (p.y > surface) {
			float n = texture(bruit, p / taille_px + vec2(TIME * 0.03, TIME * 0.015)).r;
			vec3 c = mix(couleur_liquide.rgb, couleur_clair.rgb, n);
			float profondeur = clamp((p.y - surface) / (rayon_px * 2.0), 0.0, 1.0);
			c *= 1.0 - 0.25 * profondeur;
			float ecume = smoothstep(8.0, 0.0, p.y - surface);
			c = mix(c, vec3(1.0, 0.85, 1.0), ecume * 0.6);
			COLOR = vec4(c, 1.0);
		} else {
			COLOR = couleur_vide;
		}
	}
}