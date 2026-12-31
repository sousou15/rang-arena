shader_type spatial;
// Cône de lumière du projecteur, UV.y 1 = lampe, 0 = bout du faisceau.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 couleur : source_color = vec4(.40, .98, .94, 1.0);
uniform float force = .55;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	float y = 1.0 - UV.y, l = mix(.10, 1.0, y), x = abs(UV.x - .5) * 2.0 / l;
	float a = (1.0 - smoothstep(.80, 1.0, x)) * (1.0 - smoothstep(.25, 1.0, y));
	float p = smoothstep(.86, .92, n(UV * vec2(46., 80.) + vec2(TIME * .6, -TIME * 1.2)));
	a *= .55 + .45 * smoothstep(.55, .0, x); a += p * .5 * a;
	ALBEDO = mix(couleur.rgb, vec3(1.0), smoothstep(.35, .0, y) * .6 + p * .3); ALPHA = clamp(a * force, 0.0, 1.0);
}
