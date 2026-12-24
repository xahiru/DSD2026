import { jest } from '@jest/globals';

const appPool = { query: jest.fn() };
const adminPool = { query: jest.fn() };
await jest.unstable_mockModule('../../src/config/database.js', () => ({ appPool, adminPool }));
const rooms = await import('../../src/modules/rooms/service.js');

test('room filters bind search text as a parameter rather than SQL', async () => {
  const injection = "' OR 1=1 --";
  appPool.query
    .mockResolvedValueOnce({ rows: [], rowCount: 0 })
    .mockResolvedValueOnce({ rows: [{ total: 0 }], rowCount: 1 });
  await rooms.list({ page: 1, limit: 20, search: injection });

  const [sql, values] = appPool.query.mock.calls[0];
  expect(sql).not.toContain(injection);
  expect(values).toContain(`%${injection}%`);
});
