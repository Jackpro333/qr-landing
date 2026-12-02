create extension if not exists pgcrypto with schema extensions;


create table if not exists public.mf_tags (
  code text primary key check (code ~ '^[a-z0-9]{6,16}$'),
  kind text not null check (kind in ('nemori', 'heartmori', 'moriting')),
  art text not null default '',
  batch text not null default '',
  created_at timestamptz not null default now(),
  claimed_at timestamptz,
  banned boolean not null default false
);

create table if not exists public.mf_seats (
  code text not null references public.mf_tags(code) on delete cascade,
  side text not null check (side in ('a', 'b')),
  pin_hash text not null,
  fails int not null default 0,
  locked_until timestamptz,
  profile jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  primary key (code, side)
);

create table if not exists public.mf_tokens (
  hash text primary key,
  code text not null,
  side text not null,
  created_at timestamptz not null default now(),
  foreign key (code, side) references public.mf_seats(code, side) on delete cascade
);

create table if not exists public.mf_spaces (
  code text primary key references public.mf_tags(code) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  hearts int not null default 100 check (hearts >= 0),
  owned text[] not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.mf_memos (
  id uuid primary key default gen_random_uuid(),
  space text not null,
  side text not null,
  body text not null check (char_length(body) between 1 and 400),
  color text not null default 'butter',
  mood text not null default '',
  photo text,
  created_at timestamptz not null default now(),
  deleted boolean not null default false
);
create index if not exists mf_memos_space_idx on public.mf_memos (space, created_at desc);

create table if not exists public.mf_wishes (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.mf_tags(code) on delete cascade,
  side text not null,
  title text not null check (char_length(title) between 1 and 40),
  goal int not null check (goal in (100, 200, 300)),
  progress int not null default 0,
  status text not null default 'open' check (status in ('open', 'done', 'used', 'cancel')),
  last_at timestamptz,
  created_at timestamptz not null default now(),
  done_at timestamptz,
  used_at timestamptz
);
create index if not exists mf_wishes_code_idx on public.mf_wishes (code, created_at desc);

create table if not exists public.mt_profiles (
  code text primary key references public.mf_tags(code) on delete cascade,
  gender text not null check (gender in ('f', 'm')),
  birth_year int not null,
  region text not null,
  age_gap int not null default 5,
  state text not null default 'idle' check (state in ('idle', 'waiting', 'matched')),
  waiting_since timestamptz,
  match_id uuid,
  seen_at timestamptz,
  want text check (want in ('f', 'm', 'any'))
);
alter table public.mt_profiles add column if not exists seen_at timestamptz;
alter table public.mt_profiles add column if not exists want text check (want in ('f', 'm', 'any'));
update public.mt_profiles set want = case when gender = 'f' then 'm' else 'f' end where want is null;
create index if not exists mt_profiles_wait_idx on public.mt_profiles (state, gender, waiting_since);

create table if not exists public.mt_matches (
  id uuid primary key default gen_random_uuid(),
  a text not null,
  b text not null,
  a_like boolean not null default false,
  b_like boolean not null default false,
  created_at timestamptz not null default now(),
  ended_at timestamptz,
  ended_by text,
  last_at timestamptz not null default now()
);
alter table public.mt_matches add column if not exists last_at timestamptz not null default now();
create index if not exists mt_matches_open_idx on public.mt_matches (last_at) where ended_at is null;
create index if not exists mt_matches_a_idx on public.mt_matches (a);
create index if not exists mt_matches_b_idx on public.mt_matches (b);

create table if not exists public.mf_reports (
  id uuid primary key default gen_random_uuid(),
  match_id uuid,
  by_code text not null,
  target text not null,
  reason text not null default '',
  created_at timestamptz not null default now(),
  done boolean not null default false
);

create table if not exists public.mf_admins (
  user_id uuid primary key
);

create table if not exists public.mf_tickets (
  path text primary key,
  code text not null,
  expires_at timestamptz not null
);

create table if not exists public.mf_orders (
  id uuid primary key default gen_random_uuid(),
  no text unique not null,
  pack text not null check (pack in ('nemori', 'heartmori', 'moriting')),
  qty int not null check (qty between 1 and 20),
  amount int not null check (amount > 0),
  name text not null,
  phone text not null,
  address text not null,
  payer text not null,
  note text not null default '',
  status text not null default 'wait' check (status in ('wait', 'paid', 'sent', 'cancel')),
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  sent_at timestamptz
);
create index if not exists mf_orders_created_idx on public.mf_orders (created_at desc);

do $$
declare t text;
begin
  foreach t in array array['mf_tags','mf_seats','mf_tokens','mf_spaces','mf_memos','mf_wishes','mt_profiles','mt_matches','mf_reports','mf_admins','mf_tickets','mf_orders'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
  end loop;
end $$;


create or replace function public.mf_hash(p text) returns text
language sql immutable set search_path = public, extensions as $$
  select encode(digest(coalesce(p, ''), 'sha256'), 'hex')
$$;

create or replace function public.mf_rand(n int) returns text
language plpgsql volatile set search_path = public, extensions as $$
declare
  a text := 'abcdefghjkmnpqrstuvwxyz23456789';
  b bytea := gen_random_bytes(n);
  s text := '';
  i int;
begin
  for i in 0..n - 1 loop
    s := s || substr(a, (get_byte(b, i) % 31) + 1, 1);
  end loop;
  return s;
end $$;

create or replace function public.mf_today() returns date
language sql stable as $$ select (now() at time zone 'Asia/Seoul')::date $$;

create or replace function public.mf_token(p_code text, p_side text) returns text
language plpgsql volatile security definer set search_path = public, extensions as $$
declare t text := encode(gen_random_bytes(24), 'hex');
begin
  insert into mf_tokens (hash, code, side) values (mf_hash(t), p_code, p_side);
  return t;
end $$;

create or replace function public.mf_need(p_code text, p_side text, p_token text) returns public.mf_tags
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  select * into g from mf_tags where code = lower(coalesce(p_code, ''));
  if g.code is null or g.banned then raise exception 'auth'; end if;
  if not exists (select 1 from mf_tokens where hash = mf_hash(p_token) and code = g.code and side = p_side) then
    raise exception 'auth';
  end if;
  return g;
end $$;

create or replace function public.mf_look(p jsonb) returns jsonb
language sql immutable as $$
  select coalesce(jsonb_agg(x), '[]'::jsonb)
  from (
    select x from jsonb_array_elements_text(case when jsonb_typeof(p) = 'array' then p else '[]'::jsonb end) x
    where x ~ '^[a-z0-9-]{1,24}$' limit 4
  ) s
$$;

create or replace function public.mf_txt(p jsonb, k text, n int) returns text
language sql immutable as $$
  select nullif(left(btrim(coalesce(p ->> k, '')), n), '')
$$;

create or replace function public.mf_clean_profile(p_kind text, p jsonb, p_full boolean) returns jsonb
language plpgsql immutable as $$
declare r jsonb := '{}'::jsonb;
begin
  p := coalesce(p, '{}'::jsonb);
  if p ? 'look' then r := r || jsonb_build_object('look', mf_look(p -> 'look')); end if;
  if p_kind = 'heartmori' then
    if p ? 'name' or p_full then
      if mf_txt(p, 'name', 12) is null then raise exception 'bad_profile'; end if;
      r := r || jsonb_build_object('name', mf_txt(p, 'name', 12));
    end if;
  elsif p_kind = 'moriting' then
    if p ? 'nick' or p_full then
      if mf_txt(p, 'nick', 12) is null then raise exception 'bad_profile'; end if;
      r := r || jsonb_build_object('nick', mf_txt(p, 'nick', 12));
    end if;
    if p ? 'intro' then r := r || jsonb_build_object('intro', coalesce(mf_txt(p, 'intro', 60), '')); end if;
    if p ? 'contact' then r := r || jsonb_build_object('contact', coalesce(mf_txt(p, 'contact', 80), '')); end if;
  end if;
  return r;
end $$;

create or replace function public.mf_clean_space(p_kind text, p jsonb, p_full boolean) returns jsonb
language plpgsql immutable as $$
declare r jsonb := '{}'::jsonb; d text;
begin
  p := coalesce(p, '{}'::jsonb);
  if p_kind = 'nemori' then
    if p ? 'item' or p_full then
      if mf_txt(p, 'item', 30) is null then raise exception 'bad_space'; end if;
      r := r || jsonb_build_object('item', mf_txt(p, 'item', 30));
    end if;
    if p ? 'since' then r := r || jsonb_build_object('since', coalesce(mf_txt(p, 'since', 20), '')); end if;
  elsif p_kind = 'heartmori' then
    if p ? 'met' then
      d := coalesce(p ->> 'met', '');
      if d <> '' and d !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'bad_space'; end if;
      r := r || jsonb_build_object('met', d);
    end if;
    if p ? 'home' then r := r || jsonb_build_object('home', coalesce(mf_txt(p, 'home', 14), '')); end if;
  end if;
  return r;
end $$;

create or replace function public.mf_price(p_item text) returns int
language sql immutable as $$
  select case p_item
    when 'clock' then 40 when 'mugs' then 40 when 'plant' then 50 when 'rug' then 60
    when 'frame' then 70 when 'garland' then 70 when 'lamp' then 80 when 'table' then 90
    when 'shelf' then 120 when 'sofa' then 150 when 'tv' then 180 when 'bed' then 200
    when 'cat' then 300 when 'dog' then 300
    when 'th-sakura' then 120 when 'th-sky' then 120 when 'th-night' then 160 when 'th-xmas' then 200
    else null end
$$;

create or replace function public.mf_is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from mf_admins where user_id = auth.uid())
$$;


create or replace function public.mf_ping() returns text
language sql stable as $$ select 'mori-1' $$;

create or replace function public.mf_peek(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  select * into g from mf_tags where code = lower(coalesce(p_code, ''));
  if g.code is null then return jsonb_build_object('kind', null); end if;
  return jsonb_build_object(
    'kind', g.kind, 'art', g.art, 'banned', g.banned,
    'sides', coalesce((
      select jsonb_object_agg(s.side, case when g.kind = 'heartmori'
        then jsonb_build_object('name', s.profile ->> 'name') else '{}'::jsonb end)
      from mf_seats s where s.code = g.code), '{}'::jsonb));
end $$;

create or replace function public.mf_claim(p_code text, p_side text, p_pin text, p_profile jsonb default '{}', p_space jsonb default '{}')
returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; prof jsonb; byear int; gap int; reg text; gen text; want text;
begin
  select * into g from mf_tags where code = lower(coalesce(p_code, '')) for update;
  if g.code is null then raise exception 'unknown'; end if;
  if g.banned then raise exception 'banned'; end if;
  if coalesce(p_pin, '') !~ '^[0-9]{4}$' then raise exception 'bad_pin'; end if;
  if p_side not in ('a', 'b') or (g.kind <> 'heartmori' and p_side <> 'a') then raise exception 'bad_side'; end if;
  if exists (select 1 from mf_seats where code = g.code and side = p_side) then raise exception 'taken'; end if;

  prof := mf_clean_profile(g.kind, p_profile, true);

  if g.kind = 'moriting' then
    gen := p_profile ->> 'gender';
    byear := nullif(p_profile ->> 'birth_year', '')::int;
    gap := coalesce(nullif(p_profile ->> 'age_gap', '')::int, 5);
    reg := mf_txt(p_profile, 'region', 10);
    if gen not in ('f', 'm') or reg is null then raise exception 'bad_profile'; end if;
    if byear is null or byear < 1950 or byear > extract(year from now())::int - 19 then raise exception 'adult'; end if;
    if gap not in (3, 5, 10, 99) then gap := 5; end if;
    want := p_profile ->> 'want';
    if want is null or want not in ('f', 'm', 'any') then want := case when gen = 'f' then 'm' else 'f' end; end if;
    if p_profile ->> 'agree' is distinct from 'yes' then raise exception 'agree'; end if;
    insert into mt_profiles (code, gender, birth_year, region, age_gap, want) values (g.code, gen, byear, reg, gap, want);
  end if;

  insert into mf_seats (code, side, pin_hash, profile) values (g.code, p_side, crypt(p_pin, gen_salt('bf', 8)), prof);

  if g.kind in ('nemori', 'heartmori') then
    insert into mf_spaces (code, data) values (g.code, mf_clean_space(g.kind, p_space, g.kind = 'nemori'))
    on conflict (code) do nothing;
  end if;

  update mf_tags set claimed_at = coalesce(claimed_at, now()) where code = g.code;
  return jsonb_build_object('token', mf_token(g.code, p_side));
end $$;

create or replace function public.mf_unlock(p_code text, p_side text, p_pin text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; s mf_seats; n int; wait int;
begin
  select * into g from mf_tags where code = lower(coalesce(p_code, ''));
  if g.code is null then return jsonb_build_object('error', 'unknown'); end if;
  if g.banned then return jsonb_build_object('error', 'banned'); end if;
  select * into s from mf_seats where code = g.code and side = p_side for update;
  if s.code is null then return jsonb_build_object('error', 'empty'); end if;
  if s.locked_until is not null and s.locked_until > now() then
    return jsonb_build_object('error', 'locked', 'wait', ceil(extract(epoch from s.locked_until - now()))::int);
  end if;
  if s.pin_hash = crypt(coalesce(p_pin, ''), s.pin_hash) then
    update mf_seats set fails = 0, locked_until = null where code = s.code and side = s.side;
    delete from mf_tokens where code = s.code and side = s.side and created_at < now() - interval '365 days';
    return jsonb_build_object('token', mf_token(s.code, s.side));
  end if;
  n := s.fails + 1;
  if n % 5 = 0 then
    wait := 15 * 60 * power(2, least(n / 5 - 1, 6))::int;
    update mf_seats set fails = n, locked_until = now() + make_interval(secs => wait) where code = s.code and side = s.side;
    return jsonb_build_object('error', 'locked', 'wait', wait);
  end if;
  update mf_seats set fails = n where code = s.code and side = s.side;
  return jsonb_build_object('error', 'pin', 'left', 5 - (n % 5));
end $$;

create or replace function public.mf_bye(p_code text, p_side text, p_token text) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
begin
  delete from mf_tokens where hash = mf_hash(p_token) and code = lower(p_code) and side = p_side;
  return true;
end $$;

create or replace function public.mf_pin(p_code text, p_side text, p_token text, p_new text) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, p_side, p_token);
  if coalesce(p_new, '') !~ '^[0-9]{4}$' then raise exception 'bad_pin'; end if;
  update mf_seats set pin_hash = crypt(p_new, gen_salt('bf', 8)), fails = 0, locked_until = null where code = g.code and side = p_side;
  delete from mf_tokens where code = g.code and side = p_side and hash <> mf_hash(p_token);
  return true;
end $$;

create or replace function public.mf_profile(p_code text, p_side text, p_token text, p_patch jsonb) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; r jsonb; reg text; gap int;
begin
  g := mf_need(p_code, p_side, p_token);
  update mf_seats set profile = profile || mf_clean_profile(g.kind, p_patch, false)
  where code = g.code and side = p_side returning profile into r;
  if g.kind = 'moriting' then
    reg := mf_txt(p_patch, 'region', 10);
    gap := nullif(p_patch ->> 'age_gap', '')::int;
    if reg is not null then update mt_profiles set region = reg where code = g.code; end if;
    if gap in (3, 5, 10, 99) then update mt_profiles set age_gap = gap where code = g.code; end if;
    if p_patch ->> 'want' in ('f', 'm', 'any') then update mt_profiles set want = p_patch ->> 'want' where code = g.code; end if;
  end if;
  return r;
end $$;


create or replace function public.mf_load(p_code text, p_side text, p_token text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, p_side, p_token);
  if g.kind not in ('nemori', 'heartmori') then raise exception 'kind'; end if;
  return jsonb_build_object(
    'kind', g.kind, 'art', g.art, 'me', p_side,
    'seats', (select jsonb_object_agg(s.side, s.profile || jsonb_build_object('joined', s.created_at)) from mf_seats s where s.code = g.code),
    'space', (select jsonb_build_object('data', data, 'hearts', hearts, 'owned', to_jsonb(owned), 'created_at', created_at) from mf_spaces where code = g.code),
    'memos', coalesce((
      select jsonb_agg(to_jsonb(m) order by m.at desc) from (
        select id, side, body, color, mood, photo, created_at as at from mf_memos
        where space = g.code and not deleted order by created_at desc limit 300) m), '[]'::jsonb),
    'count', (select count(*) from mf_memos where space = g.code and not deleted),
    'today', (select count(*) from mf_memos where space = g.code and side = p_side and (created_at at time zone 'Asia/Seoul')::date = mf_today()),
    'wishes', coalesce((
      select jsonb_agg(to_jsonb(w) order by w.created_at desc) from (
        select id, side, title, goal, progress, status, created_at, done_at, used_at from mf_wishes
        where code = g.code and status <> 'cancel' order by created_at desc limit 30) w), '[]'::jsonb));
end $$;

create or replace function public.mf_space_set(p_code text, p_side text, p_token text, p_patch jsonb) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; sp mf_spaces; clean jsonb; room jsonb := null; k text; v text; th text;
begin
  g := mf_need(p_code, p_side, p_token);
  select * into sp from mf_spaces where code = g.code for update;
  clean := mf_clean_space(g.kind, p_patch, false);
  if g.kind = 'heartmori' then
    if jsonb_typeof(p_patch -> 'room') = 'object' then
      room := '{}'::jsonb;
      for k, v in select key, value from jsonb_each_text(p_patch -> 'room') loop
        if k !~ '^[a-zA-Z0-9]{1,12}$' then continue; end if;
        if v = '' or v = any(sp.owned) then room := room || jsonb_build_object(k, v); end if;
      end loop;
      clean := clean || jsonb_build_object('room', room);
    end if;
    if p_patch ? 'theme' then
      th := p_patch ->> 'theme';
      if th = 'th-cream' or th = any(sp.owned) then clean := clean || jsonb_build_object('theme', th); end if;
    end if;
  end if;
  update mf_spaces set data = data || clean where code = g.code returning data into clean;
  return clean;
end $$;

create or replace function public.mf_ticket(p_code text, p_side text, p_token text, p_ext text) returns text
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; new_path text;
begin
  g := mf_need(p_code, p_side, p_token);
  if g.kind = 'moriting' then raise exception 'kind'; end if;
  if p_ext not in ('jpg', 'webp') then raise exception 'ext'; end if;
  if (select count(*) from mf_tickets where code = g.code and expires_at > now() - interval '1 day') > 60 then raise exception 'slow'; end if;
  new_path := 'm/' || g.code || '/' || mf_rand(16) || '.' || p_ext;
  insert into mf_tickets (path, code, expires_at) values (new_path, g.code, now() + interval '10 minutes');
  return new_path;
end $$;

create or replace function public.mf_ticket_ok(p_path text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from mf_tickets where path = p_path and expires_at > now())
$$;

create or replace function public.mf_post(p_code text, p_side text, p_token text, p_body text, p_color text default 'butter', p_mood text default '', p_photo text default null)
returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; b text := btrim(coalesce(p_body, '')); today int; earned int := 0; m mf_memos; now_hearts int;
begin
  g := mf_need(p_code, p_side, p_token);
  if g.kind not in ('nemori', 'heartmori') then raise exception 'kind'; end if;
  if char_length(b) < 1 or char_length(b) > 400 then raise exception 'body'; end if;
  if p_color not in ('butter', 'pink', 'blue', 'mint', 'lilac', 'peach') then p_color := 'butter'; end if;
  if coalesce(p_mood, '') !~ '^[a-z0-9-]{0,20}$' then p_mood := ''; end if;
  if p_photo is not null and (p_photo not like 'm/' || g.code || '/%' or not exists (select 1 from mf_tickets where path = p_photo)) then
    raise exception 'photo';
  end if;
  if (select count(*) from mf_memos where space = g.code and created_at > now() - interval '1 minute') > 12 then raise exception 'slow'; end if;
  select count(*) into today from mf_memos where space = g.code and side = p_side and (created_at at time zone 'Asia/Seoul')::date = mf_today();
  insert into mf_memos (space, side, body, color, mood, photo) values (g.code, p_side, b, p_color, coalesce(p_mood, ''), p_photo) returning * into m;
  if g.kind = 'heartmori' and today < 3 then
    earned := 10;
    update mf_spaces set hearts = hearts + earned where code = g.code;
  end if;
  select s.hearts into now_hearts from mf_spaces s where s.code = g.code;
  return jsonb_build_object('memo', jsonb_build_object('id', m.id, 'side', m.side, 'body', m.body, 'color', m.color, 'mood', m.mood, 'photo', m.photo, 'at', m.created_at),
    'earned', earned, 'hearts', now_hearts);
end $$;

create or replace function public.mf_unpost(p_code text, p_side text, p_token text, p_id uuid) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, p_side, p_token);
  update mf_memos set deleted = true where id = p_id and space = g.code and side = p_side;
  return found;
end $$;

create or replace function public.mf_buy(p_code text, p_side text, p_token text, p_item text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; sp mf_spaces; price int := mf_price(p_item);
begin
  g := mf_need(p_code, p_side, p_token);
  if g.kind <> 'heartmori' or price is null then raise exception 'item'; end if;
  select * into sp from mf_spaces where code = g.code for update;
  if p_item = any(sp.owned) then raise exception 'have'; end if;
  if sp.hearts < price then raise exception 'poor'; end if;
  update mf_spaces set hearts = hearts - price, owned = array_append(owned, p_item) where code = g.code returning * into sp;
  return jsonb_build_object('hearts', sp.hearts, 'owned', to_jsonb(sp.owned));
end $$;

create or replace function public.mf_wish(p_code text, p_side text, p_token text, p_title text, p_goal int) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; w mf_wishes; t text := left(btrim(coalesce(p_title, '')), 40);
begin
  g := mf_need(p_code, p_side, p_token);
  if g.kind <> 'heartmori' then raise exception 'kind'; end if;
  if t = '' then raise exception 'title'; end if;
  if p_goal not in (100, 200, 300) then raise exception 'goal'; end if;
  if exists (select 1 from mf_wishes where code = g.code and side = p_side and status = 'open') then raise exception 'open'; end if;
  insert into mf_wishes (code, side, title, goal) values (g.code, p_side, t, p_goal) returning * into w;
  return to_jsonb(w) - 'code' - 'last_at';
end $$;

create or replace function public.mf_mission(p_code text, p_side text, p_token text, p_wish uuid, p_points int) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; w mf_wishes; pts int := greatest(0, least(coalesce(p_points, 0), 40));
begin
  g := mf_need(p_code, p_side, p_token);
  select * into w from mf_wishes where id = p_wish and code = g.code for update;
  if w.id is null or w.status <> 'open' then raise exception 'wish'; end if;
  if w.side = p_side then raise exception 'self'; end if;
  if w.last_at is not null and w.last_at > now() - interval '12 seconds' then raise exception 'slow'; end if;
  update mf_wishes set progress = least(goal, progress + pts), last_at = now(),
    status = case when progress + pts >= goal then 'done' else 'open' end,
    done_at = case when progress + pts >= goal then now() else null end
  where id = w.id returning * into w;
  if w.status = 'done' then
    update mf_spaces set owned = case when 'gift' = any(owned) then owned else array_append(owned, 'gift') end where code = g.code;
  end if;
  return to_jsonb(w) - 'code' - 'last_at';
end $$;

create or replace function public.mf_wish_used(p_code text, p_side text, p_token text, p_wish uuid) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, p_side, p_token);
  update mf_wishes set status = 'used', used_at = now() where id = p_wish and code = g.code and side = p_side and status = 'done';
  return found;
end $$;

create or replace function public.mf_wish_cancel(p_code text, p_side text, p_token text, p_wish uuid) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, p_side, p_token);
  update mf_wishes set status = 'cancel' where id = p_wish and code = g.code and side = p_side and status = 'open';
  return found;
