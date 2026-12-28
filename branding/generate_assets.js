// Regenerates every CodeLock brand asset from one vector source.
// Usage: node branding/generate_assets.js "<path to Edge or Chrome>" "<temp dir>"
const fs = require('fs'), path = require('path');
const { execFileSync } = require('child_process');
const [, , browser, tmp] = process.argv;
const root = path.resolve(__dirname, '..');
const INK = '#0B1626', INK2 = '#12243A', GREEN = '#00D285', DEEP = '#00A86B', WHITE = '#FFFFFF';

// 108-unit grid, the same as an Android adaptive icon. The mark stays inside
// the 66-unit safe circle.
const S = 'M54 25.5 L76 33.6 V53 C76 66.8 66.8 76.6 54 82 C41.2 76.6 32 66.8 32 53 V33.6 Z';
const shield = (l, r) =>
  `<path d="${S}" fill="${l}" stroke="${l}" stroke-width="4" stroke-linejoin="round"/>` +
  (r ? `<path d="M54 23.4 L76.7 31.7 Q78 32.2 78 33.6 V53 C78 67.8 68 78.3 54.8 83.9 Q54.4 84.1 54 84.1 Z" fill="${r}"/>` : '');
const lock = (c) =>
  `<path d="M45.6 50 V44.6 A8.4 8.4 0 0 1 62.4 44.6 V50" fill="none" stroke="${c}" stroke-width="5"/>` +
  `<rect x="39" y="48.4" width="30" height="22" rx="6" fill="${c}"/>`;
const dots = (c) => [46.4, 54, 61.6].map((x) => `<circle cx="${x}" cy="59.4" r="2.5" fill="${c}"/>`).join('');
const mark = shield(GREEN, DEEP) + lock(WHITE) + dots(INK);
// One colour: the padlock is cut out of the shield and the dots stay solid.
const mono = (c) =>
  `<defs><mask id="m"><rect width="108" height="108" fill="#000"/>${shield('#fff')}${lock('#000')}${dots('#fff')}</mask></defs>` +
  `<rect width="108" height="108" fill="${c}" mask="url(#m)"/>`;
const bg = `<defs><linearGradient id="b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${INK2}"/><stop offset="1" stop-color="${INK}"/></linearGradient></defs><rect width="108" height="108" fill="url(#b)"/>`;
const svg = (body, vb = '0 0 108 108') => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${vb}" width="1024" height="1024">${body}</svg>`;
const TIGHT = '22 22 64 64', TILE = '16 16 76 76';
const tile = svg(`<defs><clipPath id="t"><rect x="16" y="16" width="76" height="76" rx="17"/></clipPath></defs><g clip-path="url(#t)">${bg}</g>${mark}`, TILE);
const V = {
  mark: svg(mark, TIGHT), mono: svg(mono(WHITE), TIGHT), monoInk: svg(mono(INK), TIGHT), tile,
  full: svg(bg + mark, TILE), foreground: svg(mark), background: svg(bg), monochrome: svg(mono(WHITE)),
};
const w = (f, d) => { const p = path.join(root, f); fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, d); };
w('branding/logo/codelock_mark.svg', V.mark);
w('branding/logo/codelock_mark_mono_white.svg', V.mono);
w('branding/logo/codelock_mark_mono_ink.svg', V.monoInk);
w('branding/logo/codelock_app_icon.svg', V.tile);
w('branding/logo/adaptive_foreground.svg', V.foreground);
w('branding/logo/adaptive_background.svg', V.background);

const jobs = [
  ['branding/logo/play_store_icon_512.png', 'full', 512],
  ['branding/logo/codelock_mark_1024.png', 'mark', 1024],
  ['assets/AppIcon/logo2.png', 'full', 512],
  ['assets/AppIcon/logo_cropped.png', 'full', 512],
  ['assets/AppIcon/app_logo.png', 'tile', 512],
  ['assets/AppIcon/logo_transparent.png', 'mark', 512],
  ['assets/AppIcon/logo_foreground.png', 'foreground', 1024],
];
const R = 'android/app/src/main/res/';
for (const [d, k] of [['mdpi', 1], ['hdpi', 1.5], ['xhdpi', 2], ['xxhdpi', 3], ['xxxhdpi', 4]]) {
  jobs.push([`${R}mipmap-${d}/ic_launcher.png`, 'tile', 48 * k]);
  jobs.push([`${R}drawable-${d}/ic_launcher_foreground.png`, 'foreground', 108 * k]);
  jobs.push([`${R}drawable-${d}/ic_launcher_background.png`, 'background', 108 * k]);
  jobs.push([`${R}drawable-${d}/ic_launcher_monochrome.png`, 'monochrome', 108 * k]);
  jobs.push([`${R}drawable-${d}/ic_stat_codelock.png`, 'mono', 24 * k]);
  jobs.push([`${R}drawable-${d}/splash_logo.png`, 'mark', 96 * k]);
}
const page = path.join(tmp, 'render.html');
fs.writeFileSync(page, `<body><pre id="o"></pre><script>
const V=${JSON.stringify(V)},J=${JSON.stringify(jobs)};
(async()=>{let out='';for(const [f,v,s] of J){const i=new Image();i.src='data:image/svg+xml;base64,'+btoa(V[v]);await i.decode();
const c=document.createElement('canvas');c.width=c.height=s;const x=c.getContext('2d');x.imageSmoothingQuality='high';x.drawImage(i,0,0,s,s);out+='@@'+f+'|'+c.toDataURL('image/png').split(',')[1]+'\\n';}
document.getElementById('o').textContent=out+'@@END';})();</script>`);
const dom = execFileSync(browser, ['--headless', '--disable-gpu', `--user-data-dir=${path.join(tmp, 'edgeprof')}`, '--virtual-time-budget=20000', '--dump-dom', 'file:///' + page.replace(/\\/g, '/')], { maxBuffer: 1 << 28 }).toString();
const body = dom.slice(dom.indexOf('<pre id="o">'), dom.indexOf('</pre>'));
if (!body.includes('@@END')) throw new Error('render did not finish');
let n = 0;
for (const m of body.matchAll(/@@([^|@]+)\|([A-Za-z0-9+/=]+)/g)) { w(m[1], Buffer.from(m[2], 'base64')); n++; }
console.log(`${n} of ${jobs.length} images written`);
