// SCENE 4 — a single white candle burning in darkness, bokeh behind
const float CR=0.028, CH=0.110;
float FH; vec2 FS; // flame height, sway
float sdCandle(vec3 p){
  float r=length(p.xz);
  float an=atan(p.z,p.x);
  float R=CR+0.0005*noise(vec2(an*4.,p.y*50.));
  float rr=0.0035;
  vec2 w=vec2(r-R+rr,abs(p.y-CH*0.5)-CH*0.5+rr);
  float body=min(max(w.x,w.y),0.)+length(max(w,0.))-rr;
  float lip=0.0012*noise(vec2(an*6.,1.));
  float pool=sdEllipsoid(p-vec3(0.,CH+0.0035+lip,0.),vec3(0.0235,0.0085,0.0235));
  body=max(body,-pool);
  body=smin(body,sdCapsule2(p,vec3(0.0272,CH-0.002,0.006),vec3(0.0288,CH-0.030,0.0065),0.0034,0.0028),0.003);
  body=smin(body,sdCapsule2(p,vec3(-0.012,CH-0.003,-0.025),vec3(-0.0128,CH-0.018,-0.0266),0.003,0.0026),0.003);
  return body;
}
float sdWick(vec3 p){ return sdCapsule2(p,vec3(0.,CH-0.006,0.),vec3(0.0012+FS.x*0.2,CH+0.0075,0.0004),0.0008,0.0006); }
vec2 map(vec3 p){ vec2 r=vec2(sdCandle(p),1.); float w=sdWick(p); if(w<r.x) r=vec2(w,2.); return r; }
vec3 calcN(vec3 p){vec2 k=vec2(1,-1);float e=0.0002;
  return normalize(k.xyy*map(p+k.xyy*e).x+k.yyx*map(p+k.yyx*e).x+k.yxy*map(p+k.yxy*e).x+k.xxx*map(p+k.xxx*e).x);}
