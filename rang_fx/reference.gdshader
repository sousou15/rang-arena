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
uniform vec2 tank2;


float sat(float v){return clamp(v,0.0,1.0);}
float bell(float x){return exp(-x*x);}
float sq(vec2 x){return dot(x,x);}
float spark(vec2 v,float w){return exp(-abs(v.x*v.y)/w-length(v)/sqrt(w)*0.63);}
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
float hash21(vec2 p){
 vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float mist(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.0-2.0*f);
 return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.)),f.x),f.y);
}
float cloud(vec2 p){
 mat2 m=mat2(vec2(1.7,1.13),vec2(-1.13,1.7));
 return .56*mist(p)+.28*mist(m*p)+.16*mist(m*m*p);
}
float rise(float a,float b,float v){return smoothstep(a,b,v);}
float fall(float a,float b,float v){return 1.0-smoothstep(a,b,v);}
float polar(vec2 v){return atan(v.y,v.x+.00001);}
vec3 honey(float v){
 return vec3(1.,.43,.045)*v+vec3(.25,.55,.25)*rise(.44,1.03,v)+vec3(.05,.13,.8)*rise(.83,1.48,v);
}
vec3 violet(float v){
 return vec3(.52,.095,1.0)*v+vec3(.48,.27,.15)*rise(.54,1.04,v)+vec3(.22,.68,.0)*rise(1.,1.55,v);
}
vec3 nectar(float v){
 return vec3(1.,.018,.29)*v+vec3(.38,.28,.31)*rise(.52,1.04,v)+vec3(.0,.72,.47)*rise(.98,1.56,v);
}
// A cut-out solar rosette, with a second layer turning inside it.
float sun(vec2 v,float t){
 float r=length(v);
 float a=polar(v);
 float blade=pow(abs(cos(6.*a+t)),5.);
 float leaf=pow(abs(sin(6.*a+t)),3.);
 float ring=bell((r-.56)*48.)+.56*bell((r-.62)*86.);
 float crown=fall(.02,.05,abs(r-.64-.25*blade))*blade;
 float petals=rise(.63,.68,r)*fall(.69+.19*leaf,.72+.19*leaf,r)*leaf;
 float heart=fall(.014,.047,abs(r-.31-.16*abs(sin(4.*a-t))))+.75*bell(r*5.);
 return ring+petals+crown+heart+.22*bell((r-.58)*3.3);
}
vec3 verdict(vec2 p,float t){
 float hit=rise(-.045,.014,t)*fall(.14,.66,t);
 float opened=rise(release_time-.06,.005,t);
 float seal=opened*fall(.13,.5,t);
 float after=rise(.15,.26,t)*fall(.39,1.,t);
 vec2 top=vec2(goal.x,max(69.,goal.y-115.));
 vec2 v=p-top;
 vec2 b=p-ground;
 float s=cloud(vec2(v.x*.055,v.y*.006-t*7.));
 float y=sat(v.y/max(1.,ground.y-top.y));
 float wide=12.+19.*y+23.*bell(t*10.)+26.*s;
 float rays=cloud(vec2(v.x*.085,v.y*.006-t*3.));
 float light=bell(v.x/wide)*(s*.8+rays*.92+.27);
 light+=.28*bell(v.x/114.)*rise(.15,.83,rays)*(.48+s);
 light*=rise(-32.,14.,v.y)*fall(-6.,24.,b.y)*hit;
 vec2 disc=v/vec2(143.,47.)/(.56+.44*opened);
 light+=seal*(1.09*sun(disc,t*2.)+.29*exp(-sq(disc)*1.5));
 float radius=length(b*vec2(1.,3.86));
 float shock=40.+153.*(1.-exp(-5.*max(t-.17,0.)));
 light+=after*(bell((radius-shock)/(7.+s*14.))*(.32+s)+.58*sun(b*vec2(1.,3.86)/shock,-t));
 light+=2.2*hit*spark(b,510.)+hit*exp(-sq(b/vec2(130.,50.)));
 light+=seal*.65*spark(v,152.);
 for(int i=0;i<26;i++){
  float f=float(i);
  float z=fract(f*.618+.03);
  float life=sat((t-.01-z*.26)*1.52);
  float side=sin(f*73.1);
  vec2 pos=ground+vec2(side*(38.+140.*life)+sin(f+life*6.)*22.,-life*(190.+250.*z)+92.*life*life);
  vec2 j=spin(f+life*4.2)*(p-pos);
  j.x+=.018*j.y*j.y;
  j.x*=1.+2.*abs(sin(f+life*6.));
  float petal=fall(.62,1.,length(j/vec2(5.,12.))+abs(j.y)*.019);
  light+=(petal*1.42+spark(j,18.))*sin(life*3.14159);
 }
 return honey(light);
}
float fracture(vec2 v,float t){
 float r=length(v);
 float a=polar(v);
 float sector=floor(a*1.432395+.5);
 float seed=hash21(vec2(sector,7.));
 vec2 h=spin(-sector*.698132)*v;
 float jag=cloud(vec2(h.x*.064,seed*25.+t*.42))-.5;
 float d=abs(h.y-jag*min(47.,r*.75)-sin(h.x*.14)*3.);
 float crack_end=75.+seed*115.;
 return (bell(d/2.5)*1.25+.43*bell(d/10.))*fall(crack_end*.43,crack_end,r);
}
vec3 abyss(vec2 p,float t,vec3 bg){
 vec2 v=p-goal;
 float pulse=rise(-.065,.024,t)*fall(.19,.77,t);
 float grow=rise(release_time,.033,t);
 float r=length(v);
 float hole=(18.+51.*grow)*fall(.13,.54,t);
 float a=polar(v);
 vec2 swirl=spin(3.2*t+2.7*exp(-r*.014))*v;
 float m=cloud(swirl*.025+vec2(3.4*t,0.));
 float edge=r-hole*(.75+m*.52);
 float w=cloud(swirl*.046-2.*t);
 float fade=rise(release_time-.045,.01,t)*fall(.36,.88,t);
 float smoke=fall(73.,178.,r+64.*(m-.5))*rise(.17,.61,w)*fade;
 float gap=fracture(v,t)*rise(-.04,.02,t)*fall(.06,.48,t)*rise(24.,52.,r);
 float corona=bell(edge/11.)*(.44+1.23*w)+bell(edge/3.2)*.65;
 float flash=bell((r-35.-150.*rise(-.02,.36,t))/13.)*bell((t-.11)*6.)*.55;
 float light=gap+flash+smoke*.58+fade*corona+spark(v,510.)*bell((t-.44)*16.);
 float shade=fade*fall(-3.,8.,edge);
 vec3 col=mix(bg,vec3(.079,.012,.16),.62*smoke);
 col=mix(col+violet(light),vec3(.045,.009,.118)+vec3(.14,.02,.3)*w,shade);
 for(int i=0;i<18;i++){
  float f=float(i);
  float k=fract(f*.754+.081);
  float u=sat((t+.013-.15*k)*1.57);
  float ang=f*2.4+.74*u;
  vec2 j=spin(-ang)*v-vec2(22.+(75.+128.*k)*(1.-pow(1.-u,3.)),65.*u*u);
  j=spin(u*3.2+f)*j;
  float shard=abs(j.x)/(.8+k)+abs(j.y+.67*j.x)*.34;
  float mask=sin(3.14159*u);
  col=mix(col,vec3(.14,.023,.24),fall(5.,6.,shard)*mask);
  col+=violet((bell((shard-5.)/1.1)+.46*fall(-1.,1.,j.x)*fall(4.,5.,shard))*mask);
 }
 return col;
}
float pearl(vec2 v,float size){
 vec2 j=v/size;
 float r=length(j);
 return fall(.79,1.,r)*(.61+.57*r)+.96*exp(-sq((j+vec2(.23,.36))*4.))+.28*bell(.62*r);
}
float siphon(vec2 p,float t){
 float grab=rise(release_time-.025,.01,t)*fall(.061,.34,t);
 float back=rise(-.024,.055,t)*fall(return_time,return_time+.17,t);
 float pump=rise(return_time-.07,return_time+.035,t)*fall(return_time+.15,return_time+.65,t);
 float value=0.;
 for(int i=0;i<2;i++){
  float f=float(i);
  vec2 dest=mix(tank,tank2,f);
  vec2 g=p-dest;
  float steam=cloud(g*.033-vec2(0.,-t*3.6));
  value+=pump*(.82*exp(-sq(g/vec2(34.,62.)))+spark(g,139.)+.47*steam*exp(-sq((g+vec2(0.,55.))/vec2(39.,92.))));
  vec2 a=goal;
  vec2 b=mix(hand,dest,rise(-.02,.17,t));
  vec2 delta=b-a;
  float u=sat(dot(p-a,delta)/max(1.,sq(delta)));
  vec2 normal=normalize(vec2(-delta.y,delta.x)+vec2(.001));
  float wave=sin(u*3.14159)*(54.+34.*f+11.*sin(u*11.-t*22.));
  vec2 mid=mix(a,b,u)+normal*wave;
  float fluid=cloud(vec2(u*13.-t*36.,dot(p-mid,normal)*.057));
  float d=length(p-mid);
  float thick=3.+fluid*13.+6.*sin(u*16.-t*28.);
  float alive=fall(.0,.19,u-sat(t/return_time))*back;
  alive*=rise(-.16,.0,u-(t-return_time+.02)*4.);
  float ridge=bell((d-thick*.59)/2.)*rise(.46,.79,fluid);
  value+=alive*(.81*bell(d/max(2.,thick))+.27*bell(d/25.)+ridge);
 }
 for(int i=0;i<19;i++){
  float f=float(i);
  float z=fract(f*.618+.13);
  float u=sat((t-z*.105)/(return_time-.057));
  vec2 dst=mod(f,2.)<.5?tank:tank2;
  vec2 pos=mix(goal,dst,u)+sin(3.14159*u)*vec2(26.*sin(f*7.),-50.-z*78.+sin(u*11.+f)*21.);
  value+=pearl((p-pos)*vec2(.72,1.14),3.+z*6.)*sin(u*3.14159);
  vec2 splash=goal+vec2(cos(f*2.4),sin(f*2.4))*sat(t*4.)*(40.+z*53.)+vec2(0.,182.*t*t);
  value+=grab*pearl(p-splash,2.+z*4.);
 }
 return value+grab*1.34*exp(-sq((p-goal)/37.));
}
// Timeline in seconds relative to the impact marker. Each motif has a separate decay.
vec3 jade(float x){
 return vec3(.07,.79,.78)*x+vec3(.62,.31,.32)*rise(.53,1.22,x)+vec3(.4,.1,.03)*rise(1.,1.5,x);
}
float pulse5(float t,float hold,float duration){
 return rise(-.034,.028,t)*fall(hold,duration,t);
}
float wave5(vec2 v,float radius,float width,float t,float rough){
 float n=cloud(v*.047+vec2(-t*3.,t));
 float d=length(v)-radius+rough*(n-.5);
 return (.24+1.23*n)*(.87*bell(d/width)+.29*bell(d/(width*3.1)));
}
// A moving, tapered band in the local frame of the two attachment points.
float stream5(vec2 p,vec2 a,vec2 b,float t,float bend,float width,float front,float tail){
 vec2 ab=b-a;
 float len=max(1.,length(ab));
 vec2 axis=ab/len;
 vec2 v=p-a;
 float x=dot(v,axis)/len;
 float u=sat(x);
 float y=dot(v,vec2(-axis.y,axis.x))+sin(u*3.14159)*(bend+8.*sin(u*11.-t*18.));
 float n=cloud(vec2(x*14.-t*24.,y*.07+t*3.));
 float d=length(vec2((x-u)*len,y+(n-.5)*width));
 float w=width*(.32+n+.23*sin(x*24.-t*26.));
 float gate=rise(tail-.18,tail+.015,x)*fall(front-.025,front+.066,x);
 return gate*(bell(d/max(w,1.))*(.36+1.15*n)+.27*bell(d/(width*2.7)));
}
// Individual petals, glass splinters, drops and floating sparks.
float flecks(vec2 v,float t,float radius,float drift,int kind){
 float total=0.;
 for(int i=0;i<16;i++){
  float f=float(i);
  float seed=fract(.173+f*.61803);
  float k=sat((t-.12*seed)*1.42);
  vec2 dir=vec2(cos(2.4*f),sin(2.4*f));
  vec2 delta=dir*radius*(.37+.66*seed)*(1.-pow(1.-k,3.));
  delta.y+=k*(drift+48.*k);
  vec2 j=spin(f+k*5.)*(v-delta);
  float z=0.;
  if(kind==0){
   j.x+=.016*j.y*j.y;
   z=fall(.55,1.,length(j/vec2(4.3,12.)))+.68*spark(j,22.);
  }else if(kind==1){
   float d=abs(j.x+j.y*.26)+.33*abs(j.y);
   z=fall(3.,4.,d)*.5+bell((d-4.)/1.1);
  }else if(kind==2){z=pearl(j,3.+4.*seed);}
  else{z=spark(j,33.);}
  total+=z*sin(3.14159*k);
 }
 return total;
}
float orbit5(vec2 v,float t,float h,float r,float scale){
 float y=-v.y/h;
 float a=y*9.4-t*7.;
 float x=v.x-r*sin(a);
 float f=cloud(vec2(x*.033,y*12.-t*5.));
 return rise(-.12,.15,y)*fall(.84,1.14,y)*(.55+.45*cos(a))*(bell(x/(scale*(.52+f)))+.36*bell(x/(scale*2.7)))*(.6+f);
}
float badge5(vec2 v,float t){
 vec2 z=v/vec2(66.,76.);
 float y=z.y;
 float edge=abs(z.x)+.43*pow(abs(y+.28),3.);
 float shape=max(edge-.88,max(-y-.72+.23*abs(z.x),y-1.));
 float fill=fall(-.08,.04,shape);
 float bloom=bell(shape*21.)+.29*bell(shape*6.);
 float facets=bell((abs(z.x)-.26*(1.-y))*21.)*rise(-.46,.0,y);
 return bloom+fill*(.14+.24*cloud(z*3.+t)+facets+.94*spark(v,238.));
}
float comet5(vec2 p,float t,float bend){
 float u=rise(release_time,0.,t);
 float life=rise(release_time-.012,release_time+.035,t)*fall(.0,.116,t);
 vec2 axis=(goal-hand)/max(1.,length(goal-hand));
 vec2 q=mix(hand,goal,u)-vec2(-axis.y,axis.x)*bend*sin(3.14159*u);
 return life*(stream5(p,hand,goal,t,bend,7.,u,u-.38)+spark(p-q,162.)+.83*bell(length(p-q)/21.));
}
float divine5(vec2 p,float t,float charge,float warming){
 vec2 v=p-goal;
 vec2 b=p-ground;
 float u=rise(-.02,.52,t);
 float life=pulse5(t,.14,.72);
 float result=charge+warming*.66*sun((p-hand)/68.,t*3.);
 if(spell==3){
  // Éclat
  result+=comet5(p,t,46.)+life*(1.68*spark(v,653.)+spark(spin(.78)*v,208.)+.56*wave5(v,31.+104.*u,5.,t,29.));
  result+=flecks(v,t,141.,-47.,0);
 }else if(spell==4){
  // Grâce
  result+=comet5(p,t,81.);
  vec2 q=b+vec2(0.,65.+129.*u);
  result+=life*(orbit5(q,t,243.,72.,11.)+orbit5(q,t+.45,223.,68.,8.)+.42*bell(length(v)/87.));
  result+=flecks(b+vec2(0.,94.),t,106.,-319.,0);
 }else if(spell==5){
  // Rayon divin
  float gate=rise(release_time-.02,.012,t)*fall(.21,.56,t);
  result+=gate*(stream5(p,hand,goal,t,0.,19.,1.1,-.15)+.43*stream5(p,hand,goal,t,16.,8.,1.,-.12)+spark(p-hand,298.)+spark(v,409.));
  result+=.64*life*sun(v/(51.+46.*u),-t)+flecks(v,t,88.,-107.,0);
 }else if(spell==6){
  // Halo doré
  result+=comet5(p,t,109.);
  vec2 ring=b*vec2(1.,4.);
  float r=107.+61.*u;
  result+=life*(sun(ring/r,t*1.6)+.52*wave5(ring,r,7.,t,18.));
  float rays=cloud(vec2(b.x*.083,b.y*.009+t*4.));
  result+=life*rise(.34,.81,rays)*fall(0.,31.,b.y)*fall(22.,275.,-b.y)*fall(98.,167.,abs(b.x));
  result+=flecks(b,t,139.,-264.,0);
 }else{
  // Lueur sacrée
  float cone=bell((v.x+sin(v.y*.036+t*15.)*3.)/(5.+10.*cloud(v*vec2(.08,.013)+t*7.)));
  result+=life*(cone*fall(24.,190.,abs(v.y))+.72*spark(v,487.)+sun((v+vec2(0.,70.))/47.,t));
  result+=flecks(v,t,60.,53.,0)*.71;
 }
 return result;
}
float echo5(vec2 p,float t){
 vec2 v=p-goal;
 float u=rise(-.03,.49,t);
 return comet5(p,t,32.)+pulse5(t,.06,.47)*(wave5(v,17.+133.*u,8.,t,28.)+spark(v,267.)+.32*wave5(v,11.+95.*u,4.,t,23.));
}
vec3 void5(vec2 p,float t,float charge,float warming,vec3 bg){
 vec2 v=p-goal;
 float r=length(v);
 float life=pulse5(t,.14,.72);
 float k=rise(0.,.55,t);
 float g=charge*.72+warming*wave5(p-hand,31.+11.*sin(t*12.),6.,t,28.);
 float shadow=0.;
 if(spell==8){
  // Dissonance
  g+=comet5(p,t,8.)+life*(fracture(v,t)+wave5(v*vec2(.87,1.65),28.+112.*k,5.,t,30.));
  g+=flecks(v,t,130.,-40.,1);
 }else if(spell==9){
  // Pesanteur
  vec2 b=v*vec2(1.,3.8);
  float rad=161.-95.*rise(-.06,.37,t);
  float drop=1.-rise(-.12,.34,t);
  shadow=.77*life*fall(rad*.6,rad+10.,length(b));
  g+=life*(wave5(b,rad,9.,t,32.)+fracture(b*.72,t)*.61);
  g+=pulse5(t+.09,.21,.65)*wave5((v+vec2(0.,222.*drop))*vec2(1.,3.),rad*.91,9.,t,34.);
  g+=flecks(v+vec2(0.,175.),t,92.,103.,1);
 }else if(spell==10){
  // Écho mauve
  g+=echo5(p,t)+echo5(p,t-.36666667);
 }else if(spell==11){
  // Distorsion
  vec2 q=spin(t*4.+.022*r)*v;
  float n=cloud(q*.028+t*2.);
  shadow=life*bell(r/108.)*.72;
  g+=life*(wave5(q*vec2(.81,1.72),71.+21.*k,10.,t,26.)+n*bell(q.y/16.)*fall(34.,170.,abs(q.x)));
  g+=flecks(v,t,110.,-87.,1);
 }else{
  // Voile trouble
  float n=cloud(v*vec2(.018,.035)+vec2(-t*3.,t));
  float m=exp(-sq(v/vec2(119.,50.)));
  shadow=life*m*1.55;
  g+=life*m*(.42+.85*n+.41*sin(11.*n+t*4.));
  g+=flecks(v,t,86.,-99.,3)*.65+comet5(p,t,54.);
 }
 return mix(bg,vec3(.064,.014,.134),sat(shadow))+violet(g);
}
float pressure5(vec2 p,float t,float charge,float warming){
 vec2 v=p-goal;
 float u=rise(-.04,.39,t);
 float life=pulse5(t,.2,.77);
 float front=rise(release_time,0.,t);
 float link=rise(release_time-.02,.02,t)*fall(.15,.55,t);
 float g=charge+warming*(.65*bell(length(p-tank)/48.)+.65*bell(length(p-tank2)/48.));
 if(spell==13){
  // Aspiration
  for(int i=0;i<2;i++){
   float bend=i==0?-49.:49.;
   g+=link*stream5(p,hand,goal,-t,bend,8.,front+.08,-.09);
  }
  g+=life*wave5(v*vec2(1.,2.34),107.-52.*u,8.,t,23.);
  for(int i=0;i<10;i++){
   float f=float(i);
   float b=fract(t*2.85+.17*f);
   vec2 pos=mix(goal,hand,b)+vec2(0.,sin(b*3.14159)*cos(f*2.4)*57.);
   g+=link*pearl(p-pos,6.)*sin(b*3.14159);
  }
 }else if(spell==14){
  // Carapace
  vec2 q=(p-ground+vec2(0.,202.))*vec2(1.,.75);
  float r=length(q);
  float f=pulse5(t,.57,1.21);
  float n=cloud(q*.031+t);
  float casing=rise(78.,159.,r)*fall(150.,166.,r+n*10.);
  g+=f*(.67*wave5(q,154.,5.,t,12.)+casing*(.34+.55*n+.22*cos(polar(q)*12.+t)));
  g+=f*(badge5(v,t)+.45*bell((r-125.)/33.)*rise(.45,.7,n));
  g+=flecks(v,t,141.,-64.,2);
 }else if(spell==15){
  // Onde vorace
  float rad=37.+175.*u;
  g+=life*(wave5(v*vec2(1.,3.71),rad,16.,t,64.)+spark(v,582.));
  g+=flecks(v,t,151.,-159.,2);
  float b=rise(.04,return_time,t);
  for(int i=0;i<2;i++){
   vec2 a=ground+vec2(i==0?-149.:149.,-17.);
   vec2 dest=i==0?tank:tank2;
   g+=pulse5(t-.07,.18,.5)*stream5(p,a,dest,t,i==0?37.:-37.,9.,b,b-.43);
   g+=pulse5(t-return_time,.04,.48)*spark(p-dest,255.);
  }
 }else if(spell==16){
  // Étau
  for(int i=0;i<2;i++){
   vec2 q=v;
   q.x*=i==0?-1.:1.;
   float n=cloud(q*.033+vec2(-t*5.,t));
   float edge=q.x-138.+114.*rise(-.13,.14,t)+q.y*q.y*.005;
   g+=pulse5(t+.089,.21,.6)*fall(55.,122.,abs(q.y))*(bell(edge/(8.+n*20.))+.38*bell(edge/42.)*n);
  }
  g+=flecks(v,t,138.,-39.,2)+bell((t-.15)*11.)*spark(v,612.);
 }else{
  // Garde liée
  g+=link*stream5(p,hand,goal,t,77.,14.,front+.05,-.03);
  g+=pulse5(t,.62,1.19)*badge5(v,t);
  g+=.64*flecks(v,t,82.,-158.,2);
 }
 return g;
}
float common5(vec2 p,float t,float charge,float warming){
 vec2 v=p-goal;
 float k=rise(-.035,.52,t);
 float life=pulse5(t,.18,.78);
 float g=charge*.77+warming*.65*wave5(p-hand,31.,6.,t,18.);
 if(spell==18){
  // Rondache
  float r=length(v);
  float a=polar(v);
  float edge=76.+4.*cos(10.*a);
  float stud=pow(abs(cos(a*5.)),36.)*bell((r-65.)/5.);
  float sheen=fall(59.,72.,r)*bell((v.x+.43*v.y+110.-t*328.)/25.);
  g+=pulse5(t,.57,1.17)*(.32*bell(r/70.)+wave5(v,edge,4.,t,5.)+stud+sheen+pearl(v,19.));
 }else if(spell==19){
  // Pas de côté
  for(int i=0;i<2;i++){
   vec2 q=p-(i==0?hand:goal);
   float d=t+(i==0?.23:0.);
   float n=cloud(q*vec2(.042,.005)+vec2(0.,d*7.));
   g+=pulse5(d,.16,.56)*(wave5(q*vec2(1.,3.),94.-35.*rise(0.,.39,d),9.,d,28.)+fall(62.,129.,abs(q.x))*rise(.3,.81,n)*rise(-414.,-250.,q.y)*fall(0.,24.,q.y));
  }
  g+=flecks(v,t,106.,-359.,3);
 }else if(spell==20){
  // Souffle
  vec2 q=spin(-.28)*v;
  float n=cloud(q*.02-vec2(t*4.,0.));
  for(int i=0;i<3;i++){
   float f=float(i);
   vec2 j=q-vec2(k*136.-50.*f,0.);
   g+=life*wave5(j*vec2(2.42,1.),71.+f*16.,10.,t,22.)*rise(-38.,42.,j.x+38.);
  }
  g+=life*n*.54*exp(-sq(q/vec2(161.,82.)))+comet5(p,t,16.);
 }else if(spell==21){
  // Bandage
  vec2 q=v+vec2(0.,80.);
  g+=life*(orbit5(q,t,173.,74.-k*22.,18.)+orbit5(q,t+.45,169.,78.-k*22.,13.));
  vec2 z=abs(v+vec2(0.,57.));
  g+=life*(fall(7.,10.,min(z.x,z.y))*fall(26.,32.,max(z.x,z.y))+.47*bell(length(z)/39.));
  g+=flecks(v,t,69.,-162.,3);
 }else if(spell==22){
  // Tir court
  g+=comet5(p,t,12.)+life*(spark(spin(.48)*v,390.)+.53*wave5(v,11.+78.*k,5.,t,29.))+flecks(v,t,109.,11.,3);
 }else{
  // Vigilance
  vec2 q=v+vec2(0.,51.+k*29.);
  float lid=26.*fall(0.,78.,abs(q.x))*rise(-.02,.16,t);
  float ring=bell((abs(q.y)-lid)/3.3)*fall(56.,84.,abs(q.x));
  g+=pulse5(t,.56,1.19)*(ring+wave5(q,16.,3.,t,4.)+spark(q,93.)+.36*bell(length(q)/61.));
  g+=.68*flecks(v,t,87.,-137.,3);
 }
 return g;
}

