/**
 * PROD AI proxy — Cloudflare Worker.
 *
 * Purpose: the DeepSeek (or any OpenAI-compatible) API key lives only here,
 * never in the client app. Each installation gets a personal token issued by
 * the owner (`npm run token`); only its SHA-256 hash is stored in KV.
 *
 * Guarantees:
 *  - message content is never logged or stored; only token counts per month;
 *  - per-token monthly token quota and per-minute request limit;
 *  - model whitelist, max_tokens clamp, payload size and shape limits;
 *  - only the fields the app needs are forwarded upstream.
 */

export interface KV {
  get(key: string): Promise<string | null>;
  put(key: string, value: string, opts?: { expirationTtl?: number }): Promise<void>;
}

export interface Env {
  DEEPSEEK_API_KEY: string;
  PROD_KV: KV;
  UPSTREAM_URL?: string; // default https://api.deepseek.com
  ALLOWED_MODELS?: string; // comma-separated
  DEFAULT_MONTHLY_TOKENS?: string; // per installation
  RATE_PER_MINUTE?: string;
}

export interface TokenRecord {
  name: string;
  monthlyTokens?: number;
  disabled?: boolean;
}

const MAX_BODY = 512 * 1024;
const MAX_MESSAGES = 80;
const MAX_TOOLS = 64;
const MAX_OUTPUT_TOKENS = 4096;

export const json = (status: number, body: unknown, extra: Record<string, string> = {}): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', ...extra },
  });

