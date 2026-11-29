create extension if not exists pg_net;
create extension if not exists pg_cron;

select cron.schedule('hm-push', '* * * * *', 'select public.hm_push_cron()');
