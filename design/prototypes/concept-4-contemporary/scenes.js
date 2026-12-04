// Each scene is framed as an illustrated field note. View boxes also work as small cards.
const scenes = {
  'blue-hour': ['#a0aeea', '#34366d', `
    <circle cx="264" cy="43" r="20" fill="#fff0bc"/>
    <path d="M0 120H43V73h27V96h31v36h29V66h31v47h47V90h26v38h126v92H0Z" fill="#646aa8"/>
    <path d="M0 147Q81 99 167 147T360 133v87H0" fill="#535885"/>
    <path d="M23 220q65-57 186-78-47 27-52 78" fill="#efd2ad"/>
    <path d="M49 95h9m78-11h15m65 30h11" stroke="#fff0bc" stroke-width="4"/>
    <path d="M284 149V70q0-16 16-16h10m-251 92v-32q0-13 12-13h9" stroke="#34366d" stroke-width="4" fill="none"/>
    <path d="M310 54v7M80 101v6" stroke="#ffe49b" stroke-width="8" stroke-linecap="round"/>
    <circle cx="186" cy="113" r="7" fill="#764531"/><path d="m185 121-4 26-9 17m9-17 12 13m-9-36 12 12" stroke="#f6a865" stroke-width="6" stroke-linecap="round"/>
    <circle cx="211" cy="115" r="7" fill="#764531"/><path d="m209 123-3 23-5 16m5-16 14 12m-12-32-10 11" stroke="#f3e9d7" stroke-width="6" stroke-linecap="round"/>`],
  'listening-bar': ['#e9af8e', '#4f3542', `
    <path d="M0 155h360v65H0" fill="#a76d62"/>
    <rect x="60" y="79" width="231" height="109" rx="14" fill="#f7ddba" transform="rotate(-7 175 130)"/>
    <circle cx="153" cy="134" r="47" fill="#4f3542"/>
    <circle cx="153" cy="134" r="38" fill="none" stroke="#9d6976"/><circle cx="153" cy="134" r="30" fill="none" stroke="#9d6976"/>
    <circle cx="153" cy="134" r="14" fill="#f28a61"/><circle cx="153" cy="134" r="3" fill="#4f3542"/>
    <path d="M247 93v26l-29 25" fill="none" stroke="#4f3542" stroke-width="6" stroke-linecap="round"/>
    <path d="M288 56V22l24 7m-6 35V39l17 5" fill="none" stroke="#80465b" stroke-width="4"/><ellipse cx="282" cy="58" rx="8" ry="5" fill="#80465b"/><ellipse cx="300" cy="65" rx="8" ry="5" fill="#80465b"/>`],
  bakery: ['#f1b992', '#a7533d', `
    <path d="M0 164q120-55 360-17v73H0" fill="#d47c59"/>
    <ellipse cx="165" cy="141" rx="104" ry="55" fill="#f9ecd7"/><ellipse cx="165" cy="141" rx="91" ry="45" fill="none" stroke="#cd795e" stroke-width="2"/>
    <path d="M100 147q5-42 49-56 43-11 69 21l17 45-30-12q-45-17-87 21Z" fill="#ae5b38"/>
    <path d="M110 140q8-37 48-44 33-5 49 19l14 28q-49-24-101 9Z" fill="#e8a04f"/>
    <path d="m134 105 1 33m20-40 9 35m13-33 12 34" stroke="#fbd38b" stroke-width="5" stroke-linecap="round"/>
    <path d="m68 72 28 34m-34-30-10-14m18 8-10-14m18 8-10-14m207 107 31-38m-28 40 11-13m-4 20 11-13m-3 19 11-13" stroke="#75453f" stroke-width="3" stroke-linecap="round"/>`],
  zine: ['#c9bcea', '#524076', `
    <path d="M74 56h219v119H74z" fill="#fff0d6" transform="rotate(8 180 110)"/>
    <path d="M173 50v122M76 109h215" stroke="#bd9ebd" stroke-width="2" stroke-dasharray="5 4" transform="rotate(8 180 110)"/>
    <circle cx="123" cy="84" r="14" fill="#f18d64"/>
    <path d="m193 102 21-27 15 20 17-9 13 22m-148 51 13-26 12 24m73-6 32 4m-33 4 25 3" fill="none" stroke="#6c4da5" stroke-width="4" stroke-linecap="round"/>
    <path d="m286 170 33-85 11 4-32 86-12 9Z" fill="#ea795b"/><path d="m286 170 12 5-12 9Z" fill="#52396e"/>`],
  shelves: ['#e9be92', '#80543e', `
    <rect x="59" y="33" width="241" height="150" rx="8" fill="#aa7556"/><path d="M70 105h219m-219 70h219" stroke="#774c40" stroke-width="9"/>
    <path d="M84 60h18v41H84zm24-10h15v51h-15zm30 9h25v42h-25zm96-7h26v49h-26zm-152 68h22v51H82zm39 9h19v42h-19zm103-8h23v50h-23zm48 7h13v43h-13z" fill="#edd6aa"/>
    <path d="M177 59h16v42h-16zm24 67h15v45h-15zm52-11h15v56h-15z" fill="#69447b"/>
    <path d="M157 169v-43q27-3 37 12v43q-17-13-37-12Zm37 12v-43q12-15 37-12v43q-23 0-37 12Z" fill="#fff3d8" stroke="#a66349" stroke-width="2"/>`],
  dance: ['#eab7cb', '#673b72', `
    <path d="M0 169h360v51H0" fill="#c987a4"/><ellipse cx="186" cy="178" rx="93" ry="13" fill="#aa6f9c"/>
    <circle cx="177" cy="70" r="17" fill="#855242"/><path d="M167 86q-12-19 12-30 13 3 16 12" fill="none" stroke="#52344b" stroke-width="8"/>
    <path d="m173 93-15 53 49-9-19-45" fill="#7a4eb2"/>
    <path d="m171 98-38 12-19-25m73 14 32-13 10-30m-63 84-12 34-21 1m63-34 24 31 22-8" fill="none" stroke="#855242" stroke-width="9" stroke-linecap="round"/>
    <path d="m134 175 18-1m70-2 20-8" stroke="#fff0ce" stroke-width="10" stroke-linecap="round"/>
    <path d="M85 80V54l20 5m164 54V87l20 5" stroke="#673b72" stroke-width="4" fill="none"/><circle cx="79" cy="81" r="6" fill="#673b72"/><circle cx="263" cy="114" r="6" fill="#673b72"/>`],
  climb: ['#b8d3c0', '#365c56', `
    <path d="M55 33h251l32 149H25z" fill="#f0cbaa"/><path d="M56 33 25 182m281-149 32 149M55 33l105 149 59-149 77 149" fill="none" stroke="#c39b8b" stroke-width="2"/>
    <path d="m67 72 15-6 5 11-15 4zm50 43 15-8 7 7-11 11zm93-41 14-8 6 12-13 5zm63 42 9-13 11 4-5 14zm-78 34 16-8 6 11-16 6zm-86 4 12-8 8 8-13 8z" fill="#8757a0"/>
    <circle cx="180" cy="96" r="10" fill="#795143"/><path d="m175 107-15 30m13-25-26 2-14-2m43-4 21-9 17-22m-53 60-15 19-19-3m34-16 18 19 18-7" stroke="#39615a" stroke-width="8" stroke-linecap="round" fill="none"/>
    <path d="m158 137 15 7 33 54" fill="none" stroke="#b85a53" stroke-width="3"/>`],
  tasting: ['#cfb8e4', '#644d72', `
    <path d="M0 151q183-40 360-10v79H0" fill="#a18ab7"/>
    <ellipse cx="127" cy="132" rx="64" ry="45" fill="#ffefd9"/><ellipse cx="244" cy="146" rx="62" ry="43" fill="#f7e5ed"/>
    <path d="M98 137q16-43 55-18-4 32-55 18" fill="#e28a5f"/><path d="M111 131q19-23 39-14m-23 7-9-12m17 9 8 10" stroke="#52715f" stroke-width="3" fill="none"/>
    <circle cx="230" cy="141" r="11" fill="#b75669"/><circle cx="251" cy="150" r="13" fill="#d37376"/><circle cx="262" cy="132" r="9" fill="#b75669"/>
    <path d="M58 75q34-18 57-8m136 7q22-21 47-15" fill="none" stroke="#fff0d8" stroke-width="5" stroke-linecap="round"/>`],
  gallery: ['#ecd3ac', '#5d504f', `
    <path d="M0 167h360v53H0" fill="#c4977f"/>
    <rect x="112" y="30" width="139" height="107" rx="2" fill="#714e48"/><rect x="122" y="40" width="119" height="87" fill="#a6b6d7"/>
    <circle cx="208" cy="65" r="14" fill="#fff1ba"/><path d="m122 112 38-57 39 50 20-21 22 23v20H122Z" fill="#6c779b"/>
    <path d="M48 56h44v61H48zm222 7h45v50h-45z" fill="#ae7964"/><path d="M54 62h32v49H54zm222 7h33v38h-33z" fill="#f6e0c5"/>
    <circle cx="100" cy="133" r="11" fill="#835743"/><path d="M89 145h20l16 41H80Z" fill="#7354a3"/><path d="m94 185-4 23m19-23 7 23" stroke="#5d504f" stroke-width="6" stroke-linecap="round"/>`],
};

function scene(quest, className = '') {
  const [paper, ink, shapes] = scenes[quest.id];
  return `<svg class="scene ${className}" viewBox="0 0 360 220" preserveAspectRatio="xMidYMid slice" aria-hidden="true" style="background:${paper};color:${ink}">
    <ellipse cx="180" cy="173" rx="150" ry="31" fill="currentColor" opacity=".13"/>
    ${shapes}
    <path d="M16 24v-8h8m312 0h8v8M16 196v8h8m312 0h8v-8" stroke="currentColor" stroke-width="1.4" opacity=".55" fill="none"/>
  </svg>`;
}
