#version 300 es
precision highp float;
uniform sampler2D uTex; uniform vec2 uRes; uniform float uMaxR;
out vec4 fragColor;
void main(){
  vec2 uv=gl_FragCoord.xy/uRes;
  vec4 c0=textureLod(uTex,uv,0.);
  float r0=abs(c0.a)*uMaxR;
  vec3 acc=c0.rgb; float ws=1.;
  const int N=80;
  const float GA=2.39996323;
  for(int i=0;i<N;i++){
    float fi=float(i)+0.5;
    float rr=sqrt(fi/float(N))*uMaxR;
    float an=fi*GA;
    vec2 off=vec2(cos(an),sin(an))*rr;
    vec4 s=textureLod(uTex,uv+off/uRes,0.);
    float sr=abs(s.a)*uMaxR;
    if(s.a>c0.a) sr=min(sr,r0);          // background may not bleed onto sharper foreground
    float w=smoothstep(rr-1.5,rr+0.5,sr);
    acc+=s.rgb*w; ws+=w;
  }
  fragColor=vec4(acc/ws,c0.a);
}
