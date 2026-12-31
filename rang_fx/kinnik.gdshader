// Kinnik : peinture épaisse, feuilles et fleurs. Les six sorts, dans l'ordre de la fiche de classe.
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
vec3 pigmento(int k,float l){
 vec3 a;vec3 b;vec3 c;
 if(k==0){a=vec3(.42,.02,.04);b=vec3(.92,.16,.09);c=vec3(1.,.62,.42);}
 else if(k==1){a=vec3(.02,.14,.30);b=vec3(.09,.46,.70);c=vec3(.62,.93,1.);}
 else if(k==2){a=vec3(.62,.24,.01);b=vec3(1.,.70,.10);c=vec3(1.,.97,.62);}
 else if(k==3){a=vec3(.24,.06,.30);b=vec3(.66,.26,.64);c=vec3(1.,.74,.93);}
 else{a=vec3(.08,.20,.05);b=vec3(.44,.66,.16);c=vec3(.88,.98,.52);}
 return l<.5?mix(a,b,rise(.06,.30,l)):mix(b,c,rise(.60,.90,l));
}
vec4 pasta(float f,vec2 q,int k,float se){
 if(f<=0.){return vec4(0.);}float h=mist(vec2(q.x*.014+se,q.y*.24));float g=mist(vec2(q.x*.05+se*3.,q.y*.10));float m=rise(.0,.035,f);
 float l=.42+(h-.5)*.95+(g-.5)*.30;l=mix(.02,l,rise(.05,.15,f));l=max(l,.98*fall(.05,.11,abs(f-.42+.12*(g-.5)))*step(.62,h));return vec4(pigmento(k,clamp(l,0.,1.))*m,m);
}
vec4 brochazo(vec2 p,vec2 A,vec2 B,float barriga,float w,float a,float c,int k,float se){
 vec2 d=B-A;float L=max(1.,length(d));vec2 e=d/L;float x=dot(p-A,e)/L;if(x<c-.06||x>a+.06){return vec4(0.);}
 float y=dot(p-A,vec2(-e.y,e.x))-barriga*4.*x*(1.-x);float v=y/w;if(abs(v)>1.25){return vec4(0.);}float ce=mist(vec2(v*9.+se*7.,se));float ce2=mist(vec2(v*23.+se*3.,x*7.+se));
 float pu=a-.10*ce-.03*ce2;float co=c+.16*ce+.05*ce2;float W=.62+.38*pow(sat(sin(3.14159*sat(x))),.6);float f=(1.-abs(v)/W)+(ce2-.5)*.12;f=min(f,(pu-x)*L/w*1.3);f=min(f,(x-co)*L/w*1.1);
 float seco=rise(.55,1.,x)*step(ce2,.30)*rise(.4,.0,abs(f-.5));return tenue(pasta(f,vec2(x*L,y),k,se),1.-.85*seco*step(a,1.01));
}
vec4 mancha(vec2 v,float R,int k,float se,float ab){
 if(R<2.){return vec4(0.);}float r=length(v);float an=polar(v);float r0=.52+.10*sin(an*3.+se*5.)+.08*sin(an*7.+se*9.)+.42*pow(sat(.5+.5*sin(an*11.+se*4.+2.*sin(an*2.+se))),7.)*(.5+.5*sin(an*2.3+se*6.));
 float f=(r0*R-r)/(R*.42);vec4 o=pasta(f,spin(se)*v,k,se);
 for(int i=0;i<9;i++){float z=float(i);float a=z*.698+se*3.;float l=R*(.80+.62*fract(z*.618+se))*ab;vec2 q=v-vec2(cos(a),sin(a))*l;float g=R*(.045+.06*fract(z*.37+se));o=sobre(pasta((g-length(q))/g*.8,q,k,z),o);}
 return o;
}
vec4 hojita(vec2 v,float s,int k){
 float x=v.x/s;if(x<0.||x>1.){return vec4(0.);}float w=.30*sin(3.14159*pow(x,.75));float y=v.y/s;float f=(w-abs(y));float m=rise(0.,1.4/s,f);if(m<=0.){return vec4(0.);}
 float l=mix(.30,.62,step(0.,y));l=mix(.02,l,rise(.016,.05,f));l=mix(l,.95,fall(.012,.030,abs(y))*step(x,.86));l=mix(l,.80,fall(.10,.16,abs(fract(x*5.-abs(y)*7.)-.5))*.5*step(.04,f));return vec4(pigmento(k,l)*m,m);
}
vec4 flor(vec2 v,float R,float n,float g,float ab,int k,int kc){
 if(R*ab<3.){return vec4(0.);}vec2 u=spin(g)*v;float r=length(u)/R;if(r>1.1){return vec4(0.);}vec4 o=vec4(0.);
 for(int c=0;c<2;c++){float z=float(c);float a=polar(u)/6.28318*n+z*.5;float x=(fract(a)-.5)*6.28318/n*r;float lar=(1.-.20*z)*ab;float t=r/max(.01,lar);float w=.36*6.28318/n*lar*pow(sat(sin(3.14159*pow(sat(t),1.35))),.7);float f=(w-abs(x))*step(t,1.);float m=rise(0.,.012,f);if(m>0.){float l=.36+.30*t+.10*step(0.,x);l=mix(.03,l,rise(.012,.035,f));l=mix(l,.12,fall(.006,.014,abs(x))*step(t,.75));l=mix(l,.96,rise(.78,.95,t)*step(.03,f));vec4 q=vec4(pigmento(k,l)*m,m);o=c==0?q:sobre(q,o);}}
 float cn=.24*ab;if(r<cn){float l=.30+.5*step(.5,mist(u*.35));l=mix(.04,l,rise(0.,.03,cn-r));o=vec4(pigmento(kc,l),1.);}return o;
}
vec4 vuelo(vec2 v,float t,vec2 dir,float abre,float vel,float se,int n,float tam){
 if(t<0.||t>1.1){return vec4(0.);}vec4 o=vec4(0.);for(int i=0;i<n;i++){float z=float(i);float a=fract(z*.618+se);float w=fract(z*.377+se);vec2 d=spin((a-.5)*abre)*dir;vec2 c=d*vel*(.45+.75*w)*(1.-exp(-2.6*t))/2.+vec2(26.*sin(t*6.+z*2.),150.*t*t);vec2 q=spin(z*1.7+t*(4.+3.*w)*(mod(z,2.)*2.-1.))*(v-c);q.y/=max(.25,abs(cos(t*7.+z)));float s=tam*(.7+.6*w);int k=4;if(mod(z,4.)==1.){k=2;}if(mod(z,4.)==3.){k=3;}o=sobre(tenue(hojita(q+vec2(s*.5,0.),s,k),fall(.6+.25*w,.85+.25*w,t)),o);}return o;
}
vec4 goteo(vec2 v,float t,vec2 dir,float abre,float vel,float g,int n,float se,float tam,int k){float s=gotas(v,t,dir,abre,vel,g,n,se,tam);float l=.45+.4*mist(v*.09);return vec4(pigmento(k,l)*s,s);}
vec4 anillo(vec2 b,float R,float w,float pr,float se,int k){
 vec2 q=b*vec2(1.,2.05);float r=length(q);float a=fract((polar(q)+se)/6.28318);float ce=mist(vec2((r-R)/w*8.,se));float f=1.-abs(r-R-w*.25*sin(a*31.+se))/w;f=min(f,(pr-a-.05*ce)*R*6.28/w);f=min(f,(a+.02-.04*ce)*R*6.28/w);return pasta(f,vec2(a*R*6.28,r),k,se);
}
vec2 lente(int spell_l,vec2 p,float t,vec2 goal_l,vec2 ground_l){
 vec2 h=p-goal_l;float r=length(h);if(spell_l==2){return vec2(sin(p.y*.05-t*14.),cos(p.x*.05+t*12.))*9.*bell(length((p-ground_l)*vec2(1.,1.5))/210.)*rise(-.02,.06,t)*fall(.4,.9,t);}
 if(spell_l==5){return h/max(1.,r)*20.*bell((r-620.*max(t,0.))/60.)*rise(0.,.02,t)*fall(.3,.7,t);}return vec2(0.);
}
vec4 efecto(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l,vec2 tank_l){
 vec4 o=vec4(0.);vec2 v=p-goal_l;vec2 b=p-ground_l;float on=rise(-.012,.012,t);vec2 dr=goal_l-hand_l;float L=max(1.,length(dr));vec2 e=dr/L;float ex=1.-exp(-7.*max(t,0.));
 if(spell_l==0){
  float a=rise(release_time_l-.03,.02,t)*1.04;float c=rise(.02,.42,t);float vi=step(release_time_l-.04,t)*fall(.42,.56,t);
  if(vi>0.){o=sobre(brochazo(p,hand_l+vec2(0.,-26.),goal_l+vec2(6.,-24.),-62.,17.,a-.05,c,3,.3),o);o=sobre(brochazo(p,hand_l+vec2(0.,22.),goal_l+vec2(-4.,26.),-30.,17.,a-.09,c,1,.7),o);o=sobre(brochazo(p,hand_l,goal_l,-48.,29.,a,c,0,.1),o);o=sobre(brochazo(p,hand_l+vec2(0.,8.),goal_l+vec2(0.,6.),-74.,12.,a-.02,c,2,.5),o);o=tenue(o,vi);}
  if(t<release_time_l+.05){float s=rise(start_time_l,release_time_l,t);o=sobre(mancha(p-hand_l,46.*s,0,t*2.,1.),o);}
  if(on>0.){float fu=fall(.50,.92,t);vec4 m=mancha(v-vec2(-46.,30.),150.*ex,3,.35,ex);m=sobre(mancha(v-vec2(54.,34.),140.*ex,1,.82,ex),m);m=sobre(mancha(v-vec2(38.,-52.),138.*ex,2,.51,ex),m);m=sobre(mancha(v,176.*ex,0,.13,ex),m);o=sobre(tenue(m,fu),o);
   o=sobre(goteo(v,t,e,2.2,900.,620.,12,.31,10.,0),o);o=sobre(goteo(v,t,e,2.8,780.,680.,10,.72,9.,2),o);o=sobre(goteo(v,t,-e+vec2(0.,-.6),2.4,560.,700.,9,.12,8.,1),o);o=sobre(vuelo(v,t,vec2(0.,-1.),4.6,640.,.27,9,30.),o);}
  return sobre(luzC(vec3(1.,.86,.62),on*fall(.0,.16,t)*(1.1*spark(v,2600.)+.7*bell(length(v)/90.)),.6),o);}
 if(spell_l==1){
  float d=rise(start_time_l,release_time_l,t);float vi=rise(start_time_l,start_time_l+.06,t)*fall(release_time_l,release_time_l+.10,t);if(vi>0.){vec2 q=p-hand_l;for(int i=0;i<3;i++){float z=float(i);float R=(150.-34.*z)*(.55+.45*d);float r=length(q);float a=fract((polar(q)-t*11.+z*2.)/6.28318);float w=(24.-5.*z)*a;float f=1.-abs(r-R)/max(1.,w);f=min(f,(1.-a-.05*mist(vec2(r*.3,z)))*22.);o=sobre(tenue(pasta(f*step(.12,a),vec2(a*R*6.28,r),z==1.?2:0,z),vi*fall(0.,.9,1.-d-.1)),o);}}
  float fl=rise(release_time_l,-.0,t);if(t>release_time_l&&t<.02){o=sobre(brochazo(p,hand_l,ground_l,-70.,30.,fl,fl*.5,0,.4),o);}
  if(on>0.){float fu=fall(.80,1.20,t);float pr=rise(-.02,.30,t);vec4 g=anillo(b,226.,30.,pr*1.05,.4,0);g=sobre(anillo(b,164.,25.,rise(.02,.34,t)*1.05,2.6,0),g);g=sobre(anillo(b,102.,24.,rise(.05,.38,t)*1.05,4.4,0),g);g=sobre(mancha(b*vec2(1.,2.05),84.*ex,0,.5,ex),g);o=sobre(tenue(g,fu),o);
   for(int i=0;i<11;i++){float z=float(i);float a=z*.5712;vec2 c=vec2(cos(a)*200.,sin(a)*98.);float h=(150.+70.*sin(z*3.1))*rise(.02+.012*z,.16+.012*z,t)*fall(.34,.78,t);vec2 q=b-c;float x=-q.y/max(1.,h);if(h>4.&&x>-.12&&x<1.){float w=(26.*(1.-pow(sat(x),1.6))+3.)*(1.+.25*sin(x*8.-t*20.+z));float y=q.x-22.*x*x*cos(a)-8.*sin(x*5.+t*9.+z);o=sobre(pasta(min(1.-abs(y)/w,(x+.12)*5.),vec2(-q.y,y),0,z*.3),o);}}
   o=sobre(goteo(b,t,vec2(0.,-1.),2.5,820.,1000.,16,.41,10.,0),o);o=sobre(goteo(b,t,vec2(0.,-1.),1.7,640.,900.,8,.83,8.,2),o);}
  return sobre(luzC(vec3(1.,.42,.22),on*fall(.0,.30,t)*(1.1*spark(b*vec2(1.,1.6),5200.)+.7*bell(length(b*vec2(1.,1.8))/170.)),.5),o);}
 if(spell_l==2){
  float d=rise(start_time_l,release_time_l,t);float vi=rise(start_time_l,start_time_l+.1,t)*fall(release_time_l,release_time_l+.12,t);if(vi>0.){for(int i=0;i<3;i++){float z=float(i);vec2 q=p-hand_l;float a=fract((polar(q)+t*4.-z*2.1)/6.28318);float R=70.+34.*z;float w=(22.-4.*z)*a;o=sobre(tenue(pasta(1.-abs(length(q)-R)/max(1.,w),vec2(a*R*6.,length(q)),z==1.?3:1,z),vi*step(.15,a)*d),o);}}
  float ca=sat((t-release_time_l)/-release_time_l);if(t>release_time_l-.02&&t<.015){vec2 c=ground_l+vec2(0.,-330.*(1.-ca*ca)-10.);vec2 q=p-c;float r=62.*(.6+.4*ca);float es=q.y<0.?1.+.55*sat(-q.y/r):1.;float f=1.-length(vec2(q.x*es*es,q.y/(q.y<0.?2.1:1.)))/r;o=sobre(pasta(f*.9,q.yx,1,.2),o);vec4 br=vec4(1.)*fall(.6,1.,length((q-vec2(-20.,4.))/vec2(9.,16.)));o=sobre(br*step(0.,f),o);}
  if(on>0.){float fu=fall(.86,1.24,t);vec2 q=b*vec2(1.,2.05);float r=length(q);float an=polar(q);float R=246.*ex;float n=cloud(q*.014+vec2(t*.4,0.));float f=(R-r+34.*(n-.5)*2.)/90.;if(f>0.){float ed=fall(.0,.16,abs(f-.10));vec3 c=mix(vec3(.05,.28,.52),vec3(.20,.62,.84),n*1.3-.1);c=mix(c,vec3(.72,.95,1.),rise(.86,.98,sin(r*.085-t*9.+4.*n)*.5+.5)*.9);c=mix(c,vec3(.02,.13,.33),ed);float a=mix(.72,.98,ed)*rise(0.,.04,f)*fu;o=sobre(vec4(c*a,a),o);}
   for(int i=0;i<2;i++){float z=float(i);float Rz=(236.-88.*z)*(1.-exp(-5.*max(t-.05*z,0.)));float x=b.x/max(1.,Rz);if(abs(x)<1.&&Rz>10.){float yb=Rz/2.05*sqrt(1.-x*x);float al=(128.-30.*z)*rise(.02,.24,t)*fall(.42,.92,t)*(.72+.28*sin(b.x*.035+t*5.+z*2.));for(int s=0;s<2;s++){float si=float(s)*2.-1.;float y=yb*si-b.y;float h=y/max(1.,al*(si>0.?1.:.72));if(h>-.10&&h<1.12){float cr=.10*sin(b.x*.09-t*7.+z)+.05*sin(b.x*.21+t*9.);float ff=min((1.+cr-h)*1.4,(h+.10)*7.);vec4 w=pasta(ff,vec2(b.x*2.+t*160.,y*.7),1,z+si);float es=rise(.80,.92,h-cr)*step(0.,ff);w.rgb=mix(w.rgb,vec3(.93,1.,1.)*w.a,es);o=si>0.?sobre(tenue(w,.94),o):sobre(o,tenue(w,.94));}}}}
   o=sobre(goteo(b,t,vec2(0.,-1.),2.6,700.,900.,16,.17,9.5,1),o);o=sobre(goteo(b,t-.05,vec2(0.,-1.),1.6,560.,820.,8,.57,7.5,3),o);}
  return sobre(luzC(vec3(.42,.86,1.),on*fall(.0,.24,t)*(1.*spark(b*vec2(1.,1.6),4200.)+.6*bell(length(b*vec2(1.,1.8))/150.)),.5),o);}
 if(spell_l==3){
  float d=rise(start_time_l,release_time_l,t);float vi=rise(start_time_l,start_time_l+.1,t)*fall(release_time_l+.02,release_time_l+.14,t);if(vi>0.){o=sobre(tenue(flor(p-hand_l,74.*d+8.,11.,t*3.,d,2,0),vi),o);o=sobre(o,luzC(vec3(1.,.76,.26),vi*d*bell(length(p-hand_l)/110.),.35));}
  if(t>release_time_l&&t<.02){float u=rise(release_time_l,0.,t);o=sobre(brochazo(p,hand_l,ground_l,-150.,20.,u,u*.6,2,.6),o);o=sobre(brochazo(p,hand_l,ground_l,-120.,9.,u*.94,u*.6,4,.2),o);}
  if(on>0.){float fu=fall(.92,1.34,t);float ab=rise(-.02,.42,t);float so=1.+.10*sin(t*16.)*fall(.35,.7,t)*rise(.3,.4,t);vec2 q=b*vec2(1.,2.05);
   float an=polar(q);float ra=rise(.35,.75,.5+.5*sin(an*16.+t*2.))*fall(100.*ab,330.*ab+30.,length(q));o=sobre(luzC(vec3(1.,.80,.30),.62*ra*fu*ab,.35),o);
   for(int i=0;i<6;i++){float z=float(i);float a=z*1.0472+.4;float cr=rise(.05+.03*z,.30+.03*z,t);vec2 dd=vec2(cos(a),sin(a));vec2 k=spin(a)*(q-dd*150.*cr);o=sobre(tenue(hojita(k,132.*cr+2.,4),fu*step(.04,cr)),o);}
   o=sobre(tenue(flor(q,(236.*ab+4.)*so,15.,t*.35,ab,2,0),fu),o);
   float col=fall(.55,1.,abs(b.x)/(150.+26.*sin(t*5.)))*rise(-470.*ab-20.,-250.*ab,b.y)*fall(-20.,60.,b.y);float ve=.5+.5*sin(b.x*.10+2.*sin(b.x*.031+t));o=sobre(luzC(vec3(1.,.83,.36),.62*col*ve*fall(.45,1.05,t)*rise(.0,.12,t),.28),o);
   for(int i=0;i<5;i++){float z=float(i);float s=rise(.12+.05*z,.42+.05*z,t);vec2 c=vec2((z-2.)*92.+14.*sin(t*4.+z),-120.-46.*sin(z*2.2)-170.*(1.-exp(-1.6*max(t-.1,0.))));o=sobre(tenue(flor(b-c,(34.+10.*sin(z*3.))*s,7.,t*2.+z,s,z==1.?3:(z==3.?0:2),2),fall(.72,1.1,t)),o);}
   o=sobre(vuelo(b,t,vec2(0.,-1.),2.5,900.,.61,11,32.),o);o=sobre(tenue(vec4(vec3(1.,.92,.52),1.)*chispas(b,t,vec2(0.,-1.),2.8,760.,18,.23),1.),o);}
  return sobre(luzC(vec3(1.,.90,.55),on*fall(.0,.36,t)*(1.2*spark(b*vec2(1.,1.5)+vec2(0.,30.),5200.)+.7*bell(length(b*vec2(1.,1.6))/170.)),.5),o);}
 if(spell_l==4){
  float d=rise(start_time_l,release_time_l,t);float vi=rise(start_time_l,start_time_l+.08,t)*fall(release_time_l,release_time_l+.05,t);if(vi>0.){vec2 q=p-hand_l;float r=16.+13.*d;q.y-=9.*d;float f=1.-length(vec2(q.x*(q.y<0.?1.6:1.),q.y/(q.y<0.?1.9:1.)))/r;o=tenue(pasta(f,q.yx,3,.3),vi);for(int i=0;i<4;i++){float z=float(i);float s=fract(t*2.3+z*.25);vec2 c=vec2(cos(z*1.57+t*3.),sin(z*1.57+t*3.))*(54.*(1.-s));float k=6.*s;o=sobre(o,tenue(pasta(1.-length(q-c)/k,q,z<2.?0:4,z),vi));}}
  if(on>0.){float s=1.-exp(-9.*t);float fu=fall(.40,.80,t);vec2 q=b*vec2(1.,2.05);o=sobre(tenue(anillo(b,30.+62.*s,9.*(1.-.6*s),1.1,.4,3),fall(.18,.50,t)),o);for(int i=0;i<7;i++){float z=float(i);float a=z*.8976+.3;float cr=rise(.02+.02*z,.22+.02*z,t)*fall(.42,.76,t);vec2 dd=vec2(cos(a),sin(a));o=sobre(tenue(hojita(spin(a)*(q-dd*26.),70.*cr+1.,z==2.||z==5.?3:4),fu),o);}o=sobre(tenue(mancha(q,46.*s,3,.6,s),fu),o);}
  return o;}
 float ca=rise(start_time_l,release_time_l,t);float vi=rise(start_time_l,start_time_l+.12,t)*fall(-.02,.12,t);vec2 c=b+vec2(0.,200.);
 if(vi>0.){for(int i=0;i<5;i++){float z=float(i);float rx=(84.+20.*z)*(1.25-.35*ca);float ry=rx*.34;float yy=c.y-(z-2.)*62.*(.5+.5*ca)-10.*sin(t*5.+z);float x=c.x/rx;if(abs(x)<1.){float h=sqrt(1.-x*x);float a=acos(clamp(x,-1.,1.));for(int s=0;s<2;s++){float si=float(s)*2.-1.;float y=yy-si*ry*h;float g=fract((a*si+t*(7.+5.*ca)+z*1.7)/6.28318);float w=(20.+3.*z)*sat(g*1.4)*(.5+.5*h);float f=1.-abs(y)/max(1.,w);f=min(f,(1.-g)*14.);int k=i;vec4 q=tenue(pasta(f*step(.12,g),vec2(g*rx*6.,y),k,z),vi*(si>0.?1.:.55*rise(40.,70.,abs(c.x))));o=si>0.?sobre(q,o):sobre(o,q);}}}
  o=sobre(o,luzC(vec3(1.,.86,.55),vi*ca*bell(length(c)/220.),.25));}
 if(on>0.){vec2 q=b*vec2(1.,2.05);
  for(int i=0;i<5;i++){float z=float(i);int k=i;if(i==0){k=3;}if(i==3){k=0;}float w=1.-exp(-4.6*max(t-.035*z,0.));float R=(440.-58.*z)*w+10.;o=sobre(tenue(anillo(b,R,(44.-4.*z)*(1.-.45*w),1.2,z*1.3,k),fall(.52+.04*z,.96+.05*z,t)*step(.03,w)),o);}
  for(int i=0;i<12;i++){float z=float(i);float a=-1.5708+(z-5.5)*.30;vec2 d=vec2(cos(a),sin(a)*.95);float u=rise(.0+.012*z,.26+.012*z,t);float co=rise(.24,.80,t);int k=i;for(int j=0;j<3;j++){if(k>4){k-=5;}}o=sobre(tenue(brochazo(p,ground_l+vec2(0.,-60.)+d*40.,ground_l+vec2(0.,-60.)+d*(330.+80.*sin(z*2.7)),(mod(z,2.)*2.-1.)*34.,26.,u,co,k,z*.21),fall(.66,.98,t)),o);}
  for(int i=0;i<8;i++){float z=float(i);float a=z*.7854+.25;float s=rise(.12+.03*z,.40+.03*z,t);vec2 k0=vec2(cos(a)*250.,sin(a)*150.-150.)*(.55+.55*ex);int k=i;for(int j=0;j<2;j++){if(k>3){k-=4;}}o=sobre(tenue(flor(b-k0-vec2(0.,-40.*t),(52.+16.*sin(z*2.1))*s,8.,t*1.5+z,s,k,z<4.?2:0),fall(.86,1.25,t)),o);}
  o=sobre(tenue(mancha(b+vec2(0.,140.),150.*ex,2,.3,ex),fall(.10,.44,t)),o);o=sobre(vuelo(b+vec2(0.,120.),t,vec2(0.,-1.),5.6,980.,.14,14,36.),o);
  o=sobre(goteo(b+vec2(0.,120.),t,vec2(0.,-1.),5.8,920.,760.,12,.21,11.,0),o);o=sobre(goteo(b+vec2(0.,120.),t,vec2(0.,-1.),5.8,860.,760.,12,.55,10.,1),o);o=sobre(goteo(b+vec2(0.,120.),t,vec2(0.,-1.),5.8,800.,760.,12,.87,10.,3),o);}
 return sobre(luzC(vec3(1.,.95,.80),on*fall(.0,.34,t)*(1.5*spark(v+vec2(0.,150.),9000.)+.9*bell(length(v+vec2(0.,150.))/190.)),.6),o);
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
