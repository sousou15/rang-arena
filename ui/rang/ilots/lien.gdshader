shader_type spatial;
// Fil de lumière entre deux âmes : une impulsion le parcourt.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 couleur : source_color = vec4(1.0, .80, .34, 1.0);
uniform float phase = 0.0;
void fragment(){
	float y = abs(UV.y - .5) * 2.0, p = pow(max(0.0, sin(UV.x * 6.0 - TIME * 1.6 + phase)), 6.0);
	float a = (1.0 - smoothstep(.22, .34, y)) + (1.0 - y) * .35 + p * (1.0 - smoothstep(.5, .9, y));
	ALBEDO = mix(couleur.rgb, vec3(1.0, .98, .88), max(p, 1.0 - smoothstep(.0, .2, y))); ALPHA = clamp(a, 0.0, 1.0) * smoothstep(0.0, .08, UV.x) * smoothstep(1.0, .92, UV.x);
}
