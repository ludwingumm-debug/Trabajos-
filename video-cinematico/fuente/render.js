// usage: node render.js stills <scale> <T1,T2,...> [forceScene]   |  node render.js video <f0> <f1> <out.mp4>
const { chromium } = require('playwright');
const fs=require('fs'); const path=require('path'); const {spawn}=require('child_process');
const D=__dirname, R=f=>fs.readFileSync(path.join(D,f),'utf8');
const FPS=24;
(async()=>{
  const mode=process.argv[2];
  const scale=mode==='stills'?parseFloat(process.argv[3]):1;
  const W=Math.round(1080*scale/4)*4,H=Math.round(1920*scale/4)*4;
  const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist','--disable-gpu-watchdog','--disable-features=GpuWatchdog']});
  const pg=await b.newPage(); pg.on('console',m=>console.log('[page]',m.text())); pg.on('pageerror',e=>console.log('[err]',e.message));
  await pg.addScriptTag({content:R('page.js')});
  const cfg={W,H,common:R('shaders/common.glsl'),dof:R('shaders/dof.glsl'),rays:R('shaders/rays.glsl'),down:R('shaders/down.glsl'),blur:R('shaders/blur.glsl'),post:R('shaders/post.glsl'),
    scenes:['scene1','scene2','scene3','scene4','scene5'].map(n=>fs.existsSync(path.join(D,'shaders',n+'.glsl'))?(n==='scene2'||n==='scene5'?R('shaders/book.glsl')+'\n'+R('shaders/hand.glsl')+'\n':'')+R('shaders/'+n+'.glsl'):'void main(){fragColor=vec4(0.,0.,0.,0.);}'),
    timeline:[{s:0,e:5},{s:5,e:15},{s:15,e:30},{s:30,e:40},{s:40,e:45}],xf:2.0,fadeOut:[42.4,44.85],camera:R('camera.js').replace(/^function cam/,'function'),tiles:8};
  const t0=Date.now();
  console.log(await pg.evaluate(c=>window.setup(c),cfg),'setup',Date.now()-t0,'ms');
  if(mode==='stills'){
    const Ts=process.argv[4].split(',').map(Number); const fsn=process.argv[5]!==undefined?parseInt(process.argv[5]):null;
    fs.mkdirSync(path.join(D,'stills'),{recursive:true});
    for(const T of Ts){const s=Date.now();await pg.evaluate(([T,f,fsn])=>window.renderFrame(T,f,fsn),[T,Math.round(T*FPS),fsn]);
      const png=await pg.evaluate(()=>window.readPNG());const fn=path.join(D,'stills',`s_${T.toFixed(2)}.png`);fs.writeFileSync(fn,Buffer.from(png,'base64'));
      console.log('still',T,Date.now()-s,'ms',fn);}
  } else {
    const f0=parseInt(process.argv[3]),f1=parseInt(process.argv[4]),out=process.argv[5];
    const ff=spawn('ffmpeg',['-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgba','-s',`${W}x${H}`,'-r',String(FPS),'-i','-','-vf','vflip','-c:v','libx264','-preset','slow','-crf','15','-tune','grain','-pix_fmt','yuv420p','-r',String(FPS),out],{stdio:['pipe','inherit','inherit']});
    for(let f=f0;f<f1;f++){const s=Date.now();await pg.evaluate(([T,f])=>window.renderFrame(T,f),[f/FPS,f]);
      const b64=await pg.evaluate(()=>window.readFrame());const buf=Buffer.from(b64,'base64');
      if(!ff.stdin.write(buf)) await new Promise(r=>ff.stdin.once('drain',r));
      fs.mkdirSync(path.join(D,'out'),{recursive:true});fs.appendFileSync(path.join(D,'out','progress.log'),`${f} ${Date.now()-s} ${Date.now()}\n`);}
    ff.stdin.end(); await new Promise(r=>ff.on('close',r));
  }
  await b.close();
})().catch(e=>{console.error('FAIL',e);process.exit(1);});
