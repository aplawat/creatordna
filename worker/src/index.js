// CreatorDNA proxy: keeps Gemini + YouTube API keys off the phone.
// Free tiers: Cloudflare Workers (100k req/day), Gemini API free tier, YouTube Data API (10k units/day).

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, X-App-Key',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
};

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json', ...CORS } });

const GEMINI = 'https://generativelanguage.googleapis.com/v1beta/models';
const YT = 'https://www.googleapis.com/youtube/v3';

async function gemini(env, parts, { system, asJson = true } = {}) {
  const model = env.GEMINI_MODEL || 'gemini-2.5-flash';
  const body = {
    contents: [{ role: 'user', parts }],
    generationConfig: { temperature: 0.9, ...(asJson ? { responseMimeType: 'application/json' } : {}) },
  };
  if (system) body.systemInstruction = { parts: [{ text: system }] };
  const r = await fetch(`${GEMINI}/${model}:generateContent`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-goog-api-key': env.GEMINI_API_KEY },
    body: JSON.stringify(body),
  });
  if (r.status === 429) return { error: 'rate_limited', status: 429 };
  if (!r.ok) return { error: `gemini_${r.status}`, status: 502 };
  const data = await r.json();
  const text = (data.candidates?.[0]?.content?.parts ?? []).map((p) => p.text ?? '').join('');
  return { text };
}

async function embed(env, texts) {
  const model = env.EMBED_MODEL || 'gemini-embedding-001';
  const r = await fetch(`${GEMINI}/${model}:batchEmbedContents`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'x-goog-api-key': env.GEMINI_API_KEY },
    body: JSON.stringify({
      requests: texts.slice(0, 50).map((t) => ({ model: `models/${model}`, content: { parts: [{ text: String(t) }] } })),
    }),
  });
  if (!r.ok) return { error: `embed_${r.status}`, status: r.status === 429 ? 429 : 502 };
  const data = await r.json();
  return { embeddings: (data.embeddings ?? []).map((e) => e.values) };
}

const ytItems = (items) =>
  (items ?? []).map((i) => ({
    title: i.snippet?.title ?? '',
    channel: i.snippet?.channelTitle ?? '',
    description: (i.snippet?.description ?? '').slice(0, 300),
  }));

async function ytSearch(env, q) {
  const u = new URL(`${YT}/search`);
  Object.entries({ part: 'snippet', q: `${q} #shorts`, type: 'video', videoDuration: 'short', maxResults: '25', order: 'relevance', key: env.YOUTUBE_API_KEY })
    .forEach(([k, v]) => u.searchParams.set(k, v));
  const r = await fetch(u, { cf: { cacheTtl: 21600, cacheEverything: true } });
  if (!r.ok) return { error: `youtube_${r.status}`, status: 502 };
  return { items: ytItems((await r.json()).items) };
}

async function ytChannel(env, handle) {
  const c = new URL(`${YT}/channels`);
  c.searchParams.set('part', 'contentDetails');
  c.searchParams.set('forHandle', handle);
  c.searchParams.set('key', env.YOUTUBE_API_KEY);
  const cr = await fetch(c);
  if (!cr.ok) return { error: `youtube_${cr.status}`, status: 502 };
  const uploads = (await cr.json()).items?.[0]?.contentDetails?.relatedPlaylists?.uploads;
  if (!uploads) return { items: [] };
  const p = new URL(`${YT}/playlistItems`);
  Object.entries({ part: 'snippet', playlistId: uploads, maxResults: '25', key: env.YOUTUBE_API_KEY }).forEach(([k, v]) => p.searchParams.set(k, v));
  const pr = await fetch(p);
  if (!pr.ok) return { error: `youtube_${pr.status}`, status: 502 };
  return { items: ytItems((await pr.json()).items) };
}

function result(r) {
  return r.error ? json({ error: r.error }, r.status ?? 500) : json(r);
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') return new Response(null, { headers: CORS });
    const url = new URL(request.url);
    if (url.pathname === '/health') return json({ ok: true });
    if (!env.APP_KEY || request.headers.get('X-App-Key') !== env.APP_KEY) return json({ error: 'unauthorized' }, 401);

    try {
      if (request.method === 'POST') {
        const body = await request.json();
        if (url.pathname === '/v1/generate') {
          if (!body.prompt || String(body.prompt).length > 20000) return json({ error: 'bad_prompt' }, 400);
          return result(await gemini(env, [{ text: String(body.prompt) }], { system: body.system, asJson: body.json !== false }));
        }
        if (url.pathname === '/v1/transcribe') {
          if (!body.audioBase64 || body.audioBase64.length > 14_000_000) return json({ error: 'audio_too_large' }, 413);
          return result(await gemini(env, [{ inlineData: { mimeType: body.mime || 'audio/mp4', data: body.audioBase64 } }, { text: String(body.prompt || 'Transcribe.') }]));
        }
        if (url.pathname === '/v1/embed') {
          if (!Array.isArray(body.texts) || body.texts.length === 0) return json({ error: 'bad_texts' }, 400);
          return result(await embed(env, body.texts));
        }
      }
      if (request.method === 'GET' && url.pathname === '/v1/youtube/search') {
        const q = (url.searchParams.get('q') || '').slice(0, 200);
        return q ? result(await ytSearch(env, q)) : json({ error: 'missing_q' }, 400);
      }
      if (request.method === 'GET' && url.pathname === '/v1/youtube/channel') {
        const h = (url.searchParams.get('handle') || '').replace(/^@/, '').slice(0, 100);
        return h ? result(await ytChannel(env, h)) : json({ error: 'missing_handle' }, 400);
      }
      return json({ error: 'not_found' }, 404);
    } catch (e) {
      return json({ error: 'server_error' }, 500);
    }
  },
};
