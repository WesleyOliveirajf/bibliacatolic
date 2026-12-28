import { gospelFromLiturgy, handleDailyReflection } from './handler.mjs';

function serviceKey(): string | undefined {
  const raw = Deno.env.get('SUPABASE_SECRET_KEYS');
  if (raw) {
    const keys = JSON.parse(raw);
    if (typeof keys.default === 'string') return keys.default;
  }
  return Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? undefined;
}

function restHeaders(key: string) {
  return { apikey: key, authorization: `Bearer ${key}`, 'content-type': 'application/json' };
}

Deno.serve((request: Request) => {
  const url = Deno.env.get('SUPABASE_URL');
  const key = serviceKey();
  return handleDailyReflection(request, {
    apiKey: Deno.env.get('GEMINI_API_KEY'),
    // Fixo no código: o modelo de GEMINI_MODEL não respondia dentro do prazo.
    model: 'gemini-3.5-flash-lite',
    loadGospel: async (date: string) => {
      const [year, month, day] = date.split('-');
      const response = await fetch(
        `https://liturgia.up.railway.app/v2/?dia=${Number(day)}&mes=${Number(month)}&ano=${year}`,
        { signal: AbortSignal.timeout(15000) },
      );
      if (!response.ok) return null;
      return gospelFromLiturgy(await response.json());
    },
    loadCached: async (date: string) => {
      if (!url || !key) throw new Error('Banco ausente');
      const response = await fetch(
        `${url}/rest/v1/daily_reflections?reflection_date=eq.${date}&select=gospel_hash,payload`,
        { headers: restHeaders(key), signal: AbortSignal.timeout(10000) },
      );
      if (!response.ok) throw new Error('Falha ao ler a reflexão');
      const rows = await response.json();
      const row = Array.isArray(rows) ? rows[0] : null;
      if (!row) return null;
      return { hash: row.gospel_hash, payload: row.payload };
    },
    save: async (date: string, hash: string, payload: unknown) => {
      if (!url || !key) throw new Error('Banco ausente');
      const response = await fetch(`${url}/rest/v1/daily_reflections`, {
        method: 'POST',
        headers: { ...restHeaders(key), prefer: 'resolution=merge-duplicates' },
        body: JSON.stringify({
          reflection_date: date,
          gospel_hash: hash,
          payload,
          updated_at: new Date().toISOString(),
        }),
        signal: AbortSignal.timeout(10000),
      });
      if (!response.ok) throw new Error('Falha ao guardar a reflexão');
    },
  });
});