end $$;


create or replace function public.mt_fits(p_gender text, p_want text, x_gender text, x_want text) returns boolean
language sql immutable as $$
  select coalesce(p_want, case when p_gender = 'f' then 'm' else 'f' end) in ('any', x_gender)
     and coalesce(x_want, case when x_gender = 'f' then 'm' else 'f' end) in ('any', p_gender)
$$;

create or replace function public.mt_view(p_code text) returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
declare p mt_profiles; s mf_seats; m mt_matches; other text; op mt_profiles; os mf_seats; first boolean; res jsonb;
begin
  select * into p from mt_profiles where code = p_code;
  select * into s from mf_seats where code = p_code and side = 'a';
  res := jsonb_build_object(
    'me', s.profile || jsonb_build_object('gender', p.gender, 'born', p.birth_year, 'region', p.region, 'age_gap', p.age_gap,
      'want', coalesce(p.want, case when p.gender = 'f' then 'm' else 'f' end)),
    'art', (select art from mf_tags where code = p_code),
    'state', p.state, 'waiting_since', p.waiting_since,
    'waiting', (select count(*) from mt_profiles x join mf_tags t on t.code = x.code
      where x.state = 'waiting' and x.code <> p.code and not t.banned
        and mt_fits(p.gender, p.want, x.gender, x.want)
        and abs(x.birth_year - p.birth_year) <= least(p.age_gap, x.age_gap)
        and not exists (select 1 from mt_matches mm where (mm.a = p.code and mm.b = x.code) or (mm.a = x.code and mm.b = p.code))),
    'match', null);
  if p.match_id is not null then
    select * into m from mt_matches where id = p.match_id;
    first := m.a = p_code;
    other := case when first then m.b else m.a end;
    select * into op from mt_profiles where code = other;
    select * into os from mf_seats where code = other and side = 'a';
    res := res || jsonb_build_object('match', jsonb_build_object(
      'id', m.id, 'at', m.created_at,
      'ended', m.ended_at is not null, 'ended_by_me', m.ended_by = p_code, 'quiet', coalesce(m.ended_by = 'quiet', false),
      'i_like', case when first then m.a_like else m.b_like end,
      'both', m.a_like and m.b_like,
      'partner', jsonb_build_object(
        'nick', os.profile ->> 'nick', 'intro', coalesce(os.profile ->> 'intro', ''), 'look', coalesce(os.profile -> 'look', '[]'::jsonb),
        'born', op.birth_year, 'region', op.region, 'gender', op.gender,
        'art', (select art from mf_tags where code = other),
        'contact', case when m.a_like and m.b_like then coalesce(os.profile ->> 'contact', '') end),
      'memos', coalesce((
        select jsonb_agg(jsonb_build_object('id', x.id, 'mine', x.side = p_code, 'body', x.body, 'at', x.created_at) order by x.created_at)
        from (select * from mf_memos where space = 'mt:' || m.id::text and not deleted order by created_at desc limit 200) x), '[]'::jsonb)));
  end if;
  return res;
