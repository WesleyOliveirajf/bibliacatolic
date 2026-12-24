-- Gera a reflexão do dia sem depender de um visitante: 00:10 no horário de
-- Brasília, com nova tentativa às 06:10 (se já existir, a função só a devolve).
-- A chave abaixo é a publicável, a mesma que o site envia.
create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule(
  'reflexao-do-dia',
  '10 3,9 * * *',
  $$
  select net.http_post(
    url := 'https://ufuciobyiyohsstelexc.supabase.co/functions/v1/daily-reflection',
    headers := jsonb_build_object('Content-Type', 'application/json', 'apikey', 'sb_publishable_hf-zQrddHRB4HgVh-eAnrA_V6zOSS8A'),
    body := '{}'::jsonb,
    timeout_milliseconds := 180000
  );
  $$
);
