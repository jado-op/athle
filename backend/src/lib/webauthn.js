import crypto from 'node:crypto';

// Passkeys (WebAuthn level 2) for the admin panel, without a dependency: registration with attestation
// "none", sign-in with an assertion. Keys: ES256 (-7), RS256 (-257) and EdDSA (-8).

// ---- a minimal CBOR decoder (what authenticator data and attestation objects use) ----
export function cborDecode(buf) {
  let pos = 0;
  const read = (n) => { const out = buf.subarray(pos, pos + n); if (out.length < n) throw new Error('cbor: short'); pos += n; return out; };
  const length = (info) => {
    if (info < 24) return info;
    if (info === 24) return read(1)[0];
    if (info === 25) return read(2).readUInt16BE(0);
    if (info === 26) return read(4).readUInt32BE(0);
    if (info === 27) return Number(read(8).readBigUInt64BE(0));
    throw new Error('cbor: indefinite lengths not supported');
  };
  const item = () => {
    const first = read(1)[0];
    const major = first >> 5; const info = first & 31;
    switch (major) {
      case 0: return length(info);
      case 1: return -1 - length(info);
      case 2: return Buffer.from(read(length(info)));
      case 3: return read(length(info)).toString('utf8');
      case 4: { const n = length(info); return Array.from({ length: n }, item); }
      case 5: {
        const n = length(info); const map = new Map();
        for (let i = 0; i < n; i += 1) { const k = item(); map.set(k, item()); }
        return map;
      }
      case 6: length(info); return item(); // a tag: keep the value
      case 7:
        if (info === 20) return false;
        if (info === 21) return true;
        if (info === 22 || info === 23) return null;
        throw new Error('cbor: unsupported simple value');
      default: throw new Error('cbor: bad major type');
    }
  };
  const value = item();
  return { value, rest: buf.subarray(pos) };
}

const b64u = (b) => Buffer.from(b).toString('base64url');
const fromB64u = (s) => Buffer.from(String(s ?? ''), 'base64url');
const sha256 = (b) => crypto.createHash('sha256').update(b).digest();

export const newChallenge = () => b64u(crypto.randomBytes(32));

/** Authenticator data: rpIdHash, flags, signCount, and on registration the credential id and its COSE key. */
export function parseAuthData(buf) {
  if (buf.length < 37) throw new Error('authData too short');
  const out = {
    rpIdHash: buf.subarray(0, 32),
    flags: buf[32],
    userPresent: Boolean(buf[32] & 0x01),
    userVerified: Boolean(buf[32] & 0x04),
    signCount: buf.readUInt32BE(33),
  };
  if (buf[32] & 0x40) {
    const credLen = buf.readUInt16BE(53);
    out.credentialId = buf.subarray(55, 55 + credLen);
    out.cose = cborDecode(buf.subarray(55 + credLen)).value;
  }
  return out;
}

/** A COSE public key → a JWK node:crypto understands, plus the algorithm. */
export function coseToJwk(cose) {
  const kty = cose.get(1); const alg = cose.get(3);
  if (kty === 2 && alg === -7) {
    return { alg, jwk: { kty: 'EC', crv: 'P-256', x: b64u(cose.get(-2)), y: b64u(cose.get(-3)) } };
  }
  if (kty === 3 && alg === -257) {
    return { alg, jwk: { kty: 'RSA', n: b64u(cose.get(-1)), e: b64u(cose.get(-2)) } };
  }
  if (kty === 1 && alg === -8) {
    return { alg, jwk: { kty: 'OKP', crv: 'Ed25519', x: b64u(cose.get(-2)) } };
  }
  throw new Error('unsupported key type');
}

function checkClientData(clientDataJSON, { type, challenge, origins }) {
  const data = JSON.parse(fromB64u(clientDataJSON).toString('utf8'));
  if (data.type !== type) throw new Error('wrong type');
  if (data.challenge !== challenge) throw new Error('wrong challenge');
  if (!origins.includes(data.origin)) throw new Error('wrong origin');
  return data;
}

/** Registration: returns what to store (credential id, public key JWK, algorithm, sign count). */
export function verifyRegistration({ response, challenge, origins, rpId }) {
  checkClientData(response.clientDataJSON, { type: 'webauthn.create', challenge, origins });
  const att = cborDecode(fromB64u(response.attestationObject)).value;
  const auth = parseAuthData(att.get('authData'));
  if (!auth.rpIdHash.equals(sha256(Buffer.from(rpId)))) throw new Error('wrong rp');
  if (!auth.userPresent) throw new Error('user not present');
  if (!auth.credentialId) throw new Error('no credential');
  const { alg, jwk } = coseToJwk(auth.cose);
  return { credentialId: b64u(auth.credentialId), jwk, alg, signCount: auth.signCount, userVerified: auth.userVerified };
}

/** Sign-in: checks the signature with the stored key; returns the new sign count. */
export function verifyAssertion({ response, challenge, origins, rpId, jwk, alg, signCount }) {
  checkClientData(response.clientDataJSON, { type: 'webauthn.get', challenge, origins });
  const authData = fromB64u(response.authenticatorData);
  const auth = parseAuthData(authData);
  if (!auth.rpIdHash.equals(sha256(Buffer.from(rpId)))) throw new Error('wrong rp');
  if (!auth.userPresent) throw new Error('user not present');
  const signed = Buffer.concat([authData, sha256(fromB64u(response.clientDataJSON))]);
  const key = crypto.createPublicKey({ key: jwk, format: 'jwk' });
  const sig = fromB64u(response.signature);
  const ok = alg === -8
    ? crypto.verify(null, signed, key, sig)
    : crypto.verify('sha256', signed, key, sig); // ES256 signatures arrive DER-encoded, node's default
  if (!ok) throw new Error('bad signature');
  // A counter that doesn't move is normal for synced passkeys (always 0); one that goes back is a cloned key.
  if (auth.signCount !== 0 && signCount !== 0 && auth.signCount <= signCount) throw new Error('counter went back');
  return { signCount: auth.signCount, userVerified: auth.userVerified };
}
