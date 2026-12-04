const app = document.querySelector('#app');
const tabs = [['discover', 'Discover', 'compass'], ['saved', 'Saved', 'bookmark'], ['log', 'Log', 'book']];
const screens = [...tabs.map(([name]) => name), 'reveal', 'active', 'completion'];
const icons = {
  compass: '<circle cx="12" cy="12" r="9"/><path d="m16 8-2.5 5.5L8 16l2.5-5.5z"/>',
  bookmark: '<path d="M6 4h12v17l-6-4-6 4z"/>',
  book: '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M9 3v18m3-13h4m-4 4h4"/>',
  filter: '<path d="M4 8h16M4 16h16"/><circle cx="9" cy="8" r="2.5" fill="var(--paper)"/><circle cx="15" cy="16" r="2.5" fill="var(--paper)"/>',
  chilled: '<path d="M3 9c3-3 6 3 9 0s6 3 9 0M3 15c3-3 6 3 9 0s6 3 9 0"/>',
  playful: '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M8 8h.01M12 12h.01M16 16h.01"/>',
  adventurous: '<path d="M3 18l6-10 4 6 3-8 5 12z"/>',
  romantic: '<path d="M12 20 4 12a4.5 4.5 0 0 1 8-4 4.5 4.5 0 0 1 8 4z"/>',
  curious: '<circle cx="10" cy="10" r="5.5"/><path d="m14 14 5 5"/>',
  creative: '<path d="m5 16-1 4 4-1 11-11-3-3zM14 7l3 3"/>',
  energetic: '<path d="m13 3-8 11h6l-1 7 9-11h-6z"/>',
  arrow: '<path d="M4 12h15m-6-6 6 6-6 6"/>',
  back: '<path d="m14 5-7 7 7 7"/>',
  tick: '<path d="m5 12 4 4L19 6"/>',
};

const filterOptions = {
  time: [['', 'Any time'], ['30', 'Up to 30 min'], ['60', 'Up to 60 min'], ['90', 'Up to 90 min']],
  budget: [['', 'Any budget'], ['free', 'Free'], ['low', 'Low'], ['medium', 'Medium']],
  mood: [['', 'Any mood'], ...moods.map(mood => [mood, capitalise(mood)])],
};
const filters = {time: '', budget: '', mood: ''};
const saved = new Set();
const skipped = new Set();
const log = [];
const tabOffsets = new Map();

let route = 'discover';
let tab = 'discover';
let current = quests[0];
let active = null;
let completed = null;
let last = null;
let mode = 'surprise';
let message = '';
let sampleActive = false;

function capitalise(value) {
  return value[0].toUpperCase() + value.slice(1);
}

function icon(name) {
  return `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${icons[name]}</svg>`;
}

function button(command, text, className = '', attributes = '') {
  return `<button type="button" data-do="${command}" class="${className}" ${attributes}>${text}</button>`;
}

function metadata(quest) {
  const budget = quest.costTier === 'free' ? 'Free' : capitalise(quest.costTier) + ' budget';
  return `<ul class="meta"><li>${quest.durationMinutes.join('–')} min</li><li>${budget}</li>${quest.moodTags.map(mood => `<li>${capitalise(mood)}</li>`).join('')}</ul>`;
}

function filtersSheet() {
  const controls = Object.entries(filterOptions).map(([key, options]) => `<label>${capitalise(key)}
    <select name="${key}">${options.map(([value, label]) => `<option value="${value}" ${value === filters[key] ? 'selected' : ''}>${label}</option>`).join('')}</select>
    </label>`).join('');
  return `<dialog id="filters" aria-labelledby="filter-title"><div class="grab" aria-hidden="true"></div>
    <div class="sheet-heading"><h2 id="filter-title">Quest filters</h2>${button('close', 'Cancel', 'quiet')}</div>
    <form id="filter-form">${controls}<button class="primary">Apply filters</button></form></dialog>`;
}

function discover() {
  const count = Object.values(filters).filter(Boolean).length;
  const feature = [quests[2], quests[3]];
  const continuing = active || (sampleActive ? quests[0] : null);
  return `<section class="launch">
    <div class="launch-copy"><h1>Go off script.</h1><p>Make a little adventure out of today.</p></div>
    <div class="launch-actions">${button(count ? 'find' : 'surprise', count ? 'Find a quest' : 'Surprise me', 'primary')}
    ${button('filters', icon('filter') + (count ? `<span>${count}</span>` : ''), 'filter', 'aria-label="Quest filters' + (count ? `, ${count} selected` : '') + '"')}</div>
    ${count ? button('surprise', 'Surprise me instead', 'text-button') : ''}
    ${message ? `<p class="message" role="status">${message}</p>${button('reset', 'Clear filters and try again', 'text-button')}` : ''}
  </section>
  ${continuing ? button('active', `${experienceArt(continuing)}<span><small>Continue quest</small><strong>${continuing.title}</strong></span>${icon('arrow')}`, 'continue') : ''}
  <section class="moods" aria-labelledby="mood-heading"><h2 id="mood-heading">What’s the mood?</h2>
    <div class="mood-list">${moods.map(mood => button('mood:' + mood,
      `${icon(mood)}${capitalise(mood)}`, 'mood', `aria-pressed="${filters.mood === mood}"`)).join('')}</div></section>
  <section class="ideas" aria-labelledby="ideas-heading"><h2 id="ideas-heading">A change of scene</h2>
    <div class="idea-grid">${feature.map(quest => button('view:' + quest.id,
      `${experienceArt(quest)}<span><small>${quest.category}</small><strong>${quest.title}</strong><small class="card-meta">${quest.durationMinutes.join('–')} min · ${quest.costTier === 'free' ? 'Free' : capitalise(quest.costTier) + ' budget'}</small></span>`, 'idea')).join('')}</div></section>`;
}

