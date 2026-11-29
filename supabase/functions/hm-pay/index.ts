import { createClient } from "npm:@supabase/supabase-js@2";

const TOSS = "https://api.tosspayments.com/v1/payments";
const URL_ = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const ANON = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
const SECRET = Deno.env.get("TOSS_SECRET_KEY") ?? "";
const ORIGINS = (Deno.env.get("ALLOWED_ORIGINS") ?? "*").split(",").map((s) => s.trim()).filter(Boolean);

const db = createClient(URL_, SERVICE, { auth: { persistSession: false } });

function cors(req: Request) {
  const o = req.headers.get("origin") ?? "";
  const allow = ORIGINS.includes("*") ? "*" : ORIGINS.includes(o) ? o : ORIGINS[0] ?? "";
  return {
    "Access-Control-Allow-Origin": allow,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

function json(req: Request, body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors(req), "Content-Type": "application/json; charset=utf-8" } });
}

function tossAuth() {
  return "Basic " + btoa(SECRET + ":");
}

async function toss(path: string, init: { method?: string; body?: unknown; idem?: string } = {}) {
  const headers: Record<string, string> = { Authorization: tossAuth(), "Content-Type": "application/json" };
  if (init.idem) headers["Idempotency-Key"] = init.idem;
  const r = await fetch(TOSS + path, {
    method: init.method ?? "GET",
    headers,
    body: init.body === undefined ? undefined : JSON.stringify(init.body),
  });
  let j: any = {};
  try { j = await r.json(); } catch { j = {}; }
  return { ok: r.ok, status: r.status, data: j };
}

async function order(no: string) {
  const { data, error } = await db.rpc("hm_pay_order", { p_no: no });
  if (error) throw new Error(error.message);
  return data as null | { id: string; no: string; status: string; amount: number; pay: string; payment_key: string | null; name: string };
}

async function mark(no: string, p: any) {
  const { data, error } = await db.rpc("hm_pay_mark", {
    p_no: no,
    p_payment_key: p.paymentKey,
    p_status: p.status,
    p_method: p.easyPay?.provider ? `${p.method} · ${p.easyPay.provider}` : p.method ?? "",
    p_receipt: p.receipt?.url ?? "",
    p_approved: p.approvedAt ?? "",
    p_total: p.totalAmount,
    p_vbank: p.virtualAccount
      ? {
          bank: p.virtualAccount.bankCode ?? p.virtualAccount.bank ?? "",
          account: p.virtualAccount.accountNumber ?? "",
          holder: p.virtualAccount.customerName ?? "",
          dueDate: p.virtualAccount.dueDate ?? "",
        }
      : null,
  });
  if (error) throw new Error(error.message);
  return data;
}

async function canceled(no: string, reason: string, actor: string) {
  const { data, error } = await db.rpc("hm_pay_canceled", { p_no: no, p_reason: reason, p_actor: actor });
  if (error) throw new Error(error.message);
  return data;
}

