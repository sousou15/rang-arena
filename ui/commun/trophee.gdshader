shader_type canvas_item;
uniform bool doree = true;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (!doree) {
		c.rgb = dot(c.rgb,vec3(0.30,0.59,0.11))*vec3(0.86,0.72,1.0);
	}
	float r = length((UV - vec2(0.5))*2.0);
	c.a *= 1.0 - smoothstep(0.69,1.0,r);
	COLOR = c;
}
