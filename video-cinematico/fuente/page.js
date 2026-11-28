// Runs inside Chromium. Exposes window.setup(cfg) and window.renderFrame(T, frame, mode)
window.setup = function(cfg){
  const W=cfg.W, H=cfg.H, S=W/1080;
  const canvas=document.createElement('canvas'); canvas.width=W; canvas.height=H; document.body.appendChild(canvas);
  const gl=canvas.getContext('webgl2',{preserveDrawingBuffer:true,antialias:false,alpha:false});
  if(!gl.getExtension('EXT_color_buffer_float')) throw 'no float fb';
  gl.getExtension('OES_texture_float_linear');
  const vs=`#version 300 es
in vec2 aP; void main(){gl_Position=vec4(aP,0.,1.);}`;
  const buf=gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER,buf);
  gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);
  function sh(type,src){const s=gl.createShader(type);gl.shaderSource(s,src);gl.compileShader(s);
    if(!gl.getShaderParameter(s,gl.COMPILE_STATUS)){const log=gl.getShaderInfoLog(s);throw 'compile error: '+log;}return s;}
  function prog(fs){const p=gl.createProgram();gl.attachShader(p,sh(gl.VERTEX_SHADER,vs));gl.attachShader(p,sh(gl.FRAGMENT_SHADER,fs));
    gl.bindAttribLocation(p,0,'aP');gl.linkProgram(p);if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw 'link '+gl.getProgramInfoLog(p);
    p.loc={};return p;}
  function tex(w,h){const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA16F,w,h,0,gl.RGBA,gl.HALF_FLOAT,null);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
    const f=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,t,0);
    return {t,f,w,h};}
  const P={};
  P.scenes=cfg.scenes.map(src=>prog(cfg.common+'\n'+src));
  P.dof=prog(cfg.dof);P.rays=prog(cfg.rays);P.down=prog(cfg.down);P.blur=prog(cfg.blur);P.post=prog(cfg.post);
  const A=[tex(W,H),tex(W,H)], B=[tex(W,H),tex(W,H)];
  const q1=[tex(W/4|0,H/4|0),tex(W/4|0,H/4|0)], q2=[tex(W/16|0,H/16|0),tex(W/16|0,H/16|0)];
  function use(p){gl.useProgram(p);gl.enableVertexAttribArray(0);gl.bindBuffer(gl.ARRAY_BUFFER,buf);gl.vertexAttribPointer(0,2,gl.FLOAT,false,0,0);}
  function U(p,n,v){let l=p.loc[n];if(l===undefined){l=p.loc[n]=gl.getUniformLocation(p,n);}if(l===null)return;
    if(typeof v==='number')gl.uniform1f(l,v);else if(v.length==2)gl.uniform2fv(l,v);else if(v.length==3)gl.uniform3fv(l,v);else gl.uniform4fv(l,v);}
  function T(p,n,unit,t){let l=p.loc[n];if(l===undefined){l=p.loc[n]=gl.getUniformLocation(p,n);}gl.activeTexture(gl.TEXTURE0+unit);gl.bindTexture(gl.TEXTURE_2D,t.t);gl.uniform1i(l,unit);}
  function draw(target,tiles){
    gl.bindFramebuffer(gl.FRAMEBUFFER,target?target.f:null);
    const w=target?target.w:W,h=target?target.h:H;gl.viewport(0,0,w,h);
    tiles=tiles||1;
    if(tiles==1){gl.drawArrays(gl.TRIANGLES,0,3);return;}
    gl.enable(gl.SCISSOR_TEST);
    for(let i=0;i<tiles;i++){const y0=Math.floor(h*i/tiles),y1=Math.floor(h*(i+1)/tiles);gl.scissor(0,y0,w,y1-y0);gl.drawArrays(gl.TRIANGLES,0,3);gl.finish();}
    gl.disable(gl.SCISSOR_TEST);
  }
  const SC=cfg.timeline, XF=cfg.xf;
  const ss=(a,b,x)=>{x=Math.min(Math.max((x-a)/(b-a),0),1);return x*x*(3-2*x);};
  function active(T){
    for(let i=0;i<SC.length-1;i++){const b=SC[i].e;if(Math.abs(T-b)<XF/2){return [[i,1-ss(b-XF/2,b+XF/2,T)],[i+1,ss(b-XF/2,b+XF/2,T)]];}}
    for(let i=0;i<SC.length;i++){if(T<SC[i].e||i==SC.length-1)return [[i,1]];}
  }
  const camFn=eval('('+cfg.camera+')');
  window.renderFrame=function(Tg,frame,forceScene){
    let act=active(Tg);
    if(forceScene!==undefined&&forceScene!==null) act=[[forceScene,1]];
    const outs=[];
    let expo=0,dustA=0;
    act.forEach(([si,w],slot)=>{
      const lt=Tg-SC[si].s;
      const c=camFn(si,lt,W,H);
      const p=P.scenes[si];use(p);
      U(p,'uRes',[W,H]);U(p,'uT',lt);U(p,'uFrame',frame);U(p,'uRo',c.ro);U(p,'uTa',c.ta);U(p,'uF',c.f);U(p,'uRoll',c.roll||0);
      U(p,'uFocus',c.focus);U(p,'uAperture',c.ap);U(p,'uSun',c.sun||[0,0,1]);U(p,'uP0',c.p0||[0,0,0,0]);U(p,'uP1',c.p1||[0,0,0,0]);
      draw(A[slot],cfg.tiles);
      use(P.dof);T(P.dof,'uTex',0,A[slot]);U(P.dof,'uRes',[W,H]);U(P.dof,'uMaxR',c.maxR*S);draw(B[slot],4);
      let out=B[slot];
      if(c.rays){use(P.rays);T(P.rays,'uTex',0,B[slot]);U(P.rays,'uRes',[W,H]);U(P.rays,'uLight',c.rays.pos);U(P.rays,'uStr',c.rays.str);U(P.rays,'uFrame',frame);draw(A[slot],4);out=A[slot];}
      outs.push(out); expo+=c.expo*w; dustA+=c.dust*w;
    });
    const mixw=act.length>1?act[1][1]:0; if(outs.length<2)outs.push(outs[0]);
    // bloom chain
    use(P.down);T(P.down,'uA',0,outs[0]);T(P.down,'uB',1,outs[1]);U(P.down,'uMix',mixw);U(P.down,'uRes',[q1[0].w,q1[0].h]);draw(q1[0]);
    for(let k=0;k<2;k++){use(P.blur);T(P.blur,'uTex',0,q1[0]);U(P.blur,'uRes',[q1[0].w,q1[0].h]);U(P.blur,'uDir',[1,0]);draw(q1[1]);
      T(P.blur,'uTex',0,q1[1]);U(P.blur,'uDir',[0,1]);draw(q1[0]);}
    use(P.down);T(P.down,'uA',0,q1[0]);T(P.down,'uB',1,q1[0]);U(P.down,'uMix',0);U(P.down,'uRes',[q2[0].w,q2[0].h]);draw(q2[0]);
    for(let k=0;k<3;k++){use(P.blur);T(P.blur,'uTex',0,q2[0]);U(P.blur,'uRes',[q2[0].w,q2[0].h]);U(P.blur,'uDir',[1.5,0]);draw(q2[1]);
      T(P.blur,'uTex',0,q2[1]);U(P.blur,'uDir',[0,1.5]);draw(q2[0]);}
    const fade=ss(0,1.5,Tg)*(1-ss(cfg.fadeOut[0],cfg.fadeOut[1],Tg));
    const fl=1+0.012*Math.sin(frame*1.7)*Math.sin(frame*0.37);
    const weave=[0.35*S*Math.sin(frame*0.21)*Math.cos(frame*0.13),0.45*S*Math.sin(frame*0.17+1.3)];
    use(P.post);T(P.post,'uA',0,outs[0]);T(P.post,'uB',1,outs[1]);U(P.post,'uMix',mixw);T(P.post,'uB1',2,q1[0]);T(P.post,'uB2',3,q2[0]);
    U(P.post,'uRes',[W,H]);U(P.post,'uTime',Tg);U(P.post,'uFrame',frame);U(P.post,'uFade',fade);U(P.post,'uDust',dustA);U(P.post,'uExpo',expo*fl);U(P.post,'uWeave',weave);
    draw(null,2);
    gl.finish();
    return true;
  };
  window.readFrame=function(){
    const px=new Uint8Array(W*H*4);gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.readPixels(0,0,W,H,gl.RGBA,gl.UNSIGNED_BYTE,px);
    return new Promise(r=>{const fr=new FileReader();fr.onload=()=>r(fr.result.slice(fr.result.indexOf(',')+1));fr.readAsDataURL(new Blob([px]));});
  };
  window.readPNG=function(){return canvas.toDataURL('image/png').split(',')[1];};
  return 'ok';
};
