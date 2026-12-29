// Loads ATHLE's own planner (the app's Swift rules, compiled for the browser) and lets the page ask it.
// Nothing leaves the page: the engine runs here, with made-up athletes only.
export function wasi(getMemory, log = () => {}) {
  const view = () => new DataView(getMemory().buffer);
  const none = () => 52; // "not supported": the engine keeps everything in memory
  const f = {
    args_get: () => 0, environ_get: () => 0,
    args_sizes_get: (a, b) => { view().setUint32(a, 0, true); view().setUint32(b, 0, true); return 0; },
    environ_sizes_get: (a, b) => { view().setUint32(a, 0, true); view().setUint32(b, 0, true); return 0; },
    clock_res_get: (_, p) => { view().setBigUint64(p, 1000000n, true); return 0; },
    clock_time_get: (_, __, p) => { view().setBigUint64(p, BigInt(Date.now()) * 1000000n, true); return 0; },
    random_get: (p, n) => { const m = new Uint8Array(getMemory().buffer, p, n); for (let i = 0; i < n; i += 65536) crypto.getRandomValues(m.subarray(i, Math.min(n, i + 65536))); return 0; },
    fd_write: (fd, iov, n, out) => {
      const v = view(); let total = 0, text = '';
      for (let i = 0; i < n; i++) {
        const p = v.getUint32(iov + i * 8, true), l = v.getUint32(iov + i * 8 + 4, true);
        text += new TextDecoder().decode(new Uint8Array(getMemory().buffer, p, l).slice()); total += l;
      }
      v.setUint32(out, total, true); if (text.trim()) log(text.trim()); return 0;
    },
    fd_prestat_get: () => 8, fd_close: () => 0, fd_fdstat_get: () => 8,
    proc_exit: (c) => { throw new Error('engine stopped ' + c); },
  };
  return new Proxy(f, { get: (t, k) => t[k] || none, has: () => true });
}

export async function start(module, log) {
  let ex;
  const names = WebAssembly.Module.imports(module);
  const shim = wasi(() => ex.memory, log), imports = {};
  for (const i of names) (imports[i.module] ??= {})[i.name] = shim[i.name];
  ex = (await WebAssembly.instantiate(module, imports)).exports;
  ex._initialize?.();
  const enc = new TextEncoder(), dec = new TextDecoder();
  function put(bytes) { const p = ex.athle_alloc(bytes.length); new Uint8Array(ex.memory.buffer, p, bytes.length).set(bytes); return p; }
  function call(name, body) {
    const n = enc.encode(name), b = body instanceof Uint8Array ? body : enc.encode(JSON.stringify(body ?? {}));
    const np = put(n), bp = put(b), len = ex.athle_call(np, n.length, bp, b.length);
    ex.athle_free(np); ex.athle_free(bp);
    const out = ex.athle_alloc(len); ex.athle_read(out);
    const text = dec.decode(new Uint8Array(ex.memory.buffer, out, len).slice()); ex.athle_free(out);
    return JSON.parse(text);
  }
  function pack(name, bytes) {
    const head = enc.encode(JSON.stringify({ name }) + '\n'), all = new Uint8Array(head.length + bytes.length);
    all.set(head); all.set(bytes, head.length); return call('pack', all);
  }
  return { call, pack };
}
