shader_type spatial;
// Aurore de Syro : rideaux de lumière froide qui ondulent derrière lui.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 clair : source_color = vec4(.80, .97, 1.0, 1.0);
uniform vec4 moyen : source_color = vec4(.30, .74, .95, 1.0);
uniform vec4 haut : source_color = vec4(.36, .34, .80, 1.0);
uniform float force = 1.0;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){
	float x = UV.x, y = 1.0 - UV.y; vec3 c = haut.rgb; float al = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i), t = TIME * (.10 + .03 * k);
		float pied = .30 + .15 * k + .13 * sin(x * (5.0 + k) + k * 2.1 + t * 3.0) + .06 * sin(x * 13.0 - t * 5.0 + k);
		float d = y - pied, l = .62 - .08 * k;
		float raie = .62 + .38 * smoothstep(.30, .70, n(vec2(x * (26.0 + 7.0 * k) + sin(y * 3.0 + t * 4.0) * .8, t * 3.0 + k * 9.0)));
		float a = smoothstep(.0, .018, d) * pow(clamp(1.0 - d / l, 0.0, 1.0), .75) * raie;
		vec3 r = mix(moyen.rgb, haut.rgb, smoothstep(.05, l * .8, d));
		r = mix(r, clair.rgb, 1.0 - smoothstep(.018, .05, d));
		c = mix(c, r, clamp(a * 1.6, 0.0, 1.0)); al = max(al, a);
	}
	vec2 u = (UV - .5) * 2.0;
	ALBEDO = c; ALPHA = al * force * (1.0 - smoothstep(.62, 1.0, abs(u.x))) * (1.0 - smoothstep(.75, 1.0, abs(u.y)));
}
