// Anatomical hand (scenes 2 and 5).
// Local frame: x toward the fingertips, y = back of the hand (dorsal), z = thumb side. MCP knuckles at x≈0, wrist at x≈-0.086.
struct HandPose {
  vec4 f[4];    // index..pinky: MCP flex, PIP flex, DIP flex, splay
  vec4 th;      // thumb: abduction, abduction change per joint, flex, flex change per joint
  float fy;     // finger base height
  vec3 arm;     // forearm direction (local)
  float armLen;
  float fwid;   // finger width factor (side to side), 1 = round
};
HandPose HP;

const vec3 FBASE0=vec3(0.000,0.,0.0250), FBASE1=vec3(0.004,0.,0.0083), FBASE2=vec3(0.000,0.,-0.0085), FBASE3=vec3(-0.010,0.,-0.0238);
vec3 fBase(int i){ return i==0?FBASE0:(i==1?FBASE1:(i==2?FBASE2:FBASE3)); }
float fLen(int i){ return i==0?0.080:(i==1?0.088:(i==2?0.083:0.066)); }
float fRad(int i){ return i==0?0.0089:(i==1?0.0092:(i==2?0.0086:0.0075)); }
vec3 fdir(float fl,float sp){ return vec3(cos(fl)*cos(sp),-sin(fl),cos(fl)*sin(sp)); }
vec3 fdors(float fl,float sp){ return vec3(sin(fl)*cos(sp),cos(fl),sin(fl)*sin(sp)); }
vec3 tdir(float ab,float fl){ return vec3(cos(ab)*cos(fl),-sin(fl),sin(ab)*cos(fl)); }

