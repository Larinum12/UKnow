import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker, { sha256Hex, sanitize, type Env, type KV } from '../src/index.ts';

class MemKV implements KV {
  m = new Map<string, string>();
  async get(k: string) { return this.m.get(k) ?? null; }
  async put(k: string, v: string) { this.m.set(k, v); }
}

const TOKEN = 'prod_' + 'x'.repeat(40);
const NOW = () => new Date('2026-12-16T10:00:00Z');

async function setup(rec: object = { name: 'test' }) {
  const kv = new MemKV();
  kv.m.set(`token:${await sha256Hex(TOKEN)}`, JSON.stringify(rec));
  const env: Env = { DEEPSEEK_API_KEY: 'sk-secret', PROD_KV: kv, ALLOWED_MODELS: 'deepseek-v4-flash' };
  return { kv, env };
}

const body = (extra: object = {}) => JSON.stringify({ model: 'deepseek-v4-flash', messages: [{ role: 'user', content: 'привет' }], ...extra });
const req = (b: string, token = TOKEN) => new Request('https://proxy.example/v1/chat', { method: 'POST', headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: b });

function upstream(capture: { body?: any; auth?: string; url?: string }, status = 200) {
  return (async (url: string, init: RequestInit) => {
    capture.url = url;
    capture.auth = (init.headers as Record<string, string>).authorization;
    capture.body = JSON.parse(init.body as string);
    return new Response(JSON.stringify({ choices: [{ message: { role: 'assistant', content: 'ok' } }], usage: { prompt_tokens: 100, completion_tokens: 20 }, model: 'deepseek-v4-flash' }), { status });
  }) as unknown as typeof fetch;
}

test('health', async () => {
  const { env } = await setup();
  const r = await worker.fetch(new Request('https://p/health'), env);
  assert.equal(r.status, 200);
});

test('rejects missing and unknown tokens', async () => {
  const { env } = await setup();
  assert.equal((await worker.fetch(req(body(), ''), env, null, NOW)).status, 401);
  assert.equal((await worker.fetch(req(body(), 'prod_' + 'y'.repeat(40)), env, null, NOW)).status, 401);
});

test('forwards sanitized request with server key and meters usage', async () => {
  const { env, kv } = await setup();
  const cap: any = {};
  const r = await worker.fetch(req(body({ max_tokens: 99999, temperature: 9, user: 'leak', stream: true, extra: 1 })), env, null, NOW, upstream(cap));
  assert.equal(r.status, 200);
  assert.equal(cap.url, 'https://api.deepseek.com/chat/completions');
  assert.equal(cap.auth, 'Bearer sk-secret');
  assert.equal(cap.body.max_tokens, 4096);
  assert.equal(cap.body.temperature, 1.5);
  assert.equal(cap.body.stream, false);
  assert.equal(cap.body.user, undefined);
  assert.equal(cap.body.extra, undefined);
  const j = (await r.json()) as any;
  assert.equal(j.choices[0].message.content, 'ok');
  const usage = JSON.parse(kv.m.get(`usage:${await sha256Hex(TOKEN)}:2026-12`)!);
  assert.deepEqual(usage, { prompt: 100, completion: 20, requests: 1 });
  // Nothing in KV contains message content.
  for (const v of kv.m.values()) assert.ok(!v.includes('привет'));
});

test('model whitelist and shape validation', async () => {
  const { env } = await setup();
  assert.equal((await worker.fetch(req(body({ model: 'gpt-9' })), env, null, NOW)).status, 400);
  assert.equal((await worker.fetch(req('{bad'), env, null, NOW)).status, 400);
  assert.equal((await worker.fetch(req(JSON.stringify({ model: 'deepseek-v4-flash', messages: [{ role: 'root', content: 'x' }] })), env, null, NOW)).status, 400);
  const tooMany = { model: 'deepseek-v4-flash', messages: Array.from({ length: 81 }, () => ({ role: 'user', content: 'x' })) };
  assert.equal((await worker.fetch(req(JSON.stringify(tooMany)), env, null, NOW)).status, 400);
  assert.equal(sanitize({ model: 'deepseek-v4-flash', messages: [{ role: 'tool', content: 'x' }] }, ['deepseek-v4-flash']).ok, false);
});

test('monthly quota is enforced', async () => {
  const { env, kv } = await setup({ name: 't', monthlyTokens: 100 });
  kv.m.set(`usage:${await sha256Hex(TOKEN)}:2026-12`, JSON.stringify({ prompt: 90, completion: 10, requests: 3 }));
  assert.equal((await worker.fetch(req(body()), env, null, NOW, upstream({}))).status, 402);
});

test('disabled token and rate limit', async () => {
  const d = await setup({ name: 't', disabled: true });
  assert.equal((await worker.fetch(req(body()), d.env, null, NOW)).status, 403);
  const { env } = await setup();
  env.RATE_PER_MINUTE = '2';
  const f = upstream({});
  assert.equal((await worker.fetch(req(body()), env, null, NOW, f)).status, 200);
  assert.equal((await worker.fetch(req(body()), env, null, NOW, f)).status, 200);
  assert.equal((await worker.fetch(req(body()), env, null, NOW, f)).status, 429);
});

test('upstream errors do not leak provider body', async () => {
  const { env } = await setup();
  const f = (async () => new Response('{"error":"sk-secret invalid"}', { status: 401 })) as unknown as typeof fetch;
  const r = await worker.fetch(req(body()), env, null, NOW, f);
  assert.equal(r.status, 502);
  assert.ok(!(await r.text()).includes('sk-secret'));
});
