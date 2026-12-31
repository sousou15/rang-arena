shader_type spatial;
// Flamme peinte. « anneau » : bande de feu qui suit le bord de l'îlot.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float anneau = 0.0;
uniform float face = 1.0;      // 1 : se tourne vers la caméra
uniform float phase = 0.0;
uniform float vitesse = 1.0;
uniform float force = 1.0;
uniform float detail = 1.0;   // plus de langues pour les grands feux
uniform float chaleur = 1.0;  // moins de 1 : flamme plus sombre, cœur moins blanc
uniform vec4 c1 : source_color = vec4(.50, .05, .02, 1.0);
uniform vec4 c2 : source_color = vec4(.98, .32, .04, 1.0);
uniform vec4 c3 : source_color = vec4(1.0, .74, .16, 1.0);
uniform vec4 c4 : source_color = vec4(1.0, .97, .78, 1.0);
varying vec3 pl;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void vertex(){ pl = VERTEX;
	if (face > .5) { vec3 a = normalize(vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z));
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(a.z, 0.0, -a.x, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(a, 0.0), MODEL_MATRIX[3]); } }
void fragment(){
	float y = 1.0 - UV.y, t = TIME * vitesse; float f;
	if (anneau > .5) {
		vec2 q = vec2(atan(pl.z, pl.x) * 4.5, y * 1.6 - t * .9);
		float u = fbm(q * vec2(1.4, 1.0) + pl.xz * .7);
		f = .62 - y * 1.05 + (u - .47) * 2.6 * (.35 + y) - .42 * smoothstep(-.2, .8, sin(atan(pl.z, pl.x)));
	} else {
		float x = (UV.x - .5) * 2.0 + sin(y * 4.0 - t * 3.0 + phase) * .16 * y;
		float l = .92 * pow(max(1.0 - y, 0.0), .75) * smoothstep(-.12, .22, y);
		f = 1.0 - abs(x) / max(l, .001) + (fbm(vec2(x * 2.2 + phase * 3.0, y * 2.6 / sqrt(detail) - t * 1.7) * detail) - .45) * (1.6 + .5 * detail) * (.25 + y * (.6 + .4 * detail));
	}
	float g = f * chaleur;
	vec3 c = mix(c1.rgb, c2.rgb, smoothstep(.12, .16, g));
	c = mix(c, c3.rgb, smoothstep(.42, .46, g)); c = mix(c, c4.rgb, smoothstep(.74, .78, g));
	ALBEDO = c;
	ALPHA = smoothstep(0.0, .05, f) * smoothstep(0.0, .04, y) * force;
}
