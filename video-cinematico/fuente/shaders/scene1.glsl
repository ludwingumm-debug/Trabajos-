// SCENE 1 — dark room, rustic door opening, golden light spilling across the floor
const float DW=0.5, DH=2.1, WT=0.18, CEIL=2.75;
const vec3 LC=vec3(1.0,0.64,0.30);
float ANG;
vec3 L0=vec3(1.0,1.65,2.6), L1=vec3(0.82,1.3,2.35), L2=vec3(1.18,1.05,2.85);

float inOpen(vec2 q,float s){
  return smoothstep(-s,s,DW-abs(q.x))*smoothstep(-s,s,q.y)*smoothstep(-s,s,DH-q.y);
}
float panelBlock(vec3 P,vec3 L,float s){
  vec3 H=vec3(-DW+0.01,0.,WT*0.5);
  vec3 ds=vec3(cos(ANG),0.,sin(ANG)), pn=vec3(-sin(ANG),0.,cos(ANG));
  vec3 d=L-P; float den=dot(d,pn);
  if(abs(den)<1e-6) return 0.;
  float t=dot(H-P,pn)/den;
  if(t<0.||t>1.) return 0.;
  vec3 X=P+d*t; float sx=dot(X-H,ds);
  float w=2.*DW-0.03;
  float ss=s*0.6;
  return smoothstep(-ss,ss,sx)*smoothstep(-ss,ss,w-sx)*smoothstep(-ss,ss,X.y-0.028)*smoothstep(-ss,ss,2.08-X.y);
}
float vis(vec3 P,vec3 L){
  vec3 d=L-P; float o=1.;
  float s=0.006+0.011*max(-P.z,0.);
  if(P.z<0.){ float t=-P.z/d.z; o*=inOpen((P+d*t).xy,s); }
  if(P.z<WT){ float t=(WT-P.z)/d.z; o*=inOpen((P+d*t).xy,s); }
  o*=1.-panelBlock(P,L,s);
  return o;
}
vec3 lightAt(vec3 P,vec3 n,float I){
  vec3 c=vec3(0);
  vec3 Ls[3]; Ls[0]=L0; Ls[1]=L1; Ls[2]=L2;
  for(int k=0;k<3;k++){
    vec3 l=Ls[k]-P; float d2=dot(l,l); l*=inversesqrt(d2);
    c+=vis(P,Ls[k])*max(dot(n,l),0.)/d2;
  }
  return LC*I*c/3.;
}
vec3 beyond(vec3 rd,vec3 X){
  float g=0.75+0.35*smoothstep(0.2,1.8,X.y)+0.15*fbm(X.xy*3.+uT*0.05);
  return LC*vec3(1.0,0.95,0.9)*4.2*g;
}
float plank(vec2 q,float w,out float id){ id=floor(q.x/w); return fract(q.x/w); }

