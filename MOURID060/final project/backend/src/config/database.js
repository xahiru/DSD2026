import pg from 'pg';
import { config } from './env.js';

const { Pool } = pg;

function createPool(user, password, applicationName) {
  const pool = new Pool({
    host: config.DB_HOST,
    port: config.DB_PORT,
    database: config.DB_NAME,
    user,
    password,
    max: config.DB_POOL_MAX,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5_000,
    application_name: applicationName,
    ssl: config.DB_SSL ? { rejectUnauthorized: true } : false,
  });

  pool.on('error', () => {
    console.error(`Unexpected idle PostgreSQL client error (${applicationName}).`);
  });
  return pool;
}

export const appPool = createPool(
  config.DB_APP_USER,
  config.DB_APP_PASSWORD,
  'university-backend-app',
);
export const adminPool = createPool(
  config.DB_ADMIN_USER,
  config.DB_ADMIN_PASSWORD,
  'university-backend-admin',
);

export async function closePools() {
  await Promise.all([appPool.end(), adminPool.end()]);
}
