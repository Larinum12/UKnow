# PROD AI proxy

Cloudflare Worker между приложением PROD и DeepSeek (или любым OpenAI-совместимым API).

- Ключ провайдера хранится только в секретах Worker.
- Каждая установка получает свой токен. В KV хранится только его SHA-256.
- Лимиты: токены в месяц (на установку), запросы в минуту, список разрешённых моделей, `max_tokens ≤ 4096`, тело ≤ 512 КБ, ≤ 80 сообщений.
- Текст сообщений не логируется и не сохраняется; хранится только счётчик токенов за месяц.

## Развёртывание
```bash
npm test                                         # 7 тестов, без зависимостей
npx wrangler kv namespace create PROD_KV         # id → wrangler.toml
npx wrangler secret put DEEPSEEK_API_KEY
npx wrangler deploy
npm run token -- "Мой телефон" 3000000      # выдаст токен и команду для KV
```
В приложении: Настройки → Product → «Сервер PROD AI», адрес `https://<worker>.workers.dev`, вставить токен.

API: `POST /v1/chat` (тело Chat Completions, `Authorization: Bearer <токен>`), `GET /health`.
Коды: 401 токен, 402 квота исчерпана, 429 лимит в минуту, 400 некорректный запрос, 502/503 ошибка провайдера (без подробностей).
