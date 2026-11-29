// 배포 사이트 만들기: site/index.html(내려받기 안내) + build/web(웹 버전) → build/site
// 사용: node site/build.mjs
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')), '..');
const web = path.join(root, 'build', 'web');
const out = path.join(root, 'build', 'site');

fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(path.join(out, 'play'), { recursive: true });
for (const f of fs.readdirSync(web)) if (!f.endsWith('.import')) fs.copyFileSync(path.join(web, f), path.join(out, 'play', f));
// 내려받기 페이지: 파일 확인값(SHA-256)을 넣고, 페이지 안 스크립트만 실행되도록 보안 정책(CSP)을 붙인다
const V = JSON.parse(fs.readFileSync(path.join(root, 'site', 'version.json'), 'utf8'));
const sumRows = Object.entries(V.sha256 || {}).map(([k, v]) => [decodeURIComponent(String(V[k] || '').split('/').pop()), v]).filter(([n]) => n);
const sums = sumRows.length ? `<details class="sums">
      <summary>파일 확인값 (SHA-256)</summary>
      <p>받은 파일이 원본과 같은지 확인할 수 있습니다. Windows에서는 PowerShell에 <code>Get-FileHash 파일이름</code>을 넣어 아래 값과 비교합니다.</p>
      <dl>
${sumRows.map(([n, v]) => `        <dt>${n}</dt><dd>${v}</dd>`).join('\n')}
      </dl>
    </details>` : '';
let ih = fs.readFileSync(path.join(root, 'site', 'index.html'), 'utf8').replace('<!--SHA256-->', sums);
const hashes = [...ih.matchAll(/<script>([\s\S]*?)<\/script>/g)].map((m) => "'sha256-" + crypto.createHash('sha256').update(m[1]).digest('base64') + "'");
const csp = (scripts) => `<meta http-equiv="Content-Security-Policy" content="default-src 'self'; script-src ${scripts}; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src https://fonts.gstatic.com; img-src 'self' data:; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'none'">`;
ih = ih.replace('<meta charset="UTF-8">', '<meta charset="UTF-8">\n' + csp(hashes.join(' ') || "'none'"));
fs.writeFileSync(path.join(out, 'index.html'), ih);
fs.cpSync(path.join(root, 'site', 'img'), path.join(out, 'img'), { recursive: true });
fs.copyFileSync(path.join(root, 'assets', 'tex', 'icon.png'), path.join(out, 'icon.png'));
fs.writeFileSync(path.join(out, '.nojekyll'), '');
fs.copyFileSync(path.join(root, 'site', 'version.json'), path.join(out, 'version.json'));

// 이용 안내 및 약관: 게임 · 설치 프로그램과 같은 글(data/terms.json)
const T = JSON.parse(fs.readFileSync(path.join(root, 'data', 'terms.json'), 'utf8'));
const esc = (t) => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const link = (t) => esc(t)
  .replace(/https:\/\/[^\s]+/g, (u) => `<a href="${u}">${u}</a>`)
  .replace(/[\w.+-]+@[\w-]+(?:\.[\w-]+)+/g, (m) => `<a href="mailto:${m}">${m}</a>`);
