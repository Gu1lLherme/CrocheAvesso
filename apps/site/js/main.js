import { CONFIG } from './config.js';
import { getOffers, getEvents, getYarnOptions } from './content.js';
import { brl, esc } from './format.js';

const $ = (sel) => document.querySelector(sel);
const appUrl = (path) => `${CONFIG.APP_URL}${path}`;

function renderOffers(items) {
  $('#offers').innerHTML = items.map((o) => `
    <article class="card">
      <div class="card__media" role="img" aria-label="${esc(o.name)}"></div>
      <div class="card__body">
        ${o.compareAtCents ? '<span class="badge badge--sale">Oferta</span>' : ''}
        <h3 style="font-size:var(--fs-lg);margin:var(--s-2) 0">${esc(o.name)}</h3>
        <p class="price">${brl(o.priceCents)}${o.compareAtCents ? `<s>${brl(o.compareAtCents)}</s>` : ''}</p>
        <a class="btn btn--secondary" href="${appUrl('/loja/' + encodeURIComponent(o.slug))}">Ver produto</a>
      </div>
    </article>`).join('');
}

function renderEvents(items) {
  const fmt = new Intl.DateTimeFormat('pt-BR', { day: '2-digit', month: 'short' });
  $('#events').innerHTML = items.map((e) => {
    const [d, m] = fmt.format(new Date(`${e.startsAt}T12:00:00`)).replace('.', '').split(' de ');
    return `<li><div class="date"><b>${esc(d)}</b>${esc(m ?? '')}</div>
      <div><h3 style="font-size:var(--fs-lg);margin:0">${esc(e.title)}</h3><p style="margin:0;color:var(--text-muted)">${esc(e.place)}</p></div></li>`;
  }).join('');
}

function renderYarns(options) {
  $('#yarn-chips').innerHTML = options.map((y) =>
    `<label class="chip"><input type="checkbox" name="yarn" value="${esc(y)}"><span>${esc(y)}</span></label>`).join('');
}

function setupForm() {
  const form = $('#custom-form');
  form.addEventListener('submit', (ev) => {
    ev.preventDefault();
    const data = new FormData(form);
    const errors = {
      piece: data.get('piece') ? '' : 'Escolha o tipo de peça.',
      desc: String(data.get('desc')).trim().length >= 10 ? '' : 'Conte um pouco mais (mínimo 10 caracteres).',
    };
    for (const [k, msg] of Object.entries(errors)) {
      $(`#${k}-err`).textContent = msg;
      form.elements[k].setAttribute('aria-invalid', msg ? 'true' : 'false');
    }
    if (Object.values(errors).some(Boolean)) return;
    // O rascunho segue para o app, que exige login e grava em customRequests.
    const clean = (v, max) => String(v ?? '').replace(/\p{Cc}/gu, ' ').trim().slice(0, max);
    const draft = { piece: clean(data.get('piece'), 40), yarn: data.getAll('yarn').map((y) => clean(y, 40)).slice(0, 10), size: clean(data.get('size'), 60), desc: clean(data.get('desc'), 2000) };
    localStorage.setItem('avesso:custom-draft', JSON.stringify(draft));
    location.href = appUrl('/encomenda/nova');
  });
}

function setup() {
  document.querySelectorAll('[data-app-link]').forEach((a) => { a.href = appUrl(a.dataset.appLink); });
  $('#wa-link').href = CONFIG.WHATSAPP;
  $('#ig-link').href = CONFIG.INSTAGRAM;
  $('#year').textContent = new Date().getFullYear();
  setupForm();
}

setup();
Promise.all([getOffers(), getEvents(), getYarnOptions()]).then(([o, e, y]) => {
  renderOffers(o); renderEvents(e); renderYarns(y);
});
if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js');
