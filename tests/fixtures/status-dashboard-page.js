// Runs the dashboard page's script over the example with a stub DOM and a fixed clock,
// and checks the texts it writes. Usage: node status-dashboard-page.js <status-dashboard folder>
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert');
const folder = process.argv[2], read = f => fs.readFileSync(path.join(folder, f), 'utf8');
const script = read('index.html').match(/<script>\n([\s\S]*?)<\/script>/)[1];
const NOW = Date.parse('2030-01-31T14:05:00Z');

async function render({ change = () => {}, texts = {}, activity = { updatedAt: '2030-01-31T14:00:00Z', branch: 'develop', hours: {} }, now = NOW } = {}) {
  const status = JSON.parse(read('status.example.json')), elements = {};
  change(status);
  const element = () => ({ innerHTML: '', textContent: '', hidden: true, addEventListener() {}, querySelector: element, querySelectorAll: () => [] });
  const files = { 'status.json': status, 'strings.json': { ...JSON.parse(read('strings.en.json')), ...texts }, 'activity.json': activity };
  class Clock extends Date { constructor(...a) { super(...(a.length ? a : [now])) } static now() { return now } }
  vm.runInNewContext(script, {
    Date: Clock, Intl, setInterval() {}, clearInterval() {},
    fetch: async f => ({ ok: true, json: async () => JSON.parse(JSON.stringify(files[f])) }),
    document: { getElementById: id => elements[id] ??= element(), querySelectorAll: () => [], addEventListener() {}, documentElement: {} },
  });
  await new Promise(done => setTimeout(done, 20));
  assert.equal(elements.err.hidden, true, elements.err.textContent);
  const plain = html => html.replace(/<[^>]*>/g, ' ').replace(/&#39;/g, "'").replace(/[\u2060]/g, '').replace(/\u00a0/g, ' ').replace(/\s+/g, ' ');
  return { raw: id => elements[id].innerHTML, hidden: id => elements[id]?.hidden ?? true, text: id => elements[id].textContent || plain(elements[id].innerHTML) };
}
const has = (text, ...parts) => parts.forEach(p => assert.ok(text.includes(p), `"${p}" is not in: ${text.slice(0, 1500)}`));
const hours = rows => Object.fromEntries(rows.map(([hour, row]) => [new Date(Date.UTC(2030, 0, 31, hour)).toISOString().replace('.000', ''), row]));

(async () => {
  let p = await render();
  has(p.text('title'), '3.5 hours left for 2 epics of 3');
  has(p.text('lead'), 'Thursday, January 31, ~18:00');
  has(p.text('when'), 'Updated at 14:00, 5 min ago');
  has(p.text('stats'), 'agents working now 3 ', 'blockers open 1 found in all: 3', 'commits in all 25+ ', 'decisions without you 2+ ');
  has(p.text('you'), 'Needed from you now', 'Needed later: 1');
  has(p.text('body'), '2–3 h left', 'Thu, Jan 31, 16:00–17:00', '1 blocker ', '1 of 5 steps done', '1 more epic merges after it', 'Waits for you',
    "This epic's data is from 12:30", 'Only the mockup, ready by:', '30–60 min left', 'running for 40 min', 'took 1.5 h', 'Merges after “Export of foos”.');
  assert.ok(p.hidden('stale') && p.hidden('act') && p.hidden('review'));

  // Another day, a half-hour zone, and an estimate shorter than the rounding.
  p = await render({ change: s => { s.timeZone = 'Asia/Kolkata'; s.hoursLeft = 34; s.epics[0].left = [20, 34] } });
  has(p.text('lead'), 'Saturday, February 2, ~06:00');
  has(p.text('body'), 'Fri, Feb 1, 16:00 – Sat, Feb 2, 06:00', 'Fri 12:00');
  p = await render({ change: s => { s.updatedAt = '2030-01-31T14:10:00Z'; s.hoursLeft = 0.25; s.epics = s.epics.slice(2, 3); delete s.epics[0].scope } });
  has(p.text('lead'), '~15:00'); has(p.text('title'), '0.25 hours left for all the work');

  // The language's own plurals, chosen by the number and not by its text.
  p = await render({ change: s => { s.language = 'pl' }, texts: { hour: { one: '{n} JEDEN', few: '{n} KILKA', many: '{n} WIELE', other: '{n} INNE' } } });
  has(p.text('body'), '2–3 KILKA', '1,5 INNE', '1 JEDEN');

  // Unknown finish, nothing left, an old page.
  p = await render({ change: s => { s.hoursLeft = null } });
  has(p.text('title'), 'The finish time is not known yet');
  p = await render({ change: s => { s.epics = s.epics.slice(3) }, now: NOW + 864e5 });
  has(p.text('title'), 'All work is done'); assert.ok(p.hidden('stale') && p.hidden('stats'));
  p = await render({ now: NOW + 90 * 6e4 }); assert.ok(!p.hidden('stale')); has(p.text('stale'), 'This data is 1 h old');
  p = await render({ now: NOW + 90 * 6e4, change: s => { s.updateEveryHours = 2 } }); assert.ok(p.hidden('stale'));

  // Data never becomes markup, and an epic's id never hides a part of the page.
  const evil = '<img src=x onerror=alert(1)>';
  p = await render({ change: s => {
    const put = o => Object.keys(o).forEach(k => { if (typeof o[k] === 'object' && o[k]) put(o[k]); else if (!['language', 'timeZone', 'updatedAt', 'sourceAt', 'state', 'id', 'after', 'when'].includes(k) && typeof o[k] === 'string') o[k] = evil });
    put(s); s.epics[0].steps[0].rounds = evil; s.epics[0].id = 'act';
  } });
  for (const id of ['body', 'you', 'lead', 'stats']) assert.ok(!p.raw(id).includes('<img'), `${id} holds raw data`);
  has(p.raw('body'), 'id="epic-act"', 'id="act"');

  // Charts, decisions to review, and how far the finish moved: only epics known at both times.
  const at = h => `2030-01-31T${h}:00:00Z`;
  const activity = { updatedAt: at(14), branch: 'develop', unmerged: { commits: 2, oldest: at('04') }, review: [{ label: 'app', count: 2, url: 'https://example.com' }, { label: 'server', count: 0, url: '' }],
    hours: hours([[11, { at: at(11), commits: 4, prs: 0, agents: 2, left: { export: 3, gone: 50, search: 80 } }], [12, { at: at(12), commits: 0, prs: 1, agents: 5, left: { export: 3 } }], [13, {}], [14, { at: at(14), commits: 1, prs: 0, agents: '3+', left: { export: 4, import: 90, search: 1 } }]]) };
  p = await render({ activity });
  has(p.text('review'), '2 decisions made without you'); assert.ok(!p.text('review').includes('server'));
  assert.equal(p.text('moved'), 'In 3 h the finish of the same epics moved 4 h later.');
  has(p.text('act'), '3+ at the last update, most in 24 hours: 5, data for 3 h of 4', '5 in 24 hours, data for 3 h of 4', 'Merged into develop', '2 commits wait for a merge, the oldest 10 h old', 'Thu, Jan 31, 13:00–14:00 – ');
  assert.ok(!p.text('act').includes('Open blockers'), 'a chart without three points');
})().catch(error => { console.error(error.message ?? error); process.exit(1) });