const termsHtml = `<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="UTF-8">
${csp("'none'")}
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<meta name="theme-color" content="#14110f">
<title>마지막 방 — ${esc(T.subtitle)}</title>
<link rel="icon" type="image/png" href="icon.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Nanum+Gothic:wght@400;700&family=Nanum+Myeongjo:wght@700;800&display=swap">
<style>
* { box-sizing: border-box; }
body { margin: 0; background: #13100e; color: #d8d0c4; font-family: "Nanum Gothic", "Apple SD Gothic Neo", "Malgun Gothic", sans-serif; line-height: 1.7; }
.wrap { max-width: 820px; margin: 0 auto; padding: 40px 20px 56px; }
.back { color: #9d9488; font-size: 14px; text-decoration: none; }
.back:hover { color: #efe9df; }
.sheet { margin-top: 18px; background: #ece4d6; color: #2b2622; padding: 36px 40px; border: 1px solid #cfc3ae; box-shadow: 0 18px 40px rgba(0,0,0,.45); }
.kicker { margin: 0; font-size: 13px; letter-spacing: .2em; color: #6b6157; }
h1 { margin: 4px 0 0; font-family: "Nanum Myeongjo", serif; font-weight: 800; font-size: 28px; }
.owner { margin: 14px 0 0; font-weight: 700; font-size: 15px; }
.intro { margin: 14px 0 0; padding-top: 14px; border-top: 2px solid #2b2622; font-size: 15px; }
h2 { margin: 26px 0 6px; font-family: "Nanum Myeongjo", serif; font-size: 19px; }
ul { margin: 0; padding-left: 20px; font-size: 15px; }
li { margin: 4px 0; }
.date { margin: 28px 0 0; font-size: 13px; color: #6b6157; }
a { color: #2b2622; }
@media (max-width: 560px) { .sheet { padding: 26px 18px; } h1 { font-size: 23px; } }
</style>
</head>
<body>
<div class="wrap">
  <a class="back" href="./">← 마지막 방 내려받기</a>
  <article class="sheet">
    <p class="kicker">${esc(T.subtitle)}</p>
    <h1>${esc(T.title)}</h1>
    <p class="owner">${T.owner.map(esc).join('<br>')}</p>
    <p class="intro">${esc(T.intro)}</p>
${T.sections.map((sec, i) => `    <h2>${i + 1}. ${esc(sec.h)}</h2>
    <ul>
${sec.items.map((it) => `      <li>${link(it)}</li>`).join('\n')}
    </ul>`).join('\n')}
    <p class="date">적용일: ${esc(T.version)}</p>
  </article>
</div>
</body>
</html>
`;
fs.writeFileSync(path.join(out, 'terms.html'), termsHtml);

