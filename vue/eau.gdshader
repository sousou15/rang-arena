shader_type spatial;

uniform vec4 couleur_profonde : source_color = vec4(0.42, 0.22, 0.7, 1.0);
uniform vec4 couleur_claire : source_color = vec4(0.85, 0.6, 1.0, 1.0);
uniform sampler2D bruit : repeat_enable;
uniform float vitesse = 0.05;
uniform float echelle = 0.35;
uniform float lueur = 0.6;

varying vec3 position_monde;


void vertex() {
	position_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	vec2 uv = position_monde.xz * echelle;
	float a = texture(bruit, uv + vec2(TIME * vitesse, TIME * vitesse * 0.6)).r;
	float b = texture(bruit, uv * 1.7 - vec2(TIME * vitesse * 0.8, TIME * vitesse * 0.3)).r;
	float vague = smoothstep(0.35, 0.75, (a + b) * 0.5);
	vec3 couleur = mix(couleur_profonde.rgb, couleur_claire.rgb, vague);
	ALBEDO = couleur;
	EMISSION = couleur * lueur;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}