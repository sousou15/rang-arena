shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Skins des glyphes et des pièges. Un seul plan par zone, posé juste au-dessus des dalles.
// `cases` : canal R = case marquée (PM, chemin, portée…), canal G = case de la zone.
// Sur une case marquée, la peinture s'efface : cadre libre et dessin léger, la couleur du plateau reste lisible.
uniform int motif = 1;            // 1 spirale, 2 ondes, 3 soleil, 4 nature morte ; ajouter un skin = ajouter une branche
uniform float cote = 3.0;         // côté du plan, en cases
uniform sampler2D cases : filter_nearest, repeat_disable;
uniform vec4 teinte : source_color = vec4(1.0);
uniform float pose = 1.0;         // 0 rien, 1 entièrement peint
uniform float depart = 0.0;       // 1 = effacé
uniform float eclat = 0.0;        // sursaut de lumière (Chef-d'œuvre)
uniform float graine = 0.0;

float hash21(vec2 p){vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);}
float mist(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),f.x),mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0)),f.x),f.y);}
float cloud(vec2 p){mat2 m=mat2(vec2(1.7,1.13),vec2(-1.13,1.7));return .56*mist(p)+.28*mist(m*p)+.16*mist(m*m*p);}
float fall(float a,float b,float v){return 1.0-smoothstep(a,b,v);}
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
vec4 sobre(vec4 a,vec4 b){return vec4(b.rgb*(1.0-a.a)+a.rgb,a.a+b.a*(1.0-a.a));}
vec3 rampe(float l,vec3 a,vec3 b,vec3 c){return l<.5?mix(a,b,smoothstep(.06,.34,l)):mix(b,c,smoothstep(.62,.92,l));}

