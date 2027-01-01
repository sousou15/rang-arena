shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Skins des glyphes et des pièges. Un seul plan par zone, posé juste au-dessus des dalles.
// Glyphes : un voile léger et un tracé à la taille de la zone (`rayon`), jamais d'aplat opaque.
// `cases` : canal R = case marquée (PM, chemin, portée…), canal G = case de la zone.
// Sur une case marquée, tout s'allège encore : la couleur du plateau reste lisible.
uniform int motif = 1;            // 1 spirale, 2 ondes, 3 soleil, 4 nature morte ; ajouter un skin = ajouter une branche
uniform float cote = 3.0;         // côté du plan, en cases
uniform float rayon = 1.0;        // rayon du losange, en cases
uniform vec2 centre = vec2(0.0);  // case visée, depuis le milieu du plan, en cases
uniform float opacite = 1.0;      // glyphes : baisser pour plus de transparence
uniform sampler2D cases : filter_nearest, repeat_disable;
uniform float pose = 1.0;         // 0 rien, 1 entièrement peint
uniform float depart = 0.0;       // 1 = effacé
uniform float eclat = 0.0;        // sursaut de lumière (Chef-d'œuvre)
uniform float graine = 0.0;

const float TOUR = 6.283185;
const float CERNE = .055;         // liseré sombre autour des traits, en cases

float hash21(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float mist(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);}
float cloud(vec2 p){mat2 m=mat2(vec2(1.7,1.13),vec2(-1.13,1.7));return .56*mist(p)+.28*mist(m*p)+.16*mist(m*m*p);}
float fall(float a,float b,float v){return 1.0-smoothstep(a,b,v);}
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
vec4 sobre(vec4 a,vec4 b){return vec4(b.rgb*(1.0-a.a)+a.rgb,a.a+b.a*(1.0-a.a));}
vec3 rampe(float l,vec3 a,vec3 b,vec3 c){return l<.5?mix(a,b,smoothstep(.06,.34,l)):mix(b,c,smoothstep(.62,.92,l));}

