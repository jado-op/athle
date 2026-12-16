import crypto from 'node:crypto';

/**
 * A read-only App Store Connect client for the admin (money and builds pages). Optional: without
 * ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY on the server, `createAsc` returns null and the pages say so.
 */
export function ascConfig(env = process.env) {
  const key = env.ASC_PRIVATE_KEY?.replace(/\\n/g, '\n');
  if (!env.ASC_KEY_ID || !env.ASC_ISSUER_ID || !key) return null;
  return { keyId: env.ASC_KEY_ID, issuer: env.ASC_ISSUER_ID, key, vendor: env.ASC_VENDOR_NUMBER || null, bundleId: env.APPLE_BUNDLE_ID || 'com.studentathlete.app' };
}

function token(cfg, nowMs) {
  const b64 = (x) => Buffer.from(JSON.stringify(x)).toString('base64url');
  const iat = Math.floor(nowMs / 1000);
  const input = `${b64({ alg: 'ES256', kid: cfg.keyId, typ: 'JWT' })}.${b64({ iss: cfg.issuer, iat, exp: iat + 15 * 60, aud: 'appstoreconnect-v1' })}`;
  // ES256 for Apple must be the raw r||s form, not DER.
  const sig = crypto.sign('sha256', Buffer.from(input), { key: crypto.createPrivateKey(cfg.key), dsaEncoding: 'ieee-p1363' });
  return `${input}.${sig.toString('base64url')}`;
}

export function createAsc({ env = process.env, now = () => Date.now(), fetchImpl = fetch } = {}) {
  const cfg = ascConfig(env);
  if (!cfg) return null;
  let appId = null;

  async function get(path, accept = 'application/json') {
    const res = await fetchImpl(`https://api.appstoreconnect.apple.com${path}`, { headers: { authorization: `Bearer ${token(cfg, now())}`, accept } });
    if (res.status === 404) return null;
    if (!res.ok) throw new Error(`asc ${res.status} ${path.split('?')[0]}`);
    return accept === 'application/json' ? res.json() : Buffer.from(await res.arrayBuffer());
  }

  async function app() {
    if (appId) return appId;
    const apps = await get(`/v1/apps?filter[bundleId]=${encodeURIComponent(cfg.bundleId)}&limit=5`);
    appId = apps?.data?.find((a) => a.attributes?.bundleId === cfg.bundleId)?.id ?? null;
    return appId;
  }

  return { cfg, get, app };
}
