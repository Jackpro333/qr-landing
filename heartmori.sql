create table if not exists public.hm_couples (
  code text primary key check (code ~ '^[a-z0-9]{4,16}$'),
  item text not null default '',
  met date,
  created_by text check (created_by in ('pink', 'blue')),
  diary_at timestamptz,
  pink_hash text,
  blue_hash text,
  created_at timestamptz not null default now()
);

create table if not exists public.hm_entries (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  title text not null check (char_length(title) between 1 and 30),
  body text not null default '' check (char_length(body) <= 300),
  stamp text not null check (stamp in ('smile', 'flutter', 'kiss', 'laugh', 'sulk', 'moved', 'miss', 'cheer', 'd100', 'd200', 'y1', 'y2')),
  day date not null,
  created_at timestamptz not null default now()
);

create table if not exists public.hm_replies (
  entry_id uuid primary key references public.hm_entries(id) on delete cascade,
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  stamp text not null check (stamp in ('smile', 'flutter', 'kiss', 'laugh', 'sulk', 'moved', 'miss', 'cheer', 'd100', 'd200', 'y1', 'y2')),
  body text not null default '' check (char_length(body) <= 40),
  created_at timestamptz not null default now()
);

create index if not exists hm_entries_code_idx on public.hm_entries (code, created_at desc);
create index if not exists hm_replies_code_idx on public.hm_replies (code);

alter table public.hm_couples add column if not exists q_min int not null default 0;
alter table public.hm_couples add column if not exists q_by text;
alter table public.hm_couples add column if not exists pink_note text;
alter table public.hm_couples add column if not exists pink_note_at timestamptz;
alter table public.hm_couples add column if not exists blue_note text;
alter table public.hm_couples add column if not exists blue_note_at timestamptz;
alter table public.hm_couples add column if not exists pink_wear text not null default 'none';
alter table public.hm_couples add column if not exists blue_wear text not null default 'none';

create table if not exists public.hm_answers (
  code text not null references public.hm_couples(code) on delete cascade,
  qday date not null,
  seat text not null check (seat in ('pink', 'blue')),
  qid int not null check (qid between 0 and 999),
  body text not null check (char_length(body) between 1 and 150),
  mood text not null check (mood in ('smile', 'flutter', 'kiss', 'laugh', 'sulk', 'moved', 'miss', 'cheer')),
  created_at timestamptz not null default now(),
  primary key (code, qday, seat)
);

create table if not exists public.hm_talk (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  qday date not null,
  seat text not null check (seat in ('pink', 'blue')),
  body text not null check (char_length(body) between 1 and 60),
  created_at timestamptz not null default now()
);

create table if not exists public.hm_checkins (
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  day date not null,
  primary key (code, seat, day)
);

create table if not exists public.hm_gifts (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  giver text not null check (giver in ('pink', 'blue')),
  item text not null check (item in ('ribbon', 'flower', 'glasses', 'scarf', 'beanie', 'crown')),
  cost int not null,
  created_at timestamptz not null default now()
);

