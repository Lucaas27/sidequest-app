const style = document.body.dataset.style;
const app = document.querySelector('#app');
const screens = ['discover', 'reveal', 'saved', 'active', 'completion', 'log'];
const time = [['', 'Any time'], ['30', 'Up to 30 min'], ['60', 'Up to 60 min'], ['90', 'Up to 90 min']];
const budget = [['', 'Any budget'], ['free', 'Free'], ['low', 'Low'], ['medium', 'Medium']];
const mood = [['', 'Any mood'], ...moods.map(tag => [tag, tag[0].toUpperCase() + tag.slice(1)])];
const filters = {time: '', budget: '', mood: ''};
const saved = new Set();
const skipped = new Set();

let screen = 'discover';
let current = quests[0];
let lastShown = null;
let active = null;
let completion = null;
let drawMode = 'find';
let filterOpen = false;
let notice = '';
const log = [];

const coverCopy = {
  editorial: ['The good hours', 'Make time<br>for a little<br><em>detour.</em>', 'One idea for the time you have.'],
  urban: ['Change of plans', 'Go off<br>script.', ''],
  discovery: ['A little time together', 'See where today goes', 'A small adventure, picked for you.']
};

const action = (command, label, cls = '') => `<button type="button" class="${cls}" data-action="${command}">${label}</button>`;
const primary = (command, label) => action(command, label, 'primary');
const meta = quest => `<div class="meta"><span>${quest.durationMinutes.join('–')} min</span><span>${quest.costTier === 'free' ? 'Free' : quest.costTier + ' budget'}</span><span>${quest.moodTags.join(' · ')}</span></div>`;
const brand = () => `<header><span class="brand">Sidequest</span>${screen === 'discover' ? action('saved', `Saved${saved.size ? ' · ' + saved.size : ''}`) : action('discover', '‹ Discover')}</header>`;

function choices(key, label, items) {
  return `<fieldset><legend>${label}</legend><div class="choices">${items.map(([value, name]) =>
    `<button type="button" data-filter="${key}" data-value="${value}" aria-pressed="${filters[key] === value}">${name}</button>`).join('')}</div></fieldset>`;
}

function select(key, label, items) {
  return `<label>${label}<select data-filter="${key}">${items.map(([value, name]) =>
    `<option value="${value}" ${filters[key] === value ? 'selected' : ''}>${name}</option>`).join('')}</select></label>`;
}

function filterCount() {
  return Object.values(filters).filter(Boolean).length;
}

function discover() {
  const [eyebrow, title, intro] = coverCopy[style];
  const cover = `<section class="cover">${art(style)}<div class="cover-text"><small>${eyebrow}</small><h1>${title}</h1>${intro ? `<p>${intro}</p>` : ''}</div></section>`;
  const controls = choices('time', 'Time', time) + choices('budget', 'Budget', budget) + choices('mood', 'Mood', mood);
  const surprise = primary('surprise', style === 'urban' ? 'Surprise me ↗' : 'Surprise me');
  const find = primary('find', 'Find a quest');
  const count = filterCount();
  const resume = active ? action('active', `Continue · ${active.title}`, 'adjust') : '';
  const status = notice ? `<div class="status" role="status"><p>${notice}</p>${action('reset', 'Clear filters and start over')}</div>` : '';
  if (style === 'editorial') {
    return cover + surprise + status + resume + `<details class="filter-panel"${filterOpen ? ' open' : ''}><summary>Set the scene</summary>${controls}${find}</details>`;
  }
  if (style === 'urban') {
    const dispatch = `<div class="filter-panel urban-filters">${select('time', 'Time', time)}${select('budget', 'Budget', budget)}${choices('mood', 'Mood', mood)}</div>`;
    return cover + `<div class="discover-actions">${find}<div class="secondary">${action('surprise', 'Surprise me ↗')}</div></div>` + status + resume + dispatch;
  }
  return cover + `<div class="discover-actions">${surprise}${action('filters', count ? `Filters · ${count}` : 'Filters', 'adjust')}</div>` + status + resume +
    `<dialog id="filters" class="filter-panel" aria-labelledby="filters-title"><div class="dialog-head"><h2 id="filters-title">Make it yours</h2>${action('close', 'Done')}</div>${controls}${find}</dialog>`;
}

