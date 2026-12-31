// Demo keyboard. It only changes the drawing; it never blocks real input.
const demo = document.getElementById('demo');
const bar = document.getElementById('demo-bar');
const status = document.getElementById('demo-status');
const count = document.getElementById('demo-count');
const buttons = [...document.querySelectorAll('[data-lock]')];
const idle = status.textContent;
let timer;

function setDemo(state, message) {
  clearInterval(timer);
  count.textContent = '';
  demo.dataset.state = state;
  status.textContent = message || idle;
  buttons.forEach((b) => {
    const on = b.dataset.lock === state;
    b.setAttribute('aria-pressed', on);
    b.textContent = on ? 'Unlock' : b.dataset.label;
  });
}

buttons.forEach((b) => {
  b.dataset.label = b.textContent;
  b.addEventListener('click', () => {
    const mode = b.dataset.lock;
    if (demo.dataset.state === mode) return setDemo('idle', 'Unlocked.');
    if (mode === 'keys') return setDemo(mode, 'Keyboard locked. The trackpad still works.');
    setDemo(mode, 'Keyboard and trackpad locked. A 15 second demo timer is running.');
    let left = 15;
    count.textContent = left + 's';
    timer = setInterval(() => {
      left -= 1;
      if (left > 0) count.textContent = left + 's';
      else setDemo('idle', 'Time is up. Input is back.');
    }, 1000);
  });
});
bar.hidden = false;

// Copy buttons
if (navigator.clipboard) {
  document.querySelectorAll('[data-copy]').forEach((button) => {
    const label = button.firstChild;
    button.hidden = false;
    button.addEventListener('click', async () => {
      try {
        await navigator.clipboard.writeText(document.getElementById(button.dataset.copy).textContent);
        label.textContent = 'Copied';
      } catch {
        label.textContent = 'Failed';
      }
      setTimeout(() => { label.textContent = 'Copy'; }, 2000);
    });
  });
}

// GitHub numbers. The section stays hidden if the API fails.
const API = 'https://api.github.com/repos/adhamhaithameid/KeepClean';

async function get(url) {
  const res = await fetch(url);
  if (!res.ok) throw new Error(res.status);
  return res.json();
}

function show(id, value) {
  if (!value) return;
  const row = document.getElementById(id);
  row.querySelector('strong').textContent = value.toLocaleString('en');
  row.hidden = false;
  document.getElementById('stats').hidden = false;
}

get(API).then((repo) => show('stat-stars', repo.stargazers_count)).catch(() => {});

// ponytail: first 100 releases only; paginate if there are ever more
get(API + '/releases?per_page=100')
  .then((releases) => {
    const assets = releases.flatMap((r) => r.assets).filter((a) => /\.(dmg|pkg|zip)$/.test(a.name));
    show('stat-downloads', assets.reduce((sum, a) => sum + a.download_count, 0));
  })
  .catch(() => {});
