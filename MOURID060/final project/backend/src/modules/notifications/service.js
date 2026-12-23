import { adminPool, appPool } from '../../config/database.js';
import { setActorContext } from '../../utils/actor-context.js';
import { HttpError } from '../../utils/http-error.js';
import { withTransaction } from '../../utils/transaction.js';

export async function list(actor, query) {
  if (actor.role === 'ADMIN') {
    const filter = query.unread === undefined ? '' : 'WHERE is_read = $1';
    const values = query.unread === undefined ? [] : [query.unread === 'false'];
    const [rows, count] = await Promise.all([
      adminPool.query(
        `SELECT notification_id, user_id, title, message, is_read, created_at
           FROM university.notifications ${filter}
          ORDER BY created_at DESC, notification_id DESC
          LIMIT $${values.length + 1} OFFSET $${values.length + 2}`,
        [...values, query.limit, (query.page - 1) * query.limit],
      ),
      adminPool.query(`SELECT count(*)::int AS total FROM university.notifications ${filter}`, values),
    ]);
    return { rows: rows.rows, total: count.rows[0].total };
  }
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actor.userId);
    const filter = query.unread === undefined ? '' : 'AND is_read = $1';
    const filterValues = query.unread === undefined ? [] : [query.unread === 'false'];
    const limitIndex = filterValues.length + 1;
    const [rows, count] = await Promise.all([
      client.query(
        `SELECT notification_id, user_id, title, message, is_read, created_at
           FROM university.notifications
          WHERE true ${filter}
          ORDER BY created_at DESC, notification_id DESC
          LIMIT $${limitIndex} OFFSET $${limitIndex + 1}`,
        [...filterValues, query.limit, (query.page - 1) * query.limit],
      ),
      client.query(
        `SELECT count(*)::int AS total FROM university.notifications WHERE true ${filter}`,
        filterValues,
      ),
    ]);
    return { rows: rows.rows, total: count.rows[0].total };
  });
}

export async function markRead(id, actor) {
  if (actor.role === 'ADMIN') {
    const result = await adminPool.query(
      `UPDATE university.notifications SET is_read = TRUE
        WHERE notification_id = $1
        RETURNING notification_id, user_id, title, message, is_read, created_at`,
      [id],
    );
    if (!result.rows[0]) throw new HttpError(404, 'NOTIFICATION_NOT_FOUND', 'Notification not found.');
    return result.rows[0];
  }
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actor.userId);
    const result = await client.query(
      `UPDATE university.notifications SET is_read = TRUE
        WHERE notification_id = $1
        RETURNING notification_id, user_id, title, message, is_read, created_at`,
      [id],
    );
    if (!result.rows[0]) throw new HttpError(404, 'NOTIFICATION_NOT_FOUND', 'Notification not found.');
    return result.rows[0];
  });
}

export async function create(input) {
  const result = await adminPool.query(
    `INSERT INTO university.notifications (user_id, title, message)
     VALUES ($1, $2, $3)
     RETURNING notification_id, user_id, title, message, is_read, created_at`,
    [input.user_id, input.title, input.message],
  );
  return result.rows[0];
}