async function adminEmail(req: Request) {
  const auth = req.headers.get("authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return null;
  const user = createClient(URL_, ANON, { global: { headers: { Authorization: auth } }, auth: { persistSession: false } });
  const { data, error } = await user.rpc("hm_admin_me");
  if (error || !data?.admin) return null;
  return String(data.email ?? "admin");
}

async function sync(no: string, paymentKey: string) {
  const g = await toss("/" + encodeURIComponent(paymentKey));
  if (!g.ok) return { ok: false, code: g.data?.code ?? "TOSS_ERROR" };
  const p = g.data;
  if (p.orderId !== no) return { ok: false, code: "ORDER_MISMATCH" };
  if (p.status === "DONE" || p.status === "WAITING_FOR_DEPOSIT") return { ok: true, order: await mark(no, p) };
  if (p.status === "CANCELED" || p.status === "PARTIAL_CANCELED") {
    const reason = p.cancels?.[p.cancels.length - 1]?.cancelReason ?? "토스페이먼츠 취소";
    return { ok: true, order: await canceled(no, reason, "toss") };
  }
  if (p.status === "ABORTED" || p.status === "EXPIRED") {
    await db.rpc("hm_pay_fail", { p_no: no, p_reason: p.status });
    return { ok: true };
  }
  return { ok: true, status: p.status };
}

async function confirm(req: Request, b: any) {
  const no = String(b.orderId ?? "");
  const paymentKey = String(b.paymentKey ?? "");
  const amount = Number(b.amount);
  if (!/^HM[0-9]{6}-[A-Z0-9]{6}$/.test(no) || !paymentKey || paymentKey.length > 200 || !Number.isFinite(amount)) {
    return json(req, { ok: false, code: "BAD_REQUEST", message: "결제 정보가 올바르지 않아요." }, 400);
  }
  const o = await order(no);
  if (!o) return json(req, { ok: false, code: "NO_ORDER", message: "주문을 찾을 수 없어요." }, 404);
  if (o.pay !== "toss") return json(req, { ok: false, code: "BAD_PAY", message: "카드 결제 주문이 아니에요." }, 400);
  if (["paid", "making", "shipped", "delivered", "waiting"].includes(o.status) && o.payment_key === paymentKey) {
    return json(req, { ok: true, already: true, status: o.status });
  }
  if (o.status !== "pending" && o.status !== "failed") {
    return json(req, { ok: false, code: "BAD_STATE", message: "이미 처리된 주문이에요." }, 409);
  }
  if (amount !== o.amount) {
    await db.rpc("hm_pay_fail", { p_no: no, p_reason: "금액 불일치" });
    return json(req, { ok: false, code: "AMOUNT_MISMATCH", message: "결제 금액이 주문 금액과 달라요." }, 400);
  }
  const r = await toss("/confirm", { method: "POST", body: { paymentKey, orderId: no, amount }, idem: "confirm-" + no + "-" + paymentKey.slice(-12) });
  if (!r.ok) {
    if (r.data?.code === "ALREADY_PROCESSED_PAYMENT") {
      const s = await sync(no, paymentKey);
      if (s.ok) return json(req, { ok: true, already: true, order: s.order ?? null });
    }
    await db.rpc("hm_pay_fail", { p_no: no, p_reason: `${r.data?.code ?? r.status} ${r.data?.message ?? ""}`.trim() });
    return json(req, { ok: false, code: r.data?.code ?? "TOSS_ERROR", message: r.data?.message ?? "결제 승인에 실패했어요." }, 400);
  }
  const p = r.data;
  if (p.orderId !== no || p.totalAmount !== o.amount) {
    return json(req, { ok: false, code: "MISMATCH", message: "결제 정보가 주문과 맞지 않아요. 고객센터로 알려 주세요." }, 409);
  }
  if (p.status !== "DONE" && p.status !== "WAITING_FOR_DEPOSIT") {
    return json(req, { ok: false, code: p.status, message: "결제가 완료되지 않았어요." }, 400);
  }
  const ord = await mark(no, p);
  return json(req, { ok: true, order: ord, method: p.method, receipt: p.receipt?.url ?? null, vbank: p.virtualAccount ?? null });
}

async function cancel(req: Request, b: any) {
  const who = await adminEmail(req);
  if (!who) return json(req, { ok: false, code: "NOT_ADMIN", message: "관리자만 환불할 수 있어요." }, 403);
  const no = String(b.orderId ?? "");
  const reason = String(b.reason ?? "").trim().slice(0, 200) || "관리자 환불";
  const o = await order(no);
  if (!o) return json(req, { ok: false, code: "NO_ORDER", message: "주문을 찾을 수 없어요." }, 404);
  if (o.pay !== "toss" || !o.payment_key) return json(req, { ok: false, code: "BAD_PAY", message: "토스페이먼츠로 결제된 주문이 아니에요." }, 400);
  if (o.status === "canceled") return json(req, { ok: true, already: true });
  const r = await toss("/" + encodeURIComponent(o.payment_key) + "/cancel", {
    method: "POST",
    body: { cancelReason: reason },
    idem: "cancel-" + no,
  });
  if (!r.ok && r.data?.code !== "ALREADY_CANCELED_PAYMENT") {
    return json(req, { ok: false, code: r.data?.code ?? "TOSS_ERROR", message: r.data?.message ?? "환불에 실패했어요." }, 400);
  }
  const ord = await canceled(no, reason, who);
  return json(req, { ok: true, order: ord });
}

async function webhook(req: Request, b: any) {
  const d = b.data ?? b;
  const no = String(d.orderId ?? "");
  if (!/^HM[0-9]{6}-[A-Z0-9]{6}$/.test(no)) return json(req, { ok: true });
  const o = await order(no);
  if (!o) return json(req, { ok: true });
  const key = String(d.paymentKey ?? o.payment_key ?? "");
  if (!key) return json(req, { ok: true });
  const s = await sync(no, key);
  return json(req, { ok: true, synced: s.ok });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(req) });
  if (req.method !== "POST") return json(req, { ok: false, code: "METHOD" }, 405);
  let b: any = {};
  try { b = await req.json(); } catch { return json(req, { ok: false, code: "BAD_JSON" }, 400); }
  try {
    if (b.action === "ping") {
      return json(req, { ok: true, toss: SECRET.length > 0, mode: SECRET.startsWith("live_") ? "live" : SECRET ? "test" : "none" });
    }
    if (!SECRET) return json(req, { ok: false, code: "NO_SECRET", message: "결제 서버 키가 아직 등록되지 않았어요." }, 500);
    if (b.action === "confirm") return await confirm(req, b);
    if (b.action === "cancel") return await cancel(req, b);
    if (b.eventType || b.orderId || b.data) return await webhook(req, b);
    return json(req, { ok: false, code: "BAD_ACTION" }, 400);
  } catch (e) {
    return json(req, { ok: false, code: "SERVER", message: String((e as Error).message ?? e) }, 500);
  }
});
