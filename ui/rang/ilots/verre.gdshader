shader_type spatial;
// Vitrail et bulles : couleur du sommet, bord marqué, reflet qui balaie.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float opacite = .72;
uniform float bulle = 0.0;
varying vec3 pl;
varying vec3 vm;
void vertex(){ pl = VERTEX; vm = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 c = COLOR.rgb; float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float s = smoothstep(.93, .97, sin((vm.x * 1.0 + vm.y * 1.4) * 2.2 - TIME * .9));
	float a = opacite;
	if (bulle > .5) { a = mix(.95, .18, smoothstep(.25, .6, f)); c = mix(c * .7, c, smoothstep(.2, .6, f)); a = max(a, step(.965, dot(normalize(NORMAL), normalize(vec3(-.5, .6, .7)))) * .95); c = mix(c, vec3(1.0), step(.965, dot(normalize(NORMAL), normalize(vec3(-.5, .6, .7))))); }
	else { c = mix(c, vec3(1.0), s * .55); }
	ALBEDO = c; ALPHA = a;
}