function reveal() {
  const quest = current;
  const isSaved = saved.has(quest.id);
  const title = `<small class="eyebrow">${style === 'urban' ? 'Mission / ' : ''}${quest.category}</small><h1>${quest.title}</h1>`;
  const image = art(style, quest.category);
  const mission = `<p class="mission">${quest.description}</p>`;
  const controls = `<div class="actions">${primary('accept', 'Accept quest')}<div class="secondary"><button type="button" data-action="save" aria-pressed="${isSaved}">${isSaved ? '✓ Saved' : 'Save for later'}</button>${action('skip', style === 'urban' ? 'Next mission ↗' : 'Skip quest')}</div></div>`;
  const layout = {
    editorial: image + title + mission + meta(quest) + controls,
    urban: `<div class="ticket-head">${title}</div>${image}<div class="ticket-body">${meta(quest)}${mission}${controls}</div>`,
    discovery: `${image}<div class="sheet">${title}${meta(quest)}${mission}${controls}</div>`
  };
  return `<section class="reveal">${layout[style]}</section>
    <dialog id="replace" aria-labelledby="replace-title"><h2 id="replace-title">Replace your active quest?</h2><p>Your current quest will end.</p>${primary('replace', 'Replace quest')}${action('close', 'Keep current quest')}</dialog>`;
}

function extension(preview) {
  const sample = quests[0];
  let content;
  if (screen === 'saved') {
    const list = quests.filter(quest => saved.has(quest.id));
    content = `<h1>${{editorial: 'For another day', urban: 'Saved missions', discovery: 'Saved quests'}[style]}</h1>` +
      (list.length ? list.map(quest => `<article class="entry"><small>${quest.category}</small><h2>${quest.title}</h2>${meta(quest)}<div class="secondary">${action('view:' + quest.id, 'View quest')}${action('remove:' + quest.id, 'Remove')}</div></article>`).join('')
        : preview ? `<article class="entry">${art(style, sample.category)}<small>Example saved quest</small><h2>${sample.title}</h2>${meta(sample)}</article>`
        : '<p>Save a quest to find it here.</p>');
  } else if (screen === 'active') {
    const quest = active || (preview ? sample : null);
    content = quest ? `<small class="eyebrow">In progress</small><h1>${quest.title}</h1>${art(style, quest.category)}<p class="mission">${quest.description}</p>${active ? primary('complete', 'Complete quest') : ''}`
      : '<h1>Active quest</h1><p>Accept a quest to begin.</p>';
  } else if (screen === 'completion') {
    const quest = completion || (preview ? sample : null);
    content = quest ? `<div class="completion">${art(style, quest.category)}<small class="eyebrow">Quest complete</small><h1>${{editorial: 'Time well spent.', urban: 'Mission done.', discovery: 'You made it.'}[style]}</h1><p>${quest.title}</p></div>${primary('log', 'See quest log')}`
      : '<h1>Quest completion</h1><p>Complete your active quest to see it here.</p>';
  } else {
    const list = log.length ? log : preview ? [{quest: sample, date: new Date(2026, 11, 4)}] : [];
    content = `<h1>${{editorial: 'The good days', urban: 'Quest archive', discovery: 'Quest log'}[style]}</h1>`;
    let month = '';
    for (const {quest, date} of list) {
      const group = date.toLocaleDateString('en-GB', {month: 'long', year: 'numeric'});
      if (group !== month) content += `<small class="preview-label">${group}</small>`;
      month = group;
      content += `<article class="entry"><small>${date.toLocaleDateString('en-GB', {day: 'numeric', month: 'short'})}</small><h2>${quest.title}</h2>${meta(quest)}</article>`;
    }
    if (!list.length) content += '<p>Your completed quests will appear here.</p>';
  }
  return `<section class="extension">${preview ? '<small class="preview-label">Screen preview</small>' : ''}${content}</section>`;
}

