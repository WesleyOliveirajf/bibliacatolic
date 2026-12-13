-- Reflexão do dia gerada a partir do Evangelho. Só a função do servidor lê e grava.
create table if not exists public.daily_reflections (
  reflection_date date primary key,
  gospel_hash text not null,
  payload jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.daily_reflections enable row level security;
revoke all on public.daily_reflections from public, anon, authenticated;
