// SCENE 2 — open leather Bible, a hand turning thin pages by candlelight
const int NSEG=9;
float gTh, gC;            // page turn angle, curl
vec3 HO; mat3 HB;         // hand origin + basis (columns: fwd, up, thumb)
float gCurl; float gHand; // finger curl, hand presence
vec3 LP; float LI;        // candle light

void turnState(float t, out float th, out float c, out float lift, out float rel){
  // two page turns
  th=0.; c=0.; lift=0.; rel=1.;
  for(int k=0;k<2;k++){
    float t0=(k==0)?0.7:5.4;
    float u=(t-t0)/3.9;
    if(u<0.||u>1.) continue;
    float a=smoothstep(0.10,0.50,u);          // finger lifts the corner
    float b=smoothstep(0.46,0.97,u);          // page falls over by itself
    th=0.42*a+(PI-0.02-0.42)*b;
    c=0.95*a*(1.-b)+0.95*(1.-b)*0.0-0.5*sin(PI*b)*b;
    lift=smoothstep(0.0,0.12,u)*(1.-smoothstep(0.50,0.70,u));
    rel=1.-lift;
  }
}
float sdTurnPage(vec3 p){
  if(gTh<0.004) return 1.;
  float zf=clamp(-p.z/BHz,-1.,1.);
  float ce=gC*(1.+0.55*zf);
  vec2 q=p.xy; vec2 a=vec2(0.,0.0095); float d=1e9; float sl=BW/float(NSEG);
  for(int i=0;i<NSEG;i++){
    float u=(float(i)+0.5)/float(NSEG);
    float ph=gTh+ce*pow(u,1.6);
    vec2 b=a+vec2(cos(ph),sin(ph))*sl;
    vec2 pa=q-a,ba=b-a; float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);
    d=min(d,length(pa-ba*h));
    a=b;
  }
  return max(d-0.0005,abs(p.z)-BHz+0.0006);
}
vec2 pageTip(float z){
  float zf=clamp(-z/BHz,-1.,1.); float ce=gC*(1.+0.55*zf);
  vec2 a=vec2(0.,0.0095); float sl=BW/float(NSEG);
  for(int i=0;i<NSEG;i++){ float u=(float(i)+0.5)/float(NSEG); float ph=gTh+ce*pow(u,1.6); a+=vec2(cos(ph),sin(ph))*sl; }
  return a;
}
// right hand, palm down. local: x=fingers, y=back of hand, z=thumb side
float sdHand(vec3 q, out float sleeve){
  float d=sdRoundBox(q-vec3(-0.048,0.,-0.002),vec3(0.046,0.010,0.037),0.0095);
  d=smin(d,sdEllipsoid(q-vec3(-0.052,0.005,0.),vec3(0.05,0.013,0.036)),0.01);
  float fd=1e9;
  for(int i=0;i<4;i++){
    float fi=float(i);
    float zz=0.027-fi*0.0181;
    float L=(i==0)?0.079:((i==1)?0.087:((i==2)?0.082:0.065));
    float r=0.0088-fi*0.00055;
    vec3 a=vec3(-0.004*fi*fi*0.3,0.001,zz);
    float c1=gCurl*(0.30+0.06*fi)+0.05, c2=gCurl*(0.55+0.05*fi)+0.08, c3=gCurl*0.40+0.05;
    float sp=(fi-1.5)*0.06;  // slight splay
    vec3 d1=vec3(cos(c1)*cos(sp),-sin(c1),cos(c1)*sin(sp)*-1.)*L*0.43;
    vec3 b=a+d1;
    vec3 d2=vec3(cos(c1+c2)*cos(sp),-sin(c1+c2),-cos(c1+c2)*sin(sp))*L*0.31;
    vec3 c=b+d2;
    vec3 d3=vec3(cos(c1+c2+c3)*cos(sp),-sin(c1+c2+c3),-cos(c1+c2+c3)*sin(sp))*L*0.26;
    vec3 e=c+d3;
    float f=sdCapsule2(q,a,b,r,r*0.93);
    f=smin(f,sdCapsule2(q,b,c,r*0.93,r*0.86),0.002);
    f=smin(f,sdCapsule2(q,c,e,r*0.86,r*0.78),0.002);
    fd=min(fd,f);
  }
  d=smin(d,fd,0.007);
  vec3 t0=vec3(-0.075,-0.006,0.028), t1=vec3(-0.042,-0.014,0.050), t2=vec3(-0.008,-0.020,0.056);
  d=smin(d,sdCapsule2(q,t0,t1,0.0135,0.0105),0.01);
  d=smin(d,sdCapsule2(q,t1,t2,0.0105,0.0092),0.003);
  d=smin(d,sdCapsule2(q,vec3(-0.09,0.,0.),vec3(-0.30,0.012,-0.012),0.025,0.033),0.02);
  sleeve=sdCapsule2(q,vec3(-0.16,0.004,-0.003),vec3(-0.45,0.02,-0.02),0.040,0.052);
  sleeve+=0.0015*sin(q.x*120.+q.z*40.);
  return d;
}
vec2 map(vec3 p){
  vec2 r=vec2(sdPages(p),1.);
  float cv=sdCover(p); if(cv<r.x) r=vec2(cv,2.);
  float tp=sdTurnPage(p); if(tp<r.x) r=vec2(tp,3.);
  if(gHand>0.01){
    vec3 rp=p-HO;
    if(dot(rp,rp)<0.36*0.36){
      vec3 q=rp*HB; float sl;
      float h=sdHand(q,sl);
      if(h<r.x) r=vec2(h,4.);
      if(sl<r.x) r=vec2(sl,5.);
    } else { float b=length(rp)-0.33; if(b<r.x) r=vec2(b,0.); }
  }
  return r;
}
vec3 calcN(vec3 p,float e){
  vec2 k=vec2(1,-1);
  return normalize(k.xyy*map(p+k.xyy*e).x+k.yyx*map(p+k.yyx*e).x+k.yxy*map(p+k.yxy*e).x+k.xxx*map(p+k.xxx*e).x);
}
float shadow(vec3 ro,vec3 rd,float tmax){
  float res=1.,t=0.002;
  for(int i=0;i<36;i++){ float h=map(ro+rd*t).x; res=min(res,10.*h/t); t+=clamp(h,0.0015,0.03); if(res<0.002||t>tmax) break; }
  return SAT(res);
}
float ao(vec3 p,vec3 n){ float o=0.,s=1.; for(int i=1;i<=4;i++){ float h=0.004*float(i); o+=(h-map(p+n*h).x)*s; s*=0.7;} return SAT(1.-o*55.); }

