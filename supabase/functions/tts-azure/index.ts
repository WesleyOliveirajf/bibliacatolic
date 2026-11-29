// Converte texto em áudio MP3 com as vozes neurais do Azure Speech.
// A chave (AZURE_SPEECH_KEY) e a região (AZURE_SPEECH_REGION) ficam como
// secrets do Supabase e nunca chegam ao aplicativo.

const ALLOWED_VOICES = new Set([
  "pt-BR-FranciscaNeural",
  "pt-BR-AntonioNeural",
  "pt-BR-YaraNeural",
  "pt-BR-DonatoNeural",
]);
const DEFAULT_VOICE = "pt-BR-FranciscaNeural";
const MAX_CHARS = 3000;
const OUTPUT_FORMAT = "audio-24khz-48kbitrate-mono-mp3";

const CORS_HEADERS = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};

function jsonError(status: number, message: string): Response {
  return new Response(JSON.stringify({ error: message }), {
    status,
    headers: { ...CORS_HEADERS, "content-type": "application/json" },
  });
}

function escapeXml(text: string): string {
  return text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&apos;");
}

export function buildSsml(text: string, voice: string, ratePercent: number): string {
  const sign = ratePercent >= 0 ? "+" : "";
  return (
    `<speak version="1.0" xml:lang="pt-BR">` +
    `<voice name="${voice}">` +
    `<prosody rate="${sign}${ratePercent}%">${escapeXml(text)}</prosody>` +
    `</voice></speak>`
  );
}

Deno.serve(async (req: Request): Promise<Response> => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return jsonError(405, "Método não permitido.");
  }

  const key = Deno.env.get("AZURE_SPEECH_KEY");
  const region = Deno.env.get("AZURE_SPEECH_REGION");
  if (!key || !region || !/^[a-z0-9]+$/.test(region)) {
    return jsonError(503, "Voz neural não configurada no servidor.");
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

  const upstream = await fetch(
    `https://${region}.tts.speech.microsoft.com/cognitiveservices/v1`,
    {
      method: "POST",
      headers: {
        "Ocp-Apim-Subscription-Key": key,
        "Content-Type": "application/ssml+xml",
        "X-Microsoft-OutputFormat": OUTPUT_FORMAT,
        "User-Agent": "estudo-biblico-tts",
      },
      body: buildSsml(text, voice, ratePercent),
    },
  );

  if (!upstream.ok) {
    return jsonError(502, `Serviço de voz respondeu ${upstream.status}.`);
  }

  return new Response(upstream.body, {
    status: 200,
    headers: {
      ...CORS_HEADERS,
      "content-type": "audio/mpeg",
      "cache-control": "private, max-age=3600",
    },
  });
});
