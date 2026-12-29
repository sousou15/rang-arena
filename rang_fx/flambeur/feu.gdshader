shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 local_pos;
uniform float portee = 0.0;
void vertex(){
 local_pos=VERTEX;
 // Garder le poignet fixe et étirer seulement le lien vers la case visée.
 if(portee>0.0){
  float lien=smoothstep(.35,1.79,VERTEX.z);
  VERTEX.x*=1.0-lien;
  VERTEX.z+=(portee-1.79)*lien;
 }
}
float hashv(vec3 p){
 p=fract(p*vec3(.1031,.103,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float grain(vec3 p){
 vec3 i=floor(p),u=fract(p);
 u=u*u*(3.0-2.0*u);
 return mix(mix(mix(hashv(i),hashv(i+vec3(1,0,0)),u.x),mix(hashv(i+vec3(0,1,0)),hashv(i+vec3(1,1,0)),u.x),u.y),
 mix(mix(hashv(i+vec3(0,0,1)),hashv(i+vec3(1,0,1)),u.x),mix(hashv(i+vec3(0,1,1)),hashv(i+vec3(1,1,1)),u.x),u.y),u.z);
}
void fragment(){
 vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
 vec3 n=face*inversesqrt(max(dot(face,face),1e-20));
 float v=.64*grain(local_pos*6.0)+.36*grain(local_pos*15.0)-.26*(1.0-abs(dot(n,VIEW)));
 vec3 radiance=16.0*COLOR.rgb*COLOR.rgb*mix(vec3(.09,.025,.02),vec3(.96,.85,.67),smoothstep(.10,.71,v));
 // Unshaded uses ALBEDO directly. Decode the baked intensity only once.
 // Keep bright tips above 1.0 for glow while preserving the reds in LDR.
 vec3 fire=radiance/(vec3(1.0)+0.64*radiance);
 ALBEDO=OUTPUT_IS_SRGB ? pow(fire,vec3(1.0/2.2)) : fire;
}
