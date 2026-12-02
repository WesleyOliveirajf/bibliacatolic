// Converte texto em áudio MP3 com as vozes neurais do Azure Speech.
// A chave (AZURE_SPEECH_KEY) e a região (AZURE_SPEECH_REGION) ficam como
// secrets do Supabase e nunca chegam ao aplicativo.

const ALLOWED_VOICES = new Set([
  "pt-BR-ThalitaMultilingualNeural",
  "pt-BR-MacerioMultilingualNeural",
  "pt-BR-Thalita:DragonHDLatestNeural",
  "pt-BR-FranciscaNeural",
  "pt-BR-AntonioNeural",
  "pt-BR-YaraNeural",
  "pt-BR-DonatoNeural",
]);
const DEFAULT_VOICE = "pt-BR-ThalitaMultilingualNeural";
const MAX_CHARS = 3000;
const OUTPUT_FORMAT = "audio-24khz-96kbitrate-mono-mp3";
const MAX_CACHE_ENTRIES = 50;
const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX_REQUESTS = 60;

const audioCache = new Map<string, Uint8Array>();
const rateBuckets = new Map<string, { count: number; resetAt: number }>();

const CORS_HEADERS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers":
    "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "GET, POST, OPTIONS",
};

function jsonResponse(status: number, payload: unknown): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...CORS_HEADERS, "content-type": "application/json" },
  });
}

function jsonError(status: number, message: string): Response {
  return jsonResponse(status, { error: message });
}

function escapeXml(text: string): string {
  return text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&apos;");
}

function isConfigured(): { key?: string; region?: string; ok: boolean } {
  const key = Deno.env.get("AZURE_SPEECH_KEY");
  const region = Deno.env.get("AZURE_SPEECH_REGION");
  const ok = Boolean(key && region && /^[a-z0-9]+$/.test(region));
  return { key, region, ok };
}

function isRateLimited(req: Request): boolean {
  const forwarded = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim();
  const ip = forwarded || req.headers.get("cf-connecting-ip") || "unknown";
  const now = Date.now();
  const current = rateBuckets.get(ip);
  if (!current || now >= current.resetAt) {
    rateBuckets.set(ip, { count: 1, resetAt: now + RATE_LIMIT_WINDOW_MS });
    return false;
  }
  current.count += 1;
  return current.count > RATE_LIMIT_MAX_REQUESTS;
}

function fallbackVoiceFor(voice: string): string {
  if (voice.includes("Macerio")) return "pt-BR-AntonioNeural";
  return "pt-BR-FranciscaNeural";
}

export function buildSsml(
  text: string,
  voice: string,
  ratePercent: number,
): string {
  const sign = ratePercent >= 0 ? "+" : "";
  const blocks = text
    .split(/\n{2,}/)
    .map((part) => part.trim())
    .filter((part) => part.length > 0)
    .map((part) => escapeXml(part));
  const body = blocks.join('<break time="450ms"/>');

  return (
    `<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="pt-BR">` +
    `<voice name="${voice}">` +
    `<prosody rate="${sign}${ratePercent}%">${body}</prosody>` +
    `</voice></speak>`
  );
}

async function synthesizeAzure(
  region: string,
  key: string,
  ssml: string,
): Promise<Response> {
  return await fetch(
    `https://${region}.tts.speech.microsoft.com/cognitiveservices/v1`,
    {
      method: "POST",
      headers: {
        "Ocp-Apim-Subscription-Key": key,
        "Content-Type": "application/ssml+xml",
        "X-Microsoft-OutputFormat": OUTPUT_FORMAT,
        "User-Agent": "estudo-biblico-tts",
      },
      body: ssml,
    },
  );
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }

  const config = isConfigured();
  if (req.method === "GET") {
    return jsonResponse(200, { configured: config.ok });
  }

  if (req.method !== "POST") {
    return jsonError(405, "Método não permitido.");
  }

  if (!config.ok || !config.key || !config.region) {
    return jsonError(503, "Voz neural não configurada no servidor.");
  }

  if (isRateLimited(req)) {
    return jsonError(429, "Muitas requisições em sequência. Aguarde alguns instantes.");
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return jsonError(400, "Corpo da requisição inválido.");
  }

  const text = typeof body.text === "string" ? body.text.trim() : "";
  if (!text) return jsonError(400, "Texto vazio.");
  if (text.length > MAX_CHARS) {
    return jsonError(413, `Texto maior que ${MAX_CHARS} caracteres.`);
  }

  const voice = typeof body.voice === "string" && ALLOWED_VOICES.has(body.voice)
    ? body.voice
    : DEFAULT_VOICE;
  const rawRate = typeof body.ratePercent === "number" ? body.ratePercent : 0;
  const ratePercent = Math.max(-50, Math.min(100, Math.round(rawRate)));

  const cacheKey = `${voice}|${ratePercent}|${text}`;
  const cached = audioCache.get(cacheKey);
  if (cached) {
    audioCache.delete(cacheKey);
    audioCache.set(cacheKey, cached);
    return new Response(cached.slice().buffer, {
      status: 200,
      headers: {
        ...CORS_HEADERS,
        "content-type": "audio/mpeg",
        "cache-control": "public, max-age=86400",
      },
    });
  }

  let upstream = await synthesizeAzure(
    config.region,
    config.key,
    buildSsml(text, voice, ratePercent),
  );

  if (
    (upstream.status === 400 || upstream.status === 404) &&
    (voice.includes("Multilingual") || voice.includes("DragonHD"))
  ) {
    const fallbackVoice = fallbackVoiceFor(voice);
    upstream = await synthesizeAzure(
      config.region,
      config.key,
      buildSsml(text, fallbackVoice, ratePercent),
    );
  }

  if (!upstream.ok) {
    return jsonError(502, `Serviço de voz respondeu ${upstream.status}.`);
  }

  const bytes = new Uint8Array(await upstream.arrayBuffer());
  if (bytes.byteLength <= 200_000) {
    if (audioCache.size >= MAX_CACHE_ENTRIES) {
      const oldest = audioCache.keys().next().value;
      if (oldest) audioCache.delete(oldest);
    }
    audioCache.set(cacheKey, bytes);
  }

  return new Response(bytes.slice().buffer, {
    status: 200,
    headers: {
      ...CORS_HEADERS,
      "content-type": "audio/mpeg",
      "cache-control": "public, max-age=86400",
    },
  });
});
