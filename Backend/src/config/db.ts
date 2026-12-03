import { Pool, PoolConfig } from 'pg';
import { env } from './env';

function isLocalTarget(value: string): boolean {
  return value.includes('localhost') || value.includes('127.0.0.1');
}

function buildConnectionString(rawUrl: string): string {
  try {
    const parsed = new URL(rawUrl);
    parsed.searchParams.delete('sslmode');
    return parsed.toString();
  } catch {
    return rawUrl;
  }
}

// Konfigurasi Pool PostgreSQL (otomatis non-SSL untuk localhost, SSL untuk cloud/Vercel)
const poolConfig: PoolConfig = env.DATABASE_URL
  ? {
      connectionString: isLocalTarget(env.DATABASE_URL)
        ? env.DATABASE_URL
        : buildConnectionString(env.DATABASE_URL),
      ssl: isLocalTarget(env.DATABASE_URL)
        ? false
        : { rejectUnauthorized: false },
      max: 10,
    }
  : {
      host: env.DB_HOST,
      port: env.DB_PORT,
      user: env.DB_USER,
      password: env.DB_PASSWORD,
      database: env.DB_NAME,
      max: 10,
      ssl: isLocalTarget(env.DB_HOST)
        ? false
        : { rejectUnauthorized: false },
    };

export const pool = new Pool(poolConfig);