vec3 flame(vec2 q){
  float v=q.y/FH;
  float sway=FS.x*v*v+0.00045*sin(v*8.-uT*3.2)*v;
  float x=q.x-sway;
  float w=0.0062*pow(max(v+0.07,0.),0.5)*pow(max(1.-v,0.),0.8)*1.3;
  float d=abs(x)/max(w,1e-5);
  float inside=smoothstep(1.0,0.45,d)*smoothstep(-0.08,0.0,v)*smoothstep(1.0,0.82,v);
  float core=smoothstep(0.8,0.0,d)*smoothstep(-0.04,0.22,v)*smoothstep(0.85,0.35,v);
  vec3 c=vec3(1.0,0.40,0.09)*inside*4.0+vec3(1.0,0.80,0.52)*core*11.0;
  float blue=smoothstep(1.0,0.5,d)*smoothstep(0.22,0.02,v)*smoothstep(-0.08,0.0,v);
  c+=vec3(0.12,0.22,1.0)*blue*1.4;
  c*=1.-0.65*smoothstep(0.4,0.0,d)*smoothstep(0.22,0.04,v)*step(-0.05,v);
  float halo=exp(-length(vec2(x,(q.y-FH*0.38)*0.55))/0.0075);
  c+=vec3(1.0,0.5,0.18)*halo*0.9;
  return c;
}
void main(){
  vec2 p=screenP(); vec3 ro=uRo; vec3 rd=camRay(p);
  float t=uT;
  FH=0.033*(1.+0.05*sin(t*1.3)+0.06*(noise(vec2(t*0.9,2.))-0.5));
  FS=vec2(0.0013*sin(t*0.7)+0.0016*(noise(vec2(t*0.6,5.))-0.5),0.);
  vec3 LP=vec3(FS.x*0.5,CH+0.012+FH*0.35,0.);
  float LI=0.020*(1.+0.06*sin(t*5.1)*sin(t*1.7)+0.08*(noise(vec2(t*2.,9.))-0.5));
  vec3 LC=vec3(1.0,0.58,0.26);
  // background: darkness with large soft bokeh
  vec3 col=vec3(0.0035,0.0025,0.002);
  for(int i=0;i<16;i++){
    float fi=float(i);
    vec3 bp=vec3((hash11(fi*3.1)-0.5)*1.6,0.02+hash11(fi*7.7)*0.55,1.4+hash11(fi*1.9)*1.8);
    bp.y+=0.008*sin(t*0.2+fi);
    vec3 d=bp-ro; float z=dot(d,camW);
    vec2 sp=vec2(dot(d,camU),dot(d,camV))/z*uF;
    float rad=0.035+0.05*hash11(fi*5.3);
    float dd=length(p-sp);
    float disc=smoothstep(rad,rad*0.92,dd);
    float ring=smoothstep(rad*0.75,rad*0.98,dd)*disc;
    float on=0.10+0.32*pow(hash11(fi*9.1),2.);
    vec3 bc=mix(vec3(1.0,0.55,0.2),vec3(1.0,0.75,0.42),hash11(fi*2.3));
    col+=bc*on*(disc*(0.8+0.15*noise(p*60.+fi))+ring*0.35)*(0.9+0.1*sin(t*0.5+fi*3.));
  }
  float depth=3.;
  // dark table surface
  float tT=rd.y<0.?-ro.y/rd.y:1e4; if(tT<1e3&&(ro+rd*tT).z>0.16) tT=1e4;
  float tt=0.0; float id=-1.;
  for(int i=0;i<140;i++){ vec3 x=ro+rd*tt; vec2 h=map(x); if(h.x<0.00006*tt+0.00002){id=h.y;break;} tt+=h.x*0.9; if(tt>1.2) break; }
  float tFlamePlane=dot(vec3(0.,0.,0.)-ro,camW)/dot(rd,camW);
  if(id>0.&&tt<tT){
    vec3 P=ro+rd*tt; vec3 n=calcN(P); depth=tt;
    vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    if(id<1.5){
      vec3 alb=vec3(0.93,0.89,0.82);
      float ndl=dot(n,l);
      vec3 dif=LC*LI/d2*max(ndl,0.);
      // subsurface glow of the translucent wax near the flame
      float sss=exp(-(CH-P.y)*42.)*1.5+exp(-(CH-P.y)*14.)*0.12;
      vec3 sc=vec3(1.0,0.52,0.20)*sss*LI*55.;
      float pool=smoothstep(CH-0.004,CH-0.001,P.y)*smoothstep(0.024,0.018,length(P.xz));
      vec3 hv=normalize(l-rd);
      vec3 spec=LC*LI/d2*pow(max(dot(n,hv),0.),mix(20.,220.,pool))*mix(0.04,0.9,pool);
      float edge=pow(max(dot(n,-rd),0.),0.6);
      col=(alb*(dif*0.6+sc)+spec+alb*vec3(0.004,0.003,0.0025))*mix(0.35,1.,edge);
    } else {
      float ember=smoothstep(CH+0.0055,CH+0.0078,P.y);
      col=vec3(0.02,0.012,0.008)+vec3(1.0,0.35,0.06)*ember*3.;
    }
  } else if(tT<1e3){
    vec3 P=ro+rd*tT; depth=tT;
    vec3 l=LP-P; float d2=dot(l,l); l/=sqrt(d2);
    float r=length(P.xz);
    float sh=smoothstep(CR*0.8,CR*1.6,r);
    col=vec3(0.035,0.022,0.014)*(0.6+0.6*fbm(P.xz*90.))*LC*LI/d2*max(l.y,0.)*sh*0.7;
    col+=LC*LI*0.02/d2*exp(-r*30.)*sh;
  }
  // flame (emissive, in front of whatever lies behind it)
  if(tFlamePlane>0.&&(id<0.||tFlamePlane<tt+0.004)){
    vec3 X=ro+rd*tFlamePlane;
    vec2 q=vec2(dot(X,camU),X.y-(CH+0.0065));
    col+=flame(q)*(0.6+0.4*smoothstep(-0.003,0.003,q.y));
  }
  fragColor=vec4(col,cocOf(depth));
}
