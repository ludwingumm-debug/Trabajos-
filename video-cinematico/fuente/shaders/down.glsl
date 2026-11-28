#version 300 es
precision highp float;
uniform sampler2D uA; uniform sampler2D uB; uniform float uMix; uniform vec2 uRes;
out vec4 fragColor;
void main(){
  vec2 uv=gl_FragCoord.xy/uRes; vec2 px=1./uRes*0.5;
  vec3 a=vec3(0),b=vec3(0);
  for(int j=0;j<2;j++)for(int i=0;i<2;i++){vec2 o=(vec2(i,j)-0.5)*px;a+=texture(uA,uv+o).rgb;b+=texture(uB,uv+o).rgb;}
  fragColor=vec4(min(mix(a,b,uMix)*0.25,vec3(40.)),1.);
}