end $$;

create or replace function public.mt_sweep() returns void
language plpgsql security definer set search_path = public, extensions as $$
begin
  with q as (
    update mt_matches set ended_at = now(), ended_by = 'quiet'
    where ended_at is null and last_at < now() - interval '24 hours'
    returning id)
  update mt_profiles set state = 'idle' where state = 'matched' and match_id in (select id from q);
end $$;

create or replace function public.mt_me(p_code text, p_token text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, 'a', p_token);
  if g.kind <> 'moriting' then raise exception 'kind'; end if;
  perform mt_sweep();
  update mt_profiles set seen_at = now() where code = g.code;
  return mt_view(g.code);
end $$;

create or replace function public.mt_find(p_code text, p_token text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; p mt_profiles; c mt_profiles; mid uuid;
begin
  g := mf_need(p_code, 'a', p_token);
  if g.kind <> 'moriting' then raise exception 'kind'; end if;
  perform mt_sweep();
  select * into p from mt_profiles where code = g.code for update;
  update mt_profiles set seen_at = now() where code = g.code;
  if p.state = 'matched' then return mt_view(g.code); end if;
  if p.state <> 'waiting' then
    update mt_profiles set state = 'waiting', waiting_since = now(), match_id = null where code = g.code;
  end if;
  select x.* into c from mt_profiles x
  where x.state = 'waiting' and x.code <> g.code and mt_fits(p.gender, p.want, x.gender, x.want)
    and abs(x.birth_year - p.birth_year) <= least(p.age_gap, x.age_gap)
    and not exists (select 1 from mt_matches mm where (mm.a = g.code and mm.b = x.code) or (mm.a = x.code and mm.b = g.code))
    and not exists (select 1 from mf_tags t where t.code = x.code and t.banned)
  order by coalesce(x.seen_at > now() - interval '2 minutes', false) desc, (x.region = p.region) desc, x.waiting_since asc
  limit 1
  for update of x skip locked;
  if c.code is not null then
    insert into mt_matches (a, b) values (g.code, c.code) returning id into mid;
    update mt_profiles set state = 'matched', match_id = mid, waiting_since = null where code in (g.code, c.code);
  end if;
  return mt_view(g.code);
end $$;

create or replace function public.mt_stop(p_code text, p_token text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags;
begin
  g := mf_need(p_code, 'a', p_token);
  update mt_profiles set state = 'idle', waiting_since = null where code = g.code and state = 'waiting';
  return mt_view(g.code);
end $$;

create or replace function public.mt_say(p_code text, p_token text, p_body text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; p mt_profiles; m mt_matches; b text := btrim(coalesce(p_body, ''));
begin
  g := mf_need(p_code, 'a', p_token);
  select * into p from mt_profiles where code = g.code;
  select * into m from mt_matches where id = p.match_id;
  if m.id is null or m.ended_at is not null then raise exception 'ended'; end if;
  if char_length(b) < 1 or char_length(b) > 300 then raise exception 'body'; end if;
  if (select count(*) from mf_memos where space = 'mt:' || m.id::text and side = g.code and created_at > now() - interval '1 minute') > 10 then raise exception 'slow'; end if;
  insert into mf_memos (space, side, body) values ('mt:' || m.id::text, g.code, b);
  update mt_matches set last_at = now() where id = m.id;
  update mt_profiles set seen_at = now() where code = g.code;
  return mt_view(g.code);
end $$;

create or replace function public.mt_like(p_code text, p_token text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; p mt_profiles;
begin
  g := mf_need(p_code, 'a', p_token);
  select * into p from mt_profiles where code = g.code;
  update mt_matches set a_like = case when a = g.code then true else a_like end,
                        b_like = case when b = g.code then true else b_like end,
                        last_at = now()
  where id = p.match_id and ended_at is null;
  return mt_view(g.code);
end $$;

create or replace function public.mt_end(p_code text, p_token text, p_report text default null) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare g mf_tags; p mt_profiles; m mt_matches; other text;
begin
  g := mf_need(p_code, 'a', p_token);
  select * into p from mt_profiles where code = g.code;
  select * into m from mt_matches where id = p.match_id;
  if m.id is null then return mt_view(g.code); end if;
  other := case when m.a = g.code then m.b else m.a end;
  if m.ended_at is null then
    update mt_matches set ended_at = now(), ended_by = g.code where id = m.id;
    update mt_profiles set state = 'idle' where code in (m.a, m.b) and match_id = m.id;
  end if;
  if p_report is not null and btrim(p_report) <> '' then
    insert into mf_reports (match_id, by_code, target, reason) values (m.id, g.code, other, left(btrim(p_report), 200));
  end if;
  return mt_view(g.code);
end $$;


create or replace function public.mf_pack_price(p_pack text) returns int
language sql immutable as $$
  select case p_pack when 'nemori' then 3900 when 'heartmori' then 5900 when 'moriting' then 4900 end
$$;

create or replace function public.mf_order(p_pack text, p_qty int, p_name text, p_phone text, p_address text, p_payer text default '', p_note text default '')
returns jsonb
language plpgsql volatile security definer set search_path = public, extensions as $$
declare
  price int := mf_pack_price(p_pack);
  q int := coalesce(p_qty, 0);
  nm text := left(btrim(coalesce(p_name, '')), 20);
  ph text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
  ad text := left(btrim(coalesce(p_address, '')), 200);
  py text := left(coalesce(nullif(btrim(coalesce(p_payer, '')), ''), btrim(coalesce(p_name, ''))), 20);
  nt text := left(btrim(coalesce(p_note, '')), 200);
  n text;
  tries int := 0;
  o mf_orders;
begin
  if price is null then raise exception 'pack'; end if;
  if q < 1 or q > 20 then raise exception 'qty'; end if;
  if nm = '' then raise exception 'order_name'; end if;
  if ph !~ '^0[0-9]{8,10}$' then raise exception 'order_phone'; end if;
  if char_length(ad) < 5 then raise exception 'order_address'; end if;
  if (select count(*) from mf_orders where created_at > now() - interval '1 minute') >= 20 then raise exception 'slow'; end if;
  loop
    n := to_char(now() at time zone 'Asia/Seoul', 'MMDD') || '-' || upper(mf_rand(4));
    exit when not exists (select 1 from mf_orders where no = n);
    tries := tries + 1;
    if tries > 10 then raise exception 'slow'; end if;
  end loop;
  insert into mf_orders (no, pack, qty, amount, name, phone, address, payer, note)
  values (n, p_pack, q, price * q, nm, ph, ad, py, nt)
  returning * into o;
  return jsonb_build_object('no', o.no, 'pack', o.pack, 'qty', o.qty, 'amount', o.amount, 'payer', o.payer, 'created_at', o.created_at);
end $$;

create or replace function public.ad_whoami() returns boolean
language sql stable security definer set search_path = public as $$ select mf_is_admin() $$;

create or replace function public.ad_issue(p_kind text, p_count int, p_batch text default '', p_art text default '') returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare out jsonb := '[]'::jsonb; i int := 0; c text; a text; tries int := 0;
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  if p_kind not in ('nemori', 'heartmori', 'moriting') then raise exception 'kind'; end if;
  if p_count < 1 or p_count > 200 then raise exception 'count'; end if;
  while i < p_count and tries < p_count * 5 loop
    tries := tries + 1;
    c := mf_rand(8);
    a := case
      when p_kind = 'heartmori' then 'pair'
      when p_kind = 'moriting' and p_art in ('pink', 'blue') then p_art
      when p_kind = 'moriting' then case when i % 2 = 0 then 'pink' else 'blue' end
      else '' end;
    insert into mf_tags (code, kind, art, batch) values (c, p_kind, a, left(coalesce(p_batch, ''), 40)) on conflict do nothing;
    if found then
      out := out || jsonb_build_array(jsonb_build_object('code', c, 'kind', p_kind, 'art', a, 'batch', left(coalesce(p_batch, ''), 40), 'created_at', now()));
      i := i + 1;
    end if;
  end loop;
  return out;
end $$;

create or replace function public.ad_tags(p_kind text default null, p_q text default '', p_status text default 'all', p_limit int default 100, p_offset int default 0)
returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
declare r jsonb; total int;
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  select count(*) into total from mf_tags t
  where (p_kind is null or t.kind = p_kind)
    and (coalesce(p_q, '') = '' or t.code like '%' || lower(p_q) || '%' or t.batch ilike '%' || p_q || '%')
    and (p_status = 'all' or (p_status = 'new' and t.claimed_at is null) or (p_status = 'used' and t.claimed_at is not null) or (p_status = 'banned' and t.banned));
  select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) into r from (
    select t.code, t.kind, t.art, t.batch, t.created_at, t.claimed_at, t.banned,
      (select count(*) from mf_seats s where s.code = t.code) as seats,
      (select count(*) from mf_memos m where m.space = t.code and not m.deleted) as memos
    from mf_tags t
    where (p_kind is null or t.kind = p_kind)
      and (coalesce(p_q, '') = '' or t.code like '%' || lower(p_q) || '%' or t.batch ilike '%' || p_q || '%')
      and (p_status = 'all' or (p_status = 'new' and t.claimed_at is null) or (p_status = 'used' and t.claimed_at is not null) or (p_status = 'banned' and t.banned))
    order by t.created_at desc
    limit least(greatest(p_limit, 1), 500) offset greatest(p_offset, 0)) x;
  return jsonb_build_object('rows', r, 'total', total);
end $$;

create or replace function public.ad_stats() returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  return jsonb_build_object(
    'kinds', (select coalesce(jsonb_object_agg(kind, jsonb_build_object('total', total, 'used', used)), '{}'::jsonb)
              from (select kind, count(*) total, count(claimed_at) used from mf_tags group by kind) k),
    'memos', (select count(*) from mf_memos where not deleted),
    'waiting', (select coalesce(jsonb_object_agg(gender, n), '{}'::jsonb) from (select gender, count(*) n from mt_profiles where state = 'waiting' group by gender) w),
    'matches', (select count(*) from mt_matches where ended_at is null),
    'liked', (select count(*) from mt_matches where a_like and b_like),
    'reports', (select count(*) from mf_reports where not done),
    'orders', (select count(*) from mf_orders where status = 'wait'));
end $$;

create or replace function public.ad_reports() returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', r.id, 'at', r.created_at, 'by', r.by_code, 'target', r.target, 'reason', r.reason,
      'target_nick', (select profile ->> 'nick' from mf_seats where code = r.target and side = 'a'),
      'banned', (select banned from mf_tags where code = r.target),
      'recent', coalesce((select jsonb_agg(jsonb_build_object('who', case when x.side = r.target then 'target' else 'reporter' end, 'body', x.body, 'at', x.created_at) order by x.created_at)
                 from (select * from mf_memos where space = 'mt:' || r.match_id::text order by created_at desc limit 8) x), '[]'::jsonb)
    ) order by r.created_at desc)
    from mf_reports r where not r.done), '[]'::jsonb);