function show(next, {preview = false, focus = true, notify = true} = {}) {
  screen = next;
  const body = screen === 'discover' ? discover() : screen === 'reveal' ? reveal() : extension(preview);
  app.innerHTML = brand() + `<main>${body}</main><nav aria-label="Sidequest">${[['discover', 'Discover'], ['saved', 'Saved'], ['log', 'Quest log']].map(([id, label]) =>
    `<button type="button" data-action="${id}" ${screen === id ? 'aria-current="page"' : ''}>${label}</button>`).join('')}</nav>`;
  if (screen === 'discover' && style === 'editorial') {
    const details = app.querySelector('details');
    details.addEventListener('toggle', () => { filterOpen = details.open; });
  }
  window.scrollTo(0, 0);
  const title = app.querySelector('h1');
  if (focus && title) {
    title.tabIndex = -1;
    title.focus({preventScroll: true});
  }
  if (notify && window.parent !== window) window.parent.postMessage({sidequestScreen: screen}, '*');
}

function draw(mode) {
  drawMode = mode;
  const matches = quests.filter(quest =>
    (!filters.time || quest.durationMinutes[1] <= Number(filters.time)) &&
    (!filters.budget || quest.costTier === filters.budget) &&
    (mode === 'surprise' || !filters.mood || quest.moodTags.includes(filters.mood)));
  const eligible = matches.filter(quest => !skipped.has(quest.id) && quest.id !== lastShown);
  if (!eligible.length) {
    notice = matches.length ? 'You’ve seen the available quests for these choices.' : 'No quests match those choices.';
    show('discover');
    return;
  }
  notice = '';
  current = eligible[Math.floor(Math.random() * eligible.length)];
  lastShown = current.id;
  show('reveal');
}

function accept() {
  active = current;
  show('active');
}

app.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button) return;
  if (button.dataset.filter) {
    const key = button.dataset.filter;
    filters[key] = button.dataset.value;
    for (const choice of button.closest('.choices').children) {
      choice.setAttribute('aria-pressed', String(choice === button));
    }
    const adjust = app.querySelector('[data-action="filters"]');
    if (adjust) adjust.textContent = filterCount() ? `Filters · ${filterCount()}` : 'Filters';
    return;
  }
  const [command, id] = button.dataset.action.split(':');
  if (screens.includes(command)) {
    show(command);
    return;
  }
  switch (command) {
    case 'filters': app.querySelector('#filters').showModal(); break;
    case 'close': button.closest('dialog').close(); break;
    case 'find':
    case 'surprise': draw(command); break;
    case 'skip':
      skipped.add(current.id);
      draw(drawMode);
      break;
    case 'reset':
      Object.assign(filters, {time: '', budget: '', mood: ''});
      skipped.clear();
      lastShown = null;
      draw(drawMode);
      break;
    case 'save': {
      const isSaved = !saved.delete(current.id);
      if (isSaved) saved.add(current.id);
      button.setAttribute('aria-pressed', String(isSaved));
      button.textContent = isSaved ? '✓ Saved' : 'Save for later';
      break;
    }
    case 'remove': saved.delete(id); show('saved'); break;
    case 'view':
      current = quests.find(quest => quest.id === id);
      lastShown = current.id;
      show('reveal');
      break;
    case 'accept':
      if (active && active.id !== current.id) app.querySelector('#replace').showModal();
      else accept();
      break;
    case 'replace': accept(); break;
    case 'complete':
      completion = active;
      log.unshift({quest: active, date: new Date()});
      active = null;
      show('completion');
      break;
  }
});

app.addEventListener('change', event => {
  if (event.target.matches('select[data-filter]')) filters[event.target.dataset.filter] = event.target.value;
});

window.addEventListener('message', event => {
  const requested = event.data?.sidequestPreview;
  if (event.source === window.parent && screens.includes(requested)) {
    if (requested === 'reveal') {
      current = quests[0];
      lastShown = current.id;
      drawMode = 'find';
    }
    show(requested, {preview: true, focus: false});
  }
});

show('discover', {focus: false, notify: false});
