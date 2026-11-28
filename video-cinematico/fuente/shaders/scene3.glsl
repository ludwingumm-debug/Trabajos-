// SCENE 3 — lone figure walking a dirt road through fields at sunset, seen from behind
vec3 SUNC=vec3(1.0,0.62,0.26);
float roadX(float z){ return 0.35*sin(z*0.035)-0.35*sin(7.6*0.035); }
float walkPh;

float sdPerson(vec3 p){
  float ph=walkPh;
  float ay=1.;
  for(int s=0;s<2;s++){ float lp=ph+((s==0)?0.:PI); float th=0.30*sin(lp); float kn=0.10+0.85*pow(max(0.,cos(lp-0.5)),1.3);
    ay=min(ay,0.93-cos(th)*0.45-cos(th-kn)*0.44); }
  p.y+=ay-0.075;
  p.x-=0.022*sin(ph);
  float d=1e9;
  for(int s=0;s<2;s++){
    float sg=(s==0)?1.:-1.;
    float lp=ph+((s==0)?0.:PI);
    float th=0.30*sin(lp);
    float kn=0.10+0.85*pow(max(0.,cos(lp-0.5)),1.3);
    vec3 hip=vec3(0.092*sg,0.93,0.);
    vec3 knee=hip+vec3(0.,-cos(th),sin(th))*0.45;
    float sa=th-kn;
    vec3 ank=knee+vec3(0.,-cos(sa),sin(sa))*0.44;
    d=min(d,sdCapsule2(p,hip,knee,0.078,0.058));
    d=min(d,sdCapsule2(p,knee,ank,0.056,0.045));
    float fa=sa*0.5;
    vec3 toe=ank+vec3(0.,-0.045,0.0)+vec3(0.,sin(fa)*0.05,cos(fa))*0.17;
    d=smin(d,sdCapsule2(p,ank+vec3(0.,-0.03,-0.04),toe,0.048,0.036),0.02);
    // arms swing opposite
    float a=-0.26*sin(lp);
    vec3 sh=vec3(0.185*sg,1.385,0.);
    vec3 el=sh+vec3(0.06*sg,-cos(a),sin(a))*0.29;
    float fa2=a+0.22+0.12*max(0.,-sin(lp));
    vec3 wr=el+vec3(0.005*sg,-cos(fa2),sin(fa2))*0.26;
    d=smin(d,sdCapsule2(p,sh,el,0.058,0.046),0.03);
    d=smin(d,sdCapsule2(p,el,wr,0.044,0.034),0.01);
    d=smin(d,sdEllipsoid(p-(wr+vec3(0.,-0.06,0.01)),vec3(0.028,0.075,0.045)),0.015);
  }
  // loose shirt / torso
  d=smin(d,sdEllipsoid(p-vec3(0.,0.99,0.),vec3(0.165,0.13,0.11)),0.06);
  d=smin(d,sdEllipsoid(p-vec3(0.,1.27,0.),vec3(0.185,0.22,0.115)),0.07);
  d=smin(d,sdEllipsoid(p-vec3(0.,1.12,0.),vec3(0.15,0.12,0.10)),0.05);
  d=smin(d,sdCapsule(p,vec3(-0.15,1.39,0.),vec3(0.15,1.39,0.),0.062),0.09);
  d=smin(d,sdCapsule(p,vec3(-0.06,1.45,0.),vec3(0.06,1.45,0.),0.06),0.06);
  d=smin(d,sdCapsule(p,vec3(0.,1.42,0.),vec3(0.,1.56,0.012),0.052),0.04);
  // head (seen from behind) with soft hair volume
  vec3 hp=p-vec3(0.,1.66,-0.006);
  d=smin(d,sdEllipsoid(hp,vec3(0.092,0.114,0.104))-0.006*noise(hp.xy*90.+hp.z*30.),0.035);
  return d;
}
// trace the figure; returns t or -1, plus closest approach for backlit halo
float tracePerson(vec3 ro,vec3 rd,vec3 pp,out float mind){
  mind=1.;
  vec3 o=ro-pp; o.y-=0.95;
  // bounding cylinder radius .6 height ±1.
  float a=dot(rd.xz,rd.xz), b=dot(o.xz,rd.xz), c=dot(o.xz,o.xz)-0.36;
  float h=b*b-a*c; if(h<0.) return -1.;
  h=sqrt(h); float t0=(-b-h)/a, t1=(-b+h)/a;
  float t=max(t0,0.);
  for(int i=0;i<90;i++){
    vec3 x=ro+rd*t-pp; float d=sdPerson(x);
    mind=min(mind,d);
    if(d<0.0008*t) return t;
    t+=d*0.9; if(t>t1) break;
  }
  return -1.;
}
vec3 personN(vec3 x){vec2 k=vec2(1,-1);float e=0.003;
  return normalize(k.xyy*sdPerson(x+k.xyy*e)+k.yyx*sdPerson(x+k.yyx*e)+k.yxy*sdPerson(x+k.yxy*e)+k.xxx*sdPerson(x+k.xxx*e));}
