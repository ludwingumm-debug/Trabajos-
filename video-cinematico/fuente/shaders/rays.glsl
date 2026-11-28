#version 300 es
precision highp float;
uniform sampler2D uTex; uniform vec2 uRes; uniform vec2 uLight; uniform float uStr; uniform float uFrame;
out vec4 fragColor;
float hash13(vec3 p3){p3=fract(p3*.1031);p3+=dot(p3,p3.zyx+31.32);return fract((p3.x+p3.y)*p3.z);}
void main(){
  vec2 uv=gl_FragCoord.xy/uRes;
  vec4 base=texture(uTex,uv);
  vec2 d=(uLight-uv);
  const int N=64;
  float j=hash13(vec3(gl_FragCoord.xy,uFrame));
  vec3 acc=vec3(0); float decay=1.;
  for(int i=0;i<N;i++){
    float f=(float(i)+j)/float(N);
    vec3 s=texture(uTex,uv+d*f*0.92).rgb;
    float l=dot(s,vec3(0.3,0.5,0.2));
    acc+=s*smoothstep(4.0,20.0,l)*decay;
    decay*=0.985;
  }
  acc/=float(N);
  fragColor=vec4(base.rgb+acc*uStr,base.a);
}
