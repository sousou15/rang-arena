shader_type spatial;
// Grand cercle au pinceau : poils visibles, couleurs de la palette, bout effiloché.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 a1 : source_color = vec4(.86, .16, .12, 1.0);
uniform vec4 a2 : source_color = vec4(1.0, .74, .12, 1.0);
uniform vec4 a3 : source_color = vec4(.36, .70, .24, 1.0);
uniform vec4 a4 : source_color = vec4(.12, .46, .86, 1.0);
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	vec2 u = (UV - .5) * 2.0; float r = length(u), a = atan(-u.x, u.y); // 0 en bas
	float t = a / TAU; if (t < 0.0) t += 1.0;                              // 0 → 1 le long du trait
	float w = mix(.20, .11, t) * (1.0 + .20 * sin(t * 9.0 + TIME * .35));
	float ax = .70 + .035 * sin(t * 13.0 - TIME * .4) - t * .05;
	float v = (r - ax) / w;
	float poil = n(vec2(t * 5.0 - TIME * .05, v * 9.0)) * .6 + n(vec2(t * 16.0 - TIME * .07, v * 24.0)) * .4;
	float plein = smoothstep(1.0, .80, abs(v) + (poil - .5) * .5);
	float sec = smoothstep(.34, .42, poil + (1.0 - t) * .32 - smoothstep(.80, 1.0, t) * .35 + .10);
	float bout = smoothstep(.0, .012, t + (poil - .5) * .05 - .03) * smoothstep(.985, .90, t + (poil - .5) * .16);
	float k = t * 3.4 + (poil - .5) * .7 + v * .22;
	vec3 c = mix(a1.rgb, a2.rgb, smoothstep(.55, .75, k)); c = mix(c, a3.rgb, smoothstep(1.55, 1.75, k)); c = mix(c, a4.rgb, smoothstep(2.45, 2.65, k));
	c *= .80 + .42 * smoothstep(.35, .65, poil); c = mix(c, c * .45, smoothstep(.74, .92, abs(v)));
	ALBEDO = c; ALPHA = plein * sec * bout * .97;
}
