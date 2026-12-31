shader_type spatial;
// Brume basse en anneau : dense au bord, vide au centre.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float sens = 1.0;
uniform float r_int = .45;
uniform vec4 clair : source_color = vec4(.60, .34, .95, 1.0);
uniform vec4 fonce : source_color = vec4(.19, .05, .36, 1.0);
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	vec2 u = (UV - .5) * 2.0; float r = length(u), an = TIME * .10 * sens + r * 1.4 * sens;
	u = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * u;
	float f = fbm(u * 3.2 + vec2(0.0, TIME * .07));
	float a = smoothstep(.43, .60, f) * smoothstep(r_int, r_int + .3, r) * (1.0 - smoothstep(.82, 1.0, r));
	ALBEDO = mix(fonce.rgb, clair.rgb, smoothstep(.52, .62, f));
	ALPHA = a * .62;
}
