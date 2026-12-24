import bcrypt from 'bcrypt';
import { randomUUID } from 'node:crypto';
import { adminPool } from '../../config/database.js';
import { signAccessToken } from '../../middleware/authenticate.js';
import { HttpError } from '../../utils/http-error.js';
import { withTransaction } from '../../utils/transaction.js';

const dummyHashPromise = bcrypt.hash(randomUUID(), 12);

function publicUser(row) {
  return {
    user_id: String(row.user_id),
    role_id: String(row.role_id),
    role: row.role_name,
    full_name: row.full_name,
    email: row.email,
    student_number: row.student_number,
    account_status: row.account_status,
  };
}

export async function register(input) {
  const passwordHash = await bcrypt.hash(input.password, 12);
  const row = await withTransaction(adminPool, async (client) => {
    await client.query('SELECT pg_advisory_xact_lock(hashtextextended($1, 0))', [input.email]);
    const existing = await client.query(
      'SELECT 1 FROM university.users WHERE lower(email) = $1',
      [input.email],
    );
    if (existing.rowCount) throw new HttpError(409, 'EMAIL_IN_USE', 'An account with that email already exists.');
    const result = await client.query(
      `INSERT INTO university.users
         (role_id, full_name, email, password_hash, student_number, account_status)
       SELECT role_id, $1, $2, $3, $4, 'ACTIVE'
         FROM university.roles
        WHERE role_name = 'STUDENT'
       RETURNING user_id, role_id, full_name, email, student_number, account_status`,
      [input.full_name, input.email, passwordHash, input.student_number ?? null],
    );
    const created = result.rows[0];
    if (!created) throw new HttpError(503, 'REGISTRATION_UNAVAILABLE', 'Student registration is not configured.');
    created.role_name = 'STUDENT';
    return created;
  });
  return { user: publicUser(row), access_token: signAccessToken(row.user_id), token_type: 'Bearer' };
}

export async function login(input) {
  const result = await adminPool.query(
    `SELECT u.user_id, u.role_id, u.full_name, u.email, u.student_number,
            u.account_status, u.password_hash, r.role_name
       FROM university.users AS u
       JOIN university.roles AS r ON r.role_id = u.role_id
      WHERE lower(u.email) = $1`,
    [input.email],
  );
  const row = result.rows[0];
  const candidateHash = row?.password_hash;
  const hash = /^\$2[aby]\$(0[4-9]|[12]\d|3[01])\$[./A-Za-z0-9]{53}$/.test(candidateHash ?? '')
    ? candidateHash
    : await dummyHashPromise;
  const passwordMatches = await bcrypt.compare(input.password, hash);

  if (!row || !passwordMatches || row.account_status !== 'ACTIVE') {
    throw new HttpError(401, 'INVALID_CREDENTIALS', 'Email or password is incorrect.');
  }

  return {
    user: publicUser(row),
    access_token: signAccessToken(row.user_id),
    token_type: 'Bearer',
  };
}
