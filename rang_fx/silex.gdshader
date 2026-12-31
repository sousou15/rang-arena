// Silex : cristal sombre et dense, arêtes blanches. Les six sorts, dans l'ordre de la fiche de classe.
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
vec3 tono(float l){vec3 c=mix(vec3(.012,.006,.05),vec3(.10,.07,.40),rise(.0,.28,l));c=mix(c,vec3(.27,.26,.90),rise(.26,.52,l));c=mix(c,vec3(.68,.44,.98),rise(.50,.76,l));return mix(c,vec3(.98,.96,1.),rise(.80,.97,l));}
vec4 aro_c(float d,float w){return aroC(d,w,vec3(.98,.95,1.),vec3(.50,.36,.98),vec3(.05,.02,.22));}
vec4 niebla(vec2 v,vec2 R,float t,float dens){vec4 h=humo(v,R,t,dens);if(h.a<.004){return vec4(0.);}float l=dot(h.rgb,vec3(.30,.59,.11))/h.a;vec3 c=mix(vec3(.025,.012,.09),vec3(.11,.07,.34),rise(.24,.30,l));c=mix(c,vec3(.34,.24,.70),rise(.56,.64,l));return vec4(c*h.a,h.a);}
vec4 cristal(vec2 v,float w,float h,float se){
 if(h<5.){return vec4(0.);}float y=-v.y/h;if(y<-.04||y>1.01){return vec4(0.);}float ap=.64+.10*sin(se*7.);float k=rise(ap,1.,y);float W=w*(y<ap?mix(.70,1.,rise(-.05,.40,y)):(1.-(y-ap)/(1.-ap)));float x=v.x-w*.30*sin(se*5.)*max(0.,(y-ap)/(1.-ap));float f=W-abs(x);
 if(f<=0.){return vec4(0.);}float u=x/max(.6,W);float m=rise(0.,1.4,f)*rise(-.04,-.015,y);float l1=-.34+.16*sin(se*3.);float l2=.30+.16*sin(se*11.);float l=u<l1?.20:(u<l2?.60-.20*y:.36);if(y>ap){l+=u<l1?.10:.14;}
 l+=.13*(step(.52,mist(vec2(u*2.4+se*9.,y*4.5+se)))-.5);l+=.16*fall(.0,.30,y)*0.-.18*fall(.0,.28,y);float ed=min(abs(u-l1),abs(u-l2))*W;ed=min(ed,abs(y-ap)*h*.85);l=mix(l,.97,fall(.5,2.2,ed)*.80);l=mix(l,1.,fall(3.2,4.4,f)*rise(1.4,2.2,f)*.9);l=mix(l,.0,fall(1.2,2.2,f));return vec4(tono(clamp(l,0.,1.))*m,m*.97);
}
vec4 astilla(vec2 v,vec2 e,float L,float w){
 float x=dot(v,e)/L;float y=dot(v,vec2(-e.y,e.x))/w;float f=1.-abs(y)-max(x/.62,-x/.38);if(f<=0.){return vec4(0.);}float m=rise(0.,1.6/w,f);float l=y<0.?(x>0.?.66:.44):(x>0.?.34:.20);l=mix(l,.98,fall(.04,.11,abs(y)));l=mix(l,.98,fall(.03,.08,abs(x))*.7);l=mix(l,1.,fall(.10,.16,f));l=mix(l,.0,fall(.02,.06,f));return vec4(tono(l)*m,m);
}
float hexd(vec2 v){v=abs(v);return max(v.x*.866+v.y*.5,v.y);}
vec4 panel(vec2 v,float R,float se,float luz){
 if(R<3.){return vec4(0.);}float d=hexd(v);float f=R-d;if(f<=0.){return vec4(0.);}float m=rise(0.,1.4,f);float an=polar(v);float s=floor((an+3.14159)/1.0472+.5);float l=.20+.24*hash21(vec2(s,se))+.10*(-v.y/R);if(f>R*.24){l=.26+.10*step(.5,mist(v*.05+se))+.18*step(0.,v.x*.6-v.y);}
 float ed=abs(f-R*.24);l=mix(l,.92,fall(.6,2.,ed));l=mix(l,1.,fall(3.4,4.8,f)*rise(1.4,2.2,f));l=mix(l,0.,fall(1.2,2.2,f));l=mix(l,1.,luz);float a=mix(.74,.97,max(fall(3.,5.,f),fall(.6,2.,ed)));return vec4(tono(clamp(l,0.,1.))*m*a,m*a);
}
vec4 boveda(vec2 b,float R,float al,float cr,float giro,float dens,float t){
 if(R<20.){return vec4(0.);}float x=b.x/R;float y=-b.y/(R*al);float base=.30*sqrt(max(0.,1.-x*x));if(abs(x)>=1.||y<-base*.98/al){return vec4(0.);}float yy=max(y,-.30);float r2=x*x+max(0.,yy)*max(0.,yy);if(r2>=1.){return vec4(0.);}
 float z=sqrt(1.-r2);float lon=atan(x,z)+giro;float lat=asin(clamp(yy,-1.,1.));vec2 q=vec2(lon*3.0,lat*3.6);q.x+=q.y*.5;vec2 i=floor(q);vec2 f=fract(q);float tr=step(1.,f.x+f.y);float h=hash21(i+tr*.5+11.);float hh=hash21(i*1.7+tr*3.+5.);
 float pone=rise(-.02,.10,cr*1.25-h*.55-max(0.,yy)*.60);if(pone<=0.){return vec4(0.);}float ed=min(min(tr>.5?1.-f.x:f.x,tr>.5?1.-f.y:f.y),abs(1.-f.x-f.y)*.8)*R*.28;float l=.16+.42*h+.16*(x*-.5+yy)*1.;l+=.14*step(.7,fract(hh+t*.35))*.6;l=mix(l,.99,fall(1.2,3.,ed));l=mix(l,.62,fall(3.,8.,ed)*.35);
 float bo=rise(.80,.985,sqrt(r2));l=mix(l,.90,bo*.55);float a=mix(dens,.97,max(fall(1.2,3.,ed),bo*.8))*pone;l=mix(1.,l,rise(.2,1.,pone));float m=rise(0.,2.5/R,1.-sqrt(r2));return vec4(tono(clamp(l,0.,1.))*a*m,a*m);
}
float pol(vec2 v,float n,float g){float s=6.28318/n;float a=mod(polar(v)+g,s)-s*.5;return length(v)*cos(a)/cos(s*.5);}
vec4 grieta(vec2 v,float R,int n,float w,float se){
 float g=9.;float r=length(v);if(r>R*1.1){return vec4(0.);}for(int i=0;i<n;i++){float k=float(i);float an=(k+.36*sin(k*3.1+se))*6.28318/float(n)+se;vec2 u=vec2(cos(an),sin(an));float x=dot(v,u);if(x<0.){continue;}float lr=R*(.62+.38*fract(k*.618+se));float zz=abs(fract(x/38.+k*.3)-.5)*2.-.5;float y=dot(v,vec2(-u.y,u.x))+zz*min(16.,x*.2);g=min(g,abs(y)/max(.01,w*(1.-x/lr)*rise(0.,.16,1.-x/lr)+.01)+9.*step(lr,x));}
 return aroC(g*3.,4.2,vec3(.98,.95,1.),vec3(.56,.40,1.),vec3(.03,.01,.14));
}
vec4 fragmentos(vec2 v,float t,vec2 dir,float abre,float vel,float g,int n,float se,float tam){
 if(t<0.||t>1.){return vec4(0.);}vec4 o=vec4(0.);for(int i=0;i<n;i++){float z=float(i);float a=fract(z*.618+se);float w=fract(z*.377+se);vec2 c=spin((a-.5)*abre)*dir*vel*(.45+.75*w)*(1.-exp(-2.6*t))/2.4+vec2(0.,g*t*t);float gi=z*2.1+t*(5.+4.*w)*(mod(z,2.)*2.-1.);float s=tam*(.6+.8*w);o=sobre(tenue(astilla(v-c,vec2(cos(gi),sin(gi)),s,s*.40),fall(.50+.25*w,.75+.25*w,t)),o);}return o;
}
vec4 brillo(vec2 v,float k){if(k<.02){return vec4(0.);}float r=length(v)/k;float I=1.3*spark(v,2200.*k*k)+.6*spark(spin(.785)*v,800.*k*k)+.62*bell(r/48.)+.35*bell(r/150.);vec3 c=mix(vec3(.18,.12,.70),vec3(.72,.52,1.),rise(.12,.45,I));c=mix(c,vec3(1.),rise(.75,1.6,I));return vec4(c*min(I,1.2),.75*sat(I*1.2));}
vec4 corro(vec2 b,float R,float alto,float w,int n,float cr,float cae,float se,float lado){
 vec4 o=vec4(0.);for(int i=0;i<n;i++){float z=float(i);float a=(z+.5*fract(se))*6.28318/float(n);float sn=sin(a);if((sn>=0.?1.:0.)!=lado){continue;}vec2 c=vec2(cos(a)*R,sn*R*.47);float re=.05*fract(z*.618+se)*6.;float s=rise(re*.5,re*.5+.35,cr);s=s*(1.+.18*sin(3.14159*rise(re*.5,re*.5+.5,cr)));float h=alto*(.62+.60*fract(z*.377+se))*s*(1.-cae);vec2 q=b-c;q=spin(-cos(a)*.30)*q;o=sobre(cristal(q,w*(.75+.5*fract(z*.53+se))*rise(0.,.3,s),h,z*.7+se),o);}return o;
}
vec2 lente(int spell_l,vec2 p,float t,vec2 goal_l,vec2 ground_l){
 vec2 h=p-goal_l;float r=length(h);vec2 e=h/max(1.,r);vec2 g=(p-ground_l)*vec2(1.,1.9);float rg=length(g);
 if(spell_l==1){return e*22.*bell((r-560.*max(t,0.))/44.)*rise(0.,.02,t)*fall(.2,.5,t);}
 if(spell_l==2){return -(p-ground_l+vec2(0.,200.))*.16*bell(length((p-ground_l+vec2(0.,200.))/vec2(170.,250.)))*rise(-.30,.0,t)*fall(.05,.5,t);}
 if(spell_l==4){return (p-ground_l+vec2(0.,230.))*.14*bell(length((p-ground_l+vec2(0.,230.))/vec2(230.,230.)))*rise(-.25,.0,t)*fall(.4,1.,t);}
 if(spell_l==3||spell_l==5){return g/max(1.,rg)*30.*bell((rg-760.*max(t,0.))/70.)*rise(0.,.02,t)*fall(.35,.8,t);}
 return vec2(0.);
}
vec4 efecto(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l,vec2 tank_l){
 vec4 o=vec4(0.);vec2 v=p-goal_l;vec2 b=p-ground_l;float on=rise(-.012,.012,t);vec2 dr=goal_l-hand_l;float L=max(1.,length(dr));vec2 e=dr/L;float ex=1.-exp(-7.5*max(t,0.));vec2 q=b*vec2(1.,2.1);
 float ca=rise(start_time_l,release_time_l,t);float vi=rise(start_time_l,start_time_l+.08,t)*fall(release_time_l,release_time_l+.05,t);
 if(spell_l==0){
  if(vi>0.){vec2 h=p-hand_l;o=sobre(tenue(niebla(h,vec2(90.,70.)*(.5+.5*ca),t,.95),vi),o);for(int i=0;i<6;i++){float z=float(i);float a=z*1.0472+t*8.;float R=100.*(1.-ca)+12.;vec2 d=vec2(cos(a),sin(a));o=sobre(tenue(astilla(h-d*R,-d,34.,11.),vi*(1.-ca*.6)),o);}o=sobre(tenue(astilla(h,e,(40.+120.*ca),(14.+18.*ca)),vi),o);}
  float u=sat((t-release_time_l)/-release_time_l);float vu=step(release_time_l,t)*fall(.0,.03,t);if(vu>0.){vec2 c=mix(hand_l,goal_l,u);float x=dot(p-c,-e);float y=dot(p-c,vec2(-e.y,e.x));float co=x/(L*min(u,.75)+1.);if(co>0.&&co<1.){o=sobre(tenue(aroC(y+sin(x*.06+t*40.)*5.*co,(20.*(1.-co)),vec3(.86,.78,1.),vec3(.22,.16,.72),vec3(.02,.01,.09)),vu*.95),o);}for(int i=0;i<5;i++){float z=float(i);vec2 k=c-e*(60.+58.*z)+vec2(-e.y,e.x)*(mod(z,2.)*2.-1.)*(12.+7.*z);o=sobre(tenue(astilla(p-k,e,44.-4.*z,11.),vu*step(.1*z,u)),o);}o=sobre(tenue(astilla(p-c,e,190.,30.),vu),o);}
  if(on>0.){float fu=fall(.34,.72,t);o=sobre(tenue(niebla(v,vec2(230.,170.)*(.4+.6*ex),t,.9),fall(.12,.55,t)),o);o=sobre(tenue(grieta(v,250.*ex,9,8.,.7),fu),o);for(int i=0;i<11;i++){float z=float(i);float a=z*.5712+.2;vec2 d=vec2(cos(a),sin(a));float s=(.7+.5*fract(z*.618))*(.25+.75*ex);o=sobre(tenue(astilla(v-d*(66.+70.*ex)*(.8+.4*fract(z*.37)),d,150.*s,30.*s),fu),o);}
   for(int i=0;i<2;i++){float z=float(i);float w=rise(.03*z,.36+.05*z,t);o=sobre(tenue(aro_c(pol(v,6.,.3+z*.5)-(50.+(210.-60.*z)*w),(18.-5.*z)*(1.-.65*w)),fall(.2,.46,t)),o);}o=sobre(fragmentos(v,t,-e+vec2(0.,-.5),4.4,980.,520.,12,.23,46.),o);}
  return sobre(brillo(v,1.25*on*fall(.02,.26,t)),o);}
 if(spell_l==1){
  if(vi>0.){vec2 h=p-hand_l;float s=(.35+.75*ca);o=sobre(tenue(niebla(h,vec2(150.,130.)*s,t,1.),vi),o);for(int i=0;i<3;i++){float z=float(i);float a=t*5.+z*2.0944;float x0=sin(a)*66.*s;float x1=sin(a+2.0944)*66.*s;float fr=cos(a+1.0472);if(fr>0.&&x1>x0){float ta=1.-.92*rise(.42,1.,abs(h.y)/(104.*s));float x=(h.x/ta-x0)/max(1.,x1-x0);if(x>0.&&x<1.){float yy=abs(h.y)/(104.*s)+(.10*cos(mix(a,a+2.0944,x)))*0.;float f=min(min(x,1.-x)*(x1-x0)*ta,(1.-yy)*104.*s);if(f>0.){float l=.24+.40*fr*step(.5,fract(x*1.5+h.y*.004+z*.3))+.12*step(0.,-h.y);l=mix(l,1.,fall(2.6,4.4,f));l=mix(l,.0,fall(.8,1.8,f));o=sobre(vec4(tono(l),1.)*vi*rise(0.,1.4,f)*vec4(1.,1.,1.,.97),o);}}}}
   for(int i=0;i<8;i++){float z=float(i);float g=fract(t*1.7+z*.618);float a=z*2.39996;vec2 d=vec2(cos(a),sin(a));o=sobre(tenue(astilla(h-d*mix(230.,40.,g*g),-d,40.,10.),vi*rise(0.,.2,g)*fall(.8,1.,g)),o);}}
  float di=rise(release_time_l-.01,release_time_l+.03,t)*fall(.10,.34,t);if(di>0.){float x=dot(p-hand_l,e);float y=dot(p-hand_l,vec2(-e.y,e.x));float cab=mix(0.,L+40.,sat((t-release_time_l)/.12));if(x>0.&&x<cab){float w=(38.+10.*sin(t*60.))*rise(0.,60.,x)*di*(1.+.35*x/L);o=sobre(aroC(y,w,vec3(.99,.97,1.),vec3(.26,.20,.86),vec3(.02,.008,.09)),o);for(int i=0;i<3;i++){float z=float(i)-1.;float yy=y-z*(w*.62)-sin(x*.024-t*30.+z*2.)*7.;vec4 k=aroC(yy,7.*di,vec3(1.),z<0.?vec3(.45,.62,1.):(z>0.?vec3(.93,.52,1.):vec3(.86,.80,1.)),vec3(.12,.06,.42));o=sobre(k,o);}for(int i=0;i<6;i++){float z=float(i);float g=fract(t*3.1+z*.17);o=sobre(tenue(astilla(vec2(x-g*L,y-(mod(z,2.)*2.-1.)*(w+14.)),vec2(1.,0.),52.,11.),di),o);}}}
  if(on>0.){float cae=rise(.72,1.12,t);float cr=rise(-.02,.42,t);o=sobre(tenue(niebla(b+vec2(0.,30.),vec2(270.,120.)*(.4+.6*ex),t,1.),fall(.45,1.,t)),o);o=sobre(tenue(grieta(q,320.*ex,11,10.,1.3),fall(.6,1.05,t)),o);o=sobre(corro(b,96.,250.,34.,7,cr,cae,.31,0.),o);o=sobre(cristal(b-vec2(-8.,-14.),62.*rise(.0,.12,t),430.*rise(-.02,.16,t)*(1.-cae),.9),o);o=sobre(cristal(spin(.34)*(b-vec2(52.,0.)),42.,300.*rise(.03,.20,t)*(1.-cae),.4),o);o=sobre(cristal(spin(-.38)*(b-vec2(-58.,4.)),40.,280.*rise(.05,.22,t)*(1.-cae),1.7),o);o=sobre(corro(b,110.,170.,30.,8,cr,cae,.77,1.),o);
   for(int i=0;i<3;i++){float z=float(i);float w=rise(.04*z,.44+.05*z,t);o=sobre(tenue(aro_c(pol(v,3.+z,t*.8+z)-(60.+(250.-50.*z)*w),(22.-5.*z)*(1.-.65*w)),fall(.26,.56,t)),o);}o=sobre(fragmentos(v,t,vec2(0.,-1.),5.6,1050.,620.,15,.44,54.),o);}
  return sobre(brillo(v,1.6*on*fall(.02,.34,t)),sobre(tenue(brillo(p-hand_l,.9),rise(release_time_l-.02,release_time_l,t)*fall(release_time_l+.03,release_time_l+.16,t)),o));}
 if(spell_l==2){
  if(vi>0.){vec2 h=p-hand_l;for(int i=0;i<6;i++){float z=float(i);float a=z*1.0472+t*3.;vec2 d=vec2(cos(a),sin(a));o=sobre(tenue(panel(h-d*(26.+44.*ca),20.*ca+4.,z,.2),vi),o);}o=sobre(tenue(panel(h,26.*ca+4.,9.,.4),vi),o);}
  float ll=rise(release_time_l,.0,t);float cae=rise(1.15,1.62,t);float fu=1.-cae;vec2 c=b+vec2(0.,206.);if(t>release_time_l){
   o=sobre(tenue(niebla(b+vec2(0.,16.),vec2(240.,86.),t,1.),rise(release_time_l,0.,t)*fall(.5,1.2,t)),o);float lat=on*fall(.0,.30,t);
   for(int i=0;i<19;i++){float z=float(i);vec2 k;if(i==0){k=vec2(0.);}else{float n=i<7?6.:12.;float j=i<7?z-1.:z-7.;float a=j*6.28318/n+(i<7?.5236:.0);float R=i<7?97.:(mod(j,2.)<1.?194.:168.);k=vec2(cos(a),sin(a))*R;}k.y*=1.18;float re=.5*fract(z*.618);float s=sat((ll-re*.7)/.42);s=s*s*(3.-2.*s);vec2 fu2=normalize(k+vec2(.01,-30.))*(1.-s)*360.;vec2 m=c-k-fu2-k*cae*.8;float gi=(1.-s)*3.+cae*2.*sin(z);m=spin(gi)*m;m.y/=1.18;o=sobre(tenue(panel(vec2(m.y,m.x),56.*(.55+.45*s),z,max(lat*.8,.75*bell((t-.45-.02*z)/.05))),s*fu),o);}
   o=sobre(tenue(aro_c(pol(vec2(c.x,c.y/1.18),6.,.5236)-(236.+26.*on*fall(0.,.25,t)),11.),rise(-.04,.02,t)*fu),o);
   float ba=c.x*.6+c.y;float lu=bell((ba+430.-900.*rise(.18,.62,t))/26.)*step(pol(vec2(c.x,c.y/1.18),6.,.5236),232.);o=sobre(luzC(vec3(.92,.88,1.),lu*.85*fu,.5),o);
   o=sobre(tenue(grieta(q,300.*ex,10,9.,.4),on*fall(.7,1.2,t)),o);if(on>0.){o=sobre(tenue(aro_c(length(q)-(150.+230.*ex),20.*(1.-.6*ex)),fall(.25,.55,t)),o);o=sobre(fragmentos(c,t,vec2(0.,-1.),6.28,760.,300.,10,.66,36.),o);}
   o=sobre(fragmentos(c,t-1.15,vec2(0.,-1.),6.28,700.,500.,12,.18,40.),o);}
  return sobre(brillo(c,1.3*on*fall(.0,.30,t)),o);}
 if(spell_l==3){
  if(t<release_time_l+.35){vec2 h=p-hand_l;float s=rise(start_time_l,release_time_l,t)*fall(release_time_l+.1,release_time_l+.35,t);o=sobre(tenue(niebla(h+vec2(0.,60.),vec2(110.,170.)*(.4+.6*ca),t,1.),s),o);for(int i=0;i<3;i++){float z=float(i);float g=fract(t*1.9+z*.333);o=sobre(tenue(aro_c(length((h+vec2(0.,150.*g))*vec2(1.,2.4))-(20.+100.*g),10.*(1.-g)),s*rise(0.,.15,g)),o);}}
  float cae=rise(1.25,1.80,t);float cr=rise(-.05,.62,t);if(t>release_time_l){float su=rise(release_time_l,0.,t);o=sobre(tenue(niebla(b+vec2(0.,20.),vec2(640.,250.)*(.25+.75*max(su*.3,ex)),t,1.),su*fall(.7,1.5,t)),o);}
  if(on>0.){float R=520.*(1.-.5*exp(-9.*t));o=sobre(tenue(grieta(q,720.*ex,16,12.,2.1),fall(.8,1.4,t)),o);o=sobre(corro(b,R*.98,190.,40.,16,cr,cae,.17,0.),o);
   o=sobre(tenue(boveda(b,R,.80,cr,t*.10,.60,t),1.-cae),o);float lu=bell((b.x*.55+b.y+760.-1500.*rise(.42,1.05,t))/38.);float dn=step(length(vec2(b.x/R,b.y/(R*.80))),.99)*step(b.y,120.);o=sobre(luzC(vec3(.90,.86,1.),lu*dn*.75*(1.-cae),.4),o);
   o=sobre(corro(b,R*1.0,250.,46.,18,cr,cae,.63,1.),o);for(int i=0;i<3;i++){float z=float(i);float w=1.-exp(-4.6*max(t-.05*z,0.));o=sobre(tenue(aro_c(pol(q,6.,z*.5)-(90.+(700.-90.*z)*w),(34.-7.*z)*(1.-.6*w)),fall(.35,.75+.05*z,t)),o);}
   o=sobre(fragmentos(b+vec2(0.,220.),t,vec2(0.,-1.),5.8,1300.,520.,14,.29,60.),o);o=sobre(fragmentos(b+vec2(0.,240.),t-1.25,vec2(0.,-1.),6.28,1150.,620.,16,.71,58.),o);}
  return sobre(brillo(b+vec2(0.,190.),2.1*on*fall(.0,.34,t)),o);}
 if(spell_l==4){
  if(vi>0.){vec2 h=p-hand_l;float r=length(h);float R=22.+46.*ca;o=sobre(tenue(luzC(vec3(.62,.44,1.),1.2*bell((r-R)/(26.)),.7),vi),o);o=sobre(vec4(.01,.004,.05,1.)*fall(R-2.,R,r)*vi,o);}
  float ab=rise(release_time_l,.0,t);float cae=rise(1.20,1.70,t);float fu=1.-cae;vec2 c=b+vec2(0.,232.);if(t>release_time_l){float r=length(c);float R=212.*ab*(1.+.03*sin(t*9.));float an=polar(c);float ra=.5+.5*sin(an*22.+t*1.6)*sin(an*9.-t*2.3);float I=bell((r-R)/(30.+70.*ra))*step(R*.98,r)+.45*bell(max(0.,r-R)/(150.+140.*ra))*step(R*.98,r);vec3 co=mix(vec3(.30,.18,.90),vec3(.98,.94,1.),rise(.45,1.05,I));o=sobre(tenue(vec4(co*min(1.2,I*1.25),sat(I)*.9),ab*fu),o);float n=cloud(c*.012+vec2(t*.3,-t*.2));vec3 fo=mix(vec3(.010,.004,.045),vec3(.10,.06,.32),rise(.52,.70,n));o=sobre(vec4(fo,.80)*fall(R-1.5,R,r)*ab*fu,o);o=sobre(tenue(aro_c(r-R,6.),ab*fu),o);
   o=sobre(tenue(niebla(b+vec2(0.,14.),vec2(300.,96.),t,1.),ab*fall(.6,1.3,t)),o);}
  float ba=rise(-.10,.0,t);if(t>-.10){float y0=-620.*(1.-ba*ba);vec2 s=b-vec2(0.,y0-196.);float W=132.;float H=206.;vec2 a=vec2(abs(s.x),s.y);float d1=a.x-W;float d2=-a.y-H+.36*a.x;float d3=a.y*.80+a.x*.95-H*.92;float d=max(max(d1,d2),d3);float f=-d;if(f>0.){vec2 g=s/62.;float ar=step(0.,s.x);float l=.20+.16*ar+.12*step(0.,-s.y);l+=.14*step(.5,fract((s.y+a.x*.9)/92.));l+=.10*(step(.55,mist(s*.018+3.))-.5);l=mix(l,.95,fall(1.,2.8,abs(fract((s.y+a.x*.9)/92.)-.5)*92.*.0+min(abs(s.x),min(abs(mod(s.y+a.x*.9,92.)),92.-mod(s.y+a.x*.9,92.)))));float bi=abs(f-20.);l=mix(l,.97,fall(1.4,3.,bi));if(f<20.){l=.40+.24*ar;}l=mix(l,1.,fall(4.,5.6,f)*rise(1.4,2.4,f));l=mix(l,0.,fall(1.2,2.4,f));l=mix(l,1.,.85*on*fall(.0,.16,t));float lu=bell((s.x*.5+s.y+420.-900.*rise(.30,.70,t))/22.);l=mix(l,1.,lu*.85);float al=mix(.90,1.,fall(20.,24.,f));o=sobre(tenue(vec4(tono(clamp(l,0.,1.))*al,al)*rise(0.,1.4,f),fu),o);
    float ge=1.-length((s-vec2(0.,-30.))/vec2(26.,40.));if(ge>0.){float k=.5+.5*step(0.,s.x);k=mix(k,1.,fall(.0,.14,ge));o=sobre(tenue(vec4(tono(k),1.),fu*rise(0.,.04,ge)),o);}}}
  if(on>0.){o=sobre(tenue(grieta(q,400.*ex,13,11.,.9),fall(.7,1.25,t)),o);o=sobre(corro(b,150.,120.,26.,12,rise(-.02,.4,t),cae,.47,1.),o);for(int i=0;i<2;i++){float z=float(i);float w=1.-exp(-5.*max(t-.05*z,0.));o=sobre(tenue(aro_c(length(q)-(80.+(420.-90.*z)*w),(30.-8.*z)*(1.-.6*w)),fall(.3,.65,t)),o);}o=sobre(fragmentos(b+vec2(0.,30.),t,vec2(0.,-1.),3.0,980.,900.,14,.37,46.),o);o=sobre(fragmentos(c,t-1.2,vec2(0.,-1.),6.28,800.,560.,12,.81,44.),o);}
  return sobre(brillo(b+vec2(0.,60.),1.5*on*fall(.0,.26,t)),o);}
 vec2 c=b+vec2(0.,210.);float cae=rise(1.35,1.92,t);if(t<release_time_l+.12){float s=rise(start_time_l,start_time_l+.15,t)*fall(release_time_l,release_time_l+.12,t);o=sobre(tenue(niebla(c,vec2(210.,270.)*(1.15-.35*ca),t,.92),s*ca),o);for(int i=0;i<14;i++){float z=float(i);float g=fract(t*1.6+z*.618);float a=z*2.39996+g*1.4;vec2 d=vec2(cos(a),sin(a)*.9);o=sobre(tenue(astilla(c-d*mix(430.,60.,g*g),-d,62.,15.),s*rise(0.,.2,g)*fall(.82,1.,g)),o);}o=sobre(tenue(aro_c(pol(q,6.,t*2.)-(300.-150.*ca),12.),s),o);}
 if(t>-.03){float cr=rise(-.03,.55,t);float cc=fall(.42,1.,abs(b.x)/(170.*(1.+.2*ex)))*step(b.y,10.)*rise(-1100.*ex-60.,-700.*ex,b.y);float ve=.5+.5*sin(b.x*.09+3.*sin(b.x*.027+t*3.));o=sobre(luzC(mix(vec3(.10,.05,.46),vec3(.70,.50,1.),ve),cc*on*fall(.16,.80,t)*.95,.85),o);
  o=sobre(tenue(niebla(b+vec2(0.,20.),vec2(620.,240.)*(.3+.7*ex),t,1.),on*fall(.7,1.6,t)),o);o=sobre(tenue(grieta(q,820.*ex,17,14.,.2),on*fall(.8,1.5,t)),o);
  for(int i=0;i<4;i++){float z=float(i);float w=1.-exp(-4.2*max(t-.06*z,0.));o=sobre(tenue(aro_c(pol(q,6.,z*.52)-(100.+(860.-110.*z)*w),(42.-7.*z)*(1.-.6*w)),on*fall(.45,.95+.04*z,t)),o);}
  o=sobre(corro(b,390.,300.,54.,14,cr,cae,.21,0.),o);o=sobre(tenue(boveda(b,430.,.98,rise(.18,.95,t),-t*.14,.42,t),on*(1.-cae)),o);o=sobre(corro(b,215.,400.,52.,9,rise(-.03,.42,t),cae,.58,0.),o);o=sobre(tenue(boveda(b,250.,1.45,rise(.0,.55,t),t*.18,.40,t),on*(1.-cae)),o);
  o=sobre(corro(b,225.,210.,40.,10,rise(.02,.5,t),cae,.83,1.),o);o=sobre(corro(b,410.,250.,56.,15,rise(.05,.62,t),cae,.36,1.),o);float lu=bell((b.x*.5+b.y+900.-1700.*rise(.70,1.30,t))/42.);float dn=step(length(vec2(b.x/430.,b.y/420.)),.99)*step(b.y,90.);o=sobre(luzC(vec3(.92,.88,1.),lu*dn*.8*(1.-cae),.4),o);
  o=sobre(fragmentos(c,t,vec2(0.,-1.),6.0,1500.,640.,18,.11,72.),o);o=sobre(fragmentos(c,t-1.35,vec2(0.,-1.),6.28,1250.,640.,18,.49,62.),o);}
 return sobre(brillo(c,2.6*on*fall(.02,.42,t)),o);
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