create table if not exists public.hm_annivs (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  title text not null check (char_length(title) between 1 and 20),
  day date not null,
  yearly boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.hm_capsules (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  body text not null check (char_length(body) between 1 and 300),
  open_on date not null,
  created_at timestamptz not null default now()
);

create table if not exists public.hm_seat_devices (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  token_hash text not null,
  label text not null default '' check (char_length(label) <= 40),
  created_at timestamptz not null default now(),
  unique (code, token_hash)
);

create table if not exists public.hm_seat_links (
  link_hash text primary key,
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  expires_at timestamptz not null,
  used_at timestamptz,
  created_at timestamptz not null default now()
);

insert into public.hm_seat_devices (code, seat, token_hash, label)
select code, 'pink', pink_hash, '처음 연 기기' from public.hm_couples where pink_hash is not null
on conflict (code, token_hash) do nothing;

insert into public.hm_seat_devices (code, seat, token_hash, label)
select code, 'blue', blue_hash, '처음 연 기기' from public.hm_couples where blue_hash is not null
on conflict (code, token_hash) do nothing;

create index if not exists hm_seat_devices_seat_idx on public.hm_seat_devices (code, seat, created_at);
create index if not exists hm_seat_links_seat_idx on public.hm_seat_links (code, seat);
create index if not exists hm_answers_code_idx on public.hm_answers (code, qday desc);
create index if not exists hm_talk_code_idx on public.hm_talk (code, qday, created_at);
create index if not exists hm_gifts_code_idx on public.hm_gifts (code, created_at);
create index if not exists hm_annivs_code_idx on public.hm_annivs (code);
create index if not exists hm_capsules_code_idx on public.hm_capsules (code, open_on);

alter table public.hm_couples enable row level security;
alter table public.hm_entries enable row level security;
alter table public.hm_replies enable row level security;
alter table public.hm_answers enable row level security;
alter table public.hm_talk enable row level security;
alter table public.hm_checkins enable row level security;
alter table public.hm_gifts enable row level security;
alter table public.hm_annivs enable row level security;
alter table public.hm_capsules enable row level security;
alter table public.hm_seat_devices enable row level security;
alter table public.hm_seat_links enable row level security;

revoke all on public.hm_couples from anon, authenticated;
revoke all on public.hm_entries from anon, authenticated;
revoke all on public.hm_replies from anon, authenticated;
revoke all on public.hm_answers from anon, authenticated;
revoke all on public.hm_talk from anon, authenticated;
revoke all on public.hm_checkins from anon, authenticated;
revoke all on public.hm_gifts from anon, authenticated;
revoke all on public.hm_annivs from anon, authenticated;
revoke all on public.hm_capsules from anon, authenticated;
revoke all on public.hm_seat_devices from anon, authenticated;
revoke all on public.hm_seat_links from anon, authenticated;

create or replace function public.hm_hash(p text)
returns text
language sql
immutable
as $$
  select encode(sha256(convert_to(coalesce(p, ''), 'UTF8')), 'hex')
$$;

create or replace function public.hm_today()
returns date
language sql
stable
as $$
  select (now() at time zone 'Asia/Seoul')::date
$$;

create or replace function public.hm_ms(t timestamptz)
returns bigint
language sql
immutable
as $$
  select (extract(epoch from t) * 1000)::bigint
$$;

create or replace function public.hm_seat_of(p_code text, p_token text)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select case
    when char_length(coalesce(p_token, '')) < 16 then null
    else (select d.seat from hm_seat_devices d where d.code = p_code and d.token_hash = hm_hash(p_token))
  end
$$;

create or replace function public.hm_seat_sync(p_code text, p_seat text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v text;
begin
  select d.token_hash into v from hm_seat_devices d
  where d.code = p_code and d.seat = p_seat order by d.created_at, d.id limit 1;
  if p_seat = 'pink' then
    update hm_couples set pink_hash = v where code = p_code;
  else
    update hm_couples set blue_hash = v where code = p_code;
  end if;
end;
$$;

create or replace function public.hm_link_code()
returns text
language sql
volatile
as $$
  select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', get_byte(x.b, i) % 32 + 1, 1), '' order by i)
  from (select sha256(convert_to(gen_random_uuid()::text || gen_random_uuid()::text, 'UTF8')) b) x,
       generate_series(0, 7) i
$$;

create or replace function public.hm_item_cost(p_item text)
returns int
language sql
immutable
as $$
  select case p_item
    when 'ribbon' then 6 when 'flower' then 8 when 'glasses' then 10
    when 'scarf' then 12 when 'beanie' then 14 when 'crown' then 20
  end
$$;

create or replace function public.hm_coins(p_code text)
returns int
language sql
stable
security definer
set search_path = public
as $$
  select (2 * (select count(*) from hm_checkins where code = p_code)
        + 3 * (select count(*) from hm_answers where code = p_code)
        + 2 * (select count(*) from hm_entries where code = p_code)
        + 1 * (select count(*) from hm_replies where code = p_code)
        - coalesce((select sum(cost) from hm_gifts where code = p_code), 0))::int
$$;

create or replace function public.hm_state(p_code text, p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  c hm_couples;
  v_me text;
begin
  if coalesce(p_code, '') !~ '^[a-z0-9]{4,16}$' then raise exception 'bad_code'; end if;
  select * into c from hm_couples where code = p_code;
  if not found then
    return jsonb_build_object('v', 2, 'exists', false, 'pink', false, 'blue', false, 'me', null, 'diary', null, 'entries', '[]'::jsonb);
  end if;
  v_me := hm_seat_of(p_code, p_token);
  return jsonb_build_object(
    'v', 2,
    'exists', true,
    'pink', c.pink_hash is not null,
    'blue', c.blue_hash is not null,
    'me', v_me,
    'diary', case when c.diary_at is null then null else jsonb_build_object(
      'item', c.item, 'met', to_char(c.met, 'YYYY-MM-DD'), 'by', c.created_by, 'created', hm_ms(c.diary_at)) end,
    'entries', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', e.id, 'by', e.seat, 'title', e.title, 'body', e.body, 'stamp', e.stamp,
        'date', to_char(e.day, 'YYYY-MM-DD'), 't', hm_ms(e.created_at),
        'reply', case when r.entry_id is null then null else jsonb_build_object(
          'by', r.seat, 'stamp', r.stamp, 'text', r.body, 't', hm_ms(r.created_at)) end
      ) order by e.created_at desc)
      from (select * from hm_entries where code = p_code order by created_at desc limit 500) e
      left join hm_replies r on r.entry_id = e.id
    ), '[]'::jsonb),
    'qmin', c.q_min,
    'qby', c.q_by,
    'wear', jsonb_build_object('pink', c.pink_wear, 'blue', c.blue_wear),
    'coins', hm_coins(p_code),
    'notes', case when v_me is null then null else jsonb_build_object(
      'pink', case when c.pink_note is null then null else jsonb_build_object('text', c.pink_note, 't', hm_ms(c.pink_note_at)) end,
      'blue', case when c.blue_note is null then null else jsonb_build_object('text', c.blue_note, 't', hm_ms(c.blue_note_at)) end) end,
    'answers', coalesce((
      select jsonb_agg(jsonb_build_object(
        'qday', to_char(a.qday, 'YYYY-MM-DD'), 'seat', a.seat, 'qid', a.qid, 't', hm_ms(a.created_at),
        'body', case when a.seat = v_me or exists (
          select 1 from hm_answers m where m.code = p_code and m.qday = a.qday and m.seat = v_me) then a.body end,
        'mood', case when a.seat = v_me or exists (
          select 1 from hm_answers m where m.code = p_code and m.qday = a.qday and m.seat = v_me) then a.mood end
      ) order by a.qday desc)
      from (select * from hm_answers where code = p_code order by qday desc limit 400) a
    ), '[]'::jsonb),
    'talk', case when v_me is null then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', t.id, 'qday', to_char(t.qday, 'YYYY-MM-DD'), 'seat', t.seat, 'body', t.body, 't', hm_ms(t.created_at))
        order by t.created_at)
      from hm_talk t
      where t.code = p_code and t.qday > hm_today() - 120
        and exists (select 1 from hm_answers m where m.code = p_code and m.qday = t.qday and m.seat = v_me)
    ), '[]'::jsonb) end,
    'checkins', coalesce((
      select jsonb_agg(jsonb_build_object('seat', k.seat, 'day', to_char(k.day, 'YYYY-MM-DD')))
      from hm_checkins k where k.code = p_code and k.day > hm_today() - 60
    ), '[]'::jsonb),
    'gifts', coalesce((
      select jsonb_agg(jsonb_build_object('id', g.id, 'giver', g.giver, 'item', g.item, 't', hm_ms(g.created_at)) order by g.created_at)
      from hm_gifts g where g.code = p_code
    ), '[]'::jsonb),
    'annivs', coalesce((
      select jsonb_agg(jsonb_build_object('id', n.id, 'seat', n.seat, 'title', n.title,
        'day', to_char(n.day, 'YYYY-MM-DD'), 'yearly', n.yearly) order by n.day)
      from hm_annivs n where n.code = p_code
    ), '[]'::jsonb),
    'capsules', case when v_me is null then '[]'::jsonb else coalesce((
      select jsonb_agg(jsonb_build_object('id', x.id, 'seat', x.seat, 'open', to_char(x.open_on, 'YYYY-MM-DD'),
        't', hm_ms(x.created_at), 'body', case when x.open_on <= hm_today() then x.body end) order by x.open_on)
      from hm_capsules x where x.code = p_code
    ), '[]'::jsonb) end
  );
