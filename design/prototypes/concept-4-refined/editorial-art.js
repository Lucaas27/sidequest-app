// Original editorial scenes. Photo variants use the same crop boxes and positions.
const photographs = {
  bakery: ['bakery.jpg', '50% 88%'],
  'blue-hour': ['blue-hour.jpg', '50% 64%'],
  zine: ['zine.jpg', '54% 56%'],
};

const editorialScenes = {
  'blue-hour': ['#262d47', '#b56a53', `
    <path d="M0 0h113l55 117-12 34L0 137z" fill="#25283a"/>
    <path d="M360 0H251l-53 115 15 30 147-5z" fill="#252536"/>
    <path d="M0 99l159 29 29 5 172-37v124H0z" fill="#292939"/>
    <path d="M0 160l176-34 31 5 153 22v67H0z" fill="#5a585e"/>
    <path d="m0 196 163-49 41-12 86 27 70 28v30H0z" fill="#36364b"/>
    <path d="M9 35l63 19v43L9 82zm83 25 35 15 11 29-44-13zm193-9 64-20v55l-64 15zm-32 11 22-7v49l-32 9z" fill="#754d48"/>
    <path d="M15 46l46 15v27L15 78zm82 23 29 12 6 16-34-8zm195-11 49-16v30l-49 16zm-35 10 11-4v32l-21 7z" fill="#e7a86c"/>
    <path d="M24 49v31m18-25v30m70-12v17m196-37v29m19-34v28M0 115l161 16m199-19-156 21m-49 14 15-13m62 17-15-14" stroke="#2b2b3b" stroke-width="2" fill="none"/>
    <path d="M35 197l100-36m-75 48 72-31m144 14 56 22m-84-51 30 11m-151 31 30-26" stroke="#e0ab7c" opacity=".58" stroke-width="3" stroke-linecap="round"/>
    <ellipse cx="182" cy="191" rx="39" ry="7" fill="#282832" opacity=".6"/>
    <path d="m161 157-2 18-10 15 6 2 12-15 4-16m-3-1 5 30 7 1-3-17-1-15" fill="#242735"/>
    <path d="M156 162q-2-23 5-31 8-6 16 3l7 21-7 4-5-10-1 18z" fill="#c87a58"/>
    <circle cx="168" cy="124" r="7" fill="#c19476"/><path d="M161 124q-1-12 13-9l2 10-6-3-5 3z" fill="#322633"/>
    <path d="m197 157-2 18-6 15 7 1 9-15 2-15m2-1 5 29 7-1-3-29" fill="#252731"/>
    <path d="M190 162l1-22q8-16 19-9l11 26-6 4-6-10 4 15z" fill="#606a82"/>
    <circle cx="202" cy="123" r="7" fill="#b08069"/><path d="M194 124q-2-12 8-12 8 0 9 10-6-1-10-4l-1 8z" fill="#332631"/>`],
  bakery: ['#7e4a39', '#dfb67b', `
    <path d="M22 0h122l-58 220H0zm250 0h61l-42 220h-68z" fill="#ebb985" opacity=".27"/>
    <path d="M0 87q164-11 360 25M0 151q178-8 360 23M0 212q190-11 360 12" fill="none" stroke="#412f31" opacity=".35" stroke-width="2"/>
    <path d="m100 43 203 3 17 149-206 18z" fill="#442b29" opacity=".45"/>
    <path d="M89 32l207 8 10 146-211 21z" fill="#e2c2a1"/>
    <ellipse cx="188" cy="130" rx="89" ry="58" fill="#a68e7a" opacity=".6"/>
    <ellipse cx="180" cy="119" rx="88" ry="61" fill="#eee0c7"/>
    <ellipse cx="180" cy="119" rx="79" ry="52" fill="#e4d4b9" stroke="#9a6957" stroke-width="1.6"/>
    <path d="M117 145q-3-44 35-63 43-21 75 9 26 26 16 51-19-7-34-18-37-14-69 14z" fill="#633323"/>
    <path d="M116 139q-3-41 35-63 44-17 74 10 26 21 20 49-24-6-40-18-40-11-69 14z" fill="#b36936"/>
    <path d="M118 130q8-25 23-35l9 31-19 8zm27-40 17-10 8 38-17 6zm24-12 17-1 8 38-21 3zm25 0 18 6 4 39-17-8zm25 12q23 18 24 38l-19-4z" fill="#de9b50"/>
    <path d="M124 124l8-17m23-13 7 23m15-28 7 21m18-23 6 28m22-9 7 16" stroke="#f6c37d" stroke-width="3" fill="none" stroke-linecap="round"/>
    <path d="M57 107 42 168m12-65 7-24m-13 22 7-24m-13 21 7-24m230 94 25-62m-26 58-2-18 12-22" stroke="#efe0cb" stroke-width="2.5" fill="none" stroke-linecap="round"/>
    <ellipse cx="284" cy="38" rx="41" ry="24" fill="#51372f" opacity=".6"/>
    <ellipse cx="282" cy="32" rx="39" ry="26" fill="#bc937d"/>
    <circle cx="280" cy="31" r="21" fill="#e4ceae"/><circle cx="280" cy="31" r="16" fill="#594133"/>
    <path d="M299 27q16-1 11 11-3 5-12 3m-28-8q7-13 17-2-6 8-12 4" stroke="#e4ceae" stroke-width="3" fill="none"/>`],
  zine: ['#3b514b', '#99745c', `
    <path d="M0 122 95 0h265v220H0z" fill="#58645a"/>
    <path d="M0 166 123 0m-90 220L184 0m-97 220L240 0m-89 220L302 0m-89 220L360 1M0 58h360M0 102h360M0 146h360M0 190h360" stroke="#cdbd9c" stroke-width=".7" opacity=".36"/>
    <path d="M106 42l190 16-9 135-210-12z" fill="#302d2b" opacity=".52"/>
    <path d="M96 30l187 17-15 136-200-13z" fill="#d2b88f"/>
    <path d="M106 41l163 16-12 119-173-14z" fill="#ebe0c9"/>
    <path d="m112 49 70 8-6 46-74-8zm77 9 69 8-6 46-69-8zm-88 43 74 8-6 49-77-8zm81 9 69 8-6 48-69-7z" fill="#d6ccba"/>
    <path d="m107 88 25-27 22 25 13-19 10 27zm82 2 62-22-10 21-46 20zm-90 50 23-28 45 7-15 29zm86 14 20-27 34 10-17 25z" fill="#975245"/>
    <circle cx="141" cy="73" r="9" fill="#c59647"/>
    <path d="m188 116 53 8m-51 7 19 3m-101 17 21 3m72-87 24 4" stroke="#4c514e" stroke-width="2.2" stroke-linecap="round"/>
    <path d="M0 185l42-16 41-16q15-4 14 2l-18 12 18-4q13-2 12 4l-29 13-29 25-32 15H0z" fill="#b77d62"/>
    <path d="M0 191l32 11 4 18H0z" fill="#3c3332"/>
    <path d="m305 82 14-50 12 5-17 50-11 14z" fill="#c19053"/>
    <path d="M294 149q-8-7-2-17 10-12 20-2 9 11-3 19-9 6-15 0zm21 22q-5-9 4-16 12-8 18 4 5 10-6 16-10 5-16-4z" fill="none" stroke="#bb927a" stroke-width="5"/>
    <path d="m307 150 23-28 18-46m-27 77 8-32 12-49" stroke="#cdc5b4" fill="none" stroke-width="3"/>`],
};

