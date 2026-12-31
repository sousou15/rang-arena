shader_type spatial;
// Bande de film : perforations, cadres et images qui défilent. UV.x suit la bande.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 bande : source_color = vec4(.10, .07, .09, 1.0);
uniform vec4 image : source_color = vec4(.20, .84, .80, 1.0);
uniform vec4 image2 : source_color = vec4(1.0, .56, .18, 1.0);
uniform float cadres = 26.0;
uniform float vitesse = .9;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a = .5, s = 0.0; for (int i = 0; i < 4; i++){ s += a * n(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
void fragment(){
	float s = UV.x * cadres - TIME * vitesse; float i = floor(s), x = fract(s), y = UV.y;
	vec3 c = bande.rgb; float al = 1.0;
	vec2 q = vec2(fract(s * 4.0) - .5, min(y, 1.0 - y) - .10);
	if (abs(q.x) < .27 && abs(q.y) < .045) al = 0.0;
	if (x > .08 && x < .92 && y > .21 && y < .79) {
		float k = h(vec2(i, 3.0)); vec3 b = mix(image.rgb, image2.rgb, step(.62, k));
		float yy = (y - .21) / .58; c = b * (.55 + .5 * yy);
		vec2 p = vec2((x - .5) * 1.4, yy - .45); // silhouettes simples
		if (k < .3) c = mix(c, vec3(1.0, .96, .8), 1.0 - smoothstep(.20, .22, length(p - vec2(.1, .1))));
		else if (k < .62) c = mix(c, bande.rgb, step(yy, .30 + .22 * sin(x * 9.0 + i)));
		else c = mix(c, bande.rgb, 1.0 - smoothstep(.17, .19, min(length(p - vec2(0., .12)), length(p * vec2(1., .55) + vec2(0., .14)))));
	}
	if (abs(y - .5) > .485) c = mix(c, image.rgb, .6);
	ALBEDO = c; ALPHA = al * smoothstep(0.0, .05, UV.x) * smoothstep(1.0, .95, UV.x);
}