end;
$$;

create or replace function public.hm_claim(p_code text, p_seat text, p_token text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_have text;
begin
  if coalesce(p_code, '') !~ '^[a-z0-9]{4,16}$' then raise exception 'bad_code'; end if;
  if p_seat not in ('pink', 'blue') then raise exception 'bad_seat'; end if;
  if char_length(coalesce(p_token, '')) < 16 then raise exception 'bad_token'; end if;

  insert into hm_couples (code) values (p_code) on conflict (code) do nothing;

  v_have := hm_seat_of(p_code, p_token);
  if v_have is not null then return v_have; end if;

  if p_seat = 'pink' then
    update hm_couples set pink_hash = hm_hash(p_token) where code = p_code and pink_hash is null;
  else
    update hm_couples set blue_hash = hm_hash(p_token) where code = p_code and blue_hash is null;
  end if;
  if not found then raise exception 'seat_taken'; end if;
  delete from hm_seat_devices where code = p_code and seat = p_seat;
  insert into hm_seat_devices (code, seat, token_hash, label) values (p_code, p_seat, hm_hash(p_token), '처음 연 기기');
  return p_seat;
end;
$$;

create or replace function public.hm_release(p_code text, p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  delete from hm_seat_devices where code = p_code and token_hash = hm_hash(p_token);
  perform hm_seat_sync(p_code, v_seat);
end;
$$;

create or replace function public.hm_devices(p_code text, p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  return jsonb_build_object(
    'seat', v_seat,
    'max', 3,
    'list', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', d.id, 'label', d.label, 't', hm_ms(d.created_at), 'me', d.token_hash = hm_hash(p_token)
      ) order by d.created_at, d.id)
      from hm_seat_devices d where d.code = p_code and d.seat = v_seat
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.hm_device_remove(p_code text, p_token text, p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if exists (select 1 from hm_seat_devices where id = p_id and token_hash = hm_hash(p_token)) then
    raise exception 'is_me';
  end if;
  delete from hm_seat_devices where id = p_id and code = p_code and seat = v_seat;
  if not found then raise exception 'no_device'; end if;
  perform hm_seat_sync(p_code, v_seat);
end;
$$;

create or replace function public.hm_link_make(p_code text, p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_link text;
  v_exp timestamptz := now() + interval '10 minutes';
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if (select count(*) from hm_seat_devices where code = p_code and seat = v_seat) >= 3 then
    raise exception 'too_many_devices';
  end if;
  delete from hm_seat_links
  where (code = p_code and seat = v_seat and used_at is null) or expires_at < now() - interval '1 day';
  v_link := hm_link_code();
  insert into hm_seat_links (link_hash, code, seat, expires_at) values (hm_hash(v_link), p_code, v_seat, v_exp);
  return jsonb_build_object('link', v_link, 'expires', hm_ms(v_exp));
end;
$$;

create or replace function public.hm_link_use(p_link text, p_token text, p_label text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_link text := upper(regexp_replace(coalesce(p_link, ''), '[^A-Za-z0-9]', '', 'g'));
  v_label text := left(trim(coalesce(p_label, '')), 40);
  v_have text;
  r hm_seat_links;
begin
  if char_length(coalesce(p_token, '')) < 16 then raise exception 'bad_token'; end if;
  if v_link !~ '^[A-Z0-9]{8}$' then raise exception 'bad_link'; end if;
  select * into r from hm_seat_links where link_hash = hm_hash(v_link) for update;
  if not found or r.used_at is not null or r.expires_at < now() then raise exception 'bad_link'; end if;
  v_have := hm_seat_of(r.code, p_token);
  if v_have = r.seat then
    update hm_seat_links set used_at = now() where link_hash = r.link_hash;
    return jsonb_build_object('code', r.code, 'seat', r.seat, 'already', true);
  end if;
  if v_have is not null then raise exception 'other_seat'; end if;
  if not exists (select 1 from hm_seat_devices where code = r.code and seat = r.seat) then
    raise exception 'bad_link';
  end if;
  if (select count(*) from hm_seat_devices where code = r.code and seat = r.seat) >= 3 then
    raise exception 'too_many_devices';
  end if;
  insert into hm_seat_devices (code, seat, token_hash, label)
  values (r.code, r.seat, hm_hash(p_token), case when v_label = '' then '새 기기' else v_label end);
  update hm_seat_links set used_at = now() where link_hash = r.link_hash;
  return jsonb_build_object('code', r.code, 'seat', r.seat, 'already', false);
end;
$$;

create or replace function public.hm_create(p_code text, p_token text, p_item text, p_met text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_met date;
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if char_length(trim(coalesce(p_item, ''))) not between 1 and 24 then raise exception 'bad_item'; end if;
  if coalesce(p_met, '') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'bad_date'; end if;
  v_met := p_met::date;
  if v_met > hm_today() or v_met < date '1970-01-01' then raise exception 'bad_date'; end if;

  update hm_couples set item = trim(p_item), met = v_met, created_by = v_seat, diary_at = now()
  where code = p_code and diary_at is null;
  if not found then raise exception 'diary_exists'; end if;
end;
$$;

create or replace function public.hm_add_entry(p_code text, p_token text, p_title text, p_body text, p_stamp text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_id uuid;
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if not exists (select 1 from hm_couples where code = p_code and diary_at is not null) then raise exception 'no_diary'; end if;
  if char_length(trim(coalesce(p_title, ''))) not between 1 and 30 then raise exception 'bad_title'; end if;
  if char_length(coalesce(p_body, '')) > 300 then raise exception 'too_long'; end if;
  if (select count(*) from hm_entries where code = p_code and created_at > now() - interval '1 hour') >= 60 then
    raise exception 'too_many';
  end if;

  insert into hm_entries (code, seat, title, body, stamp, day)
  values (p_code, v_seat, trim(p_title), coalesce(p_body, ''), p_stamp, hm_today())
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.hm_add_reply(p_code text, p_token text, p_entry uuid, p_body text, p_stamp text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if char_length(coalesce(p_body, '')) > 40 then raise exception 'too_long'; end if;
  if not exists (select 1 from hm_entries where id = p_entry and code = p_code and seat <> v_seat) then
    raise exception 'cannot_reply';
  end if;

  insert into hm_replies (entry_id, code, seat, stamp, body)
  values (p_entry, p_code, v_seat, p_stamp, trim(coalesce(p_body, '')))
  on conflict (entry_id) do nothing;
  if not found then raise exception 'already_replied'; end if;
end;
$$;

create or replace function public.hm_answer(p_code text, p_token text, p_qday text, p_qid int, p_body text, p_mood text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_day date;
  v_start date;
  v_other int;
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  select (diary_at at time zone 'Asia/Seoul')::date into v_start from hm_couples where code = p_code;
  if v_start is null then raise exception 'no_diary'; end if;
  if coalesce(p_qday, '') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'bad_date'; end if;
  v_day := p_qday::date;
  if v_day > hm_today() or v_day < v_start - 1 then raise exception 'bad_date'; end if;
  if p_qid is null or p_qid not between 0 and 999 then raise exception 'bad_qid'; end if;
  if char_length(trim(coalesce(p_body, ''))) not between 1 and 150 then raise exception 'bad_body'; end if;
  if p_mood not in ('smile', 'flutter', 'kiss', 'laugh', 'sulk', 'moved', 'miss', 'cheer') then raise exception 'bad_mood'; end if;

  select qid into v_other from hm_answers where code = p_code and qday = v_day and seat <> v_seat;
  if found and v_other <> p_qid then raise exception 'qid_mismatch'; end if;

  insert into hm_answers (code, qday, seat, qid, body, mood)
  values (p_code, v_day, v_seat, p_qid, trim(p_body), p_mood)
  on conflict (code, qday, seat) do nothing;
  if not found then raise exception 'already_answered'; end if;
end;
$$;

create or replace function public.hm_talk_add(p_code text, p_token text, p_qday text, p_body text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_day date;
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if coalesce(p_qday, '') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'bad_date'; end if;
  v_day := p_qday::date;
  if (select count(*) from hm_answers where code = p_code and qday = v_day) < 2 then raise exception 'not_open'; end if;
  if char_length(trim(coalesce(p_body, ''))) not between 1 and 60 then raise exception 'bad_body'; end if;
  if (select count(*) from hm_talk where code = p_code and qday = v_day) >= 40 then raise exception 'too_many'; end if;
  insert into hm_talk (code, qday, seat, body) values (p_code, v_day, v_seat, trim(p_body));
end;
$$;

create or replace function public.hm_set_qtime(p_code text, p_token text, p_min int)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if p_min is null or p_min not between 0 and 1439 then raise exception 'bad_time'; end if;
  update hm_couples set q_min = p_min, q_by = v_seat where code = p_code;
end;
$$;

create or replace function public.hm_set_note(p_code text, p_token text, p_body text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_body text := nullif(trim(coalesce(p_body, '')), '');
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if char_length(coalesce(v_body, '')) > 40 then raise exception 'too_long'; end if;
  if v_seat = 'pink' then
    update hm_couples set pink_note = v_body, pink_note_at = now() where code = p_code;
  else
    update hm_couples set blue_note = v_body, blue_note_at = now() where code = p_code;
  end if;
end;
$$;

create or replace function public.hm_checkin(p_code text, p_token text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  insert into hm_checkins (code, seat, day) values (p_code, v_seat, hm_today()) on conflict do nothing;
  return found;
end;
$$;

create or replace function public.hm_gift(p_code text, p_token text, p_item text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_cost int := hm_item_cost(p_item);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if v_cost is null then raise exception 'bad_item'; end if;
  perform 1 from hm_couples where code = p_code for update;
  if hm_coins(p_code) < v_cost then raise exception 'no_coins'; end if;
  insert into hm_gifts (code, giver, item, cost) values (p_code, v_seat, p_item, v_cost);
  if v_seat = 'pink' then
    update hm_couples set blue_wear = p_item where code = p_code;
  else
    update hm_couples set pink_wear = p_item where code = p_code;
  end if;
end;
$$;

create or replace function public.hm_wear(p_code text, p_token text, p_item text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if p_item <> 'none' and not exists (
    select 1 from hm_gifts where code = p_code and giver <> v_seat and item = p_item) then
    raise exception 'not_owned';
  end if;
  if v_seat = 'pink' then
    update hm_couples set pink_wear = p_item where code = p_code;
  else
    update hm_couples set blue_wear = p_item where code = p_code;
  end if;
end;
$$;

create or replace function public.hm_anniv_add(p_code text, p_token text, p_title text, p_day text, p_yearly boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if char_length(trim(coalesce(p_title, ''))) not between 1 and 20 then raise exception 'bad_title'; end if;
  if coalesce(p_day, '') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'bad_date'; end if;
  if (select count(*) from hm_annivs where code = p_code) >= 30 then raise exception 'too_many'; end if;
  insert into hm_annivs (code, seat, title, day, yearly) values (p_code, v_seat, trim(p_title), p_day::date, coalesce(p_yearly, false));
end;
$$;

create or replace function public.hm_anniv_del(p_code text, p_token text, p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if hm_seat_of(p_code, p_token) is null then raise exception 'not_seated'; end if;
  delete from hm_annivs where code = p_code and id = p_id;
end;
$$;

create or replace function public.hm_capsule_add(p_code text, p_token text, p_body text, p_open text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_open date;
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if char_length(trim(coalesce(p_body, ''))) not between 1 and 300 then raise exception 'bad_body'; end if;
  if coalesce(p_open, '') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'bad_date'; end if;
  v_open := p_open::date;
  if v_open <= hm_today() or v_open > hm_today() + 1100 then raise exception 'bad_date'; end if;
  if (select count(*) from hm_capsules where code = p_code and seat = v_seat and open_on > hm_today()) >= 10 then
    raise exception 'too_many';
  end if;
  insert into hm_capsules (code, seat, body, open_on) values (p_code, v_seat, trim(p_body), v_open);
end;
$$;

revoke all on function public.hm_seat_of(text, text) from public, anon, authenticated;
revoke all on function public.hm_coins(text) from public, anon, authenticated;
revoke all on function public.hm_seat_sync(text, text) from public, anon, authenticated;
revoke all on function public.hm_link_code() from public, anon, authenticated;
grant execute on function public.hm_devices(text, text) to anon, authenticated;
grant execute on function public.hm_device_remove(text, text, uuid) to anon, authenticated;
grant execute on function public.hm_link_make(text, text) to anon, authenticated;
grant execute on function public.hm_link_use(text, text, text) to anon, authenticated;
grant execute on function public.hm_answer(text, text, text, int, text, text) to anon, authenticated;
grant execute on function public.hm_talk_add(text, text, text, text) to anon, authenticated;
grant execute on function public.hm_set_qtime(text, text, int) to anon, authenticated;
grant execute on function public.hm_set_note(text, text, text) to anon, authenticated;
grant execute on function public.hm_checkin(text, text) to anon, authenticated;
grant execute on function public.hm_gift(text, text, text) to anon, authenticated;
grant execute on function public.hm_wear(text, text, text) to anon, authenticated;
grant execute on function public.hm_anniv_add(text, text, text, text, boolean) to anon, authenticated;
grant execute on function public.hm_anniv_del(text, text, uuid) to anon, authenticated;
grant execute on function public.hm_capsule_add(text, text, text, text) to anon, authenticated;
grant execute on function public.hm_state(text, text) to anon, authenticated;
grant execute on function public.hm_claim(text, text, text) to anon, authenticated;
grant execute on function public.hm_release(text, text) to anon, authenticated;
grant execute on function public.hm_create(text, text, text, text) to anon, authenticated;
grant execute on function public.hm_add_entry(text, text, text, text, text) to anon, authenticated;
grant execute on function public.hm_add_reply(text, text, uuid, text, text) to anon, authenticated;
