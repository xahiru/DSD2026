import { createHmac } from 'node:crypto';
import { config } from '../config/env.js';

export async function setActorContext(client, userId) {
  const expiresAtEpoch = Math.floor(Date.now() / 1000) + 120;
  const signature = createHmac('sha256', config.actorKey)
    .update(`${userId}:${expiresAtEpoch}`)
    .digest('hex');

  await client.query(
    'SELECT university.set_authenticated_actor($1::bigint, to_timestamp($2::bigint), $3::text)',
    [userId, expiresAtEpoch, signature],
  );
}