function reveal() {
  return `<article class="reveal">
    ${experienceArt(current)}<small class="category">${current.category}</small>
    <h1>${current.title}</h1>${metadata(current)}
    <h2>The mission</h2><p>${current.description}</p>
  </article>`;
}

function entry(quest, detail, action = '') {
  return `<article class="entry">${experienceArt(quest)}<div><small>${detail}</small><h2>${quest.title}</h2>${action ? button(action + quest.id, 'View quest', 'text-button') : ''}</div></article>`;
}

function content(preview) {
  if (route === 'discover') return discover();
  if (route === 'reveal') return reveal();
  if (route === 'saved') {
    const items = quests.filter(quest => saved.has(quest.id));
    return '<h1>Saved quests</h1>' + (items.length ? items.map(quest => entry(quest, quest.category, 'view:')).join('')
      : preview ? entry(quests[2], 'Example saved quest') : '<p class="empty">Bookmark a quest to keep it for another day.</p>');
  }
  if (route === 'active') {
    const quest = active || ((preview || sampleActive) ? quests[0] : null);
    return quest ? `<article class="reveal">${experienceArt(quest)}<small class="category">${active ? 'In progress' : 'Example active quest'}</small><h1>${quest.title}</h1>${metadata(quest)}<h2>The mission</h2><p>${quest.description}</p></article>`
      : '<h1>Active quest</h1><p class="empty">Accept a quest to get started.</p>';
  }
  if (route === 'completion') {
    const quest = completed || (preview ? quests[0] : null);
    return quest ? `<section class="completion">${experienceArt(quest)}<span class="seal">${icon('tick')}</span><h1>That was a good detour.</h1><p>${quest.title} · Complete</p></section>`
      : '<h1>Quest completion</h1><p class="empty">Complete a quest to see it here.</p>';
  }
  const entries = log.length ? log : preview ? [{quest: quests[0], date: new Date(2026, 11, 4)}] : [];
  let section = '<h1>Quest log</h1>';
  let previous = '';
  for (const {quest, date} of entries) {
    const month = date.toLocaleDateString('en-GB', {month: 'long', year: 'numeric'});
    if (month !== previous) section += `<h2 class="month">${month}</h2>`;
    previous = month;
    section += entry(quest, date.toLocaleDateString('en-GB', {day: 'numeric', month: 'short'}));
  }
  return section + (entries.length ? '' : '<p class="empty">Your finished quests will appear here.</p>');
}

function footer() {
  if (route === 'reveal') {
    const bookmarked = saved.has(current.id);
    return `<footer class="actions"><div class="commit">${button('accept', 'Accept quest', 'primary')}
      ${button('save', icon('bookmark'), 'bookmark', `aria-label="Save quest" aria-pressed="${bookmarked}"`)}</div>
      ${button('skip', 'Show me another', 'quiet')}</footer>`;
  }
  if (route === 'active') return active ? `<footer class="actions">${button('complete', 'Complete quest', 'primary')}</footer>` : '';
  if (route === 'completion') return `<footer class="actions">${button('log', 'See quest log', 'primary')}</footer>`;
  return `<nav aria-label="Sidequest tabs">${tabs.map(([id, label, glyph]) =>
    button(id, `<span>${icon(glyph)}</span>${label}`, 'tab', route === id ? 'aria-current="page"' : '')).join('')}</nav>`;
}

function show(next, {preview = false, announce = true, focus = true} = {}) {
  if (route === tab) tabOffsets.set(tab, app.querySelector('main')?.scrollTop || 0);
  route = next;
  const isTab = tabs.some(([id]) => id === route);
  if (isTab) tab = route;
  const back = button('back', icon('back'), 'back', 'aria-label="Back"');
  const header = isTab ? `<span class="brand"><img class="mark mark-detour" src="assets/detour.svg" alt=""><img class="mark mark-door" src="assets/door.svg" alt="">Sidequest</span>` :
    `${back}<span>${{reveal: 'Quest reveal', active: 'Active quest', completion: 'Quest complete'}[route]}</span>`;
  app.innerHTML = `<header class="${isTab ? '' : 'subhead'}">${header}</header><main class="${isTab ? 'tab-page' : 'pushed-page'}">${content(preview)}</main>${footer()}` +
    (route === 'discover' ? filtersSheet() : '') +
    (route === 'reveal' ? `<dialog id="replace" aria-labelledby="replace-title"><h2 id="replace-title">Replace your active quest?</h2><p>Your current quest will end.</p>${button('replace','Replace quest','primary')}${button('close','Keep current quest','quiet')}</dialog>` : '');
  const demo = document.querySelector('#sample-active');
  demo.checked = sampleActive;
  demo.disabled = Boolean(active);
  const panel = app.querySelector('main');
  if (isTab) panel.scrollTop = tabOffsets.get(tab) || 0;
  if (focus) {
    const heading = panel.querySelector('h1');
    heading.tabIndex = -1;
    heading.focus({preventScroll: true});
  }
  if (announce && window.parent !== window) window.parent.postMessage({sidequestScreen: route}, '*');
}

