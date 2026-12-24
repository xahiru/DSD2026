import 'dotenv/config';
import { z } from 'zod';

const booleanFromString = z
  .string()
  .default('false')
  .transform((value) => value.toLowerCase() === 'true');

const envSchema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  DB_HOST: z.string().min(1).default('127.0.0.1'),
  DB_PORT: z.coerce.number().int().min(1).max(65535).default(5433),
  DB_NAME: z.string().min(1).default('university_smart_facility'),
  DB_APP_USER: z.string().min(1).default('university_app'),
  DB_APP_PASSWORD: z.string().min(1),
  DB_ADMIN_USER: z.string().min(1).default('university_db_admin'),
  DB_ADMIN_PASSWORD: z.string().min(1),
  UNIVERSITY_ACTOR_HMAC_KEY: z.string().min(1),
  JWT_SECRET: z.string().min(32),
  JWT_ISSUER: z.string().min(1).default('university-smart-facility'),
  JWT_AUDIENCE: z.string().min(1).default('university-smart-facility-client'),
  JWT_TTL: z.string().min(1).default('15m'),
  CORS_ORIGINS: z.string().default(
    'http://localhost:5500,http://127.0.0.1:5500,http://localhost:5173,http://127.0.0.1:5173',
  ),
  DB_SSL: booleanFromString,
  DB_POOL_MAX: z.coerce.number().int().min(1).max(50).default(10),
});

export function loadConfig(source = process.env) {
  const parsed = envSchema.safeParse(source);
  if (!parsed.success) {
    const fields = parsed.error.issues.map((issue) => issue.path.join('.')).join(', ');
    throw new Error(`Invalid backend configuration: ${fields}`);
  }

  const actorKey = Buffer.from(
    parsed.data.UNIVERSITY_ACTOR_HMAC_KEY.replace(/-/g, '+').replace(/_/g, '/'),
    'base64',
  );
  if (actorKey.length < 32) {
    throw new Error('UNIVERSITY_ACTOR_HMAC_KEY must contain at least 32 random bytes.');
  }
  const ttl = parsed.data.JWT_TTL.match(/^([1-9]\d{0,3})(s|m|h)$/);
  if (!ttl) throw new Error('JWT_TTL must be a duration such as 900s or 15m.');
  const ttlSeconds = Number(ttl[1]) * ({ s: 1, m: 60, h: 3600 })[ttl[2]];
  if (ttlSeconds > 3600) throw new Error('JWT_TTL cannot exceed one hour.');

  return {
    ...parsed.data,
    actorKey,
    jwtTtlSeconds: ttlSeconds,
    corsOrigins: parsed.data.CORS_ORIGINS.split(',').map((origin) => origin.trim()).filter(Boolean),
  };
}

export const config = loadConfig();
