create table if not exists public.hm_push_keys (
  id int primary key default 1 check (id = 1),
  public_key text not null,
  private_jwk jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists public.hm_push_subs (
  id uuid primary key default gen_random_uuid(),
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  device_id uuid references public.hm_seat_devices(id) on delete cascade,
  endpoint text not null check (char_length(endpoint) <= 1000),
  p256dh text not null check (p256dh ~ '^[A-Za-z0-9_-]{80,100}={0,2}$'),
  auth text not null check (auth ~ '^[A-Za-z0-9_-]{16,30}={0,2}$'),
  kinds text[] not null default array['q', 'partner', 'poke', 'anniv', 'letter'],
  label text not null default '' check (char_length(label) <= 40),
  fail int not null default 0,
  last_ok timestamptz,
  created_at timestamptz not null default now(),
  unique (code, endpoint)
);

create table if not exists public.hm_push_queue (
  id bigserial primary key,
  code text not null references public.hm_couples(code) on delete cascade,
  seat text not null check (seat in ('pink', 'blue')),
  kind text not null check (kind in ('q', 'partner', 'poke', 'anniv', 'letter', 'test')),
  ref text not null,
  title text not null,
  body text not null default '',
  url text not null default '',
  send_after timestamptz not null default now(),
  status text not null default 'wait' check (status in ('wait', 'sent', 'skip')),
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  unique (code, seat, kind, ref)
);

create index if not exists hm_push_subs_seat_idx on public.hm_push_subs (code, seat);
create index if not exists hm_push_queue_due_idx on public.hm_push_queue (send_after) where status = 'wait';
create index if not exists hm_push_queue_seat_idx on public.hm_push_queue (code, seat, sent_at);

alter table public.hm_push_keys enable row level security;
alter table public.hm_push_subs enable row level security;
alter table public.hm_push_queue enable row level security;
revoke all on public.hm_push_keys from anon, authenticated;
revoke all on public.hm_push_subs from anon, authenticated;
revoke all on public.hm_push_queue from anon, authenticated;
revoke all on sequence public.hm_push_queue_id_seq from anon, authenticated;

create or replace function public.hm_kst()
returns timestamp
language sql
stable
as $$
  select now() at time zone 'Asia/Seoul'
$$;

create or replace function public.hm_who(p_seat text)
returns text
language sql
immutable
as $$
  select case p_seat when 'pink' then '분홍이' else '파랑이' end
$$;

create or replace function public.hm_push_url(p_code text, p_tab text)
returns text
language sql
immutable
as $$
  select 'heartmori.html?c=' || p_code || case when coalesce(p_tab, '') = '' then '' else '&t=' || p_tab end
$$;

create or replace function public.hm_push_put(
  p_code text, p_seat text, p_kind text, p_ref text, p_title text, p_body text, p_url text, p_quiet boolean
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_kst timestamp := hm_kst();
  v_h int := extract(hour from hm_kst())::int;
  v_after timestamptz := now();
begin
  if not exists (
    select 1 from hm_push_subs s
    where s.code = p_code and s.seat = p_seat and (p_kind = 'test' or p_kind = any(s.kinds))
  ) then
    return false;
  end if;
  if p_quiet and (v_h >= 22 or v_h < 8) then
    v_after := ((case when v_h >= 22 then v_kst::date + 1 else v_kst::date end) + time '08:00') at time zone 'Asia/Seoul';
  end if;
  insert into hm_push_queue (code, seat, kind, ref, title, body, url, send_after)
  values (p_code, p_seat, p_kind, p_ref, left(p_title, 60), left(coalesce(p_body, ''), 120), coalesce(p_url, ''), v_after)
  on conflict (code, seat, kind, ref) do nothing;
  return found;
end;
$$;

create or replace function public.hm_push_on_answer()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_other text := case new.seat when 'pink' then 'blue' else 'pink' end;
begin
  begin
    if exists (select 1 from hm_answers a where a.code = new.code and a.qday = new.qday and a.seat = v_other) then
      perform hm_push_put(new.code, v_other, 'partner', 'open:' || new.qday, '오늘의 봉투가 열렸어요',
        hm_who(new.seat) || ' 답도 도착했어요. 서로의 답을 볼 수 있어요', hm_push_url(new.code, 'q'), true);
    else
      perform hm_push_put(new.code, v_other, 'partner', 'ans:' || new.qday, hm_who(new.seat) || ' 오늘의 봉투에 답했어요',
        '내 답을 넣으면 ' || case new.seat when 'pink' then '분홍' else '파랑' end || '의 답이 열려요', hm_push_url(new.code, 'q'), true);
    end if;
  exception when others then
    null;
  end;
  return new;
end;
$$;

create or replace function public.hm_push_on_entry()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  begin
    perform hm_push_put(new.code, case new.seat when 'pink' then 'blue' else 'pink' end, 'partner', 'e:' || new.id,
      hm_who(new.seat) || ' 새 추억을 남겼어요', new.title, hm_push_url(new.code, 'home'), true);
  exception when others then
    null;
  end;
  return new;
end;
$$;

create or replace function public.hm_push_on_reply()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  begin
    perform hm_push_put(new.code, case new.seat when 'pink' then 'blue' else 'pink' end, 'partner', 'r:' || new.entry_id,
      hm_who(new.seat) || ' 답장을 남겼어요', case when new.body = '' then '추억에 도장을 찍었어요' else new.body end,
      hm_push_url(new.code, 'home'), true);
  exception when others then
    null;
  end;
  return new;
end;
$$;

drop trigger if exists hm_push_answer on public.hm_answers;
create trigger hm_push_answer after insert on public.hm_answers for each row execute function public.hm_push_on_answer();
drop trigger if exists hm_push_entry on public.hm_entries;
create trigger hm_push_entry after insert on public.hm_entries for each row execute function public.hm_push_on_entry();
drop trigger if exists hm_push_reply on public.hm_replies;
create trigger hm_push_reply after insert on public.hm_replies for each row execute function public.hm_push_on_reply();

create or replace function public.hm_push_plan()
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_kst timestamp := hm_kst();
  v_day date := hm_kst()::date;
  v_min int := (extract(hour from hm_kst()) * 60 + extract(minute from hm_kst()))::int;
  v_at int;
  v_qday date;
  v_dn int;
  v_y int;
  v_n int := 0;
  v_seat text;
  r record;
  a record;
begin
  delete from hm_push_queue where status <> 'wait' and created_at < now() - interval '30 days';
  update hm_push_queue set status = 'skip' where status = 'wait' and created_at < now() - interval '1 day';

  for r in
    select c.code, c.q_min, c.met, c.item from hm_couples c
    where c.diary_at is not null and exists (select 1 from hm_push_subs s where s.code = c.code)
  loop
    v_at := case when r.q_min between 480 and 1320 then r.q_min else 480 end;
    if v_min >= v_at and v_min < v_at + 120 then
      v_qday := (v_kst - make_interval(mins => r.q_min))::date;
      foreach v_seat in array array['pink', 'blue'] loop
        if not exists (select 1 from hm_answers x where x.code = r.code and x.qday = v_qday and x.seat = v_seat) then
          if hm_push_put(r.code, v_seat, 'q', 'q:' || v_qday, '오늘의 봉투가 도착했어요',
            '둘만 보는 오늘의 질문에 답해 볼까요?', hm_push_url(r.code, 'q'), false) then
            v_n := v_n + 1;
          end if;
        end if;
      end loop;
    end if;

    if v_min >= 540 and v_min < 660 then
      foreach v_seat in array array['pink', 'blue'] loop
        if r.met is not null then
          v_dn := v_day - r.met + 1;
          if v_dn > 0 and v_dn % 100 = 0 then
            perform hm_push_put(r.code, v_seat, 'anniv', 'd' || v_dn, '오늘은 우리 ' || v_dn || '일이에요',
              '함께한 ' || v_dn || '일, 축하해요', hm_push_url(r.code, 'home'), false);
          elsif v_dn > 0 and (v_dn + 1) % 100 = 0 then
            perform hm_push_put(r.code, v_seat, 'anniv', 'd' || (v_dn + 1) || 'e', '내일은 우리 ' || (v_dn + 1) || '일이에요',
              '하루 전에 미리 알려 드려요', hm_push_url(r.code, 'cal'), false);
          end if;
          v_y := extract(year from v_day)::int - extract(year from r.met)::int;
          if v_y >= 1 and to_char(r.met, 'MM-DD') = to_char(v_day, 'MM-DD') then
            perform hm_push_put(r.code, v_seat, 'anniv', 'y' || v_y, '오늘은 우리 ' || v_y || '주년이에요',
              '함께한 ' || v_y || '년, 축하해요', hm_push_url(r.code, 'home'), false);
          end if;
          v_y := extract(year from v_day + 1)::int - extract(year from r.met)::int;
          if v_y >= 1 and to_char(r.met, 'MM-DD') = to_char(v_day + 1, 'MM-DD') then
            perform hm_push_put(r.code, v_seat, 'anniv', 'y' || v_y || 'e', '내일은 우리 ' || v_y || '주년이에요',
              '하루 전에 미리 알려 드려요', hm_push_url(r.code, 'cal'), false);
          end if;
        end if;
        for a in select * from hm_annivs n where n.code = r.code loop
          if (a.yearly and a.day <= v_day and to_char(a.day, 'MM-DD') = to_char(v_day, 'MM-DD')) or (not a.yearly and a.day = v_day) then
            perform hm_push_put(r.code, v_seat, 'anniv', 'a:' || a.id || ':' || v_day, '오늘은 ' || a.title || ' 날이에요',
              '우리 기념일을 잊지 않았어요', hm_push_url(r.code, 'cal'), false);
          elsif (a.yearly and a.day <= v_day + 1 and to_char(a.day, 'MM-DD') = to_char(v_day + 1, 'MM-DD')) or (not a.yearly and a.day = v_day + 1) then
            perform hm_push_put(r.code, v_seat, 'anniv', 'a:' || a.id || ':' || (v_day + 1) || 'e', '내일은 ' || a.title || ' 날이에요',
              '하루 전에 미리 알려 드려요', hm_push_url(r.code, 'cal'), false);
          end if;
        end loop;
        for a in select * from hm_capsules x where x.code = r.code and x.open_on = v_day loop
          perform hm_push_put(r.code, v_seat, 'letter', 'c:' || a.id, '느린 편지가 열렸어요',
            hm_who(a.seat) || ' ' || to_char(a.created_at at time zone 'Asia/Seoul', 'YYYY.MM.DD') || '에 쓴 편지예요',
            hm_push_url(r.code, 'cal'), false);
        end loop;
      end loop;
    end if;
  end loop;
  return v_n;
end;
$$;

create or replace function public.hm_push_due()
returns int
language sql
stable
security definer
set search_path = public
as $$
  select count(*)::int from hm_push_queue where status = 'wait' and send_after <= now()
$$;

create or replace function public.hm_push_cron()
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_due int;
begin
  perform hm_push_plan();
  v_due := hm_push_due();
  if v_due > 0 and to_regnamespace('net') is not null then
    execute 'select net.http_post(url := $1, body := $2, headers := $3)'
    using 'https://byghmpyqwqaggpcbtkgz.supabase.co/functions/v1/hm-push',
          jsonb_build_object('action', 'tick'),
          jsonb_build_object('Content-Type', 'application/json');
  end if;
  return v_due;
end;
$$;

create or replace function public.hm_push_take(p_limit int)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_start timestamptz := (hm_kst()::date + time '00:00') at time zone 'Asia/Seoul';
  v_out jsonb := '[]'::jsonb;
  v_subs jsonb;
  q record;
begin
  for q in
    select * from hm_push_queue
    where status = 'wait' and send_after <= now()
    order by id
    limit least(greatest(coalesce(p_limit, 100), 1), 500)
    for update skip locked
  loop
    if q.kind <> 'test' and (
      select count(*) from hm_push_queue x
      where x.code = q.code and x.seat = q.seat and x.status = 'sent' and x.kind <> 'test' and x.sent_at >= v_start
    ) >= 3 then
      update hm_push_queue set status = 'skip' where id = q.id;
      continue;
    end if;
    select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'endpoint', s.endpoint, 'p256dh', s.p256dh, 'auth', s.auth)), '[]'::jsonb)
    into v_subs
    from hm_push_subs s
    where s.code = q.code and s.seat = q.seat and (q.kind = 'test' or q.kind = any(s.kinds));
    if jsonb_array_length(v_subs) = 0 then
      update hm_push_queue set status = 'skip' where id = q.id;
      continue;
    end if;
    update hm_push_queue set status = 'sent', sent_at = now() where id = q.id;
    v_out := v_out || jsonb_build_array(jsonb_build_object(
      'id', q.id, 'kind', q.kind, 'title', q.title, 'body', q.body, 'url', q.url,
      'tag', q.code || '-' || q.kind, 'subs', v_subs));
  end loop;
  return v_out;