// 업데이트 소식: data/updates.json(게임 안 소식과 같은 글) + site/compare.json(전후 사진 · site/img/news)
{
  const U = JSON.parse(fs.readFileSync(path.join(root, 'data', 'updates.json'), 'utf8'));
  const C = JSON.parse(fs.readFileSync(path.join(root, 'site', 'compare.json'), 'utf8'));
  const ea = (t) => esc(t).replace(/"/g, '&quot;');
  const size = { square: 'width="720" height="720"', wide: 'width="1440" height="757"' };
  for (const s of C.sections) for (const it of s.items) for (const v of ['old', 'new']) {
    if (!fs.existsSync(path.join(root, 'site', 'img', 'news', v, it.f + '.jpg'))) throw new Error('missing photo: ' + v + '/' + it.f);
  }
  const shot = (cls, dir, ver, it, kind) => `<figure class="shot ${cls}"><img src="img/news/${dir}/${it.f}.jpg" ${size[kind]} loading="lazy" decoding="async" alt="${ea(it.name)}, ${ver}"><span class="tag">${ver} ${cls === 'before' ? '전' : '후'}</span></figure>`;
  const cmp = `<section class="cmp" data-mode="side" aria-labelledby="cmpTitle">
    <h3 class="cmp-title" id="cmpTitle">${esc(C.title)}</h3>
    <p class="cmp-note">${esc(C.note)}</p>
    <div class="cmp-bar">
      <div class="switch" role="group" aria-label="보는 방식"><button type="button" data-mode="side" aria-pressed="true">나란히</button><button type="button" data-mode="slide" aria-pressed="false">겹쳐서 밀기</button></div>
      <nav class="cmp-nav" aria-label="전후 사진 구역">${C.sections.map((s) => `<a href="#c-${s.id}">${esc(s.title)}</a>`).join('')}</nav>
    </div>
${C.sections.map((s) => `    <div class="group" id="c-${s.id}">
      <h4>${esc(s.title)}</h4>
      <p class="g-note">${esc(s.note)}</p>
${s.items.map((it) => `      <article class="item" id="c-${it.f}">
        <div class="item-head"><h5>${esc(it.name)}</h5><span class="where">${esc(it.ep)}</span></div>
        <p>${esc(it.text)}</p>
        <div class="pair ${s.kind}">
          ${shot('before', 'old', C.from, it, s.kind)}
          ${shot('after', 'new', C.v, it, s.kind)}
        </div>
        <input class="range" type="range" min="0" max="100" value="50" aria-label="${ea(it.name)} 전후 경계 위치">
      </article>`).join('\n')}
    </div>`).join('\n')}
    <p class="cmp-foot">${esc(C.foot)}</p>
  </section>`;
  // 장별 소품 모음: site/props.json + data/episodes.json(장 이름 · 소품 수) + site/img/news/props/ep*.jpg
  const PR = JSON.parse(fs.readFileSync(path.join(root, 'site', 'props.json'), 'utf8'));
  const EP = JSON.parse(fs.readFileSync(path.join(root, 'data', 'episodes.json'), 'utf8')).EPISODES;
  const eps = EP.map((e) => {
    if (!fs.existsSync(path.join(root, 'site', 'img', 'news', 'props', `ep${e.no}.jpg`))) throw new Error('missing props sheet: ep' + e.no);
    return { no: e.no, title: e.title, place: e.place, kinds: new Set(e.items.map((i) => i.model + '|' + (i.name || ''))).size, count: e.items.length };
  });
  const props = `<section class="props" aria-labelledby="propsTitle">
    <h3 class="cmp-title" id="propsTitle">${esc(PR.title)}</h3>
    <p class="cmp-note">${esc(PR.note)}</p>
    <div class="ep-tabs" role="tablist" aria-label="장 고르기">${eps.map((e, i) => `<button type="button" role="tab" id="pt${e.no}" aria-controls="pp${e.no}" aria-selected="${i === 0}">${e.no}장<span>${esc(e.title)}</span></button>`).join('')}</div>
${eps.map((e) => `    <figure class="sheet" id="pp${e.no}" role="tabpanel" aria-labelledby="pt${e.no}">
      <a href="img/news/props/ep${e.no}.jpg"><img src="img/news/props/ep${e.no}.jpg" width="1800" height="1696" loading="lazy" decoding="async" alt="${ea(`${e.no}장 ${e.title}의 소품 ${e.kinds}종을 한 장에 모은 사진`)}"></a>
      <figcaption>${e.no}장 · ${esc(e.title)} — ${esc(e.place)} · 소품 ${e.kinds}종 ${e.count}개</figcaption>
    </figure>`).join('\n')}
    <p class="cmp-foot">${esc(PR.foot)}</p>
  </section>`;
  const list = (items) => `<ul class="ver-items">\n${items.map((t) => `      <li>${esc(t)}</li>`).join('\n')}\n    </ul>`;
  const vid = (v) => 'v' + v.replace(/\./g, '-');
  const [top, ...rest] = U;
  const body = `  <article class="latest" id="${vid(top.v)}">
    <div class="ver-head"><span class="ver-no">${esc(top.v)}</span><span class="ver-date">${esc(top.date)}</span><span class="stamp">최신</span></div>
    <h2 class="ver-title">${esc(top.title)}</h2>
    ${list(top.items)}
    ${top.v === PR.v ? props : ''}
    ${top.v === C.v ? cmp : ''}
  </article>
  <section class="older" aria-labelledby="olderTitle">
    <h2 class="sec-title" id="olderTitle">지난 소식</h2>
${rest.map((u) => `    <details id="${vid(u.v)}">
      <summary><span class="ver-no">${esc(u.v)}</span><span class="ver-date">${esc(u.date)}</span><span class="t">${esc(u.title)}</span></summary>
      ${list(u.items)}
      ${u.v === PR.v ? props : ''}
      ${u.v === C.v ? cmp : ''}
    </details>`).join('\n')}
  </section>`;
  let nh = fs.readFileSync(path.join(root, 'site', 'news.html'), 'utf8');
  if (!nh.includes('<!--UPDATES-->')) throw new Error('news.html: no <!--UPDATES-->');
  nh = nh.replace('<!--UPDATES-->', () => body);
  const nhash = [...nh.matchAll(/<script>([\s\S]*?)<\/script>/g)].map((m) => "'sha256-" + crypto.createHash('sha256').update(m[1]).digest('base64') + "'");
  nh = nh.replace('<meta charset="UTF-8">', '<meta charset="UTF-8">\n' + csp(nhash.join(' ') || "'none'"));
  fs.writeFileSync(path.join(out, 'news.html'), nh);
}

// 웹 버전 첫 화면: 불러오는 중 화면과 세로 화면 안내를 게임 분위기에 맞춘다
const p = path.join(out, 'play', 'index.html');
let h = fs.readFileSync(p, 'utf8');
const swap = (a, b) => {
  if (!h.includes(a)) throw new Error('shell changed: ' + a.slice(0, 50));
  h = h.replace(a, b);
};
swap('<html lang="en">', '<html lang="ko">');
swap('</style>', `
#lr-load { text-align: center; font-family: "Nanum Myeongjo", "AppleMyungjo", "Batang", serif; color: #efe9df; margin-bottom: 7vh; }
#lr-load .k { font-size: 14px; letter-spacing: .3em; color: #a39b8e; margin: 0 0 6px; }
#lr-load .t { font-size: 46px; font-weight: 800; margin: 0; }
#lr-load .m { font-family: sans-serif; font-size: 13px; color: #7d756a; margin: 18px 0 0; }
#status-progress { -webkit-appearance: none; appearance: none; height: 2px; width: min(360px, 60%); bottom: 26%; border: 0; background: #2f2a25; }
#status-progress::-webkit-progress-bar { background: #2f2a25; }
#status-progress::-webkit-progress-value { background: #d9b26a; }
#status-progress::-moz-progress-bar { background: #d9b26a; }
#status-notice { background: #241f1b; border: 1px solid #5a4f40; border-radius: 0; font-family: sans-serif; }
#lr-rotate { display: none; }
@media (orientation: portrait) and (max-width: 900px) {
  #lr-rotate { display: flex; position: fixed; inset: 0; z-index: 10; background: #14110f; color: #d8d0c4; align-items: center; justify-content: center; text-align: center; font-family: sans-serif; font-size: 16px; line-height: 1.7; padding: 24px; }
}
</style>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Nanum+Myeongjo:wght@800&display=swap">`);
swap('<div id="status">', `<div id="lr-rotate"><div>휴대폰을 가로로 돌려 주세요.<br><small style="color:#7d756a">마지막 방은 가로 화면에서 합니다.</small></div></div>
		<div id="status">
			<div id="lr-load"><p class="k">특수청소부의 기록</p><p class="t">마지막 방</p><p class="m">처음 한 번은 내려받는 데 시간이 걸립니다.</p></div>`);
swap(`'Error\\nThe following features required to run Godot projects on the Web are missing:\\n'`, `'이 브라우저에서는 실행할 수 없습니다.\\n최신 Chrome · Edge · Safari로 열어 주세요.\\n\\n빠진 기능:\\n'`);
swap(`'An unknown error occurred.'`, `'알 수 없는 문제로 시작하지 못했습니다. 새로 고침해 주세요.'`);
h = h.replace('Your browser does not support the canvas tag.', '이 브라우저에서는 실행할 수 없습니다.').replace('Your browser does not support JavaScript.', 'JavaScript를 켜야 실행할 수 있습니다.');
fs.writeFileSync(p, h);

let total = 0;
for (const f of fs.readdirSync(path.join(out, 'play'))) total += fs.statSync(path.join(out, 'play', f)).size;
console.log('site ready:', out, 'play/', (total / 1e6).toFixed(1) + 'MB');
