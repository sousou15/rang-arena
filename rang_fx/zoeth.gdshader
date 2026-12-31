// Zoeth : lumière de projecteur, pellicule et jet d'eau. Les six sorts, dans l'ordre de la fiche de classe.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D capture : hint_screen_texture, repeat_disable, filter_linear;
uniform int spell;
uniform vec2 dimensions;
uniform float age;
uniform float release_time;
uniform float start_time;
uniform float return_time;
uniform vec2 hand;
uniform vec2 goal;
uniform vec2 ground;
uniform vec2 tank;

float sat(float v){return clamp(v,0.0,1.0);}
float bell(float x){return exp(-x*x);}
float sq(vec2 x){return dot(x,x);}
float spark(vec2 v,float w){return exp(-abs(v.x*v.y)/w-length(v)/sqrt(w)*0.63);}
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float hash21(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float mist(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);}
float cloud(vec2 p){mat2 m=mat2(vec2(1.7,1.13),vec2(-1.13,1.7));return .56*mist(p)+.28*mist(m*p)+.16*mist(m*m*p);}
float rise(float a,float b,float v){return smoothstep(a,b,v);}
float fall(float a,float b,float v){return 1.0-smoothstep(a,b,v);}
float polar(vec2 v){return atan(v.y,v.x+.00001);}
// a par-dessus b, alpha prémultiplié
vec4 sobre(vec4 a,vec4 b){return vec4(b.rgb*(1.-a.a)+a.rgb,a.a+b.a*(1.-a.a));}
// Fumée dessinée : trois tons, bord mangé par le bruit
vec4 humo(vec2 v,vec2 R,float t,float dens){
 float n=cloud(v*.017+vec2(t*.5,t*1.9));float n2=cloud(v*.036+vec2(-t*.8,t*2.6)+n*2.);
 float d=length(v/R)+(n-.5)*.95+(n2-.5)*.4;
 float m=fall(.70,.86,d);float k=n2*.65+.5*n-.28*v.y/R.y-.25*d;
 vec3 c=mix(vec3(.13,.25,.07),vec3(.34,.56,.11),rise(.16,.24,k));c=mix(c,vec3(.63,.84,.22),rise(.42,.50,k));
 float a=m*dens;return vec4(c*a,a);
}
// Étincelles en étoile qui retombent
float chispas(vec2 v,float t,vec2 dir,float abre,float vel,int n,float semilla){
 if(t<0.||t>.75){return 0.;}
 float s=0.;
 for(int i=0;i<n;i++){float k=float(i);float z=fract(k*.618+semilla);float w=fract(k*.37+semilla*2.);vec2 d=spin((z-.5)*abre)*dir;
  vec2 q=d*vel*(.35+.85*w)*t*(1.-.45*t)+vec2(0.,380.*t*t);vec2 e=normalize(d*vel*(.35+.85*w)*(1.-.9*t)+vec2(0.,760.*t));vec2 r=v-q;
  float x=dot(r,e);float y=dot(r,vec2(-e.y,e.x));s+=fall(.28+.3*w,.42+.32*w,t)*bell(y/2.7)*bell(x/(9.+15.*w));}
 return s;
}
// ── outils communs aux trois classes ──
vec4 tenue(vec4 c,float k){return c*sat(k);}
vec4 luzC(vec3 c,float v,float al){v=max(v,0.);return vec4(c*v,al*sat(v));}
// anneau ou trait plat : cœur a, corps b, bord c. d distance à la ligne, w demi-épaisseur
vec4 aroC(float d,float w,vec3 a,vec3 b,vec3 c){
 if(w<.7){return vec4(0.);}float x=abs(d);float m=fall(w,w+1.5,x);vec3 o=mix(a,b,rise(w*.24,w*.46,x));o=mix(o,c,rise(w*.68,w*.86,x));return vec4(o*m,m);
}
// lame : arc effilé de A à B
vec4 hoja(vec2 p,vec2 A,vec2 B,float barriga,float w,vec3 a,vec3 b,vec3 c){
 vec2 d=B-A;float L=max(1.,length(d));vec2 e=d/L;float x=dot(p-A,e)/L;if(x<0.||x>1.){return vec4(0.);}float y=dot(p-A,vec2(-e.y,e.x))-barriga*4.*x*(1.-x);
 return aroC(y,w*pow(sin(3.14159*x),.8),a,b,c);
}
// gouttes étirées en éventail
float gotas(vec2 v,float t,vec2 dir,float abre,float vel,float g,int n,float se,float tam){
 if(t<0.||t>.95){return 0.;}float s=0.;
 for(int i=0;i<n;i++){float k=float(i);float z=fract(k*.618+se);float w=fract(k*.377+se*2.3);vec2 V=spin((z-.5)*abre)*dir*vel*(.4+.75*w);vec2 q=v-V*t*(1.-.35*t)-vec2(0.,g*t*t);vec2 e=normalize(V*(1.-.7*t)+vec2(0.,2.*g*t)+vec2(.001,0.));float x=dot(q,e);float y=dot(q,vec2(-e.y,e.x));float r=tam*(.55+.75*w)*fall(.40+.3*w,.62+.32*w,t);
  float a=max(.2,1.+x/(r*3.4+.01));s=max(s,fall(.72,1.,length(vec2(x/(r*2.4+.01),y/(r*min(1.,a)+.01)))));}
 return s;
}
// ── les sorts ──
vec4 aro_t(float d,float w){return aroC(d,w,vec3(.92,1.,1.),vec3(.12,.85,.81),vec3(.01,.24,.32));}
vec4 aro_n(float d,float w){return aroC(d,w,vec3(1.,.93,.56),vec3(1.,.48,.14),vec3(.52,.12,.02));}
vec4 hoja_n(vec2 p,vec2 A,vec2 B,float b,float w){return hoja(p,A,B,b,w,vec3(1.,.94,.58),vec3(1.,.50,.13),vec3(.60,.15,.02));}
vec4 destello(vec2 v,float k,float giro){
 if(k<.02){return vec4(0.);}vec2 u=spin(giro)*v;float r=length(v)/k;float an=polar(u);float ra=.55+.45*sin(an*14.+3.*sin(an*5.));
 float I=1.7*spark(u,2300.*k*k)+.9*spark(spin(.785)*u,900.*k*k)+1.05*bell(r/50.)+.55*ra*bell(r/150.);vec3 c=mix(vec3(.05,.62,.68),vec3(.45,1.,.96),rise(.18,.55,I));c=mix(c,vec3(1.),rise(.75,1.5,I));return vec4(c*min(I,1.25),.72*sat(I*1.15));
}
vec4 agua(float f,vec2 q,float t){
 if(f<.04){return vec4(0.);}float n=cloud(q*vec2(.011,.034)+vec2(-t*5.,0.));float n2=mist(q*vec2(.030,.085)+vec2(-t*12.,n*3.));float k=f+(n-.5)*.62+(n2-.5)*.34;float m=rise(.30,.36,k);
 vec3 c=mix(vec3(.94,1.,1.),vec3(.14,.86,.88),rise(.42,.48,k));c=mix(c,vec3(.02,.46,.58),rise(.56,.66,k)*rise(.44,.60,n2));c=mix(c,vec3(.86,1.,1.),rise(.92,1.02,k));return vec4(c*m,m*.97);
}
vec4 pelicula(vec2 q,float w){
 float y=abs(q.y)/w;float m=fall(1.,1.+1.6/w,y);if(m<=0.){return vec4(0.);}vec3 c=mix(vec3(.02,.13,.17),vec3(.03,.22,.27),rise(-.6,.6,q.y/w));
 float a=q.x/(w*1.75);float id=floor(a);float x=abs(fract(a)-.5);float ve=fall(.42,.45,x)*fall(.50,.55,y);vec3 im=mix(vec3(.13,.85,.81),vec3(1.,.50,.16),step(.66,hash21(vec2(id,3.))));im=mix(im,vec3(.95,1.,.98),rise(.25,-.5,q.y/w+x)*.7);c=mix(c,im,ve);
 float b=abs(fract(q.x/(w*.44))-.5);c=mix(c,vec3(.80,1.,.97),fall(.20,.27,b)*rise(.64,.68,y)*fall(.82,.86,y));c=mix(c,vec3(.35,.95,.92),rise(.93,.96,y));return vec4(c*m,m);
}
vec4 orbita(vec2 v,float rx,float ry,float w,float giro,float corte){
 float x=v.x/rx;if(abs(x)>=1.){return vec4(0.);}float h=sqrt(1.-x*x);float a=acos(clamp(x,-1.,1.));float es=.35+.65*h;vec4 o=vec4(0.);float yd=v.y+ry*h;float yf=v.y-ry*h;
 float ad=fract((-a+giro)/6.28318);float af=fract((a+giro)/6.28318);o=tenue(pelicula(vec2((-a+giro)*rx,yd),w*(.80+.2*h)),.62*rise(34.,60.,abs(v.x))*step(ad,corte));o=sobre(tenue(pelicula(vec2((a+giro)*rx,yf),w*(.9+.25*h)),step(af,corte)*(.55+.45*es)),o);return o;
}
vec4 iris(vec2 v,float R,float ap,float g){
 float r=length(v);if(r>R*1.12){return vec4(0.);}vec2 u=spin(g)*v;float hx=-1e4;float id=0.;for(int i=0;i<6;i++){float a=float(i)*1.0472;float d=dot(u,vec2(cos(a),sin(a)));if(d>hx){hx=d;id=float(i);}}
 float a=id*1.0472;float la=dot(u,vec2(-sin(a),cos(a)));float m=rise(ap-1.,ap+.6,hx)*fall(R-1.,R+.5,r);vec3 c=mix(vec3(.015,.10,.14),vec3(.05,.32,.38),fract(id*.5)*.8+.35*sat(la/R+.3));c=mix(c,vec3(.02,.05,.08),fall(1.5,4.,abs(la-hx*.577)));c=mix(c,vec3(.55,1.,.96),fall(2.,5.,hx-ap));
 return sobre(aroC(r-R,7.,vec3(1.,.93,.60),vec3(.93,.60,.18),vec3(.34,.14,.03)),vec4(c*m,m));
}
vec4 marco(vec2 v,vec2 s,float w,float ln){
 vec2 a=abs(v);float h=max(abs(a.y-s.y)-w,max(a.x-s.x-w,s.x-ln-a.x));float k=max(abs(a.x-s.x)-w,max(a.y-s.y-w,s.y-ln-a.y));float d=min(h,k);float m=fall(1.6,3.2,d);vec3 c=mix(vec3(.90,1.,1.),vec3(.01,.22,.29),rise(-.6,.8,d));return vec4(c*m,m);
}
vec4 haz(vec2 p,vec2 A,vec2 B,float abre,float t){
 vec2 d=B-A;float L=max(1.,length(d));vec2 e=d/L;float x=dot(p-A,e);float y=dot(p-A,vec2(-e.y,e.x));if(x<0.){return vec4(0.);}float W=6.+abre*x;float k=abs(y)/W;float ra=.72+.28*sin(y/W*17.+t*30.)*sin(y/W*7.-t*13.);
 float I=fall(.80,1.,k)*ra*fall(L*1.02,L*1.34,x);vec3 c=mix(vec3(.12,.85,.81),vec3(.93,1.,1.),fall(.05,.75,k));c=mix(c,vec3(.98,1.,.94),fall(.4,1.6,k*x/60.));return vec4(c*I*1.05,I*.55);
}
vec4 chorro(vec2 p,vec2 A,vec2 B,float u,float cola,float g,float t){
 vec2 d=B-A;float L=max(1.,length(d));vec2 e=d/L;float x=dot(p-A,e);float y=dot(p-A,vec2(-e.y,e.x));float X=x/L;float H=u*L;float s=(x-cola*L)/max(1.,H-cola*L);if(s<-.25||x>H+g*1.3){return vec4(0.);}
 y+=(mist(vec2(x*.017-t*5.,2.))-.5)*g*.8*sat(1.-s*.6);float W=g*mix(.22,1.,pow(sat(s),.7));float f=1.25*(1.-abs(y)/W)*rise(-.05,.15,s);float hd=length(vec2(x-H,y)/vec2(g*1.15,g*1.05));f=max(f*step(x,H),1.35*(1.-hd));
 for(int i=0;i<6;i++){float z=float(i);float c=fract(z*.618+t*.9);float si=mod(z,2.)*2.-1.;vec2 q=vec2(x-mix(cola,u,c)*L,y-si*W*(.92+.25*sin(z*2.+t*8.)));q=spin(si*.42)*q;f=max(f,.98*(1.-length(q/vec2(g*(.85-.25*c),g*.26*(.4+c))))*step(.02,u-cola));}
 return agua(f,vec2(x,y),t);
}
vec4 corona(vec2 v,float t,float k){
 if(t<0.||t>.7){return vec4(0.);}float f=0.;float s=1.-exp(-7.*t);for(int i=0;i<9;i++){float z=float(i);float a=-1.5708+(z-4.)*.30;float l=(120.+46.*sin(z*4.1))*k*s;vec2 e=vec2(cos(a),sin(a)*.85);float x=dot(v,e);float y=dot(v,vec2(-e.y,e.x))-(z-4.)*.05*x*x/(90.*k)-0.;float h=x/max(1.,l);if(h<-.1||h>1.){continue;}f=max(f,1.15*(1.-abs(y)/(17.*k*(1.-h)+2.))*fall(.75,1.,h));}
 f*=fall(.30,.68,t);f=max(f,1.2*(1.-length(v/vec2(130.*k*s+4.,26.*k)))*fall(.1,.45,t));return agua(f*1.05,v.yx,t*.3);
}
vec2 lente(int spell_l,vec2 p,float t,vec2 goal_l,vec2 ground_l){
 vec2 h=p-goal_l;float r=length(h);vec2 e=h/max(1.,r);
 if(spell_l==1){return vec2(sin(p.y*.09-t*40.),cos(p.x*.08+t*34.))*7.*bell(r/170.)*rise(-.10,.0,t)*fall(.1,.5,t);}
 if(spell_l==2){return vec2(14.*sin(p.y*.3+t*90.),0.)*bell(h.x/120.)*rise(-.02,.0,t)*fall(.03,.2,t);}
 if(spell_l==3){return -h*.30*bell(r/190.)*rise(-.06,.01,t)*fall(.06,.34,t);}
 if(spell_l==4){return e*17.*bell((r-560.*max(t,0.))/38.)*rise(0.,.02,t)*fall(.2,.45,t);}
 if(spell_l==5){return e*34.*bell((r-640.*max(t,0.))/58.)*rise(0.,.02,t)*fall(.25,.62,t);}
 return vec2(0.);
}
vec4 efecto(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l,vec2 tank_l){
 vec4 o=vec4(0.);vec2 v=p-goal_l;vec2 b=p-ground_l;float on=rise(-.012,.012,t);vec2 dr=goal_l-hand_l;float L=max(1.,length(dr));vec2 e=dr/L;
 if(spell_l==0){
  float q=sat((t-start_time_l)/-start_time_l);float vi=rise(start_time_l,start_time_l+.18,t)*fall(.55,1.05,t);float su=1.-exp(-3.4*max(t,0.));vec2 c=b+vec2(0.,190.);
  for(int i=0;i<3;i++){float z=float(i);float g=t*(2.0+z*.35)+z*2.1+7.*on*su;o=sobre(tenue(orbita(c+vec2(0.,(z-1.)*92.*(1.+.35*su)+120.*su-sin(t*4.+z)*7.),(118.+22.*sin(z*2.3))*mix(.75,1.,q)*(1.+.28*su),(30.+4.*z)*(1.+.2*su),17.*(1.-.35*su),g,mix(.25,1.,q)),vi),o);}
  float zz=0.;for(int i=0;i<3;i++){float z=float(i);float s=fract(t*1.1+z*.333);vec2 a=v-vec2(58.+34.*s+9.*sin(s*9.),-120.-120.*s);float w=9.+13.*s;vec2 A=abs(a);float d=min(max(abs(A.y-w)-2.4,A.x-w),max(abs(a.x+a.y)*.707-2.6,A.y-w));zz=max(zz,fall(0.,1.4,d)*rise(0.,.15,s)*fall(.7,1.,s));}o=sobre(tenue(vec4(vec3(.90,1.,1.)*zz,zz),fall(-.18,-.04,t)*rise(start_time_l,start_time_l+.1,t)),o);
  float pi=rise(-.012,.03,t)*fall(.20,.80,t);float an=abs(b.x)/(94.*(1.-.35*sat(-b.y/520.)));float col=fall(.55,1.,an)*rise(-610.*su-40.,-430.*su,b.y)*fall(-6.,14.,b.y);float ve=.6+.4*sin(b.x*.16+3.*sin(b.x*.05));o=sobre(luzC(mix(vec3(.12,.85,.81),vec3(.92,1.,1.),fall(.0,.6,an)),col*ve*pi*.95,.55),o);
  for(int i=0;i<3;i++){float z=float(i);float w=rise(.05*z,.5+.05*z,t);o=sobre(tenue(aro_t(length(b*vec2(1.,2.1))-(40.+190.*w),(15.-3.*z)*(1.-.6*w)),on*fall(.3+.08*z,.62+.08*z,t)),o);}
  o=sobre(tenue(vec4(vec3(1.,.60,.20),1.)*chispas(b+vec2(0.,60.),t,vec2(0.,-1.),2.4,640.,16,.31),1.),o);return sobre(destello(v,1.05*on*fall(.02,.34,t),.2),o);}
 if(spell_l==1){
  float u=sat((t-release_time_l)/-release_time_l);float cola=sat((t+.10)/.52);cola=cola*cola;vec2 A=hand_l+vec2(0.,40.);vec2 B=goal_l+vec2(0.,18.);float vi=step(release_time_l,t)*fall(.36,.62,t);
  for(int i=0;i<4;i++){float z=float(i);float si=mod(z,2.)*2.-1.;float a=sat(u*1.25-.12*z);vec2 no=vec2(-e.y,e.x)*si*(74.+20.*z);o=sobre(tenue(hoja_n(p,mix(A,B,max(0.,a-.62))+no,mix(A,B,a)+no*.62,-si*16.,(9.-z)),vi*fall(.02,.26,t)*step(.05,a)),o);}
  o=sobre(tenue(chorro(p,A,B,u,cola,80.,t),vi),o);float pre=rise(start_time_l,release_time_l,t)*fall(release_time_l,release_time_l+.10,t);o=sobre(tenue(agua(1.2*(1.-length((p-A-vec2(0.,36.))/vec2(70.+60.*pre,34.))),p-A,t),pre),o);
  vec4 g=vec4(.62,1.,.99,1.)*gotas(p-mix(A,B,.6),t+.16,-e+vec2(0.,-.8),1.9,520.,560.,14,.21,7.);g=sobre(vec4(.80,1.,1.,1.)*gotas(b,t,vec2(0.,-1.),2.6,620.,900.,18,.63,8.5),g);o=sobre(g,o);o=sobre(corona(b,t,1.25),o);
  for(int i=0;i<2;i++){float z=float(i);float w=rise(.06*z,.42+.06*z,t);o=sobre(o,tenue(aro_t(length(b*vec2(1.,2.1))-(30.+200.*w),13.*(1.-.6*w)),on*fall(.3,.6,t)));}
  return sobre(destello(v,.75*on*fall(.0,.2,t),.4),o);}
 if(spell_l==2){
  float ci=rise(start_time_l,release_time_l,t);float fu=fall(release_time_l+.10,release_time_l+.20,t);o=tenue(iris(p-hand_l,150.,150.*(1.-ci)*1.02,ci*2.2),rise(start_time_l,start_time_l+.07,t)*fu);
  float co=rise(release_time_l-.02,release_time_l+.05,t)*fall(.10,.22,t);if(co>0.){float x=dot(p-hand_l,e);float y=dot(p-hand_l,vec2(-e.y,e.x));float sa=(hash21(vec2(floor(t*24.),floor(x/70.)))-.5)*30.;o=sobre(o,tenue(pelicula(vec2(x+t*2400.,y+sa),34.),co*rise(-60.,0.,x)*fall(L,L+60.,x)));}
  float ab=rise(-.02,.34,t);float vi=rise(-.10,-.02,t)*fall(.42,.62,t);o=sobre(tenue(iris(v,168.+30.*ab,(168.+30.*ab)*ab*1.02,-ab*2.6),vi),o);
  for(int i=0;i<2;i++){float z=float(i);float w=rise(.05+.08*z,.5+.08*z,t);o=sobre(tenue(aro_n(length(v)-(150.+130.*w),11.*(1.-.7*w)),on*rise(.02,.06,t)*fall(.36,.62,t)),o);}
  o=sobre(tenue(vec4(vec3(.72,1.,.98),1.)*chispas(v,t,vec2(0.,-1.),6.28,620.,18,.12),1.),o);return sobre(destello(v,1.15*on*fall(.0,.26,t),.0),sobre(destello(p-hand_l,.8*rise(release_time_l-.03,release_time_l,t)*fall(release_time_l+.03,release_time_l+.15,t),.6),o));}
 if(spell_l==3){
  float pr=rise(release_time_l-.12,.0,t);float s=mix(.25,1.,pr*pr)+.35*rise(0.,.10,t);float vi=rise(release_time_l-.12,release_time_l,t)*fall(.10,.30,t);float r=length(v)/s;
  if(vi>0.){float m=fall(150.,152.,r);vec3 c=mix(vec3(.10,.02,.24),vec3(.42,.12,.75),rise(110.,30.,r));c=mix(c,vec3(.12,.85,.81),fall(20.,70.,abs(r-62.))*.7);c=mix(c,vec3(.93,1.,1.),fall(.7,1.,length((v/s-vec2(-46.,-52.))/vec2(34.,20.))));c=mix(c,vec3(1.),rise(-.05,.0,t)*fall(20.,110.,r));o=vec4(c*m,m);o=sobre(aroC(r-150.,24.,vec3(1.,.95,.66),vec3(.95,.63,.19),vec3(.35,.14,.03)),o);o=sobre(aroC(r-112.,8.,vec3(.35,1.,.95),vec3(.06,.50,.56),vec3(.01,.12,.16)),o);o=tenue(o,vi);}
  for(int i=0;i<8;i++){float z=float(i);float a=z*.7854+.3;vec2 d=vec2(cos(a),sin(a));float w=1.-exp(-9.*max(t,0.));vec4 h=mod(z,2.)<.5?hoja_n(p,goal_l+d*(70.+110.*w),goal_l+d*(150.+230.*w),8.,13.):hoja(p,goal_l+d*(60.+90.*w),goal_l+d*(130.+190.*w),-8.,11.,vec3(1.),vec3(.15,.88,.84),vec3(.01,.24,.32));o=sobre(tenue(h,on*fall(.12,.38,t)),o);}
  for(int i=0;i<3;i++){float z=float(i);float w=rise(.03*z,.36+.05*z,t);o=sobre(tenue(aro_t(length(v)-(60.+(230.-40.*z)*w),(20.-4.*z)*(1.-.65*w)),on*fall(.24,.50+.05*z,t)),o);}
  o=sobre(tenue(marco(v,vec2(190.,140.)*(1.+.25*fall(.0,.16,t)),4.,52.),on*fall(.50,.80,t)),o);o=sobre(tenue(vec4(vec3(1.,.66,.24),1.)*chispas(v,t,e,6.28,760.,22,.44),1.),o);return sobre(destello(v,1.7*on*fall(.03,.36,t),.15),o);}
 if(spell_l==4){
  float en=rise(start_time_l,release_time_l-.10,t);float tem=(1.-en)*16.;vec2 s=mix(vec2(330.,260.),vec2(118.,150.),en*(2.-en));s*=1.+.16*bell((t-.02)/.05);vec2 w=v+vec2(sin(t*31.),cos(t*27.))*tem;float vi=rise(start_time_l,start_time_l+.12,t)*fall(.62,.86,t);
  o=tenue(marco(w,s,4.4,44.),vi);float re=fall(8.,10.,length(w-vec2(s.x-20.,-s.y+22.)))*step(.45,fract(t*4.))*vi;o=sobre(vec4(vec3(1.,.30,.12)*re,re),o);
  float cr=min(max(abs(w.y)-1.7,abs(abs(w.x)-30.)-16.),max(abs(w.x)-1.7,abs(abs(w.y)-30.)-16.));o=sobre(tenue(vec4(vec3(.85,1.,1.),1.)*fall(0.,1.4,cr),vi*fall(.0,.12,t)),o);for(int i=0;i<2;i++){float z=float(i);float a=length(w)-mix(150.,48.+26.*z,en);o=sobre(tenue(aro_n(a,3.6),vi*step(.25,abs(fract(polar(w)/3.14159+t*(z-.5)*2.)-.5)*1.)*fall(-.02,.10,t)),o);}
  float di=rise(release_time_l,release_time_l+.03,t)*fall(.03,.24,t);o=sobre(tenue(haz(p,hand_l,goal_l,.20+.10*rise(-.05,.1,t),t),di),o);o=sobre(o,tenue(luzC(vec3(.12,.85,.81),bell(length(p-hand_l)/60.),.3),rise(start_time_l,release_time_l,t)*fall(release_time_l,.1,t)));
  float fo=rise(.02,.10,t)*fall(.55,.90,t);if(fo>0.){vec2 q=spin(-.10+.05*t)*(v+vec2(0.,26.*t));vec2 a=abs(q)-vec2(112.,132.);float d=max(a.x,a.y);vec2 ai=abs(q+vec2(0.,14.))-vec2(98.,104.);float di2=max(ai.x,ai.y);float m=(1.-rise(0.,1.5,d))*rise(-1.5,0.,di2);float fl=fall(.05,.26,t);vec4 f=vec4(vec3(.98,.95,.86)*m,m);f=sobre(f,tenue(vec4(mix(vec3(.10,.80,.78),vec3(1.),fl),1.)*(.30+.7*fl),1.-rise(0.,1.,di2)));o=sobre(tenue(f,fo),o);}
  for(int i=0;i<2;i++){float z=float(i);float k=rise(.04*z,.4+.05*z,t);o=sobre(tenue(aro_t(length(v)-(50.+230.*k),(17.-5.*z)*(1.-.6*k)),on*fall(.22,.5,t)),o);}
  o=sobre(tenue(vec4(vec3(1.,.72,.30),1.)*chispas(v,t,e,2.6,820.,18,.27),1.),o);return sobre(destello(v,1.45*on*fall(.02,.30,t),.35),sobre(destello(p-hand_l,.8*di,.1),o));}
 float ca=rise(start_time_l,release_time_l,t)*fall(release_time_l,release_time_l+.05,t);
 if(ca>0.){float s=0.;for(int i=0;i<14;i++){float k=float(i);float z=fract(t*2.2+k*.618);float r=mix(330.,16.,z*z);float a=k*2.39996+z*1.3;vec2 d=vec2(cos(a),sin(a));vec2 q=p-hand_l-d*r;s+=bell(dot(q,vec2(-d.y,d.x))/3.4)*bell(dot(q,d)/(12.+34.*z))*rise(0.,.2,z)*fall(.86,1.,z);}o=vec4(mix(vec3(.12,.85,.81),vec3(1.),.45)*s,s*.8)*ca;
  for(int i=0;i<2;i++){float z=float(i);float an=t*(9.+22.*ca)*(1.-2.*z);vec2 q=spin(an)*(p-hand_l);float r=length(q)-(74.+44.*z)*(1.15-.4*ca);o=sobre(tenue(pelicula(vec2(polar(q)*(74.+44.*z),r),13.),ca*step(polar(q),1.2+1.6*ca)),o);}o=sobre(destello(p-hand_l,.35+.75*ca+.08*sin(t*70.),t*2.),o);}
 float ex=1.-exp(-6.5*max(t,0.));float di=rise(release_time_l,release_time_l+.03,t)*fall(.05,.34,t);o=sobre(tenue(haz(p,hand_l,goal_l+e*170.,.62+.30*ex,t),di),o);
 if(t>-.02){float r=length(v);
  for(int i=0;i<4;i++){float z=float(i);float w=rise(.045*z,.58+.06*z,t);o=sobre(tenue(aro_t(length(v)-(50.+(400.-60.*z)*(1.-(1.-w)*(1.-w))),(30.-6.*z)*(1.-.65*w)),on*fall(.34,.72+.04*z,t)),o);}
  for(int i=0;i<12;i++){float z=float(i);float a=z*.5236+.16;vec2 d=vec2(cos(a),sin(a));float l=1.+.35*sin(z*5.);vec4 h=mod(z,3.)<1.?hoja_n(p,goal_l+d*(90.+190.*ex),goal_l+d*(180.+300.*ex)*l,14.,19.):hoja(p,goal_l+d*(70.+160.*ex),goal_l+d*(150.+270.*ex)*l,-10.,15.,vec3(1.),vec3(.20,.92,.88),vec3(.01,.26,.34));o=sobre(tenue(h,on*fall(.16,.48,t)),o);}
  for(int i=0;i<5;i++){float z=float(i);float a=-2.7+z*.58;vec2 d=vec2(cos(a),sin(a));vec2 c=d*(90.+330.*ex)*(1.-.12*z*.5)+vec2(0.,250.*t*t);vec2 q=spin(a*1.3+t*(5.+z)*(mod(z,2.)*2.-1.))*(v-c);q.y+=18.*sin(q.x*.035+t*9.+z);float lon=88.;float qu=rise(.25,1.1,t);float bo=lon*(1.-qu)+(mist(vec2(q.y*.2,t*8.+z))-.5)*22.;vec4 f=tenue(pelicula(q,19.),fall(bo-2.,bo,abs(q.x)));float br=bell((abs(q.x)-bo)/7.)*fall(18.,21.,abs(q.y));f=sobre(luzC(vec3(1.,.55,.14),1.5*br*rise(.1,.25,t),.8),f);o=sobre(tenue(f,on*fall(.72,1.05,t)),o);}
  float bl=on*fall(.0,.20,t);o=sobre(luzC(vec3(.80,1.,.99),bl*bell(r/430.)*1.1,.9),o);o=sobre(tenue(vec4(vec3(1.,.64,.22),1.)*chispas(v,t,vec2(0.,-1.),6.28,980.,26,.52),1.),o);o=sobre(tenue(marco(v,vec2(250.,190.)*(1.+.2*fall(.0,.2,t)),5.5,66.),on*fall(.6,.95,t)),o);}
 return sobre(destello(v,(2.5*on*fall(.04,.48,t)),.1),o);
}
void fragment(){
 vec2 p=UV*dimensions;
 vec2 off=lente(spell,p,age,goal,ground);
 vec3 bg=texture(capture,SCREEN_UV+off*SCREEN_PIXEL_SIZE*(1.0/max(length(dFdx(p)),.01))).rgb;
 vec4 fa=efecto(spell,p,age,start_time,release_time,hand,goal,ground,tank);
 vec3 col=bg*(1.0-fa.a)+fa.rgb;
 float border=rise(0.,.04,min(UV.y,1.-UV.y))*rise(0.,.04,min(UV.x,1.-UV.x));
 vec3 fond=texture(capture,SCREEN_UV).rgb;
 COLOR=vec4(col,border*smoothstep(0.,.019,length(col-fond)));
}