void fragment(){
 vec2 p=UV*dimensions;
 float t=age;
 float aim=rise(start_time,release_time,t);
 float charging=rise(start_time,start_time+.058,t)*fall(release_time,release_time+.093,t);
 float launch_fx=rise(release_time-.02,release_time+.035,t)*fall(-.009,.095,t);
 float travel=rise(release_time,.0,t);
 vec2 off=vec2(0.);
 if(spell==1){
  vec2 h=p-goal;
  off=spin(.75)*h*exp(-sq(h/107.))*.29*rise(-.09,.025,t)*fall(.18,.57,t);
 }
 if(spell==11){
  vec2 h=p-goal;
  off=spin(1.38)*h*exp(-sq(h/141.))*.49*pulse5(t,.13,.67);
 }
 vec3 bg=texture(capture,SCREEN_UV+off*SCREEN_PIXEL_SIZE*(1.0/max(length(dFdx(p)),.01))).rgb;
 vec3 col=bg;
 vec2 v=p-hand;
 float radius=length(v);
 float charge=charging*(.55*bell(radius/64.)+spark(v,255.)+bell(radius/(11.+aim*16.)));
 vec2 ball=mix(hand,goal,travel)+vec2(0.,-64.*sin(3.14159*travel));
 if(spell==0){
  col+=verdict(p,t)+honey(charge+charging*sun(v/(44.+aim*42.),t*2.));
 }else if(spell==1){
  col=abyss(p,t,bg);
  vec2 j=p-ball;
  float power=max(charging,launch_fx);
  float core=(18.+15.*aim)*power;
  float d=length(j)-core;
  float n=cloud(spin(t*6.+length(j)*.032)*j*.047);
  col+=violet(power*(bell((d+n*15.-9.)/8.)*1.27+.66*n*bell(d/41.)));
  col=mix(col,vec3(.047,.006,.112),power*fall(-4.,2.,d));
 }else if(spell==2){
  float flow=siphon(p,t)+charge;
  float along=sat(dot(p-hand,goal-hand)/max(1.,sq(goal-hand)));
  vec2 path=mix(hand,goal,along)-vec2(0.,sin(along*3.14159)*34.);
  flow+=launch_fx*fall(travel,travel+.13,along)*bell(length(p-path)/8.);
  flow+=charging*(.65*bell(length(p-tank)/49.)+.65*bell(length(p-tank2)/49.));
  col+=nectar(flow);
 }else if(spell<8){
  col+=honey(divine5(p,t,charge,charging));
 }else if(spell<13){
  col=void5(p,t,charge,charging,bg);
 }else if(spell<18){
  col+=nectar(pressure5(p,t,charge,charging));
 }else{
  col+=jade(common5(p,t,charge,charging));
 }
 float border=rise(0.,.04,min(UV.y,1.-UV.y))*rise(0.,.04,min(UV.x,1.-UV.x));
 vec3 fond=texture(capture,SCREEN_UV).rgb;
 COLOR=vec4(col,border*smoothstep(0.,.019,length(col-fond)));
}
