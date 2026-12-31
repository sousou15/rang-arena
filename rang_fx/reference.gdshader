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

// ── Lieur: mismas ideas, más visibles. Oscurece un poco el fondo para leerse también sobre claro.
float petalos(vec2 v,float t,float radius,float drift,float talla){
 float total=0.;
 for(int i=0;i<24;i++){
  float f=float(i);float seed=fract(.173+f*.61803);float k=sat((t-.16*seed)*1.12);
  vec2 dir=vec2(cos(2.4*f),sin(2.4*f));vec2 delta=dir*radius*(.37+.66*seed)*(1.-pow(1.-k,3.));
  delta.y+=k*(drift*(.7+.6*seed)+48.*k);delta.x+=sin(k*7.+f)*13.;
  vec2 j=spin(f+k*5.)*(v-delta)/(talla*(.75+.5*seed));
  j.x+=.016*j.y*j.y;j.x*=1.+1.2*abs(sin(f+k*7.));
  total+=(1.25*fall(.6,1.,length(j/vec2(5.,13.)))+.75*spark(j,26.))*sin(3.14159*k);
 }
 return total;
}
float acopio(vec2 v,float aim,float t){
 float s=0.;
 for(int i=0;i<16;i++){
  float f=float(i);float z=fract(f*.618+.2);float k=fract(aim*1.5+z);
  float r=pow(1.-k,1.4)*(120.+70.*z);float a=f*2.4+k*2.6;
  vec2 j=v-vec2(cos(a),sin(a))*r;
  s+=(spark(j,26.+34.*k)+.5*bell(length(j)/5.))*sin(3.14159*k);
 }
 return s;
}
float cometa(vec2 p,vec2 hand_l,vec2 goal_l,float release_time_l,float t,float bend){
 float u=rise(release_time_l,0.,t);float life=rise(release_time_l-.012,release_time_l+.035,t)*fall(.0,.15,t);
 vec2 axis=(goal_l-hand_l)/max(1.,length(goal_l-hand_l));vec2 nor=vec2(-axis.y,axis.x);
 vec2 q=mix(hand_l,goal_l,u)-nor*bend*sin(3.14159*u);
 float s=1.35*stream5(p,hand_l,goal_l,t,bend,11.,u,u-.55)+1.5*spark(p-q,330.)+1.2*bell(length(p-q)/30.)+.5*bell(length(p-q)/70.);
 for(int i=1;i<4;i++){float w=sat(u-.075*float(i));vec2 h=mix(hand_l,goal_l,w)-nor*bend*sin(3.14159*w)+nor*sin(t*40.+float(i)*2.)*13.;s+=.8*spark(p-h,90.);}
 return life*s;
}
float destello(vec2 v,float t,float a0){
 // estrella de impacto: agujas afiladas que salen disparadas
 float r=length(v);float a=polar(v)+a0;float u=rise(-.02,.26,t);float R=70.+190.*u;float R2=R*.62;
 float fina=bell(r*sin(6.*a)/6./(1.+8.*sat(1.-r/R2)))*fall(R2*.7,R2,r);
 float larga=bell(r*sin(2.*a+.4)/2./(1.+11.*sat(1.-r/R)))*fall(R*.75,R,r);
 return (.9*fina+1.25*larga)*rise(R*.55*u-14.,R*.55*u+26.,r)*(1.-.5*u);
}
float jugement(vec2 p,float t,float release_time_l,vec2 goal_l,vec2 ground_l){
 float hit=rise(-.045,.014,t)*fall(.24,.82,t);
 float opened=rise(release_time_l-.1,.005,t);
 float seal=opened*fall(.24,.68,t);
 float after=rise(.13,.24,t)*fall(.52,1.12,t);
 vec2 top=vec2(goal_l.x,goal_l.y-190.);vec2 v=p-top;vec2 b=p-ground_l;
 float s=cloud(vec2(v.x*.045,v.y*.006-t*7.));float y=sat(v.y/max(1.,ground_l.y-top.y));
 float wide=20.+25.*y+32.*bell(t*9.)+28.*s;
 float rays=cloud(vec2(v.x*.07,v.y*.006-t*3.));
 float light=bell(v.x/wide)*(s*1.0+rays*1.05+.3)+.5*bell(v.x/(wide*.34));
 light+=.5*bell(v.x/170.)*rise(.15,.83,rays)*(.48+s);
 light*=rise(-34.,14.,v.y)*fall(-6.,30.,b.y)*hit;
 vec2 disc=v/vec2(196.,66.)/(.5+.5*opened);
 light+=seal*(1.3*sun(disc,t*2.)+.55*sun(disc*1.55,-t*3.)+.38*exp(-sq(disc)*1.5));
 float radius=length(b*vec2(1.,3.86));float shock=46.+226.*(1.-exp(-4.2*max(t-.12,0.)));
 light+=after*(1.35*bell((radius-shock)/(10.+s*18.))*(.4+s)+.6*bell((radius-shock*.72)/8.)+.72*sun(b*vec2(1.,3.86)/shock,-t));
 light+=2.8*hit*spark(b,900.)+1.3*hit*exp(-sq(b/vec2(170.,62.)));
 light+=seal*.8*spark(v,300.);
 for(int i=0;i<34;i++){
  float f=float(i);float z=fract(f*.618+.03);float life=sat((t-.01-z*.3)*1.25);float side=sin(f*73.1);
  vec2 pos=ground_l+vec2(side*(48.+180.*life)+sin(f+life*6.)*26.,-life*(210.+270.*z)+92.*life*life);
  vec2 j=spin(f+life*4.2)*(p-pos)/1.35;j.x+=.018*j.y*j.y;j.x*=1.+1.4*abs(sin(f+life*6.));
  light+=(fall(.62,1.,length(j/vec2(5.,12.))+abs(j.y)*.019)*1.5+spark(j,20.))*sin(life*3.14159);
 }
 return light;
}
float efecto_lieur(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l){
 float aim=rise(start_time_l,release_time_l,t);
 float charging=rise(start_time_l,start_time_l+.058,t)*fall(release_time_l,release_time_l+.12,t);
 vec2 h=p-hand_l;float radio=length(h);
 float luz=charging*(.6*bell(radio/86.)+1.35*spark(h,420.)+1.25*bell(radio/(14.+aim*22.))+.9*acopio(h,aim,t));
 // latido en la mano al soltar
 luz+=bell((t-release_time_l-.02)*17.)*(1.1*bell((radio-30.-600.*max(t-release_time_l,0.))/14.)+1.1*spark(h,700.));
 vec2 v=p-goal_l;vec2 b=p-ground_l;float u=rise(-.02,.52,t);float life=pulse5(t,.2,.86);
 if(spell_l==0){
  // el sello flota por encima de las manos para no tapar la cara
  luz-=charging*.75*(1.35*spark(h,420.)+1.25*bell(radio/(14.+aim*22.)));
  vec2 z=h+vec2(0.,34.+26.*aim);
  luz+=charging*(1.05*sun(z/(58.+aim*50.),t*2.)+.4*spark(z,260.));
  return luz+jugement(p,t,release_time_l,goal_l,ground_l);
 }
 if(spell_l==6){
  // Halo: el aro crece por encima de las manos, tumbado, sin tapar la cara
  luz-=charging*.8*(1.35*spark(h,420.)+1.25*bell(radio/(14.+aim*22.)));
  vec2 z=(h+vec2(0.,30.+44.*aim))*vec2(1.,2.6);
  luz+=charging*(1.15*sun(z/(70.+56.*aim),t*3.)+.55*wave5(z,96.+44.*aim,6.,t,12.)+.5*spark(z,220.));
 }else{luz+=charging*.8*sun(h/(62.+34.*aim),t*3.);}
 if(spell_l==3){
  luz+=cometa(p,hand_l,goal_l,release_time_l,t,46.);
  luz+=life*(2.*spark(v,1250.)+.95*spark(spin(.78)*v,520.)+1.05*destello(v,t,t*1.4)+.9*wave5(v,38.+150.*u,8.,t,34.)+.6*bell(length(v)/60.));
  luz+=petalos(v,t,190.,-60.,1.35);
 }else if(spell_l==4){
  luz+=cometa(p,hand_l,goal_l,release_time_l,t,92.);
  vec2 q=b+vec2(0.,45.+150.*u);
  luz+=life*(1.3*orbit5(q,t,300.,96.,16.)+1.2*orbit5(q,t+.45,285.,90.,12.)+.95*orbit5(q,t+.9,270.,84.,8.)+.62*bell(length(v)/112.));
  luz+=life*(.8*sun(b*vec2(1.,3.86)/(92.+40.*u),t*1.4)+.5*bell(length(b*vec2(1.,3.86))/110.));
  luz+=1.1*petalos(b+vec2(0.,94.),t,138.,-360.,1.45);
 }else if(spell_l==5){
  float gate=rise(release_time_l-.02,.012,t)*fall(.36,.78,t);
  luz+=gate*(1.5*stream5(p,hand_l,goal_l,t,0.,31.,1.1,-.15)+.75*stream5(p,hand_l,goal_l,t,24.,12.,1.,-.12)+.75*stream5(p,hand_l,goal_l,t+.7,-24.,12.,1.,-.12)+1.3*spark(h,520.)+1.5*spark(v,820.));
  // anillos que viajan por el rayo
  vec2 ab=goal_l-hand_l;float len=max(1.,length(ab));vec2 ax=ab/len;float x=dot(h,ax);float y=dot(h,vec2(-ax.y,ax.x));
  for(int i=0;i<4;i++){float c=fract(t*2.6+float(i)*.25)*len;luz+=gate*.9*bell((length(vec2((x-c)*3.2,y))-44.)/7.);}
  luz+=life*(1.05*sun(v/(74.+66.*u),-t)+.6*wave5(v,50.+120.*u,8.,t,20.))+petalos(v,t,128.,-130.,1.35);
 }else if(spell_l==6){
  luz+=cometa(p,hand_l,goal_l,release_time_l,t,122.);
  vec2 ring=b*vec2(1.,4.);float r=128.+88.*u;
  luz+=life*(1.3*sun(ring/r,t*1.6)+.7*sun(ring/(r*.62),-t*2.2)+.95*wave5(ring,r,11.,t,20.)+.4*bell(length(ring)/(r*.8)));
  float rays=cloud(vec2(b.x*.07,b.y*.009+t*4.));
  luz+=1.45*life*rise(.3,.78,rays)*fall(0.,31.,b.y)*fall(60.,350.,-b.y)*fall(130.,218.,abs(b.x));
  // dos aros que suben por el haz
  for(int i=0;i<2;i++){float k=fract(t*1.1+.5*float(i));vec2 e=(b+vec2(0.,290.*k))*vec2(1.,4.);luz+=life*.95*(1.-k)*bell((length(e)-r*(.92-.2*k))/9.);}
  luz+=1.1*petalos(b,t,176.,-300.,1.4);
 }else{
  float cae=rise(release_time_l,-.0,t);float haz=v.x+sin(v.y*.036+t*15.)*4.;
  float cono=bell(haz/(10.+17.*cloud(v*vec2(.07,.013)+t*7.)))+.6*bell(haz/6.);
  luz+=cometa(p,hand_l,goal_l+vec2(0.,-150.),release_time_l,t,34.);
  luz+=pulse5(t,.2,.74)*(1.25*cono*fall(40.,300.,-v.y)*fall(110.,175.,v.y)+1.35*spark(v,980.)+1.15*sun((v+vec2(0.,96.))/72.,t)+.75*destello(v,t,.26)+.55*bell(length(v)/64.));
  luz+=life*.7*wave5(b*vec2(1.,3.86),30.+130.*u,8.,t,18.);
  luz+=petalos(v,t,94.,60.,1.2)*.9;
 }
 return luz;
}
vec3 sort_lieur(vec3 fondo,vec2 p,float t){
 float luz=efecto_lieur(spell,p,t,start_time,release_time,hand,goal,ground);
 return fondo*(1.0-.62*smoothstep(.03,.75,luz))+min(honey(luz),vec3(1.25));
}

