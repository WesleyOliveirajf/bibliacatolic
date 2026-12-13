import { handleStudyChat } from './handler.mjs';
import { loadEdition, retrieveSources } from './retrieval.mjs';

async function reserveRequest(): Promise<boolean> {
  const url = Deno.env.get('SUPABASE_URL');
  const keys = JSON.parse(Deno.env.get('SUPABASE_SECRET_KEYS') ?? '{}');
  const key = keys.default ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) throw new Error('Configuração do banco ausente');
  const response = await fetch(`${url}/rest/v1/rpc/reserve_study_chat_request`, {
    method: 'POST',
    headers: { apikey: key, 'content-type': 'application/json' },
    body: '{}',
  });
  if (!response.ok) throw new Error('Falha ao verificar limite');
  return await response.json() === true;
}

function database() {
  const keys = JSON.parse(Deno.env.get('SUPABASE_PUBLISHABLE_KEYS') ?? '{}');
  return { url: Deno.env.get('SUPABASE_URL'), key: keys.default ?? Deno.env.get('SUPABASE_ANON_KEY') };
}

Deno.serve((request: Request) => handleStudyChat(request, {
  apiKey: Deno.env.get('GEMINI_API_KEY'),
  model: Deno.env.get('GEMINI_MODEL'),
  reserve: reserveRequest,
  loadEdition: (editionId: unknown) => loadEdition(editionId, database()),
  retrieve: (plan: unknown, edition: unknown) => retrieveSources(plan, edition, database()),
}));
