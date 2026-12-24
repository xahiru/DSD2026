import { createHmac } from 'node:crypto';
import { jest } from '@jest/globals';
import { setActorContext } from '../../src/utils/actor-context.js';
import { config } from '../../src/config/env.js';

test('signs the server-authenticated actor and supplies a short expiry', async () => {
  const client = { query: jest.fn().mockResolvedValue({ rows: [] }) };
  await setActorContext(client, '42');

  const [sql, values] = client.query.mock.calls[0];
  expect(sql).toContain('university.set_authenticated_actor');
  expect(values[0]).toBe('42');
  expect(values[1]).toBeGreaterThan(Math.floor(Date.now() / 1000));
  expect(values[1]).toBeLessThanOrEqual(Math.floor(Date.now() / 1000) + 120);
  expect(values[2]).toBe(
    createHmac('sha256', config.actorKey)
      .update(`42:${values[1]}`)
      .digest('hex'),
  );
});