// ── Lumpen: veneno líquido y humo, con alfa premultiplicado
// a encima de b, con alfa premultiplicado
vec4 sobre(vec4 a,vec4 b){return vec4(b.rgb*(1.-a.a)+a.rgb,a.a+b.a*(1.-a.a));}
vec4 brillo(float v){v=max(v,0.);return vec4(vec3(.42,.95,.10)*v+vec3(.45,.35,.35)*rise(.7,1.6,v),.45*sat(v));}
// Gota: suma al campo f y deja un brillo arriba a la izquierda
void gota(inout float f,inout float h,vec2 v,float r){
 if(r<.6){return;}
 f+=r*r/max(sq(v),.5);h=max(h,fall(.12,.27,length(v/r+vec2(.3,.36)))*rise(3.,7.,r));
}
vec4 baba(float f,float h){
 float m=rise(.84,1.02,f);
 vec3 c=mix(vec3(.09,.27,.05),vec3(.40,.78,.09),rise(1.04,1.7,f));
 c=mix(c,vec3(.72,.98,.25),rise(1.9,4.6,f));c=mix(c,vec3(.98,1.,.86),h*rise(1.05,1.5,f));
 return vec4(c*m,m);
}
// Humo de dibujo: tres tonos, borde comido por el ruido
vec4 humo(vec2 v,vec2 R,float t,float dens){
 float n=cloud(v*.017+vec2(t*.5,t*1.9));float n2=cloud(v*.036+vec2(-t*.8,t*2.6)+n*2.);
 float d=length(v/R)+(n-.5)*.95+(n2-.5)*.4;
 float m=fall(.70,.86,d);float k=n2*.65+.5*n-.28*v.y/R.y-.25*d;
 vec3 c=mix(vec3(.13,.25,.07),vec3(.34,.56,.11),rise(.16,.24,k));c=mix(c,vec3(.63,.84,.22),rise(.42,.50,k));
 float a=m*dens;return vec4(c*a,a);
}
// Charco visto en perspectiva; r es el radio en píxeles
vec4 charco(vec2 b,float r,float t,float fuerza){
 vec2 e=b*vec2(1.,3.4);float a=polar(e);float d=length(e);
 float R=r*(1.+.10*sin(a*5.+1.)+.07*sin(a*9.-2.)+.05*sin(a*3.+t*2.));
 float m=fall(-2.5,2.5,d-R)*fuerza;
 vec3 c=mix(vec3(.36,.72,.09),vec3(.10,.30,.05),rise(R*.80,R*.94,d));
 c=mix(c,vec3(.66,.95,.22),rise(.50,.60,mist(e*.030+vec2(t*.7,0.)))*fall(R*.62,R*.76,d));
 c=mix(c,vec3(.95,1.,.80),fall(2.,5.,abs(d-R*.72))*rise(.55,.8,cos(a+2.1)));
 return vec4(c*m,m);
}
// Salpicadura: n gotas que salen, frenan y caen
void salpica(inout float f,inout float h,vec2 v,float t,float vel,float sube,float talla,int n,float semilla){
 if(t<0.){return;}
 for(int i=0;i<n;i++){
  float k=float(i);float z=fract(k*.618+semilla);float a=k*2.4+semilla*9.;
  vec2 q=vec2(cos(a)*vel*(.45+.75*z),-abs(sin(a))*sube*(.5+.7*z)-sube*.25);
  vec2 w=q*t*(1.-.28*t)+vec2(0.,620.*t*t);
  float r=talla*(.45+.75*z)*rise(0.,.04,t)*fall(.34+.42*z,.62+.46*z,t);
  gota(f,h,v-w,r);
 }
}
// Burbujas que suben y revientan
vec4 burbujas(vec2 v,float t,float ancho,float alto_b,float talla,float fuerza){
 vec4 s=vec4(0.);
 for(int i=0;i<9;i++){
  float k=float(i);float z=fract(k*.618+.11);float u=fract(t*(.75+.4*z)+z);
  vec2 q=v-vec2(sin(k*2.4)*ancho*(.35+.65*z)+sin(u*8.+k)*7.,-u*alto_b);
  float r=talla*(.5+.8*z)*rise(0.,.25,u)*(1.+.5*rise(.86,1.,u));float d=length(q);float vida=fuerza*fall(.90,.99,u);
  float aro=fall(1.2,3.,abs(d-r+1.5));float luz=fall(.12,.3,length(q/max(r,1.)+vec2(.35,.4)));float a=vida*max(max(aro,luz),.30*fall(r-1.,r+1.,d));
  s=sobre(vec4(mix(vec3(.45,.82,.12),vec3(.93,1.,.70),max(luz,aro*.45))*a,a),s);
 }
 return s;
}
vec2 arco(vec2 a,vec2 b,float u,float alza){return mix(a,b,u)-vec2(0.,alza*4.*u*(1.-u));}
// 24 Dard · 25 Bave de crapaud · 26 Peau toxique · 27 Miasmes · 28 Venin latent · 29 Crachat acide
vec4 efecto_lumpen(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l){
 float aim=rise(start_time_l,release_time_l,t);
 float carga=rise(start_time_l,start_time_l+.06,t)*fall(release_time_l-.01,release_time_l+.03,t);
 float vuela=rise(release_time_l-.01,release_time_l+.01,t)*fall(-.005,.012,t);
 float u=sat((t-release_time_l)/max(-release_time_l,.01));
 vec2 h=p-hand_l;vec2 v=p-goal_l;vec2 b=p-ground_l;vec2 eje=normalize(goal_l-hand_l+vec2(.001,0.));
 vec4 s=vec4(0.);float f=0.;float l=0.;float g=0.;
 if(spell_l==24){
  // Dard: una espina goteando veneno
  vec2 q=mix(hand_l+eje*20.,goal_l,u)-vec2(0.,22.*sin(3.14159*u));float on=max(carga*rise(.25,.6,aim),vuela);
  vec2 w=p-q;float x=dot(w,eje);float y=dot(w,vec2(-eje.y,eje.x));float L=58.*mix(.7+.3*aim,1.25,vuela);
  g+=carga*(.55*bell(length(h)/46.)+.8*spark(h,150.))+vuela*(.32*bell(length(w)/46.)+1.1*bell(y/7.)*rise(-300.*u-40.,-30.,x)*fall(-20.,10.,x));
  if(vuela>.0){for(int i=1;i<7;i++){float k=float(i);float z=sat(u-.085*k);gota(f,l,p-mix(hand_l,goal_l,z)+vec2(0.,22.*sin(3.14159*z)-4.*k)+vec2(-eje.y,eje.x)*sin(k*2.6)*9.,(10.-k)*vuela*rise(0.,.1,z));}}
  for(int i=0;i<4;i++){float z=fract(aim*1.6+float(i)*.27);gota(f,l,h-vec2(sin(float(i)*2.4)*12.,6.+z*34.),7.*carga*sin(3.14159*z));}
  float hx=sat((x+L)/(2.*L));float an=13.*pow(1.-hx,.7)*rise(0.,.10,hx);float d=abs(y)-an;float m=on*fall(-1.2,1.2,d)*step(abs(x),L);
  vec3 c=mix(vec3(.96,.88,.62),vec3(.55,.90,.15),rise(.36,.52,hx));c=mix(c,vec3(.17,.23,.07),rise(-5.,-2.5,d));c=mix(c,vec3(1.),.7*fall(1.,2.4,abs(y+an*.35))*fall(.1,.9,hx));
  // impacto: pinchazo, gotas y veneno que sigue goteando
  float hit=rise(-.02,.01,t)*fall(.06,.30,t);
  g+=hit*(2.4*spark(v,950.)+1.5*spark(spin(.78)*v,420.)+1.1*bell(length(v)/62.));
  salpica(f,l,v,t,430.,380.,12.,13,.23);
  float dot_v=rise(.12,.3,t)*fall(.85,1.06,t);
  for(int i=0;i<5;i++){float k=float(i);float z=fract(t*1.25+k*.37);gota(f,l,v-vec2(sin(k*2.4+.6)*40.,-20.+z*z*170.),(9.+2.*sin(k))*dot_v*rise(0.,.18,z)*fall(.8,1.,z));}
  g+=dot_v*.30*bell(length(v)/88.);
  s=burbujas(v+vec2(0.,-26.),t,62.,190.,15.,dot_v);
  s=sobre(baba(f,l),s);s=sobre(vec4(c*m,m),s);
 }else if(spell_l==25){
  // Bave: un globo de baba en parábola que revienta en charco
  g+=carga*.35*bell(length(h)/46.);
  gota(f,l,h-eje*8.,(6.+17.*aim)*carga);gota(f,l,h-eje*4.-vec2(0.,12.+14.*aim),(4.+6.*aim)*carga);
  vec2 q=arco(hand_l,goal_l+vec2(0.,-22.),u,150.);vec2 q0=arco(hand_l,goal_l+vec2(0.,-22.),sat(u-.05),150.);vec2 dir=normalize(q-q0+vec2(.001));
  float bo=sin(u*26.);vec2 w=p-q;vec2 r=vec2(dot(w,dir),dot(w,vec2(-dir.y,dir.x)))/vec2(1.+.20*bo,1.-.16*bo);
  if(vuela>0.){
   gota(f,l,r,37.*vuela);gota(f,l,r+vec2(27.,9.*bo),20.*vuela);gota(f,l,r+vec2(46.,-10.*bo),12.*vuela);
   for(int i=1;i<7;i++){float k=float(i);float z=sat(u-.075*k-.05);gota(f,l,p-arco(hand_l,goal_l,z,150.)-vec2(sin(k*2.3)*13.,4.*k),(14.-1.6*k)*vuela*rise(0.,.08,z));}
   g+=vuela*.28*bell(length(w)/66.);
  }
  float R=rise(-.01,.03,t)*(70.+165.*(1.-exp(-9.*max(t,0.))))*fall(1.02,1.14,t);
  float vivo=fall(.80,1.05,t);
  s=charco(b,R,t,rise(-.01,.02,t)*vivo);
  // corona de baba
  if(t>0.){
   for(int i=0;i<15;i++){float k=float(i);float z=fract(k*.618+.4);float a=k*2.4;float al=(110.+190.*fract(z*4.3))*sin(3.14159*sat(t/(.34+.22*z)));vec2 c=vec2(cos(a),sin(a)*.28)*(38.+190.*(1.-exp(-5.*t))*(.55+.5*z))-vec2(0.,al);
    float ta=(7.+9.*z)*fall(.32+.2*z,.40+.22*z,t);gota(f,l,b-c,ta);gota(f,l,b-c*vec2(.95,.84),ta*.62);gota(f,l,b-c*vec2(.90,.62),ta*.42);}
   gota(f,l,b+vec2(0.,130.*sin(3.14159*sat(t/.30))),24.*fall(.16,.30,t));
  }
  g+=rise(-.02,.01,t)*fall(.03,.34,t)*(1.0*bell(length(b*vec2(1.,2.))/120.)+1.4*spark(b,700.));
  s=sobre(burbujas(b+vec2(0.,6.),t*.8,150.,46.,17.,rise(.2,.34,t)*vivo),s);
  s=sobre(baba(f,l),s);
 }else if(spell_l==26){
  // Peau toxique: las verrugas supuran, se hincha y revienta en anillo
  vec2 c=b+vec2(0.,150.);
  for(int i=0;i<16;i++){float k=float(i);float z=fract(k*.618+.2);float a=k*2.4+aim*2.2;float r=(210.-95.*aim)*(.75+.4*z);gota(f,l,c-vec2(cos(a)*r*.62,sin(a)*r*.86),(5.+9.*z)*carga*rise(z*.4,z*.4+.25,aim));}
  g+=carga*(.22*aim*bell((length(c/vec2(120.,180.))-.95)*4.)+.4*bell((length(b*vec2(1.,3.4))-(230.-150.*aim))/12.));
  float U=1.-exp(-4.6*max(t,0.));float on=rise(-.02,.01,t);
  float e=length(b*vec2(1.,3.4));float n=cloud(b*vec2(.03,.09)+t);
  float aro=60.+225.*U;float A=on*fall(.42,.72,t);
  float gr=(26.*(1.-.55*U)+10.*n)-abs(e-aro-14.*sin(polar(b*vec2(1.,3.4))*9.));float ma=A*rise(-2.,2.,gr);
  s=vec4(mix(vec3(.10,.30,.05),vec3(.50,.88,.13),rise(3.,9.,gr))*ma,ma);
  if(t>0.){for(int i=0;i<18;i++){float k=float(i);float z=fract(k*.618+.07);float a=k*.698+.2;float x=t/(.42+.24*z);vec2 dir=vec2(cos(a),sin(a)*.30);vec2 w=vec2(sign(dir.x)*(78.+40.*abs(dir.x)),0.)*(1.-sat(x*3.))*.6+dir*(120.+210.*(1.-exp(-3.4*t)))*(.75+.3*z)-vec2(0.,(40.+210.*z)*(1.-x)+(130.+120.*fract(z*7.))*4.*x*(1.-x)*.55);
   float ta=(6.+9.*fract(z*5.))*fall(.82,1.,x)*rise(0.,.05,t)*rise(40.,80.,abs(w.x)+max(w.y+20.,0.)*3.);gota(f,l,b-w,ta);gota(f,l,b-w*vec2(.91,.95),ta*.55);}}
  g+=on*fall(.02,.34,t)*(.50*bell((length(c/vec2(125.,195.))-.92)*5.)+1.1*bell((e-aro)/22.));
  // el aura se queda pegada alrededor, sin tapar el cuerpo
  float vivo=rise(.05,.22,t)*fall(.86,1.24,t);vec4 hu=humo(c,vec2(178.,226.),t,.62*vivo);hu*=1.-.86*bell(length(c/vec2(86.,165.)));
  s=sobre(hu,s);s=sobre(burbujas(b+vec2(0.,30.),t,128.,300.,16.,vivo),s);s=sobre(baba(f,l),s);
 }else if(spell_l==27){
  // Miasmes: el frasco gira, se rompe y deja la nube
  g+=carga*.5*bell(length(h)/50.);
  vec2 q=arco(hand_l,goal_l+vec2(0.,-10.),u,135.);vec2 w=spin(u*15.)*(p-q);
  g+=vuela*.34*bell(length(p-q)/56.);
  for(int i=1;i<6;i++){float z=sat(u-.07*float(i));gota(f,l,p-arco(hand_l,goal_l,z,135.)-vec2(0.,3.*float(i)),(8.-float(i))*vuela*rise(0.,.08,z));}
  float bo=length(w)-19.;float cu=max(abs(w.x)-7.,abs(w.y+25.)-10.);float co=max(abs(w.x)-6.,abs(w.y+38.)-6.);
  float d=min(bo,cu);float mv=vuela*fall(-1.2,1.2,d);
  vec3 c=mix(vec3(.80,.95,.88),vec3(.55,.95,.12),rise(-4.,-1.,w.y)*fall(-4.5,-2.5,bo));c=mix(c,vec3(.12,.25,.13),rise(-3.4,-1.6,d));c=mix(c,vec3(1.),fall(.16,.3,length(w/19.+vec2(.4,.38))));
  float mc=vuela*fall(-1.,1.,co);vec4 fr=sobre(vec4(vec3(.62,.38,.18)*mc,mc),vec4(c*mv,mv));
  float on=rise(-.01,.02,t);float vivo=fall(.92,1.38,t);float U=1.-exp(-4.2*max(t,0.));
  s=charco(b,on*(40.+175.*U),t,on*vivo*.92);
  // cinco bocanadas, de atrás adelante
  if(t>-.01){for(int i=0;i<6;i++){float k=float(i);float z=fract(k*.618+.3);float a=k*2.4+.5;float na=sat((t-.05*z)*3.);
   vec2 pos=vec2(cos(a)*138.*U*(k<1.?.0:1.),sin(a)*34.*U-46.-62.*z*U-34.*t);
   s=sobre(humo(b-pos+vec2(k*61.,0.)*0.,vec2(88.+38.*z,72.+30.*z)*(.35+.65*na)*(1.+.22*t),t+k*3.7,.86*na*vivo),s);}}
  g+=on*fall(.02,.30,t)*(1.4*bell(length(b+vec2(0.,20.))/90.)+2.*spark(b+vec2(0.,14.),800.));
  // cristales
  if(t>0.){for(int i=0;i<11;i++){float k=float(i);float z=fract(k*.618+.5);float a=k*2.4;vec2 pos=vec2(cos(a)*300.*(.4+.7*z)*t,-(330.*z+210.)*t+720.*t*t);vec2 j=spin(k+t*13.)*(b-pos+vec2(0.,16.));float m=fall(-1.,1.,max(abs(j.x)*1.7+j.y*.6,abs(j.y))-(9.+7.*z))*fall(.38,.52,t);s=sobre(vec4(mix(vec3(.72,.95,.85),vec3(1.),rise(0.,4.,j.x))*m,m),s);}}
  salpica(f,l,b+vec2(0.,14.),t,360.,360.,13.,10,.61);
  s=sobre(burbujas(b+vec2(0.,20.),t,140.,210.,14.,rise(.18,.35,t)*vivo),s);s=sobre(baba(f,l),s);s=sobre(fr,s);
 }else if(spell_l==28){
  // Venin latent: una serpiente de veneno que se enrosca y se mete en el pecho
  for(int i=0;i<9;i++){float k=float(i);float a=k*.698+aim*9.;float r=(66.-40.*aim)*(1.+.2*sin(k*3.));gota(f,l,h-vec2(cos(a)*r,sin(a)*r*.72),(4.+4.*aim)*carga);}
  gota(f,l,h,(5.+17.*aim)*carga);g+=carga*(.7*bell(length(h)/60.)+.8*spark(h,240.));
  float len=max(1.,length(goal_l-hand_l));vec2 no=vec2(-eje.y,eje.x);
  float ojo=0.;float nuca=0.;
  if(vuela>0.){
   for(int i=0;i<17;i++){float k=float(i);float z=u-.034*k;if(z>0.){float on=vuela*rise(0.,.04,z);vec2 q=mix(hand_l,goal_l,z)+no*sin(z*15.)*34.*sin(3.14159*sat(z*1.1));gota(f,l,p-q,(k<1.?25.:17.5-.75*k)*on);}}
   vec2 q=mix(hand_l,goal_l,u)+no*sin(u*15.)*34.*sin(3.14159*sat(u*1.1));vec2 w=p-q;vec2 r=vec2(dot(w,eje),dot(w,no));ojo=vuela*fall(3.6,5.4,length(vec2(r.x-7.,abs(r.y)-10.)));nuca=vuela*.34*bell(length(w)/62.);
  }
  g+=nuca;
  // se enrosca alrededor del cuerpo y aprieta
  float en=rise(-.01,.03,t)*fall(.46,.56,t);
  if(en>0.){for(int i=0;i<30;i++){float k=float(i)/30.;float a=k*12.6-t*13.;float ap=rise(.12,.50,t);float r=mix(82.,8.,ap);float y=mix(86.-172.*k,0.,ap);float ca=cos(a);
   float ta=(16.-9.*k)*en*mix(1.,.8,ap)*(sin(a)>0.?1.:.0);gota(f,l,v-vec2(ca*r,y+sin(a)*r*.24),ta);}}
  g+=rise(-.02,.01,t)*fall(.02,.26,t)*(1.*bell(length(v)/80.)+1.5*spark(v,520.));
  // el veneno queda dentro, latiendo
  float la=rise(.44,.52,t)*fall(.96,1.07,t);float pu=pow(abs(sin((t-.48)*12.)),6.);
  vec2 go=v/vec2(1.,1.12);float cola=sat(-go.y/34.);gota(f,l,vec2(go.x*(1.+1.6*cola),go.y*(1.-.30*cola)),(21.+7.*pu)*la);
  g+=la*(.55+.6*pu)*bell(length(v)/66.);
  for(int i=0;i<2;i++){float k=t-.50-.26*float(i);g+=rise(0.,.02,k)*fall(.10,.30,k)*1.1*bell((length(v)-26.-430.*max(k,0.))/9.);}
  s=baba(f,l);s=sobre(vec4(vec3(.16,.10,.03)*ojo,ojo),s);
 }else{
  // Crachat: chorro recto de ácido que quema las piernas
  gota(f,l,h-eje*6.,(3.+11.*aim)*carga);g+=carga*.35*bell(length(h)/40.);
  float ja=rise(release_time_l-.01,release_time_l+.01,t)*fall(.03,.13,t);
  if(ja>0.){float co=rise(-.02,.12,t);vec2 no=vec2(-eje.y,eje.x);
   for(int i=0;i<20;i++){float k=float(i)/19.;float z=mix(co,min(u*1.04,1.),k);gota(f,l,p-mix(hand_l,goal_l,z)+vec2(0.,16.*sin(3.14159*z))-no*sin(k*23.-t*50.)*5.,(5.+13.*k*k+4.5*sin(k*37.-t*70.))*ja);}
   for(int i=0;i<8;i++){float k=float(i);float z=mix(co,min(u*1.1,1.),fract(k*.618+.2));gota(f,l,p-mix(hand_l,goal_l,z)+vec2(0.,16.*sin(3.14159*z))-no*(sin(k*2.4)*26.*(.3+z)),(4.+3.*sin(k*5.))*ja);}
   g+=ja*.5*bell(dot(h,no)/26.)*rise(-10.,20.,dot(h,eje))*fall(-10.,30.,dot(h,eje)-u*length(goal_l-hand_l));}
  float on=rise(-.01,.02,t);float vivo=fall(.80,1.06,t);
  s=charco(b,on*(20.+125.*rise(.10,.62,t)),t,rise(.08,.2,t)*vivo);
  g+=on*fall(.02,.28,t)*(1.3*bell(length(v)/70.)+2.2*spark(v,760.));
  // abanico de salpicaduras en la dirección del chorro
  if(t>0.){for(int i=0;i<16;i++){float k=float(i);float z=fract(k*.618+.15);vec2 dir=spin((z-.5)*3.0)*vec2(eje.x,-.35);vec2 q=dir*(230.+400.*fract(k*.37))*t*(1.-.35*t)+vec2(0.,560.*t*t);gota(f,l,v-q,(6.+9.*fract(k*.81))*fall(.30,.52+.2*z,t));}}
  // regueros que bajan por las piernas
  for(int i=0;i<6;i++){float k=float(i);float z=fract(t*1.5+k*.29);vec2 q=vec2(sin(k*2.4)*42.,-18.+z*z*max(ground_l.y-goal_l.y,40.));gota(f,l,v-q,(8.+3.*sin(k*3.))*on*rise(.1,.2,t)*vivo*rise(0.,.15,z)*fall(.86,1.,z));}
  s=sobre(s,vec4(0.));
  // vapor del ácido
  for(int i=0;i<4;i++){float k=float(i);float z=fract(t*.9+k*.25);s=sobre(humo(v-vec2(sin(k*2.6)*56.+sin(z*5.+k)*10.,30.-z*210.),vec2(26.+38.*z,36.+34.*z),t+k*5.,.62*rise(.10,.24,t)*vivo*rise(0.,.2,z)*fall(.5,1.,z)),s);}
  s=sobre(baba(f,l),s);
 }
 return sobre(s,brillo(g));
}

