// Resubmits SetCraft 1.1.0 to App Review once the new build is processed.
// The repo is public, so this prints build numbers and states only.
import { createPrivateKey, sign } from 'node:crypto';
import { appendFileSync } from 'node:fs';

const APP = '6831456886', VERSION = '1.1.0', MIN_BUILD = 32;
const SUBMISSION = '776d8555-da84-4912-9c09-7048d2f2bdd6';
const RUNS = [51115825081, 51122337992]; // TestFlight builds 32 and 33
const REPO = 'VamsiKrishna0101/FIT-AI';
const { MODE, KEY_ID, ISSUER_ID, PRIVATE_KEY, GH_TOKEN, LAST } = process.env;
const until = Date.now() + Number(process.env.MINUTES) * 60e3;
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);
const sleep = ms => new Promise(r => setTimeout(r, ms));
const done = v => appendFileSync(process.env.GITHUB_OUTPUT, `done=${v}\n`);

function token() {
  const b = o => Buffer.from(JSON.stringify(o)).toString('base64url');
  const now = Math.floor(Date.now() / 1000);
  const body = `${b({ alg: 'ES256', kid: KEY_ID.trim(), typ: 'JWT' })}.${b({
    iss: ISSUER_ID.trim(), iat: now, exp: now + 900, aud: 'appstoreconnect-v1' })}`;
  const key = createPrivateKey(PRIVATE_KEY);
  return `${body}.${sign('sha256', Buffer.from(body), { key, dsaEncoding: 'ieee-p1363' }).toString('base64url')}`;
}

async function call(url, auth, method = 'GET', body) {
  const r = await fetch(url, { method, signal: AbortSignal.timeout(60e3),
    headers: { Authorization: `Bearer ${auth}`, 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body) });
  const text = await r.text();
  if (!r.ok) {
    let why = '';
    try { why = JSON.parse(text).errors.map(e => `${e.code}: ${e.detail}`).join(' | '); } catch {}
    throw new Error(`${method} ${new URL(url).pathname} -> ${r.status} ${why}`);
  }
  return text ? JSON.parse(text) : {};
}
const apple = (path, method, body) => call(`https://api.appstoreconnect.apple.com/v1/${path}`, token(), method, body);
const github = (path, method) => call(`https://api.github.com/repos/${REPO}/${path}`, GH_TOKEN, method);

async function state() {
  const v = (await apple(`apps/${APP}/appStoreVersions?filter[versionString]=${VERSION}&filter[platform]=IOS`)).data[0];
  const s = (await apple(`reviewSubmissions/${SUBMISSION}`)).data;
  const items = await apple(`reviewSubmissions/${SUBMISSION}/items?include=appStoreVersion&limit=50`);
  const item = items.data.find(i => i.relationships?.appStoreVersion?.data?.id === v.id);
  return { v, item, count: items.data.length, sub: s.attributes.state };
}

async function newBuild() {
  const { data } = await apple(`builds?filter[app]=${APP}&filter[preReleaseVersion.version]=${VERSION}` +
    `&filter[preReleaseVersion.platform]=IOS&sort=-uploadedDate&limit=10`);
  return data.filter(b => Number(b.attributes.version) >= MIN_BUILD && !b.attributes.expired);
}

// GitHub gives up on a run when no Mac is free. Start only those runs again;
// a run that really built and failed is left alone.
async function restartStuck() {
  for (const id of RUNS) {
    const run = await github(`actions/runs/${id}`);
    log(`mac build ${run.run_number}: ${run.status} ${run.conclusion ?? ''} (try ${run.run_attempt})`);
    if (run.status !== 'completed' || run.conclusion === 'success' || run.run_attempt >= 40) continue;
    const { jobs } = await github(`actions/runs/${id}/jobs`);
    if (jobs.some(j => j.steps?.length)) { log('  it started and failed, not repeating'); continue; }
    await github(`actions/runs/${id}/rerun`, 'POST');
    log('  never got a Mac, started again');
  }
}

async function notes(v, number) {
  const d = (await apple(`appStoreVersions/${v.id}/appStoreReviewDetail`)).data;
  const text = d.attributes.notes ?? '';
  if (!/BUILD \d+:/.test(text)) throw new Error('reviewer notes do not look as expected');
  await apple(`appStoreReviewDetails/${d.id}`, 'PATCH', { data: { type: 'appStoreReviewDetails', id: d.id,
    attributes: { notes: number ? text.replace(/BUILD \d+:/, `BUILD ${number}:`) : text } } });
}

async function submit(s, build) {
  const number = build.attributes.version;
  if (!s.item) throw new Error('1.1.0 is not in the submission');
  if (s.item.attributes.state === 'REJECTED') {
    await apple(`appStoreVersions/${s.v.id}/relationships/build`, 'PATCH', { data: { type: 'builds', id: build.id } });
    await notes(s.v, number);
    log(`build ${number} attached`);
    await apple(`reviewSubmissionItems/${s.item.id}`, 'PATCH',
      { data: { type: 'reviewSubmissionItems', id: s.item.id, attributes: { resolved: true } } });
    log('1.1.0 marked as fixed');
  }
  const attached = (await apple(`appStoreVersions/${s.v.id}/build`)).data;
  if (Number(attached?.attributes.version) < MIN_BUILD) throw new Error('the new build is not attached');
  await apple(`reviewSubmissions/${SUBMISSION}`, 'PATCH',
    { data: { type: 'reviewSubmissions', id: SUBMISSION, attributes: { submitted: true } } });
}

let failed = 0;
for (;;) {
  try {
    const s = await state();
    log(`1.1.0: ${s.v.attributes.appStoreState}, submission: ${s.sub}, items: ${s.count}, app item: ${s.item?.attributes.state}`);
    if (['WAITING_FOR_REVIEW', 'IN_REVIEW'].includes(s.sub)) { log('SUBMITTED'); done(true); break; }
    if (!['UNRESOLVED_ISSUES', 'READY_FOR_REVIEW'].includes(s.sub)) throw new Error('unexpected submission state');
    const builds = await newBuild();
    for (const b of builds) log(`build ${b.attributes.version} at Apple: ${b.attributes.processingState}`);
    if (MODE === 'check') {
      await notes(s.v);
      log('saving works; check mode, nothing submitted');
      await restartStuck(); done(true); break;
    }
    const ready = builds.find(b => b.attributes.processingState === 'VALID');
    if (ready) await submit(s, ready);
    else if (!builds.some(b => b.attributes.processingState === 'PROCESSING')) await restartStuck();
    failed = 0;
    if (ready) { await sleep(60e3); continue; }
  } catch (e) {
    log('problem:', e.message);
    if (MODE === 'check' || ++failed >= 6) { process.exitCode = 1; break; }
  }
  if (Date.now() > until) { log('time is up'); done(false); if (LAST) process.exitCode = 1; break; }
  await sleep(600e3);
}
