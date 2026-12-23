import { adminPool, appPool } from '../../config/database.js';
import { HttpError } from '../../utils/http-error.js';
import { setActorContext } from '../../utils/actor-context.js';
import { withTransaction } from '../../utils/transaction.js';

const reservationSelect = `
  SELECT r.reservation_id, r.user_id, r.room_id, rm.room_code, rm.room_name,
         r.start_at, r.end_at, r.attendee_count, r.status, r.created_at
    FROM university.reservations r
    JOIN university.rooms rm USING (room_id)`;

export async function create(actorId, input) {
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actorId);
    const result = await client.query(
      `SELECT university.create_reservation(
         $1::bigint, $2::bigint, $3::timestamptz, $4::timestamptz, $5::integer
       ) AS reservation_id`,
      [actorId, input.room_id, input.start_at, input.end_at, input.attendee_count],
    );
    return { reservation_id: result.rows[0].reservation_id };
  });
}

export async function listMine(actorId, query) {
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actorId);
    const values = [query.status ?? null, query.limit, (query.page - 1) * query.limit];
    const [rows, count] = await Promise.all([
      client.query(
        `${reservationSelect}
          WHERE ($1::text IS NULL OR r.status = $1)
          ORDER BY r.start_at DESC, r.reservation_id DESC
          LIMIT $2 OFFSET $3`,
        values,
      ),
      client.query(
        `SELECT count(*)::int AS total FROM university.reservations r
          WHERE $1::text IS NULL OR r.status = $1`,
        [query.status ?? null],
      ),
    ]);
    return { rows: rows.rows, total: count.rows[0].total };
  });
}

export async function listAll(query) {
  const values = [];
  const filters = [];
  for (const [column, value] of [['status', query.status], ['room_id', query.room_id], ['user_id', query.user_id]]) {
    if (value) {
      values.push(value);
      filters.push(`r.${column} = $${values.length}`);
    }
  }
  const where = filters.length ? `WHERE ${filters.join(' AND ')}` : '';
  const [rows, count] = await Promise.all([
    adminPool.query(
      `${reservationSelect} ${where}
        ORDER BY r.start_at DESC, r.reservation_id DESC
        LIMIT $${values.length + 1} OFFSET $${values.length + 2}`,
      [...values, query.limit, (query.page - 1) * query.limit],
    ),
    adminPool.query(
      `SELECT count(*)::int AS total FROM university.reservations r ${where}`,
      values,
    ),
  ]);
  return { rows: rows.rows, total: count.rows[0].total };
}

export async function get(id, actor) {
  if (actor.role === 'ADMIN') {
    const result = await adminPool.query(`${reservationSelect} WHERE r.reservation_id = $1`, [id]);
    if (!result.rows[0]) throw new HttpError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
    return result.rows[0];
  }
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actor.userId);
    const result = await client.query(`${reservationSelect} WHERE r.reservation_id = $1`, [id]);
    if (!result.rows[0]) throw new HttpError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
    return result.rows[0];
  });
}

export async function history(id, actor) {
  if (actor.role === 'ADMIN') {
    const reservation = await adminPool.query(
      'SELECT reservation_id FROM university.reservations WHERE reservation_id = $1',
      [id],
    );
    if (!reservation.rowCount) throw new HttpError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
    const result = await adminPool.query(
      `SELECT history_id, reservation_id, old_status, new_status, changed_by, changed_at
         FROM university.reservation_history
        WHERE reservation_id = $1 ORDER BY changed_at DESC, history_id DESC`,
      [id],
    );
    return result.rows;
  }
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actor.userId);
    const reservation = await client.query('SELECT reservation_id FROM university.reservations WHERE reservation_id = $1', [id]);
    if (!reservation.rowCount) throw new HttpError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
    const result = await client.query(
      `SELECT history_id, reservation_id, old_status, new_status, changed_by, changed_at
         FROM university.reservation_history
        WHERE reservation_id = $1 ORDER BY changed_at DESC, history_id DESC`,
      [id],
    );
    return result.rows;
  });
}

export async function cancel(id, actorId) {
  return withTransaction(appPool, async (client) => {
    await setActorContext(client, actorId);
    await client.query('SELECT university.cancel_reservation($1::bigint)', [id]);
    const result = await client.query(
      `${reservationSelect} WHERE r.reservation_id = $1`,
      [id],
    );
    return result.rows[0];
  });
}

const transitions = {
  PENDING: new Set(['CONFIRMED', 'CANCELLED', 'REJECTED']),
  CONFIRMED: new Set(['CANCELLED', 'COMPLETED']),
};

export async function setStatus(id, actorId, nextStatus) {
  return withTransaction(adminPool, async (client) => {
    await setActorContext(client, actorId);
    const current = await client.query(
      'SELECT status FROM university.reservations WHERE reservation_id = $1 FOR UPDATE',
      [id],
    );
    if (!current.rows[0]) throw new HttpError(404, 'RESERVATION_NOT_FOUND', 'Reservation not found.');
    if (current.rows[0].status !== nextStatus && !transitions[current.rows[0].status]?.has(nextStatus)) {
      throw new HttpError(409, 'INVALID_STATUS_TRANSITION', 'The reservation cannot transition to that status.');
    }
    const result = await client.query(
      `UPDATE university.reservations SET status = $2
        WHERE reservation_id = $1
        RETURNING reservation_id, user_id, room_id, start_at, end_at, attendee_count, status, created_at`,
      [id, nextStatus],
    );
    return result.rows[0];
  });
}