void main(){
  vec2 p=screenP(); vec3 ro=uRo; vec3 rd=camRay(p);
  float t=uT;
  ANG=1.02*smoothstep(0.2,6.6,t)+0.012*sin(t*2.1)*smoothstep(0.2,1.0,t);
  float I=46.0;
  float tH=1e4; int id=0; vec3 n=vec3(0);
  if(rd.y<0.){ float th=-ro.y/rd.y; vec3 X=ro+rd*th; if(X.z<0.){tH=th;id=1;n=vec3(0,1,0);} }
  if(rd.y>0.){ float th=(CEIL-ro.y)/rd.y; vec3 X=ro+rd*th; if(X.z<0.&&th<tH){tH=th;id=2;n=vec3(0,-1,0);} }
  bool through=false; float tw=1e4;
  if(rd.z>0.){ tw=-ro.z/rd.z; if(tw<tH){ vec3 X=ro+rd*tw; if(abs(X.x)<DW&&X.y<DH&&X.y>0.) through=true; else {tH=tw;id=3;n=vec3(0,0,-1);} } }
  float sP=0.;
  if(through){
    tH=1e4; id=5;
    vec3 H=vec3(-DW+0.01,0.,WT*0.5), ds=vec3(cos(ANG),0.,sin(ANG)), pn=vec3(-sin(ANG),0.,cos(ANG));
    float den=dot(rd,pn);
    if(abs(den)>1e-6){ float th=dot(H-ro,pn)/den; vec3 X=ro+rd*th; float sx=dot(X-H,ds);
      if(th>tw-0.2&&sx>0.&&sx<2.*DW-0.03&&X.y>0.028&&X.y<2.08){tH=th;id=4;n=den>0.?-pn:pn;sP=sx;} }
    // jambs
    if(rd.x<0.){ float th=(-DW-ro.x)/rd.x; vec3 X=ro+rd*th; if(th<tH&&X.z>0.&&X.z<WT&&X.y>0.&&X.y<DH){tH=th;id=7;n=vec3(1,0,0);} }
    if(rd.x>0.){ float th=(DW-ro.x)/rd.x; vec3 X=ro+rd*th; if(th<tH&&X.z>0.&&X.z<WT&&X.y>0.&&X.y<DH){tH=th;id=7;n=vec3(-1,0,0);} }
    if(rd.y>0.){ float th=(DH-ro.y)/rd.y; vec3 X=ro+rd*th; if(th<tH&&X.z>0.&&X.z<WT){tH=th;id=7;n=vec3(0,-1,0);} }
    if(rd.y<0.){ float th=-ro.y/rd.y; vec3 X=ro+rd*th; if(th<tH&&X.z>0.){tH=th;id=X.z<WT?8:6;n=vec3(0,1,0);} }
  }
  vec3 P=ro+rd*min(tH,60.);
  vec3 col=vec3(0);
  vec3 amb=vec3(0.016,0.017,0.021)*(0.6+0.8*smoothstep(1.5,-2.5,P.x+0.3*P.y));
  if(id==1){ // wooden floor
    float pid; float pf=plank(P.xz+vec2(0.,0.),0.17,pid);
    float off=hash11(pid)*3.;
    float grain=fbm(vec2(P.x*40.,(P.z+off)*3.))*0.6+fbm(vec2(P.x*90.,(P.z+off)*9.))*0.4;
    float seam=smoothstep(0.0,0.03,pf)*smoothstep(1.0,0.97,pf);
    float endSeam=smoothstep(0.0,0.01,fract((P.z+off)/1.3));
    vec3 alb=mix(vec3(0.09,0.055,0.03),vec3(0.21,0.13,0.07),grain)*(0.7+0.3*hash11(pid*7.1));
    alb*=mix(0.35,1.,seam*endSeam);
    vec3 dl=lightAt(P,n,I);
    col=alb*(dl+amb);
    // glossy reflection of the doorway
    vec3 rr=reflect(rd,n);
    float rough=0.6+0.4*fbm(P.xz*6.);
    float rv=vis(P,P+rr*8.);
    float fres=0.03+0.25*pow(1.-max(dot(-rd,n),0.),5.);
    col+=LC*3.2*rv*fres*rough*seam;
  } else if(id==2){
    col=vec3(0.02,0.018,0.016)*(amb*2.+lightAt(vec3(P.x*0.5,0.,-0.8),vec3(0,1,0),I)*0.03);
  } else if(id==3){ // wall + door frame
    vec3 alb=vec3(0.07,0.055,0.045)*(0.6+0.6*fbm(P.xy*vec2(3.,8.)));
    float frame=step(abs(P.x),DW+0.11)*step(P.y,DH+0.11);
    if(frame>0.5){
      float g=fbm(vec2(P.x*30.,P.y*2.)+7.);
      alb=mix(vec3(0.06,0.035,0.02),vec3(0.14,0.085,0.045),g);
      float edge=max(smoothstep(DW+0.02,DW,abs(P.x))*step(P.y,DH),smoothstep(DH+0.02,DH,P.y));
      alb+=LC*edge*0.25;
    }
    vec3 bounce=lightAt(vec3(P.x*0.8,0.,-0.45),vec3(0,1,0),I)*0.18*exp(-P.y*1.1);
    col=alb*(bounce+amb*1.5);
  } else if(id==4){ // door panel (camera side, in shadow)
    float pid=floor(sP/0.17);
    float g=fbm(vec2(sP*35.+pid*3.,P.y*2.5))*0.6+0.4*fbm(vec2(sP*80.,P.y*8.));
    float seam=smoothstep(0.,0.02,fract(sP/0.17))*smoothstep(1.,0.98,fract(sP/0.17));
    vec3 alb=mix(vec3(0.05,0.03,0.018),vec3(0.16,0.10,0.055),g)*mix(0.4,1.,seam);
    // horizontal battens
    float bat=smoothstep(0.02,0.0,abs(P.y-0.35)-0.06)+smoothstep(0.02,0.0,abs(P.y-1.75)-0.06);
    alb*=1.+bat*0.25;
    vec3 bounce=lightAt(vec3(P.x,0.,-0.5),vec3(0,1,0),I)*0.10;
    float rim=smoothstep(2.*DW-0.08,2.*DW-0.03,sP);
    col=alb*(bounce+amb*2.5)+LC*rim*1.6*alb*6.;
    col+=LC*0.35*alb*smoothstep(0.3,1.2,ANG);
  } else if(id==5){ col=beyond(rd,P);
  } else if(id==6){ col=LC*2.6*(0.8+0.3*fbm(P.xz*4.));
  } else if(id==7||id==8){
    float k=smoothstep(0.,WT,P.z);
    vec3 alb=vec3(0.16,0.10,0.06)*(0.6+0.5*fbm(P.yz*vec2(4.,30.)+P.x));
    col=alb*LC*mix(0.6,7.0,k)*(0.5+0.5*smoothstep(0.,0.6,ANG+0.15));
  }
  // volumetric light shafts
  float tv=min(tH,11.);
  const int NS=44;
  float dt=tv/float(NS); float j=pixJit();
  vec3 vol=vec3(0);
  for(int i=0;i<NS;i++){
    float ts=(float(i)+j)*dt; vec3 S=ro+rd*ts;
    float dens=0.15+1.1*fbm3(S*vec3(1.6,1.2,1.6)+vec3(0.,uT*0.05,uT*0.03));
    if(S.z>WT){ vol+=LC*3.0*dens*dt*0.05*smoothstep(3.5,0.5,S.z); }
    else{
      vec3 l=L0-S; float d2=dot(l,l);
      float v=vis(S,L0);
      vol+=LC*I*v*hg(dot(rd,l*inversesqrt(d2)),0.55)*dens*dt/d2*0.30;
    }
  }
  col+=vol;
  fragColor=vec4(col,cocOf(min(tH,30.)));
}