vec4 petales(vec2 u,float R,float n,float dec,vec3 A,vec3 B,vec3 C){
 float r=length(u);float a=atan(u.y,u.x)/6.28318*n+dec;float x=(fract(a)-.5)*6.28318/n*r;float t=r/R;if(t>1.0){return vec4(0.0);}float w=.38*6.28318/n*R*pow(max(0.0,sin(3.14159*pow(t,1.35))),.7);float f=w-abs(x);float m=smoothstep(.0,.018,f);if(m<=0.0){return vec4(0.0);}
 float l=.34+.26*t+.10*step(0.0,x);l=mix(l,.10,fall(.006,.020,abs(x))*step(t,.72));l=mix(l,.95,smoothstep(.70,.95,t)*.8);l=mix(.0,l,smoothstep(.012,.045,f));return vec4(rampe(l,A,B,C),1.0)*m;
}
vec4 hojita(vec2 v,float s){float x=v.x/s;if(x<0.0||x>1.0){return vec4(0.0);}float w=.31*sin(3.14159*pow(x,.75));float y=v.y/s;float f=w-abs(y);float m=smoothstep(0.0,.03,f);float l=mix(.30,.60,step(0.0,y));l=mix(.0,l,smoothstep(.02,.07,f));l=mix(l,.92,fall(.012,.035,abs(y))*step(x,.86));return vec4(rampe(l,vec3(.02,.09,.012),vec3(.16,.38,.04),vec3(.62,.86,.24)),1.0)*m;}
// Nature morte : une toile encadrée où dort une fleur à dents ; seule ton équipe la voit
vec4 toile(vec2 q,float t){
 vec2 a=abs(q);float d=max(a.x,a.y);vec4 o=vec4(0.0);float n=cloud(q*7.0+graine);
 vec3 fo=mix(vec3(.030,.010,.055),vec3(.17,.050,.21),smoothstep(.25,.8,n+.25-length(q)));o=vec4(fo,1.0)*fall(.395,.40,d)*.94;
 float ab=.5+.5*sin(t*1.5);for(int i=0;i<5;i++){float z=float(i);float g=z*1.2566+.35+.06*sin(t+z);o=sobre(hojita(spin(g)*q-vec2(.05,0.0),.36),o);}
 float r=length(q);float an=atan(q.y,q.x);o=sobre(petales(spin(.15*sin(t*.8))*q,.30,7.0,.0,vec3(.12,.012,.12),vec3(.62,.10,.44),vec3(1.0,.62,.86)),o);
 float R=.135+.018*ab;float di=.5+.5*cos(an*14.0);float bo=R-.045*di;o=sobre(vec4(vec3(.96,.88,.70),1.0)*fall(R-.004,R+.004,r),o);o=sobre(vec4(mix(vec3(.10,.0,.02),vec3(.55,.03,.06),fall(.0,.09,r)),1.0)*fall(bo-.006,bo+.002,r),o);
 float ma=smoothstep(.385,.395,d)*fall(.465,.475,d);if(ma>0.0){float bord=min(d-.385,.472-d);bool h=a.y>a.x;float ve=mist(h?vec2(q.x*5.0,q.y*46.0):vec2(q.y*5.0,q.x*46.0));float l=.36+.5*(ve-.4)+.25*step(0.0,h?-q.y:-q.x)*.6;l=mix(l,.0,fall(.0,.012,bord));l=mix(l,.0,fall(.0,.010,abs(a.x-a.y))*.8);l=mix(l,.95,fall(.004,.012,abs(d-.428)));o=sobre(vec4(rampe(l,vec3(.10,.028,.008),vec3(.56,.25,.045),vec3(1.0,.80,.36)),1.0)*ma,o);}
 return o;
}
// ── Glyphes ── toutes les longueurs sont en cases : les traits gardent leur épaisseur quel que soit le rayon.
// Un trait : x = cœur clair, y = cerne sombre. `a` = taille d'un pixel.
vec2 trait_de(float d,float e,float a){d=abs(d);return vec2(1.0-smoothstep(e-a,e+a,d),1.0-smoothstep(e+CERNE-a,e+CERNE+a,d));}
float seg(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));}
// une rune : une hampe et deux traits tirés au sort
float rune(vec2 v,float h){
 float d=seg(v,vec2(0.0,-.34),vec2(0.0,.34));float k=fract(h*7.13);float j=fract(h*13.7);
 if(k<.33){d=min(d,seg(v,vec2(0.0,.34),vec2(.26,.08)));}else if(k<.66){d=min(d,seg(v,vec2(-.24,.10),vec2(.24,.10)));}else{d=min(d,seg(v,vec2(-.26,.34),vec2(0.0,.04)));}
 if(j<.33){d=min(d,seg(v,vec2(0.0,-.02),vec2(.25,-.30)));}else if(j<.66){d=min(d,seg(v,vec2(0.0,-.34),vec2(-.25,-.12)));}else{d=min(d,abs(length(v-vec2(.17,-.17))-.09));}
 return d;
}
// x : cœur des traits, y : cerne, z : petit aplat (pétales)
vec3 glyphe(vec2 p,float t,float a){
 float H=rayon+.5;float r=length(p);float an=atan(p.y,p.x);vec2 l=vec2(0.0);float aplat=0.0;
 float rc=(motif==1?.665:motif==2?.60:.63)*H;
 // anneau de runes ; trop petit pour être lu sous le rayon 2, il laisse la place au motif
 bool runes=rayon>1.5;float bande=runes?min(.46,rc*.24):.13;float ri=rc-bande;
 l=max(l,trait_de(r-rc,.045,a));l=max(l,trait_de(r-ri,.030,a));
 if(runes&&r>ri&&r<rc){
  float m=rc-bande*.5;float N=floor(TOUR*m/(bande*1.05));float c=(an+t*.07*(motif==2?-1.0:1.0))/TOUR*N;vec2 v=vec2((fract(c)-.5)*1.05,(r-m)/bande);
  l=max(l,trait_de(rune(v*1.18,hash21(vec2(mod(floor(c),N),float(motif)*3.0+graine)))*bande,.030,a));
 }
 // un losange dans chacune des quatre pointes
 vec2 q=abs(p);float ht=(H-rc)*.36;float lo=abs(max(q.x,q.y)-(rc+H)*.5-.05)/ht+min(q.x,q.y)/(ht*.55);
 l=max(l,trait_de((lo-1.0)*ht*.45,.032,a));l=max(l,trait_de(max(0.0,lo-.38)*ht*.45,.0,a));
 float fin=fall(ri-.24,ri-.08,r);
 if(motif==1){ // spirale à deux bras, plus large au cœur
  float e=ri/2.45;float w=r/e-an*2.0/TOUR+t*.16;float d=abs(fract(w)-.5)*e;float n=mist(p*3.0+graine);
  l=max(l,trait_de(d,mix(.19,.07,clamp(r/ri,0.0,1.0))*min(1.0,ri/2.0)*(.75+.5*n),a)*fin*smoothstep(.10,.22,r));
  l=max(l,trait_de(max(0.0,r-.15*min(1.0,ri)),.0,a));
 }else if(motif==2){ // vagues qui s'éloignent
  float e=ri/3.0;float w=(r+.075*min(1.0,e)*sin(an*10.0+t*.9)*smoothstep(.5,1.4,r))/e-t*.22;float k=floor(w);
  float creux=smoothstep(.20,.32,mist(vec2(cos(an),sin(an))*1.5+k*3.7));float entre=fin*smoothstep(.10,.28,r);
  l=max(l,trait_de(abs(fract(w)-.5)*e,.075*min(1.0,ri/1.6),a)*creux*entre);
  l=max(l,.55*trait_de(abs(fract(w+.16)-.5)*e,.024,a)*entre);
 }else{ // soleil à douze rayons
  float rs=ri*.34;l=max(l,trait_de(r-rs,.045,a));l=max(l,trait_de(r-rs*.58,.026,a));l=max(l,trait_de(max(0.0,r-rs*.24),.0,a));
  for(int i=0;i<2;i++){
   float R1=ri*(i==0?.94:.78);float x=(fract((an+t*.05)/TOUR*12.0+float(i)*.5)-.5)*TOUR/12.0*r;
   if(r>rs+.02&&r<R1){float f=abs(x)-.186*ri*pow(max(0.0,sin(3.14159*pow((r-rs)/(R1-rs),.8))),.8);l=max(l,trait_de(f,i==0?.038:.026,a)*(i==0?1.0:.7));if(i==0){aplat=step(f,0.0)*.10;}}
  }
 }
 return vec3(l,aplat);
}
vec4 peindre_glyphe(vec2 p,float d,float t,float a,out vec3 vif){
 vec3 voile;vec3 clair;vec3 sombre;
 if(motif==1){voile=vec3(.62,.0,.03);clair=vec3(1.0,.36,.30);sombre=vec3(.20,.0,.015);}
 else if(motif==2){voile=vec3(.01,.17,.62);clair=vec3(.45,.86,1.0);sombre=vec3(.0,.035,.16);}
 else{voile=vec3(.95,.60,.02);clair=vec3(1.0,.88,.34);sombre=vec3(.22,.085,.0);}
 vif=clair;vec3 g=glyphe(p,t,a);
 // voile un peu plus dense le long du bord, puis cerne et cœur des traits
 vec4 o=vec4(voile,1.0)*(.15+.14*fall(.0,.55,d)+g.z)*opacite;
 o=sobre(vec4(sombre,1.0)*g.y*.40*opacite,o);o=sobre(vec4(clair,1.0)*g.x*.66*opacite,o);
 // contour net des cases touchées
 o=sobre(vec4(sombre,1.0)*fall(.11,.125,d)*.60,o);o=sobre(vec4(clair,1.0)*smoothstep(.012,.022,d)*fall(.075,.088,d)*.92,o);
 // la pose part du centre, avec un front lumineux
 float m=length(p)/(rayon+.5);float av=pose*1.25;float front=fall(.0,.10,abs(m-av+.08))*step(pose,.99);
 o=sobre(vec4(clair,1.0)*front*.55,o);return o*fall(av-.12,av,m);
}
void fragment(){
 vec2 g=UV*cote;float pixel=max(length(dFdx(g)),length(dFdy(g)))*.75+.002;vec2 q=g-vec2(cote*.5);vec2 c=floor(g);vec2 f=g-c;vec4 info=textureLod(cases,(c+.5)/cote,0.0);if(info.g<.5){discard;}
 // distance au bord de la zone
 float d=1.0;if(c.x<.5||textureLod(cases,(c+vec2(-.5,.5))/cote,0.0).g<.5){d=min(d,f.x);}if(c.x>cote-1.5||textureLod(cases,(c+vec2(1.5,.5))/cote,0.0).g<.5){d=min(d,1.0-f.x);}
 if(c.y<.5||textureLod(cases,(c+vec2(.5,-.5))/cote,0.0).g<.5){d=min(d,f.y);}if(c.y>cote-1.5||textureLod(cases,(c+vec2(.5,1.5))/cote,0.0).g<.5){d=min(d,1.0-f.y);}
 float t=TIME+graine*7.0;float ma=info.r;vec4 o;vec3 vif;
 if(motif<4){
  o=peindre_glyphe(q-centre,d,t,pixel,vif);
  // case marquée : tout s'allège, la couleur des PM ou de la portée domine
  o*=mix(1.0,mix(.66,.38,smoothstep(.55,1.0,ma)),smoothstep(0.0,.5,ma));
 }else{
  float e=max(.02,pose*(1.0+.18*sin(pose*3.14159)));o=toile(q/e,t);vif=vec3(.92,.45,.78);
  float cote_case=.5-max(abs(f.x-.5),abs(f.y-.5));float l=max(o.r,max(o.g,o.b))/max(o.a,.001);float gard=mix(.86*mix(.22,1.0,smoothstep(.42,.80,l)),.20,smoothstep(.55,1.0,ma));
  o*=mix(1.0,smoothstep(.10,.15,cote_case)*gard,smoothstep(0.0,.5,ma));
 }
 o.rgb+=vif*eclat*o.a*1.3;o*=smoothstep(depart*1.3-.3,depart*1.3,mist(q*6.0+3.0)+.001)*(1.0-depart*.4);if(depart>=1.0||o.a<.004){discard;}
 ALBEDO=o.rgb/max(o.a,.001);ALPHA=clamp(o.a,0.0,1.0);
}
