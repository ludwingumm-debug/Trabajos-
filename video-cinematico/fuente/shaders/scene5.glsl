// SCENE 5 — two hands clasped in prayer (fingers interlaced), resting on an open Bible, light from above
vec3 HO; mat3 HBm;              // right hand: knuckle origin and basis (columns: fingers, back of hand, thumb)
const float LSHIFT=0.0086;      // the left hand sits half a finger lower, so the fingers alternate
vec3 toLocalR(vec3 w){ return (w-HO)*HBm; }
vec3 toLocalL(vec3 w){ return (vec3(-w.x,w.y+LSHIFT,w.z+0.003)-HO)*HBm; }
vec3 prayLocal(vec3 w){ vec3 a=toLocalR(w), b=toLocalL(w); return sdHandL(a)<sdHandL(b)?a:b; }
float handsSD(vec3 p){ return min(sdHandL(toLocalR(p)),sdHandL(toLocalL(p))); }
float sleevesSD(vec3 p){ return min(sdSleeveL(toLocalR(p)),sdSleeveL(toLocalL(p))); }
vec2 map(vec3 p){
  vec2 r=vec2(sdPages(p),1.);
  float cv=sdCover(p); if(cv<r.x) r=vec2(cv,2.);
  vec3 rp=p-vec3(0.,HO.y,HO.z-0.12);
  if(dot(rp,rp)<0.46*0.46){ float h=handsSD(p); float sl=sleevesSD(p); if(h<r.x) r=vec2(h,4.); if(sl<r.x) r=vec2(sl,5.); }
  else { float bb=length(rp)-0.44; if(bb<r.x) r=vec2(bb,0.); }
  return r;
}
// occluders for shadows: only the hands and sleeves (the pages do not shadow themselves)
float mapOcc(vec3 p){
  vec3 rp=p-vec3(0.,HO.y,HO.z-0.12);
  if(dot(rp,rp)>0.46*0.46) return length(rp)-0.44;
  return min(handsSD(p),sleevesSD(p));
}
vec3 calcN(vec3 p,float e){vec2 k=vec2(1,-1);
  return normalize(k.xyy*map(p+k.xyy*e).x+k.yyx*map(p+k.yyx*e).x+k.yxy*map(p+k.yxy*e).x+k.xxx*map(p+k.xxx*e).x);}
