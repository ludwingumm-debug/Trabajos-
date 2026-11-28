#version 300 es
precision highp float;
uniform sampler2D uA; uniform sampler2D uB; uniform float uMix;
uniform sampler2D uB1; uniform sampler2D uB2;
uniform vec2 uRes; uniform float uTime; uniform float uFrame;
uniform float uFade; uniform float uDust; uniform float uExpo; uniform vec2 uWeave;
out vec4 fragColor;
float hash12(vec2 p){vec3 p3=fract(vec3(p.xyx)*.1031);p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float hash13(vec3 p3){p3=fract(p3*.1031);p3+=dot(p3,p3.zyx+31.32);return fract((p3.x+p3.y)*p3.z);}
float vnoise(vec2 p, float s){vec2 i=floor(p),f=fract(p);vec2 u=f*f*(3.-2.*f);
 return mix(mix(hash13(vec3(i,s)),hash13(vec3(i+vec2(1,0),s)),u.x),mix(hash13(vec3(i+vec2(0,1),s)),hash13(vec3(i+vec2(1,1),s)),u.x),u.y);}
vec3 aces(vec3 x){ return clamp((x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14),0.,1.); }

// floating golden dust: 3 depth layers, drawn in HDR so it glows only where there is light
vec3 dust(vec2 uv, float lightL){
  vec2 p=(uv-0.5)*vec2(uRes.x/uRes.y,1.);
  vec3 acc=vec3(0);
  for(int L=0;L<3;L++){
    float fl=float(L);
    float cs = mix(0.035, 0.13, fl/2.);            // cell size: far small -> near big
    float rad= mix(0.0018, 0.012, fl/2.);           // particle radius
    float soft=mix(0.0012, 0.010, fl/2.);           // defocus softness
    vec2 drift=vec2(0.006*(fl+1.)*uTime, 0.010*(fl*0.6+1.)*uTime);
    vec2 q=(p+drift)/cs + fl*17.3;
    vec2 ci=floor(q);
    for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){
      vec2 c=ci+vec2(i,j);
      float h=hash13(vec3(c,fl));
      if(h>0.42) continue;
      float h2=hash13(vec3(c,fl+9.1)), h3=hash13(vec3(c,fl+3.7));
      vec2 pos=c+vec2(h2,h3)+0.33*vec2(sin(uTime*0.23+h*40.),cos(uTime*0.19+h2*30.));
      float d=length(q-pos)*cs;
      float r=rad*(0.6+0.8*h3);
      float m=1.-smoothstep(r-soft*0.5, r+soft*0.5, d);
      float tw=0.35+0.65*pow(0.5+0.5*sin(uTime*(0.4+h2)+h*50.),2.);
      float b=mix(1.6,0.45,fl/2.);   // near particles are big but dimmer per pixel
      acc+= m*tw*b;
    }
  }
  return acc*vec3(1.0,0.78,0.45);
}

void main(){
  vec2 uv=(gl_FragCoord.xy+uWeave)/uRes;
  vec3 a=texture(uA,uv).rgb, b=texture(uB,uv).rgb;
  vec3 c=mix(a,b,uMix);
  vec3 b1=texture(uB1,uv).rgb, b2=texture(uB2,uv).rgb;
  // diffusion glow (pro-mist feel) + red halation around highlights
  c += b1*0.07 + b2*0.11;
  c += max(b1-0.7,0.)*vec3(1.0,0.32,0.10)*0.22;
  // dust lit by surrounding light
  float lightL=dot(b2,vec3(0.3,0.5,0.2));
  c += dust(uv, lightL)*uDust*(0.015+0.55*min(lightL,2.5));
  c*=uExpo;
  // filmic tonemap
  vec3 t=aces(c*0.85);
  // warm golden grade: split tone
  float l=dot(t,vec3(0.2126,0.7152,0.0722));
  vec3 sh=vec3(0.075,0.045,0.025);     // lifted warm-brown shadows
  vec3 hi=vec3(1.04,0.93,0.74);        // golden highlights
  t = mix(t, t*hi, smoothstep(0.25,1.0,l));
  t = t + sh*(1.-smoothstep(0.0,0.45,l))*0.6;
  t = mix(vec3(l), t, 0.92);           // slight desaturation, film-like
  t = pow(t, vec3(0.98,1.0,1.06));     // push warm
  // vignette
  vec2 vp=(uv-0.5)*vec2(1.0,0.85);
  float vig=1.-smoothstep(0.25,0.78,length(vp*vec2(1.25,1.0)));
  t*=mix(0.58,1.0,vig);
  // fade
  t*=uFade;
  // film grain: two octaves of value noise, strongest in midtones
  float fs=uFrame*7.31;
  float g=vnoise(gl_FragCoord.xy*0.72, fs)*0.6+vnoise(gl_FragCoord.xy*1.35+11.,fs+3.)*0.4-0.5;
  float gl=dot(t,vec3(0.33));
  float amt=0.055*(0.35+gl*1.3)*(1.-gl*0.75);
  t += g*amt*vec3(1.0,0.97,0.92);
  // subtle per-frame exposure flicker is handled in uExpo
  fragColor=vec4(clamp(t,0.,1.),1.);
}
