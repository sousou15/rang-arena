// Lumière chaude additive. perso = (naissance, vie, taille de départ, taille de fin),
// couleur.rgb = dérive, couleur.a = forme + graine : 0 halo, 1 étoile, 2 point.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, world_vertex_coords, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 teinte = vec3(1.0,0.78,0.50);
varying float vie;
varying float forme;
void vertex(){
	float a = t-INSTANCE_CUSTOM.x;
	vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	forme = floor(COLOR.a);
	vec3 o = MODEL_MATRIX[3].xyz+COLOR.rgb*(1.0-exp(-1.4*max(a,0.0)))/1.4;
	float e = a<0.0||a>INSTANCE_CUSTOM.y ? 0.0 : mix(INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w,1.0-(1.0-vie)*(1.0-vie));
	VERTEX = o+(INV_VIEW_MATRIX[0].xyz*(UV.x-0.5)-INV_VIEW_MATRIX[1].xyz*(UV.y-0.5))*e;
}
void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float d = length(p);
	float v;
	if(forme<0.5){v = exp(-d*d*4.5)*(1.0-smoothstep(0.8,1.0,d));}
	else if(forme<1.5){v = exp(-abs(p.x*p.y)*55.0-d*2.6)*1.6*(1.0-smoothstep(0.85,1.0,d))+exp(-d*d*16.0);}
	else{v = 1.0-smoothstep(0.25,0.85,d);}
	float f = smoothstep(0.0,0.08,vie)*(1.0-smoothstep(0.55,1.0,vie));
	ALBEDO = mix(teinte,vec3(1.0,0.95,0.82),clamp(v*0.75,0.0,1.0))*v*f*0.55;
}
