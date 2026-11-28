// SCENE 5 — hands pressed together in prayer, resting on an open Bible, light from above
vec3 HO; vec3 AX, BX, CX; // origin (heel of hands), finger axis, thumb axis, palm-normal axis (mirror)
float sdPray(vec3 w, out float sleeve){
  vec3 r=w-HO;
  vec3 h=vec3(dot(r,AX),dot(r,BX),abs(dot(r,CX)));   // mirrored: left hand = right hand
  // palm + back of hand
  float d=sdRoundBox(h-vec3(0.047,0.0,0.0135),vec3(0.046,0.037,0.0115),0.0105);
  d=smin(d,sdEllipsoid(h-vec3(0.045,0.0,0.019),vec3(0.05,0.038,0.014)),0.012);
  d=smin(d,sdEllipsoid(h-vec3(0.022,0.028,0.013),vec3(0.03,0.017,0.013)),0.01);   // thumb muscle
  float fd=1e9;
  for(int i=0;i<4;i++){
    float fi=float(i);
    float bb=0.0250-fi*0.0167;
    float L=(i==0)?0.077:((i==1)?0.085:((i==2)?0.079:0.062));
    float a0=(i==3)?0.086:0.092;
    float r0=0.0092-fi*0.0005;
    vec3 a=vec3(a0,bb,r0*0.95);
    float bend=0.04+0.02*fi;
    vec3 b=a+vec3(cos(bend),0.,-sin(bend)*0.3)*L*0.44;
    vec3 c=b+vec3(cos(bend*2.),0.,-sin(bend*2.)*0.3)*L*0.31;
    vec3 e=c+vec3(cos(bend*3.),0.,-sin(bend*3.)*0.3)*L*0.25;
    float f=sdCapsule2(h,a,b,r0,r0*0.93);
    f=smin(f,sdCapsule2(h,b,c,r0*0.93,r0*0.86),0.002);
    f=smin(f,sdCapsule2(h,c,e,r0*0.86,r0*0.76),0.002);
    fd=smin(fd,f,0.0045);
  }
  d=smin(d,fd,0.008);
  // thumbs, resting along the index fingers
  d=smin(d,sdCapsule2(h,vec3(0.012,0.040,0.016),vec3(0.052,0.046,0.011),0.0125,0.0102),0.008);
  d=smin(d,sdCapsule2(h,vec3(0.052,0.046,0.011),vec3(0.086,0.043,0.0095),0.0102,0.0090),0.003);
  // wrists into forearms (spreading back toward the body)
  vec3 fa=normalize(vec3(-1.0,-0.18,0.40));
  d=smin(d,sdCapsule2(h,vec3(0.004,-0.004,0.018),vec3(0.004,-0.004,0.018)+fa*0.26,0.025,0.035),0.018);
  sleeve=sdCapsule2(h,vec3(0.004,-0.004,0.018)+fa*0.075,vec3(0.004,-0.004,0.018)+fa*0.40,0.041,0.056);
  sleeve+=0.0015*sin(dot(h,fa)*140.);
  return d;
}
vec2 map(vec3 p){
  vec2 r=vec2(sdPages(p),1.);
  float cv=sdCover(p); if(cv<r.x) r=vec2(cv,2.);
  vec3 rp=p-HO;
  if(dot(rp,rp)<0.40*0.40){ float sl; float h=sdPray(p,sl); if(h<r.x) r=vec2(h,4.); if(sl<r.x) r=vec2(sl,5.); }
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
      vec3 hl=P-HO; float ha=dot(hl,AX);
      float crease=smoothstep(0.004,0.0,abs(ha-0.128))+smoothstep(0.004,0.0,abs(ha-0.155))+0.6*smoothstep(0.005,0.0,abs(ha-0.093));
      vec3 alb=vec3(0.56,0.41,0.33)*(0.93+0.12*fbm(vec2(dot(hl,BX),ha)*vec2(400.,150.)))*(1.-0.22*crease);
      float wrap=SAT((ndl+0.35)/1.35);
      vec3 sss=vec3(0.6,0.22,0.12)*SAT(1.-abs(ndl)*1.5)*0.40;
      col=alb*(E*wrap*mix(0.25,1.,sh)*oc+amb*2.)+E*sss*alb*sh*oc+E*0.07*pow(max(dot(n,hv),0.),24.)*sh;
      // subtle rim from behind
      col+=LC*0.05*pow(1.-max(dot(n,-rd),0.),4.)*SAT(n.y+0.3)*oc;
    } else {
      vec3 alb=vec3(0.07,0.05,0.04)*(0.7+0.6*noise(P.xy*600.+P.z*300.));
      col=alb*(E*SAT((ndl+0.2)/1.2)*sh+amb);
    }
  }
  fragColor=vec4(col,cocOf(depth));
}
