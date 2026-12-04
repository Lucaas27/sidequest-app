function art(style, category = 'Explore') {
  const inside = category === 'Anywhere';
  const scenes = {
    editorial: inside
      ? '<circle cx="242" cy="126" r="104" fill="#733235"/><circle cx="242" cy="126" r="77" fill="none" stroke="#f9b8a4"/><circle cx="242" cy="126" r="66" fill="none" stroke="#f9b8a4"/><circle cx="242" cy="126" r="28" fill="#f0ad91"/><path d="M90 10v170l44 26" fill="none" stroke="#fcdbba" stroke-width="12"/>'
      : '<circle cx="265" cy="98" r="75" fill="#f9cb87"/><path d="M0 240V181Q90 64 188 157T400 109V240Z" fill="#b44d38"/><path d="M0 240V211Q77 126 174 193T400 156V240Z" fill="#713539"/><path d="M20 240Q148 113 231 206T371 175 M-15 240Q143 91 239 188T413 152 M-47 240Q139 70 248 171T446 128" fill="none" stroke="#ffcfaa" opacity=".85"/>',
    urban: inside
      ? '<path d="M-20 190L157 12h174L151 190Z" fill="#ff815b"/><path d="M78 230 280 28m-154 202L328 28m-154 202L376 28" stroke="#151719" stroke-width="9"/><circle cx="300" cy="116" r="57" fill="#e0fa61" stroke="#151719" stroke-width="6"/><path d="m300 79 9 26 28 11-28 9-9 28-10-28-29-9 29-10z" fill="#151719"/>'
      : '<path d="M-10 210 156 44l74 74L390-42M0 262l169-169 74 74L405 5" fill="none" stroke="#e0fa61" stroke-width="27"/><path d="M-20 110 146-56m-20 319L398-9m-132 254L416 95" stroke="#f7f4e7" stroke-width="2" stroke-dasharray="7 8"/><circle cx="215" cy="106" r="39" fill="#ff815b" stroke="#151719" stroke-width="7"/><path d="M215 84v44m-22-22h44" stroke="#151719" stroke-width="5"/>',
    discovery: inside
      ? '<rect width="400" height="240" fill="#595144"/><path d="M0 0h255L74 240H0Z" fill="#b89b75"/><path d="M0 103 400 171v69H0Z" fill="#80664c"/><ellipse cx="264" cy="166" rx="73" ry="45" fill="#302c27" opacity=".55"/><ellipse cx="250" cy="151" rx="65" ry="44" fill="#c7b497"/><ellipse cx="250" cy="146" rx="49" ry="33" fill="#ddd0b5"/><ellipse cx="250" cy="146" rx="33" ry="22" fill="#633e2d"/>'
      : '<path d="M0 136 80 94 134 120 206 67 279 124 330 95 400 136v104H0Z" fill="#777b65" opacity=".64"/><path d="M0 153Q55 124 118 153T235 145T400 139V240H0Z" fill="#52634e"/><path d="M0 181q110-34 206 6t194-13v66H0Z" fill="#314f46"/><path d="M124 240q108-60 117-73 22 7 57 15-26 14-63 58Z" fill="#b7aa87"/><path d="M0 0h22l9 127 30 39-46-18L0 196ZM400 0h-31l-6 121-28 39 34-13 31 49Z" fill="#243a30"/>'
  };
  return `<div class="art ${inside ? 'inside' : 'outside'}" aria-hidden="true">
    <svg viewBox="0 0 400 240" preserveAspectRatio="xMidYMid slice" focusable="false">
      ${scenes[style]}
      ${style === 'urban' ? '' : '<filter id="grain"><feTurbulence baseFrequency=".73" numOctaves="3" seed="12" stitchTiles="stitch"/></filter><rect width="400" height="240" opacity=".18" filter="url(#grain)" style="mix-blend-mode:multiply"/>'}
    </svg>
  </div>`;
}