// Rouge vif : spirale de pinceau à deux bras qui tourne lentement, encore fraîche
vec4 spirale(vec2 q,float t){
 vec3 A=vec3(.30,.006,.012);vec3 B=vec3(.86,.045,.028);vec3 C=vec3(1.0,.42,.25);
 float n=cloud(q*2.2+graine);vec4 o=vec4(vec3(.50,.012,.016)*.66,.66)*fall(1.52,1.66,length(q)+(n-.5)*.3);
 vec2 u=spin(-t*.32)*q;float r=length(u);float an=atan(u.y,u.x)/6.28318;float f=r*1.34-an*2.0+(mist(vec2(an*22.0,r*3.0))-.5)*.10;float k=fract(f);float d=abs(k-.5)*2.0;
 float larg=.70-.16*r+.10*sin(r*9.0+t);float ce=mist(vec2(k*17.0+floor(f)*5.0,an*9.0+r*3.0));float s=(larg-d)+(ce-.5)*.16;float m=smoothstep(.0,.05,s)*fall(1.50,1.62,r+(n-.5)*.2);
 float l=.40+(ce-.5)*.85+.18*(n-.5);l=mix(.0,l,smoothstep(.02,.12,s));l=max(l,.97*fall(.03,.07,abs(k-.36-.03*sin(an*30.0)))*step(.5,ce));
 o=sobre(vec4(rampe(l,A,B,C),1.0)*m*.97,o);
 float co=fall(.17,.20,r+(ce-.5)*.05);o=sobre(vec4(rampe(.55+.4*(n-.3),A,B,C),1.0)*co,o);return o;
}
// Bleu profond : lavis d'aquarelle, bords chargés de pigment et vagues qui s'éloignent
vec4 ondes(vec2 q,float t){
 float n=cloud(q*1.8+vec2(t*.10,-t*.07)+graine);float r=length(q)+(n-.5)*.22;vec3 c=mix(vec3(.010,.085,.24),vec3(.035,.32,.62),smoothstep(.25,.75,n));c=mix(c,vec3(.10,.55,.82),fall(.0,1.1,r)*.55);
 float w=r*2.35-t*.42;float k=fract(w);float cr=smoothstep(.62,.80,k)*fall(.90,.97,k);float ru=mist(vec2(atan(q.y,q.x)*5.0,floor(w)*3.0+t*.3));float br=cr*smoothstep(.28,.50,ru);c=mix(c,vec3(.45,.86,1.0),br*.92);c=mix(c,vec3(.004,.045,.15),fall(.04,.16,abs(k-.98))*.7+fall(.0,.10,k)*.5);
 vec2 v=q*3.0+vec2(sin(q.y*4.0+t),cos(q.x*4.0-t))*.25;float ca=smoothstep(.80,.93,1.0-abs(mist(v+t*.2)-.5)*2.0);c+=vec3(.12,.34,.42)*ca*.55;
 float m=fall(1.50,1.64,r);c=mix(c,vec3(.006,.06,.20),fall(.0,.14,abs(r-1.50)));return vec4(c*m*.94,m*.94);
}
vec4 petales(vec2 u,float R,float n,float dec,vec3 A,vec3 B,vec3 C){
 float r=length(u);float a=atan(u.y,u.x)/6.28318*n+dec;float x=(fract(a)-.5)*6.28318/n*r;float t=r/R;if(t>1.0){return vec4(0.0);}float w=.38*6.28318/n*R*pow(max(0.0,sin(3.14159*pow(t,1.35))),.7);float f=w-abs(x);float m=smoothstep(.0,.018,f);if(m<=0.0){return vec4(0.0);}
 float l=.34+.26*t+.10*step(0.0,x);l=mix(l,.10,fall(.006,.020,abs(x))*step(t,.72));l=mix(l,.95,smoothstep(.70,.95,t)*.8);l=mix(.0,l,smoothstep(.012,.045,f));return vec4(rampe(l,A,B,C),1.0)*m;
}
vec4 hojita(vec2 v,float s){float x=v.x/s;if(x<0.0||x>1.0){return vec4(0.0);}float w=.31*sin(3.14159*pow(x,.75));float y=v.y/s;float f=w-abs(y);float m=smoothstep(0.0,.03,f);float l=mix(.30,.60,step(0.0,y));l=mix(.0,l,smoothstep(.02,.07,f));l=mix(l,.92,fall(.012,.035,abs(y))*step(x,.86));return vec4(rampe(l,vec3(.02,.09,.012),vec3(.16,.38,.04),vec3(.62,.86,.24)),1.0)*m;}
// Jaune solaire : grand soleil floral qui respire, feuilles vers les quatre pointes
vec4 soleil(vec2 q,float t,float ab){
 float n=cloud(q*2.4+graine);float r=length(q);float an=atan(q.y,q.x);vec4 o=vec4(vec3(.62,.27,.012)*.60,.60)*fall(1.46,1.64,r+(n-.5)*.22);float ra=smoothstep(.35,.8,.5+.5*sin(an*20.0+t*.5));o.rgb+=vec3(.55,.32,.04)*ra*.35*o.a;
 for(int i=0;i<4;i++){o=sobre(hojita(spin(float(i)*1.5708)*q-vec2(.86,0.0),.60*ab),o);}
 vec3 A=vec3(.42,.12,.003);vec3 B=vec3(1.0,.50,.02);vec3 C=vec3(1.0,.93,.40);float re=1.0+.035*sin(t*1.7);vec2 u=spin(-t*.10)*q;
 o=sobre(petales(u,1.24*ab*re,14.0,.0,A,B*vec3(.92,.80,.8),C*vec3(1.0,.88,.6)),o);o=sobre(petales(u,.98*ab*re,14.0,.5,A,B,C),o);
 float cr=.36*ab;float se=mist(spin(t*.05)*q*17.0);float l=.22+.55*step(.52,se)+.2*fall(.0,.3,r);l=mix(l,.0,fall(.0,.05,abs(r-cr)));o=sobre(vec4(rampe(l,vec3(.14,.03,.006),vec3(.58,.17,.02),vec3(1.0,.62,.12)),1.0)*fall(cr,cr+.02,r),o);return o;
}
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
void fragment(){
 vec2 g=UV*cote;vec2 q=g-vec2(cote*.5);vec2 c=floor(g);vec2 f=g-c;vec4 info=textureLod(cases,(c+.5)/cote,0.0);if(info.g<.5){discard;}
 // distance au bord de la zone
 float d=1.0;if(c.x<.5||textureLod(cases,(c+vec2(-.5,.5))/cote,0.0).g<.5){d=min(d,f.x);}if(c.x>cote-1.5||textureLod(cases,(c+vec2(1.5,.5))/cote,0.0).g<.5){d=min(d,1.0-f.x);}
 if(c.y<.5||textureLod(cases,(c+vec2(.5,-.5))/cote,0.0).g<.5){d=min(d,f.y);}if(c.y>cote-1.5||textureLod(cases,(c+vec2(.5,1.5))/cote,0.0).g<.5){d=min(d,1.0-f.y);}
 float t=TIME+graine*7.0;float r=length(q);float n=mist(q*9.0+graine);vec4 o;vec3 trait;float peint=1.0;
 if(motif==1){o=spirale(q,t);trait=vec3(1.0,.20,.10);peint=fall(pose*2.3-.35,pose*2.3-.15,r+atan(q.y,q.x)*.08+(n-.5)*.2);}
 else if(motif==2){o=ondes(q,t);trait=vec3(.30,.78,1.0);float b=pose*2.1;peint=fall(b-.12,b,r+(n-.5)*.35);o.rgb+=vec3(.4,.8,1.0)*fall(.0,.16,abs(r-b+.1))*step(pose,.99)*o.a;}
 else if(motif==3){o=soleil(q,t,smoothstep(0.0,1.0,pose)*(1.0+.12*sin(pose*3.14159)));trait=vec3(1.0,.78,.18);peint=fall(pose*2.4-.3,pose*2.4,r);}
 else{float e=max(.02,pose*(1.0+.18*sin(pose*3.14159)));o=toile(q/e,t);trait=vec3(.92,.45,.78);}
 // bord irrégulier à l'intérieur des cases, puis liseré clair qui délimite la zone
 float li=0.0;if(motif<4){o*=smoothstep(.030,.055,d-(n-.5)*.05);li=smoothstep(.028,.040,d)*fall(.062,.078,d)*peint;}
 o*=peint;float cote_case=.5-max(abs(f.x-.5),abs(f.y-.5));if(motif<4){o.rgb*=1.0-.32*fall(.006,.018,cote_case);}
 o=sobre(vec4(mix(trait,vec3(1.0),.25),1.0)*li*.92,o);
 // case marquée : cadre dégagé et peinture en filigrane
 float ma=info.r;float libre=smoothstep(.10,.15,cote_case);float vif=max(o.r,max(o.g,o.b))/max(o.a,.001);float gard=mix(.86*mix(.22,1.0,smoothstep(.42,.80,vif)),.20,smoothstep(.55,1.0,ma));float filig=mix(1.0,libre*gard,smoothstep(0.0,.5,ma));float bord=li*mix(.95,.60,smoothstep(.55,1.0,ma))*step(.02,ma);
 o*=max(filig,bord);
 o.rgb+=trait*eclat*o.a*1.3;o*=smoothstep(depart*1.3-.3,depart*1.3,mist(q*6.0+3.0)+.001)*(1.0-depart*.4);if(depart>=1.0||o.a<.004){discard;}
 ALBEDO=o.rgb/max(o.a,.001);ALPHA=clamp(o.a,0.0,1.0);
}
