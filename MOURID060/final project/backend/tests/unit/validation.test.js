import { registerSchema, loginSchema } from '../../src/modules/auth/schemas.js';
import { createBody as reservationBody } from '../../src/modules/reservations/schemas.js';

test('normalizes registration email and rejects extra caller-controlled role fields', () => {
  const parsed = registerSchema.safeParse({
    full_name: 'Student Example',
    email: '  STUDENT@example.edu ',
    password: 'a-valid-long-password',
    role_id: 2,
  });
  expect(parsed.success).toBe(false);
  expect(registerSchema.parse({
    full_name: 'Student Example',
    email: 'STUDENT@example.edu',
    password: 'a-valid-long-password',
  }).email).toBe('student@example.edu');
});

test('rejects bcrypt passwords over 72 UTF-8 bytes', () => {
  expect(loginSchema.safeParse({ email: 'a@b.edu', password: 'é'.repeat(40) }).success).toBe(false);
});

test('requires a valid time interval and does not accept a request user_id', () => {
  const base = {
    room_id: '1',
    start_at: '2098-01-01T10:00:00Z',
    end_at: '2098-01-01T11:00:00Z',
    attendee_count: 2,
  };
  expect(reservationBody.safeParse(base).success).toBe(true);
  expect(reservationBody.safeParse({ ...base, end_at: base.start_at }).success).toBe(false);
  expect(reservationBody.safeParse({ ...base, user_id: '999' }).success).toBe(false);
});
