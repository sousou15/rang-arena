shader_type spatial;
// Aspiration du Siphon : bras liquides qui s'enroulent vers le centre.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 fonce : source_color = vec4(.24, .02, .20, 1.0);
uniform vec4 moyen : source_color = vec4(.92, .12, .58, 1.0);
uniform vec4 clair : source_color = vec4(1.0, .74, .92, 1.0);
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	vec2 u = (UV - .5) * 2.0; float r = length(u), a = atan(u.y, u.x);
	float k = a * 3.0 + 6.5 * log(r + .05) + TIME * 1.5;
	vec2 d = vec2(cos(a), sin(a));
	float b = sin(k) + (fbm(d * 2.5 + r * 3.0 + TIME * .2) - .47) * 1.5;
	float fin = sin(k * 2.0 + 1.2) + (n(d * 6.0 + r * 8.0) - .5) * 1.2;
	float bord = 1.0 - smoothstep(.68, .98, r + (fbm(d * 3.0 + TIME * .15) - .47) * .5);
	float bras = smoothstep(-.25, -.15, b);
	vec3 c = mix(fonce.rgb, moyen.rgb, smoothstep(.15, .25, b));
	c = mix(c, clair.rgb, smoothstep(.80, .90, b) * smoothstep(.0, .3, fin + .4));
	c = mix(c, fonce.rgb * .5, smoothstep(.30, .16, r));
	float al = max(bras * .95, smoothstep(.46, .30, r) * .9) * smoothstep(0.0, .25, bord);
	float gout = 1.0 - smoothstep(.10, .13, length(vec2(fract(k / TAU) - .5, (fract(r * 5.0 + TIME * .8) - .5) * .8)));
	c = mix(c, clair.rgb, gout * (1.0 - bras));
	ALBEDO = c; ALPHA = clamp(max(al, gout * .9 * bord), 0.0, 1.0);
}