end;
$$;

create or replace function public.hm_push_result(p_ok uuid[], p_gone uuid[], p_fail uuid[])
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from hm_push_subs where id = any(coalesce(p_gone, '{}'));
  update hm_push_subs set fail = 0, last_ok = now() where id = any(coalesce(p_ok, '{}'));
  update hm_push_subs set fail = fail + 1 where id = any(coalesce(p_fail, '{}'));
  delete from hm_push_subs where fail >= 5;
end;
$$;

create or replace function public.hm_push_vapid()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object('public_key', k.public_key, 'private_jwk', k.private_jwk) from hm_push_keys k where k.id = 1
$$;

create or replace function public.hm_push_vapid_init(p_public text, p_jwk jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if coalesce(p_public, '') !~ '^[A-Za-z0-9_-]{80,100}$' or p_jwk ->> 'kty' <> 'EC' or p_jwk ->> 'd' is null then
    raise exception 'bad_key';
  end if;
  insert into hm_push_keys (id, public_key, private_jwk) values (1, p_public, p_jwk) on conflict (id) do nothing;
  return hm_push_vapid();
end;
$$;

create or replace function public.hm_push_ok_endpoint(p text)
returns boolean
language sql
immutable
as $$
  select coalesce(p, '') ~ '^https://(fcm\.googleapis\.com|android\.googleapis\.com|updates\.push\.services\.mozilla\.com|push\.services\.mozilla\.com|web\.push\.apple\.com|[a-z0-9-]+\.push\.apple\.com|[a-z0-9.-]+\.notify\.windows\.com)/[!-~]+$'
$$;

create or replace function public.hm_push_save(
  p_code text, p_token text, p_endpoint text, p_p256dh text, p_auth text, p_kinds text[], p_label text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_dev uuid;
  v_kinds text[];
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if not hm_push_ok_endpoint(p_endpoint) then raise exception 'bad_endpoint'; end if;
  select coalesce(array_agg(distinct k), '{}') into v_kinds
  from unnest(coalesce(p_kinds, array['q', 'partner', 'poke', 'anniv', 'letter'])) k
  where k in ('q', 'partner', 'poke', 'anniv', 'letter');
  select d.id into v_dev from hm_seat_devices d where d.code = p_code and d.token_hash = hm_hash(p_token);
  delete from hm_push_subs where code = p_code and endpoint = p_endpoint and seat <> v_seat;
  if (select count(*) from hm_push_subs where code = p_code and seat = v_seat and endpoint <> p_endpoint) >= 6 then
    delete from hm_push_subs where id = (
      select id from hm_push_subs where code = p_code and seat = v_seat and endpoint <> p_endpoint
      order by coalesce(last_ok, created_at) limit 1);
  end if;
  insert into hm_push_subs (code, seat, device_id, endpoint, p256dh, auth, kinds, label)
  values (p_code, v_seat, v_dev, p_endpoint, p_p256dh, p_auth, v_kinds, left(trim(coalesce(p_label, '')), 40))
  on conflict (code, endpoint) do update
    set seat = excluded.seat, device_id = excluded.device_id, p256dh = excluded.p256dh, auth = excluded.auth,
        kinds = excluded.kinds, label = excluded.label, fail = 0;
  return jsonb_build_object('on', true, 'kinds', to_jsonb(v_kinds));
end;
$$;

create or replace function public.hm_push_state(p_code text, p_token text, p_endpoint text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  s hm_push_subs;
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  select * into s from hm_push_subs where code = p_code and endpoint = coalesce(p_endpoint, '') and seat = v_seat;
  return jsonb_build_object(
    'on', found,
    'kinds', case when found then to_jsonb(s.kinds) else '["q","partner","poke","anniv","letter"]'::jsonb end,
    'partner', exists (select 1 from hm_push_subs x where x.code = p_code and x.seat <> v_seat)
  );
end;
$$;

create or replace function public.hm_push_off(p_code text, p_token text, p_endpoint text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  delete from hm_push_subs where code = p_code and endpoint = coalesce(p_endpoint, '') and seat = v_seat;
end;
$$;

create or replace function public.hm_push_test(p_code text, p_token text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  if (select count(*) from hm_push_queue where code = p_code and seat = v_seat and kind = 'test'
      and created_at > now() - interval '1 day') >= 5 then
    raise exception 'too_many';
  end if;
  return hm_push_put(p_code, v_seat, 'test', 't:' || gen_random_uuid(),
    '하트모리 알림이 켜졌어요', '이제 짝꿍 소식과 오늘의 봉투를 알려 드릴게요', hm_push_url(p_code, 'home'), false);
end;
$$;

create or replace function public.hm_poke(p_code text, p_token text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seat text := hm_seat_of(p_code, p_token);
  v_other text;
  v_h int := extract(hour from hm_kst())::int;
  v_start timestamptz := (hm_kst()::date + time '00:00') at time zone 'Asia/Seoul';
begin
  if v_seat is null then raise exception 'not_seated'; end if;
  v_other := case v_seat when 'pink' then 'blue' else 'pink' end;
  if v_h >= 22 or v_h < 8 then return false; end if;
  if (select count(*) from hm_push_queue where code = p_code and seat = v_other and kind = 'poke' and created_at >= v_start) >= 3 then
    raise exception 'too_many';
  end if;
  return hm_push_put(p_code, v_other, 'poke', 'p:' || gen_random_uuid(),
    hm_who(v_seat) || ' 콕 찔렀어요', '오늘의 봉투가 기다리고 있어요', hm_push_url(p_code, 'q'), false);
end;
$$;

revoke all on function public.hm_push_put(text, text, text, text, text, text, text, boolean) from public, anon, authenticated;
revoke all on function public.hm_push_on_answer() from public, anon, authenticated;
revoke all on function public.hm_push_on_entry() from public, anon, authenticated;
revoke all on function public.hm_push_on_reply() from public, anon, authenticated;
revoke all on function public.hm_push_plan() from public, anon, authenticated;
revoke all on function public.hm_push_due() from public, anon, authenticated;
revoke all on function public.hm_push_cron() from public, anon, authenticated;
revoke all on function public.hm_push_take(int) from public, anon, authenticated;
revoke all on function public.hm_push_result(uuid[], uuid[], uuid[]) from public, anon, authenticated;
revoke all on function public.hm_push_vapid() from public, anon, authenticated;
revoke all on function public.hm_push_vapid_init(text, jsonb) from public, anon, authenticated;
grant execute on function public.hm_push_take(int) to service_role;
grant execute on function public.hm_push_result(uuid[], uuid[], uuid[]) to service_role;
grant execute on function public.hm_push_vapid() to service_role;
grant execute on function public.hm_push_vapid_init(text, jsonb) to service_role;
grant execute on function public.hm_push_cron() to service_role;
grant execute on function public.hm_push_save(text, text, text, text, text, text[], text) to anon, authenticated;
grant execute on function public.hm_push_state(text, text, text) to anon, authenticated;
grant execute on function public.hm_push_off(text, text, text) to anon, authenticated;
grant execute on function public.hm_push_test(text, text) to anon, authenticated;
grant execute on function public.hm_poke(text, text) to anon, authenticated;
