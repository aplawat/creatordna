import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/index.js';

const env = { APP_KEY: 'k', GEMINI_API_KEY: 'g', YOUTUBE_API_KEY: 'y' };
let calls;

beforeEach(() => {
  calls = [];
  globalThis.fetch = async (url, init = {}) => {
    const u = String(url);
    calls.push({ url: u, init });
    if (u.includes(':generateContent')) return Response.json({ candidates: [{ content: { parts: [{ text: '{"ok":true}' }] } }] });
    if (u.includes(':batchEmbedContents')) return Response.json({ embeddings: [{ values: [1, 0] }, { values: [0, 1] }] });
    if (u.includes('/youtube/v3/search')) return Response.json({ items: [{ snippet: { title: 'T', channelTitle: 'C', description: 'D' } }] });
    if (u.includes('/youtube/v3/channels')) return Response.json({ items: [{ contentDetails: { relatedPlaylists: { uploads: 'UU1' } } }] });
    if (u.includes('/youtube/v3/playlistItems')) return Response.json({ items: [{ snippet: { title: 'Mine', channelTitle: 'Me' } }] });
    return new Response('nope', { status: 404 });
  };
});

const req = (path, { method = 'GET', body, key = 'k' } = {}) =>
  new Request(`https://w.dev${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', ...(key ? { 'X-App-Key': key } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });

test('health is public', async () => {
  const r = await worker.fetch(req('/health', { key: null }), env);
  assert.equal(r.status, 200);
});

test('rejects wrong app key', async () => {
  const r = await worker.fetch(req('/v1/generate', { method: 'POST', body: { prompt: 'x' }, key: 'bad' }), env);
  assert.equal(r.status, 401);
});

test('generate proxies to Gemini with server-side key', async () => {
  const r = await worker.fetch(req('/v1/generate', { method: 'POST', body: { prompt: 'hi', system: 's' } }), env);
  assert.equal(r.status, 200);
  assert.equal((await r.json()).text, '{"ok":true}');
  assert.equal(calls[0].init.headers['x-goog-api-key'], 'g');
  assert.equal(JSON.parse(calls[0].init.body).systemInstruction.parts[0].text, 's');
});

test('embed returns vectors', async () => {
  const r = await worker.fetch(req('/v1/embed', { method: 'POST', body: { texts: ['a', 'b'] } }), env);
  assert.deepEqual((await r.json()).embeddings, [[1, 0], [0, 1]]);
});

test('transcribe sends inline audio', async () => {
  const r = await worker.fetch(req('/v1/transcribe', { method: 'POST', body: { audioBase64: 'AAAA', mime: 'audio/mp4' } }), env);
  assert.equal(r.status, 200);
  assert.equal(JSON.parse(calls[0].init.body).contents[0].parts[0].inlineData.mimeType, 'audio/mp4');
});

test('youtube search and channel uploads', async () => {
  const s = await (await worker.fetch(req('/v1/youtube/search?q=fitness'), env)).json();
  assert.deepEqual(s.items[0], { title: 'T', channel: 'C', description: 'D' });
  const c = await (await worker.fetch(req('/v1/youtube/channel?handle=@me'), env)).json();
  assert.equal(c.items[0].title, 'Mine');
});

test('maps Gemini 429 to 429', async () => {
  globalThis.fetch = async () => new Response('', { status: 429 });
  const r = await worker.fetch(req('/v1/generate', { method: 'POST', body: { prompt: 'x' } }), env);
  assert.equal(r.status, 429);
});
