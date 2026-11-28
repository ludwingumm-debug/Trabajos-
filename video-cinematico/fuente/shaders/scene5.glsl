// SCENE 5 — hands pressed together in prayer, resting on an open Bible, light from above
vec3 HO; vec3 AX, BX, CX; // origin (heel of hands), finger axis, thumb axis, palm-normal axis (mirror)
// world -> hand-local (mirrored across the palm plane, so one model makes both hands)
vec3 prayLocal(vec3 w){
  vec3 r=w-HO;
  return vec3(dot(r,AX)-0.090,abs(dot(r,CX))-0.0118,dot(r,BX));
}
vec2 map(vec3 p){
  vec2 r=vec2(sdPages(p),1.);
  float cv=sdCover(p); if(cv<r.x) r=vec2(cv,2.);
  vec3 rp=p-HO;
  if(dot(rp,rp)<0.40*0.40){ vec3 q=prayLocal(p); float h=sdHandL(q); float sl=sdSleeveL(q); if(h<r.x) r=vec2(h,4.); if(sl<r.x) r=vec2(sl,5.); }
  else { float b=length(rp)-0.38; if(b<r.x) r=vec2(b,0.); }
  return r;
}
vec3 calcN(vec3 p,float e){vec2 k=vec2(1,-1);
  return normalize(k.xyy*map(p+k.xyy*e).x+k.yyx*map(p+k.yyx*e).x+k.yxy*map(p+k.yxy*e).x+k.xxx*map(p+k.xxx*e).x);}
float shadow(vec3 ro,vec3 rd,float tmax){float res=1.,t=0.012;
  for(int i=0;i<40;i++){float h=map(ro+rd*t).x;res=min(res,8.*h/t);t+=clamp(h,0.0015,0.03);if(res<0.002||t>tmax)break;}return SAT(res);}
float ao(vec3 p,vec3 n){float o=0.,s=1.;for(int i=1;i<=5;i++){float h=0.005*float(i);o+=(h-map(p+n*h).x)*s;s*=0.7;}return SAT(1.-o*22.);}
void main(){
  vec2 p=screenP(); vec3 ro=uRo; vec3 rd=camRay(p);
  float t=uT;
  // hands: heel resting just above the pages, fingers up and forward
  float br=0.0015*sin(t*0.8);
  HO=vec3(0.0,0.036+br,-0.012);
  AX=normalize(vec3(0.,0.80,0.60));
  BX=normalize(vec3(0.,0.60,-0.80));
  CX=vec3(1.,0.,0.);
  // palms pressed together, fingers straight and touching, thumbs resting along the index fingers
  HP.f[0]=vec4(0.03,0.05,0.03,0.02); HP.f[1]=vec4(0.03,0.05,0.04,0.0);
  HP.f[2]=vec4(0.04,0.06,0.04,-0.01); HP.f[3]=vec4(0.06,0.08,0.05,-0.03);
  HP.th=vec4(0.56,0.30,0.06,0.03);
  HP.fy=-0.0015; HP.arm=normalize(vec3(-1.,0.40,-0.18)); HP.armLen=0.26;
  vec3 LP=vec3(0.02,0.60,0.06);
  vec3 LC=vec3(1.0,0.78,0.52);
  float tT=-ro.y/rd.y;
  float tt=max((0.26-ro.y)/rd.y,0.); float id=-1.;
  for(int i=0;i<170;i++){ vec3 x=ro+rd*tt; vec2 h=map(x); if(h.x<0.00012*tt){id=h.y;break;} tt+=h.x*0.8; if(tt>tT) break; }
  vec3 col; float depth;
  if(id<0.||tt>tT){
    vec3 P=ro+rd*tT; depth=tT;
    vec3 l=normalize(LP-P); float d2=dot(LP-P,LP-P);
    float spot=exp(-dot(P.xz-vec2(0.01,0.03),P.xz-vec2(0.01,0.03))*30.);
    float sh=shadow(P+vec3(0,0.001,0),l,0.8);
    col=tableAlb(P)*LC*0.55*spot*sh*l.y/d2*0.36;
  } else {
    vec3 P=ro+rd*tt; depth=tt;
    vec3 n=calcN(P,0.0007);
    vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    float spot=exp(-dot(P.xz-vec2(0.01,0.03),P.xz-vec2(0.01,0.03))*30.);
    vec3 E=LC*0.20*spot/d2;
    float sh=id>2.5?1.:shadow(P+n*0.002,l,0.8);
    float oc=ao(P,n);
    float ndl=dot(n,l);
    vec3 amb=vec3(0.012,0.009,0.007)*oc;
    vec3 hv=normalize(l-rd);
    if(id<1.5){
      float ax=abs(P.x);
      float top=smoothstep(-0.0015,-0.0002,P.y-pageH(ax));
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
      col=skinLit(skinAlb(q,det),ns,rd,l,E,sh,oc,det,amb*2.);
      col+=LC*0.05*pow(1.-max(dot(ns,-rd),0.),4.)*SAT(ns.y+0.3)*oc;
    } else {
      vec3 alb=vec3(0.07,0.05,0.04)*(0.7+0.6*noise(P.xy*600.+P.z*300.));
      col=alb*(E*SAT((ndl+0.2)/1.2)*sh+amb);
    }
  }
  fragColor=vec4(col,cocOf(depth));
}