// ── Flambeur ──
// Calor: suma al campo f. La lengua se alarga hacia arriba
void llama(inout float f,vec2 v,float r){
 if(r<.6){return;}
 v.y*=v.y<0.?.43:1.30;float d=max(0.,1.-.215*sq(v)/(r*r));f+=1.75*d*d*d;
}
// Fuego a partir del calor. q: punto fijo al suelo; sangre: 0 naranja, 1 rojo vivo
vec4 fuego(float f,vec2 q,float t,float sangre){
 if(f<.16){return vec4(0.);}
 f=1.95*(1.-exp(-f*.72));
 float n=cloud(vec2(q.x*.019,q.y*.012+t*4.6));float n2=mist(vec2(q.x*.050+n*2.5,q.y*.030+t*8.5));
 float k=f*(.26+1.12*n)+(n2-.5)*.66*sat(f)-.10;
 float m=rise(.40,.47,k);
 vec3 c=mix(vec3(.46,.03,.02),vec3(.98,.24,.02),rise(.54,.62,k));c=mix(c,vec3(1.,.58,.06),rise(.90,1.01,k));c=mix(c,vec3(1.,.93,.55),rise(1.40,1.56,k));
 vec3 s=mix(vec3(.34,.0,.03),vec3(.86,.03,.07),rise(.54,.62,k));s=mix(s,vec3(1.,.22,.13),rise(.80,.92,k));s=mix(s,vec3(1.,.83,.60),rise(1.26,1.44,k));
 c=mix(c,s,sangre);return vec4(c*m,m*.97);
}
vec4 ardor(float v,float sangre){v=max(v,0.);vec3 c=mix(vec3(1.,.42,.07),vec3(1.,.10,.12),sangre);return vec4(c*v+vec3(.7,.5,.3)*rise(.8,1.9,v),.34*sat(v));}
// Ascuas: chispas que suben y se apagan
float ascuas(vec2 v,float t,float ancho,float alto_b,float talla,int n,float semilla){
 float s=0.;
 for(int i=0;i<n;i++){float k=float(i);float z=fract(k*.618+semilla);float u=fract(t*(.9+.7*z)+z*3.);
  vec2 q=v-vec2(sin(k*2.4+semilla)*ancho*(.35+.65*z)+sin(u*7.+k)*13.,-u*alto_b*(.6+.6*z));
  s+=rise(0.,.10,u)*fall(.55,1.,u)*bell(length(q*vec2(1.25,.72))/(talla*(.6+.7*z)*(1.1-.7*u)));}
 return s;
}
// Chispas que salen disparadas en estrella y caen
float chispas(vec2 v,float t,vec2 dir,float abre,float vel,int n,float semilla){
 if(t<0.||t>.75){return 0.;}
 float s=0.;
 for(int i=0;i<n;i++){float k=float(i);float z=fract(k*.618+semilla);float w=fract(k*.37+semilla*2.);vec2 d=spin((z-.5)*abre)*dir;
  vec2 q=d*vel*(.35+.85*w)*t*(1.-.45*t)+vec2(0.,380.*t*t);vec2 e=normalize(d*vel*(.35+.85*w)*(1.-.9*t)+vec2(0.,760.*t));vec2 r=v-q;
  float x=dot(r,e);float y=dot(r,vec2(-e.y,e.x));s+=fall(.28+.3*w,.42+.32*w,t)*bell(y/2.7)*bell(x/(9.+15.*w));}
 return s;
}
vec4 hollin(vec2 v,vec2 R,float t,float dens){vec4 h=humo(v,R,t,dens);float l=dot(h.rgb,vec3(.34));return vec4(mix(vec3(.13,.10,.10)*h.a,vec3(.36,.28,.26)*h.a,sat(l*2.2/max(h.a,.01))),h.a);}
// Quemadura en el suelo con grietas de lava. e: suelo en planta
vec4 brasa_suelo(vec2 b,float R,float t,float vivo,float sangre){
 vec2 e=b*vec2(1.,3.4);float d=length(e);float a=polar(e);if(d>R*1.25){return vec4(0.);}
 float borde=R*(.88+.14*sin(a*5.+.7)+.09*sin(a*11.-1.));float m=fall(-5.,5.,d-borde)*vivo;
 float g=9.;for(int i=0;i<7;i++){float k=float(i);float an=k*.8976+.35*sin(k*3.1);vec2 u=vec2(cos(an),sin(an));float x=dot(e,u);float y=dot(e,vec2(-u.y,u.x))+(mist(vec2(x*.045,k*7.))-.5)*34.;if(x>0.){g=min(g,abs(y)/(1.+5.5*sat(1.-x/(R*(.75+.3*sin(k*2.))))));}}
 float la=fall(.7,1.7,g)*fall(R*.78,R*1.0,d);
 vec3 c=mix(vec3(.10,.05,.05),vec3(.23,.09,.06),mist(e*.05));vec3 lava=mix(mix(vec3(.9,.16,.02),vec3(.86,.03,.05),sangre),vec3(1.,.80,.35),fall(.3,.9,g));
 float pu=.72+.28*sin(t*9.+d*.05);c=mix(c,lava*pu,la);return vec4(c*m,m*.92);
}
// 30 Flambade · 31 Sang brûlant · 32 Aura de sang · 33 Ruée furieuse · 34 Rage du Terne · 35 Fournaise
vec4 efecto_flambeur(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l,vec2 origen){
 float aim=rise(start_time_l,release_time_l,t);
 float carga=rise(start_time_l,start_time_l+.08,t)*fall(release_time_l,release_time_l+.05,t);
 float vuela=rise(release_time_l-.01,release_time_l+.01,t)*fall(0.,.03,t);
 float u=sat((t-release_time_l)/max(-release_time_l,.01));float on=rise(-.012,.012,t);
 vec2 h=p-hand_l;vec2 v=p-goal_l;vec2 b=p-ground_l;vec2 eje=normalize(goal_l-hand_l+vec2(.001,0.));vec2 no=vec2(-eje.y,eje.x);
 vec4 s=vec4(0.);float f=0.;float g=0.;float sa=0.;
 if(spell_l==30){
  // Flambade: el puño prende, cruza y revienta en abanico al otro lado
  llama(f,h-vec2(0.,6.),(15.+17.*aim)*carga);
  for(int i=0;i<5;i++){float k=float(i);float z=fract(t*2.6+k*.31);llama(f,h-vec2(sin(k*2.6+t*9.)*17.,-z*58.),(12.-7.*z)*carga*aim);}
  g+=carga*(.50*bell(length(h)/70.)+.7*spark(h,240.*aim+1.))+ascuas(h,t,46.,120.,3.4,7,.3)*carga;
  if(vuela>0.){for(int i=0;i<9;i++){float k=float(i);float z=sat(u-.085*k);llama(f,p-mix(hand_l,goal_l,z)-no*sin(k*2.1)*7.,(34.-2.6*k)*vuela);}}
  float cae=fall(.10,.52,t);float ex=1.-exp(-9.*max(t,0.));
  if(t>-.012){
   for(int i=0;i<15;i++){float k=float(i);float z=fract(k*.618+.13);float w=fract(k*.37+.2);vec2 d=spin((z-.5)*1.75)*eje;vec2 q=d*(26.+205.*w)*ex-vec2(0.,(20.+66.*z)*t*2.2);
    llama(f,v-q,(43.-19.*w)*on*fall(.10+.22*(1.-w),.34+.26*(1.-w),t));}
   llama(f,v,62.*on*fall(.02,.24,t));
   for(int i=0;i<5;i++){float k=float(i);llama(f,v-vec2(sin(k*2.4)*42.,26.+18.*cos(k*1.7)),(21.+3.*sin(t*17.+k*2.))*rise(.12,.3,t)*fall(.62,1.0,t));}
  }
  float aro=30.+250.*ex;g+=on*fall(.02,.24,t)*(1.5*spark(v,1500.)+1.2*spark(spin(.78)*v,620.)+.9*bell((length(v*vec2(1.,1.1))-aro)/(15.*(1.-.6*ex)))+.9*bell(length(v)/110.));
  g+=1.25*chispas(v,t,eje,2.7,620.,16,.41)+on*fall(.6,1.05,t)*(.8*ascuas(v,t,96.,230.,3.6,9,.7)+.26*bell(length(v)/120.));
  s=hollin(v-vec2(eje.x*40.*ex,-60.-150.*t),vec2(66.,58.)*(.5+1.1*ex),t,.55*rise(.14,.3,t)*fall(.45,.92,t));
 }else if(spell_l==31){
  // Sang brûlant: látigo de sangre ardiendo que engancha y tira
  sa=1.;float len=max(1.,length(goal_l-hand_l));
  llama(f,h,(10.+15.*aim)*carga);
  for(int i=0;i<8;i++){float k=float(i);float a=k*.785+aim*7.;float r=(74.-52.*aim)*(1.+.15*sin(k*3.));llama(f,h-vec2(cos(a)*r,sin(a)*r*.8),(5.+5.*aim)*carga);}
  g+=carga*(.45*bell(length(h)/64.)+.6*spark(h,180.));
  float tira=rise(.10,.30,t);float vive=rise(release_time_l-.01,release_time_l+.01,t)*fall(.34,.46,t);
  if(vive>0.){float ten=mix(1.,.06,max(tira,rise(-.01,.09,t)));float pun=t<0.?u:1.;
   for(int i=0;i<30;i++){float k=float(i)/29.;float x=k*pun;float am=(36.+22.*(1.-u))*ten*sin(3.14159*k);vec2 q=mix(hand_l,goal_l,x)+no*sin(k*10.5-t*34.)*am+vec2(0.,14.*ten*sin(3.14159*x));llama(f,p-q,(12.5+4.5*sin(k*19.-t*46.)+9.*rise(.86,1.,k)*(1.-on))*vive);}
   float d=dot(h,no);float x=dot(h,eje);g+=vive*.30*bell(d/30.)*rise(-20.,20.,x)*fall(-10.,20.,x-len*pun);}
  // se enrosca en la presa mientras dura el tirón
  float en=on*fall(.36,.50,t);
  if(en>0.){for(int i=0;i<22;i++){float k=float(i)/22.;float a=k*12.6-t*15.;float r=mix(66.,46.,rise(.05,.3,t));float del=sin(a)>-.15?1.:.25;llama(f,v-vec2(cos(a)*r,(k-.5)*104.+sin(a)*r*.24),(11.-2.*k)*en*del);}}
  g+=on*fall(.02,.26,t)*(1.4*spark(v,900.)+.9*bell(length(v)/92.))+chispas(v,t,-eje,3.6,430.,12,.17);
  float re=rise(.32,.40,t)*fall(.44,.62,t);llama(f,v,58.*re);g+=re*(.9*spark(v,1000.)+.6*bell(length(v)/110.))+chispas(v,t-.36,vec2(0.,-1.),6.2,470.,14,.63);
  for(int i=0;i<5;i++){float k=float(i);float z=fract(t*1.15+k*.27);llama(f,v-vec2(sin(k*2.4)*44.,-22.+z*z*150.),(8.5+2.*sin(k))*rise(.42,.55,t)*fall(.8,1.05,t)*rise(0.,.16,z)*fall(.75,1.,z));}
  g+=.7*ascuas(v,t,80.,190.,3.2,8,.2)*rise(.3,.5,t)*fall(.75,1.05,t);
 }else if(spell_l==32){
  // Aura de sang: se la traga hacia dentro y estalla en columna; la llama se queda pegada al cuerpo
  sa=1.;vec2 c=b+vec2(0.,175.);
  for(int i=0;i<18;i++){float k=float(i);float z=fract(k*.618+.2);float a=k*2.4+aim*2.6;float r=(280.-210.*rise(z*.35,1.,aim))*(.75+.4*z);llama(f,c-vec2(cos(a)*r*.70,sin(a)*r*.92),(6.+7.*z)*carga*rise(z*.35,z*.35+.2,aim));}
  g+=carga*(.38*aim*bell(length(c/vec2(120.,185.)))+.5*bell((length(b*vec2(1.,3.4))-(260.-190.*aim))/13.));
  float U=1.-exp(-6.5*max(t,0.));float e=length(b*vec2(1.,3.4));float vive=fall(.90,1.26,t);
  if(t>-.012){
   for(int i=0;i<20;i++){float k=float(i);float z=fract(k*.618+.35);float a=k*.3142*2.+.2;float ca=cos(a);float sb=fract(t*1.35+z);float r=mix(92.,118.,sin(k*1.7)*.5+.5);
    vec2 q=vec2(ca*r*(1.-.34*sb),sin(a)*r*.27-sb*330.*(.55+.45*U));float del=sin(a)>0.?.62:1.;
    llama(f,b-q,(31.-17.*sb)*on*vive*rise(0.,.12,sb)*mix(1.,del*rise(34.,86.,abs(b.x)+max(b.y+40.,0.)*4.),rise(.10,.26,t)));}
   for(int i=0;i<6;i++){float k=float(i);llama(f,b-vec2(sin(k*1.9)*44.,-60.-70.*k*U),(56.-5.*k)*on*fall(.04,.24,t));}
  }
  g+=on*fall(.03,.34,t)*(1.3*bell((e-60.-330.*U)/20.)+.85*bell((length(c/vec2(125.,205.))-.95)*4.5)+1.2*spark(c,1500.));
  g+=vive*on*(.23*bell((length(c/vec2(112.,190.))-1.)*3.2)*(.8+.2*sin(t*14.))+.95*ascuas(b+vec2(0.,30.),t,140.,400.,3.8,13,.5))+chispas(c,t,vec2(0.,-1.),5.6,560.,16,.9);
  s=brasa_suelo(b,on*(60.+100.*U),t,on*fall(.92,1.26,t)*.85,1.);
 }else if(spell_l==33){
  // Ruée: hand_l sigue al cuerpo; deja el camino ardiendo desde la casilla de salida
  vec2 pie=hand_l+vec2(0.,92.);vec2 cam=pie-origen;float L=max(1.,length(cam));vec2 di=cam/L;vec2 w=p-origen;
  float corre=rise(start_time_l,start_time_l+.06,t)*fall(.02,.14,t);
  if(corre>0.){for(int i=0;i<10;i++){float k=float(i);float at=26.+17.*k;llama(f,h+di*at-vec2(0.,-18.+15.*sin(k*2.3)+4.*k),(31.-2.3*k)*corre*rise(0.,50.,L-at*.5));}
   g+=corre*(.34*bell(length(h+di*20.)/118.)+.9*bell((dot(p-hand_l,vec2(-di.y,di.x))+22.*sin(floor(dot(p-hand_l,di)*.02)*4.))/5.)*rise(-260.,-60.,dot(p-hand_l,di))*fall(-70.,-20.,dot(p-hand_l,di)));}
  for(int i=0;i<13;i++){float k=float(i)/12.;float llega=rise(k*L-12.,k*L+16.,L)*rise(start_time_l+.5*k*(-start_time_l),start_time_l+.5*k*(-start_time_l)+.10,t);
   float mu=fall(.10+.34*k,.46+.42*k,t);llama(f,w-di*k*L-vec2(sin(k*40.)*13.,3.*sin(k*23.)),(25.+5.*sin(k*31.+t*16.))*llega*mu);}
  float x=dot(w,di);float y=dot(w,vec2(-di.y,di.x));float hu=fall(6.,13.,abs(y)+5.*mist(vec2(x*.05,3.)))*rise(-14.,10.,x)*fall(-6.,14.,x-L)*rise(start_time_l+.05,start_time_l+.2,t)*fall(.60,.98,t);
  s=vec4(mix(vec3(.10,.05,.05),vec3(.95,.24,.03),fall(2.,5.,abs(y+6.*sin(x*.06))))*hu,hu*.8);
  // frenazo: ola de fuego por delante
  float ex=1.-exp(-8.*max(t,0.));vec2 bp=p-pie;
  if(t>-.012){for(int i=0;i<13;i++){float k=float(i);float z=fract(k*.618+.4);float a=(z-.5)*2.7;vec2 d=vec2(cos(a)*di.x-sin(a)*di.y*1.8,(sin(a)*di.x+cos(a)*di.y)*.62);
    llama(f,bp-d*(34.+155.*(.55+.6*fract(k*.37)))*ex+vec2(0.,20.*z),(37.-13.*z)*on*fall(.10+.14*z,.36+.20*z,t));}}
  g+=on*fall(.02,.28,t)*(1.2*bell((length(bp*vec2(1.,3.))-30.-230.*ex)/17.)+.8*spark(bp+vec2(0.,40.),1300.))+chispas(bp,t,normalize(di+vec2(0.,-.9)),2.9,600.,16,.3)+.6*ascuas(bp,t,110.,220.,3.4,9,.8)*on*fall(.6,1.,t);
  s=sobre(hollin(bp+vec2(0.,40.+110.*t),vec2(105.,42.)*(.5+.9*ex),t,.42*rise(.08,.24,t)*fall(.36,.85,t)),s);
 }else if(spell_l==34){
  // Rage: los dos puños caen y el suelo se abre bajo la víctima
  llama(f,h-vec2(0.,8.),(18.+26.*aim)*carga);for(int i=0;i<7;i++){float k=float(i);float z=fract(t*2.4+k*.29);llama(f,h-vec2(sin(k*2.6+t*7.)*25.,-z*88.),(16.-9.*z)*carga*aim);}
  g+=carga*(.55*bell(length(h)/92.)+.8*spark(h,420.*aim+1.))+ascuas(h,t,64.,160.,3.8,8,.1)*carga;
  if(vuela>0.){for(int i=0;i<11;i++){float k=float(i);float z=sat(u-.075*k);llama(f,p-mix(hand_l,ground_l,z)+no*sin(k*1.9)*9.+vec2(0.,40.*sin(3.14159*z)),(42.-2.6*k)*vuela);}}
  float ex=1.-exp(-7.*max(t,0.));float vive=fall(.84,1.06,t);s=brasa_suelo(b,on*(70.+190.*ex),t,on*vive,0.);
  if(t>-.012){
   for(int i=0;i<9;i++){float k=float(i);float z=k/8.;float sube=1.-exp(-(8.-3.*z)*max(t,0.));llama(f,b-vec2(sin(k*2.1+t*5.)*15.*z,-(20.+300.*z)*sube),(74.-40.*z)*on*fall(.16+.16*(1.-z),.42+.22*(1.-z),t));}
   for(int i=0;i<12;i++){float k=float(i);float a=k*.5236+.2;float r=(60.+140.*ex);float al=sin(3.14159*sat(t/(.52+.16*sin(k*2.))));llama(f,b-vec2(cos(a)*r,sin(a)*r*.29-46.*al),(27.+7.*sin(k*3.))*on*fall(.30,.62+.2*sin(k),t));}
   for(int i=0;i<7;i++){float k=float(i);llama(f,b-vec2(sin(k*2.4)*118.,cos(k*2.4)*26.),(19.+4.*sin(t*15.+k*2.))*rise(.2,.4,t)*vive);}
  }
  float aro=length(b*vec2(1.,3.4));g+=on*fall(.02,.32,t)*(1.6*spark(b+vec2(0.,30.),2300.)+1.3*bell((aro-40.-380.*ex)/22.)+.9*bell(length(b+vec2(0.,70.))/150.))+1.2*chispas(b+vec2(0.,20.),t,vec2(0.,-1.),2.6,840.,20,.55);
  // cascotes
  if(t>0.&&t<.62){for(int i=0;i<10;i++){float k=float(i);float z=fract(k*.618+.5);float a=k*2.4;vec2 q=vec2(cos(a)*360.*(.4+.7*z)*t,-(520.*z+300.)*t+980.*t*t);vec2 j=spin(k+t*11.)*(b-q+vec2(0.,10.));float ta=7.+9.*z;float m=fall(-1.,1.,max(abs(j.x)*1.2+j.y*.4,abs(j.y))-ta)*fall(.48,.60,t);vec3 c=mix(vec3(.17,.10,.09),vec3(.42,.20,.12),step(0.,j.x+j.y*.5));c=mix(c,vec3(1.,.42,.06),fall(1.,2.6,abs(j.y+j.x*.3))*.9);s=sobre(vec4(c*m,m),s);}}
  g+=vive*on*(.9*ascuas(b,t,150.,300.,4.,12,.3)+.22*bell(length(b*vec2(1.,2.))/170.));
  s=sobre(hollin(b+vec2(0.,190.+130.*t),vec2(120.,92.)*(.5+.8*ex),t,.55*rise(.22,.4,t)*fall(.5,.98,t)),s);
 }else{
  // Fournaise: el puño abre un anillo; seis bocas de fuego alrededor y brasas en el suelo
  llama(f,h-vec2(0.,6.),(16.+22.*aim)*carga);for(int i=0;i<6;i++){float k=float(i);float z=fract(t*2.5+k*.31);llama(f,h-vec2(sin(k*2.6+t*8.)*20.,-z*74.),(14.-8.*z)*carga*aim);}
  g+=carga*(.5*bell(length(h)/84.)+.7*spark(h,320.*aim+1.))+ascuas(h,t,56.,140.,3.6,7,.6)*carga;
  if(vuela>0.){for(int i=0;i<8;i++){float k=float(i);float z=sat(u-.09*k);llama(f,p-mix(hand_l,ground_l+vec2(0.,-12.),z),(36.-3.*k)*vuela);}}
  float U=1.-exp(-5.*max(t,0.));float vive=fall(.80,1.06,t);float e=length(b*vec2(1.,3.4));float an=polar(b*vec2(1.,3.4));
  s=brasa_suelo(b,on*(70.+235.*U),t,on*vive*.95,0.);
  if(t>-.012){
   for(int i=0;i<26;i++){float k=float(i);float a=k*.2417+.1;float r=52.+232.*U;float sb=fract(t*2.1+k*.37);llama(f,b-vec2(cos(a)*r,sin(a)*r*.294-34.*sb),(27.+8.*sin(k*2.7)-10.*sb)*on*fall(.46+.1*sin(k*1.3),.84+.14*sin(k*1.3),t));}
   for(int i=0;i<6;i++){float k=float(i);float a=k*1.0472+.5;float r=210.;float na=.10+.025*k;float vi=rise(na,na+.05,t)*fall(na+.22,na+.46,t);vec2 q=vec2(cos(a)*r,sin(a)*r*.294);for(int j=0;j<4;j++){float z=float(j)/3.;llama(f,b-q+vec2(sin(t*9.+k+z*4.)*9.*z,(18.+175.*z)*rise(na,na+.13,t)),(40.-23.*z)*vi);}}
  }
  g+=on*fall(.02,.34,t)*(1.5*bell((e-52.-300.*U)/21.)+.9*spark(b,1700.)+.6*bell(length(b*vec2(1.,2.4))/150.))+1.1*chispas(b,t,vec2(0.,-1.),4.4,560.,18,.77);
  g+=vive*on*(.9*ascuas(b,t,250.,260.,3.9,14,.4)+.16*bell(e/240.)*(.8+.2*sin(t*13.+an*3.)));
 }
 return sobre(ardor(g,sa),sobre(fuego(f,b,t,sa),s));
}