export async function sha256Hex(s: string): Promise<string> {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s));
  return [...new Uint8Array(d)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

export const monthKey = (now: Date): string => `${now.getUTCFullYear()}-${String(now.getUTCMonth() + 1).padStart(2, '0')}`;

type Msg = { role: string; content?: unknown; tool_calls?: unknown; tool_call_id?: unknown; name?: unknown };

/** Validates and rebuilds the request body from an allow-list of fields. */
export function sanitize(body: unknown, allowedModels: string[]): { ok: true; value: Record<string, unknown> } | { ok: false; error: string } {
  if (typeof body !== 'object' || body === null) return { ok: false, error: 'body must be an object' };
  const b = body as Record<string, unknown>;
  const model = b.model;
  if (typeof model !== 'string' || !allowedModels.includes(model)) return { ok: false, error: `model not allowed; use one of: ${allowedModels.join(', ')}` };
  const messages = b.messages;
  if (!Array.isArray(messages) || messages.length === 0 || messages.length > MAX_MESSAGES) return { ok: false, error: `messages must be an array of 1..${MAX_MESSAGES}` };
  const roles = new Set(['system', 'user', 'assistant', 'tool']);
  const clean: Msg[] = [];
  for (const m of messages as unknown[]) {
    if (typeof m !== 'object' || m === null) return { ok: false, error: 'invalid message' };
    const mm = m as Msg;
    if (!roles.has(mm.role)) return { ok: false, error: 'invalid role' };
    if (mm.content !== undefined && mm.content !== null && typeof mm.content !== 'string') return { ok: false, error: 'content must be a string' };
    const out: Msg = { role: mm.role, content: mm.content ?? '' };
    if (mm.role === 'assistant' && Array.isArray(mm.tool_calls)) out.tool_calls = mm.tool_calls;
    if (mm.role === 'tool') {
      if (typeof mm.tool_call_id !== 'string') return { ok: false, error: 'tool message needs tool_call_id' };
      out.tool_call_id = mm.tool_call_id;
    }
    clean.push(out);
  }
  const value: Record<string, unknown> = { model, messages: clean, stream: false };
  if (b.tools !== undefined) {
    if (!Array.isArray(b.tools) || b.tools.length > MAX_TOOLS) return { ok: false, error: `tools must be an array of <= ${MAX_TOOLS}` };
    value.tools = b.tools;
    value.tool_choice = b.tool_choice === 'none' ? 'none' : 'auto';
  }
  const t = typeof b.temperature === 'number' ? b.temperature : 0.3;
  value.temperature = Math.min(1.5, Math.max(0, t));
  const mt = typeof b.max_tokens === 'number' ? Math.floor(b.max_tokens) : 2048;
  value.max_tokens = Math.min(MAX_OUTPUT_TOKENS, Math.max(1, mt));
  return { ok: true, value };
}

export default {
  async fetch(req: Request, env: Env, _ctx?: unknown, now: () => Date = () => new Date(), fetcher: typeof fetch = fetch): Promise<Response> {
    const url = new URL(req.url);
    if (req.method === 'GET' && url.pathname === '/health') return json(200, { ok: true });
    if (url.pathname !== '/v1/chat') return json(404, { error: 'not found' });
    if (req.method !== 'POST') return json(405, { error: 'method not allowed' });
    if (!env.DEEPSEEK_API_KEY) return json(500, { error: 'server is not configured' });

    // --- auth ---
    const auth = req.headers.get('authorization') ?? '';
    const token = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
    if (token.length < 24) return json(401, { error: 'missing or malformed token' });
    const hash = await sha256Hex(token);
    const recRaw = await env.PROD_KV.get(`token:${hash}`);
    if (!recRaw) return json(401, { error: 'unknown token' });
    const rec = JSON.parse(recRaw) as TokenRecord;
    if (rec.disabled) return json(403, { error: 'token disabled' });

    // --- rate limit (soft, per minute) ---
    const t = now();
    const minute = Math.floor(t.getTime() / 60000);
    const rlKey = `rl:${hash}:${minute}`;
    const rl = Number((await env.PROD_KV.get(rlKey)) ?? '0');
    const perMinute = Number(env.RATE_PER_MINUTE ?? '20');
    if (rl >= perMinute) return json(429, { error: 'rate limit' }, { 'retry-after': '60' });
    await env.PROD_KV.put(rlKey, String(rl + 1), { expirationTtl: 120 });

    // --- quota ---
    const usageKey = `usage:${hash}:${monthKey(t)}`;
    const usage = JSON.parse((await env.PROD_KV.get(usageKey)) ?? '{"prompt":0,"completion":0,"requests":0}') as { prompt: number; completion: number; requests: number };
    const limit = rec.monthlyTokens ?? Number(env.DEFAULT_MONTHLY_TOKENS ?? '3000000');
    if (usage.prompt + usage.completion >= limit) return json(402, { error: 'monthly token quota exhausted' });

    // --- body ---
    const len = Number(req.headers.get('content-length') ?? '0');
    if (len > MAX_BODY) return json(413, { error: 'payload too large' });
    const text = await req.text();
    if (text.length > MAX_BODY) return json(413, { error: 'payload too large' });
    let parsed: unknown;
    try {
      parsed = JSON.parse(text);
    } catch {
      return json(400, { error: 'invalid json' });
    }
    const models = (env.ALLOWED_MODELS ?? 'deepseek-v4-flash').split(',').map((s) => s.trim()).filter(Boolean);
    const s = sanitize(parsed, models);
    if (!s.ok) return json(400, { error: s.error });

    // --- upstream ---
    const upstream = (env.UPSTREAM_URL ?? 'https://api.deepseek.com').replace(/\/+$/, '');
    let res: Response;
    try {
      res = await fetcher(`${upstream}/chat/completions`, {
        method: 'POST',
        headers: { 'content-type': 'application/json', authorization: `Bearer ${env.DEEPSEEK_API_KEY}` },
        body: JSON.stringify(s.value),
      });
    } catch {
      return json(502, { error: 'upstream unreachable' });
    }
    if (!res.ok) {
      // Map provider errors without leaking provider details or the key.
      const status = res.status === 429 ? 429 : res.status === 402 ? 503 : 502;
      return json(status, { error: `upstream error ${res.status}` });
    }
    const out = (await res.json()) as { choices?: unknown; usage?: Record<string, number>; model?: string };
    const u = out.usage ?? {};
    usage.prompt += u.prompt_tokens ?? 0;
    usage.completion += u.completion_tokens ?? 0;
    usage.requests += 1;
    await env.PROD_KV.put(usageKey, JSON.stringify(usage), { expirationTtl: 60 * 60 * 24 * 100 });
    return json(200, { choices: out.choices, usage: out.usage, model: out.model }, { 'x-prod-quota-remaining': String(Math.max(0, limit - usage.prompt - usage.completion)) });
  },
};
