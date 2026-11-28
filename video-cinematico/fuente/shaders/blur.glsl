#version 300 es
precision highp float;
uniform sampler2D uTex; uniform vec2 uRes; uniform vec2 uDir;
out vec4 fragColor;
void main(){
  vec2 uv=gl_FragCoord.xy/uRes;
  vec3 c=texture(uTex,uv).rgb*0.2270270270;
  vec2 o1=uDir*1.3846153846/uRes, o2=uDir*3.2307692308/uRes;
  c+=(texture(uTex,uv+o1).rgb+texture(uTex,uv-o1).rgb)*0.3162162162;
  c+=(texture(uTex,uv+o2).rgb+texture(uTex,uv-o2).rgb)*0.0702702703;
  fragColor=vec4(c,1.);
}