// ── Farba ──
// Masa de Vacío: suma al campo f
void masa(inout float f,vec2 v,float r){if(r<.6){return;}float d=max(0.,1.-.25*sq(v)/(r*r));f+=1.7*d*d*d;}
// Vacío de dibujo: borde lila encendido, cuerpo violeta y corazón negro con estrellas
vec4 vacio(float f,vec2 q,float t){
 if(f<.12){return vec4(0.);}
 f=1.95*(1.-exp(-f*.72));
 float n=cloud(q*.016+vec2(t*.6,-t*1.3));float n2=mist(q*.045+n*2.+vec2(-t*2.,t*1.4));
 float k=f*(.46+.84*n)+(n2-.5)*.42*sat(f)-.05;float m=rise(.36,.42,k);
 vec3 c=mix(vec3(.97,.80,1.),vec3(.66,.22,1.),rise(.47,.53,k));c=mix(c,vec3(.31,.06,.66),rise(.63,.70,k));c=mix(c,vec3(.05,.008,.12),rise(.84,.93,k));
 vec2 g=q/15.;vec2 id=floor(g);float es=step(.86,hash21(id))*bell(length(fract(g)-.5)*4.6)*(.55+.45*sin(t*9.+hash21(id+7.)*40.));
 c+=vec3(.80,.62,1.)*es*rise(.95,1.05,k);return vec4(c*m,m*.98);
}
vec4 lila(float v){v=max(v,0.);return vec4(vec3(.60,.17,1.)*v+vec3(.40,.52,.05)*rise(.75,1.9,v),.32*sat(v));}
// Aro plano de tres tonos. d: distancia a la línea; w: medio grosor
vec4 aro_v(float d,float w){
 if(w<.7){return vec4(0.);}
 float a=abs(d);float m=fall(w,w+1.6,a);vec3 c=mix(vec3(.98,.85,1.),vec3(.64,.20,1.),rise(w*.24,w*.46,a));c=mix(c,vec3(.17,.02,.36),rise(w*.66,w*.86,a));return vec4(c*m,m);
}
vec4 tenue(vec4 c,float k){return c*sat(k);}
// Rayo quebrado de A a B, cambia 24 veces por segundo
vec4 rayo(vec2 p,vec2 A,vec2 B,float amp,float w,float se,float t){
 vec2 d=B-A;float L=length(d);if(L<6.){return vec4(0.);}vec2 e=d/L;float x=dot(p-A,e);float y=dot(p-A,vec2(-e.y,e.x));if(x<-w||x>L+w||abs(y)>amp*1.7+w*2.){return vec4(0.);}
 float s=floor(t*24.);float z=sin(3.14159*sat(x/L));y+=((mist(vec2(x*.040,se+s*3.7))-.5)*2.+(mist(vec2(x*.12,se*2.+s*5.3))-.5)*.9)*amp*z;
 return tenue(aro_v(y,w*(.55+.45*z)*1.5),rise(-w,0.,x)*fall(L,L+w,x));
}
// Grietas en estrella: negras por dentro y encendidas en el borde
vec4 grietas(vec2 v,float R,int n,float w,float se,float luz){
 float g=9.;float r=length(v);if(r>R*1.15){return vec4(0.);}
 for(int i=0;i<n;i++){float k=float(i);float an=(k+.36*sin(k*3.1+se))*6.28318/float(n)+se;vec2 u=vec2(cos(an),sin(an));float x=dot(v,u);if(x<0.){continue;}
  float lr=R*(.62+.38*fract(k*.618+se));float y=dot(v,vec2(-u.y,u.x))+(mist(vec2(x*.034,k*7.+se))-.5)*min(74.,x*.75)+(mist(vec2(x*.10,k*3.+se))-.5)*13.;g=min(g,abs(y)/max(.01,w*(1.-x/lr)*rise(0.,.16,1.-x/lr)+.01)+9.*step(lr,x));}
 float m=fall(1.42,1.62,g);vec3 c=mix(vec3(.04,.0,.10),vec3(.64,.20,1.),rise(.58,.70,g));c=mix(c,vec3(.98,.84,1.),rise(.92,1.05,g));c=mix(c,mix(vec3(.98,.86,1.),vec3(.58,.16,1.),rise(.35,.75,g)),luz);return vec4(c*m,m);
}
// Esquirla tallada: una cara clara y otra oscura. pa: tono azul de los puntos de acción
vec4 esquirla(vec2 j,float s,float pa){
 float d=abs(j.x)*1.55+abs(j.y)*.62-s;float m=fall(-.6,1.,d);vec3 c=mix(mix(vec3(.20,.04,.44),vec3(.52,.16,.95),step(0.,j.x)),mix(vec3(.08,.20,.62),vec3(.24,.56,1.),step(0.,j.x)),pa);c=mix(c,vec3(.95,.86,1.),rise(-3.8,-2.4,d));return vec4(c*m,m);
}
// Bruma de dibujo, tres tonos lilas y borde comido por el ruido
vec4 bruma(vec2 v,vec2 R,float t,float dens){vec4 h=humo(v,R,t,dens);if(h.a<.004){return vec4(0.);}float l=dot(h.rgb,vec3(.30,.59,.11))/h.a;vec3 c=mix(vec3(.25,.07,.46),vec3(.52,.22,.84),rise(.24,.30,l));c=mix(c,vec3(.82,.60,1.),rise(.56,.64,l));return vec4(c*h.a,h.a);}
// Galón de empuje
vec4 galon(vec2 q,float s,float w){float d=max(abs(q.x+abs(q.y)*.62)-w,abs(q.y)-s);float m=fall(-.8,.8,d);vec3 c=mix(vec3(.60,.18,1.),vec3(.96,.82,1.),rise(-w*.72,-w*.35,d));c=mix(c,vec3(.17,.02,.36),rise(-2.4,-1.2,d));return vec4(c*m,m);}
float flujo(vec2 v,float t,float R0,float R1,int n){float s=0.;for(int i=0;i<n;i++){float k=float(i);float z=fract(t*1.7+k*.618);float r=mix(R1,R0,z*z);float a=k*2.39996+z*1.5;vec2 e=vec2(cos(a),sin(a));vec2 q=v-e*r;s+=bell(dot(q,vec2(-e.y,e.x))/3.)*bell(dot(q,e)/(9.+20.*z))*rise(0.,.2,z)*fall(.88,1.,z);}return s;}
// un impulso del Écho: tau = 0 en el impacto; k = tamaño
vec4 impulso(vec2 p,float tau,float vuelo,vec2 A,vec2 B,float k,float t){
 vec2 d=B-A;float L=max(1.,length(d));vec2 e=d/L;vec2 no=vec2(-e.y,e.x);vec4 s=vec4(0.);float f=0.;vec2 v=p-B;
 float u=sat((tau+vuelo)/vuelo);float vive=rise(-vuelo-.01,-vuelo+.02,tau)*fall(-.005,.05,tau);
 if(vive>0.){for(int i=0;i<5;i++){float z=float(i);vec2 q=p-mix(A,B,sat(u-.11*z));float x=dot(q,e);float y=dot(q,no);s=sobre(tenue(aro_v(length(vec2(x*2.7,y))-(34.+15.*z)*k,(9.-1.3*z)*k),vive*(1.-.14*z)*step(.02,u-.11*z+.02)),s);}
  masa(f,p-mix(A,B,u),36.*k*vive);masa(f,p-mix(A,B,sat(u-.07)),26.*k*vive);}
 float on=rise(-.012,.012,tau);
 if(on>0.){float r=length(v);for(int i=0;i<4;i++){float z=float(i);float w=rise(-.03+.075*z,.52+.075*z,tau);float rad=(26.+(232.-26.*z)*(1.-(1.-w)*(1.-w)))*k;s=sobre(tenue(aro_v(r-rad,(17.-3.2*z)*(1.-.62*w)*k),on*step(.001,w)*fall(.34+.09*z,.66+.09*z,tau)),s);}
  for(int i=0;i<8;i++){float z=float(i);float a=z*.7854+.4+k;float ex=1.-exp(-8.*max(tau,0.));masa(f,v-vec2(cos(a),sin(a))*(24.+92.*ex)*k,(31.+5.*sin(z*3.))*k*on*fall(.06,.40,tau));}}
 return sobre(lila(on*fall(.02,.26,tau)*(1.4*spark(v,1500.*k*k)+.9*bell(length(v)/(120.*k)))+vive*.5*bell(length(p-mix(A,B,u))/(80.*k))),sobre(vacio(f,v,t),s));
}
// lente que retuerce la imagen: Chaos y Distorsion doblan el espacio, Pesanteur lo hunde
vec2 lente_farba(int spell_l,vec2 p,float t,vec2 goal_l,vec2 ground_l){
 vec2 h=p-goal_l;
 if(spell_l==1){return spin(1.25)*h*bell(length(h)/178.)*.46*rise(-.05,.05,t)*fall(.30,.72,t);}
 if(spell_l==8){return vec2(sin(p.y*.11+t*95.)*15.,0.)*bell(length(h)/170.)*rise(-.01,.01,t)*fall(.12,.55,t);}
 if(spell_l==9){vec2 b=p-ground_l;return vec2(b.x*.10,-(b.y+230.)*.20)*bell(b.x/170.)*bell((b.y+150.)/260.)*rise(-.02,.05,t)*fall(.22,.6,t);}
 if(spell_l==11){return spin(1.45)*h*bell(length(h*vec2(1.,1.35))/205.)*.62*rise(-.02,.08,t)*fall(.42,.82,t);}
 return vec2(0.);
}
// 1 Chaos · 8 Dissonance · 9 Pesanteur · 10 Écho mauve · 11 Distorsion · 12 Voile trouble
vec4 efecto_farba(int spell_l,vec2 p,float t,float start_time_l,float release_time_l,vec2 hand_l,vec2 goal_l,vec2 ground_l){
 float aim=rise(start_time_l,release_time_l,t);float carga=rise(start_time_l,start_time_l+.08,t)*fall(release_time_l,release_time_l+.05,t);float vuela=rise(release_time_l-.01,release_time_l+.01,t)*fall(0.,.03,t);
 float u=sat((t-release_time_l)/max(-release_time_l,.01));float on=rise(-.012,.012,t);float ex=1.-exp(-7.*max(t,0.));
 vec2 h=p-hand_l;vec2 v=p-goal_l;vec2 b=p-ground_l;vec2 eje=normalize(goal_l-hand_l+vec2(.001,0.));vec2 no=vec2(-eje.y,eje.x);float r=length(v);
 vec4 s=vec4(0.);float f=0.;float g=0.;
 if(spell_l==1){
  // Chaos: esfera negra sobre los cuernos con dos arcos a contramano; en la víctima se abre un agujero que se traga lo que rompe
  vec2 oc=hand_l-vec2(0.,205.*fall(release_time_l-.13,release_time_l+.01,t));vec2 o=p-oc;float ro=length(o);float R=20.+56.*aim;
  if(carga>0.){masa(f,o,R*1.75*carga);masa(f,o,R*1.1*carga);for(int i=0;i<7;i++){float k=float(i);float a=k*.8976+t*5.;masa(f,o-vec2(cos(a),sin(a))*R*.92,(R*.40+4.*sin(k*3.+t*11.))*carga);}
   g+=carga*(.62*bell(ro/(150.+60.*aim))+.95*flujo(o,t,R,330.,18));}
  vec2 bo=mix(oc,goal_l,u*u*(3.-2.*u)*.35+u*.65)-vec2(0.,96.*sin(3.14159*u));vec2 j=p-bo;
  if(vuela>0.){masa(f,j,102.*vuela);masa(f,j,66.*vuela);for(int i=1;i<9;i++){float z=sat(u-.062*float(i));vec2 q=mix(oc,goal_l,z)-vec2(0.,96.*sin(3.14159*z));masa(f,p-q,(66.-6.4*float(i))*vuela*step(.01,u));}g+=vuela*.8*bell(length(j)/150.);}
  float H=(34.+98.*ex)*on*(1.-rise(.56,.72,t));
  if(H>1.){masa(f,v,H*1.42);for(int i=0;i<12;i++){float k=float(i);float z=fract(k*.0833+t*.55);float a=k*2.0944+z*4.2-t*3.;masa(f,v-vec2(cos(a),sin(a))*H*mix(2.35,.9,z),H*(.20+.26*z)*rise(0.,.2,z));}}
  s=tenue(grietas(v,(150.+300.*ex)*on,9,25.,.6,0.),fall(.46,.70,t));
  s=sobre(tenue(aro_v(r-(40.+345.*ex),17.*(1.-.72*ex)),on*fall(.16,.42,t)),s);s=sobre(tenue(aro_v(r-(20.+235.*(1.-exp(-5.*max(t-.07,0.)))),12.),step(.07,t)*fall(.22,.50,t)),s);
  vec2 di=spin(.34)*v*vec2(1.,2.9);float dd=length(di);vec4 disco=tenue(aro_v(dd-H*2.05,13.),step(3.,H));disco=sobre(tenue(aro_v(dd-H*2.62,6.),step(3.,H)),disco);
  s=sobre(disco,s);s=sobre(vacio(f,(vuela>.5&&t<0.)?j:(t<0.?o:v),t),s);s=sobre(tenue(disco,rise(-4.,4.,di.y)),s);
  // los dos arcos, uno contra el otro
  float ar=max(carga,vuela);if(ar>0.){vec2 c=t<release_time_l?o:j;float Rc=t<release_time_l?R:62.;float an=polar(c);for(int i=0;i<2;i++){float k=float(i);float sg=1.-2.*k;float cs=cos(an-sg*t*13.-k*2.);s=sobre(tenue(aro_v(length(c)-(Rc*1.42+24.+27.*k),(15.-3.*k)*rise(-.25,.85,cs)),ar),s);}}
  for(int i=0;i<3;i++){float k=float(i);float a=k*2.1+floor(t*12.)*1.7;s=sobre(tenue(rayo(p,oc,oc+vec2(cos(a),sin(a))*(R+128.),34.,3.4,k*9.+2.,t),carga*rise(.35,.6,aim)),s);s=sobre(tenue(rayo(p,goal_l,goal_l+vec2(cos(a),sin(a)*.9)*(H+165.),40.,4.2,k*7.+1.,t),step(3.,H)*rise(.02,.06,t)),s);}
  if(t>0.&&t<.74){for(int i=0;i<20;i++){float k=float(i);float z=fract(k*.618+.08);float w=sat(t/(.50+.20*z));float ra=H*.8+(110.+235.*z)*sin(3.14159*pow(w,.62));float a=k*2.39996+1.9*w*w;vec2 q=v-vec2(cos(a),sin(a)*.86)*ra;s=sobre(tenue(esquirla(spin(a+k+t*7.)*q,(8.+17.*fract(k*.37))*(1.-.45*w),0.),fall(.90,1.,w)),s);}}
  float im=bell((t-.70)*17.);g+=on*fall(.02,.24,t)*(1.7*spark(v,3200.)+1.1*spark(spin(.78)*v,1300.)+1.1*bell(r/150.))+im*(1.6*spark(v,2100.)+.8*bell(r/120.));
  s=sobre(tenue(aro_v(r-210.*rise(.70,.98,t),8.),step(.70,t)*fall(.82,1.02,t)),s);
  // dos esquirlas azules: los PA que pierde
  for(int i=0;i<2;i++){float k=float(i)*2.-1.;float w=rise(.10,.40,t);vec2 q=v-vec2(k*(24.+62.*w),-54.-104.*w-46.*rise(.4,1.25,t));s=sobre(tenue(esquirla(spin(k*(.35+.2*sin(t*6.)))*q,31.*w,1.),step(.1,t)*fall(.98,1.24,t)),s);g+=.45*w*fall(.9,1.2,t)*bell(length(q)/40.);}
 }else if(spell_l==8){
  // Dissonance: chasquido, dos rayos en zigzag y ondas dentadas que hacen vibrar la cara
  float rh=length(h);for(int i=0;i<3;i++){float k=float(i);float z=fract(t*3.6+k*.333);s=sobre(tenue(aro_v(rh-mix(118.,12.,z),6.5*z+1.5),carga*rise(0.,.25,z)),s);}
  masa(f,h,(8.+15.*aim)*carga);float cha=rise(release_time_l-.012,release_time_l+.004,t)*fall(release_time_l+.02,release_time_l+.16,t);
  g+=carga*.6*bell(rh/78.)+cha*(1.9*spark(h,2100.)+1.3*spark(spin(.78)*h,800.)+bell(rh/92.));s=sobre(tenue(aro_v(rh-190.*rise(release_time_l,release_time_l+.17,t),9.),cha),s);
  float bz=rise(release_time_l-.005,release_time_l+.012,t)*fall(.06,.17,t);if(bz>0.){float al=rise(0.,.72,u);vec2 B=mix(hand_l,goal_l,t<0.?al:1.);s=sobre(tenue(rayo(p,hand_l,B,64.,5.,3.,t),bz),s);s=sobre(tenue(rayo(p,hand_l,B,40.,9.5,11.,t),bz),s);
   for(int i=0;i<6;i++){float k=float(i);float z=fract(k*.1667+t*2.6);vec2 q=p-mix(hand_l,goal_l,z*al);s=sobre(tenue(aro_v(length(vec2(dot(q,eje)*3.,dot(q,no)))-(22.+30.*z),4.6),bz*sin(3.14159*z)),s);}}
  vec2 w=v+vec2(9.*sin(t*118.)*on*fall(.05,.5,t),0.);float a=polar(w);float rr=length(w);
  s=sobre(tenue(grietas(w,(80.+190.*ex)*on,7,15.,2.2,0.),fall(.34,.58,t)),s);
  for(int i=0;i<5;i++){float k=float(i);float q=rise(-.02+.068*k,.46+.068*k,t);float n=13.+2.*k;float tri=abs(fract(a*n/6.28318+k*.5+t*(1.5-3.*mod(k,2.)))-.5)*4.-1.;float rad=24.+252.*(1.-(1.-q)*(1.-q));s=sobre(tenue(aro_v(rr+tri*(7.+17.*q)-rad,(14.-1.8*k)*(1.-.6*q)),on*step(.001,q)*fall(.34+.06*k,.60+.06*k,t)),s);}
  // franjas desplazadas, como una imagen que falla
  if(t>0.&&t<.62){float fi=floor(v.y/15.);float q=floor(t*22.);float hs=hash21(vec2(fi,q));float an=(60.+150.*hash21(vec2(fi+9.,q)));float m=step(.70,hs)*step(abs(v.x+(hs-.5)*150.),an)*step(abs(v.y),118.)*fall(.30,.60,t);vec3 c=mix(vec3(.08,.01,.18),vec3(.70,.28,1.),step(.86,hs));s=sobre(vec4(c*m,m)*.86,s);}
  g+=on*fall(.02,.22,t)*(1.5*spark(w,2100.)+.9*bell(rr/110.))+.35*on*fall(.4,.95,t)*bell(rr/110.);
  for(int i=0;i<5;i++){float k=float(i);float z=fract(k*.618+.3);float an=-1.5708+(z-.5)*3.3;vec2 q=v-vec2(cos(an),sin(an))*(40.+175.*ex*(.6+.5*z))-vec2(0.,210.*t*t);s=sobre(tenue(esquirla(spin(k+t*4.*(z-.5))*q,(15.+11.*z)*rise(0.,.06,t),1.),step(0.,t)*fall(.62,.92,t)),s);}
 }else if(spell_l==9){
  // Pesanteur: un disco negro se forma sobre la víctima, cae y la clava al suelo
  vec2 e=b*vec2(1.,3.3);float le=length(e);vec2 q=(h+vec2(0.,84.))*vec2(1.,3.1);float lq=length(q);float Rh=16.+68.*aim;
  if(carga>0.){vec4 d0=vec4(vec3(.05,.008,.12),1.)*fall(Rh-3.,Rh,lq)*.94;s=sobre(tenue(aro_v(lq-Rh,8.),1.),d0);s=sobre(tenue(aro_v(lq-Rh*1.45,4.5),1.),s)*carga;g+=carga*(.55*bell(length(h+vec2(0.,70.))/105.)+.7*flujo(h+vec2(0.,84.),t,Rh,220.,12));}
  float al=438.*(1.-pow(u,2.4));float Rc=(70.+158.*rise(0.,.85,aim));vec2 c=(b+vec2(0.,al))*vec2(1.,3.3);float lc=length(c);float cae=rise(start_time_l+.10,start_time_l+.22,t)*fall(.0,.05,t);
  if(cae>0.){vec4 d1=vec4(vec3(.05,.008,.12),1.)*fall(Rc-3.,Rc,lc)*.95;d1=sobre(aro_v(lc-Rc,13.),d1);d1=sobre(aro_v(lc-Rc*.62,5.),d1);d1=sobre(aro_v(lc-Rc*1.24,6.),d1);s=sobre(d1*cae,s);
   float li=step(.62,hash21(vec2(floor(b.x/11.),3.)))*fall(Rc*.8,Rc,abs(b.x))*rise(-al-230.,-al-20.,b.y)*fall(-al-8.,-al,b.y);s=sobre(vec4(vec3(.72,.34,1.),1.)*li*.8*rise(.02,.3,u)*cae,s);g+=cae*.5*bell(lc/(Rc*1.3));}
  float viv=fall(.96,1.24,t);
  if(on>0.){
   float R=mix(300.,176.,rise(0.,.30,t));vec4 su=vec4(vec3(.045,.006,.11),1.)*fall(R-4.,R,le)*.90;su=sobre(tenue(grietas(e,R*1.0,8,15.,.9,1.),1.),su);
   for(int i=0;i<4;i++){float k=float(i);float z=fract(t*1.55-k*.25);su=sobre(tenue(aro_v(le-mix(392.,R*.62,z),4.+8.*z),rise(0.,.15,z)*fall(.82,1.,z)*fall(.55,.95,t)),su);}
   su=sobre(aro_v(le-R,14.),su);s=sobre(su*on*viv,s);
   // columna que aplasta
   float an=mix(188.,92.,rise(.10,.62,t));float co=fall(an-5.,an,abs(b.x))*rise(-600.,-330.,b.y)*step(b.y,sqrt(max(0.,1.-b.x*b.x/(an*an)))*an*.30)*on*fall(.34,.66,t);float st=mist(vec2(b.x*.085,b.y*.006-t*13.));vec3 cc=mix(vec3(.07,.01,.17),vec3(.33,.08,.68),rise(.46,.56,st));cc=mix(cc,vec3(.83,.54,1.),rise(.70,.78,st));cc=mix(cc,vec3(.95,.80,1.),rise(an-13.,an-8.,abs(b.x)));s=sobre(vec4(cc,1.)*co*.80,s);
   s=sobre(tenue(aro_v(le-(60.+420.*ex),18.*(1.-.7*ex)),fall(.12,.40,t)),s);
   for(int i=0;i<12;i++){float k=float(i);float a=k*.5236+.2;float rr=R+90.*ex;masa(f,b-vec2(cos(a)*rr,sin(a)*rr*.30-30.*sin(3.14159*sat(t/.5))),(29.+6.*sin(k*3.))*fall(.16,.50+.08*sin(k),t));}
   s=sobre(vacio(f,b,t),s);
   // grilletes a los pies: los PM que pierde
   for(int i=0;i<3;i++){float k=float(i);float z=rise(.05+.07*k,.18+.07*k,t);vec2 a=(b+vec2(0.,18.+34.*k+130.*(1.-z)))*vec2(1.,3.3);float la=length(a)-(104.-9.*k);s=sobre(tenue(aro_v(la,11.),z*viv*(.45+.55*rise(-10.,10.,a.y))),s);}
   for(int i=0;i<6;i++){float k=float(i);float z=fract(t*1.5+k*.29);vec2 a=b-vec2((k-2.5)*62.,-330.+300.*z);vec2 fe=vec2(a.y,a.x);s=sobre(tenue(galon(fe,30.,8.5),sin(3.14159*z)*rise(.06,.2,t)*fall(.62,.95,t)),s);}
  }
  g+=on*fall(.02,.26,t)*(1.6*spark(b+vec2(0.,20.),2600.)+1.1*bell(length(b*vec2(1.,2.2))/190.));
 }else if(spell_l==10){
  // Écho mauve: un impulso y, once imágenes después, su eco más fuerte
  float t2=t-.36666667;float ca2=rise(.02,.10,t)*fall(.22,.27,t);
  masa(f,h,(14.+20.*aim)*carga+34.*ca2);for(int i=0;i<3;i++){float k=float(i);float z=fract(t*3.+k*.333);s=sobre(tenue(aro_v(length(h)-mix(130.,20.,z),7.*z+1.5),max(carga,ca2)*rise(0.,.25,z)),s);}
  g+=max(carga,ca2)*(.6*bell(length(h)/92.)+.6*spark(h,300.));s=sobre(vacio(f,h,t),s);
  s=sobre(impulso(p,t,-release_time_l,hand_l,goal_l,1.,t),s);s=sobre(impulso(p,t2,-release_time_l,hand_l,goal_l,1.5,t),s);
  // aro que queda en el aire entre los dos golpes
  s=sobre(tenue(aro_v(r-(96.+7.*sin(t*22.)),6.),rise(.10,.2,t)*fall(.30,.38,t)),s);
  if(t2>0.){for(int i=0;i<12;i++){float k=float(i);float z=fract(k*.618+.2);float a=k*2.39996;vec2 q=v-vec2(cos(a),sin(a))*(60.+270.*(.5+.6*z)*(1.-exp(-5.*t2)))-vec2(0.,120.*t2*t2);s=sobre(tenue(esquirla(spin(a+t2*6.)*q,9.+11.*z,0.),fall(.34,.62,t2)),s);}}
 }else if(spell_l==11){
  // Distorsion: dos líneas violetas que se retuercen, salen como un sacacorchos y pliegan el espacio a la altura de la cintura
  if(carga>0.){float vu=.030+.045*aim;float L=74.+66.*aim;for(int i=0;i<2;i++){float sg=1.-2.*float(i);float fa=h.x*vu+t*15.;float y=sg*sin(fa)*(20.+27.*aim);float de=sg*cos(fa);s=de>0.?sobre(tenue(aro_v(h.y-y,(10.+4.*de)*rise(0.,.3,1.-abs(h.x)/L)),step(abs(h.x),L)*carga),s):sobre(s,tenue(aro_v(h.y-y,8.*rise(0.,.3,1.-abs(h.x)/L)),step(abs(h.x),L)*carga));}
   g+=carga*(.62*bell(length(h/vec2(150.,82.)))+.6*flujo(h,t,30.,230.,12));masa(f,h,(8.+20.*aim)*carga);s=sobre(vacio(f,h,t),s);f=0.;}
  float x=dot(h,eje);float y=dot(h,no);float L=length(goal_l-hand_l);float pas=rise(release_time_l-.01,release_time_l+.01,t)*fall(.02,.12,t);
  if(pas>0.){float pu=L*(t<0.?u:1.);float m=rise(max(0.,pu-330.)-30.,max(0.,pu-330.)+30.,x)*fall(pu-6.,pu+6.,x)*pas;for(int i=0;i<3;i++){float k=float(i);float fa=x*.040-t*46.+k*2.0944;float yy=sin(fa)*(48.*rise(0.,130.,pu-x)+5.);s=sobre(tenue(aro_v(y-yy,8.+4.5*cos(fa)),m),s);}masa(f,p-hand_l-eje*pu,38.*pas);masa(f,p-hand_l-eje*(pu-44.),27.*pas);g+=pas*.7*bell(length(p-hand_l-eje*pu)/110.);}
  float ab=rise(-.01,.10,t)*fall(.52,.76,t);vec2 w=spin(-.16+.05*sin(t*13.))*v;float bo=1.-w.x*w.x/(262.*262.);
  if(on>0.){
   for(int i=0;i<4;i++){float k=float(i);float sg=1.-2.*mod(k,2.);vec2 q=spin(sg*(t*5.+.6*k)+.0055*r*sg)*v*vec2(1.,2.2);float a=polar(q);s=sobre(tenue(aro_v(length(q)-(74.+48.*k+66.*ex),(13.-1.7*k)*rise(-.75,.35,cos(a*2.+k))),on*fall(.42,.74,t)),s);}
   s=sobre(tenue(aro_v(r-(40.+330.*ex),15.*(1.-.7*ex)),fall(.12,.38,t)),s);
   if(bo>0.){float al=(8.+82.*ab)*pow(bo,.85)*step(.01,ab)*(1.+.12*sin(w.x*.055+t*17.));float d=abs(w.y+13.*sin(w.x*.020+t*8.))-al;float m=fall(0.,1.6,d-7.);float n=cloud(vec2(w.x*.012-t*1.4,w.y*.05));vec3 c=mix(vec3(.04,.005,.10),vec3(.30,.06,.62),rise(.55,.62,n));vec2 gg=w/15.;c+=vec3(.8,.62,1.)*step(.86,hash21(floor(gg)))*bell(length(fract(gg)-.5)*4.6);c=mix(c,vec3(.66,.22,1.),rise(-11.,-9.,d));c=mix(c,vec3(.98,.86,1.),rise(-4.,-2.5,d));c=mix(c,vec3(.17,.02,.36),rise(3.6,4.6,d));s=sobre(vec4(c*m,m)*step(.01,ab),s);}
   // el empujón: galones que salen por detrás
   for(int i=0;i<5;i++){float k=float(i);float z=sat(t*1.75-.13*k);vec2 q=v-eje*(70.+66.*k+175.*z);vec2 l=vec2(dot(q,eje),dot(q,no));s=sobre(tenue(galon(l,(60.-4.*k)*(.55+.45*z),10.5),rise(.0,.12,z)*fall(.62,1.,z)),s);}
  }
  s=sobre(vacio(f,p-hand_l,t),s);g+=on*fall(.02,.24,t)*(1.5*spark(v,2700.)+bell(length(v*vec2(1.,1.6))/170.))+chispas(v,t,eje,1.6,640.,14,.3)*.9;
 }else{
  // Voile trouble: barrido de bruma y una venda del Vacío sobre los ojos
  for(int i=0;i<6;i++){float k=float(i);float z=fract(t*1.9+k*.1667);vec2 q=h-vec2(-sin(k*2.1)*26.,18.*cos(k*1.7)-70.*z);s=sobre(bruma(q,vec2(46.,38.)*(.5+.9*z),t+k,carga*.92*sin(3.14159*z)),s);}
  masa(f,h,(10.+15.*aim)*carga);g+=carga*(.55*bell(length(h)/98.)+.5*spark(h,260.));
  float x=dot(h,eje);float y=dot(h,no);float L=max(1.,length(goal_l-hand_l));float pas=rise(release_time_l-.02,release_time_l+.02,t)*fall(.06,.26,t);
  if(pas>0.){float pu=L*(t<0.?rise(0.,1.,u):1.);float z=sat(x/L);float an=(26.+44.*z);float yy=y+30.*sin(x*.016-t*13.)*sin(3.14159*z);float m=rise(-26.,12.,x)*fall(pu-24.,pu+6.,x)*pas;float pl=sin(yy*.17+x*.018-t*9.);float bm=fall(an-1.,an+1.,abs(yy)+7.*sin(x*.05+t*8.))*m;vec3 c=mix(vec3(.36,.12,.66),vec3(.62,.32,.94),rise(-.1,.1,pl));c=mix(c,vec3(.92,.76,1.),rise(.80,.88,pl));c=mix(c,vec3(.95,.84,1.),rise(an-7.,an-4.,abs(yy)+7.*sin(x*.05+t*8.)));s=sobre(vec4(c,1.)*bm*.93,s);}
  float viv=fall(.98,1.26,t);
  if(on>0.){float cr=rise(-.02,.20,t);
   s=sobre(bruma(v-vec2(0.,14.),vec2(238.,142.)*(.42+.58*cr)*(1.-.12*rise(.8,1.3,t)),t,.95*on*fall(.78,1.18,t)),s);
   for(int i=0;i<7;i++){float k=float(i);float a=k*.8976+t*2.7;s=sobre(bruma(v-vec2(cos(a)*168.,sin(a)*62.+18.)*cr,vec2(62.,46.),t*1.2+k*3.,.93*on*fall(.60+.05*k,.92+.04*k,t)*(.55+.45*rise(-.5,.5,sin(a)))),s);}
   // la venda: gira alrededor de la cabeza y tapa los ojos
   float bx=v.x/138.;float cu=sqrt(max(0.,1.-bx*bx));float d=abs(v.y-20.*cu+8.+6.*sin(v.x*.04+t*6.))-(27.+3.*sin(v.x*.07-t*7.))*rise(.02,.14,t);float m=fall(0.,1.6,d)*step(abs(bx),1.)*rise(.02,.10,t)*viv;float n=mist(vec2(v.x*.03-t*4.*cu,v.y*.10));vec3 c=mix(vec3(.055,.008,.13),vec3(.27,.06,.55),rise(.56,.63,n));c=mix(c,vec3(.66,.22,1.),rise(-9.,-7.5,d));c=mix(c,vec3(.97,.84,1.),rise(-4.5,-3.2,d));s=sobre(vec4(c*m,m),s);
   // ojo cerrado flotando encima: la vista que pierde
   vec2 q=(v+vec2(0.,176.+9.*sin(t*4.)))/(1.25*rise(.14,.30,t)+.001);float oj=rise(.14,.2,t)*viv;float cv=q.y-20.*(1.-q.x*q.x/3364.);float le=9.;if(abs(q.x)<58.){le=abs(cv)/(5.8*(1.-.55*abs(q.x)/58.));}for(int i=0;i<5;i++){float k=(float(i)-2.)*.42;vec2 A=vec2(sin(k)*46.,20.*(1.-sin(k)*sin(k)*.63)+4.);vec2 dr=vec2(sin(k*1.3),cos(k*1.3));float xx=dot(q-A,dr);float yy=dot(q-A,vec2(-dr.y,dr.x));if(xx>0.&&xx<20.){le=min(le,abs(yy)/(4.2*(1.-.5*xx/20.)));}}
   float mm=fall(1.55,1.75,le)*oj;vec3 co=mix(vec3(.98,.86,1.),vec3(.20,.03,.42),rise(.95,1.1,le));s=sobre(vec4(co*mm,mm),s);g+=oj*.55*bell(length(q)/72.);
  }
  s=sobre(vacio(f,h,t),s);g+=on*fall(.03,.28,t)*(1.2*spark(v,1700.)+.8*bell(length(v/vec2(190.,120.))));
 }
 return sobre(lila(g),s);
}

