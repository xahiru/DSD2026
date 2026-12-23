import { adminPool } from '../../config/database.js';
import { HttpError } from '../../utils/http-error.js';
import { withTransaction } from '../../utils/transaction.js';

const safeColumns = `u.user_id, u.role_id, r.role_name, u.full_name, u.email,
                     u.student_number, u.account_status, u.created_at`;

export async function list(query) {
  const values = [];
  const filters = [];
  if (query.search) {
    values.push(`%${query.search}%`);
    filters.push(`(u.full_name ILIKE $${values.length} OR u.email ILIKE $${values.length})`);
  }
  if (query.role) {
    values.push(query.role);
    filters.push(`r.role_name = $${values.length}`);
  }
  if (query.status) {
    values.push(query.status);
    filters.push(`u.account_status = $${values.length}`);
  }
  const where = filters.length ? `WHERE ${filters.join(' AND ')}` : '';
  const [rows, count] = await Promise.all([
    adminPool.query(
      `SELECT ${safeColumns} FROM university.users u
       JOIN university.roles r USING (role_id) ${where}
       ORDER BY u.created_at DESC, u.user_id DESC
       LIMIT $${values.length + 1} OFFSET $${values.length + 2}`,
      [...values, query.limit, (query.page - 1) * query.limit],
    ),
    adminPool.query(
      `SELECT count(*)::int AS total FROM university.users u
       JOIN university.roles r USING (role_id) ${where}`,
      values,
    ),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id) {
  const result = await adminPool.query(
    `SELECT ${safeColumns} FROM university.users u
     JOIN university.roles r USING (role_id) WHERE u.user_id = $1`,
    [id],
  );
  if (!result.rows[0]) throw new HttpError(404, 'USER_NOT_FOUND', 'User not found.');
  return result.rows[0];
}

export async function updateProfile(userId, input) {
  const columns = ['full_name', 'email', 'student_number'];
  const values = [];
  const assignments = [];
  for (const column of columns) {
    if (Object.hasOwn(input, column)) {
      values.push(input[column]);
      assignments.push(`${column} = $${values.length}`);
    }
  }
  values.push(userId);
  const result = await adminPool.query(
    `UPDATE university.users SET ${assignments.join(', ')}
      WHERE user_id = $${values.length}
      RETURNING user_id, role_id, full_name, email, student_number, account_status, created_at`,
    values,
  );
  if (!result.rows[0]) throw new HttpError(404, 'USER_NOT_FOUND', 'User not found.');
  return result.rows[0];
}

export async function setStatus(id, status) {
  return withTransaction(adminPool, async (client) => {
    await client.query("SELECT pg_advisory_xact_lock(hashtextextended('admin-account-guard', 0))");
    const target = await client.query(
      `SELECT u.user_id, u.account_status, r.role_name
         FROM university.users u JOIN university.roles r USING (role_id)
        WHERE u.user_id = $1 FOR UPDATE OF u`,
      [id],
    );
    if (!target.rows[0]) throw new HttpError(404, 'USER_NOT_FOUND', 'User not found.');
    if (target.rows[0].role_name === 'ADMIN'
        && target.rows[0].account_status === 'ACTIVE'
        && status !== 'ACTIVE') {
      const count = await client.query(
        `SELECT count(*)::int AS active_admins
           FROM university.users u JOIN university.roles r USING (role_id)
          WHERE r.role_name = 'ADMIN' AND u.account_status = 'ACTIVE'`,
      );
      if (count.rows[0].active_admins <= 1) {
        throw new HttpError(409, 'LAST_ADMIN_REQUIRED', 'The last active administrator cannot be disabled.');
      }
    }
    const result = await client.query(
      `UPDATE university.users SET account_status = $2
        WHERE user_id = $1
        RETURNING user_id, role_id, full_name, email, student_number, account_status, created_at`,
      [id, status],
    );
    return result.rows[0];
  });
}

export async function setRole(id, roleName) {
  return withTransaction(adminPool, async (client) => {
    await client.query("SELECT pg_advisory_xact_lock(hashtextextended('admin-account-guard', 0))");
    const target = await client.query(
      `SELECT u.user_id, u.role_id, u.account_status, r.role_name
         FROM university.users u JOIN university.roles r USING (role_id)
        WHERE u.user_id = $1 FOR UPDATE OF u`,
      [id],
    );
    if (!target.rows[0]) throw new HttpError(404, 'USER_NOT_FOUND', 'User not found.');
    if (target.rows[0].role_name === 'ADMIN' && roleName !== 'ADMIN' && target.rows[0].account_status === 'ACTIVE') {
      const count = await client.query(
        `SELECT count(*)::int AS active_admins
           FROM university.users u JOIN university.roles r USING (role_id)
          WHERE r.role_name = 'ADMIN' AND u.account_status = 'ACTIVE'`,
      );
      if (count.rows[0].active_admins <= 1) {
        throw new HttpError(409, 'LAST_ADMIN_REQUIRED', 'The last active administrator cannot be demoted.');
      }
    }
    const role = await client.query('SELECT role_id FROM university.roles WHERE role_name = $1', [roleName]);
    if (!role.rows[0]) throw new HttpError(422, 'INVALID_ROLE', 'The selected role does not exist.');
    const result = await client.query(
      `UPDATE university.users SET role_id = $2
        WHERE user_id = $1
        RETURNING user_id, role_id, full_name, email, student_number, account_status, created_at`,
      [id, role.rows[0].role_id],
    );
    return { ...result.rows[0], role_name: roleName };
  });
}