void main(){
  vec2 p=screenP(); vec3 ro=uRo; vec3 rd=camRay(p);
  float t=uT;
  float lift,rel; turnState(t,gTh,gC,lift,rel);
  // hand placement: follows page tip while lifting, otherwise rests at the right of the book
  float hz=-0.052;
  vec2 tip=pageTip(hz);
  vec3 grip=vec3(tip.x+0.050,tip.y+0.026,hz+0.018);
  vec3 rest=vec3(BW+0.052,0.040,-0.045);
  float breathe=0.003*sin(t*0.9);
  HO=mix(rest+vec3(0.,breathe,0.),grip,lift);
  vec3 fw=normalize(mix(vec3(-1.,-0.34,0.38),vec3(-0.85,-0.55,0.30),lift));
  vec3 upv=normalize(vec3(0.,1.,0.)-fw*fw.y);
  vec3 th=normalize(cross(fw,upv));
  HB=mat3(fw,upv,th);
  gCurl=mix(0.42,0.62,lift); gHand=1.;
  LI=0.155*(1.+0.07*sin(t*7.3)*sin(t*2.9)+0.05*(noise(vec2(t*3.,1.))-0.5));
  LP=vec3(-0.27,0.17,0.07);
  vec3 LC=vec3(1.0,0.60,0.28);

  // march
  float tT=-ro.y/rd.y; // table
  float tm=(0.12-ro.y)/rd.y; float tt=max(tm,0.); float id=-1.;
  for(int i=0;i<170;i++){
    vec3 x=ro+rd*tt; vec2 h=map(x);
    if(h.x<0.00012*tt){ id=h.y; break; }
    tt+=h.x*0.8; if(tt>tT) break;
  }
  vec3 col; float depth;
  if(id<0.||tt>tT){ // table
    vec3 P=ro+rd*tT; depth=tT;
    vec3 n=vec3(0,1,0); vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    float sh=shadow(P+n*0.001,l,0.6);
    col=tableAlb(P)*(LC*LI*max(dot(n,l),0.)/d2*sh+vec3(0.006,0.005,0.004));
    vec3 hv=normalize(l-rd); col+=LC*LI/d2*pow(max(dot(n,hv),0.),40.)*0.25*sh;
  } else {
    vec3 P=ro+rd*tt; depth=tt;
    vec3 n=calcN(P,0.00025*max(tt,0.2));
    vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    float sh=shadow(P+n*0.0008,l,0.6);
    float oc=ao(P,n);
    float ndl=dot(n,l);
    vec3 E=LC*LI/d2;
    vec3 amb=vec3(0.03,0.022,0.015)*oc+vec3(0.07,0.045,0.025)*oc*max(dot(n,normalize(vec3(0.6,1.,-0.5))),0.);
    if(id<1.5){ // page block
      float ax=abs(P.x);
      float top=smoothstep(-0.0015,-0.0002,P.y-pageH(ax));
      vec3 alb=paperAlb(P,ax);
      alb=mix(alb,vec3(0.16,0.13,0.11),textMask(ax,P.z)*top);
      // ribbon on the left page
      float rb=smoothstep(0.0012,0.0,abs(P.x+0.022+P.z*0.06)-0.0035)*top;
      alb=mix(alb,vec3(0.30,0.03,0.02),rb);
      vec3 c=alb*(E*max(ndl,0.)*sh+amb);
      // gilded page edges
      float edge=1.-top;
      vec3 gold=vec3(0.95,0.62,0.22);
      float stripes=0.75+0.25*sin(P.y*9000.);
      vec3 hv=normalize(l-rd);
      vec3 g=gold*stripes*(E*(0.25*max(ndl,0.)+1.2*pow(max(dot(n,hv),0.),24.))*sh+amb);
      col=mix(c,g,edge);
      // sheen of paper
      col+=E*0.04*pow(max(dot(n,hv),0.),12.)*sh*top;
    } else if(id<2.5){ // leather cover
      vec3 hv=normalize(l-rd);
      col=leatherAlb(P)*(E*max(ndl,0.)*sh+amb)+E*0.12*pow(max(dot(n,hv),0.),30.)*sh;
    } else if(id<3.5){ // turning page (translucent)
      vec3 alb=paperAlb(P,abs(P.x))*1.02;
      float front=max(ndl,0.), back=max(-ndl,0.);
      vec3 trans=alb*vec3(1.0,0.82,0.55)*back*0.55;
      col=alb*E*front*sh+E*trans*sh+alb*amb;
    } else if(id<4.5){ // skin
      vec3 alb=vec3(0.50,0.30,0.21)*(0.9+0.15*fbm(P.xz*300.));
      float wrap=SAT((ndl+0.45)/1.45);
      vec3 sss=vec3(0.65,0.18,0.08)*SAT(1.-abs(ndl)*1.6)*0.6;
      vec3 hv=normalize(l-rd);
      col=alb*(E*(wrap*mix(0.35,1.,sh))+amb*2.)+E*sss*alb*sh+E*0.05*pow(max(dot(n,hv),0.),20.)*sh;
    } else { // sleeve (dark wool)
      vec3 alb=vec3(0.06,0.045,0.035)*(0.7+0.6*noise(P.xz*500.));
      col=alb*(E*SAT((ndl+0.2)/1.2)*sh+amb);
    }
  }
  // out-of-focus candle glow at the left edge
  col+=LC*0.05*exp(-length(p-vec2(-0.32,0.38))*6.);
  fragColor=vec4(col,cocOf(depth));
}