let artCount = 0;
function experienceArt(quest) {
  const photograph = photographs[quest.id];
  const photo = photograph ? `<img src="assets/${photograph[0]}" alt="" style="object-position:${photograph[1]}" decoding="async">` : '';
  const ink = editorialScenes[quest.id] || scenes[quest.id];
  const [shadow, light, shapes] = ink;
  const key = 'art-' + ++artCount;
  return `<div class="scene experience-art${photo ? ' has-photo' : ''}" aria-hidden="true">
    ${photo}<svg viewBox="0 0 360 220" preserveAspectRatio="xMidYMid slice" focusable="false">
      <defs>
        <linearGradient id="${key}-light" x2="85%" y2="100%"><stop stop-color="${light}"/><stop offset="1" stop-color="${shadow}"/></linearGradient>
        <radialGradient id="${key}-shade"><stop offset=".32" stop-color="#131123" stop-opacity="0"/><stop offset="1" stop-color="#131123" stop-opacity=".45"/></radialGradient>
        <filter id="${key}-grain"><feTurbulence type="fractalNoise" baseFrequency=".57" numOctaves="3" seed="16" stitchTiles="stitch"/></filter>
      </defs>
      <path d="M0 0h360v220H0z" fill="url(#${key}-light)"/>
      ${shapes}
      <path d="M0 0h360v220H0z" fill="url(#${key}-shade)"/>
      <path d="M0 0h360v220H0z" filter="url(#${key}-grain)" opacity=".26" style="mix-blend-mode:multiply"/>
    </svg></div>`;
}