void fragment(){
 vec2 p=UV*dimensions;
 float t=age;
 float aim=rise(start_time,release_time,t);
 float charging=rise(start_time,start_time+.058,t)*fall(release_time,release_time+.093,t);
 float launch_fx=rise(release_time-.02,release_time+.035,t)*fall(-.009,.095,t);
 float travel=rise(release_time,.0,t);
 // Le Farba plie l'image autour de la cible.
 vec2 off=lente_farba(spell,p,t,goal,ground);
 vec3 bg=texture(capture,SCREEN_UV+off*SCREEN_PIXEL_SIZE*(1.0/max(length(dFdx(p)),.01))).rgb;
 vec3 col=bg;
 vec2 v=p-hand;
 float radius=length(v);
 float charge=charging*(.55*bell(radius/64.)+spark(v,255.)+bell(radius/(11.+aim*16.)));
 vec2 ball=mix(hand,goal,travel)+vec2(0.,-64.*sin(3.14159*travel));
 if(spell==0){
  col=sort_lieur(bg,p,t);
 }else if(spell==1){
  vec4 fa=efecto_farba(spell,p,t,start_time,release_time,hand,goal,ground);
  col=bg*(1.0-fa.a)+fa.rgb;
 }else if(spell==2){
  float flow=siphon(p,t)+charge;
  float along=sat(dot(p-hand,goal-hand)/max(1.,sq(goal-hand)));
  vec2 path=mix(hand,goal,along)-vec2(0.,sin(along*3.14159)*34.);
  flow+=launch_fx*fall(travel,travel+.13,along)*bell(length(p-path)/8.);
  flow+=charging*(.65*bell(length(p-tank)/49.)+.65*bell(length(p-tank2)/49.));
  col+=nectar(flow);
 }else if(spell<8){
  col=sort_lieur(bg,p,t);
 }else if(spell<13){
  vec4 fa=efecto_farba(spell,p,t,start_time,release_time,hand,goal,ground);
  col=bg*(1.0-fa.a)+fa.rgb;
 }else if(spell<18){
  col+=nectar(pressure5(p,t,charge,charging));
 }else if(spell>29){
  vec4 fl=efecto_flambeur(spell,p,t,start_time,release_time,hand,goal,ground,tank);
  col=bg*(1.0-fl.a)+fl.rgb;
 }else if(spell>23){
  vec4 lu=efecto_lumpen(spell,p,t,start_time,release_time,hand,goal,ground);
  col=bg*(1.0-lu.a)+lu.rgb;
 }else{
  col+=jade(common5(p,t,charge,charging));
 }
 float border=rise(0.,.04,min(UV.y,1.-UV.y))*rise(0.,.04,min(UV.x,1.-UV.x));
 vec3 fond=texture(capture,SCREEN_UV).rgb;
 COLOR=vec4(col,border*smoothstep(0.,.019,length(col-fond)));
}
