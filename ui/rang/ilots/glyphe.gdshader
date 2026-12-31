shader_type spatial;
// Glyphes de Kinnik peints au sol. genre 0 spirale rouge, 1 ondes bleues, 2 soleil floral.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform int genre = 0;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	vec2 u = (UV - .5) * 2.0; float r = length(u), a = atan(u.y, u.x); vec2 d = vec2(cos(a), sin(a));
	float g = fbm(u * 4.0 + float(genre) * 9.0), dis = 1.0 - smoothstep(.86, .90, r + (g - .47) * .28); float m; vec3 c1, c2, f;
	if (genre == 0) { float s = sin(a * 1.0 - r * 15.0 + TIME * 1.1 + (g - .5) * 2.0); m = smoothstep(-.15, .05, s); f = vec3(.42,.03,.06); c1 = vec3(.90,.13,.12); c2 = vec3(1.,.50,.30); }
	else if (genre == 1) { float s = sin(u.y * 15.0 + sin(u.x * 6.0 + TIME * 1.2) * 1.5 + (g - .5) * 2.0 - TIME * .5); m = smoothstep(-.1, .1, s); f = vec3(.04,.14,.46); c1 = vec3(.10,.42,.90); c2 = vec3(.55,.88,1.); }
	else { float p = .50 + .24 * abs(sin(a * 4.0 + TIME * .3)); m = 1.0 - smoothstep(p - .02, p + .02, r); m = max(m * smoothstep(.27, .30, r), 1.0 - smoothstep(.21, .24, r)); f = vec3(.62,.28,.03); c1 = vec3(1.,.74,.10); c2 = vec3(1.,.95,.55); }
	vec3 c = mix(f, c1, m); c = mix(c, c2, m * smoothstep(.56, .62, g));
	ALBEDO = c; ALPHA = dis * .96;
}