end $$;

create or replace function public.ad_report_done(p_id uuid, p_ban boolean default false) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare r mf_reports; ok boolean;
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  update mf_reports set done = true where id = p_id returning * into r;
  ok := found;
  if p_ban and r.target is not null then
    update mf_tags set banned = true where code = r.target;
    update mt_profiles set state = 'idle', waiting_since = null where code = r.target;
  end if;
  return ok;
end $$;

create or replace function public.ad_ban(p_code text, p_on boolean) returns boolean
language plpgsql security definer set search_path = public, extensions as $$
declare ok boolean;
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  update mf_tags set banned = p_on where code = lower(p_code);
  ok := found;
  if p_on then update mt_profiles set state = 'idle', waiting_since = null where code = lower(p_code); end if;
  return ok;
end $$;


create or replace function public.ad_orders(p_status text default 'all', p_limit int default 100, p_offset int default 0) returns jsonb
language plpgsql stable security definer set search_path = public, extensions as $$
declare r jsonb; total int;
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  select count(*) into total from mf_orders where p_status = 'all' or status = p_status;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) into r from (
    select * from mf_orders where p_status = 'all' or status = p_status
    order by created_at desc
    limit least(greatest(p_limit, 1), 500) offset greatest(p_offset, 0)) x;
  return jsonb_build_object('rows', r, 'total', total);