float shadow(vec3 ro,vec3 rd,float tmax){
  // smooth soft shadow (small steps + distance-based penumbra estimate, no banding)
  float res=1.,t=0.004,ph=1e10;
  for(int i=0;i<72;i++){
    float h=mapOcc(ro+rd*t);
    float y=h*h/(2.*ph); float d=sqrt(max(h*h-y*y,0.));
    res=min(res,11.*d/max(t-y,1e-4));
    ph=h; t+=clamp(h,0.0008,0.010);
    if(res<0.002||t>tmax) break;
  }
  res=SAT(res); return res*res*(3.-2.*res);
}
float ao(vec3 p,vec3 n){float o=0.,s=1.;for(int i=1;i<=5;i++){float h=0.005*float(i);o+=max(h-mapOcc(p+n*h),0.)*s;s*=0.7;}return SAT(1.-o*22.);}
void main(){
  vec2 p=screenP(); vec3 ro=uRo; vec3 rd=camRay(p);
  float t=uT;
  float br=0.0010*sin(t*0.8);
  // right hand (left is its mirror): back of the hand faces out and a little up, palm toward the other hand,
  // thumb on top; fingers wrap over the other hand; little-finger edge rests on the pages; forearm back to the elbow
  vec3 Yd=normalize(vec3(0.92,0.36,0.));
  vec3 X0=normalize(vec3(-0.22,0.,0.975));
  vec3 Xf=normalize(X0-Yd*dot(X0,Yd));
  vec3 Zt=cross(Xf,Yd);
  HBm=mat3(Xf,Yd,Zt);
  HO=vec3(0.016,0.061+br,0.010);
  HP.f[0]=vec4(1.00,0.72,0.34, 0.13);
  HP.f[1]=vec4(1.04,0.74,0.34, 0.045);
  HP.f[2]=vec4(1.08,0.76,0.36,-0.045);
  HP.f[3]=vec4(1.12,0.78,0.38,-0.13);
  HP.th=vec4(0.30,0.08,0.50,0.10);
  HP.fy=0.; HP.fwid=1.08;
  vec3 elbow=vec3(0.20,0.036,-0.33);
  vec3 W=HO+HBm*vec3(-0.084,0.,0.);
  vec3 Fw=normalize(elbow-W);
  HP.arm=normalize(Fw*HBm); HP.armLen=length(elbow-W);
  vec3 LP=vec3(0.03,0.58,0.20);
  vec3 LC=vec3(1.0,0.78,0.52);
  float tT=-ro.y/rd.y;
  float tt=max((0.26-ro.y)/rd.y,0.); float id=-1.;
  for(int i=0;i<170;i++){ vec3 x=ro+rd*tt; vec2 h=map(x); if(h.x<0.00012*tt){id=h.y;break;} tt+=h.x*0.8; if(tt>tT) break; }
  vec3 col; float depth;
  if(id<0.||tt>tT){
    vec3 P=ro+rd*tT; depth=tT;
    vec3 l=normalize(LP-P); float d2=dot(LP-P,LP-P);
    float spot=exp(-dot(P.xz-vec2(0.01,0.06),P.xz-vec2(0.01,0.06))*24.);
    float sh=shadow(P+vec3(0,0.001,0),l,0.8);
    col=tableAlb(P)*LC*0.55*spot*sh*l.y/d2*0.36;
  } else {
    vec3 P=ro+rd*tt; depth=tt;
    vec3 n=calcN(P,0.0007);
    vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    float spot=exp(-dot(P.xz-vec2(0.01,0.06),P.xz-vec2(0.01,0.06))*24.);
    vec3 E=LC*0.20*spot/d2;
    float sh=id>2.5?1.:shadow(P+n*0.002,l,0.8);
    float oc=ao(P,n);
    float ndl=dot(n,l);
    vec3 amb=vec3(0.012,0.009,0.007)*oc;
    vec3 hv=normalize(l-rd);
    if(id<1.5){
      float ax=abs(P.x);
      float top=smoothstep(0.12,0.30,n.y);
      vec3 alb=paperAlb(P,ax);
      alb=mix(alb,vec3(0.25,0.21,0.17),textMask(ax,P.z)*top*0.6);
      vec3 c=alb*(E*max(ndl,0.)*sh*oc+amb);
      vec3 g=vec3(0.95,0.62,0.22)*(E*(0.25*max(ndl,0.)+1.2*pow(max(dot(n,hv),0.),24.))*sh+amb);
      col=mix(c,g,1.-top);
    } else if(id<2.5){
      col=leatherAlb(P)*(E*max(ndl,0.)*sh+amb)+E*0.12*pow(max(dot(n,hv),0.),30.)*sh;
    } else if(id<4.5){
      vec3 q=prayLocal(P);
      vec4 det=handDetail(q);
      vec3 ns=skinN(n,P);
      det.y*=0.45; det.x*=0.8;
      vec3 alb=skinAlb(q,det); alb=mix(alb,vec3(dot(alb,vec3(0.36,0.42,0.22))),0.28);
      col=skinLit(alb,ns,rd,l,E,sh,oc,det,amb*2.);
      col+=LC*0.05*pow(1.-max(dot(ns,-rd),0.),4.)*SAT(ns.y+0.3)*oc;
    } else {
      vec3 alb=vec3(0.07,0.05,0.04)*(0.7+0.6*noise(P.xy*600.+P.z*300.));
      col=alb*(E*SAT((ndl+0.2)/1.2)*sh+amb);
    }
  }
  fragColor=vec4(col,cocOf(depth));
}
