// Read-only: prints App Review states. Sends GET requests only.
// The repo is public, so reviewer notes and sign-in details are never printed.
import { createPrivateKey, sign } from 'node:crypto';
const APP = '6831456886', SUBMISSION = '776d8555-da84-4912-9c09-7048d2f2bdd6';
const { KEY_ID, ISSUER_ID, PRIVATE_KEY } = process.env;
const b = o => Buffer.from(JSON.stringify(o)).toString('base64url');
const now = Math.floor(Date.now() / 1000);
const body = `${b({ alg: 'ES256', kid: KEY_ID.trim(), typ: 'JWT' })}.${b({ iss: ISSUER_ID.trim(), iat: now, exp: now + 900, aud: 'appstoreconnect-v1' })}`;
const jwt = `${body}.${sign('sha256', Buffer.from(body), { key: createPrivateKey(PRIVATE_KEY), dsaEncoding: 'ieee-p1363' }).toString('base64url')}`;
async function get(path) {
  const r = await fetch(`https://api.appstoreconnect.apple.com/v1/${path}`, { headers: { Authorization: `Bearer ${jwt}` }, signal: AbortSignal.timeout(60e3) });
  const j = await r.json();
  if (!r.ok) throw new Error(`${path.split('?')[0]} -> ${r.status} ${(j.errors ?? []).map(e => e.code).join()}`);
  return j;
}
async function step(name, f) { try { await f(); } catch (e) { console.log(name, 'problem:', e.message); process.exitCode = 1; } }
await step('versions', async () => {
  for (const v of (await get(`apps/${APP}/appStoreVersions?limit=5`)).data) {
    console.log('version', v.attributes.platform, v.attributes.versionString, v.attributes.appStoreState);
    if (v.attributes.versionString !== '1.1.0') continue;
    console.log('  build', (await get(`appStoreVersions/${v.id}/build`)).data?.attributes.version);
    const d = (await get(`appStoreVersions/${v.id}/appStoreReviewDetail`)).data.attributes;
    const n = d.notes ?? '';
    console.log('  demo required', d.demoAccountRequired, '| name set', !!d.demoAccountName, '| password set', !!d.demoAccountPassword,
      '| notes length', n.length, '| mentions Setcraft Pro', /setcraft pro/i.test(n), '| mentions Settings', /settings/i.test(n));
  }
});
await step('submissions', async () => {
  for (const s of (await get(`reviewSubmissions?filter[app]=${APP}&limit=10`)).data)
    console.log('submission', s.id === SUBMISSION ? 'current' : 'other', s.attributes.platform, s.attributes.state, s.attributes.submittedDate);
  const items = await get(`reviewSubmissions/${SUBMISSION}/items?limit=50`);
  for (const i of items.data) console.log('  item', i.attributes.state, Object.entries(i.relationships ?? {}).filter(([, r]) => r.data).map(([k]) => k).join() || 'type not reported');
});
await step('subscriptions', async () => {
  for (const g of (await get(`apps/${APP}/subscriptionGroups?limit=20`)).data)
    for (const s of (await get(`subscriptionGroups/${g.id}/subscriptions?limit=50`)).data)
      console.log('subscription', s.attributes.productId, s.attributes.subscriptionPeriod, s.attributes.state);
});
