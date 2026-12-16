/**
 * Issues an installation token. Prints the token (give it to the user once)
 * and the wrangler command that stores only its hash in KV.
 *   node src/issue-token.ts "Имя устройства" [monthlyTokens]
 */
import { randomBytes, createHash } from 'node:crypto';

const name = process.argv[2] ?? 'device';
const monthly = process.argv[3] ? Number(process.argv[3]) : undefined;
const token = 'prod_' + randomBytes(32).toString('base64url');
const hash = createHash('sha256').update(token).digest('hex');
const rec = JSON.stringify({ name, ...(monthly ? { monthlyTokens: monthly } : {}) });
console.log(`Token (show once, then forget): ${token}`);
console.log(`Store hash:  npx wrangler kv key put --binding=PROD_KV "token:${hash}" '${rec}' --remote`);
