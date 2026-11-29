import { createClient } from "npm:@supabase/supabase-js@2";

const URL_ = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const SUBJECT = "https://jackpro333.github.io/qr-landing/";
const ENDPOINT_OK =
  /^https:\/\/(fcm\.googleapis\.com|android\.googleapis\.com|updates\.push\.services\.mozilla\.com|push\.services\.mozilla\.com|web\.push\.apple\.com|[a-z0-9-]+\.push\.apple\.com|[a-z0-9.-]+\.notify\.windows\.com)\/[!-~]+$/;

const db = createClient(URL_, SERVICE, { auth: { persistSession: false } });
const enc = new TextEncoder();

type Sub = { id: string; endpoint: string; p256dh: string; auth: string };
type Msg = { id: number; kind: string; title: string; body: string; url: string; tag: string; subs: Sub[] };
type Keys = { pub: string; priv: CryptoKey };

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json; charset=utf-8" } });
}

export function b64u(buf: ArrayBuffer | Uint8Array) {
  const b = buf instanceof Uint8Array ? buf : new Uint8Array(buf);
  let s = "";
  for (let i = 0; i < b.length; i++) s += String.fromCharCode(b[i]);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

export function unb64u(s: string) {
  const t = s.replace(/=+$/, "").replace(/-/g, "+").replace(/_/g, "/");
  const p = t + "===".slice((t.length + 3) % 4);
  return Uint8Array.from(atob(p), (c) => c.charCodeAt(0));
}

function concat(...parts: Uint8Array[]) {
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let o = 0;
  for (const p of parts) {
    out.set(p, o);
    o += p.length;
  }
  return out;
}

async function hmac(key: Uint8Array, data: Uint8Array) {
  const k = await crypto.subtle.importKey("raw", key, { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return new Uint8Array(await crypto.subtle.sign("HMAC", k, data));
}

export async function encrypt(p256dh: string, auth: string, payload: Uint8Array) {
  const ua = unb64u(p256dh);
  const secret = unb64u(auth);
  if (ua.length !== 65 || secret.length !== 16) throw new Error("bad_sub_keys");
  const eph = await crypto.subtle.generateKey({ name: "ECDH", namedCurve: "P-256" }, true, ["deriveBits"]);
  const asPub = new Uint8Array(await crypto.subtle.exportKey("raw", eph.publicKey));
  const uaKey = await crypto.subtle.importKey("raw", ua, { name: "ECDH", namedCurve: "P-256" }, false, []);
  const shared = new Uint8Array(await crypto.subtle.deriveBits({ name: "ECDH", public: uaKey }, eph.privateKey, 256));
  const prkKey = await hmac(secret, shared);
  const ikm = await hmac(prkKey, concat(enc.encode("WebPush: info\0"), ua, asPub, new Uint8Array([1])));
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const prk = await hmac(salt, ikm);
  const cek = (await hmac(prk, concat(enc.encode("Content-Encoding: aes128gcm\0"), new Uint8Array([1])))).slice(0, 16);
  const nonce = (await hmac(prk, concat(enc.encode("Content-Encoding: nonce\0"), new Uint8Array([1])))).slice(0, 12);
  const key = await crypto.subtle.importKey("raw", cek, "AES-GCM", false, ["encrypt"]);
  const ct = new Uint8Array(await crypto.subtle.encrypt({ name: "AES-GCM", iv: nonce }, key, concat(payload, new Uint8Array([2]))));
  const head = new Uint8Array(86);
  head.set(salt, 0);
  new DataView(head.buffer).setUint32(16, 4096);
  head[20] = 65;
  head.set(asPub, 21);
  return concat(head, ct);
}

let keyCache: Keys | null = null;

export async function vapid(): Promise<Keys> {
  if (keyCache) return keyCache;
  let { data, error } = await db.rpc("hm_push_vapid");
  if (error) throw new Error(error.message);
  if (!data) {
    const kp = await crypto.subtle.generateKey({ name: "ECDSA", namedCurve: "P-256" }, true, ["sign", "verify"]);
    const pub = b64u(await crypto.subtle.exportKey("raw", kp.publicKey));
    const jwk = await crypto.subtle.exportKey("jwk", kp.privateKey);
    const r = await db.rpc("hm_push_vapid_init", { p_public: pub, p_jwk: jwk });
    if (r.error) throw new Error(r.error.message);
    data = r.data;
  }
  const jwk = { ...data.private_jwk, key_ops: ["sign"], ext: false };
  const priv = await crypto.subtle.importKey("jwk", jwk, { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
  keyCache = { pub: data.public_key, priv };
  return keyCache;
}

const jwtCache = new Map<string, { t: string; exp: number }>();

export async function vapidHeader(endpoint: string, k: Keys) {
  const aud = new URL(endpoint).origin;
  const now = Math.floor(Date.now() / 1000);
  const c = jwtCache.get(aud);
  if (c && c.exp - now > 3600) return `vapid t=${c.t}, k=${k.pub}`;
  const exp = now + 12 * 3600;
  const h = b64u(enc.encode(JSON.stringify({ typ: "JWT", alg: "ES256" })));
  const p = b64u(enc.encode(JSON.stringify({ aud, exp, sub: SUBJECT })));
  const sig = await crypto.subtle.sign({ name: "ECDSA", hash: "SHA-256" }, k.priv, enc.encode(h + "." + p));
  const t = h + "." + p + "." + b64u(sig);
  jwtCache.set(aud, { t, exp });
  return `vapid t=${t}, k=${k.pub}`;
}

async function send(s: Sub, m: Msg, k: Keys) {
  if (!ENDPOINT_OK.test(s.endpoint)) return "gone";
  const body = await encrypt(s.p256dh, s.auth, enc.encode(JSON.stringify({ title: m.title, body: m.body, url: m.url, tag: m.tag })));
  const r = await fetch(s.endpoint, {
    method: "POST",
    headers: {
      Authorization: await vapidHeader(s.endpoint, k),
      "Content-Encoding": "aes128gcm",
      "Content-Type": "application/octet-stream",
      TTL: "86400",
      Urgency: m.kind === "poke" || m.kind === "partner" ? "high" : "normal",
    },
    body,
  });
  try { await r.arrayBuffer(); } catch { }
  if (r.status === 404 || r.status === 410) return "gone";
  return r.ok ? "ok" : "fail";
}

async function tick() {
  const k = await vapid();
  const { data, error } = await db.rpc("hm_push_take", { p_limit: 200 });
  if (error) throw new Error(error.message);
  const msgs = (data ?? []) as Msg[];
  const jobs: [Msg, Sub][] = [];
  for (const m of msgs) for (const s of m.subs ?? []) jobs.push([m, s]);
  const ok: string[] = [], gone: string[] = [], fail: string[] = [];
  let i = 0;
  await Promise.all(Array.from({ length: Math.min(8, jobs.length) }, async () => {
    while (i < jobs.length) {
      const [m, s] = jobs[i++];
      try {
        const r = await send(s, m, k);
        (r === "ok" ? ok : r === "gone" ? gone : fail).push(s.id);
      } catch {
        fail.push(s.id);
      }
    }
  }));
  if (ok.length || gone.length || fail.length) {
    const r = await db.rpc("hm_push_result", { p_ok: ok, p_gone: gone, p_fail: fail });
    if (r.error) throw new Error(r.error.message);
  }
  return { messages: msgs.length, sent: ok.length, gone: gone.length, fail: fail.length };
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ ok: false, code: "METHOD" }, 405);
  let b: { action?: string } = {};
  try { b = await req.json(); } catch { b = {}; }
  try {
    if (b.action === "key") return json({ ok: true, key: (await vapid()).pub });
    if (b.action === "tick") return json({ ok: true, ...(await tick()) });
    return json({ ok: false, code: "BAD_ACTION" }, 400);
  } catch (e) {
    return json({ ok: false, code: "SERVER", message: String((e as Error).message ?? e) }, 500);
  }
});
