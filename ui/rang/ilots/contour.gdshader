shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec4 encre : source_color = vec4(0.045, 0.012, 0.07, 1.0);
uniform float largeur = 0.012;
void vertex(){ VERTEX += NORMAL * largeur; }
void fragment(){ ALBEDO = encre.rgb; }
