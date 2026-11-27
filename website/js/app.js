const $ = id => document.getElementById(id);
const store = {
  get: (k, d) => { try { const v = JSON.parse(localStorage.getItem(k)); return v === null ? d : v; } catch (e) { return d; } },
  set: (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
};
const getJSON = async u => {
  const r = await fetch(u + '?t=' + Date.now(), { cache: 'no-store' });
  if (!r.ok) throw new Error(r.status);
  return r.json();
};

/* Theme toggle (remembered in the browser) */
const root = document.documentElement;
root.dataset.theme = store.get('theme', 'light');
$('theme').onclick = () => {
  root.dataset.theme = root.dataset.theme === 'dark' ? 'light' : 'dark';
  store.set('theme', root.dataset.theme);
};

/* Live clock */
const tick = () => { $('clock').textContent = new Date().toLocaleTimeString(); };
tick();
setInterval(tick, 1000);

/* Toast message */
const toast = t => {
  const e = $('toast');
  e.textContent = t;
  e.classList.add('show');
  setTimeout(() => e.classList.remove('show'), 2500);
};

/* Instance details: written once at boot from the EC2 metadata service */
getJSON('info.json').then(i => {
  $('info').innerHTML = [
    ['Instance ID', i.instance_id], ['Type', i.instance_type],
    ['Zone', i.az], ['Region', i.region], ['AMI', i.ami_id]
  ].map(([k, v]) => `<dt>${k}</dt><dd>${v}</dd>`).join('');
}).catch(() => { $('info').innerHTML = '<dt>Info</dt><dd>unavailable</dd>'; });

/* Live resource usage: refreshed on the server every 5 seconds */
const fmt = s => {
  const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
  return (d ? d + 'd ' : '') + h + 'h ' + m + 'm';
};
const meter = (id, pct, txt) => {
  const b = $(id + 'b');
  b.style.width = Math.min(pct, 100) + '%';
  b.className = pct > 85 ? 'hot' : pct > 60 ? 'warm' : '';
  $(id + 'v').textContent = txt;
};
async function stats() {
  try {
    const s = await getJSON('stats.json');
    meter('load', s.load / s.cpus * 100, s.load + ' (' + s.cpus + ' vCPU)');
    meter('mem', s.mem, s.mem + '%');
    meter('disk', s.disk, s.disk + '%');
    $('uptime').textContent = fmt(s.uptime);
  } catch (e) { /* keep last values */ }
}
stats();
setInterval(stats, 5000);

/* Response time: measures a real request to /health.html */
const pings = [];
async function ping() {
  const t = performance.now();
  try {
    const r = await fetch('health.html?t=' + Date.now(), { cache: 'no-store' });
    if (!r.ok) throw new Error(r.status);
    const ms = Math.round(performance.now() - t);
    $('ms').textContent = ms;
    $('status').textContent = 'Online';
    $('status').className = 'pill ok';
    pings.push(ms);
    if (pings.length > 20) pings.shift();
    const max = Math.max(...pings, 1);
    $('spark').innerHTML = pings.map(v => `<i style="height:${Math.max(8, v / max * 100)}%"></i>`).join('');
  } catch (e) {
    $('status').textContent = 'Offline';
    $('status').className = 'pill bad';
  }
}
$('ping').onclick = ping;
ping();
setInterval(ping, 5000);

/* Task list (saved in the browser) */
let tasks = store.get('tasks', []);
function draw() {
  $('tasks').innerHTML = tasks.map((t, i) =>
    `<li class="${t.done ? 'done' : ''}"><label><input type="checkbox" data-i="${i}" ${t.done ? 'checked' : ''}><span></span></label><button data-d="${i}">&times;</button></li>`
  ).join('');
  $('tasks').querySelectorAll('span').forEach((s, i) => { s.textContent = tasks[i].text; });
  const left = tasks.filter(t => !t.done).length;
  $('taskcount').textContent = tasks.length ? left + ' of ' + tasks.length + ' remaining' : 'No tasks yet.';
  store.set('tasks', tasks);
}
$('tasks').onclick = e => {
  const d = e.target.dataset;
  if (d.d !== undefined) { tasks.splice(+d.d, 1); draw(); }
  else if (d.i !== undefined) { tasks[+d.i].done = e.target.checked; draw(); }
};
const addTask = () => {
  const v = $('taskin').value.trim();
  if (!v) return;
  tasks.push({ text: v, done: false });
  $('taskin').value = '';
  draw();
};
$('taskadd').onclick = addTask;
$('taskin').onkeydown = e => { if (e.key === 'Enter') addTask(); };
draw();

/* VPC subnet calculator */
function calc() {
  const m = $('cidr').value.trim().match(/^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})\/(\d{1,2})$/);
  const out = $('cidrout');
  if (!m || m.slice(1, 5).some(n => n > 255) || m[5] > 32) {
    out.innerHTML = '<dt>Error</dt><dd>Use a format like 10.0.0.0/24</dd>';
    return;
  }
  const p = +m[5];
  const ip = ((+m[1] << 24) | (+m[2] << 16) | (+m[3] << 8) | +m[4]) >>> 0;
  const mask = p ? (0xFFFFFFFF << (32 - p)) >>> 0 : 0;
  const net = (ip & mask) >>> 0;
  const bc = (net | ~mask) >>> 0;
  const total = 2 ** (32 - p);
  const s = n => [n >>> 24, (n >>> 16) & 255, (n >>> 8) & 255, n & 255].join('.');
  out.innerHTML = [
    ['Network', s(net) + '/' + p], ['Netmask', s(mask)], ['Broadcast', s(bc)],
    ['Range', s(net) + ' - ' + s(bc)], ['Total IPs', total.toLocaleString()],
    ['AWS usable (-5)', Math.max(total - 5, 0).toLocaleString()]
  ].map(([k, v]) => `<dt>${k}</dt><dd>${v}</dd>`).join('');
}
$('cidrbtn').onclick = calc;
$('cidr').onkeydown = e => { if (e.key === 'Enter') calc(); };
calc();

/* Contact form (demo only, nothing is sent) */
$('form').onsubmit = e => {
  e.preventDefault();
  toast('Thanks ' + $('n').value + '! (demo form, nothing was sent)');
  e.target.reset();
};
