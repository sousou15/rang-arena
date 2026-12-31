shader_type spatial;
// Matière commune des îlots : deux paliers d'ombre, taches peintes, hachures à l'encre.
render_mode specular_disabled, cull_back;
uniform float matiere = 1.0;   // force des taches et des hachures
uniform float brillant = 0.0;  // reflet net (or, métal, cristal)
uniform float lueur = 0.0;     // part de la couleur émise
uniform vec4 bas : source_color = vec4(0.10, 0.03, 0.20, 1.0); // teinte du bas de l'îlot
uniform float bas_force = 0.0;
uniform vec4 veine_c : source_color = vec4(1.0, .4, .1, 1.0);  // fissures lumineuses
uniform float veine = 0.0;
uniform vec4 strie_c : source_color = vec4(.3, .2, .1, 1.0);   // veines de bois ou de pierre
uniform float strie = 0.0;
uniform vec3 fibre = vec3(9.0, 1.2, 9.0);
varying vec3 pl;
float h3(vec3 p){ p = fract(p * vec3(.1031,.1030,.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p){ vec3 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
void vertex(){ pl = VERTEX; }
void fragment(){
	vec3 c = COLOR.rgb;
	float t = n3(pl * 5.0) * .6 + n3(pl * 13.0) * .4;
	c *= 1.0 + matiere * (smoothstep(.35, .62, t) - .55) * .34;
	if (strie > 0.0) {
		float w = n3(pl * fibre + n3(pl * 2.0) * 2.4);
		c = mix(c, strie_c.rgb, strie * smoothstep(.56, .62, w) * .75);
	}
	float s = n3(vec3((pl.x + pl.z) * 46.0 + pl.y * 20.0, pl.y * 5.0, (pl.z - pl.x) * 6.0));
	c *= 1.0 - matiere * .32 * smoothstep(.66, .74, s) * smoothstep(.45, .6, n3(pl * 3.1 + 7.0));
	c = mix(c, bas.rgb, bas_force * smoothstep(-.15, -1.7, pl.y));
	vec3 e = c * lueur;
	if (veine > 0.0) {
		float v = abs(n3(pl * 2.7 + 3.0) + .35 * n3(pl * 8.0) - .67);
		float k = (1.0 - smoothstep(.018, .032, v)) * smoothstep(.40, .55, n3(pl * 1.7 + 11.0));
		float g = (1.0 - smoothstep(.02, .12, v)) * smoothstep(.40, .55, n3(pl * 1.7 + 11.0));
		float pouls = .85 + .15 * sin(TIME * 1.6 + pl.x * 3.0);
		c = mix(c, veine_c.rgb, k * veine);
		e += veine_c.rgb * (k * 1.0 + g * .22) * veine * pouls;
	}
	ALBEDO = c;
	EMISSION = e;
	ROUGHNESS = 1.0;
}
void light(){
	float l = dot(NORMAL, LIGHT) * .5 + .5;
	float b = smoothstep(.50, .54, l) * .62 + smoothstep(.76, .80, l) * .38;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * b * .42;
	float r = max(dot(reflect(-LIGHT, NORMAL), VIEW), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * brillant * smoothstep(.80, .86, r) * .8;
}
