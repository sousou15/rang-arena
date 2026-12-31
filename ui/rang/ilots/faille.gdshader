shader_type spatial;
// Faille du Void : cœur noir, tourbillon violet, bord qui se déchire.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float force = 1.0;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	vec2 u = (UV - .5) * 2.0;
	float r = length(u), a = atan(u.y, u.x);
	// coordonnées en spirale, sans couture
	float tw = a + 2.6 * log(r + .08) - TIME * .22;
	vec2 d = vec2(cos(tw), sin(tw));
	float f = fbm(d * 2.2 + vec2(r * 2.4 + TIME * .13, 3.0));
	float g = fbm(d * 4.5 + vec2(9.0, r * 5.0 + TIME * .22));
	float bord = .66 + (fbm(vec2(cos(a), sin(a)) * 2.6 + TIME * .12) - .47) * .62;
	float e = r / bord;                       // 1 = bord déchiré
	float dedans = 1.0 - smoothstep(.97, 1.03, e);
	vec3 noir = vec3(.030, .006, .065), viol = vec3(.30, .07, .62), mauve = vec3(.66, .30, 1.0), clair = vec3(.96, .82, 1.0);
	vec3 c = mix(noir, viol, smoothstep(.40, .56, f) * smoothstep(.12, .75, e));
	c = mix(c, mauve, smoothstep(.55, .60, f + .10 * e) * smoothstep(.35, .9, e));
	c = mix(c, clair, smoothstep(.655, .68, g * .62 + f * .5) * smoothstep(.45, .85, e));
	c = mix(c, mauve, smoothstep(.86, .90, e));
	c = mix(c, clair, smoothstep(.93, .955, e) );
	// langues de fumée noire hors du bord
	float lang = fbm(d * 3.0 + vec2(r * 3.0 - TIME * .3, 5.0));
	float dehors = smoothstep(.46, .54, lang + (1.0 - e) * .55) * step(1.0, e) * (1.0 - smoothstep(.86, .99, r));
	vec3 fum = mix(vec3(.10, .02, .20), viol, smoothstep(.52, .56, lang));
	float hal = exp(-max(e - 1.0, 0.0) * 5.0) * .55 * (1.0 - smoothstep(.8, 1.0, r));
	vec3 col = mix(mix(viol * 1.3, fum, dehors), c, dedans);
	ALBEDO = col;
	ALPHA = clamp(max(dedans * .97, max(dehors * .85, hal)), 0.0, 1.0) * force;
}
