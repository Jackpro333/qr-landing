create table if not exists public.admins (
  email text primary key
);
alter table public.admins enable row level security;
revoke all on public.admins from anon, authenticated;

create table if not exists public.hm_shop_settings (
  id int primary key default 1 check (id = 1),
  shop_open boolean not null default true,
  notice text not null default '' check (char_length(notice) <= 120),
  toss_client_key text not null default '' check (toss_client_key = '' or toss_client_key ~ '^(test|live)_[A-Za-z0-9_]{8,120}$'),
  bank_name text not null default '' check (char_length(bank_name) <= 20),
  bank_account text not null default '' check (char_length(bank_account) <= 40),
  bank_holder text not null default '' check (char_length(bank_holder) <= 20),
  bank_days int not null default 3 check (bank_days between 1 and 14),
  ship_fee int not null default 3000 check (ship_fee between 0 and 100000),
  free_ship_over int not null default 30000 check (free_ship_over between 0 and 10000000),
  biz_name text not null default '' check (char_length(biz_name) <= 40),
  biz_owner text not null default '' check (char_length(biz_owner) <= 20),
  biz_no text not null default '' check (char_length(biz_no) <= 20),
  biz_mail_no text not null default '' check (char_length(biz_mail_no) <= 40),
  biz_address text not null default '' check (char_length(biz_address) <= 120),
  biz_phone text not null default '' check (char_length(biz_phone) <= 20),
  biz_email text not null default '' check (char_length(biz_email) <= 80),
  updated_at timestamptz not null default now()
);
insert into public.hm_shop_settings (id) values (1) on conflict (id) do nothing;

