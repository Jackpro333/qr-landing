(() => {
const CONFIG = {
  SUPABASE_URL: "https://byghmpyqwqaggpcbtkgz.supabase.co",
  SUPABASE_ANON_KEY: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ5Z2htcHlxd3FhZ2dwY2J0a2d6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTQyODgzOTcsImV4cCI6MjEwOTg2NDM5N30.Xez0LUo3BhdmbkG1eODrnO6U7QcxBr5acI8aFUCxmc4",
  DIARY: "heartmori.html",
  SHOP: "heartmori-shop.html",
  ADMIN: "heartmori-admin.html",
  PAY_FN: "hm-pay"
};

const C = { ink: "#4a3832", pink: "#f7c6d2", blue: "#c5d7f3", hp: "#f07f9c", hb: "#6f9be0", red: "#e0485a", blush: "#f29bb2", star: "#f5c84b" };
const BODY = "M-49,-26 C-51,-46 -36,-48 0,-48 C36,-48 51,-46 50,-26 L51,30 C51,46 38,48 0,48 C-38,48 -52,46 -50,30Z";
const HEART = "M0,6 C-9,0 -9.5,-7.5 -4.8,-8.3 C-2.2,-8.7 -0.4,-7 0,-5.2 C0.4,-7 2.2,-8.7 4.8,-8.3 C9.5,-7.5 9,0 0,6Z";
const QRP = (() => {
  let s = "", seed = 11;
  const r = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  const fin = (x, y) => (x < 8 && y < 8) || (x > 12 && y < 8) || (x < 8 && y > 12);
  for (let y = 0; y < 21; y++) for (let x = 0; x < 21; x++) if (!fin(x, y) && r() < .46) s += `M${x},${y}h1v1h-1z`;
  const F = (x, y) => `M${x},${y}h7v7h-7zM${x + 1},${y + 1}v5h5v-5zM${x + 2},${y + 2}h3v3h-3z`;
  return { m: s, f: F(0, 0) + F(14, 0) + F(0, 14) };
})();

const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const won = n => (Number(n) || 0).toLocaleString("ko-KR") + "원";
const p2 = n => String(n).padStart(2, "0");
const ymd = d => d.getFullYear() + "-" + p2(d.getMonth() + 1) + "-" + p2(d.getDate());
const when = t => {
  if (!t) return "";
  const d = new Date(Number(t));
  return `${d.getFullYear()}.${p2(d.getMonth() + 1)}.${p2(d.getDate())} ${p2(d.getHours())}:${p2(d.getMinutes())}`;
};
const day = t => { if (!t) return ""; const d = new Date(Number(t)); return `${d.getMonth() + 1}월 ${d.getDate()}일`; };
const digits = s => String(s ?? "").replace(/\D/g, "");
const phoneFmt = s => {
  const d = digits(s);
  if (d.length === 11) return `${d.slice(0, 3)}-${d.slice(3, 7)}-${d.slice(7)}`;
  if (d.length === 10) return d.startsWith("02") ? `${d.slice(0, 2)}-${d.slice(2, 6)}-${d.slice(6)}` : `${d.slice(0, 3)}-${d.slice(3, 6)}-${d.slice(6)}`;
  if (d.length === 9) return `${d.slice(0, 2)}-${d.slice(2, 5)}-${d.slice(5)}`;
  return d;
};
const LS = {
  get(k, d) { try { const v = localStorage.getItem(k); return v == null ? d : JSON.parse(v); } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} },
  del(k) { try { localStorage.removeItem(k); } catch (e) {} }
};

const STATUS = {
  pending: { t: "결제 대기", c: "g", d: "결제가 아직 끝나지 않았어요" },
  waiting: { t: "입금 대기", c: "y", d: "입금을 확인하면 바로 만들기 시작해요" },
  paid: { t: "결제 완료", c: "p", d: "주문을 확인했어요. 곧 만들기 시작해요" },
  making: { t: "제작 중", c: "p", d: "둘만의 QR을 새기고 있어요" },
  shipped: { t: "배송 중", c: "b", d: "택배로 가고 있어요" },
  delivered: { t: "배송 완료", c: "b", d: "잘 도착했어요. 둘이 같이 찍어 보세요" },
  canceled: { t: "취소", c: "x", d: "취소된 주문이에요" },
  failed: { t: "결제 실패", c: "x", d: "결제가 완료되지 않았어요" }
};
const STEPS = ["paid", "making", "shipped", "delivered"];
const CARRIERS = ["CJ대한통운", "우체국택배", "한진택배", "롯데택배", "로젠택배", "경동택배", "편의점택배"];
const trackUrl = (carrier, no) => carrier && no ? "https://search.naver.com/search.naver?query=" + encodeURIComponent(carrier + " " + no) : "";
const ARTS = {
  keyring: { n: "키링", bg: "#fde5eb" },
  sticker: { n: "스티커", bg: "#e4edfb" },
  stand: { n: "스탠드", bg: "#fff1c9" },
  card: { n: "카드", bg: "#fdeee0" },
  set: { n: "선물 상자", bg: "#fde5eb" },
  gift: { n: "선물", bg: "#e4edfb" }
};

const ERR = {
  empty_cart: "장바구니가 비어 있어요",
  too_many: "주문이 너무 몰렸어요. 잠시 후 다시 시도해 주세요",
  bad_item: "상품 정보가 올바르지 않아요. 장바구니를 확인해 주세요",
  gone_item: "판매가 끝난 상품이 장바구니에 있어요",
  max_qty: x => `${x}은(는) 한 번에 그만큼 담을 수 없어요`,
  sold_out: x => `${x} 재고가 부족해요`,
  coupon_invalid: "사용할 수 없는 쿠폰이에요",
  coupon_expired: "기간이 지난 쿠폰이에요",
  coupon_used_up: "모두 사용된 쿠폰이에요",
  coupon_min: x => `${won(x)} 이상 담으면 쓸 수 있는 쿠폰이에요`,
  shop_closed: "지금은 잠시 주문을 쉬고 있어요",
  bad_pay: "결제 수단을 다시 골라 주세요",
  pay_unavailable: "이 결제 수단은 지금 쓸 수 없어요",
  bad_name: "이름을 1~20자로 적어 주세요",
  bad_phone: "휴대폰 번호를 확인해 주세요",
  bad_email: "이메일 주소를 확인해 주세요",
  bad_zip: "우편번호 5자리를 확인해 주세요",
  bad_addr: "배송지 주소를 확인해 주세요",
  too_long: "글자 수가 너무 많아요",
  bad_couple: "일기 코드를 확인해 주세요 (영문 소문자·숫자 4~16자)",
  bad_depositor: "입금자명을 적어 주세요",
  no_order: "주문을 찾을 수 없어요. 주문번호와 휴대폰 번호를 확인해 주세요",
  already_requested: "이미 취소를 요청했어요",
  cannot_cancel: "이 단계에서는 취소할 수 없어요. 고객센터로 문의해 주세요",
  not_admin: "관리자 권한이 없는 계정이에요",
  bad_transition: "지금 상태에서는 그 단계로 바꿀 수 없어요",
  need_tracking: "택배사와 송장번호를 먼저 저장해 주세요",
  bad_id: "상품 ID는 영문 소문자, 숫자, - 로 2~32자예요",
  bad_code: "쿠폰 코드는 영문 대문자와 숫자 3~20자예요",
  no_couple: "그 코드의 일기가 없어요",
  bad_seat: "자리를 다시 골라 주세요",
  amount_mismatch: "결제 금액이 주문과 달라요",
  AMOUNT_MISMATCH: "결제 금액이 주문 금액과 달라요",
  NO_SECRET: "결제 서버 키가 아직 등록되지 않았어요",
  NOT_ADMIN: "관리자만 환불할 수 있어요",
  PAY_PROCESS_CANCELED: "결제를 취소했어요",
  PAY_PROCESS_ABORTED: "결제가 중단됐어요",
  REJECT_CARD_COMPANY: "카드사에서 결제를 거절했어요"
};
function errText(e) {
  const raw = String(e?.message ?? e ?? "");
  if (/Could not find the function|PGRST202|does not exist/.test(raw)) return "상점 SQL(heartmori-shop.sql)을 Supabase에서 먼저 실행해 주세요";
  if (/Failed to fetch|NetworkError|Load failed/.test(raw)) return "인터넷 연결을 확인해 주세요";
  if (/FunctionsFetchError|Failed to send a request/.test(raw)) return "결제 서버(hm-pay)에 연결하지 못했어요";
  const i = raw.indexOf(":");
  const code = i > 0 ? raw.slice(0, i) : raw;
  const arg = i > 0 ? raw.slice(i + 1) : "";
  const m = ERR[code];
  if (typeof m === "function") return m(arg);
  if (m) return m;
  return e?.friendly || raw || "잠시 후 다시 시도해 주세요";
}

const heart = (x, y, k, f) => `<path transform="translate(${x} ${y}) scale(${k})" d="${HEART}" fill="${f}" stroke="${C.ink}" stroke-width="2" vector-effect="non-scaling-stroke" stroke-linejoin="round"/>`;
const star = (x, y, k) => `<path d="M${x},${y - 6 * k} Q${x + 1.3 * k},${y - 1.3 * k} ${x + 6 * k},${y} Q${x + 1.3 * k},${y + 1.3 * k} ${x},${y + 6 * k} Q${x - 1.3 * k},${y + 1.3 * k} ${x - 6 * k},${y} Q${x - 1.3 * k},${y - 1.3 * k} ${x},${y - 6 * k}Z" fill="${C.star}" stroke="${C.ink}" stroke-width="1.3"/>`;
const qrMini = (x, y, size, bg = "#fff") => {
  const k = size / 21;
  return `<g transform="translate(${x} ${y})"><rect x="${-size / 2 - 4}" y="${-size / 2 - 4}" width="${size + 8}" height="${size + 8}" rx="5" fill="${bg}" class="ln"/><g transform="translate(${-size / 2} ${-size / 2}) scale(${k})" fill="${C.ink}"><path d="${QRP.f}" fill-rule="evenodd"/><path d="${QRP.m}"/></g></g>`;
};
function face(kind) {
  const e = kind === "happy"
    ? `<path d="M-20.5,-2.5 Q-15,-10 -9.5,-2.5" class="ln o"/><path d="M9.5,-2.5 Q15,-10 20.5,-2.5" class="ln o"/>`
    : kind === "dot"
      ? `<circle cx="-15" cy="-5" r="3.4" fill="${C.ink}"/><circle cx="15" cy="-5" r="3.4" fill="${C.ink}"/><circle cx="-14" cy="-6.2" r="1.1" fill="#fff"/><circle cx="16" cy="-6.2" r="1.1" fill="#fff"/>`
      : `<path d="M-20.5,-5 Q-15,-0.5 -9.5,-5" class="ln o"/><path d="M9.5,-5 Q15,-0.5 20.5,-5" class="ln o"/>`;
  const m = kind === "dot" ? `<ellipse cx="0" cy="10" rx="2.6" ry="3.2" fill="#7b3f3f"/>` : `<path d="M-6,8 Q0,14 6,8" class="ln o"/>`;
  return `<ellipse cx="-30" cy="7" rx="8" ry="5" fill="${C.blush}" opacity=".7"/><ellipse cx="30" cy="7" rx="8" ry="5" fill="${C.blush}" opacity=".7"/>${e}${m}`;
}
function mini(x, y, k, who, f = "closed", o = {}) {
  const fill = who === "pink" ? C.pink : C.blue, hc = who === "pink" ? C.hp : C.hb, s = who === "pink" ? 1 : -1;
  const ant = o.noAnt ? "" : `<path d="M0,-47 Q${-3 * s},-57 ${s},-64" class="ln o"/>${heart(s, -70, .9, hc)}`;
  const feet = o.noFeet ? "" : `<ellipse cx="-21" cy="48" rx="10" ry="5.5" fill="${fill}" class="ln"/><ellipse cx="21" cy="48" rx="10" ry="5.5" fill="${fill}" class="ln"/>`;
  const arms = o.arms ? `<ellipse cx="${-52 + (o.armIn ? 6 : 0)}" cy="14" rx="7" ry="8" fill="${fill}" class="ln"/><ellipse cx="${52 - (o.armIn ? 6 : 0)}" cy="14" rx="7" ry="8" fill="${fill}" class="ln"/>` : "";
  return `<g transform="translate(${x} ${y}) scale(${k}) rotate(${o.r || 0})">${ant}${feet}${arms}<path d="${BODY}" fill="${fill}" class="ln"/>${face(f)}</g>`;
}
function artSVG(kind, o = {}) {
  let g = "";
  switch (kind) {
    case "keyring":
      g = `<circle cx="100" cy="18" r="11" class="ln o" stroke-width="3"/>
        <path d="M93,27 Q80,40 68,48 M107,27 Q122,38 134,44" class="ln o"/>
        <circle cx="66" cy="54" r="6" class="ln o"/><circle cx="136" cy="50" r="6" class="ln o"/>
        <circle cx="66" cy="98" r="40" fill="#fff" class="ln"/><circle cx="66" cy="98" r="33" fill="${ARTS.keyring.bg}"/>
        ${mini(66, 104, .5, "pink", "closed", { noAnt: true })}
        <circle cx="136" cy="94" r="40" fill="#fff" class="ln"/><circle cx="136" cy="94" r="33" fill="#e4edfb"/>
        ${qrMini(136, 94, 32)}${heart(166, 60, 1.1, C.red)}`;
      break;
    case "sticker":
      g = `<g transform="rotate(-10 70 80)"><rect x="28" y="40" width="80" height="80" rx="16" fill="#e4edfb" class="ln"/>${mini(68, 84, .55, "blue", "happy", { noAnt: true, noFeet: true })}</g>
        <g transform="rotate(8 130 76)"><rect x="92" y="32" width="80" height="80" rx="16" fill="#fde5eb" class="ln"/>${mini(132, 76, .55, "pink", "closed", { noAnt: true, noFeet: true })}</g>
        <g transform="rotate(-4 108 118)"><rect x="80" y="92" width="56" height="50" rx="10" fill="#fff" class="ln"/>${qrMini(108, 117, 26, "#fff")}<path d="M120,92 Q136,92 136,106 Q124,108 120,92Z" fill="#f4e2bd" class="ln"/></g>
        ${star(30, 30, 1.2)}${star(180, 128, 1)}`;
      break;
    case "stand":
      g = `<rect x="26" y="20" width="148" height="112" rx="22" fill="rgba(255,255,255,.55)" stroke="#d9c9a8" stroke-width="2" stroke-dasharray="5 5"/>
        <ellipse cx="100" cy="134" rx="78" ry="12" fill="#f4e2bd" class="ln"/>
        ${mini(66, 84, .6, "pink", "closed", { arms: true, armIn: true })}${mini(134, 84, .6, "blue", "closed", { arms: true, armIn: true })}
        ${qrMini(100, 96, 22)}${heart(100, 34, 1.3, C.red)}`;
      break;
    case "card":
      g = `<rect x="34" y="66" width="132" height="70" rx="6" fill="#fff3dc" class="ln"/>
        <g transform="rotate(-6 100 56)"><rect x="52" y="14" width="96" height="84" rx="6" fill="#fff" class="ln"/>${qrMini(78, 46, 24)}<path d="M100,36 h34 M100,46 h28 M100,56 h32" stroke="#d6bf98" stroke-width="3" stroke-linecap="round"/>${heart(118, 76, 1.2, C.hp)}</g>
        <path d="M34,66 L100,108 L166,66 L166,136 L34,136Z" fill="#fde5eb" class="ln"/><path d="M34,136 L86,98 M166,136 L114,98" class="ln o"/>
        ${heart(100, 112, 1.1, C.red)}`;
      break;
    case "set":
    case "gift":
      {
        const box = kind === "set" ? "#f7c6d2" : "#c5d7f3", rib = kind === "set" ? C.red : C.hb;
        g = `${kind === "set" ? mini(44, 64, .42, "pink", "happy", { r: -14 }) + mini(156, 62, .42, "blue", "happy", { r: 14 }) : ""}
          <rect x="44" y="70" width="112" height="66" rx="6" fill="${box}" class="ln"/>
          <rect x="38" y="56" width="124" height="20" rx="6" fill="${box}" class="ln"/>
          <rect x="92" y="56" width="16" height="80" fill="${rib}" class="ln"/>
          <path d="M100,56 C78,30 62,44 76,54 C82,58 92,58 100,56Z M100,56 C122,30 138,44 124,54 C118,58 108,58 100,56Z" fill="${rib}" class="ln"/>
          <circle cx="100" cy="55" r="6" fill="${C.star}" class="ln"/>
          ${kind === "set" ? qrMini(130, 104, 18, "#fff") : heart(130, 104, 1.6, "#fff")}${star(30, 30, 1.1)}${star(172, 26, 1.3)}`;
      }
      break;
    default:
      g = heart(100, 75, 5, C.red);
  }
  return `<svg viewBox="0 0 200 150" class="art" role="img" aria-label="${esc(o.label || (ARTS[kind] || {}).n || "상품")}"><g filter="url(#crayon)">${g}</g></svg>`;
}
function heroSVG() {
  return `<svg viewBox="0 0 300 180" class="art hero-art" role="img" aria-label="분홍이와 파랑이가 QR 키링을 같이 들고 있어요"><g filter="url(#crayon)">
    ${mini(104, 104, .9, "pink", "closed", { arms: true, r: 4 })}${mini(196, 104, .9, "blue", "closed", { arms: true, r: -4 })}
    <path d="M150,58 L150,92" class="ln o"/><circle cx="150" cy="52" r="7" class="ln o"/>
    <circle cx="150" cy="118" r="30" fill="#fff" class="ln"/>${qrMini(150, 118, 28, "#fff")}
    ${heart(150, 28, 1.6, C.red)}${star(40, 40, 1.4)}${star(262, 46, 1.2)}${star(250, 150, .9)}</g></svg>`;
}
const CRAYON = `<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs><filter id="crayon" x="-6%" y="-6%" width="112%" height="112%"><feTurbulence type="fractalNoise" baseFrequency="0.85" numOctaves="2" seed="4" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="2.2" xChannelSelector="R" yChannelSelector="G"/></filter></defs></svg>`;

function price(products, settings, coupons, items, couponCode) {
  if (!Array.isArray(items) || !items.length) throw new Error("empty_cart");
  if (items.length > 20) throw new Error("too_many");
  const seen = new Set(), lines = [];
  let sub = 0, first = null;
  for (const it of items) {
    if (!it || !it.id || seen.has(it.id)) throw new Error("bad_item");
    seen.add(it.id);
    const p = products.find(x => x.id === it.id && x.active !== false);
    if (!p) throw new Error("gone_item:" + it.id);
    const q = Number(it.qty);
    if (!Number.isInteger(q) || q < 1) throw new Error("bad_item");
    if (q > p.max) throw new Error("max_qty:" + p.name);
    if (p.stock != null && q > p.stock) throw new Error("sold_out:" + p.name);
    lines.push({ id: p.id, name: p.name, price: p.price, qty: q, line: p.price * q, art: p.art, qr: p.qr });
    sub += p.price * q;
    if (!first) first = p.name;
  }
  const ship = settings.free_ship_over > 0 && sub >= settings.free_ship_over ? 0 : settings.ship_fee;
  let disc = 0, cp = null;
  const code = String(couponCode || "").trim().toUpperCase();
  if (code) {
    const c = coupons.find(x => x.code === code);
    if (!c || !c.active) throw new Error("coupon_invalid");
    if (c.expires && c.expires < ymd(new Date())) throw new Error("coupon_expired");
    if (c.max_uses != null && c.used >= c.max_uses) throw new Error("coupon_used_up");
    if (sub < c.min) throw new Error("coupon_min:" + c.min);
    disc = c.kind === "pct" ? Math.floor(sub * c.value / 100 / 10) * 10 : Math.min(c.value, sub);
    cp = { code: c.code, kind: c.kind, value: c.value };
  }
  return {
    items: lines, subtotal: sub, ship_fee: ship, discount: disc, amount: sub - disc + ship, coupon: cp,
    order_name: lines.length > 1 ? `${first} 외 ${lines.length - 1}건` : first,
    free_ship_over: settings.free_ship_over, ship_base: settings.ship_fee
  };
}

const Demo = (() => {
  const K = "hm-shop-demo-v1";
  const rnd = (n, set) => { let s = ""; for (let i = 0; i < n; i++) s += set[Math.floor(Math.random() * set.length)]; return s; };
  const ono = t => { const d = new Date(t); return "HM" + String(d.getFullYear()).slice(2) + p2(d.getMonth() + 1) + p2(d.getDate()) + "-" + rnd(6, "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"); };
  const PRODUCTS = [
    { id: "qr-keyring", name: "커플 QR 키링 2개", summary: "분홍이와 파랑이가 하나씩, 찍으면 우리 일기로", body: "두 사람이 하나씩 나눠 다는 아크릴 키링이에요.\n뒷면에 우리 일기로 바로 이어지는 QR이 새겨져요.\n지름 5cm · 양면 인쇄 · 은색 고리", price: 14900, list_price: 18000, art: "keyring", badge: "인기", stock: null, max: 10, qr: true, active: true, sort: 10 },
    { id: "qr-sticker", name: "우리 QR 스티커 12장", summary: "폰 케이스, 다이어리, 선물 상자에 쏙", body: "방수 코팅 스티커 12장이에요. 4가지 표정 × 3장.\n어디에 붙여도 찍으면 우리 일기가 열려요.", price: 6900, list_price: null, art: "sticker", badge: "", stock: null, max: 10, qr: true, active: true, sort: 20 },
    { id: "qr-stand", name: "아크릴 스탠드", summary: "책상 위에 둘이 나란히", body: "분홍이와 파랑이가 QR을 같이 들고 있는 스탠드예요.\n높이 10cm · 받침대 포함", price: 19800, list_price: null, art: "stand", badge: "신상", stock: 7, max: 5, qr: true, active: true, sort: 30 },
    { id: "qr-card", name: "기념일 QR 카드", summary: "봉투 속 카드에 한 줄 편지와 QR", body: "원하는 한 줄을 적어 보내 드려요.\n카드를 찍으면 둘의 일기와 오늘의 봉투가 열려요.", price: 4500, list_price: null, art: "card", badge: "", stock: null, max: 10, qr: true, active: true, sort: 40 },
    { id: "qr-box", name: "하트모리 커플 박스", summary: "키링 + 스티커 + 카드를 한 상자에", body: "키링 2개, 스티커 12장, 기념일 카드를 리본 상자에 담았어요.\n100일, 1주년 선물로 가장 많이 골라요.", price: 24900, list_price: 26300, art: "set", badge: "세트", stock: null, max: 5, qr: true, active: true, sort: 50 }
  ];
  const SETTINGS = {
    shop_open: true, notice: "데모 상점이에요. 실제로 결제되거나 배송되지 않아요.", toss_client_key: "demo",
    bank_name: "하트은행", bank_account: "123-456-789012", bank_holder: "하트모리", bank_days: 3,
    ship_fee: 3000, free_ship_over: 30000,
    biz_name: "하트모리", biz_owner: "김하트", biz_no: "000-00-00000", biz_mail_no: "제0000-서울가나-0000호",
    biz_address: "서울특별시 어딘가 하트로 1", biz_phone: "02-000-0000", biz_email: "hello@heartmori.example"
  };
  function sampleOrders(products) {
    const now = Date.now(), H = 3600e3, D = 24 * H;
    const names = ["김하트", "이파랑", "박분홍", "최우리", "정둘이", "한사랑", "오설렘", "윤다정", "장몽글", "서포근"];
    const plan = [
      ["delivered", 13, [["qr-box", 1]], "toss"], ["delivered", 11, [["qr-keyring", 1], ["qr-card", 2]], "toss"],
      ["delivered", 9, [["qr-sticker", 2]], "bank"], ["shipped", 6, [["qr-keyring", 2]], "toss"],
      ["shipped", 4, [["qr-stand", 1], ["qr-card", 1]], "toss"], ["making", 3, [["qr-box", 1]], "toss"],
      ["paid", 1, [["qr-keyring", 1], ["qr-sticker", 1]], "toss"], ["paid", 0.2, [["qr-box", 2]], "toss"],
      ["waiting", 0.5, [["qr-card", 3]], "bank"], ["canceled", 5, [["qr-sticker", 1]], "bank"], ["pending", 0.1, [["qr-keyring", 1]], "toss"]
    ];
    return plan.map(([st, ago, its, pay], i) => {
      const t = now - ago * D;
      const items = its.map(([id, q]) => { const p = products.find(x => x.id === id); return { id, name: p.name, price: p.price, qty: q, line: p.price * q, art: p.art, qr: p.qr }; });
      const sub = items.reduce((a, b) => a + b.line, 0), ship = sub >= 30000 ? 0 : 3000;
      const sold = ["paid", "making", "shipped", "delivered"].includes(st);
      const logs = [{ status: pay === "bank" ? "waiting" : "pending", note: pay === "bank" ? "무통장 입금 주문" : "결제 대기", actor: "buyer", t }];
      if (sold || st === "shipped" || st === "delivered") logs.push({ status: "paid", note: pay === "bank" ? "입금 확인" : "카드 결제 완료", actor: pay === "bank" ? "admin@heartmori.example" : "toss", t: t + 2 * 60e3 });
      if (["making", "shipped", "delivered"].includes(st)) logs.push({ status: "making", note: "", actor: "admin@heartmori.example", t: t + 0.5 * D });
      if (["shipped", "delivered"].includes(st)) logs.push({ status: "shipped", note: "", actor: "admin@heartmori.example", t: t + 1.2 * D });
      if (st === "delivered") logs.push({ status: "delivered", note: "", actor: "admin@heartmori.example", t: t + 2.5 * D });
      if (st === "canceled") logs.push({ status: "canceled", note: "구매자 취소", actor: "buyer", t: t + 3 * H });
      const nm = names[i % names.length];
      return {
        id: "demo-" + i, no: ono(t), key: rnd(24, "abcdef0123456789"), status: st, pay, reserved: sold || st === "waiting",
        items, name: items.length > 1 ? `${items[0].name} 외 ${items.length - 1}건` : items[0].name,
        subtotal: sub, ship_fee: ship, discount: 0, amount: sub + ship, coupon: null,
        buyer: { name: nm, phone: "0101234" + p2(10 + i) + "5" + (i % 10), email: i % 2 ? "" : `user${i}@example.com` },
        ship: { name: nm, phone: "0101234" + p2(10 + i) + "5" + (i % 10), zip: "0" + (4500 + i * 37), addr1: ["서울 마포구 와우산로 94", "부산 해운대구 해운대해변로 264", "대구 중구 동성로 12", "서울 성동구 아차산로 13"][i % 4], addr2: (101 + i) + "호", memo: i % 3 ? "문 앞에 놓아 주세요" : "" },
        couple: i % 3 === 0 ? null : ["mint2026", "sora0412", "dalbit77", "pinkblue"][i % 4], code_new: i % 3 === 0,
        card: its.some(x => x[0] === "qr-card" || x[0] === "qr-box") ? ["100일 축하해, 앞으로도 잘 부탁해", "우리 1년, 고마워", "매일 봉투 열어 보자"][i % 3] : "",
        depositor: pay === "bank" ? nm : "", bank_due: pay === "bank" ? ymd(new Date(t + 3 * D)) : null,
        method: pay === "toss" ? (i % 2 ? "간편결제 · 토스페이" : "카드") : "무통장 입금", receipt: null, vbank: null,
        carrier: ["shipped", "delivered"].includes(st) ? "CJ대한통운" : null, tracking: ["shipped", "delivered"].includes(st) ? "56781234" + p2(10 + i) + "12" : null,
        cancel_req: st === "making" ? "선물 날짜가 바뀌었어요" : null, cancel_reason: st === "canceled" ? "구매자 취소" : null, fail_reason: null,
        created: t, paid: sold ? t + 2 * 60e3 : null, shipped: ["shipped", "delivered"].includes(st) ? t + 1.2 * D : null, delivered: st === "delivered" ? t + 2.5 * D : null, canceled: st === "canceled" ? t + 3 * H : null,
        memo: i === 5 ? "포장 리본 분홍색 요청" : "", payment_key: pay === "toss" && sold ? "demo_pk_" + i : null, logs
      };
    });
  }
  function sampleCouples() {
    const now = Date.now(), D = 864e5;
    return [
      ["mint2026", "민트 머그컵", 120, true, true, 34, 52, 0.2], ["sora0412", "하늘색 우산", 410, true, true, 120, 300, 0.5],
      ["dalbit77", "달빛 키링", 45, true, true, 8, 30, 1], ["pinkblue", "커플 반지", 230, true, false, 15, 0, 6],
      ["test1234", "", 0, false, false, 0, 0, 20], ["cocoa519", "코코아 텀블러", 15, true, true, 4, 12, 0.1],
      ["haru0101", "하루 다이어리", 700, true, true, 260, 640, 2]
    ].map(([code, item, met, pink, blue, entries, answers, last], i) => ({
      code, item, met: item ? ymd(new Date(now - met * D)) : null, by: item ? (i % 2 ? "blue" : "pink") : null,
      pink, blue, created: now - (met + 1) * D, diary: item ? now - met * D : null, entries, answers, last: now - last * D, orders: i < 4 ? 1 : 0
    }));
  }
  function load() {
    let s = LS.get(K, null);
    if (!s || !s.v) {
      s = { v: 1, settings: { ...SETTINGS }, products: PRODUCTS.map(p => ({ ...p, created: Date.now() })), coupons: [{ code: "LOVE100", kind: "pct", value: 10, min: 10000, max_uses: null, used: 3, expires: null, active: true, memo: "100일 기념 10%" }, { code: "WELCOME", kind: "won", value: 2000, min: 15000, max_uses: 100, used: 41, expires: null, active: true, memo: "첫 구매 2천원" }], orders: [], couples: sampleCouples() };
      s.orders = sampleOrders(s.products);
      LS.set(K, s);
    }
    return s;
  }
  const save = s => LS.set(K, s);
  const pub = (o, full) => { const x = JSON.parse(JSON.stringify(o)); delete x.key; delete x.reserved; if (!full) { delete x.memo; delete x.payment_key; x.logs = x.logs.map(l => ({ ...l, actor: "" })); } return x; };
  const reserve = (s, o, on) => {
    if (o.reserved === on) return;
    for (const it of o.items) { const p = s.products.find(x => x.id === it.id); if (p && p.stock != null) p.stock = Math.max(0, p.stock + (on ? -it.qty : it.qty)); }
    if (o.coupon) { const c = s.coupons.find(x => x.code === o.coupon); if (c) c.used = Math.max(0, c.used + (on ? 1 : -1)); }
    o.reserved = on;
  };
  const log = (o, status, note, actor) => o.logs.push({ status, note: note || "", actor: actor || "", t: Date.now() });
  const find = (s, no, key) => {
    const o = s.orders.find(x => x.no === no);
    if (!o || !(o.key === key || (digits(key) && digits(key) === o.buyer.phone))) throw new Error("no_order");
    return o;
  };
  const wait = (v, ms = 220) => new Promise(r => setTimeout(() => r(v), ms));
  const admin = "admin@heartmori.example";
  return {
    mode: "demo",
    reset() { LS.del(K); },
    async info() {
      const s = load(), st = s.settings;
      return wait({
        open: st.shop_open, notice: st.notice, toss: st.toss_client_key,
        bank: st.bank_account ? { name: st.bank_name, account: st.bank_account, holder: st.bank_holder, days: st.bank_days } : null,
        ship_fee: st.ship_fee, free_ship_over: st.free_ship_over,
        biz: { name: st.biz_name, owner: st.biz_owner, no: st.biz_no, mail_no: st.biz_mail_no, address: st.biz_address, phone: st.biz_phone, email: st.biz_email },
        products: s.products.filter(p => p.active).sort((a, b) => a.sort - b.sort).map(({ active, sort, created, ...p }) => p)
      }, 120);
    },
    async quote(items, coupon) { const s = load(); return wait(price(s.products, s.settings, s.coupons, items, coupon), 120); },
    async create(items, coupon, b, pay) {
      const s = load(), st = s.settings;
      if (!st.shop_open) throw new Error("shop_closed");
      if (!["toss", "bank"].includes(pay)) throw new Error("bad_pay");
      if ((pay === "toss" && !st.toss_client_key) || (pay === "bank" && !st.bank_account)) throw new Error("pay_unavailable");
      const name = String(b.name || "").trim(), sname = String(b.ship_name || b.name || "").trim();
      const phone = digits(b.phone), sphone = digits(b.ship_phone || b.phone);
      if (!name || name.length > 20 || !sname || sname.length > 20) throw new Error("bad_name");
      if (!/^01\d{8,9}$/.test(phone) || !/^0\d{8,10}$/.test(sphone)) throw new Error("bad_phone");
      if (b.email && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(b.email)) throw new Error("bad_email");
      if (!/^\d{5}$/.test(digits(b.zip))) throw new Error("bad_zip");
      if (String(b.addr1 || "").trim().length < 2) throw new Error("bad_addr");
      const code = String(b.couple || "").trim().toLowerCase() || null;
      if (code && !/^[a-z0-9]{4,16}$/.test(code)) throw new Error("bad_couple");
      if (pay === "bank" && !String(b.depositor || "").trim()) throw new Error("bad_depositor");
      const q = price(s.products, st, s.coupons, items, coupon), t = Date.now();
      const o = {
        id: "demo-" + t, no: ono(t), key: rnd(32, "abcdef0123456789"), status: pay === "bank" ? "waiting" : "pending", pay, reserved: false,
        items: q.items, name: q.order_name, subtotal: q.subtotal, ship_fee: q.ship_fee, discount: q.discount, amount: q.amount, coupon: q.coupon ? q.coupon.code : null,
        buyer: { name, phone, email: String(b.email || "").trim() },
        ship: { name: sname, phone: sphone, zip: digits(b.zip), addr1: String(b.addr1).trim(), addr2: String(b.addr2 || "").trim(), memo: String(b.memo || "").trim() },
        couple: code, code_new: !code, card: String(b.card || "").trim(), depositor: String(b.depositor || "").trim(),
        bank_due: pay === "bank" ? ymd(new Date(t + st.bank_days * 864e5)) : null, method: pay === "bank" ? "무통장 입금" : null, receipt: null, vbank: null,
        carrier: null, tracking: null, cancel_req: null, cancel_reason: null, fail_reason: null,
        created: t, paid: null, shipped: null, delivered: null, canceled: null, memo: "", payment_key: null, logs: []
      };
      log(o, o.status, pay === "bank" ? "무통장 입금 주문" : "결제 대기", "buyer");
      if (pay === "bank") reserve(s, o, true);
      s.orders.unshift(o);
      save(s);
      return wait({ no: o.no, key: o.key, amount: o.amount, name: o.name, status: o.status });
    },
    async confirm(paymentKey, no, amount, method) {
      const s = load(), o = s.orders.find(x => x.no === no);
      if (!o) throw new Error("no_order");
      if (Number(amount) !== o.amount) throw new Error("AMOUNT_MISMATCH");
      if (o.status === "pending" || o.status === "failed") {
        o.status = "paid"; o.paid = Date.now(); o.payment_key = paymentKey; o.method = method || "카드";
        reserve(s, o, true); log(o, "paid", o.method + " 결제 완료", "toss"); save(s);
      }
      return wait({ ok: true, order: pub(o) }, 600);
    },
    async fail(no, reason) { const s = load(), o = s.orders.find(x => x.no === no); if (o && o.status === "pending") { o.status = "failed"; o.fail_reason = reason; log(o, "failed", reason, "toss"); save(s); } },
    async view(no, key) { const s = load(); return wait(pub(find(s, no, key))); },
    async cancelMine(no, key, reason) {
      const s = load(), o = find(s, no, key), r = String(reason || "").trim();
      if (["pending", "waiting"].includes(o.status)) { reserve(s, o, false); o.status = "canceled"; o.canceled = Date.now(); o.cancel_reason = r || "구매자 취소"; log(o, "canceled", r || "구매자 취소", "buyer"); }
      else if (["paid", "making"].includes(o.status)) { if (o.cancel_req) throw new Error("already_requested"); o.cancel_req = r || "취소를 원해요"; log(o, o.status, "취소 요청: " + o.cancel_req, "buyer"); }
      else throw new Error("cannot_cancel");
      save(s);
      return wait(pub(o));
    },
    async adminMe() { return { admin: true, email: admin }; },
    async dashboard() {
      const s = load(), sold = ["paid", "making", "shipped", "delivered"], today = ymd(new Date());
      const by = (o, n) => o.paid && ymd(new Date(o.paid)) > ymd(new Date(Date.now() - n * 864e5));
      const S = s.orders.filter(o => sold.includes(o.status));
      const sum = a => a.reduce((x, o) => x + o.amount, 0);
      const counts = {}; for (const o of s.orders) counts[o.status] = (counts[o.status] || 0) + 1;
      const daily = []; for (let i = 13; i >= 0; i--) { const d = ymd(new Date(Date.now() - i * 864e5)); const L = S.filter(o => ymd(new Date(o.paid)) === d); daily.push({ day: d, amount: sum(L), count: L.length }); }
      const top = {}; for (const o of S.filter(o => by(o, 30))) for (const it of o.items) { top[it.id] = top[it.id] || { id: it.id, name: it.name, qty: 0, amount: 0 }; top[it.id].qty += it.qty; top[it.id].amount += it.line; }
      return wait({
        today,
        sales: { today: sum(S.filter(o => ymd(new Date(o.paid)) === today)), d7: sum(S.filter(o => by(o, 7))), d30: sum(S.filter(o => by(o, 30))), all: sum(S), orders30: S.filter(o => by(o, 30)).length },
        counts,
        todo: { ship: s.orders.filter(o => ["paid", "making"].includes(o.status)).length, deposit: counts.waiting || 0, cancel: s.orders.filter(o => o.cancel_req && ["paid", "making"].includes(o.status)).length, newcode: s.orders.filter(o => o.code_new && !o.couple && ["paid", "making"].includes(o.status)).length },
        daily, top: Object.values(top).sort((a, b) => b.qty - a.qty).slice(0, 5),
        couples: { total: s.couples.length, diaries: s.couples.filter(c => c.diary).length, paired: s.couples.filter(c => c.pink && c.blue).length, new7: s.couples.filter(c => c.created > Date.now() - 7 * 864e5).length, active7: s.couples.filter(c => c.last > Date.now() - 7 * 864e5).length, entries: s.couples.reduce((a, c) => a + c.entries, 0), answers_today: 9 }
      });
    },
    async orders(status, q, limit, offset) {
      const s = load(), Q = String(q || "").trim().toLowerCase(), dq = digits(q);
      const L = s.orders.filter(o => (!status || status === "all" || (status === "todo" && ["paid", "making"].includes(o.status)) || (status === "cancel_req" && o.cancel_req && ["paid", "making"].includes(o.status)) || (status === "newcode" && o.code_new && !o.couple && ["paid", "making"].includes(o.status)) || o.status === status)
        && (!Q || o.no.toLowerCase().includes(Q) || o.buyer.name.includes(q.trim()) || o.ship.name.includes(q.trim()) || (dq && o.buyer.phone.includes(dq)) || (o.couple || "").includes(Q) || o.name.toLowerCase().includes(Q) || (o.tracking || "").includes(Q)))
        .sort((a, b) => b.created - a.created);
      return wait({ total: L.length, rows: L.slice(offset || 0, (offset || 0) + (limit || 50)).map(o => pub(o, true)) });
    },
    async orderSet(id, patch) {
      const s = load(), o = s.orders.find(x => x.id === id);
      if (!o) throw new Error("no_order");
      if ("memo" in patch) o.memo = String(patch.memo || "").slice(0, 500);
      if ("carrier" in patch || "tracking" in patch) { o.carrier = patch.carrier ?? o.carrier ?? null; o.tracking = digits(patch.tracking ?? o.tracking) || null; }
      if ("couple" in patch) { const c = String(patch.couple || "").trim().toLowerCase() || null; if (c && !/^[a-z0-9]{4,16}$/.test(c)) throw new Error("bad_couple"); o.couple = c; log(o, o.status, c ? "QR 코드 " + c : "QR 코드 비움", admin); }
      if (patch.clear_req) { o.cancel_req = null; log(o, o.status, "취소 요청 반려" + (patch.note ? ": " + patch.note : ""), admin); }
      const to = patch.status;
      if (to && to !== o.status) {
        const ok = (o.status === "waiting" && ["paid", "canceled"].includes(to)) || (o.status === "pending" && to === "canceled") || (o.status === "failed" && to === "canceled")
          || (o.status === "paid" && ["making", "shipped"].includes(to)) || (o.status === "making" && ["paid", "shipped"].includes(to))
          || (o.status === "shipped" && ["making", "delivered"].includes(to)) || (o.status === "delivered" && to === "shipped")
          || (["paid", "making"].includes(o.status) && to === "canceled" && o.pay === "bank");
        if (!ok) throw new Error("bad_transition");
        if (to === "shipped" && (!o.carrier || !o.tracking)) throw new Error("need_tracking");
        if (to === "canceled") { reserve(s, o, false); o.canceled = Date.now(); o.cancel_reason = patch.note || "관리자 취소"; o.cancel_req = null; }
        if (to === "paid" && o.status === "waiting") { reserve(s, o, true); o.paid = o.paid || Date.now(); }
        if (to === "shipped") o.shipped = Date.now();
        if (to === "delivered") o.delivered = Date.now();
        o.status = to; log(o, to, patch.note || "", admin);
      }
      save(s);
      return wait(pub(o, true));
    },
    async refund(no, reason) {
      const s = load(), o = s.orders.find(x => x.no === no);
      if (!o) throw new Error("no_order");
      if (o.pay !== "toss" || !o.payment_key) throw new Error("bad_pay");
      reserve(s, o, false); o.status = "canceled"; o.canceled = Date.now(); o.cancel_reason = reason || "관리자 환불"; o.cancel_req = null;
      log(o, "canceled", "환불 · " + (reason || "관리자 환불"), admin); save(s);
      return wait({ ok: true, order: pub(o, true) }, 500);
    },
    async ping() { return { ok: true, toss: true, mode: "demo" }; },
    async products() { const s = load(); return wait(s.products.slice().sort((a, b) => a.sort - b.sort).map(p => ({ ...p, sold: s.orders.filter(o => ["paid", "making", "shipped", "delivered"].includes(o.status)).reduce((a, o) => a + o.items.filter(i => i.id === p.id).reduce((x, i) => x + i.qty, 0), 0) }))); },
    async productSave(p) {
      const s = load(), id = String(p.id || "").trim().toLowerCase();
      if (!/^[a-z0-9-]{2,32}$/.test(id)) throw new Error("bad_id");
      const v = { id, name: String(p.name || "").trim(), summary: p.summary || "", body: p.body || "", price: Number(p.price), list_price: p.list_price === "" || p.list_price == null ? null : Number(p.list_price), art: p.art || "keyring", badge: p.badge || "", stock: p.stock === "" || p.stock == null ? null : Number(p.stock), max: Number(p.max) || 10, qr: p.qr !== false, active: p.active !== false, sort: Number(p.sort) || 0 };
      if (!v.name || !(v.price >= 100)) throw new Error("bad_item");
      const i = s.products.findIndex(x => x.id === id);
      if (i >= 0) s.products[i] = { ...s.products[i], ...v }; else s.products.push({ ...v, created: Date.now() });
      save(s);
      return wait(true);
    },
    async productDel(id) { const s = load(); s.products = s.products.filter(p => p.id !== id); save(s); return wait(true); },
    async coupons() { return wait(load().coupons); },
    async couponSave(c) {
      const s = load(), code = String(c.code || "").trim().toUpperCase();
      if (!/^[A-Z0-9]{3,20}$/.test(code)) throw new Error("bad_code");
      const v = { code, kind: c.kind, value: Number(c.value), min: Number(c.min) || 0, max_uses: c.max_uses === "" || c.max_uses == null ? null : Number(c.max_uses), expires: c.expires || null, active: c.active !== false, memo: c.memo || "" };
      const i = s.coupons.findIndex(x => x.code === code);
      if (i >= 0) s.coupons[i] = { ...s.coupons[i], ...v }; else s.coupons.unshift({ ...v, used: 0 });
      save(s);
      return wait(true);
    },
    async couponDel(code) { const s = load(); s.coupons = s.coupons.filter(c => c.code !== code); save(s); return wait(true); },
    async settings() { return wait({ ...load().settings }); },
    async settingsSave(p) { const s = load(); for (const k of Object.keys(s.settings)) if (k in p) s.settings[k] = typeof s.settings[k] === "number" ? Number(p[k]) : typeof s.settings[k] === "boolean" ? !!p[k] : String(p[k] ?? ""); save(s); return wait(true); },
    async couples(q, limit, offset) { const s = load(), Q = String(q || "").toLowerCase(); const L = s.couples.filter(c => !Q || c.code.includes(Q) || (c.item || "").toLowerCase().includes(Q)); return wait({ total: L.length, rows: L.slice(offset || 0, (offset || 0) + (limit || 50)) }); },
    async seatReset(code, seat) { const s = load(), c = s.couples.find(x => x.code === code); if (!c) throw new Error("no_couple"); c[seat] = false; save(s); return wait(true); },
    async coupleDel(code) { const s = load(); const n = s.couples.length; s.couples = s.couples.filter(c => c.code !== code); if (s.couples.length === n) throw new Error("no_couple"); save(s); return wait(true); },
    async newCode() { return wait(rnd(8, "abcdefghjkmnpqrstuvwxyz23456789")); }
  };
})();

function Live(client) {
  const rpc = async (n, a) => { const { data, error } = await client.rpc(n, a || {}); if (error) throw new Error(error.message); return data; };
  const fn = async body => {
    const { data, error } = await client.functions.invoke(CONFIG.PAY_FN, { body });
    if (error) {
      let j = null;
      try { j = await error.context.json(); } catch (e) {}
      const err = new Error(j?.code || error.name || "SERVER");
      err.friendly = j?.message || "";
      throw err;
    }
    if (data && data.ok === false) { const err = new Error(data.code || "SERVER"); err.friendly = data.message || ""; throw err; }
    return data;
  };
  const toOrder = o => o;
  return {
    mode: "live",
    client,
    info: () => rpc("hm_shop_info"),
    quote: (items, coupon) => rpc("hm_quote", { p_items: items, p_coupon: coupon || null }),
    create: (items, coupon, buyer, pay) => rpc("hm_order_create", { p_items: items, p_coupon: coupon || null, p_buyer: buyer, p_pay: pay }),
    confirm: (paymentKey, orderId, amount) => fn({ action: "confirm", paymentKey, orderId, amount: Number(amount) }),
    async fail() {},
    view: async (no, key) => toOrder(await rpc("hm_order_view", { p_no: no, p_key: key })),
    cancelMine: (no, key, reason) => rpc("hm_order_cancel_mine", { p_no: no, p_key: key, p_reason: reason || "" }),
    adminMe: () => rpc("hm_admin_me"),
    dashboard: () => rpc("hm_admin_dashboard"),
    orders: (status, q, limit, offset) => rpc("hm_admin_orders", { p_status: status || "", p_q: q || "", p_limit: limit || 50, p_offset: offset || 0 }),
    orderSet: (id, patch) => rpc("hm_admin_order_set", { p_id: id, p_patch: patch }),
    refund: (no, reason) => fn({ action: "cancel", orderId: no, reason }),
    ping: () => fn({ action: "ping" }),
    products: () => rpc("hm_admin_products"),
    productSave: p => rpc("hm_admin_product_save", { p }),
    productDel: id => rpc("hm_admin_product_del", { p_id: id }),
    coupons: () => rpc("hm_admin_coupons"),
    couponSave: c => rpc("hm_admin_coupon_save", { p: c }),
    couponDel: code => rpc("hm_admin_coupon_del", { p_code: code }),
    settings: () => rpc("hm_admin_settings"),
    settingsSave: p => rpc("hm_admin_settings_save", { p }),
    couples: (q, limit, offset) => rpc("hm_admin_couples", { p_q: q || "", p_limit: limit || 50, p_offset: offset || 0 }),
    seatReset: (code, seat) => rpc("hm_admin_couple_seat_reset", { p_code: code, p_seat: seat }),
    coupleDel: code => rpc("hm_admin_couple_del", { p_code: code }),
    newCode: () => rpc("hm_admin_new_code")
  };
}

function loadScript(src) {
  return new Promise((res, rej) => {
    const had = [...document.scripts].find(s => s.src === src);
    if (had && had.dataset.ok) return res();
    const s = had || document.createElement("script");
    s.src = src; s.async = true;
    s.onload = () => { s.dataset.ok = "1"; res(); };
    s.onerror = () => rej(new Error("script_load"));
    if (!had) document.head.appendChild(s);
  });
}

function siteUrl(file) {
  const u = new URL(file, location.href);
  return u.origin + u.pathname;
}

window.HM = { CONFIG, C, esc, won, ymd, when, day, digits, phoneFmt, LS, STATUS, STEPS, CARRIERS, trackUrl, ARTS, errText, artSVG, heroSVG, mini, heart, star, qrMini, CRAYON, Demo, Live, loadScript, siteUrl };
})();
