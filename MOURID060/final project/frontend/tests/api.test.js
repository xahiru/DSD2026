import assert from 'node:assert/strict';
import { afterEach, test } from 'node:test';
import { ApiError, request } from '../src/api.js';

const originalFetch = globalThis.fetch;
const originalSessionStorage = globalThis.sessionStorage;

afterEach(() => {
  globalThis.fetch = originalFetch;
  if (originalSessionStorage === undefined) {
    delete globalThis.sessionStorage;
  } else {
    globalThis.sessionStorage = originalSessionStorage;
  }
});

test('preserves API validation details for form error display', async () => {
  const details = [{ path: ['password'], message: 'Password must be at least 12 characters.' }];
  globalThis.sessionStorage = { getItem: () => null };
  globalThis.fetch = async () => new Response(JSON.stringify({
    error: { code: 'VALIDATION_ERROR', message: 'Request validation failed.', details },
  }), {
    status: 400,
    headers: { 'Content-Type': 'application/json' },
  });

  await assert.rejects(
    request('/auth/register', { method: 'POST', auth: false, body: {} }),
    (error) => {
      assert.ok(error instanceof ApiError);
      assert.equal(error.code, 'VALIDATION_ERROR');
      assert.deepEqual(error.details, details);
      return true;
    },
  );
});
