// Puts the steps to Setcraft Pro first in the reviewer notes, then resubmits 1.1.0 (build 33).
// The repo is public, so reviewer notes and sign-in details are never printed.
import { createPrivateKey, sign } from 'node:crypto';
const APP = '6831456886', SUBMISSION = '776d8555-da84-4912-9c09-7048d2f2bdd6';
const { KEY_ID, ISSUER_ID, PRIVATE_KEY } = process.env;
const b = o => Buffer.from(JSON.stringify(o)).toString('base64url');
const now = Math.floor(Date.now() / 1000);
const body = `${b({ alg: 'ES256', kid: KEY_ID.trim(), typ: 'JWT' })}.${b({ iss: ISSUER_ID.trim(), iat: now, exp: now + 900, aud: 'appstoreconnect-v1' })}`;
const jwt = `${body}.${sign('sha256', Buffer.from(body), { key: createPrivateKey(PRIVATE_KEY), dsaEncoding: 'ieee-p1363' }).toString('base64url')}`;
async function call(path, method = 'GET', data) {
  const r = await fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, { method, signal: AbortSignal.timeout(60e3),
    headers: { Authorization: `Bearer ${jwt}`, 'Content-Type': 'application/json' }, body: data && JSON.stringify({ data }) });
  const text = await r.text(), j = text ? JSON.parse(text) : {};
  if (!r.ok) throw new Error(`${method} ${path.split('?')[0]} -> ${r.status} ${(j.errors ?? []).map(e => e.code).join()}`);
  return j;
}
const STEPS = `WHERE TO FIND THE IN-APP PURCHASES (Setcraft Pro, monthly and yearly)
1. Sign in with the demo account given in App Review Information.
2. If the "Setcraft Pro" screen opens after sign-in, both plans are on it. To look around first, tap "Continue free".
3. At any time: on the Today tab, tap the profile picture at the top right to open Settings. Under "Preferences", tap "Setcraft Pro". Both plans and their prices are shown there.

`;
const v = (await call(`apps/${APP}/appStoreVersions?filter[versionString]=1.1.0&filter[platform]=IOS`)).data[0];
const build = (await call(`appStoreVersions/${v.id}/build`)).data?.attributes.version;
const sub = async () => (await call(`reviewSubmissions/${SUBMISSION}`)).data.attributes.state;
const items = async () => call(`reviewSubmissions/${SUBMISSION}/items?include=appStoreVersion,appEvent,appCustomProductPageVersion&limit=50`);
const list = await items();
for (const i of list.data) console.log('item', i.attributes.state, Object.entries(i.relationships ?? {}).filter(([, r]) => r.data).map(([k]) => k).join() || 'other type');
const item = list.data.find(i => i.relationships?.appStoreVersion?.data?.id === v.id);
const before = await sub();
console.log('before', v.attributes.appStoreState, before, 'build', build);
if (build !== '33' || before !== 'UNRESOLVED_ISSUES' || item?.attributes.state !== 'REJECTED') throw new Error('not in the expected state, nothing changed');
const d = (await call(`appStoreVersions/${v.id}/appStoreReviewDetail`)).data;
const old = d.attributes.notes ?? '';
if (!old.startsWith(STEPS)) {
  const notes = STEPS + old;
  if (notes.length > 4000) throw new Error(`notes too long: ${notes.length}, nothing changed`);
  await call(`appStoreReviewDetails/${d.id}`, 'PATCH', { type: 'appStoreReviewDetails', id: d.id, attributes: { notes } });
}
const saved = (await call(`appStoreVersions/${v.id}/appStoreReviewDetail`)).data.attributes.notes ?? '';
console.log('notes saved', saved.startsWith(STEPS.trim()), 'length', saved.length);
if (!saved.startsWith(STEPS.trim())) throw new Error('notes were not saved, not submitting');
await call(`reviewSubmissionItems/${item.id}`, 'PATCH', { type: 'reviewSubmissionItems', id: item.id, attributes: { resolved: true } });
await call(`reviewSubmissions/${SUBMISSION}`, 'PATCH', { type: 'reviewSubmissions', id: SUBMISSION, attributes: { submitted: true } });
let after;
for (let n = 0; n < 8; n++) {
  after = await sub();
  if (['WAITING_FOR_REVIEW', 'IN_REVIEW'].includes(after)) break;
  await new Promise(r => setTimeout(r, 5000));
}
console.log('after', after);
if (!['WAITING_FOR_REVIEW', 'IN_REVIEW'].includes(after)) process.exitCode = 1;