end $$;

create or replace function public.ad_order_set(p_id uuid, p_status text) returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare o mf_orders;
begin
  if not mf_is_admin() then raise exception 'admin'; end if;
  if p_status not in ('wait', 'paid', 'sent', 'cancel') then raise exception 'status'; end if;
  update mf_orders set status = p_status,
    paid_at = case when p_status in ('paid', 'sent') then coalesce(paid_at, now()) when p_status = 'wait' then null else paid_at end,
    sent_at = case when p_status = 'sent' then coalesce(sent_at, now()) when p_status in ('wait', 'paid') then null else sent_at end
  where id = p_id
  returning * into o;
  if o.id is null then raise exception 'order'; end if;
  return to_jsonb(o);
end $$;


do $$
declare f record;
  pub text[] := array[
    'mf_ping','mf_peek','mf_claim','mf_unlock','mf_bye','mf_pin','mf_profile','mf_load','mf_space_set',
    'mf_ticket','mf_ticket_ok','mf_post','mf_unpost','mf_buy','mf_wish','mf_mission','mf_wish_used','mf_wish_cancel',
    'mt_me','mt_find','mt_stop','mt_say','mt_like','mt_end',
    'mf_order',
    'ad_whoami','ad_issue','ad_tags','ad_stats','ad_reports','ad_report_done','ad_ban','ad_orders','ad_order_set'];
begin
  for f in
    select p.oid::regprocedure as sig, p.proname
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and (p.proname like 'mf\_%' or p.proname like 'mt\_%' or p.proname like 'ad\_%')
  loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    if f.proname = any(pub) then
      execute format('grant execute on function %s to anon, authenticated', f.sig);
    end if;
  end loop;
end $$;


insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('mori', 'mori', true, 1048576, array['image/jpeg', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = 1048576, allowed_mime_types = array['image/jpeg', 'image/webp'];

drop policy if exists mori_upload on storage.objects;
create policy mori_upload on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'mori' and public.mf_ticket_ok(name));

