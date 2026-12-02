import { Pool, PoolConfig } from 'pg';
import { env } from './env';

// Konfigurasi Pool PostgreSQL
const poolConfig: PoolConfig = env.DATABASE_URL
  ? {
      connectionString: env.DATABASE_URL,
      ssl: env.DATABASE_URL.includes('sslmode=require') ? { rejectUnauthorized: false } : false,
      max: 10,
    }
  : {
      host: env.DB_HOST,
      port: env.DB_PORT,
      user: env.DB_USER,
      password: env.DB_PASSWORD,
      database: env.DB_NAME,
      max: 10,
    };

export const pool = new Pool(poolConfig);
