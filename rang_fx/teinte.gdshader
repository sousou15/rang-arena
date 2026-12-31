shader_type spatial;
render_mode cull_disabled;
uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D zones : filter_nearest, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D matiere : filter_linear_mipmap;
uniform float braise = 0.0; // 0 = éteint, 1 = marques incandescentes (canal vert de zones)
uniform vec4 color_1 : source_color = vec4(1.0);
uniform vec4 color_2 : source_color = vec4(1.0);
uniform vec4 color_3 : source_color = vec4(1.0);
uniform vec4 color_4 : source_color = vec4(1.0);
uniform vec4 color_5 : source_color = vec4(1.0);

void fragment(){
 vec3 raw = texture(base,UV).rgb;
 int id = int(round(texture(zones,UV).r*5.0));
 vec3 c = vec3(1.0);
 if(id==1){c=color_1.rgb;}
 else if(id==2){c=color_2.rgb;}
 else if(id==3){c=color_3.rgb;}
 else if(id==4){c=color_4.rgb;}
 else if(id==5){c=color_5.rgb;}
 float value = max(max(raw.r,raw.g),raw.b);
 // Blanc pur (#FFFFFF) = couleur d'origine. Les teintes claires gardent le
 // relief de la texture sans virer au gris (v0.8.3).
 float ombre = 0.075+1.12*sqrt(value);
 float clair = min(c.r,min(c.g,c.b));
 ombre = mix(ombre, 0.72+0.3*sqrt(value), clair*clair);
 ALBEDO = clair>0.9999 ? raw : c*ombre;
 if(braise>0.0){
  float m = braise*texture(zones,UV).g;
  ALBEDO *= 1.0-0.7*m;
  EMISSION = m*mix(vec3(1.0,0.10,0.01),vec3(1.7,0.52,0.06),smoothstep(0.35,1.0,value))*1.3;
 }
 vec3 orm = texture(matiere,UV).rgb;
 METALLIC = orm.b;
 ROUGHNESS = orm.g;
 NORMAL_MAP = texture(relief,UV).rgb;
}
