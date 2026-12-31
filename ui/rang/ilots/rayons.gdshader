shader_type spatial;
// Halo sacré : anneaux dorés et longs rayons qui tournent lentement.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 or : source_color = vec4(1.0, .76, .30, 1.0);
uniform vec4 clair : source_color = vec4(1.0, .96, .80, 1.0);
uniform float force = 1.0;
void fragment(){
	vec2 u = (UV - .5) * 2.0; float r = length(u), a = atan(u.y, u.x);
	float r1 = smoothstep(.55, .62, sin(a * 12.0 + TIME * .22) * .5 + .5) * (1.0 - smoothstep(.62, .96, r));
	float r2 = smoothstep(.72, .80, sin(a * 7.0 - TIME * .15 + 1.0) * .5 + .5) * (1.0 - smoothstep(.70, 1.0, r));
	float an = 1.0 - smoothstep(.016, .022, abs(r - .56));
	an = max(an, (1.0 - smoothstep(.006, .010, abs(r - .62))));
	float m = mod(a + TIME * .10, TAU / 16.0) - TAU / 32.0;
	float per = 1.0 - smoothstep(.020, .026, length(vec2(m * .62, r - .62)));
	float bandeau = smoothstep(.46, .47, r) * (1.0 - smoothstep(.54, .55, r)) * smoothstep(.35, .45, sin(a * 24.0 + TIME * .3));
	float fond = exp(-r * 2.6) * .85;
	float al = max(max(r1 * .80, r2 * .55), fond) * smoothstep(.0, .2, r + .2);
	al = max(al, bandeau * .55); al = max(al, max(an, per));
	ALBEDO = mix(or.rgb, clair.rgb, max(max(an * .55, per), smoothstep(.35, .0, r) * .7));
	ALPHA = clamp(al, 0.0, 1.0) * force * (1.0 - smoothstep(.93, 1.0, r));
}
