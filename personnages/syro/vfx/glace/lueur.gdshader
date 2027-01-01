// Lumière froide additive : perso = (naissance, vie, taille de départ, taille de fin).
// couleur.rgb = dérive, couleur.a = forme + graine : 0 flocon, 1 halo, 2 étoile, 3 point.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, world_vertex_coords, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 centre = vec3(0.0); // axe du tourbillon
uniform float rotation = 0.0;
uniform vec3 teinte = vec3(0.45,0.85,1.0);
varying float vie;
varying float forme;
varying float graine;

void vertex(){
	float a = t-INSTANCE_CUSTOM.x;
	vie = clamp(a/INSTANCE_CUSTOM.y,0.0,1.0);
	forme = floor(COLOR.a);
	graine = fract(COLOR.a);
	vec3 o = MODEL_MATRIX[3].xyz+COLOR.rgb*(1.0-exp(-1.4*max(a,0.0)))/1.4;
	if(rotation!=0.0){
		float g = rotation*a*(0.7+0.6*graine);
		vec2 q = o.xz-centre.xz;
		o.xz = centre.xz+vec2(q.x*cos(g)-q.y*sin(g),q.x*sin(g)+q.y*cos(g));
	}
	o.x += 0.05*sin(a*5.0+graine*40.0)*step(forme,0.5);
	float e = a<0.0||a>INSTANCE_CUSTOM.y ? 0.0 : mix(INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w,1.0-(1.0-vie)*(1.0-vie));
	float r = (forme<0.5?a*2.0:0.0)+graine*6.283*step(forme,0.5);
	vec2 c = UV-0.5;
	c = vec2(c.x*cos(r)-c.y*sin(r),c.x*sin(r)+c.y*cos(r));
	VERTEX = o+(INV_VIEW_MATRIX[0].xyz*c.x-INV_VIEW_MATRIX[1].xyz*c.y)*e;
}

void fragment(){
	vec2 p = (UV-0.5)*2.0;
	float d = length(p);
	float v;
	if(forme<0.5){ // flocon à six branches
		float s = 1.0472;
		float g = atan(p.y,p.x+0.00001);
		g = mod(g+s*0.5,s)-s*0.5;
		vec2 q = vec2(cos(g),abs(sin(g)))*d;
		float b = 1.0-smoothstep(0.045,0.11,q.y);
		for(int i=0;i<3;i++){
			float x = 0.30+0.20*float(i);
			vec2 w = q-vec2(x,0.0);
			float l = 0.26-0.06*float(i);
			float k = clamp(dot(w,vec2(0.64,0.77)),0.0,l);
			b = max(b,1.0-smoothstep(0.035,0.09,length(w-vec2(0.64,0.77)*k)));
		}
		v = b*(1.0-smoothstep(0.86,0.96,d))+0.35*exp(-d*d*6.0);
	}else if(forme<1.5){
		v = exp(-d*d*4.5)*(1.0-smoothstep(0.8,1.0,d));
	}else if(forme<2.5){
		v = exp(-abs(p.x*p.y)*55.0-d*2.6)*1.6*(1.0-smoothstep(0.85,1.0,d))+exp(-d*d*16.0);
	}else{
		v = 1.0-smoothstep(0.25,0.85,d);
	}
	float f = smoothstep(0.0,0.08,vie)*(1.0-smoothstep(0.55,1.0,vie));
	ALBEDO = mix(teinte,vec3(1.0),clamp(v*0.75,0.0,1.0))*v*f;
}
