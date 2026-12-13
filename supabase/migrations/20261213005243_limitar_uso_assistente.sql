create table if not exists public.study_chat_daily_usage (
  usage_date date primary key,
  requests integer not null default 0 check (requests >= 0)
);

alter table public.study_chat_daily_usage enable row level security;
revoke all on public.study_chat_daily_usage from public, anon, authenticated;

create or replace function public.reserve_study_chat_request()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  count_today integer;
begin
  insert into public.study_chat_daily_usage (usage_date, requests)
  values ((now() at time zone 'UTC')::date, 1)
  on conflict (usage_date) do update
    set requests = public.study_chat_daily_usage.requests + 1
    where public.study_chat_daily_usage.requests < 50
  returning requests into count_today;
  return count_today is not null;
end;
$$;
revoke all on function public.reserve_study_chat_request() from public, anon, authenticated;
grant execute on function public.reserve_study_chat_request() to service_role;
