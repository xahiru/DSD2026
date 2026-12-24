import { app } from './app.js';
import { config } from './config/env.js';
import { closePools, appPool, adminPool } from './config/database.js';

async function start() {
  try {
    await Promise.all([appPool.query('SELECT 1'), adminPool.query('SELECT 1')]);
  } catch {
    await closePools();
    throw new Error('Backend startup failed: database connectivity check failed.');
  }

  const server = app.listen(config.PORT, '127.0.0.1', () => {
    console.log(`University backend listening on http://127.0.0.1:${config.PORT}`);
  });

  const shutdown = () => {
    server.close(async () => {
      await closePools();
      process.exit(0);
    });
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

start().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