function draw(nextMode) {
  mode = nextMode;
  const eligible = quests.filter(quest => !skipped.has(quest.id) && quest.id !== last &&
    (!filters.time || quest.durationMinutes[1] <= Number(filters.time)) &&
    (!filters.budget || quest.costTier === filters.budget) &&
    (mode === 'surprise' || !filters.mood || quest.moodTags.includes(filters.mood)));
  if (eligible.length) {
    current = eligible[Math.floor(Math.random() * eligible.length)];
    last = current.id;
    message = '';
    show('reveal');
  } else {
    message = 'No more quests for those choices. Try changing the filters.';
    tabOffsets.set('discover', 0);
    show('discover');
    app.querySelector('main').scrollTop = 0;
  }
}

function openFilters() {
  const sheet = app.querySelector('#filters');
  const handle = sheet.querySelector('.grab');
  let start;
  handle.onpointerdown = event => {
    start = event.clientY;
    handle.setPointerCapture(event.pointerId);
  };
  handle.onpointermove = event => {
    if (start !== undefined) sheet.style.translate = `0 ${Math.max(0, event.clientY - start)}px`;
  };
  handle.onpointerup = event => {
    sheet.style.translate = '';
    if (start !== undefined && event.clientY - start > 55) sheet.close();
    start = undefined;
  };
  handle.onpointercancel = () => { start = undefined; sheet.style.translate = ''; };
  sheet.showModal();
}

app.addEventListener('click', event => {
  const control = event.target.closest('[data-do]');
  if (!control) return;
  const [action, value] = control.dataset.do.split(':');
  if (screens.includes(action)) return show(action);
  switch (action) {
    case 'back': show(tab); break;
    case 'close': control.closest('dialog').close(); break;
    case 'filters': openFilters(); break;
    case 'find':
    case 'surprise': draw(action); break;
    case 'mood':
      filters.mood = filters.mood === value ? '' : value;
      message = '';
      show('discover', {focus: false});
      app.querySelector(`[data-do="mood:${value}"]`).focus({preventScroll: true});
      break;
    case 'view':
      current = quests.find(quest => quest.id === value);
      last = current.id;
      mode = 'find';
      show('reveal');
      break;
    case 'skip': skipped.add(current.id); draw(mode); break;
    case 'reset':
      Object.assign(filters, {time: '', budget: '', mood: ''});
      skipped.clear();
      last = null;
      draw('surprise');
      break;
    case 'save': {
      const marked = !saved.delete(current.id);
      if (marked) saved.add(current.id);
      control.setAttribute('aria-pressed', String(marked));
      break;
    }
    case 'accept':
      if (active && active.id !== current.id) {
        app.querySelector('#replace').showModal();
        break;
      }
      active = current;
      sampleActive = false;
      show('active');
      break;
    case 'replace':
      active = current;
      show('active');
      break;
    case 'complete':
      completed = active;
      log.unshift({quest: active, date: new Date()});
      active = null;
      show('completion');
      break;
  }
});

app.addEventListener('submit', event => {
  if (event.target.id !== 'filter-form') return;
  event.preventDefault();
  Object.assign(filters, Object.fromEntries(new FormData(event.target)));
  message = '';
  show('discover');
  app.querySelector('[data-do="filters"]').focus({preventScroll: true});
});

const variantPicker = document.querySelector('#variant');
const activeDemo = document.querySelector('#sample-active');

function setVariant(variant, announce = false) {
  if (!['a', 'b', 'c'].includes(variant)) return;
  document.body.dataset.variant = variant;
  variantPicker.value = variant;
  if (announce && window.parent !== window) window.parent.postMessage({sidequestVariant: variant}, '*');
}

variantPicker.addEventListener('change', () => setVariant(variantPicker.value, true));
activeDemo.addEventListener('change', () => {
  sampleActive = activeDemo.checked;
  show('discover', {focus: false});
});

window.addEventListener('message', event => {
  if (event.source !== window.parent) return;
  setVariant(event.data?.sidequestVariant);
  const requested = event.data?.sidequestPreview;
  if (event.source !== window.parent || !screens.includes(requested)) return;
  if (requested === 'reveal') {
    current = quests[0];
    mode = 'find';
    last = current.id;
  }
  show(requested, {preview: true, focus: false});
});

setVariant(new URLSearchParams(window.location.search).get('variant'));
show('discover', {announce: false, focus: false});
