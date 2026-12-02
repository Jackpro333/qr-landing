(() => {
  "use strict";
  const CFG = window.MORI_CONFIG || {};
  const ART = window.MORI_ART || {};
  const ALPHA = "abcdefghjkmnpqrstuvwxyz23456789";

  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));
  function h(tag, props, ...kids) {
    const el = document.createElement(tag);
    if (props) for (const [k, v] of Object.entries(props)) {
      if (v == null || v === false) continue;
      if (k === "class") el.className = v;
      else if (k === "text") el.textContent = v;
      else if (k === "html") el.innerHTML = v;
      else if (k === "style" && typeof v === "object") { for (const [sk, sv] of Object.entries(v)) { if (sk.startsWith("--")) el.style.setProperty(sk, sv); else el.style[sk] = sv; } }
      else if (k.startsWith("on") && typeof v === "function") el.addEventListener(k.slice(2), v);
      else el.setAttribute(k, v === true ? "" : v);
    }
    for (const kid of kids.flat(Infinity)) {
      if (kid == null || kid === false) continue;
      el.append(kid.nodeType ? kid : String(kid));
    }
    return el;
  }
  const store = {
    get(k) { try { return localStorage.getItem(k); } catch { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); return true; } catch { return false; } },
    del(k) { try { localStorage.removeItem(k); } catch {} },
    json(k, d) { try { const v = JSON.parse(localStorage.getItem(k)); return v ?? d; } catch { return d; } },
    put(k, v) { return this.set(k, JSON.stringify(v)); }
  };
  function rid(n = 8) {
    const a = new Uint32Array(n);
    crypto.getRandomValues(a);
    return Array.from(a, x => ALPHA[x % ALPHA.length]).join("");
  }
  const uuid = () => (crypto.randomUUID ? crypto.randomUUID() : rid(8) + "-" + rid(4) + "-" + rid(4) + "-" + rid(12));
  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const params = new URLSearchParams(location.search);
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const josa = (w, a, b) => {
    const s = String(w || ""), c = s.charCodeAt(s.length - 1);
    return s + (c >= 0xac00 && c <= 0xd7a3 && (c - 0xac00) % 28 ? a : b);
  };

  const KST = 9 * 3600e3;
  const dayKey = (d = new Date()) => new Date(+d + KST).toISOString().slice(0, 10);
  function dayNum(fromIso, to = new Date()) {
    if (!fromIso || !/^\d{4}-\d{2}-\d{2}$/.test(fromIso)) return null;
    const a = Date.parse(fromIso + "T00:00:00Z"), b = Date.parse(dayKey(to) + "T00:00:00Z");
    return Math.floor((b - a) / 864e5) + 1;
  }
  function when(iso) {
    if (!iso) return "";
    const d = new Date(iso), k = dayKey(d), today = dayKey(), y = dayKey(new Date(Date.now() - 864e5));
    const hm = d.toLocaleTimeString("ko-KR", { hour: "numeric", minute: "2-digit", timeZone: "Asia/Seoul" });
    if (k === today) return "오늘 " + hm;
    if (k === y) return "어제 " + hm;
    const [yy, mm, dd] = k.split("-").map(Number);
    return (yy === +today.slice(0, 4) ? "" : yy + "년 ") + mm + "월 " + dd + "일";
  }
  const longDate = (iso) => { const [y, m, d] = dayKey(new Date(iso)).split("-").map(Number); return y + "년 " + m + "월 " + d + "일"; };

  const I = (d, extra = "") => `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" ${extra}>${d}</svg>`;
  const ICON = {
    fridge: I('<rect class="fillme" x="5" y="2.5" width="14" height="19" rx="3"/><path d="M5 9.5h14M8.5 5.5v2M8.5 12.5v4"/>'),
    home: I('<path class="fillme" d="M3.5 11 12 4l8.5 7v9a1 1 0 0 1-1 1h-15a1 1 0 0 1-1-1z"/><path d="M9.5 21v-6h5v6"/>'),
    gift: I('<rect class="fillme" x="3.5" y="9" width="17" height="12" rx="2"/><path d="M2.5 9h19M12 9v12M12 9C9 9 7 7.5 7.5 5.5S11 4.5 12 9c1-4.5 4-5.5 4.5-3.5S15 9 12 9"/>'),
    me: I('<path class="fillme" d="M5 21v-1.5A5.5 5.5 0 0 1 10.5 14h3a5.5 5.5 0 0 1 5.5 5.5V21"/><circle class="fillme" cx="12" cy="8" r="4"/>'),
    board: I('<rect class="fillme" x="3" y="3" width="18" height="18" rx="3"/><path d="M7 8h6M7 12h10M7 16h5"/>'),
    chat: I('<path class="fillme" d="M4 5h16v11H9l-5 4z"/>'),
    plus: I('<path d="M12 5v14M5 12h14"/>'),
    back: I('<path d="M15 5l-7 7 7 7"/>'),
    close: I('<path d="M6 6l12 12M18 6 6 18"/>'),
    gear: I('<circle cx="12" cy="12" r="3"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>'),
    heart: I('<path d="M12 20s-7.5-4.6-7.5-10A4.3 4.3 0 0 1 12 7.4 4.3 4.3 0 0 1 19.5 10c0 5.4-7.5 10-7.5 10z" fill="currentColor"/>'),
    lock: I('<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>'),
    camera: I('<path d="M4 8h3l1.5-2.5h7L17 8h3v11H4z"/><circle cx="12" cy="13" r="3.5"/>'),
    download: I('<path d="M12 4v11M7 10.5l5 5 5-5M5 20h14"/>'),
    trash: I('<path d="M5 7h14M10 7V4.5h4V7M7 7l1 13h8l1-13"/>'),
    check: I('<path d="M5 12.5l4.5 4.5L19 7.5"/>'),
    spark: I('<path d="M12 3c.6 4.6 2.4 6.4 7 7-4.6.6-6.4 2.4-7 7-.6-4.6-2.4-6.4-7-7 4.6-.6 6.4-2.4 7-7z" fill="currentColor"/>'),
    print: I('<path d="M7 9V3.5h10V9M7 17H4.5V9h15v8H17"/><rect x="7" y="13.5" width="10" height="7"/>'),
    copy: I('<rect x="8" y="8" width="12" height="12" rx="2"/><path d="M16 8V4H4v12h4"/>'),
    link: I('<path d="M10 14a4 4 0 0 0 5.7 0l3-3a4 4 0 0 0-5.7-5.7l-1 1M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1"/>'),
    flag: I('<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>'),
    search: I('<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>'),
    qr: I('<rect x="3.5" y="3.5" width="6" height="6" rx="1"/><rect x="14.5" y="3.5" width="6" height="6" rx="1"/><rect x="3.5" y="14.5" width="6" height="6" rx="1"/><path d="M14.5 14.5h2v2M20.5 14.5v6h-6M17.5 18h0"/>')
  };

  let toastTimer;
  function toast(msg, icon = "heart") {
    let t = $("#mf-toast");
    if (!t) { t = h("div", { id: "mf-toast", class: "toast", role: "status", "aria-live": "polite" }); document.body.append(t); }
    t.replaceChildren(h("span", { html: ICON[icon] || "" }), h("span", { text: msg }));
    t.classList.add("on");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.remove("on"), 2800);
  }
  function sheet(build, opt = {}) {
    const prev = document.activeElement;
    const panel = h("div", { class: "sheet", role: "dialog", "aria-modal": "true", "aria-label": opt.label || "" }, h("span", { class: "grip", "aria-hidden": "true" }));
    const wrap = h("div", { class: "scrim" }, panel);
    let closed = false;
    const close = () => {
      if (closed) return; closed = true;
      removeEventListener("keydown", onKey);
      wrap.classList.add("out");
      setTimeout(() => { wrap.remove(); if (!$(".scrim")) document.body.style.overflow = ""; prev && prev.focus && prev.focus({ preventScroll: true }); opt.onclose && opt.onclose(); }, still ? 0 : 180);
    };
    const onKey = e => { if (e.key === "Escape") close(); };
    wrap.addEventListener("click", e => { if (e.target === wrap) close(); });
    addEventListener("keydown", onKey);
    panel.append(...[].concat(build(close, panel)).filter(Boolean));
    document.body.style.overflow = "hidden";
    document.body.append(wrap);
    const f = panel.querySelector("[autofocus]") || panel.querySelector("input, textarea, select, button:not(.grip)");
    f && f.focus({ preventScroll: true });
    return close;
  }
  function sheetHead(title, close) {
    return h("div", { class: "sheet-head" }, h("h2", { text: title }), h("button", { class: "icon-btn", type: "button", "aria-label": "닫기", html: ICON.close, onclick: close }));
  }
  async function busy(btn, fn) {
    if (!btn) return fn();
    const old = btn.innerHTML;
    btn.disabled = true; btn.classList.add("busy");
    try { return await fn(); }
    finally { btn.disabled = false; btn.classList.remove("busy"); btn.innerHTML = old; }
  }
  function confetti(n = 18) {
    if (still) return;
    const fx = h("div", { class: "fx", "aria-hidden": "true" });
    const cols = ["var(--string)", "var(--pink)", "var(--blue)", "var(--butter)"];
    for (let i = 0; i < n; i++) {
      const c = cols[i % cols.length];
      fx.append(h("i", { style: { left: Math.random() * 100 + "%", animationDelay: Math.random() * .7 + "s", animationDuration: 1.8 + Math.random() * 1.4 + "s" },
        html: `<svg viewBox="-10 -10 20 18"><path d="M0 6C-9 0-9.5-7.5-4.8-8.3-2.2-8.7-.4-7 0-5.2.4-7 2.2-8.7 4.8-8.3 9.5-7.5 9 0 0 6Z" fill="${c}" stroke="var(--ink)" stroke-width="1.4"/></svg>` }));
    }
    document.body.append(fx);
    setTimeout(() => fx.remove(), 3600);
  }

  const ERR = {
    auth: "이 브라우저에 저장된 열쇠가 맞지 않아요. 비밀번호로 다시 열어 주세요.",
    unknown: "등록되지 않은 QR이에요. 스티커 아래 코드를 다시 확인해 주세요.",
    banned: "사용이 멈춘 스티커예요. 판매처에 문의해 주세요.",
    bad_pin: "비밀번호는 숫자 4자리예요.",
    bad_side: "스티커 정보를 알아보지 못했어요.",
    taken: "이 자리는 이미 만들어졌어요. 비밀번호로 열어 주세요.",
    bad_profile: "이름 칸을 채워 주세요.",
    bad_space: "칸을 다시 확인해 주세요.",
    adult: "모리팅은 만 19세 이상만 쓸 수 있어요.",
    agree: "약속에 동의해 주세요.",
    body: "쪽지는 1자에서 400자까지 적을 수 있어요.",
    slow: "조금 천천히요. 잠시 뒤에 다시 해 주세요.",
    poor: "하트가 모자라요. 쪽지를 쓰면 하트가 모여요.",
    have: "이미 우리 집에 있어요.",
    item: "살 수 없는 물건이에요.",
    open: "이미 조르는 중인 선물이 있어요.",
    self: "내 선물은 짝꿍이 미션을 해 줘야 해요.",
    wish: "이미 끝난 조르기예요.",
    title: "갖고 싶은 걸 적어 주세요.",
    ended: "대화가 끝났어요.",
    admin: "관리자 계정이 아니에요.",
    full: "브라우저 저장 공간이 가득 찼어요. 사진을 줄여 주세요.",
    photo: "사진을 올리지 못했어요.",
    kind: "이 페이지에서 열 수 없는 스티커예요.",
    network: "인터넷 연결을 확인하고 다시 시도해 주세요.",
    count: "1개에서 200개까지 만들 수 있어요.",
    pack: "고를 수 없는 스티커 팩이에요.",
    qty: "수량은 1개에서 20개까지예요.",
    order_name: "받는 분 이름을 적어 주세요.",
    order_phone: "연락처를 다시 확인해 주세요. 예: 010-1234-5678",
    order_address: "받을 주소를 자세히 적어 주세요.",
    order: "주문을 찾지 못했어요.",
    status: "바꿀 수 없는 상태예요."
  };
  function errText(e) {
    const m = String((e && e.message) || e || "");
    if (ERR[m]) return ERR[m];
    if (/fetch|network|Failed|Load failed/i.test(m)) return ERR.network;
    return "문제가 생겼어요: " + m;
  }

  const Live = {
    jwt: null,
    async rpc(name, args) {
      let r, txt;
      const ctl = new AbortController(), timer = setTimeout(() => ctl.abort(), 15000);
      try {
        r = await fetch(CFG.SUPABASE_URL + "/rest/v1/rpc/" + name, {
          method: "POST",
          headers: { apikey: CFG.SUPABASE_ANON_KEY, Authorization: "Bearer " + (this.jwt || CFG.SUPABASE_ANON_KEY), "Content-Type": "application/json" },
          body: JSON.stringify(args || {}),
          signal: ctl.signal
        });
        txt = await r.text();
      } catch (e) { const x = new Error("network"); x.net = true; throw x; }
      finally { clearTimeout(timer); }
      let data = null;
      try { data = txt ? JSON.parse(txt) : null; } catch { data = txt; }
      if (!r.ok) {
        const e = new Error((data && data.message) || r.statusText || "error");
        e.status = r.status; e.code = data && data.code;
        throw e;
      }
      return data;
    },
    async upload(path, blob) {
      const r = await fetch(CFG.SUPABASE_URL + "/storage/v1/object/" + (CFG.BUCKET || "mori") + "/" + path, {
        method: "POST",
        headers: { apikey: CFG.SUPABASE_ANON_KEY, Authorization: "Bearer " + CFG.SUPABASE_ANON_KEY, "Content-Type": blob.type || "image/jpeg", "x-upsert": "false" },
        body: blob
      });
      if (!r.ok) throw new Error("photo");
      return path;
    },
    async login(email, password) {
      const r = await fetch(CFG.SUPABASE_URL + "/auth/v1/token?grant_type=password", {
        method: "POST", headers: { apikey: CFG.SUPABASE_ANON_KEY, "Content-Type": "application/json" },
        body: JSON.stringify({ email, password })
      });
      const d = await r.json().catch(() => ({}));
      if (!r.ok) throw new Error(d.error_description || d.msg || "로그인하지 못했어요");
      return d;
    }
  };

  const PRICES = { clock: 40, mugs: 40, plant: 50, rug: 60, frame: 70, garland: 70, lamp: 80, table: 90, shelf: 120, sofa: 150, tv: 180, bed: 200, cat: 300, dog: 300, "th-sakura": 120, "th-sky": 120, "th-night": 160, "th-xmas": 200 };
  const SHOP = {
    nemori: { name: "네모리 기본 팩", price: 3900, art: "nm-smallqr", d: "큰 QR과 작은 QR 한 장씩, 꾸미기 스티커" },
    heartmori: { name: "하트모리 커플 팩", price: 5900, art: "hm-pinkqr", d: "분홍과 파랑 QR 한 쌍과 꾸미기 스티커 8장" },
    moriting: { name: "모리팅 팩", price: 4900, art: "hm-blueqr", d: "짝 찾기 QR 한 장과 꾸미기 스티커" }
  };
  const won = n => Number(n || 0).toLocaleString("ko-KR") + "원";
  const Demo = (() => {
    const KEY = "mf-demo-db-v1";
    let db = null;
    const blank = () => ({ tags: {}, seats: {}, tokens: {}, spaces: {}, memos: [], wishes: [], mt: {}, matches: [], reports: [], tickets: {}, orders: [] });
    const get = () => db || (db = store.json(KEY, null) || blank());
    const save = () => { if (!store.put(KEY, db)) throw new Error("full"); };
    const fail = m => { throw new Error(m); };
    const now = () => new Date().toISOString();
    const txt = (v, n) => String(v ?? "").trim().slice(0, n);
    const look = v => Array.isArray(v) ? v.filter(x => /^[a-z0-9-]{1,24}$/.test(x)).slice(0, 4) : [];
    const seatKey = (c, s) => c + "|" + s;
    function need(c, s, t) {
      const g = get().tags[c];
      if (!g || g.banned) fail("auth");
      const k = db.tokens[t];
      if (!k || k.code !== c || k.side !== s) fail("auth");
      return g;
    }
    const token = (c, s) => { const t = rid(32); db.tokens[t] = { code: c, side: s }; return t; };
    function cleanProfile(kind, p, full) {
      p = p || {}; const r = {};
      if ("look" in p) r.look = look(p.look);
      if (kind === "heartmori" && ("name" in p || full)) { if (!txt(p.name, 12)) fail("bad_profile"); r.name = txt(p.name, 12); }
      if (kind === "moriting") {
        if ("nick" in p || full) { if (!txt(p.nick, 12)) fail("bad_profile"); r.nick = txt(p.nick, 12); }
        if ("intro" in p) r.intro = txt(p.intro, 60);
        if ("contact" in p) r.contact = txt(p.contact, 80);
      }
      return r;
    }
    function cleanSpace(kind, p, full) {
      p = p || {}; const r = {};
      if (kind === "nemori") {
        if ("item" in p || full) { if (!txt(p.item, 30)) fail("bad_space"); r.item = txt(p.item, 30); }
        if ("since" in p) r.since = txt(p.since, 20);
      } else if (kind === "heartmori") {
        if ("met" in p) { const d = String(p.met || ""); if (d && !/^\d{4}-\d{2}-\d{2}$/.test(d)) fail("bad_space"); r.met = d; }
        if ("home" in p) r.home = txt(p.home, 14);
      }
      return r;
    }
    const memosOf = (space, n = 300) => db.memos.filter(m => m.space === space && !m.deleted).sort((a, b) => b.at.localeCompare(a.at)).slice(0, n);
    const todayCount = (space, side) => db.memos.filter(m => m.space === space && m.side === side && dayKey(new Date(m.at)) === dayKey()).length;
    const pubWish = w => ({ id: w.id, side: w.side, title: w.title, goal: w.goal, progress: w.progress, status: w.status, created_at: w.created_at, done_at: w.done_at, used_at: w.used_at });

    const BOT = [
      { nick: "봄날의모리", intro: "산책이랑 붕어빵을 좋아해요", region: "서울", contact: "인스타 @spring_mori" },
      { nick: "느긋한모리", intro: "주말엔 동네 카페 탐방", region: "경기", contact: "오픈채팅 느긋한모리" },
      { nick: "코코아모리", intro: "겨울엔 코코아, 여름엔 빙수", region: "부산", contact: "인스타 @cocoa.mori" }
    ];
    const BOT_LINES = ["안녕하세요! 스티커 어디에 붙이셨어요?", "저는 텀블러에 붙였어요 ㅎㅎ", "요즘 제일 좋아하는 간식이 뭐예요?", "오 저도 그거 좋아해요!", "주말엔 보통 뭐 하세요?", "대화 즐거웠어요. 마음에 들면 하트 눌러 주세요"];
    const wantOf = x => x.want || (x.gender === "f" ? "m" : "f");
    const fits = (p, x) => ["any", x.gender].includes(wantOf(p)) && ["any", p.gender].includes(wantOf(x));
    function mtView(code) {
      const p = db.mt[code], s = db.seats[seatKey(code, "a")];
      const res = {
        me: Object.assign({}, s.profile, { gender: p.gender, born: p.birth_year, region: p.region, age_gap: p.age_gap, want: wantOf(p) }),
        art: db.tags[code].art, state: p.state, waiting_since: p.waiting_since,
        waiting: Object.values(db.mt).filter(x => x.state === "waiting" && x.code !== code && fits(p, x) && !db.tags[x.code].banned
          && Math.abs(x.birth_year - p.birth_year) <= Math.min(p.age_gap, x.age_gap)
          && !db.matches.some(m => (m.a === code && m.b === x.code) || (m.a === x.code && m.b === code))).length,
        match: null
      };
      if (p.match_id) {
        const m = db.matches.find(x => x.id === p.match_id);
        const first = m.a === code, other = first ? m.b : m.a;
        const op = db.mt[other], os = db.seats[seatKey(other, "a")];
        const t = now();
        res.match = {
          id: m.id, at: m.created_at, ended: !!m.ended_at, ended_by_me: m.ended_by === code,
          i_like: first ? m.a_like : m.b_like, both: m.a_like && m.b_like,
          partner: { nick: os.profile.nick, intro: os.profile.intro || "", look: os.profile.look || [], born: op.birth_year, region: op.region, gender: op.gender, art: db.tags[other].art, contact: m.a_like && m.b_like ? (os.profile.contact || "") : null },
          memos: db.memos.filter(x => x.space === "mt:" + m.id && !x.deleted && x.at <= t).sort((a, b) => a.at.localeCompare(b.at)).map(x => ({ id: x.id, mine: x.side === code, body: x.body, at: x.at }))
        };
      }
      return res;
    }
    function botFor(me) {
      const b = BOT[Object.keys(db.mt).length % BOT.length];
      const code = rid(8);
      const w = wantOf(me), gen = w === "any" ? (me.gender === "f" ? "m" : "f") : w;
      db.tags[code] = { code, kind: "moriting", art: gen === "m" ? "blue" : "pink", batch: "체험 상대", created_at: now(), claimed_at: now(), banned: false, bot: true };
      db.seats[seatKey(code, "a")] = { pin: "0000", fails: 0, profile: { nick: b.nick, intro: b.intro, contact: b.contact, look: [] }, created_at: now() };
      db.mt[code] = { code, gender: gen, want: "any", birth_year: me.birth_year + (Math.random() < .5 ? 1 : -1), region: me.region, age_gap: 99, state: "waiting", waiting_since: now(), match_id: null, bot: 0 };
      return db.mt[code];
    }

    const F = {
      mf_ping: () => "mori-1",
      mf_peek({ p_code }) {
        const g = get().tags[String(p_code || "").toLowerCase()];
        if (!g) return { kind: null };
        const sides = {};
        for (const s of ["a", "b"]) { const x = db.seats[seatKey(g.code, s)]; if (x) sides[s] = g.kind === "heartmori" ? { name: x.profile.name } : {}; }
        return { kind: g.kind, art: g.art, banned: g.banned, sides };
      },
      mf_claim({ p_code, p_side, p_pin, p_profile, p_space }) {
        const g = get().tags[String(p_code || "").toLowerCase()];
        if (!g) fail("unknown"); if (g.banned) fail("banned");
        if (!/^\d{4}$/.test(p_pin || "")) fail("bad_pin");
        if (!["a", "b"].includes(p_side) || (g.kind !== "heartmori" && p_side !== "a")) fail("bad_side");
        if (db.seats[seatKey(g.code, p_side)]) fail("taken");
        const prof = cleanProfile(g.kind, p_profile, true);
        if (g.kind === "moriting") {
          const P = p_profile || {}, by = parseInt(P.birth_year, 10), reg = txt(P.region, 10);
          if (!["f", "m"].includes(P.gender) || !reg) fail("bad_profile");
          if (!by || by < 1950 || by > new Date().getFullYear() - 19) fail("adult");
          if (P.agree !== "yes") fail("agree");
          const gap = [3, 5, 10, 99].includes(+P.age_gap) ? +P.age_gap : 5;
          const want = ["f", "m", "any"].includes(P.want) ? P.want : (P.gender === "f" ? "m" : "f");
          db.mt[g.code] = { code: g.code, gender: P.gender, want, birth_year: by, region: reg, age_gap: gap, state: "idle", waiting_since: null, match_id: null };
        }
        db.seats[seatKey(g.code, p_side)] = { pin: p_pin, fails: 0, locked_until: null, profile: prof, created_at: now() };
        if (g.kind !== "moriting" && !db.spaces[g.code]) db.spaces[g.code] = { data: cleanSpace(g.kind, p_space, g.kind === "nemori"), hearts: 100, owned: [], created_at: now() };
        g.claimed_at = g.claimed_at || now();
        return { token: token(g.code, p_side) };
      },
      mf_unlock({ p_code, p_side, p_pin }) {
        const g = get().tags[String(p_code || "").toLowerCase()];
        if (!g) return { error: "unknown" }; if (g.banned) return { error: "banned" };
        const s = db.seats[seatKey(g.code, p_side)];
        if (!s) return { error: "empty" };
        if (s.locked_until && s.locked_until > now()) return { error: "locked", wait: Math.ceil((Date.parse(s.locked_until) - Date.now()) / 1000) };
        if (s.pin === p_pin) { s.fails = 0; s.locked_until = null; return { token: token(g.code, p_side) }; }
        s.fails++;
        if (s.fails % 5 === 0) { const wait = 15 * 60 * 2 ** Math.min(s.fails / 5 - 1, 6); s.locked_until = new Date(Date.now() + wait * 1000).toISOString(); return { error: "locked", wait }; }
        return { error: "pin", left: 5 - (s.fails % 5) };
      },
      mf_bye({ p_token }) { delete get().tokens[p_token]; return true; },
      mf_pin({ p_code, p_side, p_token, p_new }) {
        need(p_code, p_side, p_token);
        if (!/^\d{4}$/.test(p_new || "")) fail("bad_pin");
        db.seats[seatKey(p_code, p_side)].pin = p_new;
        return true;
      },
      mf_profile({ p_code, p_side, p_token, p_patch }) {
        const g = need(p_code, p_side, p_token), s = db.seats[seatKey(p_code, p_side)];
        Object.assign(s.profile, cleanProfile(g.kind, p_patch, false));
        if (g.kind === "moriting") {
          const reg = txt((p_patch || {}).region, 10), gap = +(p_patch || {}).age_gap;
          if (reg) db.mt[p_code].region = reg;
          if ([3, 5, 10, 99].includes(gap)) db.mt[p_code].age_gap = gap;
          if (["f", "m", "any"].includes((p_patch || {}).want)) db.mt[p_code].want = p_patch.want;
        }
        return s.profile;
      },
      mf_load({ p_code, p_side, p_token }) {
        const g = need(p_code, p_side, p_token);
        if (g.kind === "moriting") fail("kind");
        const seats = {};
        for (const s of ["a", "b"]) { const x = db.seats[seatKey(g.code, s)]; if (x) seats[s] = Object.assign({}, x.profile, { joined: x.created_at }); }
        const sp = db.spaces[g.code];
        return {
          kind: g.kind, art: g.art, me: p_side, seats,
          space: { data: sp.data, hearts: sp.hearts, owned: sp.owned, created_at: sp.created_at },
          memos: memosOf(g.code).map(({ id, side, body, color, mood, photo, at }) => ({ id, side, body, color, mood, photo, at })),
          count: db.memos.filter(m => m.space === g.code && !m.deleted).length,
          today: todayCount(g.code, p_side),
          wishes: db.wishes.filter(w => w.code === g.code && w.status !== "cancel").sort((a, b) => b.created_at.localeCompare(a.created_at)).slice(0, 30).map(pubWish)
        };
      },
      mf_space_set({ p_code, p_side, p_token, p_patch }) {
        const g = need(p_code, p_side, p_token), sp = db.spaces[g.code], P = p_patch || {};
        const clean = cleanSpace(g.kind, P, false);
        if (g.kind === "heartmori") {
          if (P.room && typeof P.room === "object") {
            const room = {};
            for (const [k, v] of Object.entries(P.room)) if (/^[a-zA-Z0-9]{1,12}$/.test(k) && (v === "" || sp.owned.includes(v))) room[k] = v;
            clean.room = room;
          }
          if ("theme" in P && (P.theme === "th-cream" || sp.owned.includes(P.theme))) clean.theme = P.theme;
        }
        Object.assign(sp.data, clean);
        return sp.data;
      },
      mf_ticket({ p_code, p_side, p_token }) { need(p_code, p_side, p_token); return "demo"; },
      mf_post({ p_code, p_side, p_token, p_body, p_color, p_mood, p_photo }) {
        const g = need(p_code, p_side, p_token);
        if (g.kind === "moriting") fail("kind");
        const body = String(p_body || "").trim();
        if (body.length < 1 || body.length > 400) fail("body");
        const t = todayCount(g.code, p_side);
        const m = { id: uuid(), space: g.code, side: p_side, body, color: ["butter", "pink", "blue", "mint", "lilac", "peach"].includes(p_color) ? p_color : "butter", mood: /^[a-z0-9-]{0,20}$/.test(p_mood || "") ? (p_mood || "") : "", photo: p_photo && String(p_photo).startsWith("data:image/") ? p_photo : null, at: now(), deleted: false };
        db.memos.push(m);
        let earned = 0;
        if (g.kind === "heartmori" && t < 3) { earned = 10; db.spaces[g.code].hearts += earned; }
        const { space, deleted, ...memo } = m;
        return { memo, earned, hearts: db.spaces[g.code].hearts };
      },
      mf_unpost({ p_code, p_side, p_token, p_id }) {
        need(p_code, p_side, p_token);
        const m = db.memos.find(x => x.id === p_id && x.space === p_code && x.side === p_side);
        if (m) m.deleted = true;
        return !!m;
      },
      mf_buy({ p_code, p_side, p_token, p_item }) {
        const g = need(p_code, p_side, p_token), sp = db.spaces[g.code], price = PRICES[p_item];
        if (g.kind !== "heartmori" || !price) fail("item");
        if (sp.owned.includes(p_item)) fail("have");
        if (sp.hearts < price) fail("poor");
        sp.hearts -= price; sp.owned.push(p_item);
        return { hearts: sp.hearts, owned: sp.owned };
      },
      mf_wish({ p_code, p_side, p_token, p_title, p_goal }) {
        const g = need(p_code, p_side, p_token), t = txt(p_title, 40);
        if (g.kind !== "heartmori") fail("kind");
        if (!t) fail("title");
        if (![100, 200, 300].includes(+p_goal)) fail("goal");
        if (db.wishes.some(w => w.code === g.code && w.side === p_side && w.status === "open")) fail("open");
        const w = { id: uuid(), code: g.code, side: p_side, title: t, goal: +p_goal, progress: 0, status: "open", last_at: null, created_at: now(), done_at: null, used_at: null };
        db.wishes.push(w);
        return pubWish(w);
      },
      mf_mission({ p_code, p_side, p_token, p_wish, p_points }) {
        const g = need(p_code, p_side, p_token);
        const w = db.wishes.find(x => x.id === p_wish && x.code === g.code);
        if (!w || w.status !== "open") fail("wish");
        if (w.side === p_side) fail("self");
        if (w.last_at && Date.now() - Date.parse(w.last_at) < 12000) fail("slow");
        const pts = clamp(+p_points || 0, 0, 40);
        w.progress = Math.min(w.goal, w.progress + pts); w.last_at = now();
        if (w.progress >= w.goal) { w.status = "done"; w.done_at = now(); const sp = db.spaces[g.code]; if (!sp.owned.includes("gift")) sp.owned.push("gift"); }
        return pubWish(w);
      },
      mf_wish_used({ p_code, p_side, p_token, p_wish }) {
        const g = need(p_code, p_side, p_token);
        const w = db.wishes.find(x => x.id === p_wish && x.code === g.code && x.side === p_side && x.status === "done");
        if (w) { w.status = "used"; w.used_at = now(); }
        return !!w;
      },
      mf_wish_cancel({ p_code, p_side, p_token, p_wish }) {
        const g = need(p_code, p_side, p_token);
        const w = db.wishes.find(x => x.id === p_wish && x.code === g.code && x.side === p_side && x.status === "open");
        if (w) w.status = "cancel";
        return !!w;
      },
      mt_me({ p_code, p_token }) {
        const g = need(p_code, "a", p_token);
        if (g.kind !== "moriting") fail("kind");
        const p = db.mt[g.code];
        if (p.state === "waiting" && Date.now() - Date.parse(p.waiting_since) > 3500) return F.mt_find({ p_code, p_token });
        return mtView(g.code);
      },
      mt_find({ p_code, p_token }) {
        const g = need(p_code, "a", p_token), p = db.mt[g.code];
        if (p.state === "matched") return mtView(g.code);
        if (p.state !== "waiting") Object.assign(p, { state: "waiting", waiting_since: now(), match_id: null });
        const met = c => db.matches.some(m => (m.a === g.code && m.b === c) || (m.a === c && m.b === g.code));
        let c = Object.values(db.mt).filter(x => x.state === "waiting" && fits(p, x) && x.code !== g.code && Math.abs(x.birth_year - p.birth_year) <= Math.min(p.age_gap, x.age_gap) && !met(x.code) && !db.tags[x.code].banned)
          .sort((a, b) => ((b.region === p.region) - (a.region === p.region)) || a.waiting_since.localeCompare(b.waiting_since))[0];
        if (!c && Date.now() - Date.parse(p.waiting_since) > 3500) c = botFor(p);
        if (c) {
          const m = { id: uuid(), a: g.code, b: c.code, a_like: false, b_like: false, created_at: now(), ended_at: null, ended_by: null };
          db.matches.push(m);
          for (const x of [p, c]) Object.assign(x, { state: "matched", match_id: m.id, waiting_since: null });
        }
        return mtView(g.code);
      },
      mt_stop({ p_code, p_token }) {
        const g = need(p_code, "a", p_token), p = db.mt[g.code];
        if (p.state === "waiting") Object.assign(p, { state: "idle", waiting_since: null });
        return mtView(g.code);
      },
      mt_say({ p_code, p_token, p_body }) {
        const g = need(p_code, "a", p_token), p = db.mt[g.code];
        const m = db.matches.find(x => x.id === p.match_id);
        if (!m || m.ended_at) fail("ended");
        const body = String(p_body || "").trim();
        if (!body || body.length > 300) fail("body");
        db.memos.push({ id: uuid(), space: "mt:" + m.id, side: g.code, body, at: now(), deleted: false });
        const other = m.a === g.code ? m.b : m.a, bot = db.mt[other];
        if (bot && "bot" in bot) {
          const line = BOT_LINES[Math.min(bot.bot++, BOT_LINES.length - 1)];
          db.memos.push({ id: uuid(), space: "mt:" + m.id, side: other, body: line, at: new Date(Date.now() + 1800).toISOString(), deleted: false });
        }
        return mtView(g.code);
      },
      mt_like({ p_code, p_token }) {
        const g = need(p_code, "a", p_token), p = db.mt[g.code];
        const m = db.matches.find(x => x.id === p.match_id && !x.ended_at);
        if (m) {
          if (m.a === g.code) m.a_like = true; else m.b_like = true;
          const other = m.a === g.code ? m.b : m.a;
          if (db.mt[other] && "bot" in db.mt[other]) { if (m.a === other) m.a_like = true; else m.b_like = true; }
        }
        return mtView(g.code);
      },
      mt_end({ p_code, p_token, p_report }) {
        const g = need(p_code, "a", p_token), p = db.mt[g.code];
        const m = db.matches.find(x => x.id === p.match_id);
        if (!m) return mtView(g.code);
        const other = m.a === g.code ? m.b : m.a;
        if (!m.ended_at) {
          m.ended_at = now(); m.ended_by = g.code;
          for (const c of [m.a, m.b]) if (db.mt[c] && db.mt[c].match_id === m.id) db.mt[c].state = "idle";
        }
        if (p_report && String(p_report).trim()) db.reports.push({ id: uuid(), match_id: m.id, by_code: g.code, target: other, reason: String(p_report).trim().slice(0, 200), created_at: now(), done: false });
        return mtView(g.code);
      },
      ad_whoami: () => true,
      ad_issue({ p_kind, p_count, p_batch, p_art }) {
        get();
        if (!["nemori", "heartmori", "moriting"].includes(p_kind)) fail("kind");
        const n = +p_count; if (!(n >= 1 && n <= 200)) fail("count");
        const out = [];
        for (let i = 0; i < n; i++) {
          let c; do c = rid(8); while (db.tags[c]);
          const art = p_kind === "heartmori" ? "pair" : p_kind === "moriting" ? (["pink", "blue"].includes(p_art) ? p_art : (i % 2 ? "blue" : "pink")) : "";
          db.tags[c] = { code: c, kind: p_kind, art, batch: txt(p_batch, 40), created_at: now(), claimed_at: null, banned: false };
          out.push({ code: c, kind: p_kind, art, batch: db.tags[c].batch, created_at: db.tags[c].created_at });
        }
        return out;
      },
      ad_tags({ p_kind, p_q, p_status = "all", p_limit = 100, p_offset = 0 }) {
        const q = String(p_q || "").toLowerCase();
        const rows = Object.values(get().tags).filter(t => !t.bot && (!p_kind || t.kind === p_kind) && (!q || t.code.includes(q) || t.batch.toLowerCase().includes(q))
          && (p_status === "all" || (p_status === "new" && !t.claimed_at) || (p_status === "used" && t.claimed_at) || (p_status === "banned" && t.banned)))
          .sort((a, b) => b.created_at.localeCompare(a.created_at));
        return { total: rows.length, rows: rows.slice(p_offset, p_offset + p_limit).map(t => Object.assign({}, t, { seats: ["a", "b"].filter(s => db.seats[seatKey(t.code, s)]).length, memos: db.memos.filter(m => m.space === t.code && !m.deleted).length })) };
      },
      ad_stats() {
        get();
        const kinds = {};
        for (const t of Object.values(db.tags)) { if (t.bot) continue; const k = kinds[t.kind] || (kinds[t.kind] = { total: 0, used: 0 }); k.total++; if (t.claimed_at) k.used++; }
        const waiting = {};
        for (const p of Object.values(db.mt)) if (p.state === "waiting") waiting[p.gender] = (waiting[p.gender] || 0) + 1;
        return { kinds, orders: (db.orders || []).filter(o => o.status === "wait").length, memos: db.memos.filter(m => !m.deleted).length, waiting, matches: db.matches.filter(m => !m.ended_at).length, liked: db.matches.filter(m => m.a_like && m.b_like).length, reports: db.reports.filter(r => !r.done).length };
      },
      ad_reports() {
        get();
        return db.reports.filter(r => !r.done).map(r => ({
          id: r.id, at: r.created_at, by: r.by_code, target: r.target, reason: r.reason,
          target_nick: (db.seats[seatKey(r.target, "a")] || { profile: {} }).profile.nick, banned: db.tags[r.target] && db.tags[r.target].banned,
          recent: db.memos.filter(m => m.space === "mt:" + r.match_id).slice(-8).map(m => ({ who: m.side === r.target ? "target" : "reporter", body: m.body, at: m.at }))
        }));
      },
      ad_report_done({ p_id, p_ban }) {
        const r = get().reports.find(x => x.id === p_id);
        if (!r) return false;
        r.done = true;
        if (p_ban && db.tags[r.target]) { db.tags[r.target].banned = true; if (db.mt[r.target]) db.mt[r.target].state = "idle"; }
        return true;
      },
      ad_ban({ p_code, p_on }) { const t = get().tags[p_code]; if (t) t.banned = !!p_on; return !!t; },
      mf_order({ p_pack, p_qty, p_name, p_phone, p_address, p_payer, p_note }) {
        const d = get(), item = SHOP[p_pack];
        if (!item) fail("pack");
        const q = +p_qty; if (!(q >= 1 && q <= 20)) fail("qty");
        const nm = txt(p_name, 20); if (!nm) fail("order_name");
        const ph = String(p_phone || "").replace(/\D/g, ""); if (!/^0\d{8,10}$/.test(ph)) fail("order_phone");
        const ad = txt(p_address, 200); if (ad.length < 5) fail("order_address");
        const k = dayKey().slice(5).replace("-", ""), orders = d.orders || (d.orders = []);
        const o = { id: uuid(), no: k + "-" + rid(4).toUpperCase(), pack: p_pack, qty: q, amount: item.price * q, name: nm, phone: ph, address: ad,
          payer: txt(p_payer, 20) || nm, note: txt(p_note, 200), status: "wait", created_at: now(), paid_at: null, sent_at: null };
        orders.push(o);
        return { no: o.no, pack: o.pack, qty: o.qty, amount: o.amount, payer: o.payer, created_at: o.created_at };
      },
      ad_orders({ p_status = "all", p_limit = 100, p_offset = 0 }) {
        const rows = (get().orders || []).filter(o => p_status === "all" || o.status === p_status).sort((a, b) => b.created_at.localeCompare(a.created_at));
        return { total: rows.length, rows: rows.slice(p_offset, p_offset + p_limit) };
      },
      ad_order_set({ p_id, p_status }) {
        if (!["wait", "paid", "sent", "cancel"].includes(p_status)) fail("status");
        const o = (get().orders || []).find(x => x.id === p_id);
        if (!o) fail("order");
        o.status = p_status;
        if (p_status === "paid" || p_status === "sent") o.paid_at = o.paid_at || now(); else if (p_status === "wait") o.paid_at = null;
        if (p_status === "sent") o.sent_at = o.sent_at || now(); else if (p_status !== "cancel") o.sent_at = null;
        return o;
      }
    };
    return {
      async rpc(name, args) {
        get();
        const f = F[name];
        if (!f) throw new Error("missing:" + name);
        await sleep(120 + Math.random() * 140);
        const r = f(args || {});
        save();
        return r == null ? r : JSON.parse(JSON.stringify(r));
      },
      issue(kind, art) { get(); const c = F.ad_issue({ p_kind: kind, p_count: 1, p_batch: "체험", p_art: art })[0].code; save(); return c; },
      reset() { db = blank(); save(); }
    };
  })();

  const Mori = {
    mode: "demo", reason: "", ART, ICON, PRICES, SHOP, won, CFG,
    $, $$, h, store, rid, uuid, still, params, sleep, clamp, josa, dayKey, dayNum, when, longDate,
    toast, sheet, sheetHead, busy, confetti, errText, ERR,
    async init() {
      store.del("mf-demo");
      if (!CFG.SUPABASE_URL || !CFG.SUPABASE_ANON_KEY) { this.mode = "demo"; this.reason = "config"; return this.mode; }
      if (params.has("demo")) { this.mode = "demo"; this.reason = "asked"; return this.mode; }
      try {
        await Live.rpc("mf_ping", {});
        this.mode = "live";
      } catch (e) {
        if (e.net) throw e;
        this.mode = "demo"; this.reason = "setup";
      }
      return this.mode;
    },
    rpc(name, args) { return this.mode === "live" ? Live.rpc(name, args) : Demo.rpc(name, args); },
    demoIssue(kind, art) { return Demo.issue(kind, art); },
    demoReset() { Demo.reset(); },
    setJwt(t) { Live.jwt = t; },
    login(email, pw) { return Live.login(email, pw); },
    modeBar(endPage = "index.html") {
      if (this.mode === "live") return null;
      const msg = this.reason === "setup" ? "서버 설정 전이라 체험 모드예요. 기록은 이 브라우저에만 남아요." : "체험 모드예요. 기록은 이 브라우저에만 남아요.";
      const out = this.reason === "asked" ? h("a", { href: location.href.split(/[?#]/)[0].replace(/[^/]*$/, "") + endPage }, "체험 끝내기") : null;
      return h("div", { class: "modebar", role: "note" }, msg, out ? " " : null, out);
    },
    seat: {
      key: (c, s) => "mf-" + Mori.mode + "-seat:" + c + ":" + s,
      get(c, s) { return store.get(this.key(c, s)); },
      set(c, s, t) { store.set(this.key(c, s), t); },
      clear(c, s) { store.del(this.key(c, s)); }
    },
    last: {
      get(page) { return store.json("mf-" + Mori.mode + "-last:" + page, null); },
      set(page, v) { store.put("mf-" + Mori.mode + "-last:" + page, v); },
      clear(page) { store.del("mf-" + Mori.mode + "-last:" + page); }
    },
    pageUrl(page, code, side) {
      const base = location.href.split(/[?#]/)[0].replace(/[^/]*$/, "");
      if (!page) return base;
      const q = [];
      if (code) q.push("t=" + code);
      if (code && side) q.push("s=" + side);
      if (this.mode === "demo" && this.reason === "asked") q.push("demo");
      return base + page + ".html" + (q.length ? "?" + q.join("&") : "");
    },
    async photo(file, max = 1080, q = .8) {
      const bmp = await createImageBitmap(file, { imageOrientation: "from-image" });
      const s = Math.min(1, max / Math.max(bmp.width, bmp.height));
      const cv = document.createElement("canvas");
      cv.width = Math.round(bmp.width * s); cv.height = Math.round(bmp.height * s);
      cv.getContext("2d").drawImage(bmp, 0, 0, cv.width, cv.height);
      if (this.mode !== "live") return { data: cv.toDataURL("image/jpeg", .7) };
      const blob = await new Promise(r => cv.toBlob(r, "image/jpeg", q));
      return { blob, data: cv.toDataURL("image/jpeg", .5) };
    },
    async uploadPhoto(code, side, token, ph) {
      if (this.mode !== "live") return ph.data;
      const path = await this.rpc("mf_ticket", { p_code: code, p_side: side, p_token: token, p_ext: "jpg" });
      return Live.upload(path, ph.blob);
    },
    photoUrl(p) {
      if (!p) return "";
      if (p.startsWith("data:")) return p;
      return CFG.SUPABASE_URL + "/storage/v1/object/public/" + (CFG.BUCKET || "mori") + "/" + p;
    },
    download(name, text, type = "text/html") {
      const a = h("a", { href: URL.createObjectURL(new Blob([text], { type: type + ";charset=utf-8" })), download: name });
      document.body.append(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(a.href), 2000);
    }
  };

  const artSrc = n => "assets/art/" + n + ".webp";
  const ACC = {
    ribbon: { name: "리본", slot: "head", corner: true },
    flower: { name: "꽃 핀", slot: "head", corner: true },
    star: { name: "별 핀", slot: "head", corner: true },
    crown: { name: "왕관", slot: "head" },
    beret: { name: "베레모", slot: "head" },
    santa: { name: "산타 모자", slot: "head" },
    cat: { name: "고양이 귀", slot: "head" },
    glasses: { name: "동글 안경", slot: "face" },
    hearts: { name: "하트 안경", slot: "face" },
    shades: { name: "선글라스", slot: "face" },
    cheeks: { name: "볼 하트", slot: "face" }
  };
  const L = 'stroke="#3b2a24" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"';
  const HEARTP = "M0 6C-9 0-9.5-7.5-4.8-8.3-2.2-8.7-.4-7 0-5.2.4-7 2.2-8.7 4.8-8.3 9.5-7.5 9 0 0 6Z";
  function accSvg(id, body) {
    switch (id) {
      case "ribbon": return `<g><path d="M0 0 C-14 -16 -30 -8 -26 6 C-22 16 -8 8 0 0Z" fill="#f26d86" ${L}/><path d="M0 0 C14 -16 30 -8 26 6 C22 16 8 8 0 0Z" fill="#f26d86" ${L}/><path d="M-3 2 L-10 20 M3 2 L10 20" ${L} fill="none"/><circle r="5.5" fill="#e0485a" ${L}/></g>`;
      case "flower": return `<g>${[0, 72, 144, 216, 288].map(a => `<ellipse cx="0" cy="-10" rx="7.5" ry="10" transform="rotate(${a})" fill="#fff3a6" ${L}/>`).join("")}<circle r="6.5" fill="#f5a04c" ${L}/></g>`;
      case "star": return `<path d="M0 -17 L5 -5.5 17 -4.5 8 3.5 11 16 0 9.5 -11 16 -8 3.5 -17 -4.5 -5 -5.5Z" fill="#f5c84c" ${L}/>`;
      case "crown": return `<g transform="translate(0 -4)"><path d="M-24 0 L-27 -26 -12 -12 0 -32 12 -12 27 -26 24 0Z" fill="#f5c84c" ${L}/><circle cx="0" cy="-10" r="3.5" fill="#e0485a" ${L} stroke-width="2"/><path d="M-24 0h48" ${L}/></g>`;
      case "beret": return `<g transform="translate(6 -2) rotate(-10)"><path d="M-40 2 C-42 -22 38 -26 40 0 C30 8 -30 8 -40 2Z" fill="#d45a78" ${L}/><path d="M2 -20 q2 -8 6 -9" ${L} fill="none"/></g>`;
      case "santa": return `<g transform="translate(4 -2) rotate(-8)"><path d="M-34 0 C-30 -40 18 -56 40 -26 C30 -30 22 -30 18 -22 L34 0Z" fill="#e0485a" ${L}/><rect x="-40" y="-8" width="80" height="16" rx="8" fill="#fffdf8" ${L}/><circle cx="42" cy="-28" r="9" fill="#fffdf8" ${L}/></g>`;
      case "cat": { const c = body === "blue" ? "#c5d7f3" : body === "pink" ? "#f7c6d2" : "#fffaf1"; return `<g><path d="M-40 8 L-36 -26 -12 0Z" fill="${c}" ${L}/><path d="M-34 0 L-32 -16 -20 -2Z" fill="#f4a7b9"/><path d="M40 8 L36 -26 12 0Z" fill="${c}" ${L}/><path d="M34 0 L32 -16 20 -2Z" fill="#f4a7b9"/></g>`; }
      case "glasses": return `<g fill="rgba(255,255,255,.25)"><circle cx="-19" cy="0" r="13" ${L}/><circle cx="19" cy="0" r="13" ${L}/><path d="M-6 -1 q6 -5 12 0" ${L} fill="none"/></g>`;
      case "hearts": return `<g><path d="${HEARTP}" transform="translate(-19 2) scale(1.9)" fill="rgba(240,96,126,.55)" ${L} stroke-width="1.6"/><path d="${HEARTP}" transform="translate(19 2) scale(1.9)" fill="rgba(240,96,126,.55)" ${L} stroke-width="1.6"/><path d="M-4 -2 q4 -4 8 0" ${L} fill="none"/></g>`;
      case "shades": return `<g><path d="M-33 -8 h27 q2 14 -12 16 q-15 0 -15 -16Z" fill="#3b2a24" ${L}/><path d="M6 -8 h27 q0 16 -15 16 q-14 -2 -12 -16Z" fill="#3b2a24" ${L}/><path d="M-6 -6 h12" ${L}/><path d="M-26 -4 l6 0" stroke="#fff" stroke-width="2" stroke-linecap="round"/></g>`;
      case "cheeks": return `<g><path d="${HEARTP}" transform="translate(-32 18) scale(.9)" fill="#f26d86" ${L} stroke-width="1.4"/><path d="${HEARTP}" transform="translate(32 18) scale(.9)" fill="#f26d86" ${L} stroke-width="1.4"/></g>`;
    }
    return "";
  }
  function accLayer(name, looks) {
    const a = ART[name];
    if (!a || !a.heads || !looks) return "";
    const W = a.w, H = a.h;
    let out = "";
    for (const [who, head] of Object.entries(a.heads)) {
      const list = looks[who] || [];
      if (!list.length) continue;
      const hw = head.w * W, s = hw / 100, cx = head.x * W, top = head.y * H, eye = top + head.h * H * 0.36;
      const dir = who === "pink" ? -1 : 1;
      for (const id of list) {
        const A = ACC[id]; if (!A) continue;
        let x = cx, y = top + 4 * s, sc = s;
        if (A.slot === "face") { y = eye; sc = s * .95; }
        else if (A.corner) { x = cx + dir * hw * .3; y = top + 6 * s; sc = s * .9; }
        else if (id === "cat") { y = top + 8 * s; }
        else { sc = s * .9; }
        out += `<g transform="translate(${x.toFixed(1)} ${y.toFixed(1)}) scale(${sc.toFixed(3)})">${accSvg(id, who)}</g>`;
      }
    }
    if (!out) return "";
    return `<svg class="acc" viewBox="0 0 ${W} ${H}" aria-hidden="true"><g filter="url(#mf-crayon)">${out}</g></svg>`;
  }
  function ensureDefs() {
    if ($("#mf-defs")) return;
    document.body.append(h("div", { id: "mf-defs", "aria-hidden": "true", style: { position: "absolute", width: 0, height: 0, overflow: "hidden" },
      html: '<svg width="0" height="0"><defs><filter id="mf-crayon" x="-10%" y="-10%" width="120%" height="120%"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="3" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="2.2" xChannelSelector="R" yChannelSelector="G"/></filter></defs></svg>' }));
  }
  function fig(name, opt = {}) {
    ensureDefs();
    const a = ART[name] || { w: 400, h: 300 };
    const box = h("div", { class: "fig" + (opt.cls ? " " + opt.cls : ""), style: { width: opt.w || "", maxWidth: opt.max || "" } });
    box.append(h("img", { src: artSrc(name), width: a.w, height: a.h, alt: opt.alt || "", draggable: "false", loading: opt.lazy ? "lazy" : null, decoding: "async" }));
    const layer = accLayer(name, opt.looks);
    if (layer) box.insertAdjacentHTML("beforeend", layer);
    return box;
  }
  function speech(name, opt = {}) {
    const a = ART[name] || {};
    const head = a.heads && a.heads[opt.who];
    const wrap = h("div", { class: "speech" });
    if (opt.text) {
      const b = h("div", { class: "bubble say" + (opt.tone ? " " + opt.tone : ""), style: { "--tail": head ? clamp(head.x * 100, 12, 88) + "%" : "50%" } },
        opt.whoLabel ? h("span", { class: "who", text: opt.whoLabel }) : null, opt.text);
      wrap.append(b);
    }
    wrap.append(fig(name, opt));
    return wrap;
  }
  function art(name) { return artSrc(name); }

  function pinPad(onFull) {
    const ins = [0, 1, 2, 3].map(i => h("input", { inputmode: "numeric", pattern: "[0-9]*", maxlength: "1", autocomplete: "one-time-code", "aria-label": "비밀번호 " + (i + 1) + "번째 숫자" }));
    const val = () => ins.map(i => i.value).join("");
    ins.forEach((inp, i) => {
      inp.addEventListener("input", () => {
        const v = inp.value.replace(/\D/g, "");
        if (v.length > 1) { v.slice(0, 4).split("").forEach((c, j) => { if (ins[j]) ins[j].value = c; }); }
        else inp.value = v;
        const nxt = ins.find(x => !x.value);
        if (nxt) nxt.focus(); else { ins[3].focus(); onFull && onFull(val()); }
      });
      inp.addEventListener("keydown", e => { if (e.key === "Backspace" && !inp.value && i > 0) { ins[i - 1].value = ""; ins[i - 1].focus(); e.preventDefault(); } });
    });
    const el = h("div", { class: "pin", role: "group", "aria-label": "숫자 4자리 비밀번호" }, ins);
    return { el, val, clear() { ins.forEach(i => (i.value = "")); ins[0].focus(); }, focus() { ins[0].focus(); } };
  }

  function qrMatrix(text, ecc = "Q") {
    if (typeof window.qrcode !== "function") throw new Error("QR 도구를 불러오지 못했어요");
    const q = window.qrcode(0, ecc);
    q.addData(text); q.make();
    const n = q.getModuleCount();
    return { n, dark: (r, c) => q.isDark(r, c) };
  }
  function drawQR(ctx, text, x, y, size, ink = "#3b2a24") {
    const m = qrMatrix(text), u = size / m.n;
    const finder = (r, c) => (r < 7 && c < 7) || (r < 7 && c >= m.n - 7) || (r >= m.n - 7 && c < 7);
    ctx.save();
    ctx.fillStyle = ink;
    for (let r = 0; r < m.n; r++) for (let c = 0; c < m.n; c++) {
      if (!m.dark(r, c) || finder(r, c)) continue;
      ctx.beginPath(); ctx.arc(x + (c + .5) * u, y + (r + .5) * u, u * .46, 0, Math.PI * 2); ctx.fill();
    }
    const rr = (px, py, w, rad) => { ctx.beginPath(); ctx.roundRect(px, py, w, w, rad); };
    for (const [r, c] of [[0, 0], [0, m.n - 7], [m.n - 7, 0]]) {
      const px = x + c * u, py = y + r * u;
      rr(px, py, 7 * u, 2.2 * u); ctx.fill();
      ctx.fillStyle = "#ffffff"; rr(px + u, py + u, 5 * u, 1.5 * u); ctx.fill();
      ctx.fillStyle = ink; rr(px + 2 * u, py + 2 * u, 3 * u, 1 * u); ctx.fill();
    }
    ctx.restore();
  }
  function qrDataUrl(text, size = 320) {
    const cv = document.createElement("canvas"); cv.width = cv.height = size;
    const x = cv.getContext("2d"); x.fillStyle = "#fff"; x.fillRect(0, 0, size, size);
    const pad = size * .08; drawQR(x, text, pad, pad, size - pad * 2);
    return cv.toDataURL("image/png");
  }

  const imgCache = {};
  function loadImg(name) {
    return imgCache[name] || (imgCache[name] = new Promise((ok, bad) => { const im = new Image(); im.onload = () => ok(im); im.onerror = bad; im.src = artSrc(name); }));
  }
  async function fonts() { try { await Promise.all([document.fonts.load('700 40px "Gaegu"'), document.fonts.load('400 20px "Gowun Dodum"')]); } catch {} }
  async function stickerCanvas(artName, url, scale = 1) {
    const a = ART[artName], im = await loadImg(artName);
    const W = Math.round(a.w * scale), H = Math.round(a.h * scale);
    const cv = document.createElement("canvas"); cv.width = W; cv.height = H;
    const x = cv.getContext("2d");
    x.drawImage(im, 0, 0, W, H);
    const q = a.qr, qx = q.x * W, qy = q.y * H, qw = q.w * W, qh = q.h * H;
    const pad = Math.min(qw, qh) * .045;
    x.fillStyle = "#ffffff";
    x.beginPath(); x.roundRect(qx - pad, qy - pad, qw + pad * 2, qh + pad * 2, pad * 1.6); x.fill();
    const side = Math.min(qw, qh) * .97;
    drawQR(x, url, qx + (qw - side) / 2, qy + (qh - side) / 2, side);
    return cv;
  }
  function label(x, text, cx, cy, w, hgt, heart) {
    x.save();
    x.fillStyle = "#fffdf8"; x.strokeStyle = "#3b2a24"; x.lineWidth = 4;
    x.beginPath(); x.roundRect(cx - w / 2, cy - hgt / 2, w, hgt, hgt / 2); x.fill(); x.stroke();
    x.fillStyle = "#3b2a24"; x.font = `700 ${Math.round(hgt * .42)}px Gaegu`; x.textAlign = "center"; x.textBaseline = "middle";
    x.fillText(text, cx + (heart ? hgt * .25 : 0), cy + 2);
    if (heart) {
      x.translate(cx - w / 2 + hgt * .55, cy); x.scale(hgt / 30, hgt / 30);
      x.fillStyle = heart; x.lineWidth = 1.6; const p = new Path2D(HEARTP); x.fill(p); x.stroke(p);
    }
    x.restore();
  }
  async function place(x, name, cx, cy, w) {
    const a = ART[name], im = await loadImg(name), hgt = w * a.h / a.w;
    x.drawImage(im, cx - w / 2, cy - hgt / 2, w, hgt);
  }
  async function packSheet(kind, codes, opt = {}) {
    await fonts();
    const W = 1181, H = 1772, cv = document.createElement("canvas"); cv.width = W; cv.height = H;
    const x = cv.getContext("2d");
    const bg = kind === "heartmori" ? "#f6e1e6" : kind === "moriting" ? "#e9eefa" : "#f3e6c9";
    x.fillStyle = bg; x.beginPath(); x.roundRect(0, 0, W, H, 40); x.fill();
    x.fillStyle = "#3b2a24"; x.textBaseline = "alphabetic";
    x.font = "700 64px Gaegu"; x.textAlign = "left";
    const title = { nemori: "네모리 기본 팩", heartmori: "하트모리 커플 팩", moriting: "모리팅 팩" }[kind];
    x.fillText(title, 70, 120);
    x.font = "400 30px 'Gowun Dodum'"; x.textAlign = "right"; x.fillStyle = "#6f5d52";
    x.fillText("#" + codes.join("  #"), W - 70, 116);
    x.strokeStyle = "#b9a48f"; x.lineWidth = 3; x.setLineDash([14, 12]); x.beginPath(); x.moveTo(60, 160); x.lineTo(W - 60, 160); x.stroke(); x.setLineDash([]);
    const url = (page, code, side) => (opt.base || Mori.pageUrl("")).replace(/[^/]*$/, "") + page + ".html?t=" + code + (side ? "&s=" + side : "");
    if (kind === "heartmori") {
      const c = codes[0];
      const a = await stickerCanvas("hm-pinkqr", url("heartmori", c, "a")), b = await stickerCanvas("hm-blueqr", url("heartmori", c, "b"));
      const sw = 470;
      await place(x, "hm-string", W / 2, 520, 300);
      x.drawImage(a, 70, 190, sw, sw * a.height / a.width);
      x.drawImage(b, W - 70 - sw, 190, sw, sw * b.height / b.width);
      x.font = "400 30px 'Gowun Dodum'"; x.fillStyle = "#6f5d52"; x.textAlign = "center";
      x.fillText("나란히 붙이면 빨간 실이 이어져요", W / 2, 830);
      const minis = ["hm-dugeun", "hm-jjok", "hm-kkal", "hm-tora", "hm-gamdong", "hm-chuka"];
      for (let i = 0; i < 6; i++) await place(x, minis[i], 220 + (i % 3) * 370, 1000 + Math.floor(i / 3) * 290, 330);
      label(x, "우리의 물건", W / 2 - 280, 1600, 480, 110, "#f26d86");
      label(x, "D+100", W / 2 + 280, 1600, 480, 110, "#6f9be0");
    } else if (kind === "nemori") {
      const big = await stickerCanvas("nm-bigqr", url("nemori", codes[0])), small = await stickerCanvas("nm-smallqr", url("nemori", codes[1] || codes[0]));
      x.drawImage(big, 60, 180, 540, 540 * big.height / big.width);
      x.drawImage(small, 650, 300, 430, 430 * small.height / small.width);
      x.font = "400 30px 'Gowun Dodum'"; x.fillStyle = "#6f5d52"; x.textAlign = "center";
      x.fillText("붙이고, 찍고, 남기기", 865, 250);
      const minis = ["nm-m1", "nm-m2", "nm-m3", "nm-m4", "nm-m5", "nm-m6"];
      for (let i = 0; i < 6; i++) await place(x, minis[i], 220 + (i % 3) * 370, 1010 + Math.floor(i / 3) * 290, 280);
      const words = ["찍어 봐요!", "추억 저장 중", "오래오래 같이", "처음 만난 날"];
      words.forEach((w, i) => label(x, w, 320 + (i % 2) * 540, 1540 + Math.floor(i / 2) * 130, 480, 100, null));
    } else {
      const c = codes[0], artName = opt.art === "blue" ? "hm-blueqr" : "hm-pinkqr";
      const s = await stickerCanvas(artName, url("moriting", c));
      x.drawImage(s, W / 2 - 300, 200, 600, 600 * s.height / s.width);
      x.font = "700 52px Gaegu"; x.fillStyle = "#3b2a24"; x.textAlign = "center";
      x.fillText("찍으면 짝을 찾으러 가요", W / 2, 1060);
      await place(x, "hm-dugeun", W / 2 - 250, 1300, 380);
      await place(x, "hm-string", W / 2 + 250, 1290, 330);
      label(x, "짝 찾는 중", W / 2 - 280, 1610, 480, 110, "#f26d86");
      label(x, "우리 만나요", W / 2 + 280, 1610, 480, 110, "#6f9be0");
    }
    return cv;
  }

  Object.assign(Mori, { ACC, accSvg, fig, speech, art, artSrc, pinPad, drawQR, qrDataUrl, stickerCanvas, packSheet, fonts, loadImg });
  window.Mori = Mori;
})();