void fingerJ(int i,out vec3 M,out vec3 P,out vec3 D,out vec3 T){
  vec4 f=HP.f[i]; float L=fLen(i);
  M=fBase(i)+vec3(0.,HP.fy,0.);
  P=M+fdir(f.x,f.w)*L*0.46;
  D=P+fdir(f.x+f.y,f.w)*L*0.29;
  T=D+fdir(f.x+f.y+f.z,f.w)*L*0.25;
}
void thumbJ(out vec3 C,out vec3 Mc,out vec3 I,out vec3 T){
  vec4 t=HP.th;
  C=vec3(-0.068,-0.007,0.019);
  Mc=C+tdir(t.x,t.z)*0.044;
  I=Mc+tdir(t.x-t.y,t.z+t.w)*0.034;
  T=I+tdir(t.x-2.*t.y,t.z+2.*t.w)*0.027;
}
// elliptical capsule (wider than tall), for wrist and forearm
float sdOvalCap(vec3 q,vec3 a,vec3 b,float ra,float rb){
  vec3 s=vec3(1.,1.22,0.86);
  return sdCapsule2(q*s,a*s,b*s,ra,rb)*0.86;
}
float sdHandL(vec3 q){
  float bb=length(q-vec3(-0.03,0.,0.))-0.16;
  if(bb>0.03) return bb;
  // palm with a slightly domed back
  float d=sdRoundBox(q-vec3(-0.043,-0.0015,0.),vec3(0.041,0.0090,0.031),0.0095);
  for(int i=0;i<4;i++){
    vec3 M=fBase(i)+vec3(0.,HP.fy,0.);
    // metacarpal ridges and MCP knuckles
    d=smin(d,sdCapsule(q,vec3(-0.072,0.0035,fBase(i).z*0.55),M+vec3(-0.006,0.0022,0.),0.0062),0.008);
    d=smin(d,length(q-(M+vec3(-0.004,0.0032,0.)))-fRad(i)*0.95,0.0055);
  }
  // hypothenar and thenar pads
  d=smin(d,sdEllipsoid(q-vec3(-0.050,-0.0065,-0.025),vec3(0.032,0.011,0.010)),0.010);
  d=smin(d,sdEllipsoid(q-vec3(-0.056,-0.0095,0.019),vec3(0.029,0.012,0.016)),0.011);
  // fingers: tapered phalanges, knuckle bulges, fingertip pads; neighbours pressed together
  float fd=1e9;
  for(int i=0;i<4;i++){
    vec4 f=HP.f[i]; float r=fRad(i);
    vec3 M,P,D,T; fingerJ(i,M,P,D,T);
    vec3 sc=vec3(1.,1.,1./HP.fwid); float sf=min(1.,1./HP.fwid);
    vec3 qs=q*sc;
    float g=sdCapsule2(qs,M*sc,P*sc,r,r*0.89)*sf;
    g=smin(g,sdCapsule2(qs,P*sc,D*sc,r*0.89,r*0.80)*sf,0.0010);
    g=smin(g,sdCapsule2(qs,D*sc,T*sc,r*0.80,r*0.69)*sf,0.0008);
    g=smin(g,length(q-(P+fdors(f.x,f.w)*0.0012))-r*0.86,0.0016);           // PIP knuckle
    g=smin(g,length(q-(D+fdors(f.x+f.y,f.w)*0.0008))-r*0.77,0.0012);       // DIP knuckle
    vec3 td=fdir(f.x+f.y+f.z,f.w), tn=fdors(f.x+f.y+f.z,f.w);
    g=smin(g,length(q-(T-td*0.004-tn*0.0016))-r*0.67,0.0012);               // fingertip pad
    fd=(i==0)?g:smin(fd,g,0.0020);
  }
  d=smin(d,fd,0.0065);
  // thumb
  vec3 C,Mc,I,T; thumbJ(C,Mc,I,T);
  float t=sdCapsule2(q,C,Mc,0.0130,0.0108);
  t=smin(t,sdCapsule2(q,Mc,I,0.0106,0.0094),0.0020);
  t=smin(t,sdCapsule2(q,I,T,0.0093,0.0079),0.0016);
  t=smin(t,length(q-(I+normalize(T-I)*0.002))-0.0094,0.002);
  d=smin(d,t,0.0095);
  // wrist into forearm
  vec3 W=vec3(-0.084,-0.001,0.);
  d=smin(d,sdOvalCap(q,W,W+HP.arm*HP.armLen,0.0235,0.0300),0.016);
  return d;
}
float sdSleeveL(vec3 q){
  vec3 W=vec3(-0.084,-0.001,0.);
  float s=sdCapsule2(q,W+HP.arm*0.085,W+HP.arm*0.42,0.037,0.050);
  return s+0.0014*sin(dot(q,HP.arm)*150.+q.y*60.);
}
// shading detail at local point q: x nail, y nail free edge, z joint wrinkles, w redness (knuckles, fingertips)
vec4 handDetail(vec3 q){
  vec4 r=vec4(0.); float best=1e9;
  for(int i=0;i<4;i++){
    vec4 f=HP.f[i]; vec3 M,P,D,T; fingerJ(i,M,P,D,T);
    vec3 ba=T-D; float L2=dot(ba,ba);
    float h=dot(q-D,ba)/L2;
    vec3 c=D+ba*clamp(h,0.,1.);
    float dist=length(q-c);
    if(dist<best){
      best=dist;
      vec3 dn=fdors(f.x+f.y+f.z,f.w); vec3 sn=normalize(cross(ba,dn));
      float rr=fRad(i)*0.72;
      vec3 v=(q-c)/rr;
      float nail=smoothstep(0.40,0.58,h)*smoothstep(0.30,0.60,dot(v,dn))*smoothstep(0.80,0.55,abs(dot(v,sn)));
      r.x=nail; r.y=nail*smoothstep(0.93,1.05,h);
    }
    float wp=exp(-dot(q-P,q-P)/(0.0042*0.0042))*SAT(dot(normalize(q-P+1e-6),fdors(f.x,f.w))*2.);
    float wd=exp(-dot(q-D,q-D)/(0.0034*0.0034))*SAT(dot(normalize(q-D+1e-6),fdors(f.x+f.y,f.w))*2.);
    float along=dot(q,fdir(f.x,f.w));
    r.z=max(r.z,(wp+wd*0.8)*(0.55+0.45*sin(along*2600.)));
    r.w=max(r.w,max(exp(-length(q-M-vec3(-0.004,0.004,0.))/0.007),exp(-length(q-T)/0.008)*0.8));
  }
  vec3 C,Mc,I,T; thumbJ(C,Mc,I,T);
  vec3 ba=T-I; float h=dot(q-I,ba)/dot(ba,ba);
  vec3 c=I+ba*clamp(h,0.,1.);
  if(length(q-c)<best){
    vec3 td=normalize(ba);
    vec3 dn=normalize(vec3(-td.z,0.,td.x)*0.75+vec3(0.,0.66,0.));
    vec3 sn=normalize(cross(td,dn));
    vec3 v=(q-c)/0.0082;
    float nail=smoothstep(0.42,0.60,h)*smoothstep(0.30,0.60,dot(v,dn))*smoothstep(0.80,0.55,abs(dot(v,sn)));
    r.x=nail; r.y=nail*smoothstep(0.93,1.05,h);
  }
  r.w=max(r.w,exp(-length(q-T)/0.009)*0.7);
  return r;
}
vec3 skinAlb(vec3 q,vec4 det){
  vec3 c=vec3(0.60,0.43,0.345)*(0.95+0.09*noise(q.xz*700.+q.y*300.));
  c=mix(c,vec3(0.64,0.37,0.31),det.w*0.55);
  c*=1.-0.22*det.z;
  c=mix(c,vec3(0.76,0.58,0.53),det.x);
  c=mix(c,vec3(0.88,0.84,0.77),det.y);
  return c;
}
vec3 skinN(vec3 n,vec3 wp){
  vec3 g=vec3(noise3(wp*2200.),noise3(wp*2200.+19.1),noise3(wp*2200.+37.3))-0.5;
  return normalize(n+g*0.07);
}
vec3 skinLit(vec3 alb,vec3 n,vec3 rd,vec3 l,vec3 E,float sh,float oc,vec4 det,vec3 amb){
  float ndl=dot(n,l);
  float diff=mix(SAT((ndl+0.32)/1.32),SAT(ndl),0.45);
  vec3 sss=vec3(0.80,0.24,0.10)*SAT(1.-abs(ndl)*1.35)*0.42;
  vec3 hv=normalize(l-rd);
  float nh=SAT(dot(n,hv));
  float spec=pow(nh,mix(22.,110.,det.x))*mix(0.035,0.32,det.x)+pow(nh,5.)*0.012;
  float fr=pow(1.-SAT(dot(n,-rd)),4.);
  return alb*(E*diff*mix(0.32,1.,sh)*oc+amb)+E*alb*sss*mix(0.4,1.,sh)*oc+E*spec*sh+E*vec3(1.,0.85,0.7)*0.025*fr*oc;
}
