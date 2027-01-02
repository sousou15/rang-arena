shader_type spatial;
// Sable des îlots : rides qui avancent lentement, crêtes claires, creux chauds.
render_mode specular_disabled, cull_back;
uniform vec4 clair : source_color = vec4(.88, .68, .44, 1.0);
uniform vec4 creux : source_color = vec4(.60, .34, .20, 1.0);
uniform vec2 vent = vec2(.55, .18);
varying vec3 pl;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ pl = VERTEX; }
void fragment(){
	vec2 p = pl.xz;
	float g = n(p * 2.2) * 2.6 + n(p * 5.5 + 4.0) * .9;
	float r = sin(dot(p, normalize(vent)) * 21.0 + g * 3.0 - TIME * .55);
	float pente = smoothstep(-.35, .55, r) * (1.0 - smoothstep(.72, .98, r));
	vec3 c = mix(creux.rgb, clair.rgb, .48 + .34 * pente + .30 * (n(p * 3.0 + 9.0) - .5));
	// Filets de sable soufflés au ras du sol.
	float f = n(vec2(dot(p, normalize(vent)) * 2.0 - TIME * .8, dot(p, normalize(vec2(-vent.y, vent.x))) * 11.0 + g));
	c = mix(c, vec3(.97, .84, .60), smoothstep(.66, .80, f) * .75);
	c *= .94 + .12 * step(.5, h(floor(p * 90.0)));
	c = mix(c, creux.rgb * .8, smoothstep(.02, -.07, pl.y) * .5);
	ALBEDO = c; EMISSION = c * .04; ROUGHNESS = 1.0;
}
void light(){
	float l = dot(NORMAL, LIGHT) * .5 + .5;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (smoothstep(.50, .54, l) * .62 + smoothstep(.76, .80, l) * .38) * .42;
}