create table if not exists public.hm_products (
  id text primary key check (id ~ '^[a-z0-9-]{2,32}$'),
  name text not null check (char_length(name) between 1 and 40),
  summary text not null default '' check (char_length(summary) <= 80),
  body text not null default '' check (char_length(body) <= 1000),
  price int not null check (price between 100 and 10000000),
  list_price int check (list_price is null or list_price between 100 and 10000000),
  art text not null default 'keyring' check (art in ('keyring', 'sticker', 'stand', 'card', 'set', 'gift')),
  badge text not null default '' check (char_length(badge) <= 8),
  stock int check (stock is null or stock >= 0),
  max_per_order int not null default 10 check (max_per_order between 1 and 99),
  qr boolean not null default true,
  active boolean not null default true,
  sort int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

insert into public.hm_products (id, name, summary, body, price, list_price, art, badge, stock, qr, sort) values
  ('qr-keyring', '커플 QR 키링 2개', '분홍이와 파랑이가 하나씩, 찍으면 우리 일기로', E'두 사람이 하나씩 나눠 다는 아크릴 키링이에요.\n뒷면에 우리 일기로 바로 이어지는 QR이 새겨져요.\n지름 5cm · 양면 인쇄 · 은색 고리', 14900, 18000, 'keyring', '인기', null, true, 10),
  ('qr-sticker', '우리 QR 스티커 12장', '폰 케이스, 다이어리, 선물 상자에 쏙', E'방수 코팅 스티커 12장이에요. 4가지 표정 × 3장.\n어디에 붙여도 찍으면 우리 일기가 열려요.', 6900, null, 'sticker', '', null, true, 20),
  ('qr-stand', '아크릴 스탠드', '책상 위에 둘이 나란히', E'분홍이와 파랑이가 QR을 같이 들고 있는 스탠드예요.\n높이 10cm · 받침대 포함', 19800, null, 'stand', '신상', null, true, 30),
  ('qr-card', '기념일 QR 카드', '봉투 속 카드에 한 줄 편지와 QR', E'원하는 한 줄을 적어 보내 드려요.\n카드를 찍으면 둘의 일기와 오늘의 봉투가 열려요.', 4500, null, 'card', '', null, true, 40),
  ('qr-box', '하트모리 커플 박스', '키링 + 스티커 + 카드를 한 상자에', E'키링 2개, 스티커 12장, 기념일 카드를 리본 상자에 담았어요.\n100일, 1주년 선물로 가장 많이 골라요.', 24900, 26300, 'set', '세트', null, true, 50)
on conflict (id) do nothing;

create table if not exists public.hm_coupons (
  code text primary key check (code ~ '^[A-Z0-9]{3,20}$'),
  kind text not null check (kind in ('pct', 'won')),
  value int not null check (value > 0),
  min_amount int not null default 0 check (min_amount >= 0),
  max_uses int check (max_uses is null or max_uses > 0),
  used int not null default 0,
  expires_on date,
  active boolean not null default true,
  memo text not null default '' check (char_length(memo) <= 40),
  created_at timestamptz not null default now(),
  check (kind <> 'pct' or value <= 90)
);

create table if not exists public.hm_orders (
  id uuid primary key default gen_random_uuid(),
  order_no text not null unique check (order_no ~ '^HM[0-9]{6}-[A-Z0-9]{6}$'),
  lookup_hash text not null,
  status text not null default 'pending' check (status in ('pending', 'waiting', 'paid', 'making', 'shipped', 'delivered', 'canceled', 'failed')),
  pay_kind text not null check (pay_kind in ('toss', 'bank')),
  reserved boolean not null default false,
  items jsonb not null check (jsonb_typeof(items) = 'array'),
  order_name text not null,
  subtotal int not null,
  ship_fee int not null,
  discount int not null default 0,
  amount int not null check (amount >= 0),
  coupon text,
  buyer_name text not null,
  buyer_phone text not null,
  buyer_email text not null default '',
  ship_name text not null,
  ship_phone text not null,
  zip text not null,
  addr1 text not null,
  addr2 text not null default '',
  ship_memo text not null default '',
  couple_code text,
  code_new boolean not null default false,
  card_msg text not null default '',
  depositor text not null default '',
  bank_due date,
  payment_key text,
  pay_method text,
  receipt_url text,
  vbank jsonb,
  approved_at timestamptz,
  paid_at timestamptz,
  shipped_at timestamptz,
  delivered_at timestamptz,
  canceled_at timestamptz,
  cancel_req text,
  cancel_reason text,
  fail_reason text,
  carrier text,
  tracking_no text,
  admin_memo text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.hm_order_logs (
  id bigserial primary key,
  order_id uuid not null references public.hm_orders(id) on delete cascade,
  status text not null,
  note text not null default '',
  actor text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists hm_orders_status_idx on public.hm_orders (status, created_at desc);
create index if not exists hm_orders_created_idx on public.hm_orders (created_at desc);
create index if not exists hm_orders_phone_idx on public.hm_orders (buyer_phone, created_at desc);
create index if not exists hm_order_logs_order_idx on public.hm_order_logs (order_id, created_at);

alter table public.hm_shop_settings enable row level security;
alter table public.hm_products enable row level security;
alter table public.hm_coupons enable row level security;
alter table public.hm_orders enable row level security;
alter table public.hm_order_logs enable row level security;

revoke all on public.hm_shop_settings from anon, authenticated;
revoke all on public.hm_products from anon, authenticated;
revoke all on public.hm_coupons from anon, authenticated;
revoke all on public.hm_orders from anon, authenticated;
revoke all on public.hm_order_logs from anon, authenticated;
revoke all on sequence public.hm_order_logs_id_seq from anon, authenticated;

create or replace function public.hm_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from admins where lower(email) = lower(coalesce(auth.jwt() ->> 'email', '')))
$$;

create or replace function public.hm_admin_guard()
returns text
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not hm_is_admin() then raise exception 'not_admin'; end if;
  return lower(auth.jwt() ->> 'email');
end;
$$;

create or replace function public.hm_rand_bytes()
returns bytea
language sql
volatile
as $$
  select decode(replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', ''), 'hex')
$$;

create or replace function public.hm_digits(p text)
returns text
language sql
immutable
as $$
  select regexp_replace(coalesce(p, ''), '[^0-9]', '', 'g')
$$;

create or replace function public.hm_log(p_order uuid, p_status text, p_note text, p_actor text)
returns void
language sql
security definer
set search_path = public
as $$
  insert into hm_order_logs (order_id, status, note, actor) values (p_order, p_status, coalesce(p_note, ''), coalesce(p_actor, ''))
$$;

create or replace function public.hm_reserve(p_order uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o hm_orders;
  it jsonb;
begin
  select * into o from hm_orders where id = p_order for update;
  if o.reserved then return; end if;
  for it in select * from jsonb_array_elements(o.items) loop
    update hm_products set stock = greatest(stock - (it ->> 'qty')::int, 0), updated_at = now()
    where id = it ->> 'id' and stock is not null;
  end loop;
  if o.coupon is not null then
    update hm_coupons set used = used + 1 where code = o.coupon;
  end if;
  update hm_orders set reserved = true where id = p_order;
end;
$$;

create or replace function public.hm_release_stock(p_order uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o hm_orders;
  it jsonb;
begin
  select * into o from hm_orders where id = p_order for update;
  if not o.reserved then return; end if;
  for it in select * from jsonb_array_elements(o.items) loop
    update hm_products set stock = stock + (it ->> 'qty')::int, updated_at = now()
    where id = it ->> 'id' and stock is not null;
  end loop;
  if o.coupon is not null then
    update hm_coupons set used = greatest(used - 1, 0) where code = o.coupon;
  end if;
  update hm_orders set reserved = false where id = p_order;
end;
$$;

create or replace function public.hm_price(p_items jsonb, p_coupon text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  s hm_shop_settings;
  p hm_products;
  it jsonb;
  v_lines jsonb := '[]'::jsonb;
  v_qty int;
  v_sub int := 0;
  v_ship int;
  v_disc int := 0;
  v_count int := 0;
  v_first text;
  v_code text := upper(nullif(trim(coalesce(p_coupon, '')), ''));
  c hm_coupons;
  v_seen text[] := '{}';
begin
  select * into s from hm_shop_settings where id = 1;
  if jsonb_typeof(coalesce(p_items, 'null'::jsonb)) <> 'array' or jsonb_array_length(p_items) = 0 then raise exception 'empty_cart'; end if;
  if jsonb_array_length(p_items) > 20 then raise exception 'too_many'; end if;
  for it in select * from jsonb_array_elements(p_items) loop
    if jsonb_typeof(it) <> 'object' or coalesce(it ->> 'id', '') = '' then raise exception 'bad_item'; end if;
    if (it ->> 'id') = any(v_seen) then raise exception 'bad_item'; end if;
    v_seen := v_seen || (it ->> 'id');
    begin
      v_qty := (it ->> 'qty')::int;
    exception when others then
      raise exception 'bad_item';
    end;
    select * into p from hm_products where id = it ->> 'id' and active;
    if not found then raise exception 'gone_item:%', it ->> 'id'; end if;
    if v_qty is null or v_qty < 1 then raise exception 'bad_item'; end if;
    if v_qty > p.max_per_order then raise exception 'max_qty:%', p.name; end if;
    if p.stock is not null and v_qty > p.stock then raise exception 'sold_out:%', p.name; end if;
    v_lines := v_lines || jsonb_build_object('id', p.id, 'name', p.name, 'price', p.price, 'qty', v_qty, 'line', p.price * v_qty, 'art', p.art, 'qr', p.qr);
    v_sub := v_sub + p.price * v_qty;
    v_count := v_count + 1;
    if v_first is null then v_first := p.name; end if;
  end loop;

  v_ship := case when s.free_ship_over > 0 and v_sub >= s.free_ship_over then 0 else s.ship_fee end;

  if v_code is not null then
    select * into c from hm_coupons where code = v_code;
    if not found or not c.active then raise exception 'coupon_invalid'; end if;
    if c.expires_on is not null and c.expires_on < (now() at time zone 'Asia/Seoul')::date then raise exception 'coupon_expired'; end if;
    if c.max_uses is not null and c.used >= c.max_uses then raise exception 'coupon_used_up'; end if;
    if v_sub < c.min_amount then raise exception 'coupon_min:%', c.min_amount; end if;
    v_disc := case when c.kind = 'pct' then (v_sub * c.value / 100 / 10) * 10 else least(c.value, v_sub) end;
  end if;

  return jsonb_build_object(
    'items', v_lines,
    'subtotal', v_sub,
    'ship_fee', v_ship,
    'discount', v_disc,
    'amount', v_sub - v_disc + v_ship,
    'coupon', case when v_code is null then null else jsonb_build_object('code', c.code, 'kind', c.kind, 'value', c.value) end,
    'order_name', case when v_count > 1 then v_first || ' 외 ' || (v_count - 1) || '건' else v_first end,
    'free_ship_over', s.free_ship_over,
    'ship_base', s.ship_fee
  );
end;
$$;

create or replace function public.hm_shop_info()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  s hm_shop_settings;
begin
  select * into s from hm_shop_settings where id = 1;
  return jsonb_build_object(
    'open', s.shop_open,
    'notice', s.notice,
    'toss', s.toss_client_key,
    'bank', case when s.bank_account = '' then null else jsonb_build_object('name', s.bank_name, 'account', s.bank_account, 'holder', s.bank_holder, 'days', s.bank_days) end,
    'ship_fee', s.ship_fee,
    'free_ship_over', s.free_ship_over,
    'biz', jsonb_build_object('name', s.biz_name, 'owner', s.biz_owner, 'no', s.biz_no, 'mail_no', s.biz_mail_no, 'address', s.biz_address, 'phone', s.biz_phone, 'email', s.biz_email),
    'products', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', p.id, 'name', p.name, 'summary', p.summary, 'body', p.body, 'price', p.price, 'list_price', p.list_price,
        'art', p.art, 'badge', p.badge, 'stock', p.stock, 'max', p.max_per_order, 'qr', p.qr
      ) order by p.sort, p.created_at)
      from hm_products p where p.active
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.hm_quote(p_items jsonb, p_coupon text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select hm_price(p_items, p_coupon)
$$;

create or replace function public.hm_order_json(o hm_orders, p_full boolean)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'id', o.id,
    'no', o.order_no,
    'status', o.status,
    'pay', o.pay_kind,
    'items', o.items,
    'name', o.order_name,
    'subtotal', o.subtotal,
    'ship_fee', o.ship_fee,
    'discount', o.discount,
    'amount', o.amount,
    'coupon', o.coupon,
    'buyer', jsonb_build_object('name', o.buyer_name, 'phone', o.buyer_phone, 'email', o.buyer_email),
    'ship', jsonb_build_object('name', o.ship_name, 'phone', o.ship_phone, 'zip', o.zip, 'addr1', o.addr1, 'addr2', o.addr2, 'memo', o.ship_memo),
    'couple', o.couple_code,
    'code_new', o.code_new,
    'card', o.card_msg,
    'depositor', o.depositor,
    'bank_due', to_char(o.bank_due, 'YYYY-MM-DD'),
    'method', o.pay_method,
    'receipt', o.receipt_url,
    'vbank', o.vbank,
    'carrier', o.carrier,
    'tracking', o.tracking_no,
    'cancel_req', o.cancel_req,
    'cancel_reason', o.cancel_reason,
    'fail_reason', o.fail_reason,
    'created', extract(epoch from o.created_at) * 1000,
    'paid', extract(epoch from o.paid_at) * 1000,
    'shipped', extract(epoch from o.shipped_at) * 1000,
    'delivered', extract(epoch from o.delivered_at) * 1000,
    'canceled', extract(epoch from o.canceled_at) * 1000,
    'memo', case when p_full then o.admin_memo else null end,
    'payment_key', case when p_full then o.payment_key else null end,
    'logs', coalesce((
      select jsonb_agg(jsonb_build_object('status', l.status, 'note', l.note, 'actor', case when p_full then l.actor else '' end, 't', extract(epoch from l.created_at) * 1000) order by l.created_at)
      from hm_order_logs l where l.order_id = o.id
    ), '[]'::jsonb)
  )
$$;

create or replace function public.hm_order_create(p_items jsonb, p_coupon text, p_buyer jsonb, p_pay text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  s hm_shop_settings;
  q jsonb;
  b jsonb := coalesce(p_buyer, '{}'::jsonb);
  v_no text;
  v_key text;
  v_id uuid;
  v_phone text := hm_digits(b ->> 'phone');
  v_sphone text := hm_digits(coalesce(nullif(b ->> 'ship_phone', ''), b ->> 'phone'));
  v_name text := trim(coalesce(b ->> 'name', ''));
  v_sname text := trim(coalesce(nullif(b ->> 'ship_name', ''), b ->> 'name', ''));
  v_email text := trim(coalesce(b ->> 'email', ''));
  v_zip text := hm_digits(b ->> 'zip');
  v_addr1 text := trim(coalesce(b ->> 'addr1', ''));
  v_addr2 text := trim(coalesce(b ->> 'addr2', ''));
  v_memo text := trim(coalesce(b ->> 'memo', ''));
  v_code text := nullif(lower(trim(coalesce(b ->> 'couple', ''))), '');
  v_card text := trim(coalesce(b ->> 'card', ''));
  v_dep text := trim(coalesce(b ->> 'depositor', ''));
  v_today date := (now() at time zone 'Asia/Seoul')::date;
begin
  select * into s from hm_shop_settings where id = 1;
  if not s.shop_open then raise exception 'shop_closed'; end if;
  if p_pay not in ('toss', 'bank') then raise exception 'bad_pay'; end if;
  if p_pay = 'toss' and s.toss_client_key = '' then raise exception 'pay_unavailable'; end if;
  if p_pay = 'bank' and s.bank_account = '' then raise exception 'pay_unavailable'; end if;
  if char_length(v_name) not between 1 and 20 then raise exception 'bad_name'; end if;
  if char_length(v_sname) not between 1 and 20 then raise exception 'bad_name'; end if;
  if v_phone !~ '^01[0-9]{8,9}$' then raise exception 'bad_phone'; end if;
  if v_sphone !~ '^0[0-9]{8,10}$' then raise exception 'bad_phone'; end if;
  if v_email <> '' and (char_length(v_email) > 80 or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$') then raise exception 'bad_email'; end if;
  if v_zip !~ '^[0-9]{5}$' then raise exception 'bad_zip'; end if;
  if char_length(v_addr1) not between 2 and 120 or char_length(v_addr2) > 60 then raise exception 'bad_addr'; end if;
  if char_length(v_memo) > 60 or char_length(v_card) > 40 then raise exception 'too_long'; end if;
  if v_code is not null and v_code !~ '^[a-z0-9]{4,16}$' then raise exception 'bad_couple'; end if;
  if p_pay = 'bank' and char_length(v_dep) not between 1 and 20 then raise exception 'bad_depositor'; end if;
  if (select count(*) from hm_orders where buyer_phone = v_phone and created_at > now() - interval '10 minutes') >= 6 then raise exception 'too_many'; end if;
  if (select count(*) from hm_orders where created_at > now() - interval '1 minute') >= 60 then raise exception 'too_many'; end if;

  q := hm_price(p_items, p_coupon);

  loop
    v_no := 'HM' || to_char(now() at time zone 'Asia/Seoul', 'YYMMDD') || '-' ||
      (select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1 + (get_byte(r, i) % 32), 1), '')
         from (select hm_rand_bytes() r) x, generate_series(0, 5) i);
    exit when not exists (select 1 from hm_orders where order_no = v_no);
  end loop;
  v_key := encode(hm_rand_bytes(), 'hex');

  insert into hm_orders (
    order_no, lookup_hash, status, pay_kind, items, order_name, subtotal, ship_fee, discount, amount, coupon,
    buyer_name, buyer_phone, buyer_email, ship_name, ship_phone, zip, addr1, addr2, ship_memo,
    couple_code, code_new, card_msg, depositor, bank_due
  ) values (
    v_no, hm_hash(v_key), case when p_pay = 'bank' then 'waiting' else 'pending' end, p_pay,
    q -> 'items', q ->> 'order_name', (q ->> 'subtotal')::int, (q ->> 'ship_fee')::int, (q ->> 'discount')::int, (q ->> 'amount')::int,
    q -> 'coupon' ->> 'code',
    v_name, v_phone, v_email, v_sname, v_sphone, v_zip, v_addr1, v_addr2, v_memo,
    v_code, v_code is null, v_card, v_dep, case when p_pay = 'bank' then v_today + s.bank_days end
  ) returning id into v_id;

  perform hm_log(v_id, case when p_pay = 'bank' then 'waiting' else 'pending' end, case when p_pay = 'bank' then '무통장 입금 주문' else '결제 대기' end, 'buyer');
  if p_pay = 'bank' then perform hm_reserve(v_id); end if;

  return jsonb_build_object(
    'no', v_no,
    'key', v_key,
    'amount', (q ->> 'amount')::int,
    'name', q ->> 'order_name',
    'status', case when p_pay = 'bank' then 'waiting' else 'pending' end
  );
end;
$$;

create or replace function public.hm_order_find(p_no text, p_key text)
returns hm_orders
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  o hm_orders;
  v_key text := coalesce(p_key, '');
begin
  if coalesce(p_no, '') !~ '^HM[0-9]{6}-[A-Z0-9]{6}$' then raise exception 'no_order'; end if;
  select * into o from hm_orders where order_no = p_no;
  if not found then raise exception 'no_order'; end if;
  if o.lookup_hash = hm_hash(v_key) then return o; end if;
  if hm_digits(v_key) <> '' and hm_digits(v_key) = o.buyer_phone then return o; end if;
  raise exception 'no_order';
end;
$$;

create or replace function public.hm_order_view(p_no text, p_key text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select hm_order_json(hm_order_find(p_no, p_key), false)
$$;

create or replace function public.hm_order_cancel_mine(p_no text, p_key text, p_reason text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  o hm_orders := hm_order_find(p_no, p_key);
  v_reason text := left(trim(coalesce(p_reason, '')), 100);
begin
  if o.status in ('pending', 'waiting') then
    perform hm_release_stock(o.id);
    update hm_orders set status = 'canceled', canceled_at = now(), cancel_reason = coalesce(nullif(v_reason, ''), '구매자 취소'), updated_at = now() where id = o.id;
    perform hm_log(o.id, 'canceled', coalesce(nullif(v_reason, ''), '구매자 취소'), 'buyer');
  elsif o.status in ('paid', 'making') then
    if o.cancel_req is not null then raise exception 'already_requested'; end if;
    update hm_orders set cancel_req = coalesce(nullif(v_reason, ''), '취소를 원해요'), updated_at = now() where id = o.id;
    perform hm_log(o.id, o.status, '취소 요청: ' || coalesce(nullif(v_reason, ''), '취소를 원해요'), 'buyer');
  else
    raise exception 'cannot_cancel';
  end if;
  select * into o from hm_orders where id = o.id;
  return hm_order_json(o, false);
end;
$$;

create or replace function public.hm_pay_order(p_no text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object('id', id, 'no', order_no, 'status', status, 'amount', amount, 'pay', pay_kind, 'payment_key', payment_key, 'name', order_name)
  from hm_orders where order_no = p_no
$$;

create or replace function public.hm_pay_mark(p_no text, p_payment_key text, p_status text, p_method text, p_receipt text, p_approved text, p_total int, p_vbank jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  o hm_orders;
begin
  select * into o from hm_orders where order_no = p_no for update;
  if not found then raise exception 'no_order'; end if;
  if o.pay_kind <> 'toss' then raise exception 'bad_pay'; end if;
  if p_total is distinct from o.amount then raise exception 'amount_mismatch'; end if;
  if o.payment_key is not null and o.payment_key <> p_payment_key then raise exception 'key_mismatch'; end if;

  if p_status = 'DONE' then
    if o.status in ('paid', 'making', 'shipped', 'delivered') then return hm_order_json(o, false); end if;
    if o.status not in ('pending', 'waiting', 'failed') then raise exception 'bad_state'; end if;
    update hm_orders set status = 'paid', payment_key = p_payment_key, pay_method = p_method, receipt_url = p_receipt,
      approved_at = nullif(p_approved, '')::timestamptz, paid_at = now(), fail_reason = null, vbank = coalesce(p_vbank, vbank), updated_at = now()
    where id = o.id;
    perform hm_reserve(o.id);
    perform hm_log(o.id, 'paid', coalesce(p_method, '') || ' 결제 완료', 'toss');
  elsif p_status = 'WAITING_FOR_DEPOSIT' then
    if o.status <> 'pending' then return hm_order_json(o, false); end if;
    update hm_orders set status = 'waiting', payment_key = p_payment_key, pay_method = p_method, receipt_url = p_receipt, vbank = p_vbank,
      bank_due = nullif(p_vbank ->> 'dueDate', '')::timestamptz::date, updated_at = now()
    where id = o.id;
    perform hm_reserve(o.id);
    perform hm_log(o.id, 'waiting', '가상계좌 입금 대기', 'toss');
  else
    raise exception 'bad_state';
  end if;
  select * into o from hm_orders where id = o.id;
  return hm_order_json(o, false);
end;
$$;

create or replace function public.hm_pay_fail(p_no text, p_reason text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  o hm_orders;
begin
  select * into o from hm_orders where order_no = p_no for update;
  if not found or o.status <> 'pending' then return; end if;
  update hm_orders set status = 'failed', fail_reason = left(coalesce(p_reason, ''), 200), updated_at = now() where id = o.id;
  perform hm_log(o.id, 'failed', left(coalesce(p_reason, ''), 200), 'toss');
end;
$$;

create or replace function public.hm_pay_canceled(p_no text, p_reason text, p_actor text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  o hm_orders;
begin
  select * into o from hm_orders where order_no = p_no for update;
  if not found then raise exception 'no_order'; end if;
  if o.status = 'canceled' then return hm_order_json(o, true); end if;
  perform hm_release_stock(o.id);
  update hm_orders set status = 'canceled', canceled_at = now(), cancel_reason = left(coalesce(p_reason, ''), 200), updated_at = now() where id = o.id;
  perform hm_log(o.id, 'canceled', '환불 · ' || left(coalesce(p_reason, ''), 200), coalesce(p_actor, 'toss'));
  select * into o from hm_orders where id = o.id;
  return hm_order_json(o, true);
end;
$$;

create or replace function public.hm_admin_me()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object('admin', hm_is_admin(), 'email', auth.jwt() ->> 'email')
$$;

create or replace function public.hm_admin_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_today date := (now() at time zone 'Asia/Seoul')::date;
  v_sold text[] := array['paid', 'making', 'shipped', 'delivered'];
begin
  perform hm_admin_guard();
  return jsonb_build_object(
    'today', v_today,
    'sales', jsonb_build_object(
      'today', coalesce((select sum(amount) from hm_orders where status = any(v_sold) and (paid_at at time zone 'Asia/Seoul')::date = v_today), 0),
      'd7', coalesce((select sum(amount) from hm_orders where status = any(v_sold) and (paid_at at time zone 'Asia/Seoul')::date > v_today - 7), 0),
      'd30', coalesce((select sum(amount) from hm_orders where status = any(v_sold) and (paid_at at time zone 'Asia/Seoul')::date > v_today - 30), 0),
      'all', coalesce((select sum(amount) from hm_orders where status = any(v_sold)), 0),
      'orders30', (select count(*) from hm_orders where status = any(v_sold) and (paid_at at time zone 'Asia/Seoul')::date > v_today - 30)
    ),
    'counts', coalesce((select jsonb_object_agg(status, n) from (select status, count(*) n from hm_orders group by status) x), '{}'::jsonb),
    'todo', jsonb_build_object(
      'ship', (select count(*) from hm_orders where status in ('paid', 'making')),
      'deposit', (select count(*) from hm_orders where status = 'waiting'),
      'cancel', (select count(*) from hm_orders where cancel_req is not null and status in ('paid', 'making')),
      'newcode', (select count(*) from hm_orders where code_new and couple_code is null and status in ('paid', 'making'))
    ),
    'daily', (
      select jsonb_agg(jsonb_build_object('day', d::date, 'amount', coalesce(x.amount, 0), 'count', coalesce(x.n, 0)) order by d)
      from generate_series(v_today - 13, v_today, interval '1 day') d
      left join (
        select (paid_at at time zone 'Asia/Seoul')::date as pd, sum(amount) as amount, count(*) as n
        from hm_orders where status = any(v_sold) and paid_at > now() - interval '15 days' group by 1
      ) x on x.pd = d::date
    ),
    'top', coalesce((
      select jsonb_agg(t order by (t ->> 'qty')::int desc) from (
        select jsonb_build_object('id', it ->> 'id', 'name', max(it ->> 'name'), 'qty', sum((it ->> 'qty')::int), 'amount', sum((it ->> 'line')::int)) t
        from hm_orders o, jsonb_array_elements(o.items) it
        where o.status = any(v_sold) and o.paid_at > now() - interval '30 days'
        group by it ->> 'id' order by sum((it ->> 'qty')::int) desc limit 5
      ) y
    ), '[]'::jsonb),
    'couples', jsonb_build_object(
      'total', (select count(*) from hm_couples),
      'diaries', (select count(*) from hm_couples where diary_at is not null),
      'paired', (select count(*) from hm_couples where pink_hash is not null and blue_hash is not null),
      'new7', (select count(*) from hm_couples where created_at > now() - interval '7 days'),
      'active7', (select count(distinct code) from (
        select code from hm_entries where created_at > now() - interval '7 days'
        union all select code from hm_answers where created_at > now() - interval '7 days'
        union all select code from hm_checkins where day > v_today - 7
      ) a),
      'entries', (select count(*) from hm_entries),
      'answers_today', (select count(*) from hm_answers where (created_at at time zone 'Asia/Seoul')::date = v_today)
    )
  );
end;
$$;

create or replace function public.hm_admin_orders(p_status text, p_q text, p_limit int, p_offset int)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_q text := nullif(trim(coalesce(p_q, '')), '');
  v_lim int := least(greatest(coalesce(p_limit, 50), 1), 500);
  v_off int := greatest(coalesce(p_offset, 0), 0);
begin
  perform hm_admin_guard();
  return (
    with f as (
      select * from hm_orders o
      where (coalesce(p_status, '') = '' or p_status = 'all'
             or (p_status = 'todo' and o.status in ('paid', 'making'))
             or (p_status = 'cancel_req' and o.cancel_req is not null and o.status in ('paid', 'making'))
             or (p_status = 'newcode' and o.code_new and o.couple_code is null and o.status in ('paid', 'making'))
             or o.status = p_status)
        and (v_q is null
             or o.order_no ilike '%' || v_q || '%'
             or o.buyer_name ilike '%' || v_q || '%'
             or o.ship_name ilike '%' || v_q || '%'
             or o.buyer_phone like '%' || hm_digits(v_q) || '%' and hm_digits(v_q) <> ''
             or o.couple_code ilike '%' || v_q || '%'
             or o.order_name ilike '%' || v_q || '%'
             or coalesce(o.tracking_no, '') ilike '%' || v_q || '%')
    )
    select jsonb_build_object(
      'total', (select count(*) from f),
      'rows', coalesce((select jsonb_agg(hm_order_json(x, true) order by x.created_at desc) from (select * from f order by created_at desc limit v_lim offset v_off) x), '[]'::jsonb)
    )
  );
end;
$$;

create or replace function public.hm_admin_order_set(p_id uuid, p_patch jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_me text := hm_admin_guard();
  o hm_orders;
  v_to text := nullif(p_patch ->> 'status', '');
  v_note text := left(trim(coalesce(p_patch ->> 'note', '')), 200);
  v_code text;
begin
  select * into o from hm_orders where id = p_id for update;
  if not found then raise exception 'no_order'; end if;

  if p_patch ? 'memo' then
    update hm_orders set admin_memo = left(coalesce(p_patch ->> 'memo', ''), 500), updated_at = now() where id = p_id;
  end if;
  if p_patch ? 'carrier' or p_patch ? 'tracking' then
    update hm_orders set carrier = nullif(left(trim(coalesce(p_patch ->> 'carrier', carrier, '')), 20), ''),
      tracking_no = nullif(left(hm_digits(coalesce(p_patch ->> 'tracking', tracking_no, '')), 20), ''), updated_at = now() where id = p_id;
  end if;
  if p_patch ? 'couple' then
    v_code := nullif(lower(trim(coalesce(p_patch ->> 'couple', ''))), '');
    if v_code is not null and v_code !~ '^[a-z0-9]{4,16}$' then raise exception 'bad_couple'; end if;
    update hm_orders set couple_code = v_code, updated_at = now() where id = p_id;
    perform hm_log(p_id, o.status, case when v_code is null then 'QR 코드 비움' else 'QR 코드 ' || v_code end, v_me);
  end if;
  if p_patch ? 'clear_req' then
    update hm_orders set cancel_req = null, updated_at = now() where id = p_id;
    perform hm_log(p_id, o.status, '취소 요청 반려' || case when v_note = '' then '' else ': ' || v_note end, v_me);
  end if;

  if v_to is not null and v_to <> o.status then
    if not (
      (o.status = 'waiting' and v_to in ('paid', 'canceled')) or
      (o.status = 'pending' and v_to in ('canceled')) or
      (o.status = 'failed' and v_to in ('canceled')) or
      (o.status = 'paid' and v_to in ('making', 'shipped')) or
      (o.status = 'making' and v_to in ('paid', 'shipped')) or
      (o.status = 'shipped' and v_to in ('making', 'delivered')) or
      (o.status = 'delivered' and v_to in ('shipped')) or
      (o.status in ('paid', 'making') and v_to = 'canceled' and o.pay_kind = 'bank')
    ) then raise exception 'bad_transition'; end if;
    if v_to = 'shipped' then
      select * into o from hm_orders where id = p_id;
      if o.tracking_no is null or o.carrier is null then raise exception 'need_tracking'; end if;
    end if;
    if v_to = 'paid' and o.status = 'waiting' and o.pay_kind = 'toss' then raise exception 'bad_transition'; end if;
    if v_to = 'canceled' then perform hm_release_stock(p_id); end if;
    if v_to = 'paid' and o.status = 'waiting' then perform hm_reserve(p_id); end if;
    update hm_orders set
      status = v_to,
      paid_at = case when v_to = 'paid' and paid_at is null then now() else paid_at end,
      shipped_at = case when v_to = 'shipped' then now() else shipped_at end,
      delivered_at = case when v_to = 'delivered' then now() else delivered_at end,
      canceled_at = case when v_to = 'canceled' then now() else canceled_at end,
      cancel_reason = case when v_to = 'canceled' then coalesce(nullif(v_note, ''), '관리자 취소') else cancel_reason end,
      cancel_req = case when v_to = 'canceled' then null else cancel_req end,
      updated_at = now()
    where id = p_id;
    perform hm_log(p_id, v_to, v_note, v_me);
  end if;

  select * into o from hm_orders where id = p_id;
  return hm_order_json(o, true);
end;
$$;

create or replace function public.hm_admin_products()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id, 'name', p.name, 'summary', p.summary, 'body', p.body, 'price', p.price, 'list_price', p.list_price,
      'art', p.art, 'badge', p.badge, 'stock', p.stock, 'max', p.max_per_order, 'qr', p.qr, 'active', p.active, 'sort', p.sort,
      'sold', coalesce((select sum((it ->> 'qty')::int) from hm_orders o, jsonb_array_elements(o.items) it
                        where it ->> 'id' = p.id and o.status in ('paid', 'making', 'shipped', 'delivered')), 0)
    ) order by p.sort, p.created_at)
    from hm_products p
  ), '[]'::jsonb);
end;
$$;

create or replace function public.hm_admin_product_save(p jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id text := lower(trim(coalesce(p ->> 'id', '')));
begin
  perform hm_admin_guard();
  if v_id !~ '^[a-z0-9-]{2,32}$' then raise exception 'bad_id'; end if;
  insert into hm_products (id, name, summary, body, price, list_price, art, badge, stock, max_per_order, qr, active, sort)
  values (
    v_id, trim(p ->> 'name'), coalesce(p ->> 'summary', ''), coalesce(p ->> 'body', ''), (p ->> 'price')::int,
    nullif(p ->> 'list_price', '')::int, coalesce(p ->> 'art', 'keyring'), coalesce(p ->> 'badge', ''),
    nullif(p ->> 'stock', '')::int, coalesce(nullif(p ->> 'max', '')::int, 10), coalesce((p ->> 'qr')::boolean, true),
    coalesce((p ->> 'active')::boolean, true), coalesce(nullif(p ->> 'sort', '')::int, 0)
  )
  on conflict (id) do update set
    name = excluded.name, summary = excluded.summary, body = excluded.body, price = excluded.price, list_price = excluded.list_price,
    art = excluded.art, badge = excluded.badge, stock = excluded.stock, max_per_order = excluded.max_per_order, qr = excluded.qr,
    active = excluded.active, sort = excluded.sort, updated_at = now();
end;
$$;

create or replace function public.hm_admin_product_del(p_id text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  delete from hm_products where id = p_id;
end;
$$;

create or replace function public.hm_admin_coupons()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  return coalesce((
    select jsonb_agg(jsonb_build_object('code', code, 'kind', kind, 'value', value, 'min', min_amount, 'max_uses', max_uses, 'used', used,
      'expires', to_char(expires_on, 'YYYY-MM-DD'), 'active', active, 'memo', memo) order by created_at desc)
    from hm_coupons
  ), '[]'::jsonb);
end;
$$;

create or replace function public.hm_admin_coupon_save(p jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_code text := upper(trim(coalesce(p ->> 'code', '')));
begin
  perform hm_admin_guard();
  if v_code !~ '^[A-Z0-9]{3,20}$' then raise exception 'bad_code'; end if;
  insert into hm_coupons (code, kind, value, min_amount, max_uses, expires_on, active, memo)
  values (v_code, p ->> 'kind', (p ->> 'value')::int, coalesce(nullif(p ->> 'min', '')::int, 0), nullif(p ->> 'max_uses', '')::int,
    nullif(p ->> 'expires', '')::date, coalesce((p ->> 'active')::boolean, true), coalesce(p ->> 'memo', ''))
  on conflict (code) do update set kind = excluded.kind, value = excluded.value, min_amount = excluded.min_amount,
    max_uses = excluded.max_uses, expires_on = excluded.expires_on, active = excluded.active, memo = excluded.memo;
end;
$$;

create or replace function public.hm_admin_coupon_del(p_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  delete from hm_coupons where code = upper(p_code);
end;
$$;

create or replace function public.hm_admin_settings()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  s hm_shop_settings;
begin
  perform hm_admin_guard();
  select * into s from hm_shop_settings where id = 1;
  return to_jsonb(s) - 'id';
end;
$$;

create or replace function public.hm_admin_settings_save(p jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  update hm_shop_settings set
    shop_open = coalesce((p ->> 'shop_open')::boolean, shop_open),
    notice = coalesce(p ->> 'notice', notice),
    toss_client_key = coalesce(trim(p ->> 'toss_client_key'), toss_client_key),
    bank_name = coalesce(trim(p ->> 'bank_name'), bank_name),
    bank_account = coalesce(trim(p ->> 'bank_account'), bank_account),
    bank_holder = coalesce(trim(p ->> 'bank_holder'), bank_holder),
    bank_days = coalesce(nullif(p ->> 'bank_days', '')::int, bank_days),
    ship_fee = coalesce(nullif(p ->> 'ship_fee', '')::int, ship_fee),
    free_ship_over = coalesce(nullif(p ->> 'free_ship_over', '')::int, free_ship_over),
    biz_name = coalesce(trim(p ->> 'biz_name'), biz_name),
    biz_owner = coalesce(trim(p ->> 'biz_owner'), biz_owner),
    biz_no = coalesce(trim(p ->> 'biz_no'), biz_no),
    biz_mail_no = coalesce(trim(p ->> 'biz_mail_no'), biz_mail_no),
    biz_address = coalesce(trim(p ->> 'biz_address'), biz_address),
    biz_phone = coalesce(trim(p ->> 'biz_phone'), biz_phone),
    biz_email = coalesce(trim(p ->> 'biz_email'), biz_email),
    updated_at = now()
  where id = 1;
end;
$$;

create or replace function public.hm_admin_couples(p_q text, p_limit int, p_offset int)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_q text := nullif(lower(trim(coalesce(p_q, ''))), '');
  v_lim int := least(greatest(coalesce(p_limit, 50), 1), 500);
  v_off int := greatest(coalesce(p_offset, 0), 0);
begin
  perform hm_admin_guard();
  return (
    with f as (
      select c.* from hm_couples c
      where v_q is null or c.code like '%' || v_q || '%' or lower(c.item) like '%' || v_q || '%'
    )
    select jsonb_build_object(
      'total', (select count(*) from f),
      'rows', coalesce((
        select jsonb_agg(jsonb_build_object(
          'code', x.code, 'item', x.item, 'met', to_char(x.met, 'YYYY-MM-DD'), 'by', x.created_by,
          'pink', x.pink_hash is not null, 'blue', x.blue_hash is not null,
          'pink_n', (select count(*) from hm_seat_devices d where d.code = x.code and d.seat = 'pink'),
          'blue_n', (select count(*) from hm_seat_devices d where d.code = x.code and d.seat = 'blue'),
          'created', extract(epoch from x.created_at) * 1000, 'diary', extract(epoch from x.diary_at) * 1000,
          'entries', (select count(*) from hm_entries e where e.code = x.code),
          'answers', (select count(*) from hm_answers a where a.code = x.code),
          'last', extract(epoch from greatest(
            (select max(created_at) from hm_entries e where e.code = x.code),
            (select max(created_at) from hm_answers a where a.code = x.code),
            x.diary_at, x.created_at)) * 1000,
          'orders', (select count(*) from hm_orders o where o.couple_code = x.code and o.status in ('paid', 'making', 'shipped', 'delivered'))
        ) order by x.created_at desc)
        from (select * from f order by created_at desc limit v_lim offset v_off) x
      ), '[]'::jsonb)
    )
  );
end;
$$;

create or replace function public.hm_admin_couple_seat_reset(p_code text, p_seat text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  if p_seat not in ('pink', 'blue') then raise exception 'bad_seat'; end if;
  if not exists (select 1 from hm_couples where code = p_code) then raise exception 'no_couple'; end if;
  delete from hm_seat_devices where code = p_code and seat = p_seat;
  delete from hm_seat_links where code = p_code and seat = p_seat;
  perform hm_seat_sync(p_code, p_seat);
end;
$$;

create or replace function public.hm_admin_couple_del(p_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform hm_admin_guard();
  delete from hm_couples where code = p_code;
  if not found then raise exception 'no_couple'; end if;
end;
$$;

create or replace function public.hm_admin_new_code()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v text;
begin
  perform hm_admin_guard();
  loop
    v := (select string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789', 1 + (get_byte(r, i) % 31), 1), '')
          from (select hm_rand_bytes() r) x, generate_series(0, 7) i);
    exit when not exists (select 1 from hm_couples where code = v) and not exists (select 1 from hm_orders where couple_code = v);
  end loop;
  return v;
end;
$$;

revoke all on function public.hm_admin_guard() from public, anon, authenticated;
revoke all on function public.hm_log(uuid, text, text, text) from public, anon, authenticated;
revoke all on function public.hm_reserve(uuid) from public, anon, authenticated;
revoke all on function public.hm_release_stock(uuid) from public, anon, authenticated;
revoke all on function public.hm_price(jsonb, text) from public, anon, authenticated;
revoke all on function public.hm_order_json(hm_orders, boolean) from public, anon, authenticated;
revoke all on function public.hm_order_find(text, text) from public, anon, authenticated;
revoke all on function public.hm_pay_order(text) from public, anon, authenticated;
revoke all on function public.hm_pay_mark(text, text, text, text, text, text, int, jsonb) from public, anon, authenticated;
revoke all on function public.hm_pay_fail(text, text) from public, anon, authenticated;
revoke all on function public.hm_pay_canceled(text, text, text) from public, anon, authenticated;

grant execute on function public.hm_pay_order(text) to service_role;
grant execute on function public.hm_pay_mark(text, text, text, text, text, text, int, jsonb) to service_role;
grant execute on function public.hm_pay_fail(text, text) to service_role;
grant execute on function public.hm_pay_canceled(text, text, text) to service_role;

grant execute on function public.hm_is_admin() to anon, authenticated;
grant execute on function public.hm_shop_info() to anon, authenticated;
grant execute on function public.hm_quote(jsonb, text) to anon, authenticated;
grant execute on function public.hm_order_create(jsonb, text, jsonb, text) to anon, authenticated;
grant execute on function public.hm_order_view(text, text) to anon, authenticated;
grant execute on function public.hm_order_cancel_mine(text, text, text) to anon, authenticated;

revoke all on function public.hm_admin_me() from public, anon;
revoke all on function public.hm_admin_dashboard() from public, anon;
revoke all on function public.hm_admin_orders(text, text, int, int) from public, anon;
revoke all on function public.hm_admin_order_set(uuid, jsonb) from public, anon;
revoke all on function public.hm_admin_products() from public, anon;
revoke all on function public.hm_admin_product_save(jsonb) from public, anon;
revoke all on function public.hm_admin_product_del(text) from public, anon;
revoke all on function public.hm_admin_coupons() from public, anon;
revoke all on function public.hm_admin_coupon_save(jsonb) from public, anon;
revoke all on function public.hm_admin_coupon_del(text) from public, anon;
revoke all on function public.hm_admin_settings() from public, anon;
revoke all on function public.hm_admin_settings_save(jsonb) from public, anon;
revoke all on function public.hm_admin_couples(text, int, int) from public, anon;
revoke all on function public.hm_admin_couple_seat_reset(text, text) from public, anon;
revoke all on function public.hm_admin_couple_del(text) from public, anon;
revoke all on function public.hm_admin_new_code() from public, anon;

grant execute on function public.hm_admin_me() to authenticated;
grant execute on function public.hm_admin_dashboard() to authenticated;
grant execute on function public.hm_admin_orders(text, text, int, int) to authenticated;
grant execute on function public.hm_admin_order_set(uuid, jsonb) to authenticated;
grant execute on function public.hm_admin_products() to authenticated;
grant execute on function public.hm_admin_product_save(jsonb) to authenticated;
grant execute on function public.hm_admin_product_del(text) to authenticated;
grant execute on function public.hm_admin_coupons() to authenticated;
grant execute on function public.hm_admin_coupon_save(jsonb) to authenticated;
grant execute on function public.hm_admin_coupon_del(text) to authenticated;
grant execute on function public.hm_admin_settings() to authenticated;
grant execute on function public.hm_admin_settings_save(jsonb) to authenticated;
grant execute on function public.hm_admin_couples(text, int, int) to authenticated;
grant execute on function public.hm_admin_couple_seat_reset(text, text) to authenticated;
grant execute on function public.hm_admin_couple_del(text) to authenticated;
grant execute on function public.hm_admin_new_code() to authenticated;
