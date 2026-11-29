// Renders each verse as a transparent 1080x1920 PNG.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const D = __dirname;
const font = (w, s) => fs.readFileSync(path.join(D, 'node_modules/@fontsource/cormorant-garamond/files', `cormorant-garamond-latin-${w}-${s}.woff2`)).toString('base64');
const versos = JSON.parse(fs.readFileSync(path.join(D, 'versos.json'), 'utf8'));
(async () => {
  const b = await chromium.launch();
  const pg = await b.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
  for (const v of versos) {
    const html = `<!doctype html><html><head><meta charset="utf-8"><style>
@font-face{font-family:CG;font-style:italic;font-weight:500;src:url(data:font/woff2;base64,${font(500,'italic')}) format('woff2');}
@font-face{font-family:CG;font-style:normal;font-weight:600;src:url(data:font/woff2;base64,${font(600,'normal')}) format('woff2');}
html,body{margin:0;background:transparent;width:1080px;height:1920px;}
.wrap{position:absolute;left:110px;right:110px;text-align:center;}
.wrap::before{content:'';position:absolute;left:-90px;right:-90px;top:-70px;bottom:-70px;z-index:-1;background:radial-gradient(ellipse at center,rgba(8,5,2,.46) 0%,rgba(8,5,2,.30) 38%,rgba(8,5,2,0) 70%);}
.v{margin:0;font-family:CG,serif;font-style:italic;font-weight:500;font-size:72px;line-height:1.16;color:#F5E7C6;text-wrap:balance;
   text-shadow:0 0 26px rgba(255,196,112,.34),0 2px 16px rgba(0,0,0,.62),0 0 2px rgba(0,0,0,.35);}
.rule{width:70px;height:1.5px;margin:30px auto 20px;background:linear-gradient(90deg,transparent,#D9B572,transparent);}
.c{margin:0;font-family:CG,serif;font-weight:600;font-size:34px;letter-spacing:.28em;text-transform:uppercase;color:#E6C483;
   text-shadow:0 1px 10px rgba(0,0,0,.6);}
</style></head><body><div class="wrap" style="top:${v.top}px;left:${v.left}px;right:${v.right}px"><p class="v" style="font-size:${v.fs}px">${v.v}</p><div class="rule"></div><p class="c">${v.c}</p></div></body></html>`;
    await pg.setContent(html);
    await pg.evaluate(() => document.fonts.ready);
    await pg.screenshot({ path: path.join(D, `verso${v.id}.png`), omitBackground: true });
    console.log('verso', v.id);
  }
  await b.close();
})();
