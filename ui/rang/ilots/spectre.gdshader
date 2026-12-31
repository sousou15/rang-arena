shader_type spatial;
// Rayon blanc qui entre dans le prisme (point « foyer ») et ressort en arc-en-ciel.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 foyer = vec2(.24, .30);
uniform float ratio = 1.4;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	vec2 u = (UV - foyer) * vec2(ratio, 1.0); float r = length(u), a = atan(u.y, u.x);
	float t = (a + .06) / .62; // éventail
	float ond = (n(vec2(r * 5.0 - TIME * .6, a * 5.0)) - .5) * .05;
	float i = floor((t + ond) * 7.0);
	vec3 cs[7] = vec3[](vec3(1.,.30,.34), vec3(1.,.58,.22), vec3(1.,.90,.35), vec3(.38,.90,.48), vec3(.25,.85,.92), vec3(.32,.50,1.), vec3(.68,.38,.98));
	vec3 c = vec3(1.0); float al = 0.0;
	if (i >= 0.0 && i < 7.0 && u.x > 0.0) {
		c = cs[int(i)];
		c = mix(c, vec3(1.0), smoothstep(.30, .0, r) * .7 + .25 * smoothstep(.60, .66, n(vec2(a * 26.0, r * 2.5 - TIME * .5))));
		al = .70 * (1.0 - smoothstep(.35, 1.02, r));
	}
	vec2 d = normalize(vec2(-.80, -.60)); float l = dot(u, d); float e = abs(u.x * d.y - u.y * d.x);
	if (l > 0.0) { float w = 1.0 - smoothstep(.014, .020, e); al = max(al, w * .95 * (1.0 - smoothstep(.25, .42, l))); al = max(al, .35 * exp(-e * 40.0) * (1.0 - smoothstep(.2, .42, l))); }
	float bo = smoothstep(0.0, .06, UV.x) * smoothstep(1.0, .9, UV.x) * smoothstep(0.0, .06, UV.y) * smoothstep(1.0, .94, UV.y);
	ALBEDO = c; ALPHA = al * bo;
}
