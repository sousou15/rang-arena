shader_type spatial;
// Ruban d'ombre qui monte. UV.y : 0 au sol, 1 en haut.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float phase = 0.0;
uniform float force = 1.0;
uniform vec4 fonce : source_color = vec4(.12, .02, .24, 1.0);
uniform vec4 vif : source_color = vec4(.62, .28, 1.0, 1.0);
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){
	float k = 1.0 - UV.y;
	VERTEX.x += sin(k * 5.0 - TIME * 1.1 + phase) * .11 * k;
	VERTEX.z += cos(k * 4.0 - TIME * .9 + phase * 1.7) * .06 * k;
}
void fragment(){
	float y = 1.0 - UV.y;
	float x = abs(UV.x - .5) * 2.0;
	float t = n(vec2(UV.x * 3.0 + phase, y * 5.0 - TIME * .7)) * .65 + n(vec2(UV.x * 7.0, y * 11.0 - TIME * 1.3 + phase)) * .35;
	float forme = 1.0 - x - y * .55 + (t - .5) * 1.0 - smoothstep(.13, .0, y) * .75;
	float a = smoothstep(.12, .20, forme) * smoothstep(0.0, .10, y) * (1.0 - smoothstep(.55, 1.0, y));
	float cr = smoothstep(.30, .22, forme);
	ALBEDO = mix(fonce.rgb, vif.rgb, max(cr, smoothstep(.62, .67, t) * .8));
	ALPHA = a * force;
}
