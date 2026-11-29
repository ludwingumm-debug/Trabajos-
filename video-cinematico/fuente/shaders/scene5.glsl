// SCENE 5 — hands pressed together in prayer above an open Bible, backlit by warm light from above and behind
vec3 HO; vec3 AX,BX,CX;          // wrist origin; finger axis, thumb axis, palm normal (mirror plane x=0)
// near (right, x>0) hand and far (left) hand; the far one sits a few millimetres higher so its fingertips show
vec3 localR(vec3 w){ vec3 r=w-HO; return vec3(dot(r,AX)-0.090,dot(r,CX)-0.0118,dot(r,BX)); }
vec3 localL(vec3 w){ vec3 r=w-HO-AX*0.0055-BX*0.0035; return vec3(dot(r,AX)-0.090,-dot(r,CX)-0.0118,dot(r,BX)); }
vec3 prayLocal(vec3 w){ return dot(w-HO,CX)>0.?localR(w):localL(w); }
float handsSD(vec3 p){ return min(sdHandL(localR(p)),sdHandL(localL(p))); }
float sleevesSD(vec3 p){ return min(sdSleeveL(localR(p)),sdSleeveL(localL(p))); }
float veinH(vec3 q){
  float m=smoothstep(-0.092,-0.070,q.x)*smoothstep(0.004,-0.012,q.x)*smoothstep(0.004,0.012,q.y);
  if(m<=0.) return 0.;
  float v=0.;
  v+=exp(-pow((q.z-(0.010+0.0045*sin(q.x*70.+0.6)))/0.0019,2.));
  v+=exp(-pow((q.z-(-0.006+0.0040*sin(q.x*85.+2.1)+0.10*(q.x+0.05)))/0.0017,2.))*0.85;
  v+=exp(-pow((q.z-(-0.020+0.0035*sin(q.x*60.+4.0)))/0.0016,2.))*0.6;
  return v*m;
}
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
  // palms pressed together, fingers up, thumbs toward the person; forearms run back to the elbows on the table
  HO=vec3(0.0,0.074+br,-0.036);
  AX=normalize(vec3(0.,0.86,0.51));
  BX=normalize(vec3(0.,0.51,-0.86));
  CX=vec3(1.,0.,0.);
  HP.f[0]=vec4(0.03,0.05,0.03,0.0); HP.f[1]=vec4(0.03,0.05,0.04,0.0);
  HP.f[2]=vec4(0.04,0.06,0.04,0.0); HP.f[3]=vec4(0.06,0.08,0.05,-0.01);
  HP.th=vec4(0.52,0.26,0.05,0.03);
  HP.fy=-0.0015; HP.fwid=1.16;
  vec3 elbow=vec3(0.17,0.040,-0.33);
  vec3 Fw=normalize(elbow-HO);
  HP.arm=normalize(vec3(dot(Fw,AX),dot(Fw,CX),dot(Fw,BX))); HP.armLen=length(elbow-HO);
  // golden back light, high and behind the hands (far side from the camera), plus a faint fill
  vec3 LP=vec3(-0.28,0.40,-0.02);
  vec3 LC=vec3(1.0,0.74,0.42);
  vec3 FP=vec3(0.45,0.30,0.25);
  float tT=rd.y<0.?-ro.y/rd.y:2.0;
  float tt=(ro.y>0.30&&rd.y<0.)?(0.30-ro.y)/rd.y:0.; float id=-1.;
  for(int i=0;i<170;i++){ vec3 x=ro+rd*tt; vec2 h=map(x); if(h.x<0.00012*tt){id=h.y;break;} tt+=h.x*0.8; if(tt>tT) break; }
  vec3 col; float depth;
  if(rd.y>=0.&&id<0.){ col=vec3(0.004,0.003,0.0025); depth=2.; }
  else if(id<0.||tt>tT){
    vec3 P=ro+rd*tT; depth=tT;
    vec3 l=normalize(LP-P); float d2=dot(LP-P,LP-P);
    float spot=exp(-dot(P.xz-vec2(-0.10,-0.01),P.xz-vec2(-0.10,-0.01))*9.);
    float sh=shadow(P+vec3(0,0.001,0),l,0.8);
    col=tableAlb(P)*LC*spot*sh*l.y/d2*0.11;
  } else {
    vec3 P=ro+rd*tt; depth=tt;
    vec3 n=calcN(P,0.0007);
    vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    float spot=exp(-dot(P.xz-vec2(-0.10,-0.01),P.xz-vec2(-0.10,-0.01))*9.);
    vec3 E=LC*0.26*spot/d2;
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
      // veins on the back of the hand: bump the normal from the height field
      float e=0.0006, h0=veinH(q);
      vec3 gb=vec3(veinH(prayLocal(P+vec3(e,0,0)))-h0,veinH(prayLocal(P+vec3(0,e,0)))-h0,veinH(prayLocal(P+vec3(0,0,e)))-h0)/e;
      ns=normalize(ns-0.00055*(gb-ns*dot(gb,ns)));
      col=skinLit(alb,ns,rd,l,E,sh,oc,det,amb*2.)*0.55;
      // rim light along the silhouette
      float edge=pow(1.-SAT(dot(ns,-rd)),2.5);
      col+=E*vec3(1.0,0.80,0.55)*edge*SAT(dot(ns,l)+0.35)*0.85;
      // light passing through thin parts (fingers, edges): deep warm red, strongest when looking toward the light
      float thin=smoothstep(-0.011,-0.002,handsSD(P-n*0.014));
      float toward=pow(SAT(dot(rd,l)*0.5+0.5),3.);
      float silh=pow(1.-SAT(dot(ns,-rd)),1.6);
      col+=E*vec3(1.0,0.30,0.09)*alb*thin*silh*(0.10+0.45*toward);
      // soft bounce from the lit pages below, so the hands keep their form
      col+=alb*LC*0.085*SAT(-ns.y*0.85+0.15)*oc;
      // nails and knuckles catch the back light at grazing angles
      col+=E*vec3(1.0,0.9,0.75)*(det.x*0.6+det.w*0.12)*pow(edge,0.7)*SAT(dot(ns,l)+0.5)*0.5;
      vec3 fl=normalize(FP-P); col+=alb*vec3(0.30,0.24,0.20)*0.012*SAT(dot(ns,fl));
    } else {
      vec3 alb=vec3(0.07,0.05,0.04)*(0.7+0.6*noise(P.xy*600.+P.z*300.));
      col=alb*(E*SAT((ndl+0.2)/1.2)*sh+amb);
    }
  }
  // warm haze around the light, held back where the hands block it
  if(id<3.5){
    vec3 Lh=vec3(-0.12,0.20,-0.02);
    float tc=max(dot(Lh-ro,rd),0.); float dl=length(ro+rd*tc-Lh);
    col+=LC*0.05/(dl*dl*28.+0.30);
  }
  fragColor=vec4(col,cocOf(depth));
}
