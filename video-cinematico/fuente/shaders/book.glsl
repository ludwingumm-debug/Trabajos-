// Shared open-Bible model (scenes 2 and 5). Spine along z at x=0, table y=0.
const float BW=0.150;   // page width
const float BHz=0.112;  // half page length
float pageH(float ax){ float u=clamp(ax/BW,0.,1.); return 0.0065+0.021*pow(u,0.33)*(1.-0.45*u*u*u); }
float sdPages(vec3 p){
  float ax=abs(p.x);
  vec2 q=vec2(ax-0.5*(BW+0.003),p.z);
  vec2 dd=abs(q)-vec2(0.5*(BW-0.003),BHz);
  float dxz=length(max(dd,0.))+min(max(dd.x,dd.y),0.);
  float dy=p.y-pageH(ax);
  return max(max(dxz,dy*0.8),0.0055-p.y);
}
float sdCover(vec3 p){
  vec3 q=vec3(abs(p.x)-0.5*(BW+0.014),p.y-0.0032,p.z);
  return sdRoundBox(q,vec3(0.5*(BW+0.014),0.0032,BHz+0.008),0.0025);
}
// illegible column texture: soft grey blocks only, no glyphs
float textMask(float ax,float z){
  if(ax<0.019||ax>BW-0.017||abs(z)>BHz-0.015) return 0.;
  float colW=(BW-0.036)*0.5;
  float cx=ax-0.019; float col=floor(cx/colW); float ic=cx-col*colW;
  if(ic>colW-0.005) return 0.;
  float lh=0.0036; float zz=(z+BHz)/lh; float line=floor(zz); float ly=fract(zz);
  float lm=smoothstep(0.22,0.38,ly)*smoothstep(0.78,0.62,ly);
  float wx=ic/0.0062+hash11(line+col*91.)*5.; float wf=fract(wx);
  float wl=0.62+0.3*hash12(vec2(floor(wx),line+col*37.));
  float word=smoothstep(wl+0.04,wl-0.04,wf)*smoothstep(0.0,0.06,wf);
  float paraEnd=step(0.93,hash11(line*3.7+col))*step(0.55,ic/colW);
  float para=step(hash12(vec2(line,col))*0.0,1.)*(1.-paraEnd);
  // section breaks
  float brk=step(0.965,hash11(floor(zz/1.)*1.13+col*5.));
  return lm*word*para*(1.-brk)*0.26;
}
vec3 paperAlb(vec3 p,float ax){
  float age=fbm(p.xz*60.)*0.5+0.5*fbm(p.xz*7.);
  vec3 c=mix(vec3(0.80,0.72,0.56),vec3(0.90,0.84,0.70),age);
  c*=1.-0.18*smoothstep(BW-0.03,BW,ax);           // darker toward outer edge
  c*=1.-0.10*smoothstep(0.012,0.0,ax);            // gutter shadow tone
  return c;
}
vec3 leatherAlb(vec3 p){
  float g=fbm(p.xz*180.)*0.6+fbm(p.xz*25.)*0.4;
  return mix(vec3(0.05,0.022,0.012),vec3(0.13,0.06,0.03),g);
}
vec3 tableAlb(vec3 p){
  float g=fbm(vec2(p.x*6.,p.z*70.))*0.6+0.4*fbm(vec2(p.x*20.,p.z*200.));
  return mix(vec3(0.05,0.028,0.014),vec3(0.14,0.08,0.04),g);
}
