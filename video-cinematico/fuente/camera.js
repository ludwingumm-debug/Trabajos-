function cam(si, t, W, H){
  const ss=(a,b,x)=>{x=Math.min(Math.max((x-a)/(b-a),0),1);return x*x*(3-2*x);};
  const lerp=(a,b,k)=>a.map((v,i)=>v+(b[i]-v)*k);
  const len=(v)=>Math.hypot(v[0],v[1],v[2]);
  const sub=(a,b)=>a.map((v,i)=>v-b[i]);
  const norm=(v)=>{const l=len(v);return v.map(x=>x/l);};
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
  function project(ro,ta,f,dir){const w=norm(sub(ta,ro));const u=norm(cross([0,1,0],w));const v=cross(w,u);
    const z=dot(dir,w);return [0.5+(dot(dir,u)/z*f)*H/W,0.5+dot(dir,v)/z*f];}
  if(si===0){
    const k=ss(-1.2,7.2,t);
    const ro=[0.06*Math.sin(t*0.31)-0.05,1.22+0.008*Math.sin(t*0.53),-5.3+1.75*k];
    const ta=[0.01*Math.sin(t*0.23),0.80,0];
    return {ro,ta,f:1.25,focus:Math.abs(ro[2])+0.05,ap:0.55,maxR:26,expo:1.0,dust:1.0};
  }
  if(si===1){
    const k=ss(-1.2,11.5,t);
    const ro=lerp([0.175,0.285,-0.265],[0.105,0.262,-0.205],k);
    const ta=lerp([0.105,0.014,-0.005],[0.080,0.014,0.008],k);
    return {ro,ta,f:1.30,focus:len(sub(ta,ro)),ap:1.1,maxR:26,expo:1.0,dust:0.6};
  }
  if(si===2){
    const v=0.62;
    const zp=7.6+v*t;
    const zc=v*t*0.985;
    const ro=[0.32+0.03*Math.sin(t*0.27),0.95+0.012*Math.sin(t*0.9)+0.006*Math.sin(t*1.7),zc];
    const ta=[0.0+0.02*Math.sin(t*0.2),1.70,zp];
    const sun=norm([0.055,0.078,1.0]);
    const sp=project(ro,ta,1.7,sun);
    return {ro,ta,f:1.7,focus:len(sub([0,1.2,zp],ro)),ap:0.9,maxR:28,expo:1.0,dust:0.9,sun,
      p0:[0,0,zp,t*2*Math.PI*0.40],p1:[sp[0],sp[1],0,0],rays:{pos:sp,str:0.9}};
  }
  if(si===3){
    const k=ss(-1.2,11.2,t);
    const ro=lerp([0.0,0.150,-0.34],[0.004,0.142,-0.175],k);
    const ta=[0.0,0.117,0.0];
    return {ro,ta,f:1.5,focus:len(sub([0,0.12,0],ro)),ap:0.75,maxR:28,expo:1.0,dust:0.5};
  }
  if(si===4){
    const k=ss(-1.2,6.5,t);
    const ro=lerp([0.085,0.265,0.345],[0.070,0.232,0.300],k);
    const ta=[0.0,0.045,-0.012];
    return {ro,ta,f:1.45,focus:len(sub([0.0,0.06,0.03],ro)),ap:0.85,maxR:24,expo:1.0,dust:0.8};
  }
}