float personShadow(vec3 P,vec3 pp){
  vec3 o=P-pp; o.y-=0.95; vec3 rd=uSun;
  float a=dot(rd.xz,rd.xz), b=dot(o.xz,rd.xz), c=dot(o.xz,o.xz)-0.36;
  float h=b*b-a*c; if(h<0.) return 1.;
  h=sqrt(h); float t0=max((-b-h)/a,0.), t1=(-b+h)/a; if(t1<0.) return 1.;
  float res=1.; float t=t0;
  for(int i=0;i<32;i++){ vec3 x=P+rd*t-pp; if(x.y>1.85) break; float d=sdPerson(x); res=min(res,6.*d/max(t,0.05)+0.0); t+=max(d,0.02); if(t>t1) break; }
  return SAT(res*1.5);
}
vec3 sky(vec3 rd){
  float e=rd.y; float sd=max(dot(rd,uSun),0.);
  vec3 hor=vec3(1.0,0.50,0.20)*0.95;
  vec3 mid=vec3(0.70,0.32,0.18)*0.42;
  vec3 top=vec3(0.16,0.12,0.15)*0.45;
  vec3 c=mix(hor,mid,smoothstep(0.0,0.14,e)); c=mix(c,top,smoothstep(0.10,0.55,e));
  c+=SUNC*(pow(sd,10.)*0.18+pow(sd,120.)*0.45+pow(sd,1500.)*2.5);
  // thin clouds
  if(e>0.005){
    vec2 cu=rd.xz/(e+0.06)*vec2(0.9,0.35)+vec2(uT*0.004,0.);
    float cl=smoothstep(0.52,0.85,fbm(cu*1.6+vec2(3.,1.)));
    cl*=smoothstep(0.0,0.05,e)*smoothstep(0.35,0.08,e);
    vec3 cc=mix(vec3(0.55,0.30,0.24),vec3(1.3,0.75,0.35),pow(sd,4.))*1.2+SUNC*pow(sd,40.)*4.;
    c=mix(c,cc,cl*0.75);
  }
  c+=vec3(1.0,0.88,0.65)*40.*smoothstep(0.99994,0.99997,sd);
  return c;
}
vec3 haze(vec3 c,float t,vec3 rd){
  float sd=max(dot(rd,uSun),0.);
  vec3 hz=vec3(1.0,0.52,0.22)*0.75+SUNC*pow(sd,10.)*1.0;
  return mix(c,hz,1.-exp(-t*0.014));
}
// grass layer at world plane z: returns premultiplied color + alpha
vec4 grassAt(vec3 P,float k,vec3 rd,float pix,float dist){
  float rx=P.x-roadX(P.z);
  float ar=abs(rx);
  float field=smoothstep(0.62,1.05,ar);
  float strip=smoothstep(0.14,0.05,ar)*0.16;
  float verge=smoothstep(0.42,0.75,ar)*(1.-field)*0.55;
  float hscale=max(field*(0.85+0.45*fbm(vec2(P.x*0.35,k*0.15))),max(strip,verge));
  if(hscale<0.05||P.y>1.45) return vec4(0);
  float cw=0.028;
  vec4 acc=vec4(0);
  float fx=P.x/cw;
  float ci=floor(fx);
  float sdv=max(dot(rd,uSun),0.);
  for(int j=-2;j<=2;j++){
    float id=ci+float(j);
    float r1=hash12(vec2(id,k)), r2=hash12(vec2(id,k+31.7)), r3=hash12(vec2(id,k+7.3));
    if(r3<0.25) continue;
    float hb=hscale*(0.55+0.65*r2);
    float y=P.y/hb; if(y>1.) continue;
    float x0=(id+0.5+(r1-0.5)*0.9)*cw;
    float wind=0.10*sin(uT*0.55+x0*0.9+k*0.35)+0.07*(noise(vec2(x0*0.6-uT*0.35,k*0.2))-0.5)+(r1-0.5)*0.12;
    float xb=x0+wind*y*y*hb;
    float th=0.0028*(1.-y*0.8)+0.0006;
    // seed head on taller stems
    float head=0.;
    if(r2>0.55&&hscale>0.3){ vec2 hd=vec2((P.x-xb)/0.0065,(y-0.93)*hb/0.035); head=1.-smoothstep(0.7,1.0,length(hd)); }
    float d=abs(P.x-xb)-th;
    float a=max(1.-smoothstep(-pix,pix,d),head);
    a*=smoothstep(0.0,0.03,y)*0.97;
    if(a<0.003) continue;
    vec3 base=vec3(0.030,0.026,0.012);
    vec3 glow=SUNC*(0.06+1.8*pow(sdv,6.))*(0.12+1.3*y*y)*(0.7+0.6*r1);
    vec3 c=base+glow+vec3(0.20,0.11,0.05)*y*0.25;
    c=mix(c,c*1.7+SUNC*0.4,head);
    acc.rgb+=(1.-acc.a)*c*a; acc.a+=(1.-acc.a)*a;
  }
  acc.rgb=haze(acc.rgb,dist,rd)*(acc.a>0.?1.:0.)*1.+0.*acc.rgb;
  return acc;
}
void main(){
  vec2 p=screenP(); vec3 ro=uRo; vec3 rd=camRay(p);
  walkPh=uP0.w;
  vec3 pp=vec3(roadX(uP0.z),0.,uP0.z);
  float pixK=1.5/(uRes.y*uF);
  // ground / sky
  vec3 bg; float tBg=1e4;
  if(rd.y<0.){
    float tg=-ro.y/rd.y; vec3 P=ro+rd*tg; tBg=tg;
    float rx=P.x-roadX(P.z); float ar=abs(rx);
    float isRoad=1.-smoothstep(0.60,0.85+0.15*noise(P.xz*2.),ar);
    vec3 dirt=vec3(0.30,0.21,0.13)*(0.75+0.5*fbm(P.xz*vec2(6.,2.)));
    float rut=smoothstep(0.12,0.0,abs(ar-0.42)-0.08);
    dirt*=1.-0.25*rut;
    dirt=mix(dirt,vec3(0.12,0.10,0.05),smoothstep(0.17,0.05,ar)*0.6);
    vec3 fieldC=mix(vec3(0.05,0.04,0.02),SUNC*0.9,smoothstep(0.35,0.8,fbm(P.xz*vec2(0.8,0.25))))*0.6;
    vec3 alb=mix(fieldC,dirt,isRoad);
    vec3 n=normalize(vec3((noise(P.xz*9.)-0.5)*0.25,1.,(noise(P.xz*9.+5.)-0.5)*0.25));
    float sh=personShadow(P+vec3(0,0.01,0),pp);
    float ndl=max(dot(n,uSun),0.);
    vec3 skyAmb=vec3(0.45,0.28,0.20)*0.30;
    vec3 sheen=SUNC*pow(max(dot(reflect(rd,n),uSun),0.),6.)*0.9*isRoad;
    bg=alb*(SUNC*3.2*ndl*sh+skyAmb)+sheen*sh*alb*3.;
    bg=haze(bg,tg,rd);
  } else {
    bg=sky(rd);
    float az=atan(rd.x,rd.z);
    float tl=0.010+0.012*fbm(vec2(az*22.,1.))+0.010*smoothstep(0.6,0.9,fbm(vec2(az*7.,3.)));
    if(rd.y<tl){ bg=mix(bg,vec3(0.55,0.27,0.13)*1.1+SUNC*pow(max(dot(rd,uSun),0.),20.)*1.5,0.55); }
  }
  // person
  float mind;
  float tp=tracePerson(ro,rd,pp,mind);
  vec3 pc=vec3(0); float tHit=tBg;
  if(tp>0.&&tp<tBg){
    vec3 x=ro+rd*tp-pp; vec3 n=personN(x);
    float fres=pow(1.-max(dot(n,-rd),0.),3.);
    float back=pow(SAT((dot(n,uSun)+0.55)/1.55),2.);
    vec3 alb=mix(vec3(0.07,0.055,0.045),vec3(0.18,0.15,0.12),step(1.0,x.y)*step(x.y,1.5));
    if(x.y>1.55) alb=vec3(0.05,0.035,0.025);
    float rim=pow(fres,2.)*smoothstep(-0.6,0.2,dot(n,uSun));
    pc=alb*(vec3(0.40,0.28,0.22)*0.35*(0.5+0.5*n.y)+SUNC*0.12)+SUNC*(fres*back*3.2+rim*7.0*(x.y>1.5?1.6:1.0));
    pc=haze(pc,tp,rd);
    tHit=tp;
  } else {
    // backlit fuzz halo around the silhouette
    float hl=exp(-max(mind,0.)/0.012)*pow(max(dot(rd,uSun),0.),3.);
    bg+=SUNC*hl*3.5;
  }
  vec3 col=(tp>0.&&tp<tBg)?pc:bg;
  // grass planes in front
  float DZ=0.30;
  float zc=ro.z;
  float k0=floor(zc/DZ)+1.;
  vec4 acc=vec4(0);
  for(int i=0;i<80;i++){
    float k=k0+float(i);
    float zp=k*DZ;
    float tz=(zp-ro.z)/rd.z;
    if(tz>tHit||tz>26.) break;
    vec3 P=ro+rd*tz;
    if(P.y>1.45&&rd.y>0.) break;
    vec4 g=grassAt(P,k,rd,pixK*tz,tz);
    if(g.a>0.){
      // depth-aware: first strong grass sets coc depth
      if(acc.a<0.5&&acc.a+(1.-acc.a)*g.a>=0.5) tHit=min(tHit,tz+0.0001)+0.*tz;
      acc.rgb+=(1.-acc.a)*g.rgb; acc.a+=(1.-acc.a)*g.a;
      if(acc.a>0.985) break;
    }
  }
  col=acc.rgb+(1.-acc.a)*col;
  // lens flare ghosts opposite the sun
  vec2 sp=(uP1.xy-0.5)*vec2(uRes.x/uRes.y,1.);
  vec2 pq=p;
  for(int i=0;i<5;i++){
    float fi=float(i);
    float k=(i==0)?-0.45:((i==1)?-0.8:((i==2)?0.35:((i==3)?-1.25:-0.2)));
    float r=(i==0)?0.05:((i==1)?0.025:((i==2)?0.018:((i==3)?0.09:0.012)));
    vec2 gp=sp*k;
    float dd=length(pq-gp);
    float g=smoothstep(r,r*0.6,dd)*(0.6+0.4*smoothstep(r*0.5,r,dd));
    vec3 tint=(i==1)?vec3(0.5,0.8,0.6):((i==3)?vec3(0.9,0.5,0.25):vec3(1.,0.7,0.4));
    col+=tint*g*0.035;
  }
  col+=SUNC*0.06*exp(-length(pq-sp)*3.);
  fragColor=vec4(col,cocOf(min(tHit,60.)));
}
